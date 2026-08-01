<!-- fable-5 · 2026-07-29 · context: artex-y0yw.9 (developer ergonomics epic), on ADR-0111's
     foundation — lex/parse errors were positioned but type errors were positionless prose
     (`error: type error in `main`: Str + Int`) and resolution errors carried file only. This
     rung threads positions through the AST to the typechecker and adds did-you-mean. -->
---
status: accepted
---

# Diagnostics rung 2: AST atom spans — positioned type/resolution errors + did-you-mean

ADR-0111 gave lex/parse errors the rustc anatomy; type errors still had no pointer into the
source because the AST (`ast.ax::AE`) carried no positions, and every candidate route was
invasive: a span field on *every* variant rewrites every match in ~12 modules; a wrapper
variant (`ASpan(i, e)`) silently breaks every shape-sensitive match (`vcmp_is`, `is_let`,
`subst_ae`'s binop arms, codegen's fused branches) that would fall through to a `_` arm; a
side-table needs stable node identity the Dyn value model doesn't offer; and token re-scanning
from the prose ("find the first `+`") mislocates as soon as an expression repeats an operator.

## Decision

**Spans on the ATOM variants only; everything else locates through its leftmost atom.**

- `ANum`, `AStr`, `AVar`, `ACall`, `ACtor` each gain a trailing **span field** — the
  start-token index the parser was already holding when it built the node (-1 = synthetic).
  Atoms only, because (a) every payload stays within the ≤3-field scalar-codegen limit
  (`ALet`/`AIf` are already at 3 and *can't* carry one), (b) the shape-sensitive interior
  matches are untouched — no wrapper to fall through, no binop arity change — and (c) any
  subtree's position is recoverable: `ast.ax::ae_span` descends to the leftmost spanned atom,
  which is the subtree's first source token (modulo parens) — the caret Elm/rustc land on.
  Changing payload arity is the **fixpoint-friendly** property: a missed match site is a
  pattern-arity error the typechecker itself rejects loudly, never a silent behavior change.
- **The parser supplies real indices everywhere**, including desugars: `a[i]` spans the `[`,
  `!e`'s synthesized `ANum`s span the `!`, an interpolation hole spans the outer `istr:`
  token (the ADR-0111 rule), `@perr:` sentinels carry their index in the span field too.
  Rewrites (`subst_ae`, macro `expand`, `rw_arr`, `elab`) carry spans through verbatim.
- **The typechecker's diag re-walk emits `"@pos:<tokidx>:<msg>"`** (the ADR-0111 protocol —
  the driver's rendering is unchanged): a binop mismatch at `ae_span2(a, b)`, an unbound
  variable at its `AVar` span, a return-type mismatch at the body's **tail** expression
  (`ae_tail_span` descends the let-chain). `pos_wrap` keeps the position prefix intact while
  `def_err`/`front_err` prepend their qualifiers ("type error in `f`: ").
- **The fn record gains slot 8 — the fn's name-token index** — the anchor for fn-level
  reasons with no expression span (row/bounds/strict/failure-precondition errors get
  file:line:col + a caret on the fn name for free). It is an additive SLOT, deliberately
  **not** a per-fn `"@ftok:"` ftable key: the runtime map is a linear scan, and the key
  variant measurably taxed every `has(ftable, ..)` in the compiler — **+47% self-compile
  wall time**, vs. *zero measured cost* for the slot (identical wall time and byte-identical
  emitted IR on the pre-change source).
- **Resolution errors position via `"@mpos:<module>:<tokidx>:<msg>"`** — a *module-local*
  token index (resolve.ax lexes per module, so unit-wide indices don't exist there); the
  driver renders against that module's own source and path. Covered: selector visibility
  (`use m::{typo}`), not-imported bare refs (`rs_walk` now records each name's first-use
  token index as the refs/calls map *value* — consumers that only test membership are
  unaffected), and in-module duplicates (the second definition's name token). Qualified
  `m::name` visibility stays file-only (its pair list carries no index) — rung 3.
- **Did-you-mean** (`ast.ax::dym_*`): banded-cost Levenshtein, budget ≤ 2 (≤ 1 for names
  ≤ 4 chars), best match only, never a reserved (`@`)/internal (`$`) name; error-path only.
  Candidates per fault: unbound variable → the tenv in scope at the blame point, then unit
  fns; unbound fn → unit fns + the builtin surface; selector typo → the target module's
  actual pub exports; not-imported → the exact `use` line to add. Rendered as a `help:` line
  which the driver moves **after** the caret block (rustc's shape):

  ```
  error: unbound fn `helpr` in `main`: no module in this unit defines it
   --> /tmp/dg3.ax:2:20
    |
  2 | fn main() -> i64 { helpr(2) }
    |                    ^
  help: a function `helper` exists — did you mean that?
  ```

Fixpoint-disciplined rollout: seed re-blessed, `rebuild-native.sh` byte-for-byte,
`ax-test.sh` green (195 checks); `tests/diag_tests.ax` pins exact `@pos:` indices, the
suggestion texts, the no-suggestion cutoff, and the help-after-caret anatomy, alongside all
rung-1 assertions. Rebuild wall time: 9.86s → 10.20s (+3.5%), all of it the genuinely new
diagnostic code compiled three times — per-node cost is unmeasurable (see the slot-8 note).

## Consequences

- Type errors, unbound names, and resolution faults are now pointers into the source with
  rustc anatomy and a single best-effort suggestion; ADR-0111's "rung 2 pending" is realized.
- The atom-span invariant is load-bearing: new parser constructions must supply a real token
  index (or -1 for synthetic); new AE consumers bind the extra field or the typechecker
  rejects them — the failure mode is loud by design.
- The refs/calls maps from `rs_walk` now carry token indices as values. Anything that starts
  reading those values as counts must be revisited (today every consumer is membership-only).
- **Rung 3** (bead filed): position refinement/VC failures and effect-row violations at the
  offending *op site* (not the fn anchor), grade errors, qualified-access resolution, stable
  error codes, `--json` diagnostics.
