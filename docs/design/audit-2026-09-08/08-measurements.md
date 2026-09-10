# Two measurements for the 2026-09-08 language audit — F1 (overflow check) and F2 (ghost effect)

*Measurement lane, 2026-09-09, HEAD `df31c70`. Answers the two items the audit §4b/§4c list as
**UNMEASURED before any signing**: (i) the ghost-effect cost on a hot `get` after evidence-passing,
(ii) the overflow check's cost on the int loop. Method is the house probe pattern from
`docs/design/optimization-frontier-options.md` §0 — /tmp probe programs, hand-edited LLVM IR
decomposition, medians, ratios vs `clang -O2` C — tightened from min-of-3-to-5 to **median of 5**
with a quiet-machine gate before **every** run. Nothing in the tracked tree was modified: every
variant below is either a `scripts/ax build` of a /tmp `.ax` file or a hand-edit of the `.ll` that
build emitted.*

---

## 0. Method

**Machine.** 32 cores, 122 GB, `Ubuntu clang version 21.1.8`, x86-64. `ulimit -s` = 16384 KB
(16 MB) in the measurement shell — relevant to Q2. Every probe invocation ran under
`timeout 300` + `ulimit -v 16000000`, stdout+stderr to a `.log`.

**Quiet gate.** Before *every one* of the five reps: `quiet.sh` polls for any process **named**
`axc`/`clang`/`clang-21`/`ld`/`lld`/`cc1`/`as`, or any `ax-test.sh` / `rebuild-native.sh` /
`bench/run.sh`, sleeping 5 s up to 10 times and aborting the measurement if the machine never goes
quiet. (The first draft matched on `pgrep -af`, which self-tripped on the checking shell's own
command line whenever that line contained the word `clang`; the fix is `pgrep -x` on process
names. Every median below was taken with the fixed gate.)

**Timing.** `/usr/bin/time -f '%e %M'`, 5 reps, median of the 5 wall times (and independently the
median of the 5 max-RSS values). Raw five-tuples are printed in full below — the spread is
≤ 0.03 s everywhere except `get_user_effect_chunk` (±0.05 s) and `q2b_ghost_chunk` (±0.05 s).

**The exact clang line.** From `compiler/selfhost/llvm.ax:6868` (`build_ll_at`, the line
`ax build` runs):

```
clang -O2 -Wl,--export-dynamic ${ll} ${rtarg}${gc_link_ll(stem, gc)} -o ${stem} -lm
```

with `rtarg` the emitted `<stem>.rt.ll` (or the cached `rt.o` compiled from it by
`clang -O2 -c`, llvm.ax:6824) and no `gc.ll` unless `AX_GC=1`. **Every hand-edited variant in this
document was linked with the literal line**

```
clang -O2 -Wl,--export-dynamic <variant>.ll <probe>.rt.ll -o <variant> -lm
```

— the same `-O2`, the same `--export-dynamic`, the same `.rt.ll` that the `ax build` of that probe
emitted, no GC (`AX_GC` unset = the shipped AOT default, ADR-0119). Baselines were **re-linked
through that same line** rather than reusing the `ax build` binary, so base and variant differ only
in the edited instructions. The C references are `clang -O2 <file>.c -o <bin>`.

**Interpreter-demotion check.** `ax build` prints a `note:` on stdout when it embeds the
interpreter. `grep -c 'note:'` on every build log in this study returns **0** — no variant
demoted; every timing here is native-tier. (Two variants failed in other ways; both are reported
below rather than quietly dropped.)

---

## 1. Q1 — what does an overflow check cost on the int loop?

### 1.1 The probe

`/tmp/artex-audit/meas/intloop.ax` — a typed `while` loop, a few dependent adds and one mul on
i64 locals, 1e9 iterations, sized so the as-emitted native form lands at ~0.94 s:

