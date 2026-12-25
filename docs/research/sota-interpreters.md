# Interpreters, JITs and tiered execution, 2020 to 2026: what this implementation can use

Date: 2026-12-25. Read against the worktree at `5a14e19`. Nothing was built or run for this report.
Repository numbers come from the ADRs and design notes cited; outside numbers come from the linked source.

Three labels are used. **[read]**: I read the passage in the primary source. **[secondary]**: I saw only a
search excerpt or someone else's citation. **[estimate]**: my own arithmetic, not a measurement.

## 1. Conclusions

1. The interpreter's cost is mostly not dispatch. It is environment copying, string-keyed lookup and
   allocation. The literature on `musttail`, computed goto and threaded dispatch addresses a cost of a few
   nanoseconds; the last measurement here is about 16,000 ns per loop iteration.
2. The one change that improves speed and also removes the obstacle ADR-0166 names is a
   closure-generating evaluator whose values are the native tagged words. Native closures already exist, hold a
   raw code pointer and captured slots, and can be stored in lists. No computed goto is needed.
3. The JIT design (compile with clang, load, call) is sound for this project. Its weak points are at the edges:
   it blocks while clang runs, publishes objects non-atomically, compiles the whole unit, and depends on
   `-O2` for correctness of deep tail calls.
4. Do not build copy-and-patch, meta-tracing, or a Truffle- or weval-style partial evaluator now. A compiler for
   this language already exists, which is the thing those techniques are used to avoid writing.
5. Do not tune the bytecode VM. Keep it as a third opinion in the tier fuzzer.

## 2. What the code does today

### 2.1 Where the time goes

`eval` (`eval.ax:49`) walks the `AE` enum. The costs visible in the source:

| Cost | Where |
|---|---|
| Every `let` copies the whole environment dict | `eval_seq_let`: `insert(dict_copy(env), x, vt)`; same in `eval_tce` |
| `dict_copy` makes 3 allocations, and rebuilds a hash index above 8 names | `rt.ax` `ax_dict_copy` |
| Every variable read does two string-keyed lookups (`has`, then `get`) | `AVar` arm |
| Every match arm that is not ruled out by its tag copies the environment | `try_arm`, `tce_arm` |
| Every call builds an argument list, a new dict, and inserts each parameter by name | `eval_call`, `seed_call`, `bind_params` |
| Every callee name is classified through a dict on each call | `bi_class_of` |
| Every integer result is a new `AVInt` cell | the `AV` enum |
| Finding the node kind is a linear chain of up to 27 arms, each a call that compares arity, name length and bytes | native `ll_arms` calling `ax_is_variant_r` (`rt.ax:1531`) |

The last row applies to all native code, including the compiler. `ACall` is the 17th arm of `eval`.

ADR-0119 measured a 1M-iteration interpreted loop at 50.6 GB without the collector, which is about 50 KB
allocated **per iteration**, and 2 min 31 s with the collector at its default threshold. Those figures predate
later reductions (ADR-0188, the constant string cells of ADR-0169), so the current value must be remeasured.
The 16 microsecond figure (`docs/design/optimization-frontier-options.md` section 0.2) is from 2026-08-30 and is
the no-JIT time; ADR-0150 later records 13.81 s for the same 1M loop. Native is about 3.2 ns per iteration.

### 2.2 What the host language offers

Question asked: are closures cheap natively, given no computed goto and no guaranteed tail call?

- **Calling a closure** (`ll_callclosure`, `llvm.ax:1440`): one runtime call to fetch the code pointer
  (`ax_closure_fn`), one to check arity (`ax_closure_chk`), then an indirect call.
- **Entering a closure** (`ll_clos_caps`, `llvm.ax:1014`): one `ax_closure_cap` runtime call per captured
  variable, all of them, whether or not the path uses them. The runtime is a separate object linked without LTO,
  so these are real calls. A node that captures 3 things costs about 6 calls. **[estimate]** 5 to 20 ns.
- **Creating a closure**: two allocations (`ax_make_closure`) plus one store call per capture. This happens once
  per syntax node, at preparation time.
