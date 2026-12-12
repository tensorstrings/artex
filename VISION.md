<!--
  PROVENANCE
  opus-4.8 · 2026-07-12T20:40:30-0400 (EDT)
  Context: authored in a session that started on the effect substrate endgame (ADR-0087/0088), then
  stepped back — at the owner's request — to articulate "the core intent and spirit of Artex" and a
  pathway to realize it. This file is the synthesis of that discussion. It is a NORTH-STAR document
  (intent + pathway), sibling to CONTEXT.md (vocabulary) and ARCHITECTURE.md (implementation); it
  points AT the ADRs/beads rather than deciding anything itself. Additions by other authors should
  carry their own provenance line in the same form (author · ISO-8601 datetime · context).

  fable-5.2 · 2026-12-12 · context: an independent whole-language sweep (five probe lanes,
  claims re-run against the built compiler) found §3 describing as done several things that
  are partial or unsound. §3 is rewritten as a measured map; §2 gains invariants 5–6 at the
  owner's direction (proof first-class from spec to code; open to any hardware, including
  hardware not yet built); the stale critical-path paragraph in §4 is corrected. §1 untouched.

  fable-5 · 2026-08-07 · context: §4 grows to seven arcs (owner decision, A+B combined:
  quantum unto its own arc; biological/molecular unto its own in another way; photonic and
  neuromorphic ride Arc 5 as near-classical). Grounded in the artex-3pai research dossier.

  fable-5 · 2026-08-01 · context: §3 re-mapped and §4 arc statuses refreshed against ADR-0089–0124
  (row typing, native verify, the Rust deletion, the DX/ergonomics wave, the C-floor retirement);
  §5 tense updated — the row fork resolved as this section predicted. §1–§2 untouched.
-->

# VISION — the core intent and the pathway to realize it

> **How to read this.** `CONTEXT.md` is the *vocabulary*, `ARCHITECTURE.md` is the *implementation*,
> the ADRs in `docs/adr/` are the *decisions*. This file is the *why* and the *where-to* — the
> north star the others serve. When a decision is made it becomes an ADR; this file only names the
> intent, the invariants that protect it, and the arcs that complete it.

## 1. The one intent

Every mainstream language is a pile of **walls**: dynamic vs compiled, untyped vs typed, pure vs
effectful, program vs proof, source vs binary, and the tool vs the thing (the compiler is written in
some *other*, lower language). Each wall forces a **rewrite** to cross — you port Python to Rust, bolt
a type checker onto a dynamic language, re-express logic in a proof assistant, drop to C for the
runtime.

Artex's bet is that **these are all the same wall, and it can be dissolved by one idea applied
everywhere: a single quantitative/graded binder (the quantitative core) riding a single gradient.**

A binding does not just name a value — it carries a **grade** that records, in one fused object:

- **how much** it is used — quantity / linearity (the coeffect; continuation multiplicity is today's
  instance),
- **what it does** — the **effect row** (value / error / capability unified as one scoped-label row),
- **what it guarantees** — dependency / refinement (the verification axis),

all slack-bounded by a named **coherence defect ε** (Panic) — the honest, *tracked* escape hatch that
keeps the totalizing ambition tractable (ADR-0044).

Turn the grades down and you are at a tree-walked REPL; turn them up and you are at a formally-verified
native binary — **same source, one continuous motion, never a rewrite.** And because the compiler is
itself an Artex program bottoming out only on LLVM (no Rust, no C — ADR-0068), the last wall — between
the tool and the thing — dissolves too: `O ≃_ε [O→O]`, the system models itself up to ε.

**In one line:** *make "improving a program" — faster, safer, more proven — a single act of turning
grades up along one gradient, with no cliffs and nothing hidden underneath.*

## 2. The spirit — the invariants that keep it honest

These are load-bearing. A design that violates one has failed the thesis, however locally convenient.

1. **No cliffs.** Every capability must be reachable *incrementally*. If adding a guarantee forces a
   rewrite or a wholesale re-annotation, the design is wrong. (This is the invariant the effect-row
   "gradual vs enforce" question turns on — see §5.)
2. **One thing, many facets.** Grade, effect, dependency, coherence are projections of *one* binder
   (ADR-0059/0076 — the fusion made real in `ugrade.ax`: one walk yields `(row, ε)` today). The
   standing discipline is *resisting the re-fork* into parallel systems.
