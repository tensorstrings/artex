# Native one-shot continuations: design pass

- Date: 2026-12-19
- For: the owner and the orchestrator, before implementation
- Ruling being implemented: ADR-0168, "Owner rulings (2026-12-19, second round)": build native
  continuation capture for one-shot continuations now, as the real fix for replay. Multi-shot
  keeps replay for now.
- Experiments: `/tmp/axcap/` (Artex programs `s*`, `p*`, `q*`, `split_*`; the stack-switching
  prototype in `fib/`; the `llvm.coro` probe in `coro/`). Nothing in the repository was changed.
- Machine: x86-64, glibc 2.43, clang 21.1.8, 32 cores, **load average about 51 during every
  timing**. Absolute numbers are noisy. Ratios held across repeated runs.

## 0. Summary

1. **The language already limits one-shot resumption, and that changes the design.** For an
   operation with the default multiplicity `gr[0..1]`, the checker (AX0027) rejects every way a
   resumption could outlive its clause. Verified: `resume` is not a value (`let k = resume` is
   AX0003), and it may not appear inside a lambda or a loop (both are AX0027 "realizes [0..*]"),
   nor twice on one path (AX0027 "[2..2]"). So in every one-shot program the checker accepts,
   the resumed computation runs to its end **inside** the dynamic extent of the clause, and
   control reaches `resume` at most once on any path through the clause.
2. **So a one-shot continuation never has to leave the machine stack.** The rest of the body
   keeps running on its own stack, as it does for a tail-resumptive handler today. The only
   thing that has to wait is the clause's own code *after* `resume`. The recommended mechanism,
   **clause splitting**, compiles that code into a closure, pushes it onto a per-install
   pending list, and runs the pending closures last-in first-out when the `with` block ends.
   This is a selective CPS transform of **handler clauses only**; ordinary functions and bodies
   are unchanged. The body runs once, so side effects before an operation happen once, and a
   drop happens once.
3. **Measured.** I lowered two programs by hand in Artex, the way the transform would. Both
   build natively and give the same output and side-effect counts on both tiers, matching the
   stack-switching prototype. For N performs in one body, replay costs O(N²) in time and
   memory; splitting costs O(N). Native, 16,000 performs: replay 2.48 s and 1 GB; split
   1,000,000 performs: 0.14 s and 104 MB. Interpreter, 1,000 performs: replay 22 s and 950 MB;
   split 0.08 s. For one perform per install, the hand-lowered split costs 150 ns natively
   against 330 ns for replay. That figure uses the generic list-and-closure path; the emitter's
   version has fewer allocations.
4. **Stack switching works on this machine, from textual IR, with clang alone.** The prototype
   is a 16-instruction context switch as `module asm`, `mmap` segments with guard pages, a
   segment registry and a cross-segment root scan. It runs: one-shot non-tail resume, abort
   with segment release, a second resume dying named, forwarding across two segments,
   discard-with-unwind running every drop, a named guard-page overflow, and running a deep
   recursion on the root stack from a 64 KiB segment. The costs: 14-22 ns per perform/resume
   pair, 52-64 ns per install+perform+resume with a segment pool, and 9 µs without a pool.
   Stack switching is needed only for what the checker forbids today: first-class or stored
   continuations (generators, schedulers, async). It brings the collector-across-segments
   risk, platform assembly, and a conflict with ADR-0087's wasm constraint.
5. **Recommendation.** Build clause splitting now. It is the one-shot fix the ruling asks for:
   nothing is re-run, it is native, and the interpreter shares the same transform. Keep the
   stack-switching runtime as the designed and prototyped next stage. It is built when the
   owner wants first-class one-shot continuations, and it is also the base for multi-shot by
   segment copy. Section 8 asks the owner to confirm this reading of "native capture".

## 1. Today's behaviour (measured)

Every program below was run with `scripts/ax check --native`, `scripts/ax run` (or a built
binary) and `axc interp-run`. All commands were wrapped in `ulimit -v 6000000; timeout 60`.

### Shapes and how many times a side effect before the operation runs

| shape (file) | `check --native` | runs on | "before" printed | notes |
|---|---|---|---|---|
| tail-resumptive (`s1_tail.ax`) | native | native | 1 | compiled to a direct call of the clause |
| abort by `try` (`s2_abort.ax`, first half) | native | native | 1 | abort cell |
| abort by a `with` whose clause never resumes (`s2_abort.ax`, `with Drop`) | **not native** | interpreter | 1 | sent to the replay driver, refused because the body prints |
| one-shot non-tail, two performs (`s3_nontail.ax`) | not native | interpreter | **3** ("middle" 2) | result 500 on both tiers |
| one-shot that drops on one path (`q5_branch.ax`) | not native | interpreter | **2** | |
| stored or first-class continuation (`q1`, `q2`, `q3`) | check error | none | none | lambda and loop: AX0027 `[0..*]`; bare `resume`: AX0003 |
| one-shot op resumed twice (`q4`) | check error | none | none | AX0027 `[2..2]` exceeds `[0..1]` |
| multi-shot `gr[2]` (`s5_multi.ax`) | not native | interpreter | **3** | result 12 |
| non-tail, prints only through an outer tail handler (`q8_clauseperf.ax`) | **native** | native | **2** | see finding F1 |

