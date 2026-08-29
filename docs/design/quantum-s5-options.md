<!-- opus-4.8 · 2026-08-28 · context: epic artex-3pai S5 (the NATIVE vec-backed statevector
     simulator) — S1–S4 landed (Complex + phase gates, quantum.ax), S5 was gated on artex-vrdb
     which ADR-0135 closed. Standing on ADR-0135 (buffer floor: birth-locality, tail-resumptive-
     over-buffers native), ADR-0136 (the Vec/Mat pack, L2/L9 born-local kernel discipline),
     ADR-0139/0140 (per-with-site handler specialization). Produced at HEAD 0441a00 (tree dirty:
     selfhost WIP unrelated) WITH probes — /tmp/s5-probes/p1..p5, run via `scripts/ax <check|run|
     emit>` under `( ulimit -v 16777216; timeout 300 ... )`. Headline probe results: a strided
     born-local gate kernel driven by an S4-shaped tail-resumptive handler runs FULLY NATIVE (p2:
     exit 0, correct X-swap physics, ZERO surviving ax_eff); `Vec[f32, 2*N]` is a legal dim term
     (p1) BUT nat inference cannot recover A from a `2*A`-typed argument at a generic call site
     (p5) while bare `Vec[f32,N]` inverts cleanly (p4) — the fact that decides F1. -->

# Quantum S5 — the native statevector simulator, the options brief (epic `artex-3pai`, S5)

