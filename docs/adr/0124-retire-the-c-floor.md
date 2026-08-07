<!-- fable-5 · 2026-08-01 · context: epic artex-puxf (ADR-0068's exit-path endgame). Produced by a
     two-agent research fan-out (live-symbol census + ADR-trail/residuals synthesis), a design
     draft, and one adversarial critic that broke the draft's transition protocol (a missed
     gen1 link site), replaced two ill-typed port destinations (Artex has no module globals),
     and caught a latent root-loss bug (heap jmp_buf leaves callee-saved registers unscanned)
     — all with clang probes (/tmp/cfloor at review time). Design ACCEPTED and EXECUTED
     same-session: commits 5a1a442 (port + product cutover) and 5894058 (deletion). All
     gates green; GC stress 39% FASTER (snapshot as sorted (addr,idx) pairs — a perf-forced
     tune, private to gc.ax as layout owner). Execution deviations, recorded: (1) link()'s
     C-branch drop belonged in commit 1, not 2 — the commit-1 re-bless makes the seed rt.ll
     post-port, so stages A/C linking C beside it would be duplicate symbols; the ADR's own
     no-duplicate invariant wins over its commit assignment. (2) GcState grew 80→96 bytes
     (stack-top/base/threshold at slots 72/80/88). (3) strtod crosses via an @ax_strtod_bits
     hand-IR bridge in rt.ll (Artex fns cannot return doubles). (4) The register-root probe
     proved the spill mechanism directly (r13 sentinel found among scanned roots); end-to-end
     isolation is vacuous by construction because collect's own prologue pushes all five
     callee-saved registers into its scanned frame — same redundancy the C setjmp design had.
     fval baseline: 23-case battery byte-identical pre/post on both tiers (tests/fval_tests.ax).
     Follow-up: the lib-unit pragma (ax:lib-unit) closed artex-hzbn so rt.ax/gc.ax check clean. -->
---
status: accepted (implemented)
---

# Retire the C floor: the last `.c` leaves the toolchain

ADR-0068's criterion, verbatim: *no `.c` source compiled into shipped binaries or the
compiler's own floor; `extern` declarations against libc/OS symbols remain — that is
linking, not C source.* The census shows the remaining surface is small: of
runtime.c/runtime_min.c, ~40 lines are live (`ax_len` — 1073 gen2 call sites, its
claimed ypp.6 port never shipped; `ax_fval`/`ax_str_to_f64_bits` over libc `strtod`;
`ax_set_args`/`ax_argv` + the argv globals; four abort stubs; the 10-line non-GC floor)
— everything else is guarded out, dead, or stale comments. gc.c (278 lines) keeps only
what rt.ax cannot express: the three interposed allocator symbols, module statics,
address-of-local (`jmp_buf`, stack anchor), and the glibc stack-base call. The
differential-oracle tests runtime.c was "kept for" no longer exist (retired with the
Rust harness); nothing gated links it.

## Decision

### Runtime residue → rt.ax + emitted IR (destinations per survivor)

- `ax_len`, `ax_fval`, `ax_str_to_f64_bits`, `ax_argv` → **rt.ax** (strong defs; the
  float parsers keep the exact `strtod(nm, 0)` shape — null endptr, len-copy+NUL,
  same libc symbol; `fval` is user-callable surface, so "inf"/hex-float acceptance
  must not drift; no `setlocale` exists in-tree, so locale is a non-issue).
- argv state: Artex has no module globals (the reason `ax_gcs` exists), so the emitted
  IR next to `@main` gains `@g_argc/@g_argv` plus accessor defines
  (`@ax_args_n`/`@ax_args_p`, the `ax_gcs` pattern) declared in `ll_lib_declares`;
  rt.ax's `ax_argv` reads through the accessors, builds the Str via `strlen` extern +
  `ax_str_alloc` + `memcopy`. `ax_argc` is dead (0 refs) and drops.
- `ax_set_args` + the four abort stubs (`ax_run_bytecode`, `ax_native_run`,
  `ax_native_run_program`, `ax_vm_run_program`) → emitted IR defines at **both**
  `@main` emitters (`emit_ll_program` AND the interp wrapper, llvm.ax:2988) —
  simultaneously removed from program-mode `ll_declares` (declare+define of one symbol
  trips LLVM) while staying declares in applib mode: `ll_declares` gets a mode split.
- The non-GC GC floor (`ax_gcs`, `ax_gcs_set`, `ax_raw_alloc/realloc/free`,
  `ax_hdr_set`, `ax_hdr_free`, `ax_gc_snapb`, `ax_gc_snapfind` + a `@g_gcs_floor`
  cell) → **hand-IR `define weak` block appended in `emit_ll_lib`** (the
  `ll_boxed_float_defs` precedent). Weak stubs call **plain** `calloc/realloc/free` —
  `__libc_*` stays quarantined in gc.ll so the glibc-only dep does not spread to every
  AOT binary. Weak-vs-strong .ll resolution probed: weak alone wins, strong gc.ll def
  wins when linked, both orders.

### gc.c → `gc.ax` emitted to `gc.ll` (+ a hand-IR floor block in the same module)

- Pure logic (registry glue, thresholds, snapshot heapsort/binsearch, scan loop) →
  gc.ax; the inexpressible residue → hand-IR appended into the same gc.ll module so
  -O2 inlines accessors (same-TU defs inline; cross-TU never does — probed).
