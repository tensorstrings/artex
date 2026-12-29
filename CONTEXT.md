# Artex

Artex is a from-scratch programming language whose identity is a single *gradient* between traditionally-opposed poles (dynamic↔typed, boxed↔unboxed, interpreted↔compiled, unverified↔proven, CPU↔exotic hardware), reached through one mechanism rather than separate modes. This glossary fixes the project's load-bearing vocabulary so every later artifact (issues, ADRs, specs, tests) uses the same words.

> This file is the **language** glossary. For the **implementation** — the one compiler (the
> self-hosted Artex compiler, reborn each build from the checked-in **Seed**;
> no Rust anywhere, ADR-0098/0099, and no C either, ADR-0124 — the substrate is Artex +
> LLVM) — see [`ARCHITECTURE.md`](ARCHITECTURE.md).

## Language

### Core thesis

**Gradient**:
The continuum a program can slide along between two poles (e.g. dynamic→typed, unverified→proven) via one mechanism, not a set of discrete modes.
_Avoid_: mode, level, tier (when you mean the continuum itself)

> **The compilation gradient (target).** One named axis runs **Dynamic ↔ AOT**, a single
> gradient through one mechanism, not four separate engines: **pure interpretation**
> (AST-walk — the dynamic **Pole**) → **bytecode/VM** (portable intermediate) →
> **JIT** (interpret cold, compile hot at runtime) → **AOT** (whole program → machine code
> before run — the compiled **Pole**). A second, long-horizon axis is the **differentiable**
> gradient (automatic differentiation: a program → a representation of its own derivatives,
> static à la Enzyme or traced à la JAX/Julia). Current position: interpretation ✓,
> bytecode/VM ✓ (ADR-0029/0030, the VM itself in Artex), JIT ✓ (ADR-0100 — **the compiler
> is the JIT**: a running program profiles itself, emits LLVM IR for hot functions
> in-process, compiles it in memory, and monotonically widens its own compiled coverage, with a
> cross-run cache; opt-in via `AX_JIT`), AOT ✓ — the self-hosted compiler emits LLVM IR and
> rebuilds itself with no Rust (ADR-0034/0036); differentiability is aspirational. The
> substrate endgame — **full Artex over LLVM-IR/MLIR only, no Rust, no C** (ADR-0068) — is
> realized: the last Rust left with ADR-0099, the last C with ADR-0124. See
> `bd memories compilation-spectrum-target`.

**Pole**:
An endpoint of a gradient (e.g. fully-dynamic, fully-compiled, fully-proven).
_Avoid_: extreme, end

**Boundary**:
The place where two regions at different points on a gradient meet, and where a **Cast** is inserted.
_Avoid_: barrier, interface, edge

**Cast**:
The explicit coercion inserted at a **Boundary** that mediates between regions (Siek–Taha consistency); load-bearing — it localizes unsoundness to the boundary so adjacent regions keep their guarantees. Surface: `x as T` (sugar) over `x as T via s` where `s` is a **Schema** (ADR-0007); the `via` form is planned, not yet available. Today `x as T` for a named non-tensor `T` is the explicit form of the Dyn-to-typed Cast (it converts nothing: a statically wrong `5 as f64` is a check error), beside the tensor casts (`as Vec/Mat/T3[f32, ..]`) and data casts (`as Head[..]`); no Schema runs at a boundary. The implicit Dyn-to-typed Cast is inserted by the compiler at every call argument, typed `let`, declared return and typed construction a Dyn value crosses, at the entry of a top-level fn called through a value and of a typed lambda, on a handler clause's scope-ending value, and on each element read out of (or Dyn value written into) a declared `List[T]`/`Dict[K, V]` — a first-order, shallow kind check that dies named on a miss (ADR-0159; containers whose element type is only inferred are not checked, and the `CastFail` effect form is not built yet).
_Avoid_: coercion, conversion, check

