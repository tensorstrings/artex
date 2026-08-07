<!--
  PROVENANCE
  opus-4.8 · 2026-07-12T20:40:30-0400 (EDT)
  Context: authored in a session that started on the effect substrate endgame (ADR-0087/0088), then
  stepped back — at the owner's request — to articulate "the core intent and spirit of Artex" and a
  pathway to realize it. This file is the synthesis of that discussion. It is a NORTH-STAR document
  (intent + pathway), sibling to CONTEXT.md (vocabulary) and ARCHITECTURE.md (implementation); it
  points AT the ADRs/beads rather than deciding anything itself. Additions by other authors should
  carry their own provenance line in the same form (author · ISO-8601 datetime · context).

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

## 3. Where we stand (honest map — 2026-08-01)

**The spine is built, and it moves itself.** The gradient runs end-to-end and is
self-shifting: interpreter → bytecode VM → adaptive JIT → AOT native, bidirectional
(ADR-0019/0029/0100 — the compiler *is* the JIT, profiling itself and monotonically widening
its own compiled coverage; epic `artex-wk0` closed), with the interpreter as the permanent
fallback wherever a shape can't lower yet (ADR-0085/0102 — the degrade *is* the gradient, not
a failure of it). It self-hosts to a byte-for-byte fixpoint with **no Rust anywhere** — the
crate is deleted, the seed refresh is clang-only (ADR-0098/0099, epic `artex-3p7v`) — and the
last `.c` file has left the toolchain (ADR-0124): the lasting substrate is Artex + LLVM/clang,
full stop. The **keystone effect system both runs and type-checks through higher-order code**:
row inference, row polymorphism, and opt-in `performs <=` strict contracts (ADR-0089/0090/0093
— the rh1a frontier this map once named closed within a day of naming it), gradual everywhere,
per §5. The **fused binder is real in the checker** — one walk yields `(effect-row, ε)`
(`ugrade.ax`, ADR-0076) — and the usage grades `lin`/`aff`/`ghost` check on ordinary
parameters, not just continuations. **Verification is native**: `ax verify` discharges `where`
refinements, the failure surface, and loop invariants over a Z3-free decidable floor,
escalating to Z3 only as an external subprocess (ADR-0091/0094/0096/0099); the proof-certificate
kernel and the model-checking tier are themselves Artex programs (`artex-s7c`, 7/10). And the
language grew a body worth climbing with: loops and rebindable locals, records, generics with
bounds, richer patterns, string interpolation, the `->` pipe, a row-polymorphic stdlib, modules,
positioned diagnostics with stable codes, `ax fmt`/`ax test`, a REPL, an LSP live in an editor,
default-on GC for the dynamic tier (ADR-0105–0123, epic `artex-jv9`).

**Partial or aspirational.** The refinement fusion is DONE — the failure/refinement obligation
is the third facet of the body grade (`body_grade` yields (R, ε, V); the row check, defect
check, and failure discharge read projections of one walk, ADR-0125) — with one ratified
soundness residue still open: a raising fn passed *by name* through a row-polymorphic callee is
invisible to V (`artex-d4hs`, sequenced as the next fix on the fused walk). Quantity
is per-binding usage, not yet a general coeffect semiring. Multi-shot rides the replay driver;
native delimited capture is designed, unbuilt (ADR-0087 — a performance rung, and the gate on
real schedulers). Loop invariants don't yet survive `break`/`continue`, and termination
variants are unbuilt. Deep proofs have no native authoring surface — the external-Lean posture is being
reversed (`artex-s7c`), not yet replaced. Concurrency is a tracer (`artex-zm9`); wasm is
parked awaiting the rt.ll path (`artex-cu2`); hardware reach is one cost-quantale demo
(`artex-6p8`). The coherence-ε story is real as grade arithmetic and still a research program
as self-modeling (`artex-kig`).

## 4. The pathway — five arcs, and the critical path

These are not five projects. They are the same wall dissolved in five places.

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
*Payoff:* the vision is usable.

**Critical path:** Arc 1's remaining facet — the quantity semiring (`artex-l5me`). Effects and
refinements are done ("proof is one more thing a grade carries" is literally true now,
ADR-0125); once quantities are also a grade on the one binder, Arcs 2–4 are largely *reading*
that binder in different consumers, and Arc 5 is exposure.

## 5. The touchstone test

When a design decision is hard, check it against §2.1 (**no cliffs**) first. The row-typing
fork was the canonical example: enforcing an undeclared helper's inferred effects onto its declared
callers buys static soundness at the cost of a *cliff* (declare one function → retype its whole callee
tree); the gradual reading keeps the climb continuous and pushes the last mile of soundness *up* the
gradient (declare the helper when ready), with `ε` / runtime-`Unhandled` as the tracked slack.
No-cliff is load-bearing, so the fork resolved gradual — with a `strict` opt-in at the top for those
who want the wall back on purpose (ADR-0089/0093, decided against this very section). Resolving local questions the way the whole language is built *is*
the discipline that realizes Artex.