- **State moves into GcState**: snapshot ptr/cap/len take the three retired-hash slots
  [3..5]; stack-top/base/threshold fold in likewise. rt.ax owns the layout (single
  owner ends the C↔rt.ax lockstep hazard). Only `g_gcs`, the `gc_on` latch, and the
  default flag remain hand-IR globals.
- The three **interposed symbols** `@malloc/@free/@realloc` are strong defines in
  gc.ll wrapping the registry path — interposition stays at the symbol level (§5c;
  fixpoint-safe by construction; the gen3-under-`AX_GC=1` stage keeps asserting it).
  Probed: clang -O2's builtin-malloc elisions behave identically against the .ll and C
  interposers (elided allocations were never tracked today either); no `-fno-builtin`
  anywhere; the C def carried only `noalias`, matchable.
- Untracked path `ax_raw_*` over `__libc_calloc/realloc/free` externs (recursion
  avoidance, the puxf.1 trap) — gc.ll only.
- Stack scan: `@ax_stack_lo()` — a noinline hand-IR helper returning
  `llvm.frameaddress` of its own frame (valid conservative low bound; frameaddress is
  provably NOT a register spill — probed); register spill = `call i32 @_setjmp(i8*)
  returns_twice` (the symbol gc.c actually links; probed sound at -O2) into a 256-byte
  buffer (jmp_buf = 200). **The spill buffer's 8 words are scanned explicitly as
  roots** — with the buffer off the stack, callee-saved registers (raw in glibc's
  jmp_buf: rbx, r12–r15) would otherwise be invisible; this is the silent root-loss
  bug the critique caught. `G_GCIN=1` before `gc_stack_init` (its `/proc` read
  allocates); `pthread_attr_t` = 56 bytes ≤ the 64-byte raw buffer; keep
  `pthread_attr_destroy` and the no-base-no-scan failure path.
- `AX_GC_DEFAULT_OFF` becomes `@ax_gc_default = weak global i64 1` in gc.ll + a
  3-line strong-override .ll linked only by rebuild-native.sh for axc's own link
  (weak-data override probed).
- realloc writes the raw registry index where malloc writes the shifted tagged one —
  both raw at rest; transcribe with a layout comment. Snapshot range math keeps the
  registry's tagged-n discipline (`ax_gc_track` stores tagged n).

### The transition protocol (no guards, no windows, one re-bless)

**Commit 1 (port + product cutover; C files untouched):** all ports land; every
*product* link (stage D onward, `ax build` both tiers, demos, tests) uses pure IR:
`gen2.ll + rt.ll [+ gc.ll + default-override.ll]`. runtime_min.c/gc.c are linked ONLY
at the two old-seed links — stage A (seed.ll + seed rt.ll) and stage C (gen1.ll +
seed rt.ll) — old C beside old IR, never beside new. `runtime_path()`/`AX_RUNTIME`
retire from llvm.ax + scripts/ax; `gc_link_src` emits/links gc.ll. Gate (rebuild +
suite + demos + AX_GC_SMOKE) → re-bless (axc.ll.gz + rt.ll.gz; gc.ll needs no seed —
gen1 emits it at stage C2b).
**Commit 2 (retire):** `link()` drops its C branch (stages A/C now link the post-port
seed rt.ll); delete `runtime.c`, `runtime_min.c`, `gc.c`, and the three dead scripts
(`wasm-scalar.sh`, `wasm-wasi.sh`, `enum-native.sh` — closes artex-7ide). No `.ax`
diff → gen2 byte-identical → no second re-bless. There is no commit in which any link
sees a duplicate or missing symbol.

## Scope and consequences

- **artex-puxf.3** (native delimited-continuation capture) leaves this epic: ADR-0087
  calls it a performance rung; it removes zero lines of C. It re-parents to the perf
  track.
- **ADR-0062's repro path is superseded**: the wasm scripts and runtime.c's
  freestanding shim (its §27-93) are deleted; wasm returns on the rt.ll path under
  epic artex-cu2. (Recorded here so the decision log does not fork.)
- ADR-0050/0086 cite the `self_hosted_rt_ax_phase*` oracle tests as evidence; those
  died with the Rust harness — the behavioral goldens are the pinned example/tour
  sweeps + the fixpoint (ADR-0068 consequence 3's menu, exercised).
- The lib-mode carve-out (artex-hzbn) widens: gc.ax joins rt.ax, and the extern list
  grows (`_setjmp`, pthread fns, `__libc_*`).
- After commit 2, README/ARCHITECTURE may claim **no C in the toolchain** (the
  vendored tree-sitter parser.c is editor-side, carved out at artex-qe47).
- Accepted debts, unchanged in kind, relocated in place: glibc-only
  `pthread_getattr_np`/`__libc_*` (§5d), conservative-scan incompleteness, clang as
  the driver.

## Acceptance

`git ls-files '*.c'` inside compiler/ returns nothing; every build path (rebuild
stages, `ax build` AOT + dynamic, demos, tests, GC smoke) links only .ll products;
fixpoint byte-for-byte; suite green; a GC stress unit (the artex-zyqi pathological
case) shows no regression; a register-resident-root probe exercises the spill-buffer
scan.