**Schema**:
The bidirectional boundary check (parse / validate / coerce) a **Cast** applies — *Schema-as-Cast*: the Cast's canonical mechanism. A Schema is first-class and *is* the effectful boundary check; a climbing Cast performs a mult-0 `CastFail` **Effect** if the Schema rejects. `x as T` uses the derived `schema_of[T]`.
_Avoid_: validator, parser, codec (when you specifically mean the Cast's Schema)

**Region**:
A contiguous span of code sitting at one point on a gradient (e.g. a typed region, a verified region).
_Avoid_: zone, block, scope

### Type & grade system

**Grade**:
The annotation a type carries from the grade semiring; the single channel through which quantitative information (resource usage, **Defect** bound, and — under evaluation — verification strength) rides on a type.
_Avoid_: annotation, tag, qualifier

**Quantale**:
The algebraic structure the grade semiring forms, which doubles as the **Defect** calculus.
_Avoid_: lattice, monoid (when you specifically mean the quantale)

**Defect**:
The coherence-defect quantity (an ε, differentiable) measuring how far a composition departs from exact coherence; the thing **Grade**s bound. From prior work on coherence-defect calculi (learning = defect minimization on an ε-monoidal structure).
_Avoid_: error, loss, deviation

**Defect bound**:
A refinement on a type asserting a ceiling on accumulated **Defect** (e.g. `defect ≤ 2nε`), intended to be a machine-checked invariant rather than a paper lemma.
_Avoid_: error bound, tolerance

**Enriching category V**:
The swappable category the type system is enriched over; instantiated per concern (e.g. a cost structure per hardware target). Supplied as a **first-class structure** (carrier + operations + law-evidence) and resolved scope-wise from the **Effect row** as a (static-identity) capability — many V coexist over the same types; resolution is *not* globally coherent. See ADR-0005.
_Avoid_: base category, semantic domain, typeclass instance

### Functions

**Function reference**:
A value that names a top-level `fn` — passed, stored, returned. It captures **nothing** beyond top-level scope, so it never escapes and lowers to a plain code pointer (always first-class, zero machinery). The capture-free half of what other languages blur together as "first-class functions".
_Avoid_: closure (a Function reference captures nothing), lambda, function pointer (informal)

**Closure**:
A function value that **captures local bindings** from its defining scope. The third face — with **Capability** and **Resumption** — of one *reified, graded, scope-tagged* behavior: **second-class by default** (scoped, non-escaping, compiled away), **first-class only by boxing** (opt-in, paid-for), its escape governed by the same grade-selected layered stack as a **Capability** (**Escape soundness**, ADR-0010). Its arrow carries a **Grade** (call-multiplicity, from the **Continuation multiplicity** semiring → once / at-most-once / many) and an **Effect row**. Uncurried (multi-argument); currying is not a surface default (ADR-0015).
_Avoid_: lambda / anonymous function (informal surface), first-class function (ambiguous — split into Function reference vs Closure)

### Iteration & the stdlib

**Rebindable local**:
`var x := e` declares a local that `x := e` may rebind; `let` stays single-assignment forever (`=` is definition, `:=` is update). Rung 0 of the state gradient (ADR-0116) — the rebinding account of loop state (a stack slot; an SSA φ); shared/aliased heap state remains ADR-0053's deferred rung.
_Avoid_: mutable variable (heap connotation), assignment (ambiguous between `=` and `:=`)

**Loop**:
`while`/`for` as *statements*, desugared at parse to core recursion so every tier sees only the core language; full `break`/`continue` ride the abort-thread break protocol, and the lowering is **scalarized** (carrier-free φ, single-state loops) wherever a carrier provably carries one value (ADR-0116/0120).
_Avoid_: expression loop (loops are statements), iterator (there is no iterator protocol)

**Pipe**:
`x -> f(a)`, desugaring to `f(x, a)` — the pipeline spelling over the subject-first stdlib; pure parse-time sugar. Chosen over `|>` (keyboard-hostile) and UFCS (the `Dyn`-receiver ambiguity) — ADR-0118.
_Avoid_: `|>`, method call / UFCS

**Stdlib**:
`std/list.ax` / `std/dict.ax` / `std/str.ax` — written in Artex, source-shipped, subject-first (`map(xs, f)`), with row-polymorphic higher-order fns (`fn map[E](xs: Dyn, f: (Dyn) -> Dyn performs E) -> Dyn performs E`) so a raising lambda instantiates the **Effect row** per call site (ADR-0117). Naming: `dict` is the structure, `map` is the operation.
_Avoid_: prelude, builtins

### Effects

**Effect**:
A named grouping of **Operation**s declared together and interpreted by one **Handler**; the keystone mechanism unifying impure runtime, defect-tracking, probabilistic programming, and fuzzy logic. An Effect is *not* itself a row label — its **Operation**s are (ADR-0008).
_Avoid_: side effect (when you mean the tracked, algebraic notion)

**Operation**:
A single effectful primitive declared inside an **Effect** (`op(args) -> Ret`); the unit the **Effect row** labels and the bearer of a **Continuation multiplicity** grade. `-> Ret` is the **Resumption**'s value type (default `()`); a `Never` resume-type forces multiplicity `0`.
_Avoid_: effect (the grouping), method, message

**Handler**:
The construct that interprets an **Effect**, giving it meaning (e.g. an inference handler for `sample`/`observe`).
_Avoid_: interpreter, callback

**Effect row**:
The single scoped-label row in a type's signature carrying *all* required **Operation**s — recoverable errors, required capabilities, and ordinary effects alike — with deterministic unification (no separate error/requirement channels). Labels are **Operation**s, not Effects (ADR-0008), so each label's **Continuation multiplicity** is single-valued and classifies its kind: `0` = error (never resumes), `1` = ordinary effect, `ω` = multi-shot (PPL, backtracking). On a function signature the row is spelled with `performs` (`-> T performs op, op`; empty `performs` = declared pure — ADR-0110). A row *alias* — the angle-bracket form `type Parse = <peek, fail, choice>` naming a group — is PLANNED, not yet shipped: `type` aliases do not parse today (W1, ADR-0149; the last surviving angle-bracket use lands with them). The row filtered to multiplicity `0` is the error surface.
_Avoid_: effect set, effect list, error channel / requirements channel (there is one row)

**Resumption**:
The captured continuation a **Handler** may invoke to resume the suspended computation after an **Effect** operation.
_Avoid_: continuation (reserve "Resumption" for the handler-captured one), callback

**Continuation multiplicity**:
How many times a **Resumption** may be invoked, **declared as a ceiling** on the **Operation** (grade keywords `ghost`/`aff`/`lin` ≡ `0`/`0..1`/`1`, omission ⇒ one-shot; canonical `gr[*]` for multi-shot `ω`) and **inferred** within that ceiling per **Handler** for conformance and lowering (ADR-0008). Carried as a **Grade** on the same semiring used for usage.
_Avoid_: linearity (reserve for value usage), arity

**Failure**:
A *recoverable* error — a multiplicity-`0` **Effect** in the **Effect row** (tracked, catchable); the row filtered to multiplicity `0` is a function's error surface.
_Avoid_: exception, error (too broad)

**Panic**:
An *unrecoverable* abort (cf. Rust `panic!`); **not** a row label and **not** separately graded. Freedom from partial-operation panics (bounds/overflow/div-zero/exhaustiveness) is delivered by climbing the **Verification** gradient (L1 refinements), not by tracking. Resource-exhaustion (OOM/stack) and explicit panic remain honest untracked aborts.
_Avoid_: defect (that is the coherence-defect quantity), fault, exception

**Interruption**:
Structured-concurrency cancellation of a running computation — a separate pathway, neither a **Failure** nor a **Panic**, with resource-safe unwinding.
_Avoid_: error, cancellation error

### Capabilities

**Capability**:
A first-class **handle to an installed Handler instance** — the reified form of an effect, which can be named, passed, stored, and returned (ADR-0009). Second-class/anonymous by default (ambient `with H { }`, evidence-passed, compiled away); first-class/named on opt-in (`with h = H { }`, performed instance-directed as `h.op(args)`). Under the **Object-capability discipline** it is *sealed* (unforgeable) and **Grade**d (`lin`/`aff`/`ghost` = single-use / revocable / static-erased authority).
_Avoid_: permission, token, handle (alone)

**Object-capability discipline**:
The opt-in mode where authority flows *only* through **Capability** values — no ambient performing; capabilities sealed (unforgeable: no public constructor, obtained by grant or authorized install) and **Grade**d for least-privilege. The **Grade** selects the enforcement point (`ghost` = static, erased; runtime grades = a dynamic unforgeable token). Ambient-authority ↔ object-capability is itself a **Gradient**, spanned by sealing + grade.
_Avoid_: ocap security (informal), sandbox, permission system

**Escape soundness**:
The guarantee that a first-class **Capability** (or reified **Resumption**) is never used after its **Handler**'s scope has ended (use-after-handler-exit). Delivered by a **Grade**-selected layered stack (ADR-0010): the **Grade** carries *multiplicity* (how many times — "E2"), a static **scope-tag** carries *frame-liveness* (when/where — "E1") in the typed region, and a runtime trap at the **Cast** **Boundary** covers the dynamic edge — where an out-of-scope use surfaces as a recoverable **Failure**, not a **Panic**. At the Cast the trap enforces frame-liveness **only** (it is the `Unhandled` trap, fired at the *use* site); multiplicity **does not transport** across a Cast — a graded capability's use-count guarantee is typed-region-local and degrades at the Boundary (ADR-0069).
_Avoid_: leak, lifetime error, dangling capability

### Verification

**Verification**:
The gradual fourth pillar — where a type's **Grade** additionally carries a proof obligation and the evidence discharging it. Opt-in, never mandatory. Note: it is *not* literally the most-precise end of one uniform gradual sort — see **Proof tier** for why.
_Avoid_: proof (when you mean the activity/pillar), checking

**Core**:
Artex's decidable bottom type system: values appear in types only as decidable **Index**es plus SMT-checked refinement predicates; it contains *no* full dependent types. Graduality and the everyday gradient live here.
_Avoid_: kernel (reserve for the trusted checker), base types, dependent core

**Index**:
A value permitted to appear in a type from a restricted decidable domain (e.g. a `Nat` tensor dimension, a **Quantale** grade element) — the lightweight dependency the **Core** allows without becoming undecidable.
_Avoid_: type parameter, type-level value (too broad)

**Proof tier**:
The pure, non-gradual proof layer reached by **Promotion**, where obligations the decidable floor can't discharge are proved. Now *native*, not external Lean (epic `artex-s7c` reversed ADR-0001/0046's external posture): the L1 Fourier–Motzkin decidable floor (`lia.ax`, Z3-free), Z3 as an external *subprocess* with the driver in Artex (`smt.ax`, ADR-0099 step 3), the self-hosted **Kernel checker** (`cert.ax`, which re-checks every native verdict), and the **Model-checking tier**; proof *authoring* in `.ax` has a first surface over integers — `pure fn`, `lemma`, `assert p`, `decreases`, `spec fn`, `unfold` (ADR-0161) — with quantifiers and collections still open. Kept separate from the **Core**'s gradual sort because a gradual dependent theory is logically unsound as a proof assistant (error/unknown terms would prove anything).
_Avoid_: dependent core, Layer 2 (informal only)

