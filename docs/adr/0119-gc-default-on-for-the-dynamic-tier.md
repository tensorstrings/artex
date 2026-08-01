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