```artex
fn kern(n: i64) -> i64 {
    var i := 0
    var s := 0
    var t := 1
    while i < n {
        s := s + i
        t := t + i * 3
        i := i + 1
    }
    s + t
}
fn main() -> i64 { let r = kern(1000000000)  if r > 0 { 0 } else { 1 } }
```

Fixnum-safe by construction: at n = 1e9, `s` = 4.999...e17 and `t` = 1 + 3s = 1.5e18, so
`s + t` = 1.999999998e18 against the i63 ceiling 4.611e18 (2.3× headroom) and the *tagged* value
2t+1 = 3.0e18 against the i64 ceiling 9.22e18. **No check ever fires** in any variant — verified by
exit code: `ax_arith_die` calls `exit()` with a nonzero status, and all eight variants exit 0. The
C reference prints `1999999998000000001`, which is exactly 4s+1, the analytic answer.

### 1.2 What the emitter actually produces (the representation question)

`ll_addsub` (llvm.ax:50–59) emits `+`/`-` on tagged fixnums as **raw i64 arithmetic on the
tagged values**: `T(a+b) = T(a) + T(b) - 1`, i.e. two `add i64`. `ll_muldivmod` (llvm.ax:62+)
untags both operands (`ashr 1`), does the raw op, and retags (`shl 1` ; `or 1`). So the hot loop
is **tagged, not untagged** — the answer to "note which representation the hot loop actually
uses". The emitted `then4` block, verbatim (`intloop.ll`, before):

```llvm
then4:
%t5 = load i64, i64* %s.a
%t6 = load i64, i64* %i.a
%t7 = add i64 %t5, %t6          ; s + i     — tagged primary
%t8 = add i64 %t7, -1           ;           — tag fixup
%t10 = load i64, i64* %t.a
%t11 = load i64, i64* %i.a
%t12 = ashr i64 %t11, 1         ; untag i
%t13 = ashr i64 7, 1            ; untag the literal 3
%t14 = mul i64 %t12, %t13       ; i * 3     — untagged payload mul
%t15 = shl i64 %t14, 1          ; retag
%t16 = or i64 %t15, 1
%t17 = add i64 %t10, %t16       ; t + (i*3) — tagged primary
%t18 = add i64 %t17, -1         ;           — tag fixup
%t20 = load i64, i64* %i.a
%t21 = add i64 %t20, 3          ; i + 1     — tagged primary (T(1) = 3)
%t22 = add i64 %t21, -1         ;           — tag fixup
```

**The arithmetic is unboxed i64 SSA — but the loop is not call-free.** The loop *condition*
`i < n` emits `%t2 = call i64 @ax_ord_lt(i64 %t0, i64 %t1)`: `$loop$` helper params are seeded
**ORDERING-DYN (marker 5)** (llvm.ax:4190–4199), so every ordered comparison in a hoisted loop
helper routes through the total `@ax_ord_*` dispatcher — one opaque PLT call per iteration, in
*every* `while` loop in the language today. `ax_ord_lt` itself (rt.ll:10416) is the `ax_fix2`
fast-arm shape and inlines `ax_fix2` within `rt.ll`, so the call is cheap, but it is a call.

That mattered enough to measure the check **twice**: against the loop as it is emitted today, and
against a hand-edited loop whose condition is the inline `icmp slt` on the tagged values that
`ax_ord_lt`'s own fixnum arm computes (tag order is payload order: `2a+1 < 2b+1 ⟺ a < b`). The
second is the honest denominator for "what does the check cost on an unboxed int loop", because
the first hides a third of the check behind an opaque call.

### 1.3 The variants

All six arithmetic variants were generated by `gen_q1.py` from the *same* `intloop.ll`, and the
trap target is the **existing runtime death** `@ax_arith_die()` (rt.ll:1145, which ends in
`call void @exit(i32 ...)`) — declared `noreturn` at the use site and followed by `unreachable`,
which is what an emitter would do:

