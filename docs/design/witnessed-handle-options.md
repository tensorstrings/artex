<!-- opus-4.8 · 2026-08-30 · context: WITNESS THE DYN HANDLE — the owner-signed policy
     resolving the ysw5 gradual-boundary impasse (bd artex-ysw5; the census ladder's L0
     fork, bd artex-bxnr). The L1 stop-hatch found BOTH arms infeasible on the current
     tree: the GUARD arm is impossible because ADR-0136/0145's headerless f32 buffers
     carry no runtime length and a buffer ptr is an AVInt indistinguishable from an int
     (the SIGSEGV floor); the REFUSE arm over-refuses because the Dyn->shaped absorption
     is load-bearing for the graph-replay idiom the whole AD/trace/graph suite is built
     on. THE SIGNED POLICY: when an f32 buffer crosses INTO Dyn, box it as a tagged handle
     carrying length (+shape where known); typed-tier flat buffers stay unchanged (the
     ADR-0136/0145 doctrine binds the typed tier, not the Dyn-boxed form); the implicit
     Dyn->shaped crossing becomes GUARDABLE (as_vec-style, die named); the replay idiom
     keeps working; the SIGSEGV class dies. This brief is the mechanism floor: probe-backed
     (every path /tmp/wh-probes/, run via scripts/ax at HEAD 81a1540, the built axc current),
     produced for the critic pass -> ADR-0147 -> the ladder slices.

     HEADLINE PROBE RESULTS (all verbatim in §1; every path /tmp/wh-probes/):
     (1) An f32 buffer crossing INTO a Dyn param renders `<value>` — an opaque raw pointer
         (p1_into_dyn.ax). It carries NO length, NO tag, NO discriminator.
     (2) A size-2 buffer through Dyn into Vec[f32,3] CHECKS OK, reads past the malloc
         (p2_face1.ax); an int 7 through Dyn into the same kernel CHECKS OK and SIGSEGVs
         — core dumped (p2_face1b.ax). The memory-unsafe face, reproduced at HEAD.
     (3) A bare buffer through Dyn in arithmetic (`d + 1`) CHECKS OK and RUNS EXIT 0 —
         SILENT pointer math on the raw malloc address (rep_bare_arith.ax). The silent-
         wrong-arith face.
     (4) THE REUSE FINDING: a value boxed as an ORDINARY CTOR (`Buf(ptr,n,et)`) crossing
         Dyn renders NAMED `Buf(140000, 3, 0)` (rep_ctor.ax) — not `<value>`; and
         arithmetic on it (`h + 1`) RUNS EXIT 1, the ax_arith_die named death
         (rep_arith.ax). Both behaviors — the named render, the arith refusal — are
         INHERITED from the ctor/ENUM machinery. No rt.ax, no gc.ax, no new tag.
     (5) The replay idiom (ad_tests.ax:689 nx4_adj — gj(u:Dyn) -> ma2(get(u,0),..):Mat[f32,2,2]
         in a named fn) CHECKS OK and runs native exit 146 == 111506 & 255 (p4_replay.ax):
         the acceptance customer works today and must keep working.
     (6) The GC is already handle-ready: the conservative scan (gc.ax:219-237) routes any
         cell whose first word is tag >= 6 (the F64 leaf precedent, tag 6) to the
         conservative arm — marked, words scanned as values, the buffer ptr word pins the
         registered malloc entry. A boxed handle needs ZERO gc.ax awareness. -->

# The witnessed Dyn handle: the options brief (artex-ysw5, the L0a-refined policy)

*A pre-ADR mechanism brief. The owner signed WITNESS THE DYN HANDLE after the L1 stop-hatch
proved both arms of the census's guard-or-refuse infeasible on the current tree (ysw5 notes,
2026-08-30). The charter — when a typed f32 buffer crosses INTO Dyn, box it as a tagged handle
carrying its length so the implicit Dyn->shaped crossing OUT becomes a real runtime guard
(as_vec-style, die named on mismatch); the typed-tier flat buffer (sgemm fidelity, ADR-0136/0145)
stays byte-for-byte unchanged — the doctrine binds the typed tier, NOT the Dyn-boxed form; the
graph-replay idiom keeps working; the SIGSEGV class dies. NOT: a runtime shape header on typed
f32 arrays (ADR-0145's stop-hatch, rejected); per-axis shape evidence (E4b/dims-as-data already
covers it — do not duplicate); a refuse+trust-casts unchecked boundary (rejected, ysw5).*

**Motivation, one sentence.** The gradual edge `ty_compat(TyAny, TyArray("f32",..)) => true`
(typeck.ax:320 via is_array_named:312) launders a Dyn value into a literal-dim f32 kernel with no
runtime guard — because a typed f32 buffer is a bare `mem_alloc` pointer (parse.ax:3505 `arrf_lit`)
that on the interp tier rides an `AVInt` payload indistinguishable from an int (eval.ax:451) and on
the native tier is a raw low-bit-0 word indistinguishable from a heap cell — so the boundary has
NOTHING to check; the fix is to give the Dyn-crossing form the one witness the guard needs (a
length), reusing the value model's existing box precedent so the typed hot path pays nothing.

---

## 0. On the table, already made, deferred

