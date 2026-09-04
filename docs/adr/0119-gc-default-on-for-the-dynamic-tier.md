---
status: accepted
---

# GC default-on for the dynamic tier; AOT-native stays opt-in; threshold retuned to 4MB

Amends **ADR-0067 §4** ("guarded OUT of the default build") for one tier: the conservative
mark-sweep collector now runs **by default wherever the interpreter runs** — the dynamic tier —
while pure AOT-native user builds keep ADR-0067's opt-in stance (`AX_GC=1`). Decision bead:
`artex-panx`, on the `artex-8uye` soak evidence.

## Context

The default runtime never frees value cells (ADR-0050 §3 as amended by ADR-0067: Rung A ships,
Rung B is opt-in). That is survivable for short-lived AOT binaries and fatal for the interpreter,
which allocates per evaluation step: the measured probes put an interpreted 1M-iteration loop at
**50.6 GB RSS** and fourteen interpreted Poseidon2 permutations at **1.54 GB** — unbounded in the
iteration count. `artex-8uye` fixed the broken `AX_GC=1` link (the missing `-DAX_GC_REGISTRY`),
soaked the collector green across the full suite and forced-collection thresholds down to 4 KB,
and left the default question to this decision.

Two structural facts shape the mechanism:

1. **Interposition is a link-time choice** (ADR-0067 §5c), so "enable when RSS crosses X" is not
   available, and **arming the collector mid-process is unsound**: a pre-arm cell that references
   a tracked cell is invisible to the mark walk, so the tracked cell would be swept while
   reachable. A process either collects from its first allocation or not at all.
2. **Per-allocation tracking is expensive on compile loads.** Measured on the whole-compiler
   self-emit: 1.7 s untracked → 12.8 s tracked-no-collections → 30–50 s with collections
   (~7–25x). Bounding memory in exchange is the right trade for the interpreter (which leaks
   unboundedly), and the wrong default for `axc`'s own compile work (bounded-lifetime batch).

## Decision

**1. The tier split, by build path:**

| Path | GC default | Mechanism |
|---|---|---|
| Interpreter-embedded binaries — the ADR-0085 effect-gradient builds (`build_interp_at`, and the `compile_interp_exe` fallback) | **ON** | `llvm.ax::gc_link_arg_dyn` links `gc.c` unless `AX_GC=0` |
| `ax run`'s interpreter fallback and `axc test`'s interpreter tier (ADR-0102) | **ON** | axc re-execs into a **GC-armed child** (`AX_GC=1 axc interp-run/interp-test <file>`, `llvm.ax::interp_child`) — armed from the child's first allocation, per fact 1 |
| `ax repl` | **ON** | the repl dispatch re-execs itself with `AX_GC=1` when the var is unset |
| `axc`'s own compile work (`check`/`build`/`emit`/`fmt`/…) | **OFF** | axc links `gc.c` with `-DAX_GC_DEFAULT_OFF` (`rebuild-native.sh`): the interposed symbols forward straight to libc unless `$AX_GC` says otherwise — compiles never pay tracking (fact 2) |
| Pure AOT-native output — `ax build` / `ax run`-native, `run_native` probes, `axc test`'s native-tier binaries | **OFF**; `AX_GC=1` opts in | ADR-0067 unchanged, via `gc_link_arg` |

