# A standard library for real programs: the plan

Written 2026-12-29 at commit `2524184`. Bead: artex-6j4o. Nothing in the compiler or in `lib/std` was changed.

How to read it. **(V)** I ran it or read it in the source here. **(I)** I infer it. **(W)** from the web; most of these are search summaries and not
the page itself, so check them before relying on one. Sizes are lines of code, estimated by me from modules of this repository. They are not measured.
Times were taken on a 32-core x86-64 Linux machine that was busy with other work (load 14 to 34), so they show the order of size, not more.
Nothing was run on a Mac.

## 1. Summary

**What is there.** Text, lists, dictionaries, JSON, UTC dates, random numbers and property tests are good. Everything that touches the machine is thin:
`std::net` connects to 127.0.0.1 only, there is no pipe, no way to start a program without a shell, no bit operator, and errors lose their reason.

**What the probes showed.**

1. The base is fast enough. An HTTP/1.1 server of 80 lines on `std::net` answered 98,000 to 147,000 requests a second in one process with 50
   connections. With 128 connections and heavier load one process gave 55,000, and four behind one listener 333,000.
2. **Functions that wait need no colour, and no new effect machinery.** An operation whose clause ends in `resume(..)` is already a direct call. If that
   clause changes the stack, ordinary code waits. This runs today with `swapcontext` from libc: a server written as blocking code, one fiber for each
   connection, 1,000 connections, and the same function tested with a scripted peer and no socket.
3. A SQLite file can be read in pure Artex: 132 lines gave the same sums as the real library over 500,000 rows. None of 300 damaged files crashed it.
4. A server built the default way leaks about 560 bytes a request. Built with the collector it stays at 7.5 MB.
5. The collector and the regions break as soon as there is a second stack. Both were made to crash (section 3).

**The plan.** Repair the floor (bit operators, errors, addresses, starting programs). Make fibers part of the runtime. Build networking and HTTP on them
as effects, with a real, a scripted and a seeded handler. Use processes for several cores now, and threads with a heap each later. Write a native SQLite
reader early, because it needs none of this. TLS comes last, behind a line that says how far it can be trusted.

**The one change of course.** ADR-0146 chose the bytecode VM for waiting code, and ADR-0087 refused to switch the machine stack. The probes and
`docs/design/native-capture-2026-12-19/design.md` (section 3.1 and stage 6) speak for switching stacks. The owner has to rule on that first (section 11).

## 2. What `std` has today

"Tried" means a probe here used it.

| Module | State | What is wrong or missing |
|---|---|---|
| `str`, `list`, `dict`, `set`, `hashdict`, `hashset`, `option`, `sb` | good; tried in part | bytes only, no UTF-8 functions |
| `json` | good; tried | 13 MB parsed in 352 ms (Python 140 ms), written in 807 ms. 844 MB of memory in the default build. A nesting of 1,000,000 is refused by name, a number beyond 63 bits too |
| `time` | good; tried | UTC only, no format strings, no duration type |
| `rand` | fine | not for secrets; there is no secure source |
| `io` | thin; tried | no file handle, no streaming, no seek, no buffered output: every `print` is one `write` |
| `host` | good idea; read only | append, checked write and listing exist here alone. No rename, remove, make directory, or file times. Every operation takes a `Host`, because handlers could not take values then. They can since ADR-0216 |
| `net` | a demo; tried | below |
| `proc` | works; tried | `fork`, `wait`, `kill`. No `exec`, pipe, environment or working directory. The timeout polls every 100 ms |
| `wire` | works; tried | 200,000 round trips between two processes in 2.0 to 2.3 s, so about 10 µs each. **Accepts a text that says 65,535 bytes and has 2.** An unknown tag ends the process |
| `region`, `prop`, `mc`, `ad`, `mat`, `vec`, `quantum`, `trace` | not looked at closely | not the subject |

Faults in `std::net` (V):

- `net_listen` binds 0.0.0.0, while its comment says loopback. A program meant for one machine is open to the network.
- `net_connect` reaches 127.0.0.1 only. No names, UDP, Unix sockets or IPv6.
- `accept` failing ends the process. Too many open files, or a client that gave up, stops the server. So does a `poll` that a signal interrupts (I).
- Writing to a peer that is gone kills the process with SIGPIPE: exit 141, no message.
- `net_write` returns a short count and leaves the rest to the caller. Its own echo helper ignores it.

