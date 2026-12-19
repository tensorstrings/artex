# Artex and Rattle compared (2026-12-19)

**Source labels for Rattle claims:** **(a)** primary source I fetched (the `anthropics/rattle` GitHub repository: the root README, `rattle/README.md`, `rattle/docs/GUIDE.md`); **(b)** secondary coverage (news); **(c)** my own inference.

**Artex claims** come from the repository's own measured documents: VISION.md section 3 (re-measured 2026-12-13), README.md, apps/ledger/README.md, bench/README.md, pitfalls.md, and ADR-0154 to ADR-0170. Anything that is only an ambition is labelled as one.

## 1. What Rattle is

Rattle exists, and the description you were given is accurate. Anthropic published it on GitHub as `anthropics/rattle` on about 17 December 2026 (b). The README calls it a "Research preview. Not maintained and not accepting contributions" (a).

I found no announcement on Anthropic's blog. One news outlet said that as of 18 December it could find the repository but no announcement (b). The repository is therefore the primary source.

- **Purpose.** "End-to-end verification of general-purpose programs, all the way down to their executable's bytes running on the target processor." The stated motivation: "formal verification … is a critical technology … when LLMs write most code." It ships two Agent Skills, `rattle` and `antt`, so that AI models can write the implementations and their proofs (a).
- **Type system.** Rust-like syntax, types, MIR and standard library, with dependent types. Contracts (`requires`/`ensures`, ghost fields, models, loop invariants, termination measures) are written in AnTT. AnTT is a new proof assistant based on cubical type theory with higher inductive types (a). It has generics, traits and closures, and closures have contracts. A hand-written `Ord` or `PartialEq` impl must prove its laws. Generic code is verified once per bound, and monomorphization is optional (a).
- **Memory.** Single ownership with a Polonius-style borrow checker. Types are **linear by default**, affine if they implement `Drop`, and copyable if `Copy`. There is no garbage collector. The allocator design follows mimalloc. `unsafe` blocks are proved in separation logic. A verified program with no foreign code has no undefined behaviour (a).
- **Errors and effects.** Panics abort the process with no unwinding. In plain Rattle, operators raise proof obligations instead of run-time checks: `a + b` must be proved not to overflow, `a[i]` in bounds, and float results not NaN. The attributes `#[total]`, `#[never_panics]` and `#[unconfined]` (may do IO) control what a function may do. There is **no effect system**; the README lists unifying these mechanisms into one as an open question (a).
- **Concurrency.** Threads, `async`/pinning, SIMD, and an x86 memory model (TSO). `Mutex<T, Leveled>` with lock levels gives proved deadlock freedom when `main` is `#[total]`. Liveness cannot be proved (a).
- **Compilation.** Source is lowered to MIR, which has formal semantics. Contracts become proof obligations over MIR. Verified backends lower MIR to x86-64 Linux executables, each proving that it preserves meaning (CompCert style). The README claims a "fully verified, self-hosted O3 backend that is competitive with LLVM O3" (a, self-reported). The step from source to MIR is **trusted, not proved** (a). The compiler is written in Rattle and bootstraps from AnTT, which is built with Rust; the shipped `rattle` binary is not itself verified (a).
- **Targets.** x86-64 Linux without glibc, only (a).
- **Build speed.** The goal is 10x faster debug builds than Rust and under 100 ms from edit to binary in incremental mode. This is stated as an aim, not a measurement (a). News pieces report it as an achievement (b).
- **Tooling.** Bazel, a formatter, a tracer, `--unproved` and `--watch` builds, and a "Rust dialect" (`.rs` files) that gets memory-safety proofs with no hand-written proofs (a). There is no package manager, no LSP mentioned, and no line-level debug information. A full bootstrap takes 4–6 hours and needs 32 GiB of RAM (a).
- **Evidence.** All of these are preliminary and self-reported (a):
  - a verified compiler for a small expression language down to x86 bytes;
  - a verified zlib, "about 1.5x as fast as libdeflate";
  - a verified ray tracer, from real-number physics down to floats, SIMD and threads;
  - about 230,000 Mathlib theorems translated into AnTT and checked;
  - Linux booting on the x86 model, running GCC, Python, nginx and Doom.
- **Licence.** Apache 2.0, Copyright 2026 Anthropic PBC (a).
- **Stated holes.**
  - It is not security audited and has "known holes" (a).
  - The proof checker (AnTT) is unverified (a).
  - Its proofs stop at a model of x86 and Linux; that the model matches real hardware is tested, not proved (a).
  - Calls to C are taken as axioms (a).
  - Stack and heap overflow are not ruled out (a).
  - Most of the standard library has no functional contracts yet (a).

## 2. What Artex is today (measured, not aspirational)