*A pre-ADR decision brief. Sibling of `graph-capture-options.md` and `linalg-pack-options.md`;
input to the probe-based critic pass and then the owner's 1-by-1 fork walkthrough. The charter:
lower S4's interpreted boxed-f64/dict statevector (`lib/std/quantum.ax`) onto the ADR-0050/0051
raw f32 buffer floor — native gate kernels, arity-disciplined at check, the same physics pins —
WITHOUT touching the S4 struct-of-f64 path (the physics spec stays) and WITHOUT the gr[*] branching
simulator (that is S6). NOT: a new effect surface (S4's `effect Quantum` is reused verbatim), true
randomness, or in-place gates (lin ownership horizon).*

**Motivation, one sentence.** S4's simulator is the interpreter's home tier by construction — every
amplitude is a boxed-f64 `Complex` struct under a dict key `"a<i>"` (quantum.ax:72-77), fn-call
results carry no dyn-arith evidence natively (the artex-ipua class, quantumdyn_tests.ax:2-7) — and
ADR-0135 proved the one thing S5 needs is now true: a tail-resumptive `with` over `mem_alloc`/
`load_f32`/`store_f32` compiles away to native (probe p1 there, restated below as p2 here).

---

## 0. On the table, already made, deferred

**On the table (this brief):** F1 the state representation (interleaved vs two-parallel vs
struct-of-Complex); F2 gate application as born-local strided kernels; F3 the handler surface (S4's
ops over native kernels); F4 measurement / probabilities / the PRNG question; F5 the S4 boundary +
parity + scale; F6 the S6 line.

**Already made, and this brief conforms to it:**
- **Tail-resumptive one-shot `with` over buffer intrinsics is native** (ADR-0135 V1/V5;
  `ll_with_oneshot`, llvm.ax:2442-2444) — confirmed here, p2, for the exact S4 gate-op shape.
- **v1 kernels are fresh-allocating, never mutate inputs** — that discipline IS ADR-0135's
  fresh-store/birth-locality condition that keeps buffer code driver-native (ADR-0136 L2). In-place
  gates wait for lin ownership. Non-negotiable.
- **Dims are TERMS on the Z3-free floor** (ADR-0129): `+`/`*` are linear and stay decidable; there
  is NO exponential — `2^n` is not a nat term (dims_multi's flat bound is the axis product,
  typeck.ax:657-659). The amplitude count is the honest nat, not the qubit count.
- **The S4 physics is the spec.** The struct-of-f64 `Complex` core (quantum.ax) and its pins
  (quantumdyn_tests.ax) do not move; S5 is a second backend behind the same `effect Quantum`.

**Deferred, explicitly (the "S5 does NOT do" list):** the gr[*] branching / multi-outcome simulator
(S6 — needs artex-cvgn's clause-replay counts + parameterized handler state); in-place gates (lin
ownership); true entropy (the LCG is the sampling source, §F4); a rank-generic `Tensor` amplitude
type (ADR-0136 F2 defer); QPU / device placement (`with QPU {}` — the L3 horizon).

---

## F1 — the state representation (the fork the probes settle)

Three shapes for 2^n complex amplitudes on an f32-only floor (the pack has NO struct-element arrays —
`Vec` is a raw f32 buffer, vec.ax:15-17; a `Vec[Complex,N]` does not exist and is not v1):

- **(a) interleaved `Vec[f32, 2*A]`** — amp i at floats `[2*i]=re, [2*i+1]=im`. Best locality (one
  buffer, the pair adjacent). **`2*A` IS a legal dim term** (probe p1: `fn qamps[N](a: Vec[f32,2*N])`
  checks `ok`). **But nat inference is one-directional**: a generic kernel recursing over a
  `2*A`-typed argument CANNOT recover `A` — probe p5 fails `AX0005: cannot infer nat A ... no
  argument carries its dim`, even with an explicit `i64 a` also passed. The solver inverts bare
  params, not `2*A`. So interleaved forecloses evidence-threaded generic kernels — the very shape
  ADR-0135 promised S5.
- **(b) two parallel `Vec[f32, A]` (re, im)** — bare `A`, so inference inverts cleanly (probe p4:
  bare `Vec[f32,N]` recursion checks `ok`). Kernels stay `[A]`-generic and evidence-threaded. Cost:
  two births per gate, two loads/stores per complex op, slightly worse locality. A `struct QState[A]
  { re: Vec[f32,A], im: Vec[f32,A] }` (X3 nat-param struct, typeck.ax:447) carries the arity as the
  type index and hands each field to a bare-`A` kernel.
- **(c) interleaved with the buffer nat = the raw FLOAT count `F` (= 2A), amplitudes by convention** —
  bare `F`, inference works, one buffer, good locality; but the amplitude count `A = F/2` and the
  qubit count `n` are NOT type-level facts (convention + runtime check), weakening the arity story to
  a comment.

**Recommendation: (b), two parallel `Vec[f32,A]` under a `struct QState[A]`.** It is the only shape
that keeps BOTH the check-time arity discipline (A is a real nat param, born from the struct) AND
evidence-threaded generic kernels (bare-A, p4-clean) — the two things the charter asks for. The
locality cost is real but second-order at teaching scale (§F5). `A` (amplitude count) is the nat;
`A = 2^n` is held by the birth path and a runtime check — state this boundary loudly, it is the one
honest gap (the checker cannot prove `A = 2^n`, no exponential on the floor). Interleaved (a) is the
tempting shape and the probe kills it for generic kernels; keep it named as the in-place/locality
target once lin ownership lets a single-buffer kernel drop the inference need.

## F2 — gate application as born-local strided kernels

A 1-qubit gate on wire `k` is: for each basis pair `(i, i+2^k)` with bit-k of `i` zero, apply the
2×2 complex matrix — exactly the interpreter walk (qsim_h, quantum.ax:108-121; the CNOT permutation
:174-185). Natively this is a strided born-local loop, fresh output buffer per gate (in-place is
FORBIDDEN — no lin ownership, ADR-0136 L2; the fresh buffer IS the birth-locality license that keeps
it driver-native). **Probe p2 built exactly this** — an X-gate as a strided swap into a fresh
`mem_alloc`'d buffer — and it ran native, exit 0, correct physics. The stride `2^k` is computed by
the existing `qs_pow2` doubling loop (quantum.ax:63-68; no integer-pow builtin, unchanged). The
kernel shape mirrors `matmul`'s evidence-threaded recursion (mat.ax:44-52) since a `for`-statement's
hoisted helper cannot thread nat evidence (the ADR-0129 v1 limit, mat.ax:9-11) — so gates are
spelled as tail recursions over `A`.

**Cost, stated honestly:** fresh-buffer-per-gate is `2·A` f32 copies per gate (both re/im buffers
under F1(b)) — `O(A)` per gate, `O(depth·A)` per circuit. Fine at teaching scale; the transient
doubles live memory for one gate. **Recommendation: fresh-buffer strided kernels, one born-local
recursion per gate family** (H, X, phase=Z/S/T/rz, CNOT), re/im as two buffers. The in-place want
(halve the copies, single buffer) is the first thing the lin-ownership horizon buys — name it, don't
build it.

## F3 — the handler surface (S4's ops, native kernels behind them)

S4's gates are already handler ops (`effect Quantum`, quantum.ax:42-51; the `Sim` handler's clauses
are all tail-resumptive, :56-65). S5 is the SAME effect surface with a native handler whose clauses
call the F2 vec kernels instead of the dict kernels — no new ops, no new effect. This is the
ADR-0136 X4 adjoint-clause precedent (clauses calling dim-generic kernels) and ADR-0135's
tail-resumptive-over-buffers finding composed. **Probe p2 IS this composition in miniature** — an
`effect QGate { xg(...) }` + tail-resumptive `Sim` handler whose clause calls a strided
`mem_alloc`/`store_f32` kernel — and it emits ZERO `ax_eff` calls (native, compile-away). **Caveat
carried from ADR-0135 critic c5:** the nativeness holds while the region is top-level or
evidence-passed all the way down; nesting the gate region inside ANY driver-lowered (non-tail /
multi-shot) `with` re-closes the cliff. S5's `with Sim { circuit }` is top-level — safe — but a
future gr[*] `with Branch { with Sim {...} }` (S6) is exactly the nesting that demotes. Record it.