**Against Go and Python, ranked by what people write first:**

| Rank | Missing | Needed by | Section |
|---|---|---|---|
| 1 | errors with a reason (`errno`), closing on every exit | everything | 3 |
| 2 | bit operators | hashes, compression, TLS, binary formats | 8 |
| 3 | starting a program with arguments, pipes | scripts, tools | 5 |
| 4 | files: handles, buffered reading and writing, directories, paths | scripts, data tools | 9 |
| 5 | command-line arguments | tools | 9 |
| 6 | sockets beyond loopback, DNS, HTTP client and server | services, scripts | 6 |
| 7 | waiting for several things, timeouts, cancelling | services | 5 |
| 8 | logging, CSV, base64, hashes | all | 9 |
| 9 | TLS | anything that calls a public API | 6 |
| 10 | a database | services, data tools | 7 |
| 11 | regular expressions | scripts | 9 |
| 12 | time zones, compression, big numbers | some | 9 |

## 3. The foundation

### System calls

- **Today** every program is linked to libc and libm and finds functions at run time with `dlsym` and `call3` or `call6` (V: `ldd`, `std/proc`). That is enough for
  sockets, `epoll`, `mmap` and `fork`. Six arguments are the limit, and variadic functions are wrong on Apple silicon, which passes them on the stack (I).
  `fcntl` and `open` are variadic.
- **Without libc on Linux** needs one instruction in both back ends: `syscall(n, a..f)`. It answers errors as -errno, which also solves lost
  reasons. About 60 lines (I). DNS then has to be ours, since `getaddrinfo` is in libc. Memory, `strtod`, the maths functions and the stack bounds of the
  collector still come from libc, so binaries without libc are a separate project.
