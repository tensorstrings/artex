# The stage-0 seed's grammar is frozen — the host is a differential oracle on the shared subset only

Owner decision (2026-07-07), sharpening ADR-0033/0036/0068. Surfaced by artex-u66m while
auditing host↔native parser divergence for the front-end soundness pass (artex-nuc4/n0pe/pve6/v68u).

## Context

The Rust crate is the **stage-0 seed** (ADR-0036): it built `axc` once and is otherwise
*history*, slated for retirement under the full-Artex-over-LLVM endgame (ADR-0068). The load-
bearing correctness invariant is the **bootstrap fixpoint** (ADR-0033): the self-hosted compiler
compiles its own source and reproduces its output byte-for-byte.

Nothing kept the seed's **parser** co-evolving with the self-hosted surface. The self-hosted
parser (`selfhost/parse.ax`) has since grown constructs the seed's parser (`src/lexer.rs` /
`src/parser.rs`) never got. Confirmed native-only surface that the host **rejects at parse**:

- **Array literals** `[e0, e1, ..]` (ADR-0051 / artex-ypp.4.1) — native parses, typechecks, and
  RUNS them (`let a = [10,20,30]  get(a,0)+get(a,2)` → 40); the host says
  `parse error: expected expression, got LBracket`.
- **`macro` declarations** (the elaboration surface, ADR-0042) — self-hosted only; the shipped-
  files parity test already skips modules the host can't `load_modules`.

So the seed and the self-hosted compiler no longer accept the same language. The host==native
equivalence that a naive reader (or a differential test) might assume does **not** hold for
native-only surface.

This matters because a test *does* use the host as a differential oracle:
`self_hosted_checker_matches_host_on_shipped_files` (jit.rs) compares the self-hosted
`tc_err`/`gd_err` verdict against the host `typeck`/`grade` on every shipped `.ax`. It is honest —
it **skips** files the host can't parse — but that means native-only constructs get *no*
differential coverage from it, silently.

## Decision

1. **The seed's parser is FROZEN at its bootstrap-era grammar.** We do not backport new surface
   (array literals, `macro`, future constructs) into the Rust seed — it is being retired
   (ADR-0068), and every hour spent widening it is spent on history.

2. **The host is a differential oracle only on the SHARED SUBSET.** Where both parse a program,
   their check verdicts must still agree (that gate stays). Where only the self-hosted compiler
   parses it, the host has *no verdict* and is not ground truth — treating it as such is a
   category error.

3. **Native-only surface is validated by the fixpoint (ADR-0033) + the self-hosted checks**
   (`tc_err`/`gd_err`/grade/resolver), not by host agreement. New self-hosted surface owes its
   own `.ax`-level tests, not a host comparison it can never satisfy.

4. **Differential tests must fail-closed on the skip, not silently.** When a shipped file is
   skipped because the host can't parse it, that is expected for native-only surface — but the
   skip should be *named* (the construct, this ADR) so a genuine host-regression can't hide behind
   "the host couldn't read it either".

## Consequences

- Reviewers and tests must not read `host rejects / native accepts` as a native bug; for the
  constructs above it is native being *ahead* of a frozen seed. (It can still be a native bug in
  the other direction — native accepting genuinely malformed input — which is what
  artex-nuc4/n0pe/pve6/v68u closed.)
- The list of known native-only surface (array literals, `macro`) is documented here and pointed
  at from the parity test; extend it as the surface grows.
- **Not covered by this ADR:** float/f32 literals are a *different* problem — native *parses*
  them but its self-hosted resolver *rejects* them (`fval`/`arrf_lit` are implemented builtins
  missing from `verify.ax`'s `ub_names` whitelist), so they fail end-to-end on the `axc` path.
  That is a native-internal staleness bug, filed separately — not a host/native grammar
  divergence.
- The clean resolution of the whole class is ADR-0068 finishing: once the seed is retired, there
  is one grammar and the oracle question dissolves.
