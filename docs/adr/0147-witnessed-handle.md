<!-- fable-5 · 2026-08-30 · context: the ysw5 gradual-boundary campaign — the owner-signed
     policy (witness the Dyn handle) mechanized. Produced by the options brief
     docs/design/witnessed-handle-options.md, one adversarial critic (the fold binds:
     the ordinary-ctor form is FORGEABLE — Buf(0,3,0) passes the guard → SIGSEGV back —
     and DESTRUCTURABLE — match extracts the raw ptr; the arith-death is
     path-conditional; the boxing is a real elaborate-tier pass, not one insertion
     rule), and one sealed-ctor probe (owner-sequenced "seal first, tag fallback"):
     THE SEAL HOLDS — a $-prefixed ctor name is lexer-rejected in expr, enum-decl,
     AND pattern position (AX0001; is_alpha lexer.ax:24-26 excludes $), while the
     compiler synthesizes $-named values freely ($abort eval.ax:214/1076, the
     $h/$kont namespace :1218-1238, the @whl parser markers; ax_ctor rt.ax:626-635
     stores names verbatim, no enum lookup; render/eq/GC name-blind — the GC pin
     probe-proven). F-rep-a (the dedicated leaf tag) is DEMOTED to a filed nicety —
     no longer load-bearing for soundness. Signed 2026-08-30. Design ACCEPTED. -->
---
status: accepted
date: 2026-08-30
bead: artex-ysw5 (the root — closes on acceptance); artex-bxnr (the census — resumes
  at L2 after); the campaign bead filed on acceptance
---

# ADR-0147 — The witnessed Dyn handle: the sealed `$buf` box and the boundary guard

## Context

The gradual boundary over f32 buffers was unguardable (a buffer and an int share a
tag — the ysw5 SIGSEGV) and unrefusable (the graph-replay idiom legitimately crosses
Dyn into Mat params). The owner signed: witness the handle — box a buffer crossing
INTO Dyn; guard the crossing OUT. The critic proved an ordinary ctor cannot carry the
witness soundly (forgeable, destructurable); the sealed-ctor probe then proved a
reserved name carries it at zero value-model change.

## Decision

1. **The representation: a sealed ctor value `$buf(ptr, count, elemtag)`** — an
   ordinary tag-4 ctor cell whose NAME is `$`-reserved: unspellable in user source
   (lexer AX0001 in expr/decl/pattern position), synthesized only by the compiler
   (the `$abort`/`$kont`/`@whl` precedent). Forgery and destructuring are impossible
   by construction; render (`$buf(…)`), eq, and the GC pin (probe-proven) are
   inherited name-blind. ZERO rt.ax/gc.ax/value-model change. `$`, not `@` (clean
   lexer rejection vs the messier parser-path `@`). F-rep-a (a dedicated leaf tag:
   prettier render, free len@8) stays FILED as a nicety, not built.
2. **The box (INTO seams): a materializing pass at the elaborate tier** — which has
   the types — inserting `$buf` construction at every implicit
   `TyArray("f32",..)→TyAny` crossing: infer_args-visible arg coercions, returns
   into Dyn, stores into Dyn lists/dicts/struct fields (the builtin positions
   list/push/insert/dict that bypass infer_args — the critic's correction), closure
   captures into Dyn slots, perform/resume Dyn payloads. The interp mirrors with
   `AVData("$buf",…)` at its equivalent seams. THE FIXPOINT ANCHOR: the insertion
   gate keys PRECISELY on `TyArray("f32",..)` (never Dyn-crossing generally) — no
   selfhost value has that type (probe-verified), so gen2==gen3 byte-identical.
3. **The guard (OUT seams)**: at infer_args:1423 / struct_args_ok:1645 /
   ctor_args_ok:1653 / get-then-typed / as_vec-on-Dyn — check name==`$buf` +
   elemtag matches + count==prod(dims) (static dims folded; symbolic dims via the
   in-scope evidence) → UNBOX the flat pointer (zero cost past the boundary; the
   typed kernel sees exactly today's representation) — else die named (the
   as_vec/MathFail template). Length-only rides the handle; per-axis shape stays
   with dims-as-data (ADR-0145) — not duplicated.
4. **Box and guard land ATOMICALLY in one gated slice** — boxing without unboxing
   would break every working crossing; the guard without the box has no witness.
5. **Known residual, filed not fixed here**: direct-path Dyn arithmetic (`h + 1` on
   a let/param path) inline-fixnum-adds on ANY ctor cell address silently — the
   fs_dyn gate (llvm.ax:3658) covers container-reader paths only. This predates the
   handle, affects all ctor values equally, and goes to the census ladder as its own
   rung.

## Amendment (2026-08-30, the W stop-hatch — owner-signed same day)

The atomic slice hit the literal↔symbolic wall: the std library's readers are
dim-GENERIC (Vec[f32,M,N]) — at a caller's guard site for a symbolic param there is
NO count to compare (the callee accepts any N); comparing was the wrong semantics for
symbolic targets. **The owner signed BIND-FROM-WITNESS**: literal targets COMPARE
(count==prod(dims), die named); symbolic targets BIND — is-$buf + elemtag → unbox +
the target nat binds from the handle's count, cross-checked against any other
in-scope evidence (the dims-as-data posture), die named on conflict. **The witnessed
handle joins by-length and by-value as the THIRD evidence source** (the E4b lineage) —
the std library's generic readers gain checked crossings AND their dims from one
mechanism. The W holder's literal-only WIP (elaborate_boundary in typeck.ax, wired
pre-elaborate_arrays; the fixpoint anchor held; all six faces flipped; the failures
were exclusively literal-boxed buffers reaching symbolic raw-readers) is the base the
completion extends.

