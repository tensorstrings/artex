<!-- fable-5 · 2026-08-07 · context: bead artex-ytea (ADR-0008's checked half; VISION Arc 1's
     quantity facet, part 1 of 2 with ADR-0127). Produced by the shared ytea/l5me research
     dossier, a design draft, and one adversarial critic whose probes found THREE pre-existing
     runtime bugs on the exact floor the ceilings stand on (artex-caql/8y8i/jo27 — the
     probe table rides the beads) and killed/confirmed every drafted fork. Owner decisions:
     bare-op default = gr[0..1] with a `strict effect` opt-in realizing the exactly-once
     reading on the gradient (the ADR-0093 pattern); sequencing = floor-first with the
     combined schedule (fix 8y8i → caql → land S1 → fix jo27 PROPERLY, no defer — owner:
     "we are trying to make this thing cracked" — → S2/S3). Design ACCEPTED. -->
---
status: implemented (F1–F3 landed with the floor campaign; S1 c25f7aa, S2 786cd9b — incl. the
  artex-xru8 directed-tail-gate rider — S3 with this commit. One amendment discovered by the
  corpus: the resume-type bit is a TRI-STATE — a mult-0 op with an OMITTED resume type is
  coherent (effects.ax's `ghost fail(code: i64)`); only a declared non-`Never` type is the lie
  AX0028 rejects.)
---

# Operation multiplicity ceilings: declared, checked, single-sourced

ADR-0008 declared the multiplicity vocabulary (ghost/aff/lin/gr[…] as op-declaration
prefixes) but shipped only two ad-hoc bits: `@m:` (written solely by a positional
`gr[*]` token peek) and `@mz:` (written solely by `-> Never`). Everything else in the
keyword set is tolerated-but-discarded; nothing checks a clause's realized resume
count against anything; and the critique's probes showed the runtime floor beneath is
wrong in three places (args dropped on the driver path; the interpreter's one-shot
identity applied to non-tail clauses; resume-in-hoisted-loop severed from its
continuation). This ADR completes the declared-and-checked half on a repaired floor.

## Decision

### The `@mc:` single-source derivation law

`scan_effect` gains a real forward op-grade prefix parser (both positional peeks die)
accepting the full ADR-0008 keyword set — `ghost`/`aff`/`lin`/`gr[n]`/`gr[a..b]`/
`gr[*]` — writing `@mc:<op>` = the ceiling interval. `@m:` and `@mz:` become derived
views maintained by the same writer under the law: **`@m:` present ⇔ hi > 1; `@mz:`
present ⇔ hi == 0**. Zero churn in the six reader files; `$`-prefixed synthetic ops
skipped by every new iteration. `ghost`/`gr[0]` ops thereby join the mult-0 error
surface (row classification, V sites, VCs, abort lowering) — a user-facing semantic
change, pinned (today they are silently one-shot with natively-dropped args).

**Bare ops default to `gr[0..1]`** (at-most-once, the affine default — ADR-0008's own
reading; the corpus's drop-clauses stay legal; drop = abort-to-handler, tier-coherent
once artex-8y8i lands). **`strict effect`** is the gradient's other end: within
`strict effect E { … }`, a bare op reads as `gr[1]` (exactly-once — no abort branch
in its contract; the clean shape ADR-0006/udct's lowering wants), with explicit
`gr[0..1]` still available per-op inside. One keyword, declaration-local reasoning,
no module-level dialect risk. The future refinement assist ("verify reports where
`strict` is safe to add") layers on without new surface.

**Declaration coherence is checked bidirectionally**: `gr[0]` with a non-Never resume
type is rejected (the type would be a lie), and `gr[n≥1]`/`gr[*]` with `-> Never` is
rejected (today's dual-key incoherence). One code, two messages: **AX0028**, raised
in the grade twins. Ceiling violations themselves are **AX0027** (over-resume vs
dropped-resume-under-gr[1] messages), marker strings chosen clear of the `"expected "`
/`"returns "` needles, registered before the grade catch-all per ADR-0115 discipline.

### The realized-resume check

A new `@h:` scan in grade.ax's gd_ok/gd_err twins: per handler clause,
`usage({resume}, clause_body)` against the op's `@mc:` ceiling. Semantics per the
critique: alt-hull over branches; `resume` under `ATry` has lo=0 (the abort path
drops — honestly); a clause branching into a mult-0 op includes 0. **Resume inside a
`$loop$` helper ω-scales** (usage through a loop recursion is `·(0,ω)` — NOT the
one-recursion transparency mirror, which is a set-union idiom and a category error
for counting; this imports ADR-0127's ω into this check, an owned cross-dependency).
The binder-named-`resume` shadowing limitation is documented, not solved.

### The udct contract: derivation, not write

Check-time ftable writes are architecturally dead (gd_err's table is local;
`compile_ll` re-parses fresh — only parse-written keys survive, by re-derivation).
The `@mr:<hname>:<op>` fact (checked realized interval + tail bit) is therefore a
**pure derivation** any consumer recomputes from `@h:` + `@mc:` in its own ftable —
deterministic, two lookups + one walk. The key shape is the contract; no plumbing.

### The floor (prerequisite campaign, sequenced by the owner)

The ceilings certify nothing until the runtime honors them:
1. **artex-8y8i** first — the interpreter's one-shot identity gates on
   `is_tail_resume` exactly as the native ladder does; everything else routes through
   `perform_ms` (the trail exists per frame; probe p3 proves interp driver drop =
   abort works). This closes the p11 divergence no checker can catch.
2. **artex-caql** — the native driver call gains argument slots
   (`ax_ms_perform_op(frame, opid)` → args threaded); probes p8/p13/p14 pin.
3. **artex-jo27** — resume inside hoisted loop helpers gets its continuation binding
   carried (`seed_hstack` gains `$kont`), fixed **properly at whatever depth the fix
   requires** (owner decision — no reject-and-defer). Probe p5 (3 → 18) pins.
ytea S1 (parse-side, fixpoint-neutral) may land between fixes; S2 lands only after
all three.

## Slices

F1 (8y8i) → F2 (caql) → **S1** (prefix parser + `@mc:` + derivation law + `strict
effect` + AX0028 + gr[0]-joins pins) → F3 (jo27, full fix) → **S2** (the `@h:` check
+ AX0027 + the ω-loop rule + the ~3 drop-clause re-pins under the gr[0..1] default)
→ **S3** (observable pins for gr[0] ops across row/V/VC/lowering; the udct
derivation documented + demonstrated). Each gated; per-slice commits; probes
p1–p14 graduate into the test suite as tier-coherence pins as their fixes land.

## Acceptance

Every keyword in the ADR-0008 set is recorded and checked; the derivation law holds
by construction (pinned per spelling); double-resume/dropped-resume under finite
ceilings are positioned AX0027s; `strict effect` flips the bare default locally;
AX0028 rejects both incoherence directions; probes p1/p2b/p5/p8/p11/p13/p14 all
produce tier-identical correct answers as suite pins; fixpoint byte-for-byte
throughout; the full gate green per slice.