- **Tables of functions exist.** A list can hold closures: `let f = get(ops, i)  f(x)`. `set` replaces an entry.
  `call3` and `call6` call raw addresses.
- **Mutable frames exist.** `get` and `set` on a list are bounds-checked array operations.
- **Tail calls** are whatever `clang -O2` does. The emitter writes no `musttail` (ADR-0150 says so, and
  `jit.ax` calls `-O2` load-bearing for that reason).

So closures are not cheap in absolute terms. They are very cheap next to the table in 2.1. If they become the hot
path, reading the code pointer and captures with inline loads instead of runtime calls is a small emitter change.

The missing tail call is a limit of our emitter, not of LLVM. `musttail` is guaranteed for the default calling
convention when the caller and callee prototypes match and the call immediately precedes `ret`; `tailcc` drops
the prototype condition ([LangRef](https://llvm.org/docs/LangRef.html) **[read]**). A self tail call always
matches its own prototype.

### 2.3 Issues noticed while reading (not verified by running)

- `jit_build` (`jit.ax`) has clang write directly to the final cache path, and `jit_open` treats a successful
  `dlopen` as a hit. Two processes sharing `AX_JIT_DIR` can race on a half-written object. The runtime-object
  cache already uses temp-then-`mv`; this one does not.
- The JIT cache key is a 40-bit polynomial hash of the source. The comment says a collision costs only "a stale
  .so name", but the object found under a colliding name would be loaded. The compiler version is not in the key
  either (the comment admits this), so a persistent cache can serve code from an older emitter.
- Open bug `artex-bxnr.12` reports a wrong answer and a crash for multi-slot loops when the JIT runs inside the
  interpreted interpreter. That should be understood before the JIT is on by default.

## 3. The techniques

### 3.1 Closure generation

**What it is.** Walk the tree once and return a function for each node, with names resolved to slots, builtins
resolved to functions, and constants captured. Execution calls the functions. Feeley and Lapalme described it in
1987 ([DOI](https://doi.org/10.1016/0096-0551(87)90012-9) **[secondary]**: both PDF mirrors failed, only the
abstract was available, and it claims only that results compare favorably with interpretation).

**Evidence.** It varies with how bad the starting point was:

| Source | Result |
|---|---|
| [Vitess SQL engine, Go](https://planetscale.com/blog/faster-interpreters-in-go-catching-up-with-cpp) **[read]** | closure VM 48.6% less time (geomean) than an already typed AST evaluator; up to 20x over the original AST evaluator, which allocated per operation; new version does almost no allocation |
| [Cloudflare filter engine, Rust](https://blog.cloudflare.com/building-fast-interpreters-in-rust/) **[read]** | 10 to 15% over an AST walker that was already tight |
| [vm-perf, Rust](https://github.com/zesterer/vm-perf) **[read]**, toy benchmark, says so itself | AST walker 243 us, closures 80 us, closures with continuations 38.5 us, naive bytecode 133 us, plain native 17 us |
| [A threaded Racket interpreter](https://lambdaland.org/posts/2024-09-27_threaded_interpreter/) **[read]** | 43.3 s to 17.6 s; a compiler for the same program took 0.5 s |

This implementation resembles the original Vitess evaluator, not Cloudflare's.

**Mapping.** `eval` becomes `prep(e, scope) -> closure`. `scope` maps names to slot numbers at preparation, so
`AVar` becomes `fn(fr) => get(fr, k)` and `eval_seq_let` becomes a `set` on the frame. `bi_class_of`, `is_lam`,
`gather_run`, `named_fix`, `ae_span2` and `is_tail_resume` run once per node instead of once per evaluation.

**Tail calls without a guarantee.** wasm3 faces the same problem: it does not trust deep chains, so
[loops return to a loop operation](https://github.com/wasm3/wasm3/blob/main/docs/Interpreter.md) **[read]**. The
equivalent here: a node in tail position that calls its own function writes the new arguments into the frame and
returns a private marker; the function wrapper loops while it sees the marker. The wrapper is a direct self
tail call, the case the native tier already handles. If the preparation pass tracks tail position properly, this should
also fix `artex-flc` (self tail calls in a match arm overflow the interpreter's stack).

### 3.2 AST against bytecode

- [Larose et al., OOPSLA 2023](https://stefan-marr.de/downloads/oopsla23-larose-et-al-ast-vs-bytecode-interpreters-in-the-age-of-meta-compilation.pdf)
  **[read]**: on RPython and GraalVM, with the JIT off, the AST interpreters were equal or faster (median slowdown
  against Java 3.16x AST and 3.51x bytecode on RPython; 3.07x and 4.96x on GraalVM). Bytecode used 2.3 to 2.9
  times less memory before execution.
- Their ablation matters more. Removing inlined control structures cost 3.74x on the GraalVM AST interpreter.
  Removing inline caching cost 1.45x to 3.13x, depending on the system. Supernodes gave less.
- [The follow-up in Rust, without meta-compilation](https://www.jot.fm/issues/issue_2026_01/a15.pdf) **[read]**:
  bytecode 1.75x and AST 1.99x on the same scale, with CPython 3.10 at 1.84x (figures from the
  [2025 workshop version](https://kar.kent.ac.uk/110374/1/main.pdf)). The authors conclude the optimizations matter
  more than the representation, and name closures as an untried, cheap improvement for their AST interpreter.

**Mapping.** This is direct evidence against moving investment from the tree to `vm.ax`. As written the VM is not a
fast design: it compares opcode names as strings (`if tag == "PushInt"`), keeps `sp`, `fp` and `fuel` in a dict,
and allocates a list per frame. It also has different effect semantics: it truly captures continuations, while
`eval` and native code re-run the body prefix. ADR-0157 records that the re-run is observable. Its value is as an
independent comparison (ADR-0183) and as a model for ADR-0087.

### 3.3 Tail-call threading and dispatch

- CPython 3.14's documentation now claims
  [3 to 5% geometric mean over Clang 19 without it](https://docs.python.org/3.14/whatsnew/3.14.html) **[read]**.
- [Nelson Elhage's correction](https://blog.nelhage.com/post/cpython-tail-call/) **[read]**: the first claim was 10
  to 15%; most of that was an LLVM 19 regression that merged the dispatch jumps. Against clang 18 the gain was
  1.03x on one Intel machine and 1.00x on an M1. Duplicating dispatch by itself was worth about 2%.
- MSVC builds of 3.15 report [15 to 20% over the switch interpreter](https://docs.python.org/3/whatsnew/3.15.html)
  **[read]**, so the gain depends on what the compiler did before.
- [Rohou et al., CGO 2015](https://inria.hal.science/hal-01100647v1) **[secondary]**: mispredictions fell from 12
  to 20 per 1,000 instructions on Nehalem to 0.5 to 2 on Haswell, so dispatch prediction is no longer the main worry.
- wasm3 was
  [the fastest of the interpreters Titzer measured](https://arxiv.org/pdf/2205.01183) **[read]**, about 10x slower
  than V8's optimizing compiler. He credits threading and also its bytecode-level optimizations.
- `preserve_none` matters when a handler carries many registers. It exists for x86-64, AArch64 and LoongArch only.

**Mapping.** A few percent of dispatch is irrelevant at 16 microseconds. `musttail` is still useful here for a
different reason, correctness without `-O2` (proposal 3).

### 3.4 Registers, superinstructions, inline caches

- [Shi et al.](https://www.complang.tuwien.ac.at/andi/tuonly/SkriptVMShowdown.pdf) **[read]**: a register VM
  executes 46% fewer instructions for 26% larger code; 1.48x with switch dispatch and 1.15x with inline threading.
  Slot-resolved closures get this benefit already: operands are captured, not pushed.
- Superinstructions correspond to closures specialized by operand shape: `x + constant`, `x < y`, `get(xs, i)`.
  Add a few after profiling, not at first.
- Inline caches: calls here are by name to a function table that does not change after elaboration, so the target
  can be resolved once at preparation. No cache, guard or invalidation is needed. Struct field reads
  (`struct_field_idx`, which searches by name) can use a one-entry cache per site keyed on the constructor name.

### 3.5 Copy-and-patch and its descendants

- [Xu and Kjolstad, 2021](https://arxiv.org/abs/2011.13127) **[read]**: compile time two orders of magnitude below
  LLVM `-O0`, code 14% faster than `-O0`.
- [Deegen](https://arxiv.org/pdf/2411.11469) **[read]**: a generated Lua interpreter 179% faster than PUC Lua and
  31% faster than LuaJIT's interpreter; its baseline JIT 360% faster than PUC Lua. The input is C++ bytecode semantics
  and the generator works on LLVM IR.
- CPython 3.15's JIT: [7 to 8% on x86-64 Linux, 11 to 12% on AArch64 macOS](https://docs.python.org/3/whatsnew/3.15.html)
  **[read]**. [PEP 836](https://peps.python.org/pep-0836/), the plan to make it supported, is marked Withdrawn on
  2026-10-19 **[read]**. Two blog posts say the JIT is leaving the main branch **[secondary]**.
- [TPDE](https://arxiv.org/pdf/2505.22610) **[read]**: compiles LLVM IR 8 to 24x faster than LLVM `-O0` with similar
  run-time speed. It measures copy-and-patch from LLVM IR as 18.6x faster than `-O0` to compile, but its code
  2.38x slower.

**Mapping.** Copy-and-patch needs executable memory, a relocation reader and per-platform stencils. The
runtime has no `mmap` or `mprotect` primitive. TPDE fits better because the emitter already produces LLVM IR, but
it is an external C++ dependency, which ADR-0068 makes an owner question. Neither is worth it while one clang run
costs about 0.1 s for small units and can happen in the background.

### 3.6 Partial evaluation of interpreters

- [weval](https://arxiv.org/pdf/2411.10559) **[read]**: specializing the interpreter on its bytecode gave 2.17x on
  SpiderMonkey over its interpreter with inline caches, and 1.84x on PUC Lua for three hours' work. The Lua change
  was +173/-57 lines. Transform speed was under 1,000 lines of JavaScript per CPU second. The tool is 5,000 lines
  of Rust over WebAssembly.
- Truffle: [the original paper](https://chrisseaton.com/truffleruby/pldi17-truffle/pldi17-truffle.pdf) **[read]**
  reports warmup times an order of magnitude longer (the surrounding two-column text was garbled in extraction, so
  check the exact comparison before quoting). Deegen's authors cite Marr et al. for
  Truffle's Python and Ruby interpreters running about 10x slower than CPython and CRuby.
- [PyPy's retrospective](https://pypy.org/posts/2025/01/musings-tracing.html) **[read]**: three or four
  partial-evaluation prototypes disappointed before they chose tracing. Tracing has performance cliffs, and
  interpreters are a poor workload for it.
- [Collapsing Towers of Interpreters](https://www.cs.purdue.edu/homes/rompf/papers/amin-popl18.pdf) **[read]**: one
  evaluator, polymorphic over whether it runs code or generates it, removes any number of interpreter levels.

**Mapping.** The first Futamura projection turns an interpreter into a compiler. `llvm.ax` is already one, and
specializing today's `eval` would leave the dict operations in the output, because they depend on run-time data.
The transferable idea is Amin and Rompf's: after proposal 1, the preparation pass is a fold over the syntax whose
results are closures. The same fold could produce typed-core blocks (ADR-0178) instead. That would put the choice
"checked, guarded or raw" in one place for two tiers. It is a direction, not a proposal.

### 3.7 Basic block versioning

- [Lazy BBV](https://arxiv.org/pdf/1411.0352) **[read]**: 71% of type tests removed, speedups up to 50%.
- [Static BBV, ECOOP 2024](https://drops.dagstuhl.de/entities/document/10.4230/LIPIcs.ECOOP.2024.28) **[read]**: ahead of
  time, in two Scheme compilers, with at most two versions per block: 54% and 62% of tests removed, about 10% faster.

**Mapping.** This is for `llvm.ax`, not the interpreter. ADR-0156 emits a fixnum guard for each operation on
unknown operands; versioning would test once and reuse the fact. It needs a block-level representation, which is what
ADR-0178 proposes. Revisit when the core covers loops.

### 3.8 Value representation

- [Float Self-Tagging, OOPSLA 2025](https://arxiv.org/pdf/2411.16544v3) **[read]**: keeps ordinary tagged pointers and
  encodes most floats without allocation. On programs without floats, NaN-boxing was 0 to 6% slower than NuN-boxing
  in Bigloo, and self-tagging was within 4% of it. On float programs NaN-boxing was faster in Bigloo.

**Mapping.** Keep fixnum tagging. NaN-boxing would lose integer range and touch every tier. Self-tagging is the
candidate if boxed floats on the dynamic tier become the bottleneck. The change that matters now is not a new encoding but
**one** encoding: the interpreter's `AV` cells wrapped around native words are the cost.

### 3.9 Definitional interpreters and normalization by evaluation

- [Ager et al., 2003](https://dl.acm.org/doi/10.1145/888251.888254) **[secondary]**: closure conversion, CPS and
  defunctionalization turn an evaluator into an abstract machine and back. So `eval`, the closure version and an
  explicit-stack machine can be related by known transformations rather than written independently.
- Normalization by evaluation evaluates open terms by using host closures for functions. In
  [Kovacs's benchmarks](https://github.com/AndrasKovacs/normalization-bench) **[read]**, normalizing a 5M unary
  number took 101 ms with compiled closures, 167 ms with a careful AST interpreter and 4,309 ms with Coq's
  `vm_compute`. The machine is old and the Coq figures are single runs.

**Mapping.** NbE does not run programs with effects, so it is not a fifth tier. It is the right algorithm if types
begin to contain computation (ADR-0129), and proposal 1 is most of its evaluator. Keep `eval` as the
definition of the language's behavior and test the faster tier against it.

### 3.10 Effects

[Tracing JIT for effect handlers, OOPSLA 2025](https://pl.cs.uni-tuebingen.de/publications/gaissert2025tracing.pdf)
**[read]**: tracing removes most handler cost when a continuation is used at most once in the same loop. For
multi-shot use the results are mixed and hard to predict, because code is duplicated per path. That supports the
present division: compile tail-resumptive and abort handlers, and keep a general mechanism for the rest.

### 3.11 Snapshots

[GraalVM Native Image](http://www.christianwimmer.at/Publications/Wimmer19a/Wimmer19a.pdf) **[read]** runs
initialization at build time and stores the heap, with startup up to two orders of magnitude faster than HotSpot. An embedded program here parses and elaborates its source at each start (`run_program_exit_at`). A snapshot of
the elaborated table would remove that, but ADR-0150 puts the whole front cost at 0.2 s or less. Not worth
doing before the interpreter is faster.

### 3.12 Gradual typing cost

- [Transient checks in Python](https://arxiv.org/pdf/1902.07808) **[read]**: up to 6x slowdown on CPython; about zero
  on PyPy after removing redundant checks by inference.
- [Static Python at Instagram](https://arxiv.org/pdf/2206.13831) **[read]**: 3.7% more requests per second in
  production, using a mix of shallow and full checks; a method JIT removes the cost of the shallow ones.

**Mapping.** `@cast:` (ADR-0159) is the shallow kind. In the closure tier a cast whose target type is known can be one
specialized closure per site. Containers must stay shared across the boundary, because copying breaks `push`
aliasing; proposal 1 preserves this.

## 4. Proposals, ranked

### 1. A closure-generating evaluator over native values

**Change.** New module `prep.ax`: `prep(e, scope)` returns a native closure from a frame (a list of slots) to a
native tagged word. Integers are fixnums, lists are native lists, enum values are native enum cells, and an interpreted
function is a native closure cell of its real arity. `eval` stays as the reference.

**Why it is not micro-optimization.** ADR-0166 closes its section on per-function fallback by naming "the interpreter
operating on native tagged values directly (one representation)" as the clean path. This is that. Speed is the second benefit.

**Expected speedup [estimate].** A 5-node loop body becomes roughly 10 to 15 closure calls of 5 to 20 ns, so 100 to
400 ns per iteration against 14,000 to 16,000: about 40 to 150x. The result would remain some 30 to 100x slower than
native. Treat 20x as the pass mark.

**Effort.** Large. The demo is small; full coverage of effects, regions and deaths is most of the work.

**Risks and how each is handled.**

- *Multi-shot replay.* `resume_ms` re-runs the body in a snapshot environment. With mutable frames, copy the frame when
  a handler is installed and give each replay its own copy. Lambdas copy captured slots when created, as native
  code does. The re-run of earlier side effects is kept, not fixed.
- *Signals.* `$abort` and `$mcap` remain special values checked at each position. For a fixnum the check is one bit
  test. `eval_args` must still stop at the first signal.
- *Death messages.* Call the same positioned runtime functions native code calls, with the position captured
  per node. One difference must be handled: a native death ends the process, while the interpreter unwinds and
  `ax test` continues with the next test.
- *Tier agreement.* Add it as another column in `ax-tier-fuzz.sh`, compared with `eval` on messages and positions
  as well as values.
- *The interpreted interpreter.* Code that reads cell layouts directly does not work when `prep.ax` is itself
  interpreted. Use value-level builtins, or keep the tower on `eval`. The runtime also needs a way to build and
  inspect a constructor whose name is known only at run time.

**Smallest demo.** One file covering integers, `let`, `if`, comparison, self tail call, `push`, `get`, `len` and
unit calls. It must (a) run the 1M loop at least 20x faster than `eval`, (b) use memory that does not grow with
`let` depth, and (c) pass a list to a function compiled by `jit_compile`, have that function `push` to it, and see the
change on the interpreted side. Part (c) is what ADR-0166 says is impossible today.

**Owner ruling: yes.** It appears to contradict "the JIT is the answer to interp speed, not interp
micro-optimization" (ADR-0150). The question to put: *may the interpreter be replaced by one that shares the native
value representation, given that this unblocks per-function fallback?*

### 2. A JIT that does not block, with entry at loop iterations

**Change.** (a) Start clang in the background and keep interpreting. (b) Write to a temporary name and `mv`.
(c) Put a compiler build id and a stronger hash in the key. (d) In `eval_tce`, at the self-call where parameters are
rebound, check whether native code has arrived and, if so, call it with the current state. That is on-stack
replacement for free: a hoisted loop's whole state is its parameters at that point. (e) Emit only the call-graph
closure of the hot set instead of the whole unit.

**Evidence.** ADR-0150: the 1M loop went from 13.81 s to 0.103 s cold, nearly all of it clang. Systems with several
tiers separate compile latency from execution for this reason
([Titzer, baseline compilers](https://arxiv.org/pdf/2305.13241) **[read, abstract]**).

**Expected effect.** No change to peak speed. The pause becomes zero, short programs never pay it, and
default-on (step J(b) of ADR-0150) becomes easier to justify. Part (e) matters for large units, where emission and `-O2` take seconds.

**Effort.** Small for (b) and (c), medium for the rest.

**Risks.** The iteration at which code switches is not deterministic. Results must be identical at
any switch point, so tests need a mode that forces the switch at iteration N. The check itself must be cheap (powers of two).
A process that exits early leaves a compiler running. `artex-bxnr.12` comes first. The JIT covers only functions without
effects, so handlers are not at risk.

**Smallest demo.** A loop with a two-part state, switched at iterations 1, 2, 1,000 and never, printing the same
result each time; and a run where a 20 ms program finishes without waiting for clang.

**Owner ruling: only for default-on**, which ADR-0150 already lists as a later step.

### 3. Emit self tail calls as loops

**Change.** In `llvm.ax`, when a function calls itself in tail position, store the arguments to the parameter slots
and branch to a header block. Parameters already live in slots and body slots are already collected at entry
(`ll_body_slots`). `musttail` is the alternative and fits the same place, but a branch also works on targets
without tail-call support.

**Why.** Deep loops are correct today only because `clang -O2` removes the calls; ADR-0150 records a crash at `-O0`.
With explicit loops, `-O0` builds, a fast first JIT compile, and later a backend such as TPDE become legal choices.

**Expected speedup.** None at `-O2`. It permits faster compiles at lower levels; the gain is unmeasured.

**Effort.** Medium. The emitter needs to know tail position through `if`, `match` and `let`.

**Risks.** All emitted code changes, so it needs a reseed and the fixpoint run. A slot captured by a closure must be a
copy (it is: captures are stored by value). Calls under a replay or abort frame check for a signal after the call,
so they are not in tail position and must be left alone.

**Smallest demo.** One 10M-iteration function at `-O0` that crashes today and passes after.

**Owner ruling: no**, unless a new backend dependency follows.

### 4. Switch on constructors instead of testing them in order

**Change.** In `ll_arms`, for a match whose arms are distinct constructors without guards, load the arity and name
length once, `switch` on them, and compare bytes only within a group. The cell layout does not change. A later
step could store a name hash in the cell.

**Evidence.** Internal only: the comment at `ll_vname` records that this chain once made about half of the
interpreter's per-step allocations. The allocations are gone and the linear calls remain. In `AE` many tags share
arity 2 and length 3 or 4, so grouping needs one more discriminating byte.

**Expected speedup.** Unmeasured. It affects every enum match in native code, including the compiler and `eval`. It
is ranked fourth because nobody has profiled it.

**Effort.** Small to medium.

**Risks.** Arm order and the no-match death must stay exactly as they are; legacy matches run their last arm
unconditionally. Nested patterns fall through to later arms on failure.

**Smallest demo.** Following the project's own practice, edit the emitted IR of `eval` by hand, then time the 1M
loop and one self-emit. Stop if neither improves by 3%.

**Owner ruling: no.**

### 5. Per-function fallback through closure cells

**Change.** After proposal 1, a function the emitter cannot lower becomes a native closure cell made by `prep`. Native
callers reach it through a stub; interpreted callers reach native functions directly. Begin with the closed case
ADR-0166 describes: the handler, its body and everything reachable from the body run on one tier.

**Expected speedup.** For a program with one unsupported handler, everything outside that region runs natively
instead of 1,000 to 2,000 times slower (ADR-0166's figures).

**Effort.** Large, and it depends on proposal 1.

**Risks.** The highest here. A perform must not cross a native frame that does not know the protocol, and a replay
must not re-run native code that changed something. The closed-region rule avoids both and must be enforced by the
emitter, with refusal as the default.

**Smallest demo.** One program with a native hot loop and one handler that resumes inside a `while` (a shape that
falls back today): same output as `eval`, with the loop at native speed.

**Owner ruling: yes.** ADR-0166 says it needs its own ADR.

**Order.** 2(b) and 2(c) now, as fixes. Then the demo of 1, because its result decides 5. Proposals 3 and 4 are independent.

## 5. Not recommended

| Idea | Reason |
|---|---|
| Faster bytecode VM | Section 3.2: representation is not the lever, and its effect semantics differ |
| Copy-and-patch backend | Needs new OS primitives and per-platform stencils to save about 0.1 s that can be hidden |
| weval or Truffle style specialization | A compiler already exists; the current `eval` would specialize badly |
| Meta-tracing | A large runtime, with cliffs, and mixed results on multi-shot handlers |
| NaN-boxing | Costs integer range and touches every tier |
| `preserve_none` handlers | A gain of a few percent on a cost that is not the bottleneck |

## 6. Limits of this report

- The interpreter was not profiled. Section 2.1 is from reading the source and old measurements. A profile of the
  1M loop should come before proposal 1 is approved.
- Closure costs in 2.2 are estimates. Whether clang turns the emitted closure calls into jumps was not checked;
  proposal 1 does not rely on it.
- Issues in 2.3 are from reading, not reproduction.
- Vendor and blog benchmarks (Vitess, Cloudflare, vm-perf, wasm3) are the authors' own. wasm3's own documentation
  says its figures date from 2019 and 2020.
