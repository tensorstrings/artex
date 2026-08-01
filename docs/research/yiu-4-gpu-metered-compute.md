# yiu-4 — GPU codegen + cost-grades as the unit of metered, accuracy-bounded distributed compute

**Status:** research spike (artex-yiu.4). Output is this note; no compiler code.
**Date:** 2026-06-18.
**Frame:** this lands on Artex's *original* strength — the typed-region tensor pipeline
(`Array[f32,N]` elementwise/`linalg.generic` → MLIR → LLVM → native SIMD, `compile_function`
in `src/lib.rs`, JIT'd by `JitRegion` in `src/jit.rs`) — and its *deepest* idea, the
**Enriching category V** / cost-quantale (ADR-0005). V is literally a per-hardware **cost**
structure on the grade. Per-hardware cost is exactly what a metered GPU marketplace prices.
That coincidence is the spike.

---

## 1. Recommendation (TL;DR)

**Build the GPU rung as: typed `Array[f32,N]` kernels → `linalg` → `gpu` dialect → SPIR-V
(Vulkan compute) first, NVVM/PTX second.** SPIR-V is the cross-vendor, no-CUDA-toolchain,
testable-in-CI target; PTX is the performance target you add once the path is proven. This is a
*backend swap on the existing typed region*, not a new front end: the same functions that
already lower through `PIPELINE` get a second lowering target. Nothing about the surface
language changes for the MVP — `c = a + b` over `Array[f32,N]` is the first GPU kernel.

**The headline idea — the novel contribution:** a kernel's **cost-grade** (its grade element
drawn from the enriching category **V**, a per-hardware cost quantale, ADR-0005) is the
*native pricing/metering unit* for distributed compute. V already answers "what does this
kernel cost on this hardware?" — that is the number a GPU marketplace meters. Submitting a
kernel to a remote GPU is an **Effect** carrying a **Capability** (the offload handle); the
cost-grade rides the same **Effect row** that V already rides (ADR-0005 resolves V *from the
row*). And the **Defect bound** (`defect ≤ 2nε`, a machine-checked accuracy ceiling, CONTEXT.md)
becomes the **accuracy SLA** the remote node must honor — the bound is exactly the
"acceptance region" that tolerance-aware optimistic verification (TAO/Verde, §4) needs to make
trustless offloaded floating-point compute credible. So Artex can express, in one signature:
*this kernel costs ≤ C on a V100-class GPU, returns within defect ε of exact, and runs behind
an offload capability* — a **priced, accuracy-bounded, offloadable** unit of compute.

This is **speculative where flagged** (§6): the gap between a static cost *model* and a market
*price* is real, and remote-execution verification is an open research area, not a solved one.
The contribution is the *type-system framing* — that Artex already has the three pieces
(cost-grade, Defect bound, effect+capability) and they line up with what the verified-compute
literature independently converged on.

---

## 2. GPU codegen path

### 2.1 What exists today (the rung we extend)

`compile_function` builds, for a typed-region function with two `Array[f32,N]` params and a
body `p0 <op> p1`, a `func.func` whose interior is a single `linalg.generic` over three
`memref<Nxf32>` (ins a,b; outs c) with an `arith.<op>f` body and `linalg.yield`. `lower` then
runs `PIPELINE`:

```
convert-linalg-to-loops, convert-scf-to-cf, finalize-memref-to-llvm,
convert-cf-to-llvm, convert-func-to-llvm, convert-arith-to-llvm,
reconcile-unrealized-casts
```

i.e. **linalg → loops → CPU LLVM**, JIT'd via `ExecutionEngine` and called across the Cast as
`_mlir_ciface_<name>(&MemRef1D × 3)` (zero-copy, `MemRef1D` in `jit.rs`). The GPU rung reuses
*everything up to the divergence point*: the same `linalg.generic`, the same `memref` operands.
Only the tail of the pipeline changes.

### 2.2 The MLIR GPU path — concrete dialects and passes

MLIR's vendor-neutral `gpu` dialect is the convergence point; both SPIR-V and NVVM branch off
it. The shared front of a GPU pipeline for our `linalg.generic`:

1. **bufferize** (already in memrefs, so this is light) — keep operands as `memref<Nxf32>`.
2. **map to GPU** — `convert-linalg-to-parallel-loops` then `gpu-map-parallel-loops` +
   `convert-parallel-loops-to-gpu`, which turns the parallel `linalg` iteration space into a
   `gpu.launch` with block/thread indexing. (Our elementwise op is *embarrassingly parallel* —
   one thread per element — so this mapping is trivial and exact; this is the easy case the
   whole MVP rests on.)
