// /tmp/axcap/fib/proto.c — one-shot effect handlers by stack switching (design prototype).
// Build: clang -O2 -o proto proto.c switch.ll    (the switch is module asm in textual IR)
// Modes: ./proto sem | drop | twice | nested | discard | gc | overflow | syscall | bench N
#define _GNU_SOURCE
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

extern long ax_fib_switch(long *save_sp, long to_sp, long msg);
extern void ax_fib_boot(void);
extern long ax_call_on_stack(long (*fn)(long), long arg, long stack_top);

#define PAGE 4096
enum { FRESH, RUNNING, SUSPENDED, DONE, DISCARDED };

typedef struct Fib Fib;
struct Fib {
  long sp;          // the fiber's own saved sp while it is not running
  long psp;         // the handler side's saved sp while the fiber runs (where perform/finish return)
  char *lo, *hi;    // mapping [lo, hi); [lo, lo+PAGE) is the guard page
  size_t size;
  int state;
  int effect;       // the effect this fiber's handler handles
  Fib *parent;      // the fiber that was current when this one was resumed (NULL = root stack)
  Fib *cont_top;    // innermost fiber of the captured continuation while suspended
  long gen;         // one-shot: bumped on every resume; a continuation token carries the gen
  long op, arg;     // the performed op and its argument
  long (*body)(Fib *, long);
  long (*cl)(Fib *, long, long);   // the handler clause (one per handler, one op here)
  Fib *reg_next, *reg_prev;   // registry of live segments (the collector's root list)
  Fib *pool_next;
};

static __thread Fib *cur;                 // the running fiber; NULL = the thread's root stack
static Fib reg_head = {.reg_next = &reg_head, .reg_prev = &reg_head};
static Fib *pool;
static size_t seg_size = 64 * 1024;
static long n_mmap, n_live;
static int use_pool = 1;

static void die(const char *m) { fprintf(stderr, "%s\n", m); _exit(3); }

static Fib *fib_new(long (*body)(Fib *, long), int effect) {
  Fib *f;
  if (use_pool && pool) { f = pool; pool = f->pool_next; }
  else {
    f = calloc(1, sizeof *f);
    f->size = seg_size;
    f->lo = mmap(0, f->size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE | MAP_STACK, -1, 0);
    if (f->lo == MAP_FAILED) die("error: could not map a stack segment");
    mprotect(f->lo, PAGE, PROT_NONE);     // guard page at the low end (stacks grow down)
    f->hi = f->lo + f->size;
    n_mmap++;
  }
  f->body = body; f->effect = effect; f->state = FRESH; f->parent = 0; f->cont_top = f;
  long *s = (long *)(f->hi - 72);         // boot frame: r15 r14 r13 r12 rbx rbp ret pad
  memset(s, 0, 72);
  s[3] = (long)f;                         // r12 = the fiber, read by ax_fib_boot
  s[6] = (long)ax_fib_boot;
  f->sp = (long)s;
  f->reg_next = reg_head.reg_next; f->reg_prev = &reg_head;   // register the segment
  reg_head.reg_next->reg_prev = f; reg_head.reg_next = f;
  n_live++;
  return f;
}

static void fib_free(Fib *f) {
  f->reg_prev->reg_next = f->reg_next; f->reg_next->reg_prev = f->reg_prev;   // unregister
  n_live--;
  if (use_pool) { f->pool_next = pool; pool = f; }
  else { munmap(f->lo, f->size); free(f); }
}

// first entry on a fresh segment
long ax_fib_main(Fib *f, long msg) {
  long r = f->body(f, msg);
  f->state = DONE;
  cur = f->parent;
  ax_fib_switch(&f->sp, f->psp, r);       // back to whoever resumed us last; never comes back
  die("unreachable");
  return 0;
}

// resume the continuation whose handler fiber is h: re-attach the chain below the current stack
static long fib_resume_raw(Fib *h, long v) {
  Fib *top = h->cont_top;
  h->parent = cur;
  h->gen++;
  top->state = RUNNING; h->state = RUNNING;
  cur = top;
  return ax_fib_switch(&h->psp, top->sp, v);   // returns at the next perform to h, or h's finish
}

// perform op on the nearest fiber whose handler handles `effect` (dynamic lookup up the chain)
static long fib_perform(int effect, long op, long arg) {
  Fib *h = cur;
  while (h && h->effect != effect) h = h->parent;
  if (!h) die("error: unhandled effect op");
  Fib *me = cur;
  h->cont_top = me; h->op = op; h->arg = arg; h->state = SUSPENDED;
  cur = h->parent;
  return ax_fib_switch(&me->sp, h->psp, arg);  // to the handler's stack; returns the resumed value
}

