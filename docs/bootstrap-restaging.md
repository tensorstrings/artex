# Bootstrap re-staging (SUPERSEDED)

**Superseded 2026-07-05 by ADR-0064 §"Migration vehicle".** This document predated the native
toolchain (artex-0tb.14): it designed a host-built module-capable intermediate (`axc_mod`) and a
new `bootstrap-staged.sh` to re-anchor the fixpoint on it. `scripts/rebuild-native.sh` has since
become that machine in general form — a checked-in, possibly-stale binary seed
(`compiler/seed/axc.ll.gz`) re-anchoring on a gen2==gen3 byte-for-byte fixpoint from current
source. The module-dialect flip (ADR-0064 Rung 2) needs no new chain: refresh the seed to a
module-capable one, flip the source, run the same script.

What remains true and now lives in ADR-0064:

- The frozen Rust host must never be taught module syntax; it can only ever compile flat source.
- The flip therefore invalidates every host-anchored step (`ax bootstrap`, `emit-self`, and —
  discovered after this doc was written — the host's runtime parse of `SELFHOST_SRC` behind
  every `ax check`/`ax verify`), which is why the flip is Rung 2, gated on the `artex-ypp`
  host-residue retirement.
- The fixpoint stays byte-for-byte (ADR-0033); only its anchor moves — to the native seed chain.

The `axc_mod`/`bootstrap-staged.sh` mechanics are dead; do not resurrect them
(`git show e63034d^:scripts/bootstrap-staged.sh` for the historical draft).