| tag | what is checked |
|---|---|
| `base` | nothing (as emitted) |
| `chkfull` | **every** `add i64`/`sub i64`/`mul i64` in the loop — 7 checks (6 adds + 1 mul), the literal reading of the brief |
| `chktag` | only the *tag-relevant* op — 4 checks (3 primary adds + the untagged mul), skipping the ±1 fixups and the retag |
| `chkexact` | one **correct** check per SOURCE-level op — 5 checks: each tagged add reassociated to a single `sadd.with.overflow(T(a), T(b)-1)`, and the tagged multiply given two (`smul` on the payload + `sadd(x,x)` for the retag doubling) |
| `*_icmp` | the same three, on top of the inline-`icmp` loop condition |

**Why `chkexact` exists.** `chktag` (checking the tagged primary add alone) is *cheap but not
exact*: `T(a)+T(b) = 2(a+b)+2` overflows i64 one step **before** `a+b` leaves i63, so it false-
positives at the extreme payload. The exact shape is one check over the whole tagged add,
`T(a) + (T(b)−1)` — the `−1` is always safe (if `2b+1` fits, `2b` fits) and folds into the
constant when the operand is a literal. `chkexact` is therefore the variant the ADR should quote:
**one correct trap per source-level arithmetic operation.**

The `chkexact_icmp` loop, after `clang -O2` (12 instructions, 5 `jo`):

```asm
.LBB9_1:                          # %then4
	leaq	-1(%r15), %r14        # T(i) - 1
	addq	%rax, %r14            # s + i - 1
	jo	.LBB9_8                   #   -> ax_arith_die
	sarq	%rax
	imulq	$3, %rax, %rax
	jo	.LBB9_8
	addq	%rax, %rax            # retag doubling
	jo	.LBB9_8
	addq	%rax, %rbx            # t + (i*3)
	jo	.LBB9_8
	addq	$2, %r15              # i + 1 (tagged)
	jo	.LBB9_8
	cmpq	%rcx, %r15
	jl	.LBB9_1
```

and the unchecked `base_icmp` loop it replaces (8 instructions, 0 branches besides the latch):

```asm
.LBB9_1:                          # %then4
	addq	%r15, %r14
	decq	%r14
	movq	%r15, %rax
	shrq	%rax
	leaq	(%rax,%rax,2), %rax
	leaq	(%rbx,%rax,2), %rbx
	addq	$2, %r15
	cmpq	%rcx, %r15
	jl	.LBB9_1
```

### 1.4 Raw times and medians

```
q1_c            0.00 0.00 0.00 0.00 0.00   (closed-formed — see the caveat)
q1_cbar         0.19 0.19 0.19 0.18 0.18
q1_base         0.94 0.93 0.94 0.94 0.93
q1_chkexact     1.14 1.14 1.13 1.14 1.13
q1_chktag       1.17 1.17 1.17 1.19 1.20
q1_chkfull      1.20 1.21 1.19 1.20 1.20
q1_base_icmp    0.37 0.37 0.37 0.37 0.38
q1_chkexact_icmp 0.56 0.56 0.56 0.57 0.56
q1_chktag_icmp  0.56 0.56 0.56 0.56 0.56
q1_chkfull_icmp 0.68 0.68 0.68 0.67 0.68
```

**Medians (1e9 iterations, s = wall, RSS = median max-RSS):**

