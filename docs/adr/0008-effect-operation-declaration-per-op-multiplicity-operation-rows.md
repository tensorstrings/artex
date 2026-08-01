---
status: accepted
---

# Effect/operation declaration: per-operation multiplicity, operation-labelled rows

An `effect E { op(args) -> Ret }` groups **Operation**s for declaration and handling; **continuation multiplicity is declared as a grade ceiling on each operation** (omission ⇒ one-shot), with realized usage *inferred* per handler. The **Effect row is labelled by operations, not effects** (so every label has one multiplicity), and the grade — not the return arrow — is the sole source of multiplicity.

## Context

ADR-0007 locked the `.ax` annotation surface but left effect *declaration* sketched: how an operation declares its continuation-multiplicity grade (ADR-0002 — multiplicity is a grade; one-shot by default) and how that grade relates to the one unified row (ADR-0003 — multiplicity classifies each label's kind; the error surface is the row filtered to multiplicity `0`). Open question `e3w` also asked for the exact semiring values and whether capabilities need a marker beyond multiplicity-1.

## Decision and rationale

- **Declared ceiling, inferred realization.** The operation declares a multiplicity *ceiling* — the contract the row reads. A handler's actual `resume` usage is **inferred and checked ≤ the ceiling** (catching double-resume / dropped-continuation errors — the `artex-l5p` soundness work), and the *tail-position* property is inferred for lowering. This split is forced by ADR-0006/spike-`6qh`, whose specialize-condition is *"tail-resumptive (multiplicity ≤ 1 ∧ resume in tail position)"* — half declared (the `≤1` ceiling), half inferred (tail position). Declaration is authoritative; inference only checks-against and optimizes-under.
- **Exact-with-interval grades, reusing the ADR-0007 vocabulary** as a keyword prefix on the operation: `ghost`≡`gr[0]` (Failure, never resume), `aff`≡`gr[0..1]` (may resume once), `lin`≡`gr[1]` (resume once), canonical `gr[*]`≡`gr[ω]` (multi-shot). Exact points are the common, encouraged form; the interval `0..1` exists for genuinely may-or-may-not-resume ops.
- **Omission ⇒ one-shot — a position-specific default.** A value grade defaults to unrestricted (`gr[ω]`) because over-using a value is harmless; a *resumption* grade defaults to **one-shot** because multi-shot is paid-for (ADR-0002). Same keyword meanings, position-specific *default*. No `multi` keyword: the rare, expensive opt-in wears the heavy canonical `gr[*]` by design — syntactic weight tracks runtime weight.
- **The grade is the sole source of multiplicity; the return arrow is the resume-value type** (default `()`), independent of it. Corollary (checked): an operation whose resume type is `Never` cannot be resumed, so it is multiplicity-`0` by construction.
- **Operation-labelled rows (Option E).** The row carries *operation* labels, so each label has a single multiplicity — ADR-0003's "each label's kind" stays literally true and the error-surface filter is exact. An `effect` groups operations for declaration and for **one** (possibly stateful) handler; a **row alias** (`type Parse = <peek, fail, choice>`) restores terseness; a handler discharges several operation-labels at once. Chosen over effect-labelled rows because lowering is inherently per-operation (per perform-site), making per-op multiplicity the honest substrate, and because mono-multiplicity effects would have fragmented stateful multi-operation handlers.
- **No provided/performed marker on the row** (resolves the `e3w` marker question). "Required from context" and "performed" are one fact viewed from two ends; multiplicity classifies the kind and nothing more is needed. The genuine first-class/second-class distinction is *capability reification* (ADR-0009), not a row bit.

## Consequences

- **`e3w` resolved.** Semiring values are `{0, 0..1, 1, ω}` from the existing grade quantale; they compose by its multiplication (usage `u` inside a resumption invoked `m` times is `u·m`; `0` absorbs, `ω` saturates). No capability marker.
- The parser/typechecker must support operation-labelled rows, row aliases, and the per-operation grade; effect-section parsing is tracked in `artex-ald`. The current front-end parses the `<Row>` as bare idents — to be reinterpreted as operation labels.
- Handler-checking must infer resume-count ≤ ceiling and tail-position — this is the hook ADR-0006 lowering and the `artex-l5p` soundness work both read.