**Recommendation: reuse `effect Quantum` verbatim; a native `SimVec` handler** whose clauses call the
F2 kernels; keep the S4 `Sim` (dict) handler alongside as the interpreter-tier reference. Both are
one program body under two handlers — the ADR-0135/graph-capture thesis, now spanning tiers.

## F4 — measurement, probabilities, and the PRNG question

Probabilities are `|amp|²` sums — a vdot-class reduction with f64 accumulation FREE (the float model:
`load_f32` widens f32→f64, vec.ax:50-57; qsim_p0's marginal, quantum.ax:189-198). Collapse +
renormalize is another born-local kernel (a fresh renormalized state, quantum.ax:217-230). **The PRNG
is NOT a gap** — the sampling source already exists and is native-trivial: `qs_rand01` is a seeded
glibc LCG (`(seed*1103515245 + 12345) % 2147483648`, quantum.ax:207-211), pure i64 mul/add/mod, and
determinism-by-seed is LOAD-BEARING (every physics pin replays exactly, quantumdyn_tests.ax:108-112).
The seed lives in a companion `i64` cell on `QState` (NOT in the f32 buffer). **The only named gap is
true entropy** (no `getrandom`/`/dev/urandom` binding exists — grep clean), which S5 deliberately does
not want: a teaching simulator whose tests replay is the point.

**Recommendation: measurement = p0 reduction (f64 acc) + LCG draw + collapse/renormalize kernel**, the
seed a struct field; the deterministic-by-seed model is kept, not fixed. The `be_something_else`
distribution-as-value posture (probabilities returned as data) is the S6 branching precedent — note
it, don't build it.

## F5 — the S4 boundary, parity, and scale

The S4 struct-of-f64 path STAYS (the physics pins are the spec, quantumdyn_tests.ax). S5's acceptance
is the SAME circuits' amplitudes matching S4. **The ε honesty:** S4 is a struct of two f64 fields, S5
is two f32 buffers — same arithmetic modulo the f64→f32 narrowing on store. Expect a bounded f32
tolerance, NOT bit-exact (the pins that are dyadic-exact in f64 — `i·i=-1`, `HSSH` measuring 1 with
the |0⟩ amplitude exactly 0 — stay exact in f32 too; the `1/√2`-rounding pins carry ~1e-7 f32 error
vs S4's ~1e-16, so `qd_near`'s 1e-9 tolerance must widen to ~1e-6 for the S5 twin). State the ε; do
not claim bit-parity across the storage-width change.

**Scale:** S4 is per-amplitude boxed structs under dict keys (teaching scale, `n` a handful). S5's
native buffers hold `A = 2^n` amplitudes × 2 floats × 4 bytes = `8·2^n` bytes (both re/im buffers):
`n=10` → 8 KB, `n=15` → 256 KB, `n=20` → 8 MB, `n=24` → 128 MB, doubled transient per gate. So S5
reaches `n≈20` comfortably, `n≈24` at the edge — a real jump over S4, still a teaching/lab simulator,
not a HPC statevector engine (that wants the F1(a) in-place + the ADR-0136 L8 BLAS seam).

## F6 — what S5 deliberately leaves to S6

The gr[*] branching simulator — measurement as a MULTI-outcome fork rather than one seeded draw —
needs two things S5 does not have: artex-cvgn's clause-replay-count coherence (a branching handler
replays its continuation per outcome; the tail-vs-non-tail side-effect-count gap, interp 3× vs native
2×, is still open) AND parameterized handler state (the branch amplitudes must ride the handler, not a
caller-owned cell — the recorded S6 need, quantum.ax:27-29). Both are precisely the F3 nesting cliff:
a `with Branch { with SimVec {...} }` demotes SimVec off the native tier (ADR-0135 c5). S5 stays
single-outcome, deterministic-by-seed, top-level — and hands the branching fork, whole, to S6.