**Promotion**:
The one-way handoff that escalates an obligation from SMT-refinement in the **Core** to the **Proof tier**, via shared term vocabulary (a shared-VC handoff, *not* a **Cast** across a gradual boundary).
_Avoid_: cast (a Cast mediates values at a Boundary; Promotion escalates an obligation), lifting

### The substrate & toolchain (shipped mechanism, post-ADR-0044)

**Systems layer**:
The tagged-i64 memory intrinsics (`mem_alloc`/`load64`/`store64`/`load8`/`store8`/`tag`/`untag`/`isfix`) the self-hosted **value model** (`rt.ax`) builds heap cells with — Artex writing its own runtime off C (ADR-0050). Runtime-internal and *unsafe by construction*; the safe surface is the refinement-bounded, grade-owned layer (ADR-0053).
_Avoid_: FFI (nothing foreign — it is the runtime), unsafe Rust analogy (there is no Rust below it)

**Unit**:
The compilation unit: an entry file plus the transitive closure of its `use` graph, resolved from the **unit root** — the nearest ancestor directory holding a non-empty `artex.pkg` marker (ADR-0064, Rung 1 shipped). One unit, one flat-or-module dialect: *path syntax anywhere flips the whole unit* to the module dialect (private-by-default, `pub` exports); a unit with zero path syntax stays flat. Absent modules are tolerated by design (the stale-**Seed** re-anchor compiles pre-assembled units); unbound *names* are diagnosed at `check`/`build`.
_Avoid_: crate, project; a **package** is the directory below an `artex.pkg` (ADR-0249), and a unit may hold modules of several

