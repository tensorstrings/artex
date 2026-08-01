<!-- fable-5 · 2026-07-29 · context: artex-y0yw.10 (developer ergonomics epic). The formatter
     research consensus: gofmt won by shipping zero-config EARLY, before community styles could
     form; Prettier's frozen-options regret marks the other road. Artex is pre-1.0 — the timing
     window is open exactly once. First implementation attempt died in a machine-memory blowup;
     the post-mortem is a design constraint recorded below. -->
---
status: accepted
---

# `ax fmt`: the zero-config formatter — line-preserving v1, two hard guarantees

The corpus carried three formatting dialects (same-line `else { if`, block-indented, hanging
dispatch tables), tab/CR strays, and drifting continuation indents; docs/style-guide.md §9
could only *describe* the canon. This ADR makes the machine enforce it. The CLI verb set
(ADR-0098/0099) grows by `fmt`: `ax fmt [--check|--verify] <file.ax|dir>...`.

## Decision

**v1 is a LINE-PRESERVING NORMALIZER in the gofmt spirit — zero options, source-byte based.**

- **Source bytes, not tokens.** The lexer cooks its tokens (hex → decimal, escapes resolved,
  comments dropped as trivia), so a token-stream reprinter cannot reproduce comments or
  literal spellings. `fmt_src` (compiler/selfhost/fmt.ax) walks raw bytes with a scanner that
  mirrors lexer.ax's protected regions exactly — strings incl. `${}` holes via the shared
  `interp_hole_end`, `//`-family and nestable `/* */` comments — and copies protected bytes
  VERBATIM.
- **Canonicalized:** opener-relative 4-space indentation (a line indents to the formatted
  indent of the line that opened the innermost still-open bracket, +4; closer-first lines
  align to the opener's line — so dense legacy chains stay flat instead of marching right);
  no trailing whitespace; CRLF→LF; blank runs of 3+ collapse to 1, leading blanks drop, one
  EOF newline; `,` and lone `:` take no space before / at least one after (wider runs after
  a comma survive — comma-aligned tables are sacred, as are runs before trailing comments);
  `->`/`=>` get a space each side; 2+ space runs touching an operator byte collapse to one.
- **Deliberately NOT in v1 (v2 candidates):** max-width Wadler-style re-breaking, line
  joining/splitting, brace placement, `performs`/`where` clause reordering, inserting spaces
  the author omitted around binary operators.
- **Two hard guarantees**, unit-pinned in tests/fmt_tests.ax and corpus-enforced by the gate:
  1. **idempotence** — `fmt_src(fmt_src(x)) == fmt_src(x)`;
  2. **lex equality** — `lex(x) == lex(fmt_src(x))` token-for-token. The lexer drops
     whitespace and parse.ax recombines multi-char operators by token-stream adjacency, so
     token equality IS parse equality.

## The memory constraint (why the sweep is per-process)

The default runtime never frees (the AX_GC=1 soak is broken, artex-8uye): an in-process sweep
of the ~130-file corpus accumulates every intermediate string of every file — the first
implementation attempt ate machine memory twice. The guarantee sweep therefore runs **one file
per process**: ax-test.sh loops the corpus and spawns `axc fmt --verify <file>` under a vmem
cap (`ulimit -v`) + timeout; each file's leaks die with its exit. Measured bound: ~235MB peak
RSS on the largest file (llvm.ax), ~0.3s. Rule of thumb now on the record: **corpus-scale
batch work in Artex tooling must be subprocess-per-item until the collector lands.**

## Consequences

- `style(artex-y0yw.10)` applied fmt corpus-wide: 32 files, 542 lines, whitespace-only —
  verified by the fixpoint gate (gen2 == gen3 byte-for-byte post-re-bless) and the full suite.
- The gate now fails on any file whose formatting regresses either guarantee, and
  `ax fmt --check` gives CI/editors the rustfmt exit-code contract (0 clean / 1 with a
  `would reformat:` list).
- A found bug rides the same trap the guarantees exist to catch: an unescaped `${ x }` in a
  test's string literal became a live hole whose unbound variable SEGFAULTED the interpreter
  instead of failing resolve — filed as artex-jrq7.
- v2 (width-aware breaking) waits until the corpus has lived under v1 long enough to know
  what it actually wants re-broken.