3. **Honest floor, tracked slack.** No hidden magic (no Rust/C in the substrate — ADR-0068) and no
   rigid total-correctness religion either: `ε`/Panic is the *named, visible* remainder. You buy as
   much guarantee as you pay for; the unpaid part is tracked, not swept away.
4. **Reflexive.** The language is written in itself and can check / optimize / model itself. The
   self-host fixpoint (ADR-0033/0036) is not a stunt — it is the proof that the tool and the thing
   are one.
5. **Proof is first-class, from spec to code.** Formal specification, logic, and proof are
   part of the language, not a tier beside it: a spec, the code that meets it, and the proof
   that it does are written in one source, checked by one toolchain, and available at every
   point on the gradient. A design that makes proof a separate world to escalate into — or
   that lets the tool say "ok" about something it did not prove — has failed the thesis.
6. **Open to any machine.** The language is the way to interface with and optimize for
   hardware — today's CPUs and accelerators, and hardware still in R&D or not yet invented.
   A new substrate must be describable *in the language* (its resources as grades, its
   operations as effects, its device as a handler, its cost as a quantale) without changing
   the compiler's core. A design that bakes in one machine model has failed the thesis.

## 3. Where we stand (measured map — 2026-12-12)

Every line below was re-run against the built compiler on 2026-12-12 or is cited to the
September audit (`docs/design/language-audit-2026-09-08.md`). "Works" means it survived
adversarial probes, not that a demo exists.

**Works.**
- *The reflexive floor.* The compiler is Artex, rebuilds from the checked-in seed with clang
  alone, and reproduces itself byte-for-byte (ADR-0033/0098/0099/0124). The interface to LLVM
  is textual IR handed to `clang`; MLIR is a direction (ADR-0068), not yet in the compiler.
- *Two tiers that are really used.* AOT native, plus the tree-walk interpreter as the
  fallback for effect shapes native cannot lower (ADR-0085/0102). Integer-typed native code
  runs at C speed. The JIT is opt-in; the bytecode VM is reachable only from demos.
- *The effect system.* Rows, row inference and polymorphism, handler multiplicity ceilings,
  nested handlers, and multi-shot (by replay) check and run correctly (ADR-0089/0090/0093).
  This is the part of the binder that is real.
- *Loop invariants.* Not-established and not-preserved are compile errors.
- *The everyday language and tooling.* Records, enums, generics over user enums, patterns
  with exhaustiveness, loops, modules, a small stdlib; positioned diagnostics with stable
  codes, `ax fmt`, `ax test`, a REPL, a diagnostics-only LSP (ADR-0105–0123). A 114-unit
  suite with a native-vs-interpreter differential gate (ADR-0152).

**Partial — real mechanism, porous guarantee.**
- *Refinements.* `ax verify` proves a narrow linear fragment. It reports a false
  postcondition as `ok` (`artex-msvc.51`), does not assume callee postconditions, and reasons
  over unbounded integers while runtime integers are 63-bit fixnums — so a proved refinement
  can be false at run time. Z3 escalation is code, rarely exercised.
- *Usage grades.* `lin`/`aff`/`ghost`/`gr[n]` count occurrences of a named parameter. They
  cannot sit on a `let`, a return, or a field, and a `lin` value escapes through an ungraded
  parameter, a list, a tuple, or a multi-shot resumption. This is not yet linear typing.
- *Static types.* Scalars, arity, returns, and user enums are checked. Element types
  (`List[i64]`), function types, narrow integers, and builtin arity are not
  (`artex-msvc.88`); the stdlib is `Dyn` throughout.
- *The fused walk.* One walk yields the effect row, ε, and Failure-site reachability
  (`ugrade.ax`, ADR-0076/0125). Postconditions and usage counting are separate passes.
- *The gradient's promise of agreement.* Native code takes an integer fast path on some
  `Dyn` values and computes garbage where the interpreter is right.
- *The floor under partial operations.* Overflow, division by zero, out-of-bounds, and
  missing keys return silent wrong values (ADR-0154 is the signed fix; `artex-msvc.40–42`).
- *Memory.* Native binaries do not free unless the collector is linked; with it, the one
  benchmark is ~4× slower. Regions work under the collector.