**Seed** / **Fixpoint**:
The checked-in LLVM IR of the compiler itself (`compiler/seed/`), playing the role rustc's prebuilt beta plays: LLVM's `lli` + seed + current source rebuilds `axc` with no Rust (ADR-0036). The chain re-anchors on a byte-for-byte **fixpoint** — the compiler re-emits its own source and must reproduce itself exactly (gen2 == gen3). A change to the compiler's *own output* (codegen, or even its stdout formatting) stabilizes one generation later, which the chain has; the seed is refreshed only when it cannot build the source any more (ADR-0250). The native-seed-chain is the *only* migration vehicle for self-hosting changes (ADR-0064).
_Avoid_: bootstrap binary (it is IR, not a binary), snapshot

**Kernel checker**:
The trusted core of the native **Proof tier** residue (ADR-0054): a small self-hosted checker that accepts or rejects proof *certificates* — the search may be untrusted and native, the check is the soundness floor (ADR-0046's honest-floor split: the search stays native, the check can be Artex). Today that is `cert.ax` (ADR-0164): every native PROVED/REFUTED in `ax verify` carries a certificate it checks, and a missing or rejected certificate fails the run; Lean 4 replays the same certificates as an outside judge. The older `proofck.ax` is a tracer that runs in a demo.
_Avoid_: prover (the kernel checks; search is elsewhere), verifier (overloaded with the ZK sense)

**Model-checking tier**:
Explicit-state checking of Artex state machines (ADR-0055, ADR-0164 step 3), shipped as the library `std::mc` (`lib/std/mc.ax`): a breadth-first search that reports HOLDS (exhausted), VIOLATED with a shortest trace, or BOUND (a cap hit, never a proof), plus a deadlock check and a fairness-free "eventually". Quint's simulator is the outside judge. No `spec` syntax and no fairness yet.
_Avoid_: verification (the pillar; this is one tier of it), TLA (inspiration, not the mechanism)

**Hackability ladder**:
The graded ladder of user extension power (ADR-0063), each rung sound-by-construction rather than by trust: notation (`read`-rewrites) → elaboration (`macro` rules re-checked by the fixed kernel) → **user constraint domains that participate in inference** (Rung 3, ADR-0065 — `units.ax` derives units through arithmetic and reports dimension mismatches as first-class errors, shipping a kernel-discharged soundness obligation) → up to quarantined metatheory (ADR-0066). The safety law: no rung can forge a judgment the kernel would not re-derive.
_Avoid_: macros (one rung, not the ladder), plugins

**Fiber**:
The concurrency Effect (ADR-0060): `spawn`/`join` are ordinary **Operation**s and the scheduler is an ordinary **Handler**, so there is *no async color* — a spawning function's concurrency requirement is just its **Effect row**. Shipped surface: the deterministic-eager, run-to-completion **nursery** — `with n = Crib { .. }` binds the nursery as a region-scoped **Capability**, `n.spawn`/`n.wait` are directed **Operation**s, and the whole scope compiles away (`examples/nursery.ax`, all tiers; it superseded the lone `fibers.ax` tracer). The full design — an interleaving scheduler with parked schedulers, `yield`, the `nursery` scope as a non-poppable Handler frame, **Interruption** unwinding — waits on first-class storable **Resumption**s (the multi-shot reification rung, ADR-0045).
_Avoid_: async/await (the coloring Artex refuses), thread (an implementation a scheduler Handler may or may not use)

**`ax fmt`**:
The zero-config formatter — a line-preserving, source-byte normalizer in the gofmt posture: zero options, shipped pre-1.0, `ax fmt [--check] <file|dir>` (ADR-0114).
_Avoid_: pretty-printer (v1 preserves lines), style option (there are none)

**Diagnostic code**:
The stable `error[AXnnnn]` code every diagnostic carries, with op-site positions and the machine stream `ax check --json` (ADR-0115) — the surface editors and the **LSP** consume.
_Avoid_: error number (informal)

**Error-format contract** (ADR-0148, the one renderer across check/run/edit):
`check`, an interp-tier runtime death, and a native-tier runtime death all emit position through the **same** renderer (`diag_render`) on the same source span — the human shape is `error: <msg>\n --> path:line:col` + a caret, byte-identical across all three surfaces. The **one documented delta**: `check` stamps the class code (`error[AXnnnn]:`, via `dg_coded`); runtime deaths print bare `error:` (unclassified — the AX-code stamp is check-only). The machine shape is `dg_json` — one JSON object per diagnostic (`{code,severity,message,file,line,col,help}`), **1-based line, 1-based BYTE col, line 0/col 0 = unpositioned**; the **LSP consumes this `check --json` stream, never the human render and never runtime stderr** (`lsp.ax` converts byte→UTF-16). `AX_DEATH_JSON=1` makes a positioned **interp** death emit the same `dg_json` shape (code `AX0000`); the native baked-string tier's JSON twin is deferred. Positioned today: the L0/L1 injected-death classes (arith/arrf/bufwit/arity/cap_dead, both tiers, user units); NOT yet positioned: the shared-runtime arith/arity deaths natively (DWARF-deferred, ADR-0148 L3).
_Avoid_: "runtime stderr is the LSP source" (it is not — the LSP reads `check --json`)

**LSP**:
`axc lsp` — the diagnostics-only v1 language server, child-per-check on change, publishing ADR-0115's codes and positions into editors (ADR-0123). Hover/go-to-def and the VS Code extension are later riders on this skeleton.
_Avoid_: IDE plugin (the server is editor-agnostic)

**GC**:
The conservative mark-sweep collector — **default-on wherever the interpreter runs** (the dynamic tier), opt-in (`AX_GC=1`) for pure AOT-native builds (ADR-0119); O(1) header back-pointers and an adaptive threshold (ADR-0121); itself written in Artex (`gc.ax`, ADR-0124).
_Avoid_: "the runtime frees nothing" (pre-0119 stance; now tier-dependent)

**Lib-unit pragma**:
`ax:lib-unit` in a unit's header comment marks a library unit whose real build path is the lib-mode pipeline (no entry point; externs resolve at link) — `check` mirrors the lib-mode gate so `rt.ax`/`gc.ax` check clean (artex-hzbn, ADR-0124 follow-up).
_Avoid_: attribute (it is a comment pragma, not surface syntax)

## Relationships

- A **Gradient** runs between two **Pole**s; a program occupies points along it.
- Two **Region**s at different points meet at a **Boundary**, where a **Cast** is inserted.
- A type carries a **Grade**; the grade lives in a **Quantale** that is also the **Defect** calculus.
- A **Grade** can carry a **Defect bound** and (under the verification thesis) a **Verification** obligation.
- The **Core** types values with **Index**es + refinements and stays decidable; obligations it can't discharge are **Promotion**-escalated to the **Proof tier**.
- A computation's type carries an **Effect row** of **Operation**s; **Operation**s are grouped into named **Effect**s for declaration, and an **Effect** is given meaning by a **Handler**, which may invoke the **Resumption**.
- A **Closure**, a **Capability**, and a **Resumption** are three faces of one *boxed, graded, scope-tagged* reified behavior: second-class and compiled-away by default, first-class by boxing, each carrying a multiplicity **Grade** and riding the one **Escape soundness** stack (ADR-0010/0015). A **Function reference** is the degenerate capture-free case — always first-class, never escaping, no machinery.
- A **Resumption** has a **Continuation multiplicity** (a **Grade**): one-shot by default, multi-shot opt-in. Declared as a ceiling on the **Operation**, it classifies that operation-label's kind in the **Effect row** (`0`=error, `1`=ordinary, `ω`=multi-shot); the error surface is the row filtered to multiplicity `0`.
- Installing a **Handler** with `with h = H { }` reifies the instance as a first-class **Capability** `h`; under the **Object-capability discipline** authority flows only through such (sealed, **Grade**d) **Capability** values. **Enriching category V** is precisely a static-identity **Capability** (ADR-0005/0009).
- A **Capability**'s **Escape soundness** rides the **Gradient**: the **Grade** selects the safety layer — static **scope-tag** at the typed **Pole**, a runtime trap at the **Cast** **Boundary** (ADR-0010) — the same *grade-as-selector* pattern used for effect lowering, V, multiplicity, and verification strength.
- The type system is enriched over **Enriching category V**; V is supplied as a first-class structure and resolved from the **Effect row** as a static-identity capability (a `with V {…}` region installs a **Handler** providing it). Many V coexist over the same types.

## Example dialogue

> **Dev:** "If I pass a `Tensor` from an untyped **Region** into a typed one, who guarantees the **Defect bound**?"
> **Designer:** "Nobody, until it crosses the **Boundary** — there a **Cast** checks it. Inside the typed **Region** the **Grade** carries the bound and it's an invariant; outside, it's just a value. The **Cast** is where the two guarantees are reconciled."
> **Dev:** "And if SMT can't discharge that bound?"
> **Designer:** "Then it's a **Verification** obligation that has to climb the **Gradient** — same idea as a value climbing from dynamic to typed, one notch further."

> **Glossary horizon.** Core-language entries are settled through roughly ADR-0044; the
> "substrate & toolchain" section folds in post-0044 vocabulary whose mechanism has SHIPPED
> — the **systems layer** (0050/0053), the **Unit**/**unit root** (0064 Rung 1), the
> **Seed**/**Fixpoint** chain (0036/0064), the **kernel checker** (0054), the
> **model-checking tier** (0055), the **hackability ladder** (0063/0065), and the **Fiber**
> surface (0060, the run-to-completion nursery) — plus the shipped 0114–0124 wave: loops and rebindable
> locals (0116/0120), the **Pipe** (0118), the **Stdlib** (0117), `ax fmt` (0114),
> **Diagnostic code**s (0115), the **LSP** (0123), tier-scoped **GC** (0119/0121), and the
> **lib-unit pragma** (0124). Still ADR-only until their mechanism ships:
> **gospel-style specs** (0056), the **NL→code gradient** (0057), the interleaving nursery +
> Interruption design (0060), owned-memory's safe layer (0053), and the **substrate
> endgame** (0068, a direction not a mechanism). Fold each in as it crystallises.

## Flagged ambiguities

- "tier" / "level" / "mode" were all being used for points on the continuum — canonical: the continuum is a **Gradient**, its endpoints are **Pole**s. Reserve "tier" for informal talk about verification strength only.
- "defect" vs "error" — **Defect** is the specific coherence-ε quantity, not a runtime error or an ML loss; keep them distinct.
- core-type-system naming — RESOLVED: the decidable bottom is the **Core** (indexed + refinement); full dependency is the **Proof tier** reached by **Promotion** (native since epic `artex-s7c`), not part of the Core. See ADR-0001.
- **Cast** vs **Promotion** — a **Cast** mediates *values* at a **Boundary** between gradient points; **Promotion** escalates a *proof obligation* from the Core to the Proof tier. Different mechanisms; don't conflate.
- **V-parameterization (functors vs typeclasses) — RESOLVED:** first-class structures + scoped implicit resolution drawn from the **Effect row**, *not* global-coherence typeclasses (which would forbid coexisting per-hardware cost quantales over one type). The implicit surface desugars into explicit functor application; `using V; …` is always reachable. See ADR-0005.
- **"defect" collision (Effect-TS) — RESOLVED:** Effect-TS/ZIO use "defect"/"Die" for an *unrecoverable* error; Artex's **Defect** is the coherence-ε quantity. Artex names the unrecoverable notion **Panic** (ADR-0004), keeping `Defect` for the coherence quantity. Artex's error taxonomy: **Failure** (recoverable, in row) / **Panic** (unrecoverable, out of row) / **Interruption** (concurrency).
- **"capability" sense — RESOLVED (ADR-0008/0009):** earlier docs used "capability" loosely for *a mult-1 effect required from context*. Reserve **Capability** for the *reified first-class handle to a Handler instance* (the object-capability token). The "required from context" notion is just the **Effect row** demanding an **Operation** — no separate marker on the row. ADR-0005's "static-identity capability" (V) is literally a **Capability** in this precise sense.
- **effect vs operation labels — RESOLVED (ADR-0008):** the **Effect row** is labelled by **Operation**s, not **Effect**s, so every label has a single **Continuation multiplicity**; **Effect**s remain the unit of *declaration* and *handling*, and row aliases recover terse names.
- **"first-class function" — RESOLVED (ADR-0015):** split into **Function reference** (names a top-level `fn`, captures nothing, always first-class and free) and **Closure** (captures locals; second-class-by-default, first-class-by-box, unified with **Capability**/**Resumption** under the **Escape soundness** stack). Unqualified "first-class function" is ambiguous — say which.
