<!--
  PROVENANCE
  opus-4.8 · 2026-07-12T20:40:30-0400 (EDT)
  Context: authored in a session that started on the effect substrate endgame (ADR-0087/0088), then
  stepped back — at the owner's request — to articulate "the core intent and spirit of Artex" and a
  pathway to realize it. This file is the synthesis of that discussion. It is a NORTH-STAR document
  (intent + pathway), sibling to CONTEXT.md (vocabulary) and ARCHITECTURE.md (implementation); it
  points AT the ADRs/beads rather than deciding anything itself. Additions by other authors should
  carry their own provenance line in the same form (author · ISO-8601 datetime · context).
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

## 3. Where we stand (honest map — 2026-07-12)

**The spine is built.** The gradient runs end-to-end (interpreter → bytecode VM → JIT/LLVM native,
bidirectional — ADR-0019/0029); it self-hosts to a byte-for-byte fixpoint with **no Rust needed to
build** (ADR-0036) and **no C in the effect floor** (the substrate endgame — ADR-0068 / 0080–0086);
the **keystone effect system both runs and type-checks** (native replay driver + interpreter gradient +
opt-in row typing — ADR-0045/0073/0087/0088); and **the fused binder is real in the checker** — one
walk computes `(effect-row, defect)` (ADR-0076).

**Partial or aspirational.** Effect rows don't yet infer/compose through higher-order code (`rh1a`);
the dependency/refinement grade isn't fused into the binder yet (the open fork:
refinements-decidable-core vs native-dependent-bottom); quantity/linearity exists for continuations but
not as a general resource grade; verification is three separate layers, not yet folded native as one
gradient (`artex-s7c`); adaptive self-tiering is stubbed (ADR-0022 / `artex-wk0`); and the *reach*
(ship/DX, wasm, concurrency, hardware) is mostly epics.

## 4. The pathway — five arcs, and the critical path

These are not five projects. They are the same wall dissolved in five places.

### Arc 1 — Complete the one binder *(the heart; highest leverage — the critical path)*
Fuse all four facets into the single graded binder, and make specialization read off it.
- Effects: inference + **row polymorphism**, so effects compose through higher-order code (`rh1a`) —
  the immediate frontier.
- Dependency: land **refinements as a grade the binder carries**, resolving the open fork. This is
  what makes "proof is one more thing a grade carries" literally true.
- Quantity: generalize multiplicity into a real resource / coeffect grade.
- Coherence: keep `ε` as the slack that makes totalization tractable.
- *Payoff:* one annotation surface; evidence-passing / monomorphization specialize by reading the
  grade (ADR-0006). **Everything else is easier once the binder is whole.**

### Arc 2 — Complete the gradient *(the spectrum you climb)*
Make tier movement automatic and cliff-free: profiler-driven adaptive tiering
(interpret → bytecode → JIT → AOT) that the compiler *steers* (`artex-wk0`), and close the last known
control cliff (the ADR-0087 continuation ceiling — already given a correct home by the gradient).
*Payoff:* the same program is a REPL at the bottom and a verified binary at the top, and it moves
itself.

### Arc 3 — Complete the reflexive seam (`O ≃_ε [O→O]`)
Finish retiring the Rust residue (prover drivers, oracles, IO shim, GC Rung B) and make the compiler
**self-verify** rather than lean on the Rust differential oracle (`artex-s7c`, `artex-kig`).
*Payoff:* the tool/thing wall is fully gone; correctness is carried in-language, up to ε.

### Arc 4 — Verification folded native *(proof as gradient)*
Fold SMT/refinement, deductive (Why3/Cameleer-style), and model-checking into one Artex layer over the
VC IR, provers as external tools (`artex-s7c`); then extend the gradient *below* code into an
**NL ↔ code** rung — intent as the dynamic-most pole. *Payoff:* proving is climbing, not a separate
world.

### Arc 5 — Reach *(land it in the world)*
Single static binary + LSP + REPL + linter (`artex-0tb`), wasm / browser (`artex-cu2`), structured
concurrency & data-parallelism *on the effect substrate* (`artex-zm9`), portable cost model +
accelerators (`artex-6p8`). *Payoff:* the vision is usable — and concurrency in particular is the
proof that effects were the right keystone.

**Critical path:** Arc 1. Once effects, quantities, and proofs are all "grades on one thing," Arcs 2–4
are largely *reading* that binder in different consumers, and Arc 5 is exposure.

## 5. The touchstone test

When a design decision is hard, check it against §2.1 (**no cliffs**) first. The current row-typing
fork is the canonical example: enforcing an undeclared helper's inferred effects onto its declared
callers buys static soundness at the cost of a *cliff* (declare one function → retype its whole callee
tree); the gradual reading keeps the climb continuous and pushes the last mile of soundness *up* the
gradient (declare the helper when ready), with `ε` / runtime-`Unhandled` as the tracked slack.
No-cliff is load-bearing, so the fork resolves gradual — with a `strict` opt-in at the top for those
who want the wall back on purpose. Resolving local questions the way the whole language is built *is*
the discipline that realizes Artex.
