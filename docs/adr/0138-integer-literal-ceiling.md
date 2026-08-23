<!-- fable-5 · 2026-08-20 · context: beads artex-0fe0 + artex-dkjr, fixed via the wave-1
     worktree fan-out (the first parallel-agent integration batch). dkjr proved STALE
     (ADR-0107 shipped `_` separators 2026-07-29); the probe-first discipline found the
     surface's real defects instead: over-ceiling literals silently wrapping in BOTH
     bases, and the emitter's tag rendering wrapping from 2^61 — the tiers disagreed
     BELOW the refusal line. Per the "a resolved design becomes an ADR in the same
     session" rule; the posture decision was small but real. -->
---
status: accepted; IMPLEMENTED 2026-08-20 (the wave-1 batch commit)
date: 2026-08-20
bead: artex-0fe0 (carrier); artex-dkjr (stale — superseded by this posture)
---

# ADR-0138 — Integer literals refuse the fixnum ceiling named (AX0030); no bignum

## Context

Ints are tagged 63-bit fixnums (`n<<1|1`): the representable range is -2^62..2^62-1.
Literals above the ceiling silently WRAPPED — decimal via `str_to_int`'s own tagged-i63
accumulation, hex via `hex_val` — so `9223372036854775807` read as -1 and `2^62` as 0,
check-clean, both tiers. Worse: the emitter rendered tagged immediates as
`int_to_str(n*2+1)` computed in i63, wrapping from 2^61 — the NATIVE ceiling sat a full
bit below the interpreter's, a tier divergence beneath the refusal line.

## Decision

1. **The ceiling is named, not widened**: a decimal or hex literal above 2^62-1
   (4611686018427387903 / 0x3FFF_FFFF_FFFF_FFFF) is a positioned lex-time refusal —
   `error[AX0030] … exceeds the fixnum ceiling … (2^62-1: ints are tagged 63-bit
   fixnums)` — both tiers, repl included (the dynamic pole must not wrap what the
   compile path refuses). No bignum; the ceiling check is by digit-count/string
   compare, never by value (the checker cannot trust the arithmetic it is guarding).
2. **The emitter renders tags without arithmetic**: `lltag` produces `2n+1` by
   decimal-string doubling, replacing `int_to_str(n*2+1)` at all four sites — the full
   representable range is native-exact (corpus pre-scanned: no tracked literal ≥ 2^61,
   the self-build byte-identical).
3. `_` separators stand as ADR-0107 shipped them (dkjr was a stale observation; the
   0x7FFF_FFFF case is pinned correct).

## Consequences

- Accept-side pins the old wrap falsified now hold (ceiling positive, both spellings
  equal, 2^61 positive natively). numlit_tests carries them.
- Known residue: -2^62 is representable but unspellable as a literal (lexer literals
  are unsigned; negation happens at parse). Spell it as arithmetic if ever needed.
- AX0030 joins the ADR-0115 registry.
