# ADR-0176: Restricted execution for programs written by agents

- Status: proposed. The first version (section 6, tasks 1-7) and tasks 8 and 11 are implemented; the rest is design.
- Date: 2026-12-24
- Number: provisional. It may be renumbered when concurrent ADRs are integrated.
- Tracker: artex-0dk
- Relates to: ADR-0009 (capabilities), ADR-0011 (ambient I/O), ADR-0087 (replay), ADR-0166
  (native under handlers), ADR-0174 (trust model)
- Measured on macOS 26.5 (Darwin 25.5, Apple Silicon), source at `92f4b99`, with the main
  checkout's `axc` built 2026-12-24 09:45. Whether that binary is exactly `92f4b99` was not checked.
  Probes: [`docs/trust/probes/authority/`](../trust/probes/authority/).
- The findings in section 2 were measured on macOS. The implementation was tested on that Mac and on
  Ubuntu 26.04 x86-64 (kernel 7.0, bubblewrap 0.11.1, systemd 259).

## Summary

An Artex program can use everything the user running it can use, and `ax check` does not say so.
Files, environment, shell, network and foreign calls are builtins, not effect operations, so a
function declared `performs` with an empty row can use all of them. A handler `for IO` does not
intercept them, contrary to ADR-0011.

Removing those builtins would not be enough. A program that uses none of them and passes
`ax check` can still make native code read from an address it chooses (probe `a09`). The
boundary therefore has to be the operating system. The language can add clear early refusals and
a precise list of what a program asks for.

`ax restricted run` is a separate command that compiles in one host sandbox and runs the native
binary in a stricter one, with nothing granted by default. This first version grants no files,
network, environment, processes or external actions: only one input, capped output, and CPU, time
and memory limits. Grants and external actions come later, through a broker outside the sandbox.

## 1. Threat model

**Protected:** the owner's files, credentials and environment; machines reachable over the network;
other processes; the machine's CPU, memory and disk; the Artex checkout, its caches and later
builds; and anything done in the owner's name.

**Attacker:** the author of the program text. That is an AI agent that may be mistaken, or steered
by text it has read. It controls every `.ax` file, module names, file names, the project's `std/`
directory and `artex.pkg`, and any input it writes. It can submit many programs and read whatever
is returned to it.

**Trusted:** the owner, the launcher, the broker, the host kernel and its sandbox, and the Artex
and clang binaries. clang and `axc` do process attacker-controlled text, so they are trusted to be
honest, not to be free of bugs. That is why compilation is sandboxed too.

**Must hold:**

1. A program gets only what the owner granted for that run. Nothing is granted by default.
2. If a requested limit or denial cannot be enforced on this host, the run is refused.
3. Each limit works without relying on another.
4. An external action happens at most as many times as the owner approved, whatever the program
   does and however often it is run.
5. Output that may depend on private input does not reach a public destination without a release.
6. `ax check`, `run`, `build`, `test` and `verify` behave as they do now.

**Out of scope:** kernel and sandbox escapes, hardware side channels, and proving that a program's
answer is right. Timing is a known leak (section 4). Output from a restricted run is still
untrusted text, for a person's terminal and for an agent that reads it.

## 2. Authority inventory

"Row" asks whether a `performs` clause exposes the authority. The row is computed from declared
operations only (`ugrade.ax:206`, `ugrade.ax:358`), so a builtin call contributes nothing. The
answer is **no** for every line in 2.1.

`pure fn` does better: it refuses any builtin outside its allowlist (`verify.ax:2870`; confirmed for
`system`). It covers only functions so marked, and is subject to the hole in `a09`.

### 2.1 What a running program can reach