3. **outline** — `gpu-kernel-outlining` splits host code from the device `gpu.func`, producing
   a nested `gpu.module`.

Then the backends diverge:

**SPIR-V path (recommended first):**
- `convert-gpu-to-spirv` lowers the `gpu.module` to the `spirv` dialect.
- needs **structured control flow** (SPIR-V has no arbitrary CFG): SCF ops convert to
  `spirv` structured ops; for our elementwise MVP there is *no* control flow, so this
  constraint is free now and a known cost later.
- needs explicit **interface ABI**: target env (Vulkan version, capabilities, extensions),
  descriptor sets / storage classes, and entry-point ABI — `spirv-lower-abi-attrs`,
  `spirv-update-vce`. This is the extra ceremony SPIR-V demands that PTX does not.
- `gpu-module-to-binary` serializes to a SPIR-V blob; host side dispatches via a Vulkan
  runtime (the `mlir_vulkan_runtime` wrapper, or our own thin loader).

**NVVM/PTX path (second):**
- `convert-gpu-to-nvvm` (+ `convert-nvgpu-to-nvvm` for tensor-core ops on Ampere/Hopper) →
  LLVM's NVPTX backend → PTX/CUBIN. MLIR bundles this as the one-liner
  `-gpu-lower-to-nvvm-pipeline="cubin-chip=sm_90a cubin-features=+ptx80 opt-level=3"`.
- a `#nvvm.target` attribute + `gpu-module-to-binary` emits the CUBIN.
- unstructured control flow is fine (rides LLVM), so the *later* rungs (kernels with `if`/loops)
  are easier here than on SPIR-V — but it needs the CUDA toolchain and NVIDIA hardware.

### 2.3 Why SPIR-V first

- **No proprietary toolchain / hardware in CI.** SPIR-V + a Vulkan loader runs on Intel/AMD/
  NVIDIA and in software (SwiftShader/lavapipe), so the rung is testable on the same commodity
  CI that runs `cargo test` today. PTX needs `nvcc`/CUBIN and a real NVIDIA card — a hard gate
  for a self-hosting hobby-scale compiler.
- **Cross-vendor matches the marketplace reality.** GPU marketplaces (§4) are *heterogeneous* —
  io.net/Akash aggregate mixed consumer and datacenter GPUs. A portable kernel artifact is the
  right currency for a heterogeneous market; a CUBIN locks you to one vendor.
- **The MVP kernel is control-flow-free**, so SPIR-V's structured-CFG constraint costs nothing
  *now*, exactly when the path is being bootstrapped.
- PTX/NVVM remains the **performance escape hatch** (tensor cores, `nvvm.inline_ptx`) — added
  as a *second target attribute on the same `gpu.module`*, not a rewrite.

### 2.4 What's realistic to build first

1. **`Array[f32,N]` elementwise → SPIR-V**, dispatched over Vulkan, result memref read back,
   cross-checked **bit-for-relative-tolerance** against the existing CPU kernel (same source,
   either pole — the gradient property the CPU path already tests). This is the tracer bullet.
2. **`linalg.generic` reductions / matmul → SPIR-V** (the `linalg.matmul` named op maps cleanly;
   reductions need a tree-reduce mapping). This is where real GPU value appears and where
   floating-point non-associativity (§4) first bites.
3. **NVVM/PTX as a second backend** behind the same typed-region entry — chosen by a target
   attribute, the *first concrete use of a per-hardware V* (the cost quantale differs per
   target; see §3).

Realistic non-goals for the MVP: arbitrary control flow on SPIR-V, dynamic shapes (`N` stays a
static **Index** — exactly what the Core allows, CONTEXT.md), and multi-kernel fusion.

---

## 3. Cost-grade → metered compute mapping (the core)

This is the section to be rigorous about. The claim is **not** "blockchain makes this magic";
it is "Artex's grade already carries the number a metered market needs, and its effect/cap
machinery already models the offload boundary."

### 3.1 V *is* a per-hardware cost structure

ADR-0005 fixes V (the **Enriching category V**) as "a cost structure per hardware target,"
supplied as a first-class structure (carrier + operations + law-evidence) and resolved
*scope-wise from the Effect row as a static-identity Capability*. Crucially:

- the **Grade** is a *product quantale* `L × [0,∞]` — a strength lattice × an ε-metric line
  (CONTEXT.md / ADR-0005, spike `artex-8rw`). The `[0,∞]` factor is a **cost/metric line**.