// ---- a deep one-shot handler: clause(h, token, arg) may call resume(h, token, v) at most once ----
typedef long (*Clause)(Fib *h, long tok, long arg);
static long handle(Fib *h, long msg, Clause cl);
static long resume(Fib *h, long tok, long v) {
  if (h->state != SUSPENDED || tok != h->gen) die("error: a one-shot continuation was resumed a second time");
  long msg = fib_resume_raw(h, v);
  return handle(h, msg, h->cl);
}
static void discard_chain(Fib *h);
static long handle(Fib *h, long msg, Clause cl) {
  if (h->state == DONE) return msg;              // the body finished: msg is its value
  h->cl = cl;
  long r = cl(h, h->gen, msg);                     // run the clause on the handler's stack
  if (h->state == SUSPENDED) discard_chain(h);     // clause returned without resuming: drop it
  return r;
}
static long with(int effect, long (*body)(Fib *, long), Clause cl) {
  Fib *h = fib_new(body, effect);
  long msg = fib_resume_raw(h, 0);
  long r = handle(h, msg, cl);
  if (h->state == DONE || h->state == DISCARDED) fib_free(h);
  return r;
}

// ---- discard (Owned mode): resume the dead continuation with an UNWIND signal so every frame on
// it runs its drops on the way out (the abort-cell protocol), then free the segments. ----
#define UNWIND_SIGNAL 0x7fff0000dead0001L
static long drops_run;
static int unwind_on_discard;   // Owned mode: run drops; Collected mode: just release segments
static void discard_chain(Fib *h) {
  if (unwind_on_discard) {
    long r = fib_resume_raw(h, UNWIND_SIGNAL);     // the perform returns UNWIND; frames poll and leave
    if (h->state != DONE) die("error: a discarded continuation performed instead of unwinding");
    (void)r;
  } else {
    for (Fib *f = h->cont_top; f && f != h;) { Fib *p = f->parent; fib_free(f); f = p; }  // inner segments
  }
  h->state = DISCARDED;
}

// ======================= tests =======================
enum { ASK = 1, OTHER = 2 };

// sem: the s3_nontail.ax shape, natively, nothing replayed
static long sem_body(Fib *f, long _) {
  printf("before\n");
  long a = fib_perform(ASK, 0, 1);
  printf("middle\n");
  long b = fib_perform(ASK, 0, a);
  printf("after\n");
  return a + b;
}
static long sem_clause(Fib *h, long tok, long x) {
  printf("clause pre\n");
  long r = resume(h, tok, x + 1);
  printf("clause post\n");
  return r * 10;
}
static long drop_clause(Fib *h, long tok, long x) { return 100 + x; }
static long twice_clause(Fib *h, long tok, long x) { return resume(h, tok, 1) + resume(h, tok, 2); }

// nested: with A { with B { body } } — body performs A's op across B's segment (forwarding),
// and B's op; A's clause is non-tail.
static long nb_body(Fib *f, long _) {
  long a = fib_perform(ASK, 0, 5);      // handled by the OUTER handler, two segments up
  long b = fib_perform(OTHER, 0, a);    // handled by the inner one
  return a + b;
}
static long b_clause(Fib *h, long tok, long x) { printf("  B clause (x=%ld)\n", x); return resume(h, tok, x * 2); }
static long b_with_body(Fib *f, long _) { return with(OTHER, nb_body, b_clause); }
static long a_clause(Fib *h, long tok, long x) {
  printf("  A clause pre (x=%ld)\n", x);
  long r = resume(h, tok, x + 1);
  printf("  A clause post (r=%ld)\n", r);
  return r + 1000;
}

// discard: frames on the segment own "values"; an unwind must drop each exactly once
static long owned_frame(int depth) {
  long mine = depth;                                // an owned value of this frame
  long v = depth == 0 ? fib_perform(ASK, 0, 7) : owned_frame(depth - 1);
  if (v == UNWIND_SIGNAL) { drops_run++; return UNWIND_SIGNAL; }   // poll after the call: drop, leave
  return v + mine;
}
static long discard_body(Fib *f, long _) { return owned_frame(9); }   // 10 frames, 10 owned values