| variant | median | RSS | vs its base | vs C |
|---|---|---|---|---|
| C, `clang -O2` (plain) | **0.00 s** | 1.71 MB | — | *loop solved to a constant* |
| C, `clang -O2` (+ empty asm barrier) | **0.19 s** | 1.67 MB | — | **1.00×** |
| **as emitted today** (`ax_ord_lt` condition) | | | | |
| base | **0.94 s** | 1.89 MB | 1.00× | 4.95× |
| + exact checks (5) | **1.14 s** | 1.73 MB | **+21.3 %** | 6.00× |
| + tag-only checks (4) | 1.17 s | 1.70 MB | +24.5 % | 6.16× |
| + every add/sub/mul (7) | 1.20 s | 1.70 MB | +27.7 % | 6.32× |
| **unboxed loop** (inline `icmp` condition) | | | | |
| base | **0.37 s** | 1.72 MB | 1.00× | 1.95× |
| + exact checks (5) | **0.56 s** | 1.74 MB | **+51.4 %** | 2.95× |
| + tag-only checks (4) | 0.56 s | 1.92 MB | +51.4 % | 2.95× |
| + every add/sub/mul (7) | 0.68 s | 1.76 MB | +83.8 % | 3.58× |

### 1.5 The bonus question — vectorization

Scanned the `clang -O2 -S` output of every variant for vector registers and packed adds:

| variant | `%xmm`/`%ymm` **in the loop** | `paddq`/`vpaddq` | `jo` |
|---|---|---|---|
| every Artex variant, checked and unchecked | 0 | **0** | 0 / 4 / 5 / 6 / 7 |
| C reference (barrier) | 0 | **0** | — |

**Nothing vectorizes here, checked or unchecked** — so on *this* shape there is no vectorization
loss to fear: the tag ops and the serial `s`/`t` dependence already keep the vectorizer out, and
`clang -O2` does not vectorize the C twin either. (The 30 `%xmm` hits reported by a whole-file
grep are in `main`/print paths, not the loop.)

**But the risk is real one step out**, and a five-line C probe pins it:

```c
long sum_plain(long *a, long n){ long s=0; for(long i=0;i<n;i++) s+=a[i]; return s; }
long sum_checked(long *a, long n){ long s=0; for(long i=0;i<n;i++){ if(__builtin_add_overflow(s,a[i],&s)) __builtin_trap(); } return s; }
```
`clang -O2`: `sum_plain` → **4 `paddq`, 10 vector regs**. `sum_checked` → **0 `paddq`, 0 vector
regs, 1 `seto`**. An integer sum reduction over an array — the canonical shape that *does*
vectorize — loses vectorization **entirely** when the per-element check is added. That is a
ceiling on what an untagged/unboxed int path (the F1(a)/mk35 direction) could ever recover once
trapping is unconditional.

### 1.6 Q1 verdict