- **many V coexist over the same `Array[f32,N]`** — CPU, TPU, *and now GPU/SPIR-V, GPU/PTX* —
  precisely the case global typeclass coherence forbids and first-class structures allow. A
  per-target cost quantale is a *different V over the same type*.

So a kernel typed in a `with V_gpu_v100 { … }` region carries a grade whose cost component is
"the V100 cost of this kernel." **That number is the price/work estimate.** No new mechanism is
needed — metering reads the cost component of the grade that V already computes.

### 3.2 Cost-quantale → price estimate (rigorous form, with the honest gap)

A quantale gives exactly the algebra a cost model needs:

- **sequential composition** (`g ; h`) → the quantale's monoid product `⊗` → costs *add*
  (run kernel g then h: cost(g) ⊗ cost(h)).
- **choice / join** (branches, `g ⊕ h`) → the quantale's `∨` → worst-case/upper-bound cost.
- **the order** (`≤`) → "cheaper than" → the lattice direction a verifier checks a *quoted*
  price against an *estimated* cost (`price_offered ≤ grade_cost ⇒ accept`).

This makes cost-grade composition a **static, machine-checkable bill of materials** for a kernel:
a function's signature *already* states an upper bound on its hardware cost, and the bound
composes with the same algebra the type system uses for every other grade. A marketplace
client can compute "this kernel's cost-grade under V_gpu is C" *at compile time, in the type
system* and offer ≤ C.

**The honest gap (flagged):** a cost *model* (FLOPs × an ε-line, memory traffic, an abstract
op-count) is **not** a market *price* (USD/token, set by supply/demand, latency tier, provider
reputation — §4). The cost-grade is a *unit of work*; the price is a *market function of that
unit*. The defensible claim is: **the cost-grade is the right denominator** — the metered
quantity the market multiplies by a per-provider rate — *not* that V predicts the clearing
price. Calibrating V's `[0,∞]` line to real wall-clock/energy on a given GPU class is an
empirical sub-project (benchmark V, like OctaneBench does for Render, §4), and the law-evidence
fields of the V structure are where that calibration's soundness would be asserted.

### 3.3 Offload as an Effect carrying a Capability

Submitting a kernel to a remote GPU is a side effect with authority — the textbook shape for
Artex's effect system:

- declare an **Effect** `Offload` with an **Operation**
  `submit(kernel, inputs) -> Result` (multiplicity `1` — an ordinary effect; one submission,
  one resumption with the result). Its label sits on the **Effect row** like any other op
  (ADR-0008): a function that offloads has `submit` in its row, so *offload is visible in the
  type* — you cannot silently ship compute to an untrusted node.
- a **Handler** for `Offload` interprets `submit` against a concrete marketplace (an
  `io.net`/`Akash`/`Render` driver, §4). Installing it with `with gpu = RemoteGpu { … }`
  reifies a first-class, **sealed, graded Capability** `gpu` (CONTEXT.md, ADR-0009): under the
  **Object-capability discipline**, *only code holding `gpu` can offload*. The grade is the
  least-privilege lever — `aff`/`lin` for a single-use or revocable submission token, `ghost`
  for a statically-erased "this region is allowed to offload" marker.
- **this is the same mechanism as V.** ADR-0005: "a `with V { … }` region is sugar for
  installing a Handler that provides the V capability… how V is lowered *is* how effects are
  lowered." So the *cost model* (V) and the *offload authority* (the Offload capability) ride
  the **one Effect row** together. A kernel's signature can carry both: the V that prices it
  and the capability that ships it. That unification is the structural payoff.

### 3.4 The Defect bound as the accuracy SLA — and why it makes trustless offload credible

The **Defect bound** is a refinement on a type asserting a ceiling on accumulated **Defect**
(the coherence-ε), e.g. `defect ≤ 2nε`, "intended to be a machine-checked invariant rather
than a paper lemma" (CONTEXT.md). For an offloaded numerical kernel this is *exactly* an
accuracy contract: *the result must lie within ε of the exact (real-arithmetic) answer.*

Why this is the right primitive — and not hand-waving — is corroborated by the verified-compute
literature, which independently converged on **tolerance-bounded acceptance** as the only
workable way to verify floating-point compute on untrusted heterogeneous hardware:

