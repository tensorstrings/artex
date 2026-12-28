# Architecture: one compiler, reborn from its seed

This repo contains **one compiler for Artex** — the self-hosted compiler, written in Artex.
The Rust stage-0 host that bootstrapped it is **deleted** (ADR-0068 realized via ADR-0098/0099;
epic `artex-3p7v` retired the last cluster). This document explains the current shape, the
build loop, and where the history lives. For the *language* vocabulary (gradient, grades,
effects, verification) see [`CONTEXT.md`](CONTEXT.md); this file is about the *implementation*.

## 1. The self-hosted Artex compiler (`compiler/selfhost/*.ax`)

One unit split into modules (`artex-9iz.2`), wired by `use`, sharing one flat namespace:

| file | role |
|------|------|
| `lexer.ax` | source → token list (ADR-0025) |
| `ast.ax` | the AST as recursive enums + token helpers (ADR-0013) |
| `listops.ax` | the shared list kernels — `has_elem`/`elem_index`/`join_sep`/`join_nl`, written once for every module (`artex-vglz.6`; not `std/list` — the stdlib stays out of the fixpoint) |
| `shadow.ax` | scope for the checker: gives a local that shares a top-level fn's name a name of its own, so the type, effect and grade walks never confuse them |
| `parse.ax` | recursive-descent parser for real Artex block syntax (ADR-0026) |
| `macro.ax` | macros: replaces their calls in the resolved source, before every check, with a map back to the user's text (ADR-0244) |
| `comptime.ax` | constants that call a `pure fn`: runs them with `prep.ax` under a step limit and puts the literal in the source (ADR-0244) |
| `prep.ax` | the interpreter: prepares a program into native closures over native values, and refuses what it does not cover (ADR-0198) |
| `eval.ax` | tree-walk evaluator + builtins: the reference, and the fallback for what `prep.ax` refuses (only programs that do not check) |
| `emit.ax` | the bytecode emitter (ADR-0031) |
| `llvm.ax` | the native backend — emits textual LLVM IR (ADR-0034) + the `axc` CLI drivers |
| `vm.ax` | the bytecode VM, **itself written in Artex** (`artex-bj6.12`) |
| `typeck.ax` | the typechecker (`tc_ok`/`tc_err`) — on the compile path |
| `grade.ax` | grade/quantale checks (`gd_ok`/`gd_err`) |
| `verify.ax` | VC *generation* in Artex (ADR-0039) |
| `lia.ax` | the native solver, Z3-free: Fourier–Motzkin over linear arithmetic, plus the `/`, `%` and product lowering, function-term reduction and the bounded counterexample search (`artex-6eq`, ADR-0162, ADR-0161) |
| `smt.ax` | the Z3 *subprocess* driver — VC IR → SMT-LIB v2, verdict parsing (ADR-0099 step 3); Z3 is the oracle, asked only about what `lia.ax` leaves undecided (ADR-0162) |
| `cert.ax` | the certificate checker: every native PROVED/REFUTED in `ax verify` is re-checked here, and a rejected certificate fails the run (ADR-0164); `certio.ax` exports certificates (`--cert`, `--lean`) |
| `jit.ax` | the native adaptive JIT tier — the compiler IS the JIT (ADR-0100, `AX_JIT`; with our own backend, ADR-0212) |
| `acir.ax` | refinement → ACX-IR circuit lowering + the GF(p) flatten/range gadgets (ADR-0101 era) |
| `artex.ax` | the entry: `use` list, self-hosted module resolution, drivers, `main` |
| `rt.ax` | **the value model in Artex** (ADR-0050, `artex-9j2`) — emitted as `rt.ll`, linked into every binary |
| `gc.ax` | **the collector in Artex** (ADR-0067/0124) — emitted as `gc.ll` (interposed allocator + conservative scan), linked into GC-tier binaries |

**The native proving stack** (epic `artex-3p7v` — a from-scratch ZK stack, no Rust prover):
`field.ax` (BabyBear), `poseidon.ax` (t=16 sponge, ADR-0101), `merkle.ax` (digest trees),
`transcript.ax` (frame-tagged duplex Fiat-Shamir), `ntt.ax`, `fri.ax`/`fri_prover.ax` (the
low-degree test + succinct proofs), `air.ax`/`air_stark.ax`/`stark.ax` (the square-chain
STARK), `mtrace.ax` (row-major multi-column commitments), `cstark.ax` (the **general circuit
STARK**: any ACX-IR constraint set proves natively; boundary-quotient encoding).

The earlier rungs (`lang.ax`, `tc.ax`, `fmt.ax`, `parser.ax`, `bc_abi.ax`) are standalone
self-hosting demos kept as history — see `compiler/selfhost/README.md` for the taxonomy.