- **Compiler.** A self-hosted compiler that rebuilds from a checked-in LLVM IR seed using clang alone, and reproduces itself byte for byte.
- **Execution tiers.** A tree-walking interpreter, a REPL, a bytecode VM, an opt-in JIT, and native code through LLVM. The same source runs on every tier.
- **Effects.** Algebraic effects with inferred, polymorphic rows, multiplicity ceilings, nested handlers and multi-shot handlers. Hole: a handler that resumes in non-tail position runs the body again (replays it), so side effects repeat, and it runs on the slow interpreter.
- **Typing.** Gradual: `Dyn` is allowed everywhere, and a `Dyn` value is checked only, and shallowly, where it meets a declared type. Holes: function values with type parameters skip the check; 178 of 291 stdlib signatures mention `Dyn`.
- **Run-time floor.** Overflow, division by zero and out-of-range indexes stop the program with a named, positioned error.
- **Verifier.** A native linear-arithmetic solver whose verdicts are each checked by a small certificate checker. Z3 is used only as an oracle. The verifier can answer REFUTED.
- **Proof steps.** `lemma`, `decreases`, `spec fn`, `assert`, over integers only. There are no quantifiers and nothing about lists, strings or records. PROVED means "over unbounded integers", so overflow can still trap at run time.
- **Model checking.** `std::mc` is a library BFS model checker that reports a bound rather than claiming a property holds; it has no liveness checking.
- **Usage grades.** `lin`/`aff`/`gr[n]` are made sound by refusing escapes; this is not linear typing.
- **Memory.** Native binaries **free nothing unless built with `AX_GC=1`**, and the collector costs 2–3x on allocation-heavy work.
- **Performance** (one shared machine, single-threaded, typed native code vs C -O2): 1.0–2.3x on scalar and string loops, 5.5x on the ledger application, 20x on closure pipelines. The ledger runs about 3x faster than CPython. The interpreter is about 1000x slower than Python on loops.
- **First real application.** The ledger app works and proves several arithmetic facts. Its author lists about seven workarounds for compiler bugs or gaps, and notes that "every transaction sums to zero" can only be checked at run time, because the solver cannot see inside lists.
- **Proposals not yet built** (ambitions): a chosen proof level (ADR-0167), and ownership with three memory modes (ADR-0168).

## 3. Comparison

| Area | Rattle | Artex | Ahead |
|---|---|---|---|
| Purpose, users | Verified systems code, written mostly by LLMs with proofs (a) | Moving one program from dynamic script to verified native binary without rewriting it | Different aims |
| Central idea | Proofs over a formally defined IR, carried down to machine bytes by verified backends | One graded binder along one gradient | Not comparable |
| Types | Static, dependent, Rust generics and traits, linear by default | Gradual (`Dyn`), shallow boundary casts, generics with holes | Rattle on strength; Artex on the dynamic end |
| Effects, errors | Attribute contracts; panic aborts; no effect system (open question) | Typed algebraic effects and handlers, rows, multiplicities; replay hole | **Artex** |
| Memory | Ownership and borrowing, no GC, proved memory safety | Leaks by default, optional slow GC, regions; ownership only proposed | **Rattle, by far** |
| Verification | Dependent types, functional correctness, quantifiers, Mathlib, verified backend, x86 model | Linear integer arithmetic, certificate-checked verdicts, REFUTED with counterexamples, small model checker | **Rattle, by far**; Artex's automatic REFUTED and model-checking library have no stated Rattle counterpart (c) |
| Execution tiers | Native only (`--unproved` builds carry no guarantee) | Interpreter, VM, JIT, native; REPL | **Artex** |
| Performance evidence | Preliminary, self-reported: zlib 1.5x faster than libdeflate; O3 "competitive with LLVM" | Measured harness vs C, Rust, Python and node: 1–2x C on loops, 5–20x on real or allocation-heavy code | Rattle claims more; Artex measures more openly |
| Tooling | Bazel, formatter, tracer, agent skills; 4–6 h bootstrap, 32 GiB RAM | clang only; fmt, test, REPL, LSP, tree-sitter | Artex on lightness; Rattle on proof tooling |
| Maturity | Large demos; "known holes"; unmaintained, no contributions accepted | Pre-1.0; one real application; many named holes | Rattle shows more capability; neither is production-ready |
| Openness, licence | Public, Apache 2.0, closed to contributions | Apache/MIT dual per README; the repository is private for now | Rattle is public now |

## 4. Ideas in Rattle that Artex could adopt

1. **Totality, panic-freedom and IO as facets of the effect row.** Rattle's open question ("unify these with an effect system") is something Artex's binder already half-answers (c).
   - How: model divergence and panic as row labels (`total` = an empty row with no Panic and a proved measure).
   - Fit: "one binder, many facets".
   - Size: small to medium.