- **Bitwise reproducibility is the naive contract and it fails in the wild.** Gensyn's RepOps
  (bitwise-reproducible operators) and Verde's dispute game *force* an exact execution order to
  make re-execution comparable. But floating-point non-associativity, kernel fusion, and
  parallel-reduction order make bitwise determinism unrealistic across a heterogeneous market
  (the exact reason embarrassingly-parallel rendering verifies trivially but ML does not).
- **Tolerance-aware optimistic verification is the state of the art.** TAO (arXiv:2510.16028)
  *accepts outputs within principled operator-level acceptance regions* — combining sound
  IEEE-754 worst-case bounds with tight empirical percentile profiles — rather than demanding
  bitwise equality, then localizes disputes to a single operator via a Merkle-anchored dispute
  game. **An Artex Defect bound `defect ≤ 2nε` IS exactly such an acceptance region**, computed
  *by the type system from the kernel's structure* rather than profiled after the fact. That is
  the novel angle: Artex can *derive* the acceptance region as a verified static invariant (and
  Promote the hard cases to Lean, CONTEXT.md), instead of measuring it empirically.
- **The dispute game lands at the Boundary.** When a remote result returns, it crosses a
  **Cast** back into the typed region. The Cast's **Schema** (Schema-as-Cast, CONTEXT.md) is
  the natural place to *check the returned result against the declared Defect bound*: result
  inside ε ⇒ accept; outside ⇒ a mult-0 `CastFail` **Failure** on the row (recoverable —
  re-submit, slash, or escalate to arbitration), *not* a Panic. The bound is checkable at the
  one boundary where trust changes, which is precisely the localization optimistic protocols
  pay for with Merkle games.

**So the credibility argument is:** trustless offload needs (a) a metered unit of work, (b) an
authority boundary, and (c) a checkable acceptance region. Artex supplies (a) as the cost-grade
from V, (b) as the Offload capability on the row, and (c) as the Defect bound checked at the
return Cast — three things it *already has for other reasons*, assembled into a
"priced, accuracy-bounded, offloadable kernel."

**Caveat (flagged):** a per-operator/per-layer tolerance does **not** automatically compose into
a sound end-to-end bound — recent work (arXiv:2602.15756) shows layerwise approximate
verification is non-composable in general (adversarial per-layer errors can steer the output
within a bounded range). Artex's quantale gives a *composition law* for the ε-line, but whether
that law is *sound against an adversarial provider* (vs. an honest-but-imprecise one) is an open
verification obligation, not a settled result. The Defect bound is an honest accuracy contract
against *noise*; against an *adversary* it needs the dispute-game backstop, same as everyone else.

---

## 4. Target survey

| Network | Niche | Verification model | Job submission | Fit | Friction |
|---|---|---|---|---|---|
| **Render (RNDR)** | 3D rendering, expanding to AI | **Proof-of-Render**: reputation + escrow + watermarked previews + manual creator sign-off; **tiers** Trusted/Priority/Economy (priced in OctaneBench-hours, e.g. 200 OBh/RENDER) | upload GPU render task; OctaneBench + reputation allocate | The **tiered, benchmarked pricing** is the closest real-world analogue to a cost-grade: OctaneBench-hours ≈ a calibrated V cost line; tiers ≈ a strength-lattice `L` factor of the grade. | Not cryptographic correctness; rendering-shaped, not arbitrary kernels. No accuracy SLA — verification is "looks right to a human." |
| **io.net** | AI/ML clusters | Reputation + staking; Ray-job/container shaped; settles on Solana | deploy a Ray job / container cluster (< 2 min) | Closest to "submit a compute kernel"; Ray-job boundary maps to an Offload effect. ~50–70% below hyperscaler price. | No per-result accuracy verification; trust is staking + reputation. Container/Ray granularity is coarser than one typed kernel. |
| **Akash** | General cloud (CPU/GPU) | Reverse-auction lease, on-chain; reputation; **no cryptographic compute proof** | SDL/YAML deployment manifest (Kubernetes mental model); providers bid, lowest wins; REST + Providers API; Mainnet 14 added managed-wallet/credit-card payment API | The **reverse auction** is a clean fit for `price_offered ≤ grade_cost`: client computes the cost-grade, sets a max bid, market clears. Container boundary = Offload handler. | Container-granular, not kernel-granular; correctness is trust/escrow, not proof. |
| **Gensyn** | Decentralized **verified** ML training | **Verde** dispute game + **RepOps** bitwise-reproducible operators; localizes first-disagreeing op; L1 rollup | submit training job + proofs to chain | **The deepest fit for the Defect-bound idea.** Gensyn is *the* project building verified offloaded floating-point ML; Verde's acceptance-region/dispute-game is the protocol an Artex Defect bound would target. | Bleeding-edge, training-shaped, heavy on-chain machinery; RepOps demands bitwise determinism Artex would rather replace with a *derived* tolerance. |