- **On a Mac** libSystem is the interface. Go gave up direct system calls there in 1.12, for compatibility with later systems
  ([release notes](https://go.dev/doc/go1.12), W).
- **Recommendation.** One module `std::sys` that hides this: `sys_socket(..) -> i64`, with -errno for errors, on both systems. Named symbols bound
  at link time instead of a `dlsym` for each call. No `extern fn` for users in this round.

### What breaks with a second stack or a second thread

Read in `rt.ll`, `gc.ll`, `rt.ax`, `gc.ax` and `llvm.ax`. These are all the changing globals of the runtime.

| Global | What it is | With fibers | With threads |
|---|---|---|---|
| `g_cell`, `g_cell_end`, `g_cell_n` | the moving pointer (ADR-0218) | fine | race on every allocation: one for each thread |
| `g_win`, `g_win_lo`, `g_win_hi`, `g_huge_end`, `g_huge_slow` | the list of windows | fine | one for each thread; a free of another thread's cell must find its window |
| `g_gcs` (collector and region state) | registry, pages, threshold, arena stack, stack top | **breaks (V)** | one for each thread |
| `gc_runtime_on`, `ax_gc_default` | collector on or off | fine | fine, written once |
| `g_ms_cur` | the innermost replaying handler | save and restore at a switch | one for each thread |
| `g_rg_any` | "a region was opened" | fine | fine, only ever set to 1 |
| `ax_rt_stk_alt`, `ax_rt_stk_act` | the stack for the overflow message | fine (V) | the alternative stack: one for each thread |
| `lvr.*` | results of loops | fine (I): written and read with no switch between | already thread-local in LLVM IR and on Linux. Our back end makes them plain on a Mac |
| `arena_state`, `md_pages`, `md_table`, `md_live` | manual and manual-debug mode | the arena stack as above | the tables need a lock |
| `g_argc`, `g_argv` | arguments | fine | fine |

Not globals, and fine:

- `print` has no buffer.
- Memo tables live inside one call (ADR-0205).
- Clauses that resume last are direct calls, so there is no handler stack.
- Literals are read-only.
- Reading a dictionary writes nothing. Its index is built by `insert` and by copying (read, not tested).

What was shown (V):

- **Collector and fibers: exit 139.** It scans from the current stack pointer to the top of the main stack, and on a fiber that range is not one stack.
  It must scan each waiting fiber from its saved pointer, and run its own marking on the main stack.
- **Regions and fibers: exit 139 in manual mode.** Arenas are one stack. Fiber A opened, B opened, A closed, and B's arena was freed.
  Each fiber needs its own list. Waiting inside a region did no harm in another test, because a clause works at the depth of its `with` (ADR-0153, row 15).
- **Stack overflow in a fiber** with a guard page ends with the normal message, "the stack is full". On 64 KB a function called itself more than 1,000
  and fewer than 3,000 times.

Two threads at once were **not run**. The command that held that probe was refused by the permission check, and I left it out. The thread column
rests on reading alone.

## 4. Concurrency: the model

### Recommendation

**One idea: waiting is an operation, and its handler is the scheduler.** Three layers, each useful without the next.

1. **Fibers** for waiting. One thread, one stack each, switched only at an operation.
2. **Processes** for several cores and for isolation. They work now.
3. **Workers** later: threads that each have their own heap, for cheap parallel work inside one process.

```
fn serve(l: Listener) -> i64 performs net, task {
    scope(fn(s) => {
        while true {
            let c = accept(l)
            s.spawn(fn() => timeout(30_000, fn() => serve_conn(c)))
        }
    })
}

fn main() -> i64 { run(fn() => serve(listen("127.0.0.1", 8080))) }          // real sockets
test "two at once" { sim(7, fn() => ..) }                                    // no sockets, order chosen by seed 7
```

(A sketch. Rows cannot name an effect yet, see below.)

**Why it works here.** A clause that ends in `resume(..)` is compiled to a direct call (ADR-0166). So `recv(fd)` is a call of the clause, and the clause may
register the descriptor, switch to the scheduler and come back later. The rest of the caller stays on its own stack. No continuation is stored as a value,
nothing runs twice, the checker's rule against stored resumptions stays, and callers between do not change.

| Probe (V) | Result |
|---|---|
| two functions that talk through an effect, one waiting 20 calls deep | 200,001 switches in 171 ms, so 0.85 µs each with their work. `swapcontext` makes a system call at each switch |
| the repository's own switch (2026-12-19, not run again) | 14 to 22 ns there and back, 20 lines of assembly |
| HTTP server as blocking code, `epoll`, 1, 50 and 1,000 connections | 40,000 to 49,000 requests a second, 99 to 103 MB for 200,000 requests in the default build |
| the same connection code under a scripted handler, a request cut in three | passes with no socket |
| cancelling a fiber that waits 20 calls deep | the wait raises a Failure, the `try` around it gives the fallback, the other fiber goes on |

The fiber server is slower than the plain loop. It registers the descriptor anew for each wait, looks symbols up each time and pays for `swapcontext`.
All three go away in a real runtime (I).

**The rules**

- **Scopes.** A fiber belongs to a `scope`. The scope ends when all its fibers have ended. There is no spawn without a scope.
- **Errors.** A Failure in a fiber cancels its siblings and is raised again from the scope. A Panic ends the program, as now.
- **Cancelling** is a Failure `cancelled` that comes out of the operation a fiber waits in. It arrives only there. A second wait while cancelling fails at
  once, unless in a `shield` block. Cleaning up needs `defer` on every exit (artex-e6fb.3, artex-msvc.68).
- **Timeouts** are a scope with a deadline: `timeout(ms, f)`.
- **Channels** have a size that must be given. A full one makes the sender wait. Values are shared by reference between fibers of one thread.
- **Blocking calls** such as file reads block all fibers. On Linux `io_uring` can take them, otherwise a helper process or, later, a worker.
- **A long computation** blocks the others too, because nothing interrupts it. That is the price of having no races. The scheduler should report a fiber that
  ran longer than some 50 ms.

**Event loop:** `epoll` on Linux and `kqueue` on a Mac, both behind three functions (add, wait, wake). `io_uring` later as a second engine. In Zig 0.16 the
evented forms are still called experimental and threads are the default ([notes](https://ziglang.org/download/0.16.0/release-notes.html), W).

**Same code, tested with a fixed order: yes.** This goes further than ADR-0191. The scheduler is Artex code, so a `sim(seed, ..)` handler can choose the
next fiber from a seed, move the clock itself when all wait, deliver bytes in pieces, and break connections. A failing seed can be run again. `std::mc` could
later try all orders of a small program. This is the strongest thing Artex can offer here, and it falls out of the design.

### Data races

- **Fibers of one thread** cannot race on memory. A value can still change across a wait. The effect row shows where that can happen: a function with an
  empty row never waits. That is a fact other languages do not show without `async`.
- **Processes** share nothing.
- **Workers** have their own heap. What crosses is copied, or moved when the checker knows that it is the only reference.
- **`par_map`** needs no copy of its input. The caller waits until all workers are done, so nobody changes the input, and the function must be `pure`
  (ADR-0143 asked for this third leg; the waiting caller supplies it). Only results are copied. This is an argument, not a proof, and `pure` must be checked
  for functions that change what they were given.
- **Grades** alone are not enough yet. `lin` does not follow a value through fields and returns (artex-ek33), so moves cannot be checked in general. Until then
  a channel between workers copies.

### Cost compared

| | Switch | Memory each | Cores | Source |
|---|---|---|---|---|
| Artex fiber | 14 to 22 ns there and back | a reserved stack of 64 to 256 KB, of which touched pages count, so 4 to 8 KB | one | design of 2026-12-19; memory (I) |
| goroutine | not looked up | starts at 2 KB, grows by copying | all | W |
| Java virtual thread | not looked up | from about 300 bytes to 2 KB, sources differ | all | W |
| OS thread | about a microsecond or more | 8 MB reserved | all | general knowledge |
| Artex process | 146 µs to fork, answer and end (V, small heap) | its own pages | all | V |

Our stacks cannot grow, because values in stack slots are pointed to (ADR-0169). 100,000 connections would reserve 6 to 25 GB of addresses and touch under
1 GB (I). That is enough for the programs in section 10.

### Alternatives

| Way | For | Against | Verdict |
|---|---|---|---|
| **Stack switch under tail handlers** (chosen) | no colour, native, debuggable as plain code, 20 lines of assembly for each CPU | not on wasm; the collector must know stacks | build |
| **The bytecode VM for waiting code** (ADR-0146, route B) | portable | that ADR measured it 1,000 to 1,500 times slower than native, and a waiting server function is the program itself | drop |
| **State machines** (`async`/`await`, `llvm.coro`) | small frames, works on wasm | every caller changes; the collector cannot see the frames; not in our back end | only as a later wasm route |
| **Goroutines**: many fibers on many threads, one heap | one model for all | a parallel collector, locks or atomics, races on every list. Artex values are shared and mutable | no |
| **OS threads and locks** | simplest to explain | as above, and a thread for each connection | no |
| **Only processes and `poll`** | works now | no waiting inside a function; each server is a hand-made state machine | the first step, not the end |
| **Actors as in Erlang** | isolation, supervision | copies everything; its scheduler counts steps in compiled code | later, as a library over workers |

OCaml 5's Eio has the same shape: effects, fibers, a scope called Switch, and a mock back end for tests ([README](https://github.com/ocaml-multicore/eio), W).
Zig passes an `Io` value instead, which must be handed along by hand. An effect row does that for us.

### What the compiler and runtime must gain

| # | Item | Size | Blocks |
|---|---|---|---|
| C1 | stack switch and start for x86-64 and arm64, in LLVM and in our back end | 150 | fibers |
| C2 | stacks from `mmap` with a guard page, reused | 80 | fibers |
| C3 | the collector scans every waiting stack and marks on the main stack | 200 | fibers in collected mode |
| C4 | arenas and `g_ms_cur` for each fiber | 100 | regions in fibers |
| C5 | **a lambda that captures a performing function.** `fn start(f) { spawn(fn() => with H { f() }) }` fails today with an internal message: "`start$spz$2$lam$1` expects 3 argument(s), got 2" (V) | 100 to 300 | a library `spawn` |
| C6 | a row that names an effect: `performs Net`. Today each operation has to be listed (AX0010, V) | 80 | readable signatures |
| C7 | performing functions in a struct or list run natively. Today the whole program falls back to the interpreter (V) | 300 to 600 | route tables in HTTP |
| C8 | `defer` for any statement on every exit | artex-e6fb.3 | closing files and sockets |
| C9 | the interpreter: the same operations, run one after the other or on the same stacks | 200 | equal results on both tiers |
| C12 | generators that read an effect or a struct (ADR-0244, designed, not built) | 600 | RPC without handwritten stubs |
| C10 | thread-local runtime state, also on a Mac, where our back end has none | 400 | workers |
| C11 | collector for each thread; ignoring addresses of others | 300 | workers |

### At once, with processes only (V)

- `par_map` over 16 items: 2,025 ms with one process, 1,071 with 2, 618 with 4, 432 with 8. 30 lines on `std::proc` and `std::wire`.
- Two workers cost 293 µs a call in a fresh process, but 28 to 32 ms when the parent holds some 250 MB. Fork copies page tables. So start workers early
  and keep them, or start them by `exec`.
- Several servers behind one listener: 333,000 requests a second with 4 processes, 55,000 with one (128 connections, 8 client processes).

## 5. Processes and pipes

`std::process`: `run(["git", "log"]) -> Result[Output, Error]`, `spawn` with input, output, directory and environment, `wait`, `kill`, a timeout. The
arguments are a list, never a shell string. A probe did this with `fork`, `dup2` and `execvp`: `$(id)` and quotes arrived as plain text, and a missing program
showed errno 2 (V). About 350 lines. After threads exist, only `fork` followed at once by `exec` is safe.

## 6. Networking

| Part | Recommendation | Size |
|---|---|---|
| Sockets | `std::net`: TCP, UDP, Unix, IPv4 and IPv6. `Listener`, `Conn`, `Addr` as types, not numbers. `listen(host, port)` has no default host. Errors are `Result` with a kind and errno. SIGPIPE is off, and writes are complete | 600 |
| Pipes | the same `read` and `write` operations as a `Conn` | in the above |
| DNS | our own small resolver: `/etc/hosts`, `/etc/resolv.conf`, A and AAAA over UDP, then TCP. On a Mac `getaddrinfo` in a helper, since VPN and local names need the system | 350 |
| HTTP/1.1 | one parser as pure functions over bytes, used by client and server. Limits on line, header count and body from the start | 900 |
| TLS | below | 3,000+ |
| WebSocket | package; needs SHA-1, base64 and XOR | 300 |
| HTTP/2 | package, after TLS. Servers need limits against rapid resets (CVE-2023-44487, W) | 1,500 |

**HTTP rules to copy, not invent.** Both `Content-Length` and `Transfer-Encoding`: refuse and close. RFC 9112 allows a server to go on, but Crystal's server had
the order wrong until May 2026 and then chose to refuse ([report](https://crystal-lang.org/2026/05/26/http-request-smuggling-vulnerability-in-http-server/), W).
Refuse bare CR, spaces before a colon and repeated lengths.

**TLS, frankly.** We can write TLS 1.3 so that it talks to servers. We cannot promise that it is safe.

- Timing: secret-dependent branches or table reads leak keys. Our compilers give no promise about that. Artex numbers are 63 bits and trap on overflow, which
  puts a branch on every addition. X25519 needs products of 128 bits.
- Mistakes are silent: a certificate check that accepts too much looks like one that works.
- Without bit operators SHA-256 ran at 4 MB/s (V, correct results). With them I expect 100 or more (I).
- What helps: only a client, TLS 1.3 only, X25519 and ChaCha20-Poly1305 (no tables), the Wycheproof vectors, and contracts checked by `ax verify` for the arithmetic.

Order: (1) no TLS; servers stand behind a proxy, and the client starts the installed `curl`, as ADR-0249 does for packages. (2) Our own TLS 1.3 client,
marked experimental, for public data whose hash is known, such as packages. (3) An outside review before it may carry secrets. A server needs private keys
and comes after that. *The alternative* is the system's library through foreign calls: safe today, but C in our process, and different on Linux and on a Mac.

**RPC: an effect as the interface. Yes, and it is natural.**

```
effect Users { find(id: i64) -> Result[User, Str]   add(name: Str) -> i64 }

with Remote("unix:/run/users.sock") { app() }        // each operation is a message
with Memory(list()) { app() }                        // the test
serve(listener, fn() => with Database(db) { .. })    // the server answers with its own handler
```

The program does not change between the three. An effect with a `Result` answer and a handler with state compile natively today (V). What is missing: making the
`Remote` handler and the server's dispatch from the declaration. Macros cannot do this
today. The generators of ADR-0244 (code that reads a declaration and adds others) could, but they are not built (C12). Until then the two sides are
written by hand, a few lines for each operation. About 500 lines without the generator.

- A remote call can fail, so each operation should answer a `Result`, or the effect declares a Failure for the connection. The generator refuses an effect that has neither.
- `gr[2]` operations and function arguments are refused. Neither can cross a wire.
- Both sides exchange a hash of the declaration when they connect. Another hash is an error. Adding fields to a running system comes later.
- Many small calls are slow over a network. Cap'n Proto lets a call use a result that has not arrived ([RPC](https://capnproto.org/rpc.html), W). Not now.

**Serialization.** Keep `std::wire` for Artex to Artex, repaired: refuse short input, return a `Result`, cap depth and size, and write typed values without tags once
the type is known. JSON for the rest. Protocol Buffers and gRPC as packages, after HTTP/2.

## 7. SQLite

| Way | For | Against |
|---|---|---|
| Call the library | complete, right, today | C in the process, which is no goal; callbacks and many foreign calls; must be installed |
| **Read and write the format natively** | the files work with every other tool; the real library is the test oracle; teaches much | a part of SQL only, for a long time |
| Our own engine and format | free design | nobody can open the files; no oracle |

**Recommendation: the second, in steps that are useful alone.** The probe is the first half of step 1. It reads the header, the schema, tables of any depth and overflow
pages in 132 lines. 500,000 rows gave the same count and sums as Python's `sqlite3`, in 0.46 s against 0.07 s, with 511 MB in the default build. Of 300 damaged
files 207 were read (the damage was in unread or text bytes) and 93 stopped with a named error. None crashed or hung.

| Step | Gives | Size | Test |
|---|---|---|---|
| Q1 | read-only: tables, indexes, all text encodings, a page cache instead of the whole file, `Result` errors, a WAL file that is present | 600 | files made by the real library, damaged files |
| Q2 | `SELECT` over one table: `WHERE`, `ORDER BY`, `LIMIT`, `count`, `sum`; uses an index | 1,500 | the same queries to the real library |
| Q3 | writing: `CREATE TABLE`, `INSERT`, `UPDATE`, `DELETE`, B-tree balance, free pages, a rollback journal, locks | 2,000 | `PRAGMA integrity_check` by the real library; stop the process at each write and open again |
| Q4 | WAL with checksums; readers during a write | 900 | as above, with both programs on one file |
| Q5 | joins, `GROUP BY`, expressions, parameters, constraints | 3,000+ | sqllogictest |

The real library has about 156,000 lines of C, and its TCL tests are public while TH3 is not ([testing](https://www.sqlite.org/testing.html), W). sqllogictest holds 7.2 million
queries with answers. Read its licence before copying any.

**What it teaches.** A page cache tests Manual memory and ownership. The WAL checksum needs 32-bit arithmetic that wraps. Integers of 64 bits do not fit our 63: such a
value stopped the probe with an overflow error (V). A storage engine needs a wide integer or a clear refusal. B-tree balance is a good subject for contracts and for `std::mc`.
Until Q3 is trusted it should write copies, not files people care about.

## 8. Obstacles the probes met

Each cost a real program something. All (V).

| # | Obstacle | Effect | Proposed |
|---|---|---|---|
| 1 | No bit operators (`&`, `^`, `<<` do not lex) | SHA-256 needs a table of 65,536 entries: 4 MB/s | artex-v4dh.2, raise to P1. Builtin functions `band bor bxor shl shr` first, with 32-bit rotation |
| 2 | Library `spawn` does not compile (C5) | each fiber body must repeat its `with` | fix |
| 3 | Rows cannot name an effect (C6) | long `performs` lists | add |
| 4 | A performing function in a struct: interpreter (C7) | no native route table | artex-5ccu, artex-j8g4 |
| 5 | Default builds never free | 63 MB after 100,000 requests, 244 MB after 400,000 | ADR-0154 F5 already decided for the collector by default. Until then `std::http` must say it |
| 6 | Collector and regions crash on a second stack | no fibers in the safe mode | C3, C4 |
| 7 | errno is lost; `__errno_location` differs on a Mac | "connect refused" for any reason | `std::sys` |
| 8 | SIGPIPE ends a server | exit 141 | off in `std::net` |
| 9 | `net_listen` opens all interfaces | a security fault | fix now, one line and a test |
| 10 | `wire` accepts cut texts | wrong data | fix now |
| 11 | A raw word typed `i64` in `std::net` fails when it comes from a handler's struct: "is a raw word (ADR-0159)" | a helper function for each call | handles as types; the C library's address must not be in the interface |
| 12 | `for x in xs` fixes the length at the start, and items pushed in the loop are not visited | my scheduler lost fibers in silence | say it in the reference; perhaps a lint rule |
| 13 | A lambda cannot assign an outer `var` (AX0018) | counters become lists of one | known; an error message with the way round |
| 14 | Making a `Str` from received bytes needs `mem_alloc`, `store64` and `cell_val` by hand | every program copies 8 lines of unsafe code | `str_from(buf, n)` and a `Bytes` type |
| 15 | No way to shorten or clear a list | written to the cell by hand | `pop`, `clear`, `truncate` as builtins |
| 16 | A function named `cstr` clashes with the runtime (AX0031) | rename | the runtime's names should not reach users |

What was pleasant: a build takes 0.08 to 0.09 s, the binaries are 104 to 133 KB, wrong indexes stop with a place, and most messages named the fix.

## 9. The rest, ranked

"Std" when most programs need it or others must agree on its types. "Package" otherwise.

| Rank | Subject | Where | Size | Note |
|---|---|---|---|---|
| 1 | command-line arguments: options, subcommands, help | std | 350 | a table of options now; from a struct once generators exist |
| 2 | files, directories, paths, temporary files, atomic replace | std | 500 | as an effect, replacing the `Host` argument |
| 3 | `Bytes`, buffered reader and writer | std | 350 | sockets, files and pipes share it |
| 4 | logging: levels, fields, text or JSON | std | 200 | an effect: a test can read the log |
| 5 | encodings: base64, hex, URL, CSV | std | 400 | |
| 6 | SHA-256, SHA-1, CRC-32, HMAC, secure random | std | 350 | after bit operators. ADR-0249 needs SHA-256 at once |
| 7 | UTF-8: decode, check, code points, width | std | 300 | artex-msvc.36 decides what a character is. Full Unicode tables: package |
| 8 | test helpers: temporary directory, golden files, fake clock | std | 200 | |
| 9 | regular expressions, linear time, no backtracking | std | 700 | artex-msvc.34 |
| 10 | TOML | package | 400 | |
| 11 | time zones from the system's files, formats, durations | std | 500 | |
| 12 | benchmarks: `ax bench` | tool | 250 | |
| 13 | deflate and gzip | std | 600 | HTTP and packages need it |
| 14 | big numbers | std | 700 | artex-v4dh.1 |
| 15 | terminal: colours, size, keys | package | 400 | `lineedit.ax` has a start |
| 16 | zstd, images, XML, templates | package | - | |

## 10. Programs that would test the language

| # | Program | Tests | Needs | What it could show |
|---|---|---|---|---|
| P1 | **A link checker**: reads a site or directory, fetches in parallel with a limit, prints a report | scopes, timeouts, cancelling, HTTP client | fibers, `std::http`, arguments | whether effects read better than `async`; whether a seeded run finds a planted ordering fault |
| P2 | **A key-value server** with a log on disk, over RPC | long life, crash safety, RPC effect | fibers, files, `wire` | memory over hours; one interface with three handlers; the lifecycle in `std::mc` |
| P3 | **A SQLite shell**: open a file, run `SELECT`, export CSV | binary data, B-trees, memory | Q1, Q2 only | Manual and Owned mode under load; 63-bit limits; contracts on page layout |
| P4 | **A build runner**, a small `make`: a graph, commands in parallel, output kept apart, stop at the first error | processes, pipes, signals | `std::process`, fibers | cleanup on every exit; hash speed |
| P5 | **A log analyser**: gigabytes of lines, group, top N, on all cores | throughput, `par_map` | regular expressions, workers or processes | whether `pure` alone is enough to allow parallel work; cost of copies |

Start with P3, which needs nothing from sections 3 to 6, and P4.

## 11. The plan and the decisions

### Stages

| Stage | Gives | Needs | Compiler work | Size | Tested by |
|---|---|---|---|---|---|
| **S0** Repairs | loopback fault, `wire` cuts, SIGPIPE, `accept` errors | - | none | 100 | one test each; `wire` against random bytes |
| **S1** Floor | bit functions, `Bytes`, `pop`/`clear`, `std::sys` with errno | - | bit functions, list builtins | 900 | both back ends and both interpreters agree; edge values |
| **S2** Tools | files, paths, arguments, logging, encodings, hashes, `std::process` | S1 | `defer` (C8) | 2,000 | published vectors; full disk; hostile file names; open descriptors counted before and after |
| **S3** Fibers | `scope`, `spawn`, channels, timeouts, `sim` | ruling 1 | C1 to C6, C9 | 1,300 | a model in Python that orders random programs; collection at each allocation (`AX_GC_STRESS`); 100,000 fibers made and ended with flat memory |
| **S4** Network | sockets, DNS, HTTP/1.1 client and server | S1, S3 | C7 for route tables | 1,900 | scripted peers cut at each byte; a smuggling corpus; slow, broken and silent clients; an hour of load with flat memory |
| **S5** RPC | effect as interface | S3, S4 | C12, or stubs by hand | 500 | same tests under `Memory` and `Remote`; other hash; cut messages |
| **S6** SQLite | Q1, Q2, then Q3, Q4 | S1 for Q1 | wide integers for full range | 5,000 | section 7 |
| **S7** Workers | `par_map` on threads | S3 | C10, C11 | 900 | against the process version; stress runs; a race detector if LLVM's works on our IR |
| **S8** TLS client | HTTPS without `curl` | S1, S4 | wide multiplication, constant-time rules | 3,000 | Wycheproof, RFC examples, wrong certificates that must fail, a review |

**Who can work at the same time.** Four lanes with separate files:

- A: compiler and runtime (S1's builtins, S3, S7): `llvm.ax`, `own.ax`, `rt.ax`, `gc.ax`. One person at a time, since these files conflict.
- B: tools (S2): new modules only.
- C: SQLite (S6): new modules only. Q1 can begin today.
- D: protocols (S4, S8): the HTTP parser, DNS messages and TLS records are pure functions over bytes. They can be written and fuzzed before fibers exist.

Lanes meet at two interfaces, which should be fixed first: the type `Bytes`, and the effects for reading and writing.

**First:** S0 and ruling 1, then S1 with Q1 beside it. A `par_map` and a pool on processes can ship with S2, as artex-30d9.1 asks.

**Rules for all stages.** Every decoder has a fuzz test and a limit on size and depth. Every resource test counts memory and descriptors after many rounds. Servers are tested in
collected mode as well as the default. Nothing in a library ends the process on input from outside.

### Decisions for the owner

| # | Question | Recommendation | Alternative | Price of the recommendation |
|---|---|---|---|---|
| 1 | How does code wait? | Switch stacks under handlers. This changes ADR-0087 (no stack switching) and ADR-0146 (the VM) | the VM route; or `async` functions | assembly for each CPU, work in the collector, no fibers on wasm for now |
| 2 | Several cores? | Processes now, later threads with a heap each | threads that share one heap, as in Go | results are copied between workers; no shared mutable data |
| 3 | Are files and network effects in `std`? | Yes for the new modules: `run(..)` in `main` installs the real handlers, tests install others. `print` and `read_file` stay as they are | plain functions with a `Host` value, as `std::host` | rows in signatures; needs C5 and C6 first |
| 4 | TLS? | `curl` and a proxy first; then our own client, called experimental until someone outside has reviewed it | the system's library by foreign calls | no safe HTTPS inside the process for a long time |
| 5 | SQLite? | The file format natively, reading first. Writing only after crash tests | call the C library | a part of SQL only; about 5,000 lines to Q4 |
| 6 | Servers and memory? | Carry out ADR-0154 F5 now: the collector by default in `ax build` | keep the default and warn | slower programs that allocate much; ADR-0154 has the discussion |

## 12. Limits of this work

- No Mac. All Mac statements come from the source or from others.
- No two-thread probe (section 3).
- Load came from clients on the same machine over loopback. The numbers do not predict a real network.
- UDP, Unix sockets, DNS, `io_uring`, `kqueue` and TLS were not tried.
- The probe programs are throwaway code outside the repository. Only what they showed is kept here.