**Tracer — runs in a demo, wired to nothing.** ε as a quantity (a user-declared integer;
nothing computes it); the proof-certificate kernel (`proofck.ax`); the model checker; the
STARK stack; units/laws/admit; the quantum simulator; autodiff and graph capture (real
libraries, interpreter-bound).

**Not started.** Proof *authoring* in `.ax` and spec-to-code proof (invariant 5 has no
surface yet); a substrate description interface (invariant 6 rests on one cost-quantale
demo); native delimited capture (ADR-0087); concurrency beyond the eager nursery; wasm;
self-verification of the compiler (`O ≃_ε [O→O]`, `artex-kig`); any metatheory — no theorem
about the gradual-graded core has been stated, let alone proved.

**The order of work this implies.** Soundness of what exists comes before reach: a verifier
that cannot say "no", arithmetic that lies, and types that are not checked undercut every
arc built on top of them. The floor (ADR-0154), static types that mean something, and a
verifier whose verdicts can be trusted come first; then invariant 5's surface; then reach.

## 4. The pathway — seven arcs, and the critical path

These are not seven projects. They are the same wall dissolved in five places at home —
and then, in Arcs 6–7, the same frame carried across physics: every exotic substrate is
the one graded-effect semantics read by a new device. (The frame, stated once per
substrate: its linear resource, its ops-as-effects, its handler-device, its cost
quantale, its ε meaning, its simulate↔deploy gradient — the `artex-3pai` table.)

### Arc 1 — Complete the one binder *(the heart; highest leverage — the critical path)*
Fuse all four facets into the single graded binder, and make specialization read off it.
- Effects: **done** — inference + row polymorphism shipped (ADR-0089/0090/0092/0093); effects
  compose through higher-order code today, gradual with a strict opt-in.
- Dependency: **done** — the refinement obligation rides the binder (ADR-0125, `artex-ubp5`):
  `body_grade` yields (R, ε, V) in one walk; the row check, failure discharge, precondition
  check, and the verify report all read projections (verify went ~linear with the fusion). The
  ratified `artex-d4hs` asymmetry fix is the sequenced follow-up on the fused walk.
- Quantity: generalize multiplicity into a real resource / coeffect grade.
- Coherence: keep `ε` as the slack that makes totalization tractable.
- *Payoff:* one annotation surface; evidence-passing / monomorphization specialize by reading the
  grade (ADR-0006). **Everything else is easier once the binder is whole.**

### Arc 2 — Complete the gradient *(the spectrum you climb)*
Tier movement is automatic: the compiler is the JIT, profiling itself and widening its own
compiled coverage with a cross-run cache (ADR-0100; `artex-wk0` closed — opt-in until the owner
flips the default). What remains of this arc is the last control cliff: native
delimited-continuation capture (ADR-0087, designed, unbuilt), which is also what real
schedulers wait on.
*Payoff:* the same program is a REPL at the bottom and a verified binary at the top, and it moves
itself.

### Arc 3 — Complete the reflexive seam (`O ≃_ε [O→O]`)
The Rust residue is fully retired (ADR-0098/0099, `artex-3p7v`) and the C floor with it
(ADR-0124). What remains is the *positive* half: make the compiler **self-verify** rather than
merely self-compile (`artex-s7c`, `artex-kig`) — correctness carried in-language, up to ε.
*Payoff:* the tool/thing wall is fully gone; correctness is carried in-language, up to ε.

### Arc 4 — Verification folded native *(proof as gradient)*
The fold is well underway — native verify, the kernel checker, the model-checking tier, and an
NL→spec tracer are Artex (`artex-s7c`, 7/10); what remains is proof *authoring* in .ax,
multi-prover dispatch on the VC IR, and temporal liveness.
Fold SMT/refinement, deductive (Why3/Cameleer-style), and model-checking into one Artex layer over the
VC IR, provers as external tools (`artex-s7c`); then extend the gradient *below* code into an
**NL ↔ code** rung — intent as the dynamic-most pole. *Payoff:* proving is climbing, not a separate
world.

