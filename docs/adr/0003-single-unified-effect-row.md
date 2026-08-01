---
status: accepted
---

# A single unified scoped-label effect row carries value, errors, and capabilities

There is **one** effect row, not the three separate channels of Effect-TS/ZIO (`Effect<Success, Error, Requirements>` / `ZIO[R, E, A]`). Recoverable errors, required capabilities, and ordinary effects are all **labels in the same scoped-label row**. The **continuation multiplicity** grade (ADR-0002) classifies each label's kind: `0` = error (handler never resumes), `1` = ordinary effect / capability (one-shot), `ω` = multi-shot (PPL, backtracking). The "error surface" of a function — what Effect-TS exposes via a dedicated error channel — is recovered as **the row filtered to multiplicity `0`**.

## Context

Effect-TS and ZIO give errors and requirements their own type parameters, but they have no real effect rows, so they *simulate* them with TS union / Scala intersection types over subtyping. Koka showed that polymorphism + subtyping rows can make inference undecidable, and uses scoped-label rows with deterministic unification instead; Effekt showed that requirements simply *are* the row (an effect type denotes the capabilities required from context). With a real row system available, the separate channels are redundant.

## Decision and rationale

- **One row, deterministic unification** (Koka-style scoped labels), carrying errors + capabilities + ordinary effects uniformly. One mechanism instead of three; sidesteps the undecidable-inference trap of subtyping-simulated channels.
- **Multiplicity classifies the kinds.** Errors aren't a special channel — they are effects whose resumption is invoked zero times (abort to handler). Ordinary effects and provided capabilities resume once. PPL/backtracking resume many times. This reuses the grade we already committed to in ADR-0002 rather than adding a kind taxonomy.
- **Error-surface ergonomics preserved by tooling, not by a separate channel.** `catchTag`-style handling, exhaustiveness, and the "this function cannot fail" reading are recovered by *filtering the row by multiplicity 0* — a view over the one row, not a second construct.

## Consequences

- Trade accepted: there is no dedicated, syntactically-distinct error channel; the at-a-glance error surface depends on tooling/IDE presenting the multiplicity-0 slice of the row. Revisit if that view proves too weak in practice for error ergonomics.
- A row label can additionally carry a temporal `(Φμ, Φν)` obligation (see `memory/artex-verification.md`, L3) — the row is the single carrier for effects, error/capability classification, multiplicity, and temporal obligations.
- Scope boundary: this row carries **recoverable** errors only. Unrecoverable faults (`Panic`/`Fault` — the renamed analogue of ZIO/Effect "defect", distinct from the coherence-ε **Defect**) and interruption are *not* row labels; they are separate pathways (cf. ZIO `Cause = Fail | Die | Interrupt`). The `Panic`/`Fault` naming is still pending the error-taxonomy decision.
- Open: exact multiplicity semiring values and their composition; whether capabilities need any marker beyond multiplicity-1 to distinguish "provided" vs "performed". See `memory/artex-effects.md` (run `wrr7xw2kv`).
