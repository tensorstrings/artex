<!-- fable-5 · 2026-07-29 · context: artex-y0yw.7 (ergonomics epic) — reconciling the two effect-row
     spellings in the decision record; docs-only, no grammar change. -->
---
status: accepted
---

# `performs` is the canonical row spelling; `<>` is reserved to row aliases

The decision record carries two spellings of the effect row. ADR-0007 spent the angle brackets on
it (`fn f(..) -> T <Cost, CastFail>`) and ADR-0014 added the disambiguation rule ("row parsed
immediately after the return type, before any `where`"). But the row surface that actually shipped
through self-hosting (ADR-0089/0090/0093/0096) is the `performs` keyword family, and the parser
(`compiler/selfhost/parse.ax`) implements **only** `performs`. This ADR records the resolution:
the shipped spelling is the canonical one.

## Decision

**`performs` is the canonical, human-facing effect-row spelling on function signatures.** The full
family, all shipped:

```
fn f(x: i64) -> i64 performs op, op2          // concrete row (ADR-0073/0089)
fn f(x: i64) -> i64 performs                  // empty row = declared pure
fn twice[E](f: () -> i64 performs E) -> i64 performs E   // row variable (ADR-0090)
fn run(f: () -> i64 performs <= ask) -> i64 performs     // strict subset ceiling (ADR-0093)
fn f(x: i64) -> i64 performs raise where x < 0           // failure precondition (ADR-0096)
```

Words won over sigils in practice: `performs` survived contact with the whole corpus, and it
composes with `where`-refinements, the `<=` strict bound, and row variables with no
disambiguation machinery at all — a keyword head means the predicate grammar and the row grammar
never fight over `<`. It also matches the ergonomics consensus from the prior art (Koka, Unison,
Flix): the effect row appears only at abstraction boundaries — signatures — and a readable word
at a boundary beats a sigil.

**The angle-bracket row survives in exactly one position: the type-position row alias**
(ADR-0008), e.g. `type Parse = <peek, fail, choice>`. It is **not valid on fn signatures**.
ADR-0007's own safety argument ("`<>` is safe only because effects appear solely in type
position") still holds for the alias — narrowed, it holds trivially.

## What this amends

- **ADR-0007**: the sigil-budget entry "`<>` = effect row" narrows to "`<>` = row alias (type
  position only)"; the worked-example signatures (`-> T <Cost, CastFail>`) are superseded by
  `performs`. Everything else in ADR-0007 stands, including "never reintroduce `<>` for generics."
- **ADR-0014**: the "effect row immediately after the return type, before any `where`"
  disambiguation rule is **moot for signatures** — with a keyword head there is nothing to
  disambiguate. The bare `<`/`>` comparisons, `&&`/`||`, and boolean literals decided there stand.
- **ADR-0008**: the row alias and operation-labelled rows stand unchanged; its note "the current
  front-end parses the `<Row>`" is superseded by the `performs` clause.

## Consequences

- One spelling on signatures, docs and corpus already agree with it; the most visible surface
  inconsistency in the decision record is closed. No grammar or corpus change — this ADR records
  shipped reality.
- **Accepted wart:** `performs <=` was a lexer-forced compromise — ADR-0093 wanted `performs!`
  but a lone `!` was rejected by the lexer. It stays as-is until/unless the upcoming prefix-`!`
  work (ADR-0106, `artex-y0yw.3`) motivates revisiting; deliberately not redesigned here.
- CONTEXT.md's **Effect row** entry now names the `performs` spelling and marks the row alias as
  the only surviving angle-bracket form.

Cross-references: ADR-0007/0014 (amended as above), ADR-0008 (row alias retained), ADR-0073/0089/
0090/0092/0093/0096 (the shipped `performs` family), ADR-0106 (upcoming prefix `!`), `artex-y0yw.7`.