## Amendment 2 (2026-08-30, the completion stop-hatch — owner-signed same day)

The bind-from-witness channel was VALIDATED reachable (dt_ae's AVar accepts runtime
terms — E4b's cg_lets precedent), but one pattern sits outside any param-attached
witness: std/vec STORES buffers inside Dyn lists and reads them through `load_f32` —
a raw builtin over an i64 address, no f32 param on the path. A boxed handle reaching
the raw floor read ctor bits as denormals; the same INTO seam must box for guarded
paths and not-box for raw paths — no local rule satisfies both. **The owner signed
BOTH defenses:**
- **The transparent floor**: `load_f32`/`store_f32` (and the FFI/sgemm edge) accept a
  `$buf` — one tag check, unbox, AND a free BOUNDS CHECK against the handle's count
  (the raw floor gains safety it never had; out-of-bounds dies named). Typed-param
  paths stay zero-tax (they hold the raw pointer post-guard). The floor tax is
  MEASURED at the gate (the pack/mm probes must not regress meaningfully).
- **Std adopts the witness**: std's buffer-accessor fns unbox explicitly ONCE
  (witness-aware), so hot loops pay the tag check once per access sequence, not per
  element.
The completion = the WIP box + the literal COMPARE guard + the symbolic BIND guard
(one-unknown binds =c; one-unknown-rest-known binds =c/product with a divisibility
death; 2+ unknown REFUSES named — the shape-words future) + the transparent floor +
the std unbox.

## Acceptance

- The six ysw5 faces flip: the SIGSEGV class dies named (a non-buffer into a typed
  kernel = guard refusal; a wrong-length buffer = guard refusal; a right-shaped
  buffer = guarded-correct execution).
- The AD/trace/graph suites green with ZERO source change (the replay idiom's
  crossings pass the guard — probe-backed).
- The fixpoint byte-identical (the empty-blast anchor); the full suite green.
- The census (artex-bxnr) resumes at L2 with the L1 rung finally landed as designed.

## Consequences

- Gradual typing's boundary promise becomes REAL for buffers: checked crossings,
  named deaths, zero cost inside typed code.
- The sealed-name technique (`$`-reserved ctors as unforgeable compiler-only values)
  is now a recorded pattern — future witnesses (other buffer elemtags, foreign
  handles) reuse it rather than inventing tags.
- NOT done here: F-rep-a; shape words on the handle; the direct-path arith rung;
  list/dict-of-f32 floors (census L5).

## Execution ledger

- W (the box + guard + floor): 525a956 — three attempts, three walls, all mapped in
  the amendments; the landed shape: (1) the box literal-only at INTO seams
  (elaborate_boundary, the WIP base — the fixpoint anchor held throughout); (2) the
  TIER-SPLIT guard: arm1 count-compares $buf (wrong shape dies named both tiers);
  the non-$buf arm via the new bufwit_bad builtin — NATIVE isfix (an int laundered
  into a typed kernel dies named citing this ADR — the ysw5 SIGSEGV surface, fully
  hardened), interp trust (AVInt cannot separate a raw buffer from an int without
  interprocedural witnessing — FILED, see below); (3) the READ-transparent floor:
  ll_bufwit at load_f32/arrf_at/call_sgemm — one tag-4 read discriminates (the seal
  makes $buf the only handle, no name deref), unbox + BOUNDS CHECK vs count*4 (OOB
  dies named — safety the raw floor never had); interp twins identical. DEVIATIONS
  (honest, recorded): the STORE-side floor is UNSOUND (a fresh buffer's
  uninitialized head can collide with the tag sentinel — reproduced, reverted;
  store stays raw/zero-tax; the read-side collision residual is astronomically
  rare and noted); the symbolic BIND proved UNNEEDED for the landed modes (mode-B
  buffers are Dyn upstream — reverted, the machinery validated and available);
  std unbox-once SUBSUMED by the floor (zero lib/std changes — the sanctioned
  redundancy finding). PERF PIN: 256³ matmul floor-ON == floor-OFF at 1.33s (zero
  measured tax); F1a/typed paths untouched.
- Acceptance: MET at 525a956 — all six formerly-failing units green (std_vec 12/0,
  trace 10/0, ad 70/70, graph_capture 10/0, autodiff_tensor exit 0 with CORRECT
  adjoints, graph_capture.ax hand==captured); natdim 92/92; the seal AX0001; the
  int-laundering face dies named; fixpoint twice, re-blessed, the full suite's own
  verdict green alone (29 examples, 10 tour chapters, 228 fmt-clean files).
  RESIDUAL FILED: interprocedural witnessing (so the interp's non-$buf arm can die
  rather than trust, and the symbolic BIND gains its customer) — a census rung.
- **Nested float-first literals** (artex-cjq): `[0.5]` inside a tuple, list, dict, struct field or enum
  payload is an ordinary list, as is one whose declared type is not an array (`let d: Dyn = [0.5]`,
  `-> List[f64]`), and so is any literal holding a non-number (`[0.0, "x"]`). A declared array type
  keeps the buffer, also inside a tuple, List, Dict, struct or enum type. A plain `let a = [1.0, 2.0]`
  and a direct operand stay buffers. The rule is one pass over the parsed unit (`nestlit.ax`).
  Consequences: the read floor and the boundary guard accept a List, and the guard refuses one whose
  length is not the declared count. An element of an UNtyped tuple carries no dimension, so
  `vdot(t.0, t.1)` needs a declared type. A typed read of a List reads the one
  element (ADR-0186; it used to pack the whole List on every read).
  `AX_MEMORY=manual-debug` still refuses to read a List as a buffer. Pins: `nestlit_tests.ax`.