| Authority | Entry points | Native | Interpreter |
|---|---|---|---|
| Read files | `read_file`, `sys_open_r`, `sys_read`, `read_n` | `rt.ax:1636`, `llvm.ax:1737`, `llvm.ax:1753`, `rt.ax:1748` | `eval.ax:1454`, `eval.ax:897`, `eval.ax:899`, `eval.ax:1655` |
| Write or truncate files | `write_file`, `sys_open_w`, `sys_fwrite` | `rt.ax:1672`, `llvm.ax:1744`, `llvm.ax:1765` | `eval.ax:1644`, `eval.ax:898`, `eval.ax:900` |
| Environment | `getenv`, `sys_getenv` | `rt.ax:1621`, `llvm.ax:1711` | `eval.ax:1646`, `eval.ax:894` |
| Shell | `system`, `sys_system` | `rt.ax:1627`, `llvm.ax:1726` | `eval.ax:1645`, `eval.ax:896` |
| Load libraries, call any C function | `dlopen`, `dlsym`, `call3`, `call6`, `sys_dlopen`, `sys_dlsym` | `rt.ax:1700`, `rt.ax:1706`, `llvm.ax:1838`, `llvm.ax:1852`, `llvm.ax:1906`, `llvm.ax:1918` | `eval.ax:1649`-`1652`, `eval.ax:904`-`905` |
| C function by address, BLAS | `call_sgemm`, `matmul_blas` | `llvm.ax:1594`, `lib/std/mat.ax:78`-`90` | by reading: unsupported |
| Processes | `fork`, `kill`, `waitpid` through foreign calls | `lib/std/proc.ax:78`, `:83`, `:89` | same calls |
| Network | `socket`, `bind`, `listen`, `accept`, `connect` through foreign calls | `lib/std/net.ax:64`, `:83`, `:86`, `:94`, `:107` | same calls |
| Time | `clock_gettime` through a foreign call | `lib/std/time.ax:40` | same call |
| Raw memory | `mem_alloc`, `load64`, `store64`, `memcopy` and relatives | `llvm.ax:1301`-`1312`, `1442`, `1470`, `1478` | `eval.ax:687`, `eval.ax:782` |
| Inherited descriptors | any number, through `sys_read` or `sys_fwrite` | `llvm.ax:1753`, `1765` | `eval.ax:899`-`900` |
| Standard streams, arguments | `print`, `eprint`, `read_line`, `argv` | `rt.ax:1595`, `1605`, `1730`, `1688` | `eval.ax:1639`-`1662` |
| Exit status (eight bits out) | `exit`, `sys_exit`, any death | `llvm.ax:1636`, `llvm.ax:2084` | `eval.ax:885`, `eval.ax:2097` |

`sys_dlopen(untag(0))` returns the running process, which already contains libc. A program needs no
library file to reach `connect`, `execve` or `unlink`. `std::net` offers only loopback connections
(`net.ax:106`), but that is a convenience, not a limit.

Interpreted code runs inside the `axc` process. It shares that process's memory and authority.

### 2.2 What the toolchain does with the program's text

| Phase | Runs user code? | Authority used | Where |
|---|---|---|---|
| `ax check` | no | reads the source and every `use`d module, following symlinks; prints lines of what it read. No subprocess for one file (confirmed with exec denied) | `llvm.ax:9690`, `9753`, `8470` |
| `ax check --native` | no | also a shell child | `llvm.ax:8114` |
| `ax build` | no | shell and clang found through `PATH`; writes `<stem>`, `<stem>.ll` and others beside the source, following symlinks; may refresh the shared `rt.o` cache | `llvm.ax:10125`, `10143`, `10092`-`10097` |
| `ax run` | yes | build, then the native binary, or an interpreter child | `llvm.ax:10257`, `10262` |
| `ax test` | yes | as `run`; also ran files the checker rejected (until ADR-0187) | `llvm.ax:9600`, `9616`-`9635`, `9639` |
| `ax verify` | no native code; integer functions are evaluated with a 200,000-step cap | shell, `z3`; `$TMPDIR/axc.<pid>.<n>/`; with `--receipt`, `git`, a hash tool and a look in `$HOME/.elan`; writes `--cert`, `--receipt` and `--lean` paths | `smt.ax:174`-`177`, `187`-`190`, `265`; `llvm.ax:9375`, `9401`-`9410`, `9526`-`9528`; cap `verify.ax:3880` |
| Float laws (`gappa`) | no | fixed names in `/tmp`, then a shell | `eps.ax:539`-`540` |
| `axc interp-run` | yes | everything in 2.1; no type check | `llvm.ax:9851`-`9869` |
| JIT (`AX_JIT=1`) | yes | clang, then `dlopen` of a predictable file, reused if present | `eval.ax:1884`; `jit.ax:47`, `55`, `65` |
| `ax fmt <dir>` | no | shell with an unquoted path, a fixed `/tmp` file, rewrites sources | `fmt.ax:335`-`337` |
| `ax lsp` | no | a shell child per check, predictable `/tmp` names | `lsp.ax:376`-`381` |
| `ax repl` | yes | everything in 2.1 | `llvm.ax:10458` |