Handlers are **deep**. In `s3`, the second `ask` is handled by the same handler inside the
resumed continuation. The clause's post-`resume` code runs innermost first, and the result is
`(2+3)*10*10 = 500` on both tiers. `q7_nestedsame.ax` installs the same handler recursively
and gives 107020 on both tiers, as deep semantics predicts. `q10_dropnested.ax` has a clause
that resumes the first perform and drops the second. It gives `-10` on both tiers: the dropped
clause's value becomes the earlier `resume`'s result.

### Cost per perform (native, `bench/`-style loops)

| program | shape | time | per op | peak RSS |
|---|---|---|---|---|
| `p_call` 1e8 | plain function call in a loop | 0.17 s | 1.7 ns | 8 MB |
| `p_tail` 1e8 | tail-resumptive perform | 0.52 s | 5.2 ns | 8 MB |
| `p_abort` 1e8 | `try` + abort per iteration | 0.11 s | 1.1 ns (folded by LLVM) | 8 MB |
| `p_nontail1` 1e6 | one install + one non-tail perform per iteration (replay driver) | 0.33 s | 330 ns | 298 MB |
| `p_multi1` 1e6 | one install + one `gr[2]` perform per iteration | 0.46 s | 460 ns | 392 MB |
| `p_nontailN` N | N non-tail performs in **one** body (replay) | 8k: 0.59 s, 16k: 2.48 s | O(N²) | 16k: 1.05 GB |
| `p_split1` 1e6 | `p_nontail1` hand-lowered by clause splitting | 0.15 s | 150 ns | 143 MB |
| `p_splitN` 1e6 | `p_nontailN` hand-lowered by clause splitting | 0.14 s | 140 ns | 104 MB |

Interpreter (`axc interp-run`; about 0.2 s of each figure is start-up):

| program | replay | split (hand-lowered) |
|---|---|---|
| one install + one perform, 1e4 times | 0.61 s | 0.55 s |
| N performs in one body, N = 500 | 4.6 s, 251 MB | 0.05 s, 14 MB |
| N = 1000 | 22 s, 950 MB | 0.08 s, 16 MB |
| N = 2000 | over 60 s (timeout) | 0.17 s |

`apps/ledger/tests/app_tests.ax` (`ax test`) runs on the interpreter. Its `Capture` handler
(`let rest = resume(0); s + "\n" + rest`) is non-tail, and the body mutates pre-existing data.
The run takes 17.4 s. Under clause splitting it would be native: `Capture`'s clauses split
cleanly.

### Findings on the way (not caused by this design; each worth a bead)