// gc: a pointer held ONLY on a suspended segment (a local and a callee-saved register) must be
// found by a scan of the registry; scanning only the root stack misses it.
#define MAGIC 0x5eed5eed5eedL
static long *the_cell;
static long scan_range(long *lo, long *hi, long target) {
  long hits = 0;
  for (long *p = lo; p < hi; p++) if (*p == target) hits++;
  return hits;
}
static long root_hi;
static long scan_all(long target, long here_sp, int registry) {
  long hits = scan_range((long *)here_sp, (long *)root_hi, target);   // current = root stack here
  if (registry)
    for (Fib *f = reg_head.reg_next; f != &reg_head; f = f->reg_next)
      if (f->state == SUSPENDED || f->state == FRESH || (f != cur && f->state == RUNNING))
        hits += scan_range((long *)f->sp, (long *)f->hi, target);
  return hits;
}
static long gc_body(Fib *f, long _) {
  long *c = malloc(64); c[0] = MAGIC;
  long keep = (long)c;
  __asm__ volatile("" : "+r"(keep));           // live in a register across the perform
  long r = fib_perform(ASK, 0, 0);             // suspended here
  __asm__ volatile("" : "+r"(keep));
  return r + (((long *)keep)[0] == MAGIC);
}
static long gc_clause(Fib *h, long tok, long x) {
  long sp; __asm__ volatile("movq %%rsp, %0" : "=r"(sp));
  long tgt = 0;
  // find the cell address from inside the suspended segment the honest way: scan for MAGIC's owner
  for (long *p = (long *)h->cont_top->sp; p < (long *)h->cont_top->hi; p++)
    if (*p > 4096 && ((uintptr_t)*p & 7) == 0) { long *q = (long *)*p; if ((uintptr_t)q < 0x7f0000000000L && q[0] == MAGIC) { tgt = *p; break; } }
  printf("  pointer found on suspended segment: %s\n", tgt ? "yes" : "no");
  printf("  root-stack-only scan hits: %ld\n", tgt ? scan_all(tgt, sp, 0) : -1);
  printf("  registry scan hits (root + suspended segments): %ld\n", tgt ? scan_all(tgt, sp, 1) : -1);
  long fsp = h->cont_top->sp;
  printf("  naive [fiber lo, root top) range would be %ld MB across unmapped memory\n",
         (root_hi - fsp) / (1024 * 1024));
  return resume(h, tok, 41);
}

// overflow: unbounded recursion on a 64 KiB segment hits the guard page; the SIGSEGV handler
// (on an alternate signal stack) sees the fault address in a registered guard and names it.
static void segv(int sig, siginfo_t *si, void *uc) {
  char *a = si->si_addr;
  for (Fib *f = reg_head.reg_next; f != &reg_head; f = f->reg_next)
    if (a >= f->lo && a < f->lo + PAGE) {
      static const char m[] = "error: stack overflow in a handled computation (segment guard page hit)\n";
      write(2, m, sizeof m - 1); _exit(4);
    }
  static const char m2[] = "error: segmentation fault\n";
  write(2, m2, sizeof m2 - 1); _exit(5);
}
static long deep(long n) { volatile char pad[256]; pad[0] = (char)n; return n == 0 ? pad[0] : deep(n - 1) + pad[0]; }
static long overflow_body(Fib *f, long _) { return deep(1000000); }

// syscall: run a deep recursion (the collector's recursive mark) on the root stack from a small segment
static char *sys_stack;
static long deep_on_sys(long n) { return deep(n); }
static long syscall_body(Fib *f, long _) {
  return ax_call_on_stack(deep_on_sys, 20000, (long)(sys_stack + (64L << 20)));   // 20k * ~270B = 5 MB
}

static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec * 1e-9; }
__attribute__((noinline)) long plain(long i) { __asm__ volatile(""); return i % 7; }

// bench: (1) plain call; (2) N performs in one handled body, clause resumes in tail position
// (driver loop, 2 switches per perform); (3) N performs, NON-tail clause (nesting on the handler
// stack, exactly the deep-handler shape); (4) N handler installs with one perform each (pool);
// (5) the same with a fresh mmap/munmap per install.
static long N;
static long loop_body(Fib *f, long _) { long s = 0; for (long i = 0; i < N; i++) s += fib_perform(ASK, 0, i); return s; }
static long one_body(Fib *f, long i) { return fib_perform(ASK, 0, i) + 1; }
static long nontail_clause(Fib *h, long tok, long x) { long r = resume(h, tok, x % 7); return r - 1; }
static long g_i;
static long one_body_i(Fib *f, long _) { return fib_perform(ASK, 0, g_i) + 1; }

