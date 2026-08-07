<!-- fable-5 · 2026-08-07 · context: epic artex-0znw rung (a) — the polymorphism staircase's
     floor (quantum S4's Complex, the tizg containers, and the AD campaign's element-generic
     arrays all name it as their unblocking dependency). Produced by the 2026-08-07 research
     dossier (on the epic bead), the options brief docs/design/polymorphic-data-types-options.md
     (whose §6 critique-findings section supersedes §§0–5 where they conflict), and one
     adversarial critic (18 probes at 9dcfbb9, verdict ACCEPT-WITH-AMENDMENTS): probed
     Option A failing silently (first[T] over a Str pair returns tagged-pointer garbage
     natively), Option B unreadable against the existing reader (array_of_name splits at the
     first colon), and Option C's representation shape WORKING on both tiers; found live bugs
     artex-wr0n (P2), artex-aw1k (P3), artex-ba1f (P3); closed open questions Q1/Q2/Q3/Q6/Q8.
     The five owner forks were walked 1-by-1 on 2026-08-07; the decisions are recorded on
     bead artex-0znw. Design ACCEPTED. -->
---
status: accepted; IMPLEMENTED 2026-08-07 — wr0n landed first as decided (98949b4); a1
  (87b46c5): TyApp + the real type-expression reader + two-site @tp: capture + reserved-head
  diagnostics behind a total freeze, artex-ba1f closed; a2 (3335f18): ctor inference with the
  hard flip, field flow, first[T] headline (the ipua p9 shape dies at check for typed code),
  pointwise unify, pattern substitution, as-cast surface, il1r teaching text — plus an
  a1-shipped chain-channel regression caught and fixed pre-commit (sname_of_ty). 20 pins in
  polydata_tests.ax + polydatadyn_tests.ax; dynamic-pole freeze held; fixpoint byte-for-byte
  per slice. Rung (a) COMPLETE — quantum S4's dependency satisfied.
---

# Polymorphic data types: TyApp over real Ty, canonical text at the boundaries

`struct Pair[T]` / `enum Option[T]` become real at the check tier:
`fn first[T](p: Pair[T]) -> T` types, `Pair[i64]` and `Pair[Str]` are distinct, field
reads flow the element type, and wrong instantiations die with positioned errors — all
over the existing erased runtime (the tagged value model is already 100% element-blind;
1c/1e of the brief). Today the generic header parses and is dropped, recorded nowhere
(`skip_to_brace` swallows it), so a generic struct runs end-to-end at the dynamic pole
with silent garbage on the native tier where the interpreter happens to be right
(probe p9). This ADR is the check-tier half that makes the header mean something.

## Decision

### The representation: Option C — one recursive `TyApp(Str, Dyn)` variant

`Ty` (typeck.ax-private, verified) grows exactly one variant: `TyApp(Str, Dyn)` — head
name + list of real `Ty` values. **`TyEnum(Str)` stays as the nullary case; `TyArray`
and its canonical dim-term strings are untouched** — dims remain the flat Index domain
the LIA floor consumes (ADR-0129); no domain merge. The canonical-*text* grammar
(Option B's serializer) exists only at the boundaries: `type_name_at`'s
`Array`/`Vec`/`Mat` arm generalizes to emit the encoded slot-4/5 string for any
`Name[args]` (the real type-expression grammar ADR-0129 N4 started, not `skip_type`),
and a `ty_parse`/`ty_render` pair — the `dt_parse`/`dt_render` twin, one level up —
converts at ftable-record read and at diagnostics. Inside the checker, instantiation is
structural: `field_ty` substitutes the header binding dict into field types; `bind_tp`
recurses through `TyApp` args; patterns and exhaustiveness read payload types under the
same substitution. **The recursive pointwise `unify` arm is part of the C spec, not an
option** (critique F13: `unify` is left-biased per-constructor today and must recurse
pointwise through `TyApp` args at match-arm joins). Options A (construction-linting,
fails the rung's charter), B (re-learns N1's flat-encodings-only lesson), and D
(monomorphization, re-rejected per ADR-0129) are recorded rejected in the brief.

### Header capture is a two-site change (and closes artex-ba1f in passing)

The header is captured at BOTH scanners: parse.ax's `parse_defs` (`scan_struct`/
`scan_enum` reusing `type_params_at`/`collect_tparams` verbatim — same bracket grammar,
same AX0017 capitalization discipline) AND typeck.ax's independent re-scan
(`scan_enums`/`scan_variants`/`scan_ptypes`, typeck.ax:63–97) — the site the brief's
§5 census originally missed. `scan_ptypes` records bare heads today (bug artex-ba1f:
enum payload types bypass the encoding entirely) and **adopts the type-expression
reader in this slice**, closing ba1f as a rider.

### Instantiation: inferred, gradual at TyAny, HARD-FLIPPED at conflicts