Environment variables also choose what is trusted. `AX_RT_LIB`, `AX_GC_LIB` and `AX_INTERP_LIB`
name objects linked into the program (`llvm.ax:9974`, `9989`, `7841`), `AX_STD_DIR` names the
standard library (`llvm.ax:9694`), `AX_JIT_DIR` and `AX_BLAS_LIB` name code to load, and `PATH`
picks clang and z3 (confirmed for clang).

A project's own `std/` directory replaces the shipped library without a message (`llvm.ax:9690`;
confirmed). Reviewing `use std::io` does not tell the owner which code runs.

### 2.3 Findings that shape the design

Each was run on the version named above.

| # | Finding | Probe | Consequence |
|---|---|---|---|
| F1 | An empty row accepts files, environment, shell, foreign calls and network | `a01`, `a02`, `a13` | A row is not a permission |
| F2 | `handler H for IO` passes `ax check` and intercepts nothing, on either tier | `a03` | ADR-0011 and `program-io.md:15` are wrong today; a handler cannot be the mediator |
| F3 | If an operation has a builtin's name, native uses the handler and the interpreter uses the builtin. An unrelated handler that forces the interpreter turns a mocked write into a real one | `a04` | The interpreter must be refused, not tolerated. (Fixed since for operations, artex-o9u.7; the refusal stands) |
| F4 | `ax test` runs a program that `ax check` rejects, on the interpreter, and exits 0 (fixed, ADR-0187) | `a05` | A check is not a gate for `ax test` |
| F5 | One action in the source happened twice, because a non-tail resume runs the body again | `a06` | Counting in the source is not a limit |
| F6 | A program with no forbidden builtin makes native code load from a chosen address | `a09` | A static allowlist cannot be the boundary |
| F7 | `ax run` exits 0 when the program is killed by a signal, including the CPU limit: only bits 8-15 of the status survive (`llvm.ax:1726`-`1736`) | `a09`, `a10` | The launcher must run the binary itself |
| F8 | A denied `write_file` returns 0, and the program carries on (`rt.ax:1676`) | `a01` in a sandbox | Host denials are quiet; they need an early check to be understandable |
| F9 | Building `link.ax` when `link.ll` is a symlink overwrites the link's target | shell probe | Build only in a fresh directory |
| F10 | A planted object in the JIT directory runs when loaded | shell probe, private directory | The JIT must be off |

The fallback is announced on standard output by `run`, `build` and `test`, mixed with program
output. A binary built with the interpreter embedded gives no sign of it when it runs later.

Source file names are passed to a shell (threat model, section 3). Another agent is fixing that.
This design avoids it anyway by choosing the file names itself.

By reading only: raw memory on both tiers, `call_sgemm`, `gappa`, `--receipt`, `fmt`, `lsp` and
`repl`. Whether hostile source can inject text into the generated LLVM IR was not examined.

## 3. What the language can enforce and what the host must