int main(int argc, char **argv) {
  const char *m = argc > 1 ? argv[1] : "sem";
  long sp0; __asm__ volatile("movq %%rsp, %0" : "=r"(sp0));
  root_hi = (sp0 + (1 << 20)) & ~0xfffL;   // generous upper bound for the demo scan (stays in the stack mapping)
  { // find the real top of the root stack from /proc/self/maps
    FILE *fp = fopen("/proc/self/maps", "r"); char line[512];
    while (fgets(line, sizeof line, fp)) if (strstr(line, "[stack]")) { unsigned long a, b; sscanf(line, "%lx-%lx", &a, &b); root_hi = b; }
    fclose(fp);
  }
  if (!strcmp(m, "sem")) { printf("%ld\n", with(ASK, sem_body, sem_clause)); }
  else if (!strcmp(m, "drop")) {
    printf("%ld\n", with(ASK, sem_body, drop_clause));
    printf("live segments after: %ld, pooled: %s\n", n_live, pool ? "yes" : "no");
  }
  else if (!strcmp(m, "twice")) { printf("%ld\n", with(ASK, sem_body, twice_clause)); }
  else if (!strcmp(m, "nested")) { printf("%ld\n", with(ASK, b_with_body, a_clause)); printf("live segments after: %ld\n", n_live); }
  else if (!strcmp(m, "discard")) {
    unwind_on_discard = 1;
    printf("%ld\n", with(ASK, discard_body, drop_clause));
    printf("drops run on discard: %ld (expected 10), live segments: %ld\n", drops_run, n_live);
  }
  else if (!strcmp(m, "gc")) { printf("%ld\n", with(ASK, gc_body, gc_clause)); }
  else if (!strcmp(m, "overflow")) {
    stack_t ss = {.ss_sp = malloc(64 * 1024), .ss_size = 64 * 1024};
    sigaltstack(&ss, 0);
    struct sigaction sa = {0}; sa.sa_sigaction = segv; sa.sa_flags = SA_SIGINFO | SA_ONSTACK;
    sigaction(SIGSEGV, &sa, 0);
    printf("%ld\n", with(ASK, overflow_body, drop_clause));
  }
  else if (!strcmp(m, "syscall")) {
    sys_stack = mmap(0, 64L << 20, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    printf("deep recursion from a 64 KiB segment via the root stack: %ld\n", with(ASK, syscall_body, drop_clause));
  }
  else if (!strcmp(m, "bench")) {
    N = argc > 2 ? atol(argv[2]) : 1000000;
    double t; long s;
    t = now(); s = 0; for (long i = 0; i < N * 10; i++) s += plain(i);
    printf("plain call:                  %6.2f ns/op (%ld)\n", (now() - t) / (N * 10) * 1e9, s);
    // (2) driver loop with tail resumption: perform = switch out, resume = switch in
    t = now();
    { Fib *h = fib_new(loop_body, ASK); long msg = fib_resume_raw(h, 0);
      while (h->state == SUSPENDED) msg = fib_resume_raw(h, msg % 7);
      s = msg; fib_free(h); }
    printf("perform+resume (tail):       %6.2f ns/op (%ld)\n", (now() - t) / N * 1e9, s);
    // (3) non-tail clause, deep handler: clause frames nest on the handler stack
    t = now(); s = with(ASK, loop_body, nontail_clause);
    printf("perform+resume (non-tail):   %6.2f ns/op (%ld)\n", (now() - t) / N * 1e9, s);
    // (4) N installs, one non-tail perform each, pooled segments
    t = now(); s = 0; for (long i = 0; i < N; i++) { g_i = i; s += with(ASK, one_body_i, nontail_clause); }
    printf("install+perform+resume pool: %6.2f ns/op (%ld) mmaps=%ld\n", (now() - t) / N * 1e9, s, n_mmap);
    // (5) the same, a fresh mapping per install
    use_pool = 0; long n5 = N / 10; long m0 = n_mmap;
    t = now(); s = 0; for (long i = 0; i < n5; i++) { g_i = i; s += with(ASK, one_body_i, nontail_clause); }
    printf("install+perform+resume mmap: %6.2f ns/op (%ld) mmaps=%ld\n", (now() - t) / n5 * 1e9, s, n_mmap - m0);
  }
  return 0;
}