2. **Operators as proof obligations at a high proof level.** At grade zero the run-time check stays. At a proof level, `a + b` becomes an obligation and the proved check disappears.
   - Fit: this is already ADR-0167 item 2 and keeps "no cliffs". Rattle shows that the surface reads well.
   - Size: medium; it depends on PROVED agreeing with 63-bit arithmetic first.
3. **Linear / affine / Copy as the three ownership classes, plus `old`/`new`/`now` views of mutable borrows in contracts.** This is a ready-made design for ADR-0168's "owned" mode, and it also unblocks length facts about lists in the verifier.
   - Fit: "a kit" (memory mode as an axis).
   - Size: large.
4. **Leveled locks for proved deadlock freedom,** once concurrency goes beyond the eager nursery.
   - Size: medium, but later.
5. **Trait laws as obligations, and named impls.**
   - Fit: "proof is first-class".
   - Size: medium.
6. **A written threat model and trusted-base list.** Rattle states exactly what it trusts.
   - Fit: "honest floor, tracked slack". Artex trusts clang/LLVM and its own frontend and says so only piecemeal (c).
   - Size: small.
7. **Agent Skills shipped with the language.**
   - Size: trivial.
8. **A semantics for the compiler's core IR.** This is the long-run prerequisite for Artex's own self-verification ambition.
   - Size: very large.

## 5. What Artex does that Rattle does not

- A dynamic end: a REPL and interpreter, and `Dyn` code that runs before it type-checks.
- First-class algebraic effects and handlers, including multi-shot.
- A fully automatic verifier that can say REFUTED with a counterexample, and is opt-in rather than gating the build.
- A model-checking library in the language itself.
- A bootstrap that needs only clang (no Rust, Bazel or 32 GiB of RAM).
- Ambitions with no Rattle counterpart (labelled as ambitions): non-CPU substrates as handlers, and choosing the proof level and memory mode per build.

## 6. Opposite bets

- **Proof as a gate vs proof as a gradient.**
  - Rattle: a build fails unless every proof checks; the Rust dialect and `--unproved` builds are the only escapes.
  - Artex: `verify` is optional, and UNDECIDED still exits 0.
  - Rattle is right if AI agents make writing proofs cheap. Artex is right if most code never gets proofs and the climb itself is where the value lies.
- **Expressive logic with manual proofs vs a decidable automatic core.**
  - Rattle can state anything but needs proofs (or a model to write them). Artex proves little but needs no proof terms.
  - Rattle's bet pays off if LLM-generated proofs scale. Artex's needs its solver to reach collections and quantifiers without losing automation, which no measurement yet shows.
- **Reuse vs from scratch.**
  - Rattle borrows Rust's surface, Lean's Mathlib and Bazel.
  - Artex builds everything in itself on top of clang.
  - Reuse wins on adoption and libraries. Self-reliance wins only if reflexivity (self-verification) actually pays off later.
- **Where trust sits.**
  - Rattle proves the backend and trusts the frontend. Artex checks source-level verdicts with certificates and trusts the whole of LLVM.
- **Memory.**
  - Rattle chose ownership from day one. Artex started with a collector and dynamic values, and must now retrofit ownership onto a gradual language. That is historically hard (c).

## 7. Honest assessment

Neither is fit for production; both say so.

**Rattle** is a far larger and deeper artefact:
- real ownership and memory safety;
- dependent-type proofs down to x86 bytes;
- serious demonstrations.

It is also narrow and heavy:
- one target;
- hours to bootstrap;
- AnTT expertise, or an AI agent, needed for anything past memory safety;
- no maintenance promise.

Pick it today for research or prototypes of verified low-level components on x86-64 Linux, especially if AI agents will write the proofs.

**Artex** is a smaller research language with a distinctive idea that Rattle does not attempt: typed effects plus a dynamic-to-native gradient. On everything Rattle is good at (memory safety, proof strength, systems performance), Artex is measurably behind:
- binaries leak by default;
- PROVED ignores overflow;
- its first real application needed workarounds.

Pick it only for exploring effect handlers, gradual typing and lightweight automatic verification of integer code, or for small tools where leaking memory and the documented tier differences don't matter.

For real systems work that needs guarantees, Rattle wins clearly, despite its research-preview label. Artex's strongest case is the gradient and effects, and Rattle does not compete on either.

## Sources

- https://github.com/anthropics/rattle (primary)
- https://github.com/anthropics/rattle/blob/main/rattle/README.md (primary)
- https://github.com/anthropics/rattle/blob/main/rattle/docs/GUIDE.md (primary)
- https://analyticsindiamag.com/ai-news/anthropic-launches-rattle-a-new-programming-language-to-verify-ai-generated-code (secondary, 19 Dec 2026)
- https://thenewstack.io/anthropic-rattle-verified-language/ (secondary; search snippet only, page returned 403)
- https://eu.36kr.com/en/p/4118543804600585 (secondary; search snippet only)
- https://xiaohu.ai/en/article/anthropic-rattle/ (secondary; search snippet only)