**2. Escape hatches.** `AX_GC=0` forces the collector off **everywhere**: at the link line (both
`gc_link_arg` variants treat `"0"` as off), at runtime (`gc.c` reads `$AX_GC` once at the first
allocation; when `0`, the interposed symbols degrade to plain libc forwarding — real even for
binaries that already link the collector), and it is inherited by the interp children (an
explicit `$AX_GC` wins over the child's forced `=1`). `AX_GC=1` conversely forces collection on
for any gc.c-linked binary, axc included. `AX_GC_THRESHOLD=<bytes>` tunes the trigger, as before.

**3. The default threshold drops 32MB → 4MB.** Measured on both interpreter probes (same
machine, same session; GC-off baselines above):

| probe | 4MB | 8MB | 32MB |
|---|---|---|---|
| 1M-loop interpreted (50.6 GB / 33.4 s off) | **27 MB / 2:31** | 51.5 MB / 5:02 | 201 MB / 7:54 |
| Poseidon2 ×14 interpreted (1.54 GB / 1.09 s off) | **27.6 MB / 5.5 s** | 53 MB / 10.1 s | 199 MB / 13.4 s |

4MB beat 8MB and 32MB on **both RSS and wall**: a smaller registry between collects makes the
per-free hash lookup and the sweep cheaper, so the "tighter threshold costs wall" intuition is
backwards on these loads. 32MB retains ~4x its threshold and pays for it.

**4. The fixpoint gate doubles as the collector canary.** `rebuild-native.sh` emits gen3 under
`AX_GC=1` (the heaviest compile in the repo, ~50 s of the ~70 s gate): `gen2` (untracked emit)
`== gen3` (collected emit) **byte-for-byte** continuously proves the collector never perturbs
compilation — the ADR-0067 §5c crux asserted on every gate run, not tested once. Linking `gc.c`
into axc changes no emitted IR (interposition is at the symbols, never the intrinsic lowering);
the seed re-bless this change carries is the ordinary `llvm.ax`-edit kind (the tier-split link
args and the interp-child dispatch), not an IR-shape change.

## Consequences

- The leak class that actually bit (interpreter workloads) is bounded by default: the 8uye
  known-leak case `loopdyn_tests.ax` drops **2.4 GB → 30 MB** RSS with identical results (5/5
  pass); the embedded-interpreter 100k-loop binary runs in 26 MB where `AX_GC=0` reverts it to
  5.1 GB. Full `ax-test.sh` stays green under the new defaults with `AX_GC_SMOKE` on.
- The dynamic tier trades wall for boundedness (the interpreted 1M loop: 33 s unbounded →
  2:31 bounded). That cost is per-allocation *tracking*, not pause time (`artex-panx` evidence);
  cutting it (cheaper registry index, size-classed tracking) is the gate to any future full
  default-on — explicitly out of scope here, as is option (c) in the bead.
- Compile-path UX is untouched (`-DAX_GC_DEFAULT_OFF`): `ax build`/`check`/`fmt` allocate-and-
  exit exactly as before. The first flip attempt tracked axc's compiles too and put the test
  suite on a >10x wall regression — that is why the tier boundary is drawn at *what the process
  does* (interpret vs compile), enforced by re-exec, not merely at *which binary* links gc.c.
- **Known limit — heavy interpreter-tier batch loads.** The collector's per-allocation
  tracking multiplies wall on extreme allocation volumes (measured: `loop_tests`' 1M flatness
  tests interpreting = ~96 GB / ~10⁹ allocations; >20 min collected at any threshold, ~6 min
  tracking-only). The immediate bomb was defused structurally — those tests were interpreted
  only because the unit's compiler imports fail the lenient native front end, so they moved
  to `loopflat_tests.ax` (prelude-only imports → native tier, where 1M iterations are
  milliseconds; it actually OOM'd a dev machine before the split). `ax-test.sh`'s unit sweep
  keeps the `AX_GC=0` hatch for wall, and covers the collector via the loopdyn dynamic-tier
  smoke, `AX_GC_SMOKE`, and the gen3 gate stage. Cutting the tracking cost (the option-(c)
  prerequisite in `artex-panx`) is `artex-zyqi`; until then the tracking multiplier on extreme
  allocation volumes is the documented ceiling of this default.
- AOT-native user builds are exactly as before: no gc.c, no tracking, `AX_GC=1` to opt in.
- `gc.c` gains ~15 lines (the runtime switch + default knob); its ADR-0068 port obligation is
  unchanged.

Cross-references: ADR-0067 (the collector; §4's default amended here), ADR-0085 (the
embedded-interpreter tier this defaults on), ADR-0102 (`axc test` tiers), ADR-0050/0035 (value
model), artex-8uye (the soak + measurements), artex-panx (the decision bead).

## Amendment (2026-09-04, ADR-0153 row 12 — artex-jzbq.6): the three-provenance coexistence law

The memory doctrine (ADR-0153) gives the process THREE allocation provenances, and this ADR's
tier split now reads as the law for how they share one address space. The style precedent is
ADR-0067's loader-window carve-out (artex-bxnr.11): every exception to "the collector sees
everything" is a REGISTERED exception, written down where the default is written down.

**Which heap owns which allocation.**

1. **The tracked heap (GC)** — the ambient default. Every allocation that reaches the
   interposed `@malloc` outside any special window is tracked-born; the conservative
   mark-sweep owns its reclamation. The tier split above is unchanged: this is what a program
   that says nothing gets, wherever the interpreter runs.
2. **Live arenas (regions)** — `with Region { .. }` / `region(fn() => ..)` brackets
   (ADR-0153 rows 5/15/16/17). Mid-region allocations bump-allocate from arenas on the
   UNTRACKED path (the same `ax_raw_alloc`/`__libc_calloc` mechanism as the collector's own
   storage): they are never registry entries, and the whole arena frees at the bracket's exit.
3. **Manual blocks (proved-manual)** — `mem_alloc`/`mem_free` under the affine free-token
   discipline (ADR-0153 row 13, verify.ax's `mt_` walk). Outside a region these are
   tracked-born like anything else under GC; their *discipline* is static — the token walk
   discharges no-double-free/no-use-after-free per fn, and undischargeable shapes stay on the
   honestly-unsafe ADR-0050 floor, reported foreign.

**The direction law (row 16).** Arena→tracked references are LEGAL because live arenas are
conservative mark ROOTS: both collect entries scan every live chunk's used extent exactly like
the machine stack (`gc.ax::ax_gc_region_mark`), so a tracked cell whose only reference lives in
an arena survives. A mark-invisible untracked cell holding the only reference to a tracked cell
is the artex-bxnr.11 bug class — this registry entry is how the doctrine ships that edge
intentionally closed. Tracked→arena references outliving the bracket are the ESCAPE class,
refused at check (AX0032) and killed named at the perform/trail record points (jzbq.4).

**The void law (row 17, as amended at the jzbq.3 review).** The interposed `@free` range-checks
the live-arena extent registry first: an arena-interior free is VOID (talloc-style — the arena
owns reclamation; the stdlib's transient-scratch `mem_free` discipline stays legal inside
regions), and `__libc_free` never sees an interior pointer — the corruption the check exists to
prevent. The user-facing region-born × manually-freed exclusion is check-tier (AX0032 R3; the
`mt_` belt refuses laundered shapes as foreign).

**The loader carve-out (cross-ref).** The `sys_dlopen`/`sys_dlsym` window (ADR-0067 as amended
at a5091be, artex-bxnr.11) is the third registered interposer consult: mid-window allocations
forward UNTRACKED so the sweep can never free live loader state. Consult order at `@malloc`:
loader window first, then the region counter (with the `gc_in` re-entrancy guard), then
tracked. One chokepoint, three registered exceptions — no per-builtin surgery anywhere.

**The AX_GC=0 posture.** With the collector off (the batch/compile hatch above) there are no
interposers, so regions are structurally INERT — enter/exit run (the IR is byte-identical,
the §5c fixpoint argument), nothing redirects, nothing frees, and lifetimes stay unobservable:
the difftier gate holds by construction. The static checks are tier-independent and still run
in full: AX0032 escape refusals, the `performs !Alloc` alloc-free assertion (AX0033), and the
verify-tier free-token discipline all bind identically — tokens are still verify-checkable on
a build that will never link the collector.

Provenance: ADR-0153 (the doctrine, rows 12/16/17 signed), artex-jzbq.3 (arenas + registry +
void), jzbq.4 (escape law), jzbq.5 (tokens), jzbq.6 (this amendment; the `with Region`
surface and the row-8 demotion advisory land with it).