Ctor instantiation is **inferred** — `Pair(1, 2)` infers `Pair[i64]` via a `bind_tp`
twin over field types (there is no let-ascription surface to lean on; the annotation
surface is exactly params, returns, fields, cast targets — probed). **Bare heads stay
legal forever** (the no-cliffs reading): `Pair` with implicit args is `TyApp` over
`TyAny`, and `TyAny` args absorb pointwise — exactly `bind_tp`'s current gradual
posture, extended under `TyApp`. **Owner decision 1 (the Q9 flip): HARD FLIP** —
`Pair(1, "x")`-class programs, which check clean today and produce silent
tagged-pointer garbage natively, are newly rejected at check with a positioned error
naming the conflicting field. No warning cycle: what they do today is not behavior
worth a deprecation window.

### Reserved heads and the cast surface

**Owner decision 2:** `Array`/`Vec`/`Mat`/`Field` are formalized as **reserved
generic-data heads** — a `struct Vec[T]` declaration gets a real positioned diagnostic,
not the accidental fn-flavored refusal `dgt_walk`'s bracket-head arm trips today
(probe p10). **Owner decision 5:** `as <DataHead>[args]` joins the real type-expression
grammar **in this slice** — cast position only; the general `as` surface stays
artex-guv4. This kills the one live `skip_type` hazard the critique enumerated
(statement-position `let y = e as Pair[i64]` swallows to a wrong-cause wrong-position
AX0002; expression-tail `e as Pair[Str]` is a silent no-op).

### Sequencing, diagnostics, and the critique's constraints

**Owner decision 3:** artex-wr0n (native mixed Str/list·int arithmetic is raw pointer
arithmetic, tier-divergent including through rt.ax's own dispatcher fall-through) is
**fixed BEFORE this slice lands** — the fix is in flight; the rung's Str-element
dyn-twin pins are sequenced after it. **Owner decision 4:** the artex-il1r refusal
(bare-`T`/`TyAny` receivers cannot use field syntax — a designed fence, because
backends resolve field slots statically) keeps its hard error but learns the teaching
text: "a bound on `T` (rung c) is how fields arrive on type parameters."

Encoding constraints carried from the critique: new encoded forms **never collide with
the reserved `Array:`/`Field:` slot-4/5 prefixes** (the elementwise-rewrite readers key
on `Array:`/`Array:f32:`; verify.ax:118 keys on `Field:`); `struct_param_env`'s
exact-match head-extraction on raw slot-4 (`"@s:" + ptype`) keeps working under the new
forms. Scope fences restated: static-vs-runtime dispatch is rung (c) (one design with
ergonomics D — this rung only keeps the door open); nat parameters on data-type headers
(`struct Buf[N]`) are the named follow-on via seeding `dgt_walk`'s `hdr` from the data
decl's header, not landed here; `Vec[T,N]` element-generic word arrays are rung (b1);
higher kinds are rungs (d)–(e), forward-compat only.

## Slices

N1-style, each gated (`rebuild-native.sh` fixpoint gen2 == gen3 + `ax-test.sh` + the
re-bless rule), per-slice commits, queued behind the wr0n fix:

- **a1 — representation + surface behind a total freeze:** `TyApp` + the
  type-expression reader (replacing `skip_type` in type positions) + two-site header
  recording + the reserved-head diagnostics, with **every existing verdict and rendered
  diagnostic byte-identical** — the freeze set is the brief §1g corpus (tour 03,
  structlit/widector/widectordyn/stmt/diag/interp/natdim tests, notation and
  elaboration examples) plus `compiler/selfhost/demos/typeck_demo.ax:74` (`p_gen_enum`
  pins bare-`Box`-legal as "ok" — the Q1 hostage; freeze-set test paths are
  `compiler/selfhost/tests/…`).
- **a2 — instantiation semantics:** ctor inference, field flow, pattern-binding and
  exhaustiveness substitution, `T` flow through fn signatures
  (`first[T](p: Pair[T]) -> T` — the acceptance headline), the hard-flip rejections
  with positioned diagnostics, and the `as <DataHead>[args]` cast surface.

## Acceptance

The brief §5's pin list, both tiers, per the widector precedent: instantiated
construction (right/wrong/conflicting args); field flow (`Pair[i64].a : i64` arithmetic
accepted, `Pair[Str].a + 1` refused); `T` flow through fn signatures (the headline);
wrong-instantiation call rejection with a positioned error naming the arg; nested
instantiation (`Option[Pair[i64, Str]]`); the dynamic-pole freeze (out-of-scope ctors
stay `TyAny`; Dyn args never constrain); wide generic structs riding the acik pins; a
dyn-twin per native pin (Str-element dyn-twins after wr0n; the hz3h display divergence
stays quarantined to its own bug); the reserved-head diagnostic pinned; the a1 total
freeze byte-identical; fixpoint per slice with the re-bless rule; suite green
throughout.