---

## Proposed ladder (each slice gated: rebuild-native + ax-test + re-bless where selfhost/codegen moves)

1. **S5.1 — the carrier:** `struct QState[A] { re: Vec[f32,A], im: Vec[f32,A], seed, n }`, birth
   primitive (`qvec_new(n)` allocating `A = 2^n` via the qs_pow2 doubling), the amplitude-list
   boundary (an `as Vec`-style coercion for test fixtures / the S4 amplitude comparison). Bare-A,
   p4-clean.
2. **S5.2 — the gate kernels:** born-local strided recursions for H, X, phase (Z/S/T/rz), CNOT — re/im
   two-buffer, f64 accumulation, fresh buffer per gate (p2-shaped). Unit-pin against S4 amplitudes
   within the §F5 f32 tolerance.
3. **S5.3 — measurement:** p0 reduction + LCG draw (seed field) + collapse/renormalize kernel.
4. **S5.4 — the native handler:** `SimVec for Quantum` (S4's effect verbatim), tail-resumptive clauses
   calling S5.2/S5.3 (p2 proves native, zero ax_eff). The parity demo: `bell`/`ssz`/`t4z` under
   `SimVec` matching their `Sim` outcomes.
5. **File, don't build:** the interleaved-in-place variant (lin-ownership horizon), the S6 branching
   fork (cvgn + parameterized state), the entropy source.

## What the critic should fire at

1. **F1 inference (p5) — is it really unrecoverable?** Confirm no dim-solver path inverts `2*A` (read
   `infer_args`/the nat-unify site, typeck.ax:786-810/406-410) and that a bare-A struct FIELD
   projection (`s.re : Vec[f32,A]`) actually re-infers A at a generic call (p4 proves the direct
   param; the struct-field carrier is claimed, not probed).
2. **F5 tolerance — is any S4 pin f32-fragile?** The `HSSH`/`T⁴` determinism relies on the |0⟩
   amplitude being exactly 0 after interference; re-derive that the f32 rounding of two `1/√2` stores
   still subtracts to 0.0 (or name the seeds where the widened tolerance is load-bearing).
3. **F3 nesting (c5) — does S5 ever nest?** Confirm `with Sim { circuit }` is top-level in every S5
   entry point (it is in the S4 example, quantum.ax:164-201) so no gate region rides a driver — and
   that the amplitude-list coercion boundary (F1) doesn't itself introduce a driven region.
4. **F2 fresh-buffer cost vs the born-local walk** — does the fresh output buffer per gate stay
   birth-licensed under `ms_drivable` when the circuit is a multi-gate sequence (each gate reads the
   prior gate's fresh buffer), or does the cross-gate dataflow trip the escape analysis? p2 is
   single-gate; probe a 3-gate chain before claiming the ladder is native end-to-end.
5. **F4 seed threading** — the LCG mutates its seed; under S4 it lived in a mutable dict cell
   (in-place `insert`). On a struct with immutable f32 buffers, where does the mutated seed live — a
   `var` field, a re-birthed QState, or a caller-owned i64 cell (the S4 handler-state answer)? Name it
   before S5.3.

## CRITIQUE FOLD (probe critic, at 0441a00 — probes /tmp/s5-critic/; supersedes F1/F4 where they conflict)

**F1 REOPENED — the recommendation inverts.** The author's nat-probes only ran `ax
check`; the critic EXECUTED them and the picture flipped: the struct carrier
(recommendation b) is broken at BOTH ends — field reads of Vec fields degrade to Dyn
(s.re → a bare-A kernel: AX0005; and `let re: Vec[f32,A] = s.re` is a PARSE error —
no rescue spelling), and a struct nat-param that CHECKS clean materializes GARBAGE
runtime evidence (A = 51713282044648 where 2; segfault/hang — beaded artex-roq9,
the X3/vti6 fence hole: check-inference succeeds via the struct type, runtime
evidence never exists, codegen fabricates instead of refusing). MEANWHILE
interleaved (a) is RESCUED: a sibling bare-A witness param (`fn k[A](src:
Vec[f32,2*A], wit: Vec[f32,A], ..)`) checks ok AND runs with correct A. The struct
was the poison, not the interleaving. THE HONEST v1 OPTIONS: explicit-i64 arity
(p2's path — what actually ran) or witness/bare-Vec params for compile-time-constant
sizes; and the deeper honesty followed to its conclusion: at REAL runtime scale
(A = 2^n from runtime n) neither shape ties the type-level A to the buffer — the
check-time arity discipline never guards the amplitude buffers; explicit-i64 +
runtime checks are the truthful v1 spine, with artex-roq9's fix (the refusal floor)
as the fence repair.

**F4 corrected**: seed-as-struct-field is impossible (no in-place field mutation —
AX0018); the S4 caller-owned mutable cell or re-birth-per-draw are the real options
(the cell is the house pattern). The LCG anchor exact; p0 f64-accumulation sound.

**Confirmed and strengthened**: the Bell sequence (H then CNOT, 2-qubit strided
kernel) native, zero ax_eff, birth-licensed across the gate chain; parity deviation
MEASURED 1.2e-8 (the ~1e-6 twin tolerance comfortable, no bit-parity as stated);
n=20 measured 0.8s/476MB, recursion genuinely TCO'd at 2M depth; NEW-1: the kernel
path pays ZERO bounds-guard cost (raw load/store — and therefore ZERO safety: an
arity bug is a silent segfault; with roq9's garbage-evidence hole this is the
cross-cut risk — the refusal floor is the backstop). Tier twins DON'T map for S5
(the vec floor is native-only — the reference is CROSS-BACKEND parity vs the S4
dict-interp path, stated for the ADR). The fresh-buffer 2A-copies-per-gate cost
holds sub-millisecond at teaching scale.