- **F1. The replay-safety gate misses I/O done through an outer handler.** In
  `q8_clauseperf.ax`, the body's only I/O is a perform of `say`, handled by an outer
  tail-resumptive handler that prints. The gate treats any perform as replay-safe, so the
  program is native and prints `b1` **twice**. The interpreter does the same, so the tiers
  agree, but `docs/reference/effects.md` ("compiles natively only when re-running the body is
  unobservable") is wrong for this shape. Clause splitting removes the problem for one-shot
  handlers. Multi-shot still needs the gate fixed: a perform of an outer operation is
  replay-safe only if that clause is.
- **F2. A replay-driven `with` inside a loop overflows the stack.** `p_nontail1` dies with
  SIGSEGV at about 350k iterations under the default 8 MB stack. gdb shows 349,421 frames of
  `ax_$loop$main$1`. The `with` is inlined into the loop helper, and its `%mscaps` alloca
  escapes into the heap frame, so LLVM can no longer turn the helper's self-call into a jump.
  `scripts/ax run` hides this because it sets `ulimit -s unlimited`; the built binary run
  directly crashes. The same hazard applies to any design that publishes the address of a
  stack slot: see section 3.4.
- **F3. Replay is quadratic** (tables above). It also needs stack depth proportional to the
  number of performs, because each `resume` nests the next run.
- **F4. A `try` around `resume` in a clause does not catch an abort raised by the resumed
  body** (`q6_tryresume.ax`: "unhandled effect op `fail`" on both tiers). The continuation sees
  the handlers of the `with` site, not those the clause wrapped around `resume`. Clause
  splitting keeps this behaviour. Real capture (fibers) would naturally give the textbook
  answer, where the `try` catches. This needs a ruling: see section 8, question 3.
- **F5.** `ax check --native compiler/selfhost/tests/effect_tests.ax` fails with a resolution
  error inside `llvm.ax` (`tst_early_exit_msg` is not imported from `eval`). Test units are
  meant to go through `ax test`, so this may be expected, but the message points into the
  compiler.

## 2. What one-shot native capture must do

`with H { body }`. When `body` performs `op(a)` and H's clause for `op` is
`op(x) => C[resume(e)]`, the continuation is the rest of `body` from the perform up to the
`with` boundary, with H still installed (deep). `resume(v)` runs that continuation with the
perform returning `v`, and evaluates to the value the `with` block would have had. The clause's
value is the `with` block's value.

- **Tail resume** (`op(x) => { pre; resume(e) }`). Already compiled away to a direct call of
  the clause; keep it unchanged. It is the special case of splitting where the post-`resume`
  code is the identity.
- **Non-tail resume** (`pre; let r = resume(e); post(r)`). The new case. `post` runs after the
  continuation finishes: after the body reaches the end of the `with`, or after a deeper
  clause of the same install drops it.
- **Never resumes** (abort). Already an early exit for `try`. For a `with` whose clause drops,
  today it falls to replay or the interpreter; under splitting it becomes an abort-cell exit
  to the `with`.
- **Resume later** (generators, schedulers, async). The checker forbids this today. It is not
  in scope for "one-shot now" (section 3.5, and question 1 in section 8).
- **Nested handlers and forwarding.** A perform resolves to the innermost enclosing install
  that handles it; today's static `@osh:` resolution and per-handler clones do that natively.
  An operation of an outer handler performed in an inner body is just a call of the outer
  clause.
- **Effects inside a clause.** The clause runs outside H. Its pre-`resume` part runs at the
  perform site, in the install context, which the row-15 bracket already gives tail clauses.
  Its post-`resume` part runs at the `with` exit, after H is uninstalled. Both see exactly the
  handlers outside H. Verified on both tiers with `q8`'s shape: `pre` and `post` reach the
  outer `Say` handler.
- **The same effect installed recursively** (`q7`). Each install has its own pending list,
  saved and restored like today's row-15 install-depth global.
- **An operation performed inside a resumed continuation** is simply the body continuing. Its
  clause pushes onto the same install's list, above the earlier entry, so it runs first. That
  is the deep-handler order (`s3`).

## 3. Mechanisms compared

### 3.1 (a) A separate stack per handled computation (fibers): prototyped

`/tmp/axcap/fib/switch.ll` holds the floor, as `module asm` in an IR file:

```llvm
module asm "ax_fib_switch:"          ; (i64* save_sp, i64 to_sp, i64 msg) -> msg on the target
module asm "  pushq %rbp"
module asm "  pushq %rbx"
module asm "  pushq %r12"
module asm "  pushq %r13"
module asm "  pushq %r14"
module asm "  pushq %r15"
module asm "  movq %rsp, (%rdi)"
module asm "  movq %rsi, %rsp"
module asm "  popq %r15"
module asm "  popq %r14"
module asm "  popq %r13"
module asm "  popq %r12"
module asm "  popq %rbx"
module asm "  popq %rbp"
module asm "  movq %rdx, %rax"
module asm "  ret"
```

The switch pushes the callee-saved registers **onto the stack being suspended** before saving
`rsp`. So every root of a suspended segment, whether a stack word or a register, lies in
`[saved_sp, segment_hi)`, and the collector needs one range per segment and no register area.
`proto.c` adds the segments (`mmap` with `MAP_NORESERVE|MAP_STACK` and a `PROT_NONE` guard
page), a boot trampoline, a registry, deep one-shot handlers over a chain of fibers (OCaml 5's
model: perform walks up the fiber chain to the handling fiber; resume re-attaches the chain
under the current stack), and a one-shot generation token.

What ran (`./proto <mode>`, all exit 0 except the two that are meant to die):

| mode | result |
|---|---|
| `sem` | exactly `s3`'s semantics with no replay: before, clause pre, middle, clause pre, after, clause post, clause post, 500 |
| `drop` | clause never resumes: 101; live segments 0, segment returned to the pool |
| `twice` | `error: a one-shot continuation was resumed a second time`, exit 3 |
| `nested` | `with A { with B { body } }`, body performs A's op across B's segment, then B's op: 1018, live segments 0 |
| `discard` | Owned-mode discard: the dead continuation is resumed with an unwind signal; 10 frames each poll and run their drop; "drops run 10 (expected 10)" |
| `gc` | a pointer held only on a suspended segment (a local and a callee-saved register): root-stack scan 0 hits, registry scan 1 hit; the naive `[fiber sp, root top)` range would span about 3.8 TB of address space |
| `overflow` | unbounded recursion on a 64 KiB segment: `error: stack overflow in a handled computation (segment guard page hit)`, from a SIGSEGV handler on `sigaltstack`, exit 4 |
| `syscall` | a 5 MB-deep recursion run from a 64 KiB segment through `ax_call_on_stack` on a separate big stack: completes |

Timings (`./proto bench 1000000`, three runs; spread from the machine's load):

| operation | ns/op |
|---|---|
| plain C call | 1.3-1.6 |
| perform+resume, tail (two switches) | 13.6-21.6 |
| perform+resume, non-tail, 1e6 nested clause frames on the handler stack | 83-140 (mostly page faults on 100 MB of handler stack) |
| install + one non-tail perform + resume, pooled segment | 52-64 |
| the same, `mmap`+`munmap` per install | about 9,200 |

What fibers would cost Artex:

- **The collector.** `gc.ax` scans `[ax_stack_lo(), cached stack top)`. On a fiber, `lo` is in
  the fiber and `top` is the main stack, so that scan would walk unmapped memory (the `gc` mode
  shows the size). Every live segment must be scanned from its saved `sp`, plus the suspended
  root stack from its saved `sp`. The mark walk is recursive (`ax_gc_mark_cell` → `mark_buf` →
  `mark_vals` → `mark_val`, with depth proportional to data depth), so a collection triggered
  on a small segment must switch to the root stack first. The `syscall` mode prototypes that,
  as Go does with `systemstack`.
- **Address space.** With a fixed reservation, a recursive function that installs a handler at
  each level holds one segment per level. Under the `ulimit -v 6000000` these lanes use,
  8 MB segments allow only about 700 live fibers. Growable stacks are not available: copying
  breaks pointers into the stack (ADR-0169 slots and the `%mscaps` arrays are exactly such
  pointers), and LLVM's segmented stacks (`-fsplit-stack`) need gold or `__morestack`, which a
  clang-only build on this machine does not have.
- **Loops are recursion.** F2 shows a loop helper can lose its tail call. On a 64 KiB segment
  that overflows after a few hundred iterations, not 350k.
- **ADR-0087 C3.** ADR-0087 rejected machine-stack capture because it cannot run on wasm.
  That constraint is already broken by the conservative collector, which scans the machine
  stack (wasm's stack cannot be scanned) and reads registers with x86-64 inline asm. But a
  ruling is still needed before shipping a second mechanism that depends on the platform.
- **Debuggers.** gdb backtraces stop at the boot frame of a segment. The boot trampoline
  zeroes `rbp`, which ends the walk cleanly; there is no cross-segment backtrace without
  unwind directives (`.cfi_*`).

### 3.2 (b) Copying the segment to the heap and back

This is what multi-shot needs, and it can be added on top of (a). For one-shot it only costs a
copy per perform. It is valid only if nothing points into the copied range: ADR-0169's stack
slots, `%mscaps` and the abort-cell addresses all point into it, and the conservative scan
cannot relocate anything. Section 5 covers it.

### 3.3 (c) CPS or a state machine for functions that may perform

The full version (Koka's approach, async/await compilers) transforms every function in a
performing row and multiplies the existing `$osh$`/`$ab$`/`$ms$` clones. **The version that
pays is CPS of the handler clause alone**, which is the recommendation (3.4). `llvm.coro.*`
belongs to this family. Probed in `coro/coro.ll`: a switched-resume coroutine in textual IR,
with `presplitcoroutine`, `coro.id/begin/suspend/end/free/resume/destroy`, builds with clang
alone at `-O0` and `-O2` and runs. One suspend/resume costs 0.93 ns at `-O2` and 5.3 ns at
`-O0`. (One API detail: in LLVM 21, `llvm.coro.end` returns `i1`.) It suspends only its own
frame, though. A perform three calls deep needs all three functions to be coroutines driven by
their callers (function colouring), and the frames are opaque heap blobs that the conservative
scan cannot see (ADR-0087's C2 objection, which still holds). Not recommended for one-shot.
It is the plausible wasm route for fibers later.

### 3.4 Clause splitting: recommended, prototyped by hand

**Idea.** The clause of a one-shot op, after the checker, has `resume` at most once per path
and never under a loop or lambda. Split it into:

- **pre**: the clause code up to `resume(e)`. It runs at the perform site, exactly as a tail
  clause does today: a direct call, in the install's region context. Its result `e` is what the
  perform returns.
- **post**: the code after `resume`, as a closure `fn(r) => ...` over the clause's binders and
  pre-locals. It is pushed onto the install's pending list.
- **drop**: a path that never reaches `resume` runs entirely at the perform and aborts to the
  `with` with its value. This is the abort cell, as `try` uses it.

At the `with` exit, by normal return or by the drop landing, H is uninstalled and the pending
closures are folded last-in first-out over the value. Nothing on the body's stack is ever
suspended.

**Why it equals deep one-shot semantics.** In the real semantics, clause₁'s `resume` runs the
rest of the body. Any later perform's clause₂ runs inside it, and clause₂'s `resume` runs the
rest. When the body ends, clause₂'s post runs, then its value returns from clause₁'s `resume`,
then clause₁'s post runs. That is a stack of waiting posts unwound at the end: the pending list
in LIFO order. If clause₂ drops with value d, the real semantics returns d from clause₁'s
`resume`: the drop landing folds the pending list over d (verified: `q10` gives -10 on both
tiers and in the hand-lowering). If an outer handler aborts through the `with`, the real
semantics discards the whole continuation, including the waiting clause frames: the landing is
skipped and the list is dropped. Effects in a post see the handlers outside H, as a deep clause
does.

**Prototype.** `split_s3.ax` is `s3` hand-lowered. The post is a closure pushed onto a `Dyn`
list passed as an extra op argument (a stand-in for the per-install slot), and `fold` runs
after the `with`. Native and interpreter both print `before` **once**, then clause pre, middle,
clause pre, after, clause post, clause post, 500. That is identical to the fiber prototype. In
`split_q10.ax`, the drop is a synthesized `Never` op caught by a `try` around the `with`. The
interpreter prints `before` once and -10. Natively it falls back, because a `try` whose abort
op is performed inside a tail clause is a known abort-cell gap (ADR-0166 "Open"). The emitter
version closes that gap (3.5, item 3).

### 3.5 The recommended design, concretely

**Which handlers split (compile time).** A `with H` (ambient or `with c = H`) is lowered by
splitting when:

1. no op of H is multi-shot (`ll_op_multishot` is false for all; the declared multiplicity
   decides; AX0027 has already held every clause to at most one `resume` per path); and
2. no clause has `resume` under a `try`, `with` or `with Region` written in the clause (F4).
   Stage 2 refuses these with a check error (section 8, question 3), not a silent fallback.

A handler with only tail clauses keeps today's code byte for byte: post is the identity and
nothing is pushed. A handler mixing `Never` ops and resumptive ops, which falls back today
("mixes abort ops with resumptive ones"), splits.

**The split transform (one implementation, `ast.ax`, used by both tiers).** The input is the
clause body AST. The output is the same AST with each `resume(e)` site rewritten as
`@yield(e, fn($r) => K[$r])` and each resume-free path's result wrapped as `@drop(v)`. Here K
is the clause's evaluation context after the resume point. The rewrite is CPS over the clause
expression, carrying a meta-continuation, with these cases:

- `let x = v; b`: if `v` contains the resume, split `v` with `b` in its continuation (`b` then
  contains no resume, because AX0027 counts the sum of both). Otherwise keep the `let` and
  split `b`.
- `a op b` and call arguments, left to right: operands before the resume are bound to
  temporaries in pre and captured by the closure. Operands after it go into K.
- `if` and `match`: a resume in the scrutinee puts the whole construct into K. Resumes in arms
  split each arm with the shared continuation. When K is larger than a threshold, K is bound
  once as a local lambda so it is not duplicated per arm.
- A path with no resume ends in `@drop(K_pre(v))`. On paths before a yield, the root
  continuation is "drop". Inside a post it is the identity: the post's value goes to the fold.

```text
op(x) => { say("pre"); let r = resume(x + 1); say("post"); r * 10 }
  ⇒ pre:  { say("pre"); @yield(x + 1, fn($r) => { let r = $r; say("post"); r * 10 }) }

out_line(s) => { let rest = resume(0); s + "\n" + rest }          (apps/ledger Capture)
  ⇒ pre:  @yield(0, fn($r) => s + "\n" + $r)

ask(x) => if x > 5 { 0 - 1 } else { let r = resume(x + 1); r * 10 }
  ⇒ pre:  if x > 5 { @drop(0 - 1) } else { @yield(x + 1, fn($r) => $r * 10) }
```

**Code generator contract (`llvm.ax`).**

- *Install* (`ll_with_oneshot`, generalised). If any clause has a non-identity post or a drop
  path, allocate one **install record** per entry. It is a tracked heap cell with three slots:
  the pending list head, the drop flag and value, and the install-time region depth. It is not
  an alloca: F2 shows that publishing a stack address from a `with` that gets inlined into a
  loop helper kills the helper's tail call. The record pointer is an SSA value that stays live
  across the body, because it is read at exit for the fold. The conservative scan therefore
  sees it in a stack slot or a callee-saved register. A per-site `thread_local` holds the
  pointer for the clause, saved and restored at entry and exit exactly like the row-15
  `@rgng:<h>` global. The value is never *only* in thread-local memory, which is the 901670d
  rule.
- *Perform.* Unchanged: a direct call of the site's clause function (`@osh:` resolution and the
  `$osh$` clones).
- *`@yield(e, post)` in the clause function.* Lower `post` through the existing lambda
  lowering, push it onto the record's list, and return `e`. A post that captures nothing pushes
  a constant function cell, so there is no closure allocation.
- *`@drop(v)`.* Store `v` in the record, raise the install's abort flag, and return. Callers
  poll and leave, which is the ADR-0166/0135 abort-cell protocol. The `with` is lowered like a
  `try` for a synthesized abort op, and the clause function takes the cell when the op can
  drop. This closes the `split_q10` gap, and with it ADR-0166's open item "a `with` installed
  inside a helper called under a `try`" for this shape. The drop landing calls
  `ax_region_unwind` exactly as the `try` landing does.
- *Exit.* Restore the thread-local (uninstall), then `v = post_k(v)` for each pending entry,
  newest first. The posts run in the install scope, so no region bracket is needed.
- **Functions that do not change:** every function that does not perform, and every performing
  function except as today's clones already require. Ordinary calls stay ordinary calls. Only
  installs whose clauses have a post or a drop path pay anything.

**Handler lookup.** Unchanged: static resolution at compile time (`@osh:` shadowing and
per-site clause functions). This is evidence passing in effect, with the install record as
the evidence. Directed performs (`c.op()`) reach the record through the capability value. The
nesting-mode directed handlers and the closure-captures-capability shapes that fall back today
(artex-jgnj, j8g4 p11) need only the record pointer in the capability, not a driver frame.

**Region-born values.** A post can capture an op argument born in a region that the body
closes before the `with` ends. Today the trail law (`ax_ms_rgchk`, `eval.ax::rgn_val_bad`)
kills that at run time. The same check applies at `@yield` to the post's captured values, with
the same message on both tiers. Promoting such values (copy-out, as `ax_region_unwind` does)
is a possible later relaxation.

**The interpreter (`eval.ax`).** It runs the same transformed AST, so the tiers cannot disagree
about what is pre and what is post. `eval_with` keeps a pending list in its frame entry. In
`perform_walk`, the arm that today calls `perform_ms` for a non-multi-shot, non-tail clause
evaluates the split clause instead:

- `@yield` pushes the post closure and returns the value;
- `@drop` returns the existing `$mcap(id, v)` signal, which unwinds to this install;
- `eval_with` folds the list after popping the handler.

`perform_ms`, `resume_ms` and the trail stay, for multi-shot only. The interpreter does **not**
need native segments for this (section 8, question 4).

**Second resume.** It cannot happen for a split handler: `resume` is syntax that the
transform consumes, once per path, and AX0027 rejects anything else. When first-class
continuations arrive (fibers), the continuation object carries the one-shot generation, and a
second `resume` dies with `error: a one-shot continuation was resumed a second time`, the same
text on both tiers. The prototype already prints it.

**`docs/reference/effects.md` afterwards.** Under "Native and interpreter tiers": a handler
whose operations are one-shot (the default `gr[0..1]`) runs the body once, whatever its
clauses do around `resume`. Code before an operation runs once, on both tiers, and the clause's
code after `resume` runs when the `with` block ends, innermost first. Only operations declared
with a ceiling above one (`gr[2]`, `gr[*]`) re-run the body. Item 11 of `pitfalls.md` narrows
to multi-shot.

## 4. What it fixes and what it does not

- **ADR-0157's replay hole is closed** for every one-shot handler: the body runs once, so a
  `lin` value used before a non-tail one-shot op is consumed once. The hole was "not refused
  because the handler is unknown inside the function", and it now needs no refusal at all.
  The **multi-shot refusal** (item 3: any graded use in a body that can reach a multi-shot op)
  stays, because it is about `gr[n]` ops.
- **ADR-0166's fallback list:**
  - "A replaying handler (non-tail ...) around a mutation, I/O, or a call the driver cannot
    re-run": native for one-shot handlers. It stays only for multi-shot.
  - "A `resume` inside a `while`/`for` in a clause": already a check error for one-shot ops
    (`q2`). Unchanged for multi-shot.
  - "Mixes abort ops with resumptive ones": native.
  - "Nesting-mode directed handlers, a closure capturing a capability under the driver":
    native for one-shot (no driver).
  - "A `with` inside a helper called under a `try`": closed for the split shape by the
    clause-takes-the-cell rule.
  - "A closure that performs, called away from its region": unchanged. This is the tail path's
    existing reach, and splitting inherits it.
- **Test units forcing the interpreter because of a replaying handler.** I could not count
  these without running the suite, which this lane may not do. The gate for each stage is: in
  the suite's pool logs, count the `note: not AOT-native` lines whose cause contains "resumes
  in non-tail position", before and after. Every one whose handler has only one-shot ops must
  disappear. `apps/ledger/tests/app_tests.ax` (17.4 s today) is the named canary.
- **Owned mode's drop problem.** Answered, not deferred:
  - No continuation object ever holds stack frames. On the drop path and on an outer abort
    through the `with`, the frames between the perform and the `with` unwind through the abort
    cell. The design pass already requires that unwind to run each frame's elaborated drop
    list, the same one `try` uses.
  - The pending posts are closures that own their captures. They are run once by the fold, or
    dropped with the install record when an outer abort skips the landing. The record is on
    the `with` frame's drop list.
  - So every owned value is dropped exactly once. The deferred-drop rule (design §6(c)) is
    needed only inside multi-shot extents, as the ruling says.
- **Stays on replay:** any handler with a `gr[n>1]` or `gr[*]` op. One more rule is needed for
  a perform of a split handler's op inside a multi-shot body. Replay would re-run its pre and
  push its post twice, so the multi-shot gate must treat that perform as not replay-safe; that
  is also the F1 fix.

## 5. The path to multi-shot later

Nothing here blocks it. Splitting is chosen per handler by the declared multiplicity;
multi-shot handlers keep replay until a real mechanism lands. Two routes:

- **Fibers plus segment copy.** Capture copies `[sp, hi)` of each segment in the chain to the
  heap, and a resume copies it back to a fresh segment at the **same virtual address**. That
  needs a fixed address per segment and one live instance at a time, which is OCaml-style
  multi-shot: a known constraint, and no clone can run concurrently with another. The
  alternative is relocating copies, which requires that nothing points into the stack. Today
  that is false: ADR-0169's slot allocas are local and fine, but `%mscaps` arrays, the
  abort-cell addresses and any alloca whose address is passed to a callee point into the
  frame. The conservative scan pins rather than moves, so it never helps relocation.
  Requirement on code: a stack-address escape audit, and "no stack address stored in the heap
  or in thread-locals inside a multi-shot body", checkable in the emitter.
- **ADR-0087 (B), explicit stack**, for multi-shot bodies only. Still valid, and wasm-portable.

**Ownership.** A copied continuation duplicates whatever owned values it holds. Rule: a body
that can reach a multi-shot op may hold across the op only `copy`-class values and `ref`
borrows of outer values (design §6(b)). An owned value live across such an op is refused at
check time.

## 6. Risks, ranked

1. **The transform's correctness** (the highest for the recommended design). This covers
   evaluation order, values captured by the post, `var`s in the clause, and code duplication
   across arms. Contained by a single implementation in `ast.ax` that both tiers use, a
   differential gate comparing each split handler against today's replay on replay-safe
   bodies (pure bodies must give identical answers), and a fuzz corpus of clause shapes (nested
   `if`/`match`, resume in call arguments, drop arms, and capture of pre-locals).
2. **Collector reachability of pending posts.** The record is a tracked cell reachable from a
   live SSA value. It is never only in thread-local memory, which is the 901670d lesson.
   Contained by a `AX_GC=1` collector-threshold sweep over the new unit tests, the way
   901670d found its bugs.
3. **Tail-call loss** (F2 class). Contained by not taking stack addresses in the install. The
   unit test is "a `with` with a non-tail handler inside a 10⁷-iteration loop, built binary,
   default 8 MB stack".
4. **The abort cell reaching clauses.** This is new code in a fragile area (the ADR-0166
   pitfalls item 9 crash). Contained by staging drop paths separately (stage 3).
5. **The self-compile.** The compiler declares no effects (grep confirms), so its emitted IR,
   performance and memory are unchanged. Only `llvm.ax`, `ast.ax` and `eval.ax` grow, so the
   re-bless is routine.

Fiber stage risks (when built):

1. **Collector root scanning across segments** is the highest. From the concurrent registry
   lane I need:
   - a segment table in `GcState`: lo, hi, saved sp, state;
   - the conservative-range scan as a function over an explicit range (it is nearly that today:
     `ax_gci_words`);
   - per-segment stack tops replacing the single cached top at slot 72;
   - an entry point that switches to the root stack before marking;
   - an allocation kind for segments (mmap'd, never in the malloc registry), so they are never
     swept or walked as cells.
2. **Platform dependence.** The switch is x86-64 SysV. aarch64 needs its own 20 lines; on
   other targets, a named build error ("first-class continuations need the x86-64 or aarch64
   runtime"), and wasm via the stack-switching proposal or `llvm.coro` colouring.
3. **Stack exhaustion.** Pool fixed-size segments (default 256 KiB, configurable), with guard
   pages and a named death from a `sigaltstack` handler (prototyped). The runtime has no signal
   handler today, so this would also name main-stack overflow.
4. **Signals and debuggers.** Async-signal handlers must not assume the main stack. gdb sees
   per-segment backtraces only; `.cfi` directives in the trampoline are a later nicety.

## 7. Staged plan

Each stage ships with the suite green, `scripts/rebuild-native.sh` at the fixpoint, the
re-bless rule applied, and the ADR-0152 tier gate clean.

1. **The split transform plus interpreter plus native, for handlers without a drop path**
   (about 600-900 lines across `ast.ax`, `eval.ax` and `llvm.ax`). Both tiers switch in the
   same commit, or the tier gate flags `q8`-like units. Tests: `s3`, `q7`, `q8`, `split_s3`'s
   expected output written as a unit; a side-effect count unit ("before" once); a
   replay-versus-split differential on pure bodies; a GC-threshold sweep; the 10⁷-iteration
   loop. Measured: `p_nontail1` and `p_nontailN` (target: under 50 ns per install+perform and
   linear in N); the interpreter `nontailN` 1000 (target: under 0.5 s); the count of
   interpreter-fallback notes.
2. **ADR and documentation.** A new ADR records the semantics: deep; posts at the `with` exit;
   F4's ruling. It supersedes ADR-0087's decision 3 for one-shot and amends ADR-0157's "Known
   holes". This lands with stage 1, per the conventions.
3. **Drop paths** (about 300 lines): `@drop` through the abort cell, clause functions taking
   the cell, `ax_region_unwind` at the landing, and mixed `Never`/resumptive handlers. Tests:
   `q5`, `q10`, `split_q10`, `s2`'s `with Drop`, and a region-abort RSS test like ADR-0166's
   (925 MB → 8 MB).
4. **Lift refusals and fallbacks.** ADR-0157's hole is documented closed. The F1 gate fix goes
   in for multi-shot. Directed handlers' record-in-capability. `apps/ledger` tests native:
   measured against 17.4 s. `effects.md` and `pitfalls.md` updated.
5. **Owned mode** (with that epic's drop elaboration): the install record and pending posts on
   the drop list; a test counting drops on fold, drop path and outer abort.
6. **The fiber runtime, when first-class one-shot continuations are wanted** (about
   600 lines of runtime and floor IR). The work, in order:
   - the switch and trampoline as floor IR;
   - the segment pool and guard pages;
   - the registry and the collector interface from the risk list;
   - a runtime self-test equivalent to `proto` modes `sem`/`drop`/`nested`/`gc`/`overflow`/
     `syscall`, with no language change;
   - then a `Cont` value type, its one-shot death, and generators as the first user.

   The interpreter gets real capture through the same runtime (it is native code), or by
   reifying its control stack.
7. **Multi-shot** (section 5), later.

## 8. Open questions for the owner

1. **Does clause splitting satisfy the ruling?** It is not stack capture, but it is a native
   one-shot implementation in which nothing is re-run. Every one-shot program the checker
   accepts today runs once, natively, on both tiers. *Recommend: yes. Build it now, and build
   fibers when first-class continuations are wanted.*
2. **First-class (stored, later-resumed) one-shot continuations: now or later?**
   *Recommend later*, as their own design (generators, async, schedulers). They need fibers,
   the cross-segment collector work, and a wasm answer, and they change the checker's rules.
3. **Handlers installed in a clause around `resume` (F4).** Today both tiers ignore them for
   the resumed body. *Recommend:* make `resume` under a clause-written `try`/`with`/region a
   check error now, which keeps every currently checked program meaning what it means today.
   Revisit when fibers give the textbook semantics.
4. **Should the interpreter run handled bodies on native segments?** *Recommend no* for
   one-shot: the shared transform is simpler and keeps the tiers aligned by construction.
   Revisit with fibers.
5. **Default segment size and growth** (fiber stage only). *Recommend* 256 KiB fixed with a
   guard page, a per-build override, and pooled reuse. No growth: copying breaks stack
   pointers and segmented stacks need tooling a clang-only build does not have.
6. **Deep or shallow.** Artex is deep (ADR-0045, verified by `s3`/`q7`/`q10`). *Recommend:
   keep deep.* Splitting relies on it, and shallow handlers can be added later as a separate
   form if a use appears.
7. **ADR-0087's C3 (wasm).** For fibers, *recommend* amending C3: machine-stack mechanisms are
   allowed on native targets with a named port path, as the collector already is.
   Splitting needs no amendment.