## 2. The build loop — no Rust, no cargo

The compiler is **reborn from a checked-in seed** every build (ADR-0068/0098):

```bash
scripts/rebuild-native.sh     # lli runs compiler/seed/axc.ll.gz → axc_seed → gen1 → gen2 == gen3
scripts/ax <cmd> <f.ax>       # check|build|run|emit|verify|test|doc|spec|fmt|repl|lsp — all native axc
scripts/ax-test.sh            # every .ax test unit (native tier, ADR-0097/0102) + the examples sweep
scripts/build-demos.sh        # every demo unit builds + runs natively
```

The seed, run once by LLVM's `lli`, makes itself the program `axc_seed`, which re-emits the compiler from current source (gen1); gen1
re-emits it (gen2); gen2 re-emits *itself* (gen3) and must equal gen2 **byte-for-byte** — the
self-compile fixpoint (ADR-0033), CI-gated (`.github/workflows/ci.yml`).
Run the gate after any change to `compiler/selfhost/*.ax` or codegen, and apply the
**re-bless rule**: `scripts/rebuild-native.sh --refresh-seed`, then
re-run `rebuild-native.sh`. `ax test` compiles each test unit and runs it natively; units
whose effect shape the native tier can't lower fall back to the interpreter (ADR-0102), and a
unit the checker rejects does not run (ADR-0187).

## 3. Where the Rust host went

The stage-0 host (lexer/parser/typeck/grade/JIT/bytecode-VM/prover driver in `compiler/src`)
birthed the self-hosted compiler, then retired piecewise, each duty replaced before deletion:

- the **front end + CLI** at the ilt3 dialect flip (ADR-0098) — native `axc` took the whole
  compile path, seed refresh became the no-Rust re-bless;
- **`spec`/`doc`/loaders, the REPL, the Z3 driver** at ADR-0099 steps 1–3 (`smt.ax` runs Z3 as
  an external subprocess — the solver stays external by design, ADR-0046);
- the **MLIR/inkwell JIT tier** at ADR-0100 (ported: the self-hosted compiler emits IR
  in-process and compiles it in memory with our own backend, ADR-0212 — "the compiler is the JIT");
- the **zkstark oracle cluster** (`stark.rs`/`zk.rs`/`acir.rs`/`vc.rs` and their front-end
  dependencies) at epic `artex-3p7v` slices 11a–11e: the general circuit→AIR arithmetization
  went native (`mtrace.ax`/`cstark.ax` + the `acir.ax` gadgets), the oracle ran green one last
  time (181/0 under `--features zkstark`), and the crate deleted (ADR-0099 step 4 complete).

Its history: `git log -- compiler/src`. The behavioral corpus lives on as the `.ax` test
units' pins (the ADR-0068 oracle-retirement pattern: an oracle retires to a frozen golden
corpus once its `.ax` version is trusted). Capabilities beyond the exit path (the in-circuit
verifier experiments, the packed/copy-constraint trace layer) are tracked forward by their
own beads (`artex-uok`, recursion) rather than kept as unreachable Rust.

## 4. The honest floor — and the endgame

Self-hosting never reaches *zero* native dependencies: something compiled must exist first,
and LLVM is the deliberate hook into the native world: its `lli` runs the seed, its `opt` and `llc` make
optimized programs. On x86-64 Linux no C compiler and no linker is needed (ADR-0219). The target substrate is
**full Artex over LLVM-IR/MLIR only — no Rust, no C** (ADR-0068). No Rust remains, and **no C
remains in the toolchain** (ADR-0124, epic `artex-puxf`): every link is emitted IR — the
program module (which carries its own entry floor), `rt.ll`, and `gc.ll` for GC links.
`extern` decls against libc/OS symbols remain — that is linking, not source. (The vendored
tree-sitter `parser.c` is editor-side, carved out at `artex-qe47`.)

## Pointers

- **ADRs:** 0029/0030 (bytecode + ABI), 0031 (self-hosted emitter), 0032/0035 (value tagging),
  0033 (bootstrap fixpoint), 0034 (native via textual LLVM IR), 0036 (stage-1 native binary),
  0050 (systems layer / rt.ax), 0067 (GC-honest runtime), 0068 (substrate endgame — no Rust,
  no C), 0097/0102 (native `ax test`, interpreted → compiled tier), 0098 (the ilt3 flip),
  0099 (deleting the crate), 0100 (native JIT), 0101 (the widened Poseidon sponge),
  0124 (retiring the C floor — the last `.c` leaves the toolchain).
- **Beads:** `artex-bj6` (self-host epic, closed), `artex-3p7v` (native proving stack),
  `artex-puxf` (the C floor), `artex-xnd` (runtime-in-Artex + self-verification).