### Arc 5 — Reach *(land it in the world)*
The DX half landed (LSP, REPL, fmt, test, diagnostics, tree-sitter — `artex-0tb`, ongoing);
wasm re-lands on the rt.ll path (`artex-cu2`); structured concurrency & data-parallelism *on
the effect substrate* (`artex-zm9`) still carries the proof-burden that effects were the right
keystone; portable cost model + accelerators (`artex-6p8`) has its first quantale end-to-end.
The near-classical substrates ride this arc: **photonic** (loss-in-dB is a Lawvere
quantale; engine-swap is handler-swap; the deploy compiler's inserted loss ops are the ε
delta made visible) and **neuromorphic** (spikes are literally message effects; energy is
an additive cost quantale; fixed-point models make the sim↔chip ε measurable before
deployment) — the handler/cost frame on unusual silicon, not new semantics.
*Payoff:* the vision is usable — on more than one kind of machine.

### Arc 6 — The quantum bridge *(one language across the classical↔quantum boundary)*
The deepest law of quantum information is already a grade: **no-cloning is linearity** —
`lin Qubit`, gate applications bounded by the checked multiplicity ceilings (ADR-0126/0127),
measurement an effect op whose resumption carries the classical result. The device is a
**handler**: `with Simulator { … }` in development, `with QPU { … }` in deployment — and
because the region's remaining code is ordinary Artex, *dynamic circuits are the default*,
not an extension (the literature arrived at the same conclusion from the other side: the
boundary is monadic). Circuits become **data** via a tracing handler — the same program
under three handlers is generation, simulation, and execution. Fidelity rides the ε grade
(diamond-norm additivity is the Lawvere quantale, a theorem; gate synthesis makes cost a
function of demanded ε), and ε-graded circuit *types* are unoccupied territory. The
two-language pattern — a host language steering an embedded circuit DSL — dissolves into
one gradient. (`artex-3pai`; the tracer: a checked-linearity Bell circuit on an
Artex-written statevector simulator.)
*Payoff:* the classical↔quantum bridge is a `with` block.

### Arc 7 — Computation as substrate *(molecular and beyond — the frame under stress)*
Biological/molecular computation fits the frame **in another way**, and stresses it
hardest: copy number literally *is* `gr[n]` (the strongest linearity of any substrate —
physics counts the tokens), catalysts are the used-and-returned borrow, fuel is the affine
budget — but **reactions fire spontaneously**: the handler does not execute an op
sequence, it owns a probability law over firings (stochastic ↔ ODE — a second gradient
*inside* the simulator, whose validity is itself grade-conditional). This is where the
multi-shot/PPL machinery is load-bearing rather than optional, where ε is leak and yield
and time, and where the deploy pole is a wet lab rather than a job queue. The arc is
deliberately the thesis at its most falsifiable: if the one-frame claim breaks, it breaks
here first — and knowing where a thesis breaks is what makes it one. (`artex-3pai`,
molecular half.)
*Payoff:* the same wall, dissolved even where the computer is a beaker.

**Critical path (corrected 2026-12-12):** make the one binder *sound* before making it
wider. `artex-l5me` closed on 2026-08-07 with interval multiplicities on parameters, and the
arc statuses above that read "done" for effects, dependency, and verification describe
mechanism shipped, not guarantee delivered — §3 is the measured account and wins where the
two disagree. In order: (1) the soundness floor (ADR-0154) and a verifier that fails on
failure; (2) static types and usage grades that hold through data, returns, and
resumptions; (3) refinements that agree with runtime arithmetic and compose across calls;
(4) the proof surface invariant 5 demands. Arcs 5–7 wait on (1)–(3): a substrate described
by grades and effects is only as trustworthy as the checker that reads them.

## 5. The touchstone test

When a design decision is hard, check it against §2.1 (**no cliffs**) first. The row-typing
fork was the canonical example: enforcing an undeclared helper's inferred effects onto its declared
callers buys static soundness at the cost of a *cliff* (declare one function → retype its whole callee
tree); the gradual reading keeps the climb continuous and pushes the last mile of soundness *up* the
gradient (declare the helper when ready), with `ε` / runtime-`Unhandled` as the tracked slack.
No-cliff is load-bearing, so the fork resolved gradual — with a `strict` opt-in at the top for those
who want the wall back on purpose (ADR-0089/0093, decided against this very section). Resolving local questions the way the whole language is built *is*
the discipline that realizes Artex.