**Recommended first integration shape:** target the **Akash/io.net "submit a job" surface**,
not Gensyn's full dispute protocol, for the first integration — it's the simplest concrete
`Offload` handler (manifest/Ray-job in, result out) and lets the *cost-grade → bid* mapping
(reverse auction) be demonstrated end-to-end without building a dispute game. Keep **Gensyn/Verde
as the north-star** for the *Defect-bound-as-acceptance-region* story, and **Render's tiered
OctaneBench pricing** as the concrete proof-point that "benchmarked per-hardware cost units" is a
real market primitive (i.e. V is calibratable). The first *demo* is: "Artex computes a kernel's
cost-grade under `V_akash_a100`, posts a bid ≤ that, an Akash provider runs the SPIR-V/PTX
kernel, the result returns through a Cast that checks the Defect bound." Everything in that
sentence except the marketplace driver and the GPU backend already exists in the type system.

---

## 5. Surface sketch

Pseudocode consistent with Artex's surface (grades/effects on the arrow, `with` to install a
capability, Cast at the boundary). Illustrative — not parseable by today's front end.

```artex
// A per-hardware cost quantale is an Enriching category V (ADR-0005): a first-class
// structure (carrier + ops + law-evidence). Many V coexist over Array[f32,N].
V_akash_a100 : CostQuantale = a100_cost_model   // calibrated [0,∞] cost line × tier lattice

// The offload boundary is an Effect; its operation sits on the row.
effect Offload {
    submit(k: Kernel, xs: Array[f32, N]) -> Array[f32, N]   // multiplicity 1
}

// A typed-region kernel, priced and accuracy-bounded.
// - `@ cost(V_akash_a100) <= C`  : the cost-grade (from V) is an upper bound — the meter unit.
// - `where defect(out) <= 2*N*eps` : the accuracy SLA (a refinement / Defect bound).
// - `<submit>`                    : the row demands the Offload operation (offload is visible).
fn saxpy(a: f32, x: Array[f32, N], y: Array[f32, N])
        -> (out: Array[f32, N] where defect(out) <= 2 * N * eps)
        @ cost(V_akash_a100) <= C
        <submit>
{
    // body lowers via linalg.generic -> gpu dialect -> SPIR-V (or PTX under V's target)
    a * x + y
}

fn run(market: cap Offload, x: Array[f32, N], y: Array[f32, N]) -> Array[f32, N] {
    using V_akash_a100;                       // resolve the cost V for this scope
    with gpu = market {                       // install the Offload capability (sealed, graded)
        // `submit` ships the kernel to a remote A100; cost-grade `C` is the bid ceiling.
        let raw = gpu.submit(saxpy_kernel, x)  // crosses to the untrusted node
        // result re-enters the typed region through a Cast; its Schema checks the
        // Defect bound. Inside eps -> accept; outside -> a recoverable CastFail Failure.
        raw as Array[f32, N] where defect <= 2 * N * eps
    }
}
```

The three load-bearing annotations — `@ cost(V) <= C`, `where defect <= …`, `<submit>` — are the
**price**, the **accuracy SLA**, and the **offload authority**, all on one signature, all on the
one Effect row.

---

## 6. Open questions & risks

1. **Cost model vs. market price (the central gap).** V gives a *unit of work*; a market gives a
   *price*. Calibrating V's `[0,∞]` line to real wall-clock/energy per GPU class is empirical and
   per-target (Render's OctaneBench shows it's *possible*, not that V predicts clearing price).
   Risk: overclaiming that V "prices" compute. Defensible claim: V is the right *denominator*.
2. **Verifying remote floating-point execution is unsolved in general.** Bitwise reproducibility
   (RepOps) is unrealistic across heterogeneous GPUs; zkML is too expensive for f32 kernels;
   tolerance-aware optimistic verification (TAO/Verde) is the live approach. Artex's edge is
   *deriving* the acceptance region (Defect bound) statically — but soundness *against an
   adversary* (not just noise) needs the dispute-game backstop, and **layerwise tolerance is
   non-composable in general** (arXiv:2602.15756). The composition law for the ε-quantale must be
   proven sound, not assumed — a Verification/Promotion obligation.
