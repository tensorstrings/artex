<!-- fable-5 · 2026-09-09 · context: the owner's F2 rider (language-audit-2026-09-08.md §4c —
     F2 SIGNED as (e) partial ops perform a ghost Fail-class effect, (d) refinement elides the
     check, `_opt` twins the value-level idiom; "but I do want an exploration on making partial
     ops total by clamping to see how it might fit"). A DESIGN-EXPLORATION lane, docs-only, at
     HEAD df31c70. The hypothesis under test: clamping is one HANDLER of the partial-op effect
     (saturating arithmetic the F1 analogue), not a competing law. Five tiny probes under
     /tmp/artex-audit/clamp/ (p1..p5, logs beside them), every one sub-second `ax check`/`ax run`
     natively; no suite, no rebuild, no bench (another lane owns the machine's timing). Research,
     not advocacy: §4 says where the hypothesis is wrong. House pattern per source-maps-options.md:
     measured floor -> taxonomy -> the fit worked through -> alternatives -> forks + recommendation
     -> ladder -> §-for-the-critic. Nothing here is decided; the owner walks the forks. -->

# Totality by clamping: one handler of the partial-op effect, or a second law? (options brief)

*The question in one line: F2 makes `get` OOB perform a Fail-class effect that dies named at
main. Can "total by clamping" (and its cousins: default-on-miss, wraparound, saturation) ride
that SAME mechanism as a scoped handler, so the user never meets a second law — and where is
clamping the right semantics at all?*

## 1. THE MEASURED FLOOR (probes verbatim, /tmp/artex-audit/clamp/)

| probe | question | result (native `ax run` / `ax check`) |
|---|---|---|
| p1_floor | what do partial ops answer today, no handler, no refinement | `get(xs,99)=0`, `get(xs,-1)=0`, `"abc"[99]=""` (all SILENT); `xs[1:99]` len 2, `"abc"[1:99]="bc"` (slices CLAMP — ADR-0128 B); `set(xs,99,7)` silent no-op; `2^62-1 + 1` prints `-` garbage and reads `< 0` (tag corruption — F1's floor) |
| p2_ghost_resume | can a `ghost` (gr[0]) op be resumed with a value — the OptFail shape? | **NO, by law**: `error[AX0027]: clause realizes [1..1] resumptions of oob — exceeds the multiplicity ceiling [0..0] the op declares` (grade.ax `resume_reason`, ADR-0126) |
| p3_clamp_handler | a BARE op `oob(i, n) -> i64`; three handlers over one `at(xs, i)` | `clamp=40 wrap=50 dflt=-1 clamp2=60` — edge-mode, wraparound, and default-on-miss ALL work natively from one op; `sum_at` inherits the region's handler (dynamic scope); **identical with zero `performs` clauses** (p3 re-run: rows infer — no annotation spread, the §4b risk is clear) |
| p3 emit | what does the handler cost on the hot path? | tail-resume handlers (Clamp/Wrap) COMPILE AWAY: `at` is cloned per `with` site (`ax_at$osh$3/6/13`), the hit branch is `icmp` + `ax_get` with NO handler touch, the miss branch is a direct `call @ax_clause$Clamp$oob$2` (ADR-0133 evidence-passing). The DROP clause (Dflt, realized hi=0 on a bare op) takes the ms DRIVER: `ax_at$ms$9` carries a frame param and the whole clone de-optimizes (`ax_ord_lt` calls where the osh twin has inline `icmp`) — a hit-path tax on the default-on-miss spelling |
| p4_unhandled | a bare (resumable) op left unhandled at `main` — does it die named? | it does not RUN: `error: main reaches an effect op with no enclosing handler — the fn has no native form ... (artex-5ccu, artex-17n0)`, rc=1, `"before"` never printed — a COMPILE refusal, not a runtime death (the ghost `opt_fail` shape dies at RUNTIME named — artex-msvc.15/17; the two shapes differ here) |
| p5_defect | can a clamped program be labelled approximate via ADR-0074? | `defect 1` on the clamping fn composes: two clamped reads under `defect <= 1` refuse `error[AX0014]: body accumulates 2 > declared defect <= 1`; under `<= 2` it runs (rc=6). The ε lives on the FN clause — a `handler` has no `defect` surface today, and the count is applications, not `|i - clamp(i)|` |

**Read of the floor.** The machinery for "clamping as a handler" exists END TO END today for a
user-declared op: one bare op, three postures, zero annotations, compile-away on the hot path.
Two seams are exact: (1) the op that dies-loud-unhandled (`ghost`) is BY CONSTRUCTION the op
that cannot be resumed (p2) — F2(e)'s ghost `Oob` and a clamp handler are incompatible as
written; (2) a resumable op with no handler is refused at compile (p4), so "plain `get`, turn
nothing on, dies loud at runtime" needs a lowering the bare shape does not have yet.

## 2. TAXONOMY — where totalization lives in the wild, and where clamping is right

**The postures** (one partial op, N ways to make it total): *panic/trap* (Rust `[]`,
`checked_*`+unwrap, Java `addExact`, Go slices); *Option* (Rust `.get`, Haskell `!?`, Lean
`a[i]?`); *default-on-miss* (Lean `a.getD i d`, `unwrap_or`, SQL `COALESCE`); *saturate* (Rust
`saturating_*`, Swift `&+` is wrap but `.addingReportingOverflow` reports, Zig `+|`, ARM `QADD`,
fixed-point DSP, 8-bit color channels, audio limiters); *wrap* (Rust `wrapping_*`, Zig `+%`,
Ada modular types, Python negative indices, GPU `REPEAT`); *edge-replicate/reflect* (OpenCV
`BORDER_REPLICATE/REFLECT`, numpy `np.pad` modes, GPU `CLAMP_TO_EDGE/MIRRORED_REPEAT`, every
convolution kernel's border); *poison* (IEEE NaN, SQL NULL, Kleene 3-valued, Kotlin `?.`);
*proof* (Idris/Agda `Fin n`, Dafny preconditions, Lean `a[i]'h`, ADR-0075's literal bounds
check, Ada/SPARK constrained subtypes, WUFFS where every `+` must be proven or spelled `~sat+`).

**Three peers that matter most.**
- **Lean 4** has FIVE spellings of one op: `a[i]` (elaborator auto-proves the bound via
  `get_elem_tactic`/`omega`, errors otherwise), `a[i]!` (panic), `a[i]?` (Option), `a[i]'h`
  (explicit proof), `a.getD i d` (default). The choice is made AT EVERY CALL SITE, and the
  default `a[i]` is the top of the gradient (proof-or-refuse) — a cliff for a newcomer whose
  index is not provable, resolved by retyping the site to `!`. It is the closest peer to the
  gradient idea and the clearest demonstration that per-site spelling multiplies surface.
- **Zig** puts the posture on the OPERATOR (`+`, `+%`, `+|`) with the plain `+` trapping in
  safe builds and UB in release — a build-mode semantics change, exactly the cliff §4b refused
  for F1 (checked-in-debug-only).
- **numpy `take(mode='raise'|'wrap'|'clip')` and GPU samplers.** numpy's three modes are the
  hypothesis's handler set spelled as a keyword argument — per site. GPU texture samplers put
  the edge mode on the SAMPLER OBJECT, not the fetch: every `texture(s, uv)` in scope of that
  sampler state inherits `CLAMP_TO_EDGE` or `REPEAT`. That is scoped totalization — the closest
  existing precedent for "clamping as a handler", and it is the idiom of the domain (image/DSP)
  where clamping is semantically RIGHT.

**Where clamping is right vs silent corruption.** Clamping is correct where the domain has a
metric and the boundary is a physical edge: image borders (replicate is the least-biased
extrapolation), audio/DSP saturation (a limiter is the SPEC), color channels, fixed-point
accumulators, sensor ranges. It is corruption where the index is a KEY, not a coordinate: an
OOB row number in business logic clamped to the last row returns a real customer's data for a
bug; a saturated balance is fraud. The line is exactly *is the answer at the edge an
approximation of the answer asked for (a small ε) or a different question's answer (ε = ∞)*.
Note the audit's own p05b row (`s[99]` -> `""` "by design") and rt.ax's `ax_char_at` "out of
range -> empty string (matches C)": Artex today clamps-to-empty where it should not — F2 fixes
it; the exploration must not re-legalize it under a new name.

**Slicing vs indexing (alternative iii) is principled, not accidental.** A slice asks for the
INTERSECTION of a range with `[0, len)`; clamping IS that intersection, total and honest — an
empty result says "nothing there". An index asks for ONE element; clamping FABRICATES one that
was not asked for. Python's law, ADR-0128's law, and the taxonomy's line agree: clamp where
the clamped answer is a subset of the asked answer; die where it would be a different answer.
`take`/`drop` (lib/std/list.ax) already sit on the slice side. This part of the design needs
no exploration — it is right.

## 3. THE FIT — the hypothesis worked through (2a–2d)

**(a) Resuming a ghost op with a value.** Refused by AX0027 (p2), and correctly: `ghost` =
`gr[0]` = "the region aborts", and OptFail/MathFail are declared that way BECAUSE the
resumption is meaningless for a defect. So the hypothesis needs `Oob` to be a BARE op
(`gr[0..1]`, resume type = the corrected index) — "at most once": a handler may resume (clamp,
wrap) or drop (default/abort). ADR-0126's default is exactly this interval. The consequence is
the p4 seam: today an unhandled bare op is a compile refusal, while F2(e) wants the unhandled
case to be a RUNTIME named death. The reconciling mechanism is a **prelude default handler** —
`handler Die for Oob { oob(i, n) => oob_fail(i, n) }` (Die's clause performs the ghost twin)
implicitly installed at `main`; "death = unhandled at main" is then literally "the handler at
main aborts". It rides msvc.17's `@sup5`-marker runtime-death path with no new lowering; the
only new rule is that the implicit install happens. Multiplicity stays honest: `Die` realizes
`[0..0]` ≤ `[0..1]`.

**Payload fork (new, found by p3).** `oob(i, n) -> i64` resumes with a corrected INDEX — clamp
and wrap are one-liners, but default-on-miss cannot resume (it must drop, and dropping takes
the driver — the p3 emit finding). `oob(xs, i) -> T` resumes with the ELEMENT — default is
`resume(d)`, clamp is `resume(get(xs, n-1))`, and every posture is a tail resume (compile-away).
The element payload is the better op: all three postures stay on the fast path and the
handler never re-indexes blind. Cost: the payload carries the container (a pointer — free).

**(b) Hot-loop cost.** With the tail-resume shape, the emitted hit path is the bounds compare
plus the access — the compare F2 pays anyway — and the handler is one direct call PER MISS
(p3 emit). So "scoped clamp handler" vs "inlined clamp" differ by a call on the miss branch
and nothing on the hit branch; LLVM inlines the direct clause call at `-O2` in any case. The
real costs are elsewhere: (1) CODE GROWTH — every fn reachable under a `with` region is cloned
per region (`ax_at$osh$3/6/13`: three clones of `at` for three `with` sites); the implicit
`Die` at main adds one clone of every `get`-reaching fn — measure on the selfhost unit before
signing (the dispatched measurement (i) is the same number); (2) the DROP shape's driver tax
(hit-path `ax_ord_lt` calls) — avoided by the element payload; (3) dynamic scope: `sum_at`
under `with Clamp` inherited clamping without saying so — the correctness cost, §4.

**(c) Cliff-freedom and "one thing, many facets".** The ladder the user climbs: plain `get`
(dies named at main via `Die`) -> one `with Clamp { .. }` line (edge mode, scoped, zero
annotations — p3) -> a `where i < len(xs)` refinement (the check and the perform site vanish —
ADR-0075/0125, unbuilt for List/Str/Dict) -> a `strict performs` contract that refuses any
unlisted `oob` (ADR-0093). Every rung is an addition, no rung is a rewrite; `get` is spelled
ONCE. Against Lean's five spellings / Rust's three families: those choose per SITE and
multiply names (`checked_add`/`wrapping_add`/`saturating_add`/`overflowing_add` × every op);
Artex chooses per SCOPE or per TYPE and keeps one name. The `_opt` twin remains the one
second spelling (the value-level idiom, signed) — so Artex has two, not five. The price of
scope over site is action at a distance, which the row already makes visible: the inferred
row of any fn under the region carries `oob`, `ax check`'s row rendering / the LSP can show
"this `get` is clamped by `Clamp` at line N" — a tooling slice, not a semantics fix.

**(d) The defect facet (Artex-unique).** ADR-0074 gives `defect n` on FNS; p5 shows it
composes across clamped reads and refuses a tighter bound. What is missing and small: a
`defect` clause on a HANDLER (`handler Clamp for Oob defect 1 { .. }`) so that `with Clamp
{ body }` contributes `awm(H)`-style — grade.ax's AWith arm already scales usage by the
handler's multiplicity (ADR-0127 L3b); a defect arm reading `@defect:Clamp` is the same
shape. Then: a program that clamps is LABELLED approximate by construction, a `defect <= 0`
fn refuses to contain a clamp, and `Die`/`Wrap`-vs-`Clamp` differ in ε (Die: 0 — it never
answers wrong; Clamp: 1 per miss ceiling). What the grade CANNOT carry is `|i - clamp(i)|` —
that is a runtime quantity and the quantale is static ticks (the ADR-0074 corrective note's
lesson: do not promise numeric bounds the ticks do not prove). The honest label is
"approximate, ≤ k clamp applications", which is exactly the "unpaid part named" the thesis
asks for. Saturating arithmetic gets the same label for free: `handler Saturate for Overflow
defect 1`.

**(e) F1 by the same handler.** `a + b` overflow performs `overflow(a, b, op) -> i64` (bare);
`Die` at main aborts named; `with Saturate { .. }` resumes the saturated value; `with
Wrapping { .. }` resumes the masked one — the `wrapping_*` family signed in F1(c) becomes the
value-level twin of a handler, exactly as `_opt` is of `Oob`. The hit-path cost is F1's
`sadd.with.overflow`+branch, unchanged; the handler is per-overflow only. Refinement on the
operands elides the check (F1(d)). One doctrine sentence covers both forks.

## 4. ALTERNATIVES — and where the hypothesis is WRONG

- **(i) Value-level twins only** (`get_or(xs, i, d)`, `get_clamped`, `saturating_add`):
  works today, zero machinery, per-site, no action at a distance — Rust's answer. Its cost is
  the name explosion the taxonomy documents, and NO gradient: the twin is a different fn, so
  refinement cannot turn a `get_clamped` back into a free `get`. Verdict: ship `get_or` and
  `saturating_*` as std fns REGARDLESS (they are the `unwrap_or` idiom, signed with `_opt`);
  they are the inlined special case of the handler, not a rival.
- **(ii) A type** (`Sat[i64]`, `Idx[n]`, `Fin n`): total by construction, the array-language
  answer. It is a second mechanism (a newtype lattice beside the grade), it moves the choice to
  the DATA (a `Sat` value saturates in every context, including where it should trap), and
  `Fin n` is (iv) in disguise. Verdict: not for v1; `Idx[n]` may fall out of the refinement
  facet later for free (a refined `i64` IS `Fin n`).
- **(iii) Slice-vs-index**: right, already law, not the whole answer (§2) — it says nothing
  about arithmetic or dict-miss.
- **(iv) Proof only** (Dafny): the top rung, a cliff at the bottom; Lean's default `a[i]`
  shows what that feels like. Verdict: the ceiling, never the floor.
- **Where the handler is WRONG.** (1) A clamp handler installed high (at `main`) is the
  sentinel posture re-legalized globally — the exact posture F2 kills. The design must make
  that ugly: the ε label (3d) and the row rendering make it visible, but nothing STOPS it; a
  lint ("`Clamp` installed at main over N `get` sites") is the honest tool. (2) Dynamic scope
  reaches into callees the author did not write (`sum_at`, library code): a std fn that uses
  `get` as a KEY lookup will be clamped by a caller's edge-mode region — a semantic change
  the callee never consented to. `strict performs` on the callee (ADR-0093) is the opt-out,
  but std is not strict today. (3) Two `get`s in one region wanting different postures need
  two regions or two ops — Lean's per-site spelling wins there, and `get_or` (i) is the
  per-site escape. (4) The cost is unmeasured on the selfhost unit: the implicit `Die` clone
  and the per-region clones may grow code noticeably; the dispatched measurement (i) decides.

## 5. THE FORKS

**C1 — Is clamping a handler or a law?** (a) a handler of the F2 op — no second law, the
gradient intact; (b) a family of std twins only — boring, complete today, no gradient; (c)
both, twins as the inlined form. **Recommend (c)**: the handler is the doctrine, the twins the
idiom, and the twin IS the handler applied at one site.

**C2 — The op's shape.** (a) `ghost oob` (F2(e) as signed) — cannot be clamped, p2; (b) a
bare `oob` with an implicit `Die` handler at main — clampable, dies loud, one new rule; (c)
two ops, `oob` bare + `oob_fail` ghost, `Die` bridging them — (b) made explicit. **Recommend
(c)**: it keeps OptFail/MathFail's ghost discipline intact for real defects and adds the
resumable op only where a total posture is meaningful (index, arithmetic, dict-miss — NOT
`read_file`, tuple `.N`, non-exhaustive match, which stay ghost).

**C3 — Payload.** (a) index `(i, n) -> i64`; (b) element `(xs, i) -> T`. **Recommend (b)** —
every posture a tail resume, no driver tax (p3 emit).

**C4 — The ε.** (a) none — clamping is silent-but-scoped; (b) `defect` on handlers,
`with` contributes it (3d). **Recommend (b)**, small, Artex-unique, and the only thing that
makes the §4 misuse VISIBLE rather than merely discouraged.

## 6. THE LADDER (each slice gated; nothing here before the F2 doctrine ADR lands)

1. **L0 — measure** (owner-dispatched (i)): clone count + code size of an implicit main
   handler on the selfhost unit; the hit-path delta on the foye int/list loops. Decides C2.
2. **L1 — std twins** (`get_or`, `saturating_add/sub/mul` beside the signed `wrapping_*`):
   zero machinery, ships with W2's error sweep. Pins: value tests both tiers.
3. **L2 — the bare `oob`/`overflow` ops + `Die` in the prelude**, the runtime-death lowering
   for an unhandled bare op (p4's refusal becomes a named death via `Die`); `Clamp`/`Wrap`/
   `Edge` as std handlers in `lib/std/index.ax`. Tier parity pinned (ADR-0152).
4. **L3 — `defect` on handlers**, grade.ax AWith arm; a `defect <= 0` fn refuses a clamp
   region; `ax check` renders "clamped by H at line N" on the row.
5. **L4 — refinement elides** (F2(d)): `where i < len(xs)` removes the perform site for
   List/Str/Dict — the top of the ladder, shared with F1(d).

## §-for-the-critic

Fire at: (1) the implicit `Die` handler — is "a handler installed by the prelude at main" a
hidden mechanism (VISION §2.3) or the honest spelling of "unhandled = death"? probe the clone
count; (2) dynamic scope into std — build a std fn that keys a dict via `get` and show a
caller's `with Clamp` corrupting it; if that reproduces, C2 needs "std is strict by default"
or the handler must be lexically scoped, which the effect system is not; (3) the element
payload — does carrying `xs` in the op break the `@osh` skim's eligibility floor (ast.ax) for
any container shape; (4) the ε claim — show a program where `defect` on the handler
mis-counts (a loop: ADR-0127's ω-scale should make it ω, verify grade.ax does); (5) the
F1 analogue's hit path — is the `sadd.with.overflow` branch really the only cost, or does the
bare op's region clone the arithmetic fn per `with` site in a way `-O2` cannot fold; (6) the
p4 seam — confirm an unhandled bare op is a compile refusal on the INTERP tier too, or the
tiers already disagree.