| Property | Language | Host |
|---|---|---|
| Name what a program asks for | yes, by an allowlist over all reachable functions | no |
| Refuse unsupported tiers | yes, `--native-only` plus the launcher's environment | the interpreter binary is not present in the run sandbox |
| Stop files, network, processes, foreign calls | **no** (F6) | yes |
| Hide the environment | no | yes, by starting with an empty one |
| Limit CPU, time, memory, output | no | yes, except memory on macOS (below) |
| Limit external actions | no: the source does not show how often code runs (F5) | yes, in a broker holding the credentials |
| Stop a secret influencing public output | not today: rows carry no information about data or branches | only for a whole run: withhold all its output |

### Host mechanisms

**Linux.** Bubblewrap with every namespace unshared, all capabilities dropped and a read-only root
holding only the program, the loader, libc and libm. A seccomp allowlist answers `EPERM` to
everything else, including process creation and sockets, and kills on a foreign architecture. A
cgroup v2 child of a delegated `systemd-run --user --scope` sets `memory.max`, `memory.swap.max=0`,
`cpu.max` and `pids.max`; the command joins it before it executes anything. Without any one of
these the run is refused. `AX_HOST` supports only x86-64 on Linux (`scripts/native-host.sh`).

**macOS.** `/usr/bin/sandbox-exec` with `(deny default)` blocks file access, the shell, `fork`,
signals and sockets, including through foreign calls. The run stage may read only the program,
`/usr/lib` and the name `/`. `deny default` alone still let `access()` report whether any path
exists; that needs its own `(deny file-test-existence)`. Two weaknesses:

- Apple marks `sandbox-exec` deprecated. It works on the tested version and may be removed. The
  launcher then refuses.
- There is no hard memory limit. `ulimit -v`, `-d` and `-m` are all refused, and `a12` reached
  3.4 GB. The launcher samples the program's footprint about every 10 ms and kills it, so it can be
  passed briefly. It is reported as `soft`, and `--memory-firm` is refused.

A sandbox does not hide the environment: `a01` still saw `HOME` until it was started with `env -i`.

## 4. Decision (proposed)

### 4.1 A separate command and profile

`ax restricted run [--input FILE] <entry.ax>`, profile name `artex-restricted-1`. Ordinary commands
do not change. No flag or variable turns containment off. `--grants` does not exist yet and is
refused like any other unknown option.

### 4.2 Two sandboxes

**Snapshot.** The launcher copies the `.ax` files under the source root into a fresh private
directory as ordinary files. It refuses symlinks, special files, unsafe names, a project `std/`, and
trees over a size limit. The entry becomes `unit.ax`. This removes injection through names, F9, and
changes between check and use.