**On the table:** F-cross the crossing map (which seams box, which guard; static vs dynamic); F-rep
the handle representation (new tagged leaf cell / reuse the List header / reuse the ctor-ENUM cell —
the sizing against every consumer); F-shape (length-only vs shape words on the handle); F-guard (the
OUT check + its hot-path cost); F-replay (the ad_tests.ax:689 idiom end to end); F-tier the interp +
FFI parity.

**Already made, and this brief conforms to it:**
- **The headerless f32 doctrine (ADR-0136, reconfirmed ADR-0145 amendment 2026-08-30).** A typed
  f32 array carries NO runtime shape: `arrf_lit` is a bare `mem_alloc(len*4)` returning a raw
  pointer (parse.ax:3505); `mat_new` discards its axes at allocation (`mat_new(m,n) = vec_new(m*n)`,
  parse.ax:3590); `len` on a typed f32 array compile-time-folds to the axis PRODUCT (parse.ax:3304-3307,
  a Mat folds to `m*n`). **The policy KEEPS this for the typed tier** — the box lands only where the
  buffer becomes Dyn.
- **The F64 box precedent (the value model's own answer).** A boxed f64 is a tag-6 heap cell:
  interp `AVData("F64",[AVInt(h)])` (eval.ax:431 `mkf`), native `ax_boxf` (llvm.ax:604) — a leaf the
  GC's conservative arm handles (gc.ax; the "unregistered pointer skip" comment eval.ax:452). The
  handle is the SAME move one field wider. This brief does not invent a representation; it reuses this.
- **The as_vec/vcast guard machinery (ADR-0129 N4, ADR-0136 L6).** `as_vec` already lowers to
  `vcast_chk`/`vcast_list`/`vcast_lit` (parse.ax:3308-3328) which compare a count and `math_fail(code)`
  on mismatch (parse.ax:3590 `inject_vcast_prelude`; codes 5-10, lib/std/vec.ax:81-87). **This IS the
  guard template** — it just never fires at the IMPLICIT crossing because a bare buffer has no witness
  (parse.ax:3311 "a bare buffer poisons loud+nan"). The handle gives it the witness.
- **The ADR-0140 G0b loud-death law.** Arithmetic on a non-numeric cell (`Str/List/Map/enum/closure/
  struct`) dies NAMED via `ax_arith_die` (print + `sys_exit(1)`; rt.ax:116,147). A boxed handle IS
  such a cell — so `handle + 1` refuses named for FREE (probe rep_arith below), which is the POINT.
- **The empty-blast fixpoint anchor (the E1/E4a discipline).** The selfhost compiler unit crosses NO
  f32 buffers into Dyn (it is integer/string/list code) — so the box/guard insertion fires on ZERO
  selfhost sites, `gen2==gen3` holds byte-identical, exactly as E4a's empty-natset anchored its fixpoint.

**Deferred, explicitly (the "the handle does NOT do" list):** a runtime shape header on typed f32
arrays (ADR-0145's rejected `ax_dim` route — the typed buffer stays flat); per-axis shape EVIDENCE
(E4b's natb + dims-as-data already ground nats from a carrier's dims field — the handle carries a
LENGTH for the guard, not the shape-evidence channel; §F-shape); a by-contents `eq` on handles
(pointer-identity is the v1, matching lists); boxing the OTHER dynamic element floors (list/dict of
f32 — the census L5, rides after this).

---

## 1. THE FLOOR — every crossing measured (probes verbatim, /tmp/wh-probes/)

Every row at HEAD 81a1540, built `axc` current, run via `scripts/ax`. `\${` in the .ax below is the
literal source. **Tier note:** rows decided by `ax check` gate both tiers (the shared front end);
rows that RUN report the native exit.

| # | crossing | verdict today | value / exit | probe |
|---|----------|---------------|--------------|-------|
| a | f32 buffer INTO a Dyn param, then `to_str` | renders **opaque** | `<value>` (a raw pointer) | p1_into_dyn.ax |
| b | size-2 buffer through Dyn INTO `Vec[f32,3]` kernel | **checks OK**, reads past malloc | run exit 1 (garbage/OOB) | p2_face1.ax |
| b1 | int `7` through Dyn INTO `Vec[f32,3]` kernel | **checks OK**, **SIGSEGV** | `Segmentation fault (core dumped)` | p2_face1b.ax |
| c | bare buffer through Dyn in arithmetic (`d + 1`) | **checks OK**, **silent** | run **exit 0** (pointer math) | rep_bare_arith.ax |
| d | a CTOR value (`Buf(p,n,e)`) through Dyn, `to_str` | renders **named** | `Buf(140000, 3, 0)` | rep_ctor.ax |
| e | arithmetic on that ctor value (`h + 1`) | **checks OK**, **dies named** | run **exit 1** (ax_arith_die) | rep_arith.ax |
| f | the replay idiom (ad_tests.ax:689 nx4_adj) | **checks OK**, **works** | native exit 146 == 111506 & 255 | p4_replay.ax |

**The load-bearing readings.**

- **(a) is the representation gap.** A typed buffer crossing into a Dyn param keeps its raw
  `mem_alloc` pointer (parse.ax:3505) — `to_str` finds no valid cell tag and prints `<value>`.
  Verbatim:
  ```
  crossed into Dyn; value renders as:
  <value>
  ```
  The value carries no length, no element tag, no witness — everything downstream must TRUST the
  static type, and the static type is `Dyn`.

- **(b/b1) is the ysw5 root, memory-unsafe.** A size-mismatched buffer through Dyn into a literal-dim
  kernel checks OK because `ty_compat(TyAny, TyArray("f32","3")) => true` (typeck.ax:320) at the OUT
  seam (infer_args:1423), and the kernel then does raw `load_f32` at static offsets 0/4/8
  (parse.ax:3299 — a literal index on a typed source is guard-free). A size-2 buffer read at offset 8
  is past its 8-byte malloc (b); an INT `7` untagged to the raw pointer `3` and dereferenced is the
  SIGSEGV (b1). Verbatim:
  ```
  === P2b face1b (int 7 into Vec[f32,3]) ===
  ok
  check exit=0
  Segmentation fault (core dumped)
  ```
  **This class is what the policy kills.**

- **(c) is the silent-wrong-arith face — the subtlest.** A bare buffer flowing through Dyn into a
  numeric op does NOT die: the raw pointer is low-bit-0 (not a fixnum), so `ax_arith_add` reads
  `load64(ptr,0)` as a cell tag — arbitrary f32 bytes — and either matches a tag by accident or
  falls through, here producing a plausible int at **exit 0**. Verbatim:
  ```
  === bare buffer + 1 through Dyn (TODAY) ===
  ok
  check=0
  run=0
  ```
  Contrast (e): the same arithmetic on a properly-tagged cell dies named. **Boxing converts (c)'s
  exit-0 silence into (e)'s exit-1 named death** — the doctrine's whole point, inherited free.

- **(d/e) IS THE REUSE FINDING.** A value carried as an ordinary ctor (`struct Buf { ptr, n, et }`,
  an ENUM cell natively / `AVData` on interp) crossing Dyn renders NAMED and refuses arithmetic
  NAMED, with zero new machinery:
  ```
  === rep_ctor: ctor through Dyn, render ===
  renders as:
  Buf(140000, 3, 0)
  === rep_arith: (handle-like ctor) + 1 ===
  ok
  check=0            (Dyn, so check admits it)
  run=1             (ax_arith_die: non-numeric operand, ADR-0140 G0b)
  ```
  Every property the handle needs — a named render (`to_str` dispatches on the ENUM tag), an arith
  refusal (rt.ax:147), GC-safety (the ENUM cell is a registered heap object), structural `eq`
  (rt.ax:62) — is INHERITED. The handle is not a new kind of value; it is a ctor the emitter inserts.

- **(f) is the acceptance customer, green today.** The nx4_adj replay idiom — `gj(u: Dyn, v: Dyn)`
  passing `get(u, 0): Dyn` into `ma2: Mat[f32, 2, 2]` inside a NAMED fn, the backprop closures
  building `list(d, z2())` — checks and runs correct (native exit 146 == 111506 & 255). Under the
  policy each of its crossings must pass the guard (§F-replay).

---

## THE CROSSING MAP (F-cross) — where the box lands, where the guard fires

The box lands at every seam a typed f32 buffer becomes Dyn (INTO); the guard fires at every seam a
Dyn value becomes a typed f32 target (OUT). **The finding: every seam is STATIC** — the emitter
knows the crossing at compile time, because the crossing is exactly a `tc` coercion between a
`TyArray("f32",..)` and `TyAny`, and `tc` runs at compile time on both sides. There is no
dynamic-dispatch crossing to discover at run time.

### INTO Dyn — the box seams (all static; the box is a ctor call the emitter inserts)

| seam | site | today's representation | box at |
|------|------|------------------------|--------|
| fn arg -> Dyn param | infer_args, param type `TyAny`, arg `TyArray("f32",k)` | raw ptr as the arg word | the call arg |
| return into a Dyn context | a fn returns `Vec[f32,N]` used where `Dyn` expected (or `-> Dyn` body) | raw ptr as the return word | the return / coercion point |
| stored into a Dyn List | `list(v)`, `push(xs, v)` — List elements are always Dyn | raw ptr in an `items@24` slot (rt.ax:14) | the element expression |
| stored into a Dyn struct field | `TR(x, bp)` where a field is `Dyn` (ad_tests.ax:689 `bp: Dyn`) | raw ptr in a ctor field slot | the ctor arg (struct_args_ok:1645) |
| stored into a Dyn dict value | `insert(m, k, v)` | raw ptr in a `vals@32` slot (rt.ax:15) | the value expression |
| captured by a closure into a Dyn slot | `fn(d) => list(d, ..)` — d enters a Dyn List | raw ptr in a `caps@24` slot then a List slot | at the List/Dyn entry, not the capture |
| perform / resume payload Dyn slot | `resume(TR(..))` where an op payload/result field is Dyn | raw ptr in the perform-frame word | the perform/resume arg |
| interp tier, every above | eval.ax:451 — the raw ptr rides an `AVInt` | same `AVInt(ptr)` | box to `AVData("Buf",[AVInt(ptr),AVInt(len),AVInt(et)])` |

**All INTO seams are the same predicate**: wherever `tc` today coerces `TyArray("f32",k)` into a
`TyAny` position (the exact set `is_array_named`/`ty_compat` absorb, typeck.ax:312/320), the emitter
instead wraps the value in the box carrying `k`'s folded count (`f32_count_ae(f32_dims(st))`,
parse.ax:3307 — the count is statically known here). Static, one insertion rule.

### OUT of Dyn — the guard seams (all static; the guard is a count-compare + unbox)

| seam | site | target | guard |
|------|------|--------|-------|
| Dyn arg -> typed f32 param | **infer_args typeck.ax:1423** (`ty_compat(at, ty_of_name(pn))`) | `Vec[f32,N]` / `Mat[f32,M,N]` | tag==Buf && et==f32 && len==prod(dims) -> unbox ptr; else die named |
| Dyn -> typed struct field | **struct_args_ok typeck.ax:1645** | field's f32 array type | same |
| Dyn -> typed ctor arg | **ctor_args_ok typeck.ax:1653** | ctor slot's f32 array type | same |
| `get`/`index_at` from Dyn, result into a typed target | the result is `Dyn`; the crossing is the DOWNSTREAM param (site 1) | — | the guard is at site 1, not the `get` |
| explicit `e as Vec[f32,D]` on a Dyn source | parse.ax:3308 `as_vec` | `Vec[f32,D]` | the handle makes this branch REAL — a Dyn source now has a witness |

**All OUT seams are static too**: the target type is a compile-time literal/symbolic dim, and the
guard compares the handle's carried length against the target's folded count — the SAME comparison
`vcast_chk` already emits (`if s == d { a } else { math_fail(code) }`, parse.ax:3590). The implicit
Dyn->shaped crossing (infer_args:1423) becomes the guarded coercion; `as_vec` on a Dyn source
(parse.ax:3311's "bare buffer has no witness" branch) gains its witness.

**Static vs dynamic, the honest edge:** the ONE genuinely dynamic case is a Dyn value whose static
type is Dyn AND whose runtime kind is unknown at the OUT seam (e.g. `get(u,0)` might be a handle, a
list, an int, or nil). The guard MUST runtime-dispatch on the tag there — but that dispatch is
exactly one tag load + compare (rt.ax:88 `ax_isflt`'s shape), and it is the guard the SIGSEGV
face (b1) proves is missing today. This is not a new dynamic crossing; it is the check that was
absent.

---

## F-rep — the handle representation (THE fork)

Three ways to give the crossing form a length. Sized against every consumer that must dispatch on a
crossed value: `to_str`/`ax_display` (rt.ax:710), `ax_eq` (rt.ax:62), `ax_len` (rt.ax:32), the
arithmetic family (rt.ax:147), the GC scan (gc.ax:219-237), and the interp mirrors (eval.ax).

- **F-rep-a — a NEW tagged leaf cell `[tag7 | len@8 | elemtag@16 | ptr@24]` (the F64 precedent one
  field wider).** Native: a `malloc(32)`, tag 7 (the next after Float=6, rt.ax:82). Interp:
  `AVData("Buf",..)` OR a new `AV` variant.
  - *Consumers that must learn tag 7:* `ax_eq` (a new arm: two handles equal iff same ptr — or same
    len+bytes; rt.ax:62); `ax_display` (render `"Vec[f32,3]@.."` — a genuinely PRETTIER name than a
    ctor's `Buf(..)`; rt.ax:710); the arithmetic family (already dies named on any non-1/2/6 tag —
    rt.ax:54 fallback — so NO change: a tag-7 cell hits `ax_arith_die` free); `ax_len` (**works
    UNCHANGED** if `len` lives at word@8 — `ax_len = tag(load64(h,8))`, rt.ax:32 — so `len(handle)`
    answers the element count, a bonus).
  - *GC:* **no gc.ax change.** The conservative scan routes tag `t >= 6` to the conservative arm
    (gc.ax:237 `else if t < 6 { mark_cell } ..`); the F64 leaf (tag 6) already rides it; a tag-7 cell
    is marked and its words scanned as values — the `ptr@24` word (an even pointer into the
    registered `mem_alloc` buffer) pins the buffer entry (gc.ax:223 `ax_gci_pin_vals`). Verified by
    reading the scan: buffer/unknown entries are marked and conservatively walked (gc.ax:219-221).
  - *Blast radius, honest:* rt.ax (eq arm, display arm — arith and len free) + llvm.ax (a `box_handle`
    builtin + unbox) + eval.ax (the interp box + the `AVData("Buf")`/variant threading) + the
    typeck/parse coercion emission. Fixpoint: **byte-identical** — no selfhost site crosses an f32
    buffer into Dyn (the empty-blast anchor).
- **F-rep-b — reuse the List header (tag 2) with a distinguishing marker. REJECT.** A List is
  precise-walked by `ax_gc_mark_cell` (gc.ax:237, tag 2 < 6): it walks `items@24` as `len` tagged
  values, so a raw f32 buffer pointer parked in an items slot is mis-walked; and `ax_islist`
  (rt.ax:130) / `ax_eq` / `ax_display` would confuse a handle with a real list. Overloading a
  precise-walked tag is fragile for zero gain. Named rejected.
- **F-rep-c — reuse the ctor/ENUM cell: the handle IS `Buf(ptr, len, elemtag)`, an ordinary data
  value (ENUM tag 4 native / `AVData` interp). RECOMMENDED as v1.** Probes (d)/(e) prove it: it
  renders named (`Buf(140000, 3, 0)`), refuses arithmetic named (exit 1, `ax_arith_die`), is
  GC-safe (a registered ENUM cell whose `ptr` field pins the buffer via the SAME conservative-or-
  precise walk that marks every ctor field — llvm.ax:628 `T_ENUM`, fields walked as values), and
  compares by identity (`ax_eq` same-cell arm, rt.ax:71). **ZERO rt.ax change, ZERO gc.ax change,
  ZERO new tag** — the emitter alone inserts the ctor at INTO seams and the field-project+compare at
  OUT seams. The interp mirror is `AVData("Buf",[AVInt(ptr),AVInt(len),AVInt(et)])` — literally the
  F64 box (`AVData("F64",..)`, eval.ax:431) with more fields; no new `AV` variant.

**Recommendation: F-rep-c IN as v1, F-rep-a as the named escalation, F-rep-b OUT.** The ctor-reuse
path lands the entire policy — box, guard, arith-refusal, named render, GC-safety, tier parity — as
a PURE FRONT-END change (typeck + parse + llvm coercion emission + the eval interp box), touching no
value-model primitive and no collector. It is the ponytail floor and it is measured to work (probes
d/e). Escalate to F-rep-a's dedicated tag ONLY if a later customer needs (i) a prettier render than
`Buf(ptr,len,et)` (e.g. `Vec[f32,3]@..` — a display nicety), or (ii) `len(handle)` to answer the
element count directly (F-rep-a gets it free at word@8), or (iii) a by-contents `eq`. None is
load-bearing for ysw5. State plainly in the ADR: **v1 is the reserved-ctor handle; the tagged leaf
cell is filed, not built.**

---

## F-shape — length-only on the handle; shape stays static (do NOT duplicate E4b/dims-as-data)

The guard needs a LENGTH at minimum (b/b1 are length/type mismatches). Does the handle also carry
per-axis shape?

**Decision: LENGTH-ONLY rides the handle.** Rationale, measured:
- The existing guard granularity IS the count. `vcast_chk` compares a single count
  (`if s == d`, parse.ax:3590); `as_mat` "runtime check is over element COUNTS ... the kernels CARRY
  THE AXES (mat_chk/mat_list) so the evidence pass ... still sees Mat[f32, M, N]" (parse.ax:3330-3332).
  So `Mat[f32,2,3]` vs `Mat[f32,3,2]` (both count 6) is NOT distinguished by today's guard either —
  the axes are STATIC, riding the call for the evidence pass. A length-only handle matches this
  exactly: no regression, no new granularity.
- The per-axis shape EVIDENCE already has a home. E4b's `natb` + the dims-as-data by-value source
  (ADR-0145 amendment / execution ledger: `let O = get(binder.shape, 0)`) ground each nat from a
  carrier's explicit `shape: Array[i64,K]` field. A shaped carrier crossing Dyn boxes its *buffer*
  (length) as a handle AND keeps its `shape` field (an ordinary i64 array) for the evidence pass —
  the two channels are orthogonal. Putting shape words on the handle would DUPLICATE the dims-as-data
  machinery the owner just signed.

So: `Buf(ptr, count, elemtag)` — three fields, `count` the folded element count, `elemtag` the
element kind (f32 vs f64 vs i64, so a guard can refuse an i64 handle into an f32 target). Shape words
are the F-rep-a-plus escalation IF a customer ever needs an axis-distinguishing RUNTIME guard (none
exists; the axes are compile-time).

---

## F-guard — the OUT check and its hot-path cost

At each OUT seam the guard is: **`tag == Buf && elemtag == f32 && count == prod(target dims)`** ->
project `ptr` and let the flat pointer flow into the typed kernel (zero cost after the boundary,
exactly today's raw `load_f32`) — **or die named** via `math_fail(code)`, the as_vec template
(parse.ax:3590 `vcast_chk`: `if s == d { a } else { math_fail(code) }`; codes 8/9/10 = "evidence
count mismatch (reshape)", lib/std/vec.ax:84-86). The mechanism already exists and is
try-handleable + driver-drivable (ADR-0136 L6, the perform-not-print migration); the handle just
supplies the operand that lets it fire at the implicit seam.

**Cost on the hot path: paid ONCE, at the boundary only.** The guard is one tag load + one
elemtag compare + one count compare, then an unbox (a field project — a single `load64` at the ptr
offset). After the guard the value IS the raw flat buffer — every subsequent `load_f32`/`store_f32`
in the typed kernel is byte-identical to today (parse.ax:3299, the guard-free literal-index load).
Zero per-element cost. The typed-tier -> typed-tier path (no Dyn crossing) is UNTOUCHED: no box, no
guard, the flat buffer flows as today (the ADR-0136/0145 fidelity the policy preserves). The box
cost (one `malloc` of 3 words) is paid only where a value crosses INTO Dyn — the gradual boundary,
never the kernel.

**The nil/type face (b1) dies at the guard, not the dereference:** `feed(7)` boxes nothing (an int
stays an int), so the OUT guard sees `tag != Buf` -> die named BEFORE the `load_f32`. The SIGSEGV
becomes a named `math_fail`. The memory-unsafe class is structurally closed.

---

## F-replay — the ad_tests.ax:689 idiom end to end

The nx4_adj idiom (probe f, native exit 146) has these crossings under the current tree:

- **INTO Dyn:** the backprop closures build `list(d, z2())` and `list(z2(), d)` where `d: Mat[f32,2,2]`
  — the Mat buffers enter a Dyn List (leaf's closure). `gj` returns `list(ma2(..), ma2(..))` — Mat
  buffers into a Dyn List. `resume(TR(mm2(..), fn(d) => ..))` — the TR carries `bp: Dyn` (a closure,
  not a buffer) and `p: Mat[f32,2,2]` (typed, no crossing). **Box sites:** the two `list(..)` element
  positions where a Mat value enters a Dyn List.
- **OUT of Dyn:** `gj(u: Dyn, v: Dyn)` calls `ma2(get(u, 0), get(v, 0))` — `get(u,0): Dyn` flows into
  `ma2: Mat[f32,2,2]` (infer_args:1423). `pull` does `f(d)` and `at2(get(g,0), ..)` — `get(g,0): Dyn`
  into `at2: Mat[f32,2,2]`. **Guard sites:** each `get(..)` result entering a `Mat[f32,2,2]` param.

**Under the policy, every crossing passes the guard — the common case.** Each Mat buffer boxed at
the `list(..)` INTO seam carries `count=4, elemtag=f32`; each `ma2`/`at2` OUT seam guards
`count == 2*2 == 4 && elemtag == f32` -> passes -> unbox -> the 2x2 kernel runs on the flat buffer,
bit-identical to today (exit 146 preserved). **The idiom needs ZERO source change** — the boxing is
emitter-inserted at the List element positions and the guards at the typed params; the user's `gj`,
`leaf`, `pull` are untouched. The AD/trace/graph units (the acceptance customers) keep their exit
values; a genuinely shape-wrong replay (a 3x3 into a 2x2 slot) that today SIGSEGVs now dies named at
the first `get`-into-`ma2` guard — the improvement, not a regression.

**The one honest edge:** if a replay ever stores a NON-buffer Dyn (a closure, an int seed) into a
slot later projected into a typed param, the guard sees `tag != Buf` and dies named — correct under
the doctrine, but confirm the AD suite never relies on such a slot being pointer-punned (the
`bp: Dyn` field is a CLOSURE and is only ever `f(d)`-applied, never crossed into a typed f32 param,
so it is clear — §-for-the-critic 4).

---

## F-tier — interp parity + FFI

- **The interp buffer floor (eval.ax:446+).** Today a buffer rides an `AVInt(ptr)` (eval.ax:451,
  `mem_alloc`/`load_f32`/`store_f32` are native passthrough on the raw pointer). Under the policy the
  interp boxes IDENTICALLY: at an INTO seam it wraps `AVInt(ptr)` as
  `AVData("Buf",[AVInt(ptr),AVInt(count),AVInt(et)])` — the F64-box move (eval.ax:431 `mkf` =
  `AVData("F64",[AVInt(h)])`); at an OUT seam it projects field 0 back to the raw `AVInt(ptr)` after
  the count compare, and `eval_arrf_at`/`load_f32` (eval.ax:480) consume it unchanged. `isfix`
  (eval.ax:486) already answers 0 for an `AVData` — so a boxed handle is correctly "not a fixnum"
  (the pack kernel's discriminator). **One box shape, both tiers; behavioral parity by construction**
  (the guard is the same count compare, the death the same `math_fail`).
- **FFI / sgemm / dlsym / wire.ax — handles MUST unbox at the edge.** The dlsym/`call3` bridge passes
  RAW addresses (eval.ax:493 "`h` is a dlopen/dlsym RAW address ... rides as an AVInt whose payload
  is the RAW pointer bits, unTAGGED, so it round-trips back into dlsym"). A handle must NEVER reach
  FFI boxed — the sgemm bridge (lib/std/wire.ax) expects a flat f32 buffer pointer. **The unbox is
  the OUT guard**: an f32 buffer passed to an FFI kernel crosses through a typed `Vec[f32,N]`/`ptr`
  param, which is exactly an OUT seam -> the guard unboxes to the raw pointer before the FFI call.
  So FFI edges are already covered by the OUT-seam guard; the ADR must PIN that no FFI signature
  takes a `Dyn` an f32 handle could reach unboxed (audit wire.ax's sgemm signature — §-for-the-critic 5).
- **print / to_str on a handle from Dyn code — a named honest rendering.** Today a bare buffer
  renders `<value>` (probe a). A boxed handle renders `Buf(ptr, count, elemtag)` (probe d) — an
  HONEST named rendering, not a raw pointer masquerading as data. F-rep-a's escalation could render
  `Vec[f32,3]@..` (prettier, hiding the raw address); v1's `Buf(..)` is honest and sufficient.

---

## F-migrate — the compat story (the suite fallout, honestly)

What breaks for existing Dyn code that today receives a raw buffer:

- **Arithmetic on a crossed buffer flips from silent (exit 0) to named death (exit 1).** Probe (c)
  vs (e): `d + 1` on a bare buffer today runs exit 0 (pointer math); boxed, it dies named. **This is
  the POINT** — any suite unit relying on pointer arithmetic through a Dyn buffer was silent-wrong
  and must be rewritten to the typed tier or to an explicit `as_vec`. Enumerate honestly: the
  arrf/vcast prelude kernels (`arrf_add` etc., parse.ax:3505) operate on RAW pointers but are called
  with TYPED args (never Dyn) — they are typed-tier, no crossing, untouched. A grep of the AD/trace/
  graph suites for `Dyn`-typed values entering arithmetic (not `get`-then-typed-param) is the
  migration audit; the replay idiom itself does NOT (it only `get`s-then-typed-param, all guardable —
  §F-replay).
- **A shape-wrong crossing that today SIGSEGVs/silently-answers now dies named at CHECK-adjacent
  runtime.** The `x4_wrong_shape_dies_at_check` unit (ad_tests.ax:696) already refuses at CHECK for
  the STATIC-mismatch case; the policy adds the DYNAMIC-mismatch case (a Dyn-laundered wrong shape)
  dying named at the guard. No green unit flips to red; the red (SIGSEGV) cases flip to named deaths.
- **The interp `AVInt`-buffer round-trips** (eval.ax:451): any interp code that pattern-matches a
  buffer as `AVInt` breaks — but that is INTERNAL to eval.ax's mem floor, not user code, and is
  updated with the box.

### The ladder (each compiler slice gated: rebuild-native + ax-test + re-bless)

1. **L0-box — the INTO seams box (F-rep-c ctor).** Teach the coercion emission: wherever `tc`
   coerces `TyArray("f32",k)` into a `TyAny` position (the INTO seam set), emit
   `Buf(ptr, folded_count(k), f32tag)`; interp mirrors with `AVData("Buf",..)`. Pin: probe (a)'s
   `<value>` flips to `Buf(..)`; the typed->typed path byte-identical; selfhost fixpoint holds (no
   selfhost INTO site).
2. **L1-guard — the OUT seams guard (the ysw5 L1 rung, now buildable).** At infer_args:1423 /
   struct_args_ok:1645 / ctor_args_ok:1653 and the `as_vec` Dyn-source branch, emit the tag+elemtag+
   count compare -> unbox or `math_fail`. Pin: probe (b) reads correct or dies named (never past the
   malloc); probe (b1) `feed(7)` dies named (NOT SIGSEGV); probe (c) `d + 1` dies named; the replay
   idiom (f) still exits 146. **This is the census L1 landing** — the guard-or-refuse that was
   blocked, now cheap and safe because the box supplies the witness.
3. **L1-flip — the ysw5 faces flip.** Faces 1/1b/2/3/8-lit (ysw5) all become named guard deaths; the
   SIGSEGV class is structurally gone; the census L1 rung retires (bxnr resumes at L2 loop-helper
   threading).
4. **Acceptance:** the AD/trace/graph_capture suites green with the box+guard live (replay idiom
   bit-identical); a wrong-shape Dyn-laundered replay dies named on both tiers; `feed(7)` and
   `d + 1` both named, exit 1, no core dump.
5. **File, don't build:** F-rep-a's dedicated tag-7 leaf cell (the prettier render / free `len` /
   by-contents eq); shape words on the handle (F-shape escalation — no customer); the list/dict-of-f32
   dynamic floor (census L5); a by-contents handle `eq`.

---

## §-for-the-critic — what to fire at

**[source] claims (load-bearing, probe or read to confirm):**

1. **The reuse path (F-rep-c) is genuinely sufficient — a ctor cell inherits render + arith-refusal
   + GC + eq.** I observed `Buf(140000,3,0)` rendered (rep_ctor.ax) and `h + 1` exit 1 (rep_arith.ax).
   Re-fire: does `ax_display` render a DEEPLY-nested handle inside a list (`[Buf(..), Buf(..)]`)
   correctly, and does the GC survive a collection with a live boxed handle whose buffer is otherwise
   unreachable (force a `mem_alloc` past the GC threshold, hold only the handle, collect, then
   `as_vec` it — does the buffer survive)? The gc.ax:223 conservative pin is my claim; prove the ptr
   field actually pins the registered entry, not just that the cell is marked.

2. **Every crossing is STATIC.** I claim the box/guard set is exactly the `tc` coercions between
   `TyArray("f32",..)` and `TyAny` (typeck.ax:312/320), all compile-time. Confirm there is no seam
   where a buffer becomes Dyn WITHOUT passing `tc` — e.g. a `match` arm binding, a `let` with an
   inferred-Dyn type, a for-loop helper ptype (census i40t) — that the box insertion would MISS,
   leaving an unboxed buffer to reach an OUT guard as a raw pointer and be mis-tagged. Enumerate the
   `tc` coercion sites and prove the INTO set is complete (an unboxed buffer reaching the guard is a
   silent-wrong hole the box was meant to close).

3. **Length-only suffices — the guard granularity IS the count.** I claim `Mat[f32,2,3]` vs `[3,2]`
   is not distinguished today (parse.ax:3330 COUNTS; axes static) so a length-only handle is no
   regression. Confirm the as_mat guard really compares only `m*n` (read `mat_chk`, parse.ax:3590)
   and that no OUT seam needs per-axis shape at run time — if a customer transposes a Dyn-laundered
   Mat and the axes matter dynamically, the handle would need shape words (F-shape escalation).

4. **The replay idiom needs ZERO source change and its `bp: Dyn` never crosses into a typed f32
   param.** I claim `gj`'s crossings are all `get`-then-typed (guardable) and `bp: Dyn` is only
   `f(d)`-applied (a closure, never an f32 target). Read nx4_adj (ad_tests.ax:689) and the real
   reverse handlers (the whole AD suite) and confirm no `bp`/closure slot is ever projected into a
   `Vec`/`Mat` param — where the guard would (correctly) kill it, but the suite might (wrongly) rely
   on it. Run the full AD/trace/graph suite with a prototype box+guard and confirm every exit value
   is preserved.

5. **FFI never sees a boxed handle.** I claim the OUT guard unboxes before any dlsym/sgemm edge
   (eval.ax:493 raw-address round-trip; lib/std/wire.ax). Read wire.ax's sgemm signature and confirm
   every f32 buffer reaches FFI through a TYPED param (an OUT seam that unboxes), never through a
   `Dyn` that could carry a boxed handle unboxed into `call3`. A boxed handle reaching FFI as a
   3-word ctor cell where a flat buffer is expected is a fresh crash class the ADR must fence.

6. **The empty-blast fixpoint anchor holds.** I claim the selfhost unit crosses no f32 buffer into
   Dyn, so box/guard insertion fires on zero selfhost sites and `gen2==gen3` byte-identical. Confirm
   by grepping the selfhost `.ax` for an f32-array value entering a Dyn position — if ONE exists, the
   fixpoint perturbs and the anchor needs the E4a-style `&&` short-circuit (empty-set -> no wrap).

**Probes to re-fire or extend:** the p2 faces were run native only — force the interp tier (a `gr[*]`
multi-shot region, ADR-0085) and confirm the box+guard is tier-identical (the interp `AVData("Buf")`
box and the native ctor cell must produce the SAME named death and the SAME passed-guard exit); and
extend the replay probe (p4) to a wrong-shape variant proving the SIGSEGV -> named-death flip end to
end.

---

## CRITIQUE FOLD (2026-08-30, the adversarial critic — probes re-fired + new in /tmp/wh-critic/; THE FOLD BINDS)

Survived: the tc-level static-visibility of crossings; the GC pin (PROVEN by a real
collection probe — a buffer reachable only through the ctor field survives a fired
collection, exit 75); the fixpoint empty-blast (no selfhost f32-buffer value crosses
into Dyn — 185 f32 mentions are all strings/comments/AST data; the anchor holds ONLY
if the insertion gate keys precisely on TyArray("f32",..), not Dyn-crossing
generally); the replay idiom (exit 146); the named render.

REFUTED/CORRECTED — the findings that decide the fork:
1. **FORGERY (confirmed hole).** Buf is an ordinary user ctor: `Buf(0, 3, 0)` built
   from Dyn code satisfies EVERY guard predicate (is-Buf, count 3, elemtag f32) →
   unboxes ptr==0 → load_f32(0) → the SIGSEGV class RESURRECTED. A guard over
   user-controlled ctor fields cannot distinguish an emitter-boxed handle from a
   forgery. "The memory-unsafe class is structurally closed" is FALSE under F-rep-c.
2. **DESTRUCTURING (confirmed hole, both struct and enum forms).** `match h {
   Buf(p, c, t) => p }` extracts the RAW POINTER back into Dyn as a plain int
   (probed: exits 225/224) — the witness is VOLUNTARY; the silent-wrong class
   survives any code that matches the handle open.
3. **The arith-refusal inheritance is CONDITIONAL, and the brief's row (e) recorded
   the wrong result**: rep_arith (the brief's own binary) exits 0 SILENT — `h + 1`
   on the direct let/param path compiles to inline fixnum add on the cell address
   (identical to a bare buffer); the named death (exit 1, ADR-0128) fires only
   through container readers (the fs_dyn gate, llvm.ax:3658). Also row (b): p2_face1
   is exit 30, not 1.
4. **"One static insertion rule / pure front-end" UNDERSTATED**: builtins
   (list/push/insert/dict) bypass infer_args (typed by name in tc_call, no per-arg
   coercion hook), and the emitter's dyn-evidence set deliberately excludes Dyn
   params/closure results/match payloads (llvm.ax:188-193's honest gaps) — the box
   needs a NEW materializing pass at the elaborate tier (which has the types), over
   every implicit INTO position. Substantial, not trivial. JIT covered by
   construction; wire.ax fail-safe (refuses ctor tags named, exit 72).

**The fold's verdict on the fork: F-rep-c is a TRUST boundary, not a SOUND one —
adequate only as advisory. F-rep-a (a distinguished, emitter-only leaf tag — the F64
box precedent one field wider: no user ctor, no match pattern, unforgeable,
undestructurable) is LOAD-BEARING for the signed policy's core promise ("the SIGSEGV
class dies"). Promoting F-rep-a to v1 costs: a new value-model leaf cell (rt.ax
render/eq/len surfaces + gc.ax scan awareness + eval + llvm) and an rt.ll re-bless.**