> **On the loop the compiler emits today, one correct overflow trap per source-level arithmetic
> op costs +21 % wall (0.94 s → 1.14 s at 1e9 iterations); checking naively — every `add`
> including the tag fixups — costs +28 %. On a loop whose condition has been unboxed to an inline
> `icmp` (the F1(a) destination), the same exact checking costs +51 % and the naive version +84 %.
> That is 1.5–5× the audit's "0–~15 %" estimate and it should be written into F1 as such.** The
> asymmetry is the point: the check is not expensive in absolute terms — ~0.2 ns/iteration, five
> `jo`s on a 12-instruction loop with perfect branch prediction — it is expensive *relative to*
> how little else a tight int loop does, so the better the loop gets, the worse the check looks as
> a percentage. Two consequences for the ADR. (1) **Check placement is worth ~6 points**: the
> reassociated `T(a) + (T(b)−1)` form is both exact and 3 points cheaper than checking primary and
> fixup separately — the emitter should never emit two checks for one `+`. (2) **The check is not
> where the int loop's money is.** The same loop pays *more* for `ax_ord_lt` on the condition
> (0.94 s vs 0.37 s — the opaque call costs +154 %, 2.5× the exact check's +21 %) than it would
> ever pay for trapping. Typing the loop-header comparison, not skipping the overflow check, is
> the int-loop optimization. F1(d)'s proof-elision rung buys back at most the 21–51 %; the
> `ax_ord_lt` seam is worth more and nobody is asking for it.

---

## 2. Q2 — is a ghost effect on a hot `get` free after evidence-passing?

### 2.1 The first finding, before any timing: unhandled-at-main does not build

The signed F2(e) posture is *"partial ops PERFORM a ghost Fail-class effect whose unhandled-at-main
default is the named death"*. Written literally — `hot()` performs `opt_fail`, `main` calls it with
no `try` — the program **does not compile**:

```
error: `main` reaches an effect op with no enclosing handler — the fn has no native form
(neither this region's handler, an outer region, nor a `try` handles the op; handle it or
drop the perform). See artex-5ccu, artex-17n0.
```

So the `get_ghost.ax` (unhandled) arm of this study **could not be built and has no timing**.
Today "unhandled at main" is a *front-end refusal*, not a named death. F2(e) as signed requires a
new lowering — an implicit outermost handler at `main` whose clause is the named death — that does
not exist. This is a prerequisite, not a detail: without it every `get` call site in the language
would need a `try`.

### 2.2 The probes

Four `.ax` files, all 300M iterations over a 1000-element list, all built with `ax build`, all
native (`grep -c 'note:'` = 0 on every build log):

- **`get_plain.ax`** — `s := s + get(xs, i % n)`, today's sentinel-answering partial op.
- **`get_guard.ax`** — the **control**: `getx(xs,i) = if i < len(xs) { get(xs,i) } else { 0 - 1 }`,
  a helper with a never-taken miss path that answers a sentinel. No effect.
- **`get_user_effect.ax`** — **byte-identical to `get_guard.ax` except the miss path performs**
  `ghost oob(i)` and the handler sits at `main`, outside the hot loop. The delta between these two
  *is* the evidence-passing cost, with nothing else moving.
- **`get_optonly.ax` / `get_ghost_handled.ax`** — the Option-idiom pair
  (`unwrap_or(get_opt(..),0)` vs `unwrap(get_opt(..))`), which isolate the Option machinery from
  the effect inside it. Reported separately in §2.6 because they are allocation-dominated.

### 2.3 What evidence-passing actually puts in the loop

`get_guard`'s hot block — 2 calls, no evidence, and the tail self-call in tail position:

```llvm
then4:
%t14 = call i64 @ax_getx(i64 %t6, i64 %t13)
%t15 = add i64 %t5, %t14
%t16 = add i64 %t15, -1
...
%t28 = call i64 @ax_$loop$hot$1(i64 %t23, i64 %t24, i64 %t25, i64 %t26, i64 %t27)
store i64 %t28, i64* %res4
br label %end4
```

`get_user_effect`'s hot block — the same code plus exactly three things:

```llvm
define i64 @ax_$loop$hot$1$ab$2(i64 %p0, ..., i64 %p5) {   ; (1) an extra i64 EVIDENCE PARAM
then4:
%t6  = load i64, i64* %$ab.a
%t15 = call i64 @ax_getx$ab$3(i64 %t7, i64 %t14, i64 %t6)  ; evidence passed by value
%t16 = ashr i64 1, 1                                       ; (2) the ABORT-FLAG POLL:
%t17 = inttoptr i64 %t6 to i8*                             ;     load [$ab + 0]
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
%t20 = load i64, i64* %t19
%t21 = icmp ne i64 %t20, 0
br i1 %t21, label %abret22, label %abcont22
abret22:
ret i64 1
abcont22:
...
%t37 = call i64 @ax_$loop$hot$1$ab$2(...)                  ; (3) the SAME POLL again, after the
%t38 = ashr i64 1, 1                                       ;     loop helper's tail SELF-CALL
...
br i1 %t43, label %abret44, label %abcont44
abret44:
ret i64 1
abcont44:
store i64 %t37, i64* %res4
```

**Per-iteration call count in the loop block:**

| probe | calls in `then4` | transitive calls / iter | allocations / iter | `ax_perform` | closure alloc | handler frame push/pop |
|---|---|---|---|---|---|---|
| `get_plain` | 3 (`ax_ord_lt`, `ax_get`, `ax_arith_add`) | 3 | 0 | 0 | 0 | 0 |
| `get_guard` | 2 (`ax_ord_lt`, `ax_getx`) | 4 (+`ax_len`,`ax_get`) | 0 | 0 | 0 | 0 |
| `get_user_effect` | 2 (`ax_ord_lt`, `ax_getx$ab$3`) | 4 | **0** | **0** | **0** | **0** |
| `get_ghost_handled` (Option) | 3 (`ax_ord_lt`, `ax_get_opt`, `ax_unwrap$ab$3`) | ~9 | **~3 cells** (`ax_str_new` ×2 + `ax_ctor`) | 0 | 0 | 0 |

So the *mechanism* answer is the good one the ADR hoped for: evidence-passing puts **no
`ax_perform`, no closure allocation, no handler-frame push/pop and no heap allocation** in the
loop. It puts **one extra i64 argument and one load + compare + branch per performing call site**.

### 2.4 The second finding: the poll after the tail self-call destroys the loop

The abort poll emitted *after the `$loop$` helper's self-call* takes that call out of tail
position. `clang -O2`'s tail-call elimination — which is what makes every Artex `while` a loop
(gc.ax:13, jit.ax:50) — then does not fire, and the `while` becomes real recursion:

```asm
; get_guard (control)                 ; get_user_effect
.LBB10_2:  # then4                    .LBB21_6:  # then4
	callq	ax_len@PLT                     callq	ax_len@PLT
	callq	ax_ord_lt@PLT                  callq	ax_ord_lt@PLT
	callq	ax_get@PLT                     callq	ax_get@PLT
	...                                    callq	ax_$loop$hot$1$ab$2@PLT   <-- a real CALL
	jmp	.LBB10_2                           ...                             (no jmp; recursion)
```

Consequence, measured: **the flat 300M-iteration `get_user_effect` SIGSEGVs (exit 139).** A
bisect on the iteration count puts the ceiling **between 200,000 (exit 0) and 400,000 (exit 139)**
on a 16 MB stack — roughly 50 B per frame, so ~**125,000 iterations on the 8 MB default stack.**
Any hot loop that calls a partial op would blow the stack. All the flat effect/Option variants
initially timed in this study exited 139 for this reason; those numbers were discarded and the
probes rewritten as an outer `while` over 100k-iteration chunks (`*_chunk.ax`), with the
non-performing control chunked **identically** so the comparison stays honest.

This is a defect of the evidence-passing lowering, not a property of effects: the poll is only
needed on the *return* path of a call that could have set the flag, and the loop helper's self-call
is a tail call whose caller has nothing left to do. It should be filed. (No bead created — this
lane is measurement-only per its brief.)

### 2.5 Raw times and medians

```
get_plain              0.97 0.98 0.97 1.00 0.97
get_guard              0.98 0.98 0.97 0.96 0.97
get_guard_chunk        0.90 0.90 0.90 0.90 0.90
get_user_effect_chunk  2.21 2.28 2.25 2.30 2.24
q2_guard_ref           0.96 0.97 0.96 0.96 0.96
q2_ue_argonly          1.33 1.31 1.29 1.29 1.29
q2_ue_notailpoll       1.07 1.08 1.07 1.07 1.08
```

**Medians — 300M iterations, `get` over a 1000-element list:**

| variant | median | RSS | vs control | what it is |
|---|---|---|---|---|
| `get_plain` | 0.97 s | 1.70 MB | — | bare `get`, today's sentinel op |
| `get_guard` / `q2_guard_ref` | **0.96 s** | 1.74 MB | **1.00×** | the control: same helper, sentinel miss path, **no effect** |
| `q2_ue_argonly` *(hand-edited)* | 1.29 s | 1.89 MB | +34 % | evidence param threaded, **both polls deleted** — see caveat |
| `q2_ue_notailpoll` *(hand-edited)* | **1.07 s** | 1.69 MB | **+11.5 %** | evidence param + the **call-site poll**, self-call poll deleted so **TCO is restored** |
| `get_guard_chunk` | **0.90 s** | 1.95 MB | 1.00× | the chunked control (3000 × 100k) |
| `get_user_effect_chunk` | **2.25 s** | 8.10 MB | **+150 %** | **as the compiler emits it today** — evidence param + both polls, **no TCO** |
| `get_user_effect` flat 300M | *SIGSEGV* | — | — | stack overflow; TCO lost (§2.4) |

The two hand-edited variants decompose the 2.5× as follows. Deleting *only* the poll after the
self-call restores tail-call elimination and the cost collapses from **+150 % to +11.5 %** — so
**~92 % of the measured ghost-effect tax is the lost loop, and ~8 % is the evidence argument plus
the per-call-site poll.** ⚠ `q2_ue_argonly` (1.29 s) is *slower* than `q2_ue_notailpoll` (1.07 s)
despite doing strictly less work; both `.s` files have the identical call set and the difference is
basic-block layout / branch-prediction luck after `clang -O2` re-laid out the smaller function. It
is reported for completeness and **should not be read as "the poll is free"**; the meaningful
bound is `notailpoll`, +11.5 %.

### 2.6 The Option/`OptFail` idiom, measured separately (20M iterations)

The closest *existing* ghost-effect shape — `unwrap(get_opt(xs, i))` with `OptFail` — cannot
answer the F2 question cleanly, because `get_opt` and `unwrap` are dominated by machinery that has
nothing to do with the effect: `Some(v)` costs an `ax_str_new("Some")` **plus** an `ax_ctor` cell,
and the polymorphic `unwrap`/`unwrap_or` re-materialize a constructor-name `Str` per match arm
(`ax_str_new` + `ax_is_variant` + `ax_field`). ~3 heap cells per iteration, never freed under the
AOT default. At 300M iterations `get_optonly` reached **16 GB RSS and died against the 16 GB
`ulimit -v`** (exit 139) — reported here rather than dropped. Re-measured at 20M:

| variant | median | RSS | vs plain | what it is |
|---|---|---|---|---|
| `q2b_plain` | **0.06 s** | 1.70 MB | 1.00× | bare `get` |
| `q2b_guard_chunk` | 0.06 s | 1.76 MB | 1.00× | sentinel helper, chunked |
| `q2b_ue_chunk` | **0.15 s** | 7.84 MB | **2.5×** | user ghost effect, chunked — reproduces §2.5 at 1/15 the scale |
| `q2b_optonly` | **2.17 s** | **3.75 GB** | **36×** | `unwrap_or(get_opt(..))` — Option idiom, **no effect at all** |
| `q2b_ghost_chunk` | **2.40 s** | **3.76 GB** | **40×** | `unwrap(get_opt(..))` — Option idiom **+ `OptFail`** |

Read the last two together: **the Option idiom costs 36× on this loop and the ghost effect inside
it adds a further 10.5 %.** The `_opt`-twins half of the signed F2 lean is, on today's runtime, by
far the most expensive of the three mechanisms — and it is expensive for reasons (`ax_str_new` per
constructor tag, `ax_ctor` allocation, never-free) that are pure implementation, not semantics.

### 2.7 Q2 verdict

> **In principle: nearly free — one extra i64 argument and one load/compare/branch per performing
> call site, with no `ax_perform`, no closure, no handler frame and no allocation in the loop.
> Measured that way (poll present, loop still a loop) it is +11.5 %. In practice today: not free —
> the shipped lowering is 2.5× (0.90 s → 2.25 s) and, flat, it SIGSEGVs.** The gap between the two
> is one instruction sequence in the wrong place: the abort-flag poll emitted *after* a `$loop$`
> helper's tail self-call takes the call out of tail position, `clang -O2` stops eliminating it,
> and the `while` loop silently becomes recursion that overflows a 16 MB stack somewhere between
> 200k and 400k iterations (~125k on the 8 MB default). Every hot loop that touches a partial op
> under F2(e) would hit this. So: the answer to "is a ghost effect on a hot `get` free after
> evidence-passing?" is **"the design is, the current lowering isn't"**, and F2(e) is signable only
> with two prerequisites named in the ADR — (1) the missing implicit outermost handler at `main`
> (today unhandled-at-main is a compile error, not a named death, §2.1), and (2) suppressing the
> abort poll on a loop helper's tail self-call so `while` stays a loop. Both are local fixes to the
> ADR-0133 lowering. Note also which of the three signed F2 mechanisms is actually costly: the
> ghost effect is 11 %, the refinement elision is free by construction, and the `_opt` twins —
> Option/`Some`/`unwrap` — are **36×** and 3.75 GB at 20M iterations under the never-free default,
> which is an F2/F5 interaction the ADR should acknowledge rather than a reason to avoid Option.

---

## 3. Caveats that could change the ADR

1. **The overflow check is 1.5–5× more expensive than §4b's estimate.** F1(a) says "0–~15 % on the
   1.28× int loop, bench-measured"; measured here it is **+21 %** as emitted and **+51 %** on the
   unboxed loop the language is heading toward, for exact per-source-op checking. The estimate
   should be restated before it is quoted in an ADR.
2. **Vectorization loss is real but does not bite today.** No Artex int loop vectorizes now
   (tag ops + the `ax_ord_lt` call), so the check costs nothing in vector width *at present* — but
   the C probe shows a vectorizable integer reduction goes from 4 `paddq` to zero when a per-element
   check is added. Whatever an unboxed int path could win from vectorization, unconditional
   trapping forecloses. F1(d)'s proof-elision rung is the only thing that gets it back.
3. **F2(e) unhandled-at-main is not implemented.** It is a front-end error today
   (`artex-5ccu`, `artex-17n0`), not a named death. Signing F2(e) commits to writing that lowering.
4. **The evidence-passing abort poll defeats tail-call elimination on `$loop$` helper self-calls.**
   A performing hot loop is unbounded recursion: SIGSEGV between 200k and 400k iterations on a
   16 MB stack. This is the single largest number in the study (2.5× vs 11.5 %) and it is a bug,
   not a cost. Worth a bead.
5. **A measured variant blew the memory cap.** `get_optonly` at 300M reached 16 GB RSS and died
   against `ulimit -v` — the never-free AOT default (F5) meeting the Option idiom. It was
   re-measured at 20M; the 300M number does not exist. This is direct evidence for F5(a).
6. **One hand-edited variant is anomalous.** `q2_ue_argonly` (strictly less work) times slower
   than `q2_ue_notailpoll`; the cause is post-`-O2` block layout, not the removed instructions.
   The +11.5 % figure comes from `notailpoll` and is a conservative upper bound.
7. **No variant was demoted to the interpreter** (`grep -c 'note:'` = 0 across every build log),
   so every median above is a native-tier number.
8. **C ratios are anchored on the barrier build.** `clang -O2` solves the plain affine C loop to a
   constant (0.00 s); the ratio column uses the `__asm__ volatile("" ::: "memory")` twin, which
   does the arithmetic. Artex has no bitwise ops to build a non-affine kernel with, and adding a
   `%` would have put a divide in the loop and hidden the effect being measured.

---

## 4. Files

All under `/tmp/artex-audit/meas/`: probes `intloop.ax` `intloop.c` `intloop_bar.c` `vec_probe.c`
`get_plain.ax` `get_guard.ax` `get_user_effect.ax` `get_ghost.ax` (does not build) `get_optonly.ax`
`get_ghost_handled.ax` `*_chunk.ax` `q2b_*.ax`; the IR variant generator `gen_q1.py`; the harness
`quiet.sh` `time5.sh`; logs `build_*.log` `cc_*.log` `q1_times.log` `q2_times.log`.