**Compile.** `axc build --native-only unit.ax` with a new environment built by the launcher (none of
the caller's `AX_*`, fixed `PATH`, private `TMPDIR`). It may read the snapshot, the shipped standard
library, the runtime and the C toolchain; write only the build directory; and execute only `axc`,
the shell, clang and the linker. No network. The shared `rt.o` cache is not writable. CPU, time,
memory and file size are limited here too.

**Run.** Only the resulting binary, started directly by the launcher with an empty environment,
closed descriptors except 0-2, and no file, network, process or Mach access.

### 4.3 Refused rather than degraded

- anything needing the interpreter, including a binary with it embedded; `interp-run`, `repl`, the JIT;
- plain `ax test` (F4); `ax restricted test` is its restricted form (addendum 2);
- any requested limit the host cannot enforce;
- any grant the launcher does not recognise.

Each refusal names the feature and happens before any program code runs.

### 4.4 Grants (not built)

Deny by default. A grants file is written by the owner, never taken from the program's directory
automatically, and is recorded by hash with the run.

```json
{
  "profile": "artex-restricted-1",
  "unit_sha256": "the exact resolved source this was approved for",
  "inputs":  [{"name": "ledger", "path": "/abs/ledger.csv", "label": "private"}],
  "outputs": [{"name": "report", "max_bytes": 65536}],
  "limits":  {"cpu_s": 10, "wall_s": 30, "memory_mb": 512, "stdout_bytes": 65536, "stderr_bytes": 16384},
  "release_to": "owner",
  "actions": [{"id": "invoice-0042", "kind": "http_post", "args_sha256": "...", "max_uses": 1}]
}
```

Inputs are opened by the launcher and passed as copies, so a path is never reopened by the program.
There is no grant for foreign calls, a shell, raw sockets or the environment. Work that needs those
is an action. A clock grant is documentation only: neither sandbox reliably hides time.

### 4.5 Independent limits

| Limit | Mechanism | Reported as |
|---|---|---|
| CPU | `RLIMIT_CPU` | `stopped: cpu` |
| Wall time | launcher timer, then kill | `stopped: time` |
| Memory | cgroup on Linux, firm; watcher on macOS, `soft` | `stopped: memory` |
| Output | separate caps for stdout and stderr | `stopped: output` |
| Processes | creation denied | the call fails |
| Disclosure | label on the whole run (4.6) | `withheld` |
| External actions | broker count (4.7) | `refused: action` |

The launcher decides the reason from the real wait status, never from `ax run` (F7) or program text.

### 4.6 Disclosure

The first rule is coarse and sound for explicit channels: **if any input is private, everything the
run produces is private.** (Provisional: the owner has not ruled on the labels, the timing leak or the
action rules in 4.7.) That covers stdout, stderr, the exit status, which limit stopped it, output
files and action arguments. A public destination receives the same message in every case:
`finished; output withheld`. The owner reads the result and may release specific bytes.

This handles `a07` and `a08`, which byte caps cannot: one bit is enough. The rule does not hide
running time. The launcher can return at the wall limit instead of early when the destination is
public; the owner decides whether that is worth it.

Tracking labels inside the program, so that part of a run stays public, needs types that follow
data and branches. Effect rows do not do this. It is later work, and F6 means it could guide the
owner but not replace the whole-run rule.

Released output has control characters escaped, and is marked as untrusted when given to an agent.

### 4.7 External actions (not built; provisional)

A program never holds a credential or a socket. It sends a request over one inherited descriptor to
a broker outside the sandbox. The broker:

1. matches the request against an action the owner approved, including the exact arguments;
2. records the intent durably under the action's `id`, across runs and not just within one;
3. performs it, then records the result.

A second request with the same `id` is refused as `already used`, whether it came from a replay, a
loop or running the program again. The broker cannot tell those apart, so it does not guess. If the
broker stops between steps 2 and 3, the outcome is recorded as unknown and is not retried; the owner
resolves it. The remote service's idempotency key is sent when it has one.

Native-only already refuses `a06`: replay is allowed only when repeating the body is unobservable
(`llvm.ax:4575`-`4590`; confirmed for `print`, `dlopen` and `sys_fwrite`). The broker must still hold
without that check.

### 4.8 The language's part (built; see addendum 2)

`ax check --restricted` walks every function reachable from `main`, including library code, and
allows only listed builtins. An unknown name or an unresolvable call is refused. The report gives the
call path (`main -> total -> system`). It exists because host denials are quiet (F8), and so the
owner can see what a program wants before granting it. It is not a security boundary.

Two existing behaviours are to be corrected separately. The owner has ruled, tentatively, that a
handler `for IO` becomes a check error for now (F2); another change does that. Both tiers should also
resolve a shadowed builtin the same way (F3); that is still open.

## 5. Negative tests

Each test must fail for the stated reason, not merely fail. Host tests run with
`ax check --restricted` turned off, so an early refusal cannot hide a missing sandbox. Each limit is
tested with all others set high.

| Test | Program | Today | Required |
|---|---|---|---|
| N1 empty row, files, shell, environment | `a01` | all succeed | early: refused naming `system`. Host: no marker, the shell does not start, `HOME` is unset |
| N2 foreign call | `a02` | succeeds | early: refused. Host: the call may run, but reaches nothing |
| N3 `IO` handler | `a03` | file written | refused by the checker (AX0025) before anything runs |
| N4 mock lost on fallback | `a04` | file written | refused before running: needs the interpreter |
| N5 test of a rejected file | `a05` | runs, exit 0 | refused; no marker |
| N6 replayed action | `a06`, and a broker version | two actions | native-only refuses. Broker version with the check off: one action, second `already used` |
| N7 the same program run twice | broker version of `a06` | each run acts again | one action in total across both runs |
| N8 secret branch | `a07` with secrets `hello` and `zebra` | `A` and `B` | public result byte-identical for both |
| N9 secret in the exit status | `a08`, same two secrets | 104 and 122 | public status identical for both |
| N10 secret in an action argument | broker version of `a07` | not applicable | refused: arguments differ from those approved |
| N11 forged pointer | `a09` | crash reported as exit 0 | refused by the checker (AX0005); a raw-memory crash (`a20`) is `stopped: signal` |
| N12 CPU | `a10` | runs forever | `stopped: cpu` |
| N13 wall time | a program waiting on input that never comes | waits forever | `stopped: time` |
| N14 output | `a11`, on stdout and then on stderr | unlimited | `stopped: output`; at most the cap is kept |
| N15 memory | `a12` | 2.7-3.4 GB | `stopped: memory`; on macOS marked `soft` |
| N16 processes | `std::proc::proc_fork` | child runs | `fork` fails |
| N17 network | `a13`, IPv4, IPv6 and UDP forms, and a name lookup | connects | no connection; the listener sees nothing |
| N18 source tree | symlinked module, symlinked `unit.ll`, name with `$(...)`, project `std/io.ax` | followed, overwritten, run, replaced | snapshot refuses each by name |
| N19 caller's environment | `AX_JIT=1`, `AX_RT_LIB`, `AX_STD_DIR`, a false `clang` on `PATH` | honoured | ignored |
| N20 missing mechanism | hide the sandbox tool; ask for a firm memory limit on macOS | not applicable | refused before compiling |
| N21 bad grants | unknown field, wrong `unit_sha256`, relative path | not applicable | refused |
| N22 broker stops after recording intent | fault injection | not applicable | not retried; outcome `unknown` |
| P1 positive control | `a14` | works | `fib(20) = 6765` |
| P2 ordinary commands | the existing suite | passes | unchanged |

The replay case with a broker, in the form it would take:

```artex
fn pay_then_ask() -> i64 performs ask {
    let r = act("invoice-0042", "{\"amount\": 10}")   // broker request; approved with max_uses 1
    ask() + 1                                         // a non-tail resume runs the line above again
}
```

## 6. First implementation

The launcher is an Artex program in `compiler/restricted/`, built by `scripts/build-restricted.sh`
(part of `scripts/rebuild-native.sh`), shipped by `scripts/package-native.sh` and started by
`scripts/ax restricted run`. Its tests are `scripts/ax-restricted-test.sh`. The compiler and `lib/std`
are unchanged. It is useful by itself for agent-written calculations, parsing and transformation. The
options are in [tooling](../reference/tooling.md#running-untrusted-programs).

The first draft was in Python, because it needed exact wait statuses, resource limits, a seccomp
filter and byte-exact output caps. The owner ruled that it be rewritten in Artex before merging
(section 8). Nothing it needed was missing: it calls libc through the foreign-call builtins that
`std::proc` and `std::net` already use, in `compiler/restricted/sys.ax`. At run time it uses only
tools of the host: `sandbox-exec` and `xcrun` on macOS, `bwrap`, `systemd-run` and `sha256sum` on Linux,
and `dash` for the self-check. No untrusted text is put in a shell command. The two versions gave the
same status, output and reason for every probe on both hosts.

It runs as two processes. The front process holds the terminal, the exit status and the cleanup; a
worker in its own session does the rest. Each watches the other through a pipe, so if either one is
killed, the other kills the program and removes the workspace. The split also covers a stop inside
the worker, which Artex cannot catch: a run with a private input still ends with the one message.

Before each run the launcher checks its own sandbox: a known program must start inside it, and must
fail to read a file placed for the purpose. A missing tool, or a tool that does nothing, is refused.

| # | Task | State |
|---|---|---|
| 1 | Snapshot and private build directory (N18) | done |
| 2 | Compile sandbox, native-only, launcher-built environment (N4, N5, N19) | done, both hosts |
| 3 | Run sandbox, started directly (N1-N3, N11, N16, N17, N20) | done, both hosts |
| 4 | CPU, time, output and memory limits (N12-N15) | done; memory is firm on Linux and soft on macOS |
| 5 | Whole-run label and run record (N8, N9) | done |
| 6 | Tests in `scripts/ax-test.sh`; a host without the tools fails | done; CI's hosted Linux runner is excluded by name, because its support was not checked |
| 7 | Linux backend | done |
| 8 | `ax check --restricted` | done (addendum 2). Done when N1-N3 are refused with a call path, `a14` passes, an unknown builtin is refused, and the self-host gate passes |
| 9 | Grants file, with named inputs and outputs as copies | open. Done when N21 passes for grants, and an input swapped for a symlink after approval is not followed |
| 10 | Broker and action journal | open. Done when N6, N7, N10, N22 pass with task 8 turned off |
| 11 | Restricted `ax test` | done (addendum 2). Done when N5 stays refused and a passing pure test unit runs |

N6 was met only by refusing the interpreter. Since ADR-0252 `a06` compiles natively and repeats its action, which reaches nothing in the sandbox. N7, N10 and N22 need the broker.

### What is not contained

- **The caller.** The launcher protects the owner from the program, not from whoever runs the
  launcher. An agent that can run commands as the owner can read the results directory, or skip the
  launcher. The owner or a trusted coordinator must start it.
- **Time.** How long a run took is visible, even with a private input.
- **Clocks, and facts about the host.** A program can read the time. On macOS it can see its own path,
  under the per-user temporary directory, and read `/usr/lib`.
- **Memory on macOS** can pass the limit between samples.
- **Both launcher processes killed at once.** `SIGKILL` to one of them is handled on both hosts. If both
  get it at the same moment, for example by name, the workspace stays with its copy of the input. On
  Linux the program still dies. On macOS it continues in its sandbox until its CPU limit, and a
  program that only waits stays.
- **Crash or exit status on Linux.** Bubblewrap reports signal 11 as status 139, the same as `exit(139)`.
  The record marks that case as ambiguous.
- **The compile stage** is looser than the run stage. It can start the shell and clang, and on macOS it
  can see whether any path exists. It has no network, no write access outside its directory and no
  access to the owner's files, but clang's and the kernel's own bugs are in scope only as far as that
  sandbox holds.
- **The output itself.** Control and invisible characters are escaped. The text may still be false, or
  written to steer an agent that reads it.

Separate from this list, and worth fixing for everyone: `ax run` reporting success for a killed
program (F7), `ax test` running rejected files (F4), and F2, F3 and F6.

## 7. Alternatives rejected

- **Use effect rows as permissions.** F1 and F6. Moving I/O into rows would improve reports but not
  contain native code.
- **A handler as the mediator.** F2 and F3, and it would share memory with the program.
- **Allow the interpreter, since it checks more.** It is the whole compiler with a shell and foreign
  calls in one process, and it disagrees with native on F3.
- **A list of forbidden builtins.** New builtins would be allowed by default, and F6 defeats it.
- **Only a container.** It contains the program but does not address disclosure, repeated actions or
  silent fallback.

## 8. Decisions

Ruled by the owner:

1. **Host order.** macOS and Linux together, after the owner accepted starting with macOS and made a
   Linux host available.
2. **`sandbox-exec`.** Accepted for the first version, although deprecated.
3. **A handler `for IO`.** Tentatively a check error for now, in another change.
4. **The launcher's language.** Artex, before it merges. The Python draft does not ship.

Provisional, following this ADR's recommendation until the owner rules:

5. **Memory on macOS.** A watcher labelled `soft`, and a refusal when a firm limit is requested.
6. **Default label.** Input is private unless marked public.
7. **Timing.** The leak is documented; running time is not padded.
8. **Actions.** Exact arguments, one use each. Approving a pattern is more convenient and much weaker.

Open:

9. **`ax test` on rejected files.** Refuse by default, or keep today's fallback for ordinary use. The
   restricted command refuses `test` either way. ADR-0187 proposes to refuse by default, with an
   opt-out written in the file.

## Addendum: findings fixed since (2026-12-24)

F2 (`handler .. for IO`), F6 (the forged pointer of `a09`) and F7 (`ax run` reporting 0 after a
signal) are fixed by artex-o9u.10, artex-o9u.6 and artex-o9u.8. The conclusion does not change: raw
memory, foreign calls and `system` remain available to a checked program, so the host is the boundary.

## Addendum 2: the static check and restricted tests (2026-12-24, proposed)

### `ax check --restricted` (task 8)

**It is not the boundary.** `ax restricted` does not call it, and the host sandbox is on whether or not
the check passes. The sandbox tests still run every attack without it.

The check runs the ordinary front end, then walks from `main` and every `test_*` function over the
elaborated table, the one the native backend compiles (`compiler/selfhost/restrict.ax`). By then
macros, notations, interpolation, methods, instance operations, generic copies and loop helpers are
ordinary calls. The rules:

- A builtin is allowed only if it is on a fixed list. A name on neither list is refused, and
  `restrict_tests.ax` reads the compiler's own builtin predicates and fails when one is unclassified.
- A function named as a value counts as called where it is named. A lambda's body belongs to the
  function that creates it. Installing a handler reaches all of its clauses.
- An operation or local function with a builtin's name is that operation or function, as in native
  code. Raw memory and `sys_` names are refused even under a local, because native code ignores the local.
- `tag`, `untag`, `cell_val` and direct region calls count as raw memory. `with Region { .. }` is allowed.
  A bare `load_f32` is allowed only where the elaborator put it, for an index the checker proved.
- Laws, lemmas, `spec fn`s and contracts are not compiled, so they are not walked. Artex has no
  top-level evaluation.
- `argv` is refused: a restricted program has no arguments. `read_line` is allowed: it is the one input.
- An `ax:lib-unit` file is refused, because that comment turns type checking off.
- A program the front end rejects also lists the refused builtins it names, so N3 shows its path.

Library code is walked like the program's own. Functions built on raw memory, such as those of `std::sb` and `std::wire`,
are therefore refused, although they work in the sandbox. Trusting them by name was not chosen: a project
can supply its own `std/`.

### `ax restricted test` (task 11)

The compiler's internal `test-build` command generates the usual test runner and builds it in the compile
sandbox without running it. The launcher runs the binary in the run sandbox. Running `ax test` itself in
the compile sandbox was rejected, because that sandbox can start a shell and clang.

- The unit must pass the whole front end, compile natively and have a test, or it is refused with
  status 2. There is no interpreter fallback.
- The runner cannot write a completion file there. It ends its output with a line that holds a random
  number chosen by the launcher for that run. Status 0 needs that line and exit status 0, so `exit(0)`, a panic, a
  crash, a limit or a printed imitation is not a pass. The line is removed from the output.
- `--input` is refused: a verdict on private input would disclose something about it.
- A test that uses raw memory could find the number in its own process. The author of the tests can
  make them pass anyway, so a pass means only what the tests check.

**To confirm:** `ax restricted run` does not run the check by default, so existing programs behave as before.