3. **GPU codegen maturity.** MLIR's SPIR-V path needs structured control flow + interface ABI
   ceremony; the NVVM path has known PTX-coverage gaps. The MVP (elementwise, no control flow,
   static `N`) dodges both, but rung 2 (reductions/matmul) hits non-associativity and rung 3
   (control flow on SPIR-V) hits the structured-CFG constraint. Don't promise general kernels.
4. **Granularity mismatch.** Marketplaces submit *containers/Ray-jobs* (io.net/Akash) or
   *render tasks* (Render); Artex wants to submit *one typed kernel*. The Offload handler must
   bridge kernel-granular intent to job-granular APIs (likely: a thin container wrapping the
   SPIR-V/PTX blob + a Vulkan/CUDA runner).
5. **V's static identity on a runtime-flavored row.** ADR-0005 already flags this wart: V must be
   compile-time-determined (it appears in types as `cost(V)`) while the offload *target* is a
   runtime market decision. Choosing V per *target class* statically, but the *provider* at
   runtime, is the likely resolution — but it stresses row unification.
6. **Front-end reality.** None of `Array[f32,N]` cost-grades, Defect-bound refinements, or the
   effect row are implemented in the **self-hosted** `.ax` compiler (the host `typeck.rs`/
   `grade.rs`/`verify.rs` own grades + refinements; ARCHITECTURE.md). The GPU *codegen* rung is
   buildable on the host now; the *surface* in §5 is gated on the type system, not on this spike.

---

## 7. Proposed follow-up beads

1. **`Array[f32,N]` elementwise kernel → SPIR-V via the MLIR `gpu` dialect (Vulkan dispatch)** —
   the tracer bullet: `linalg.generic` → `gpu.launch` → `spirv` → blob → Vulkan runner, result
   cross-checked against the CPU kernel within relative tolerance. (extends `compile_function`/
   `JitRegion`; SPIR-V backend behind a target flag.)
2. **NVVM/PTX as a second GPU backend selected by a per-hardware V (target attribute)** — the
   first concrete *coexisting V* (CPU vs GPU/SPIR-V vs GPU/PTX cost quantales over one type).
3. **Cost-quantale skeleton for one GPU class: define V's `[0,∞]` cost line + composition (⊗/∨)
   and a benchmark calibration harness** (OctaneBench-style) — turns "FLOP estimate" into a
   calibrated meter unit; lands the §3.2 denominator.
4. **`Offload` effect + sealed graded `Offload` capability; a stub Handler with the Akash/io.net
   "submit job" surface** — the offload boundary as an effect on the row (no real network yet;
   loopback handler that runs the kernel locally and returns).
5. **Defect-bound check at the return Cast (Schema-as-Cast): `defect <= eps` accept / `CastFail`
   Failure otherwise** — the accuracy SLA as a boundary check; the acceptance-region primitive.
6. **(research) Soundness of the ε-quantale composition law against an adversarial provider, and
   the dispute-game backstop (Verde/TAO mapping)** — the open verification obligation from §6.2;
   likely a Promotion-to-Lean target.

---

## Sources

- [MLIR `gpu` dialect](https://mlir.llvm.org/docs/Dialects/GPU/) ·
  [MLIR GPU compilation walkthrough](https://www.stephendiehl.com/posts/mlir_gpu/) ·
  [MLIR lowering paths](https://apxml.com/courses/compiler-runtime-optimization-ml/chapter-2-advanced-ml-intermediate-representations/mlir-lowering-paths) ·
  [`nvvm` dialect](https://mlir.llvm.org/docs/Dialects/NVVMDialect/)
- [Gensyn Verde](https://www.gensyn.ai/articles/verde) ·
  [Gensyn litepaper](https://docs.gensyn.ai/litepaper) ·
  [Gensyn products & research](https://docs.gensyn.ai/products-and-research)
- [Render Network knowledge base](https://know.rendernetwork.com/) ·
  [Render Network overview (Messari)](https://messari.io/report/understanding-the-render-network-a-comprehensive-overview)
- [Akash GPU/REST API](https://akash.network/docs/api-documentation/rest-api/gpu-availability-guide/) ·
  [State of Akash Q4 2025 (Messari)](https://messari.io/report/state-of-akash-q4-2025)
- [io.net decentralized computing](https://io.net/blog/decentralized-computing)
- [TAO: Tolerance-Aware Optimistic Verification for Floating-Point Neural Networks (arXiv:2510.16028)](https://arxiv.org/abs/2510.16028) ·
  [Non-composability of layerwise approximate verification (arXiv:2602.15756)](https://arxiv.org/html/2602.15756)
