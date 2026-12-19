# Ownership, borrows and the three memory modes: a design pass

Design for the owner to review (ADR-0168, ADR-0167 ruling of 2026-12-19). Nothing in it is
built. Code marked *proposed* does not compile today. Every claim about today's behaviour is
tagged **[ran]** (checked with a scratch program under `/tmp/axown/`, axc built 2026-12-13) or
**[ADR]** (taken from the cited document).

## 0. What I found before designing

Six facts shape this design. Two of them are bugs.

1. **Only containers and raw memory are mutable.** Structs have no field assignment, `Str` is
   immutable, and lambdas cannot capture a `var` [ADR: `docs/reference/data.md`, `bindings.md`].
   `push`, `insert` and `set` mutate in place and bindings alias: `let b = a; push(b, 3)`
   makes `len(a)` 3 [ran]. So a "one writer or many readers" rule only has work to do on
   lists, dicts, buffers and `Ptr`s. Everything else is a value, as in Hylo.
2. **A grade word in a return or field type is silently dropped, and the type with it.**
   `fn mk() -> lin i64 { "s" }` passes `ax check`, while `fn mk() -> i64 { "s" }` is AX0006.
   `struct H { fd: lin i64 }` then `H(fd: "s")` passes. So does `fd: bogus i64` [ran]. The
   unknown word becomes an unchecked type name and swallows the rest. This breaks ADR-0153's
   rule that "the spelling is reserved, never decorative", and it must be fixed before anyone
   writes `-> lin T` expecting it to mean something.
3. **`with Region` escapes are not sound under `AX_GC=1`.** A region-born list stored into an
   outer list *through a helper* (`fn stash(o, x) { push(o, x) }`) passes `ax check`. Built
   with `AX_GC=1`, the next region reuses the arena and the read comes back as garbage. The
   ADR-0159 boundary cast happened to catch it: "expects `List[i64]`, but the Dyn value is an
   i64". Without the collector the region is inert and the program prints 66 [ran].
   ADR-0153 names "interprocedural births" as an uncovered shape. Here it is a real
   use-after-free in the safe surface. Borrows are the real fix (§3). Until they land the
   escape walk should refuse, not trust (§10).
4. **Regions do nothing without the collector.** 200,000 regions each building a 100-element
   list: 214 MB peak with or without `with Region` at `AX_GC=0`, 8 MB either way at
   `AX_GC=1` [ran]. This matches ADR-0153's "structurally inert at AX_GC=0".
5. **A use-once discipline for raw memory already exists, in the wrong place.** `verify`
   (not `check`) runs ADR-0153's jzbq.5 token walk. It reports use-after-free and double free
   of `mem_alloc`'d blocks with positions. Then it exits 0, and the program runs and prints
   garbage [ran]. It is a second resource checker beside `grade.ax`, in `verify.ax`.
6. **Replay duplicates mutation.** A `push` to an outer list before a `gr[2]` op resumed twice
   ran three times on both tiers. Native fell back to the interpreter with the note "`push`
   mutates a value that existed before the handler was installed" [ran]. The emitter already
   tells *born-outside* from *born-inside* a replay extent. That is ownership reasoning, and
   §6 reuses it.

The ledger findings reproduce [ran]: a `lin Batch` whose two fields are read is "used more
than once", a `lin List` cannot be iterated, and `aff`-graded `commit(0, b) + commit(0, b)`
passes because `let b` carries no grade. So does the ADR-0157 return hole: `let u = pass(t);
u + u`.

## 1. The model in one page

**An owner** is the one binding, field, container slot or region currently responsible for a
value. When the owner's scope ends and it still holds the value, the value is *dropped*: its
release function runs (if its type declares one), then its memory is reclaimed in the way the
memory mode says. A value has exactly one owner at a time.

Four things can happen to an owned value:

| Operation | Meaning | Written | Inferred |
|---|---|---|---|
| move | ownership passes; the old name is dead | passing to an owning parameter, `let y = x`, returning, storing | always; no `move` keyword at use sites |
| copy | a second, independent value | `copy(x)` for heap values | implicit for *copyable* types: `i64`, `f64`, `Bool`, `Word`, fieldless enums, and structs or enums made only of those with no `release` |
| shared borrow | read access for a scope; the owner cannot move or mutate it meanwhile | `ref T` on a parameter or return | for locals: `let t = get(xs, i)` is a borrow because `get` returns one |
| unique borrow | read and write access for a scope; nobody else may touch it meanwhile | `mut T` on a parameter | for locals, as above |

Grades and borrow modes share one slot, before the type, where `lin` and `aff` already go:

```artex
// proposed
lin struct Batch { txns: List[Txn], label: Str }     // a type may fix its grade: every Batch is lin
struct File release close { fd: Word }               // dropping a File calls close(f)

fn total(b: ref Batch) -> i64 { len(b.txns) }         // borrows; b stays usable by the caller
fn append(ledger: mut List[Txn], t: Txn) { push(ledger, t) }   // mutates ledger, consumes t
fn open(path: ref Str) -> aff File performs Files { File(fd: sys_open(path)) }
fn close(f: lin File) -> i64 performs Files { match f { File(fd) => sys_close(fd) } }

fn main() -> i64 {
    let lin b = Batch(txns: list(), label: "jan")    // a lin binding (redundant here: Batch is lin)
    let f = open("a.journal")                         // owned by its type: aff File
    ...
}                                                    // f dropped here: close(f) runs
```

The grades keep their meaning. `aff` means "owned, may be dropped": an `aff` value left
unused is dropped at scope end. `lin` means "owned, must be consumed explicitly": reaching
scope end with it still live is the existing error "may be dropped on a path". That is why
the batch is `lin` (forgetting to commit is a bug) and the file is `aff` with a release
(forgetting to close is fine; it closes itself).

**The ledger's "commit this batch once"**, under `check` (*proposed*):

```artex
lin struct Batch { txns: List[Txn], label: Str }

fn commit(ledger: mut List[Txn], batch: Batch) -> i64 {   // consumes: Batch is lin
    match batch {
        Batch(txns, label) => {             // the one consumption; fields move to the binders
            for t in txns { push(ledger, t) }   // txns is an ordinary (shared) list under `check`
            len(txns)
        }
    }
}

fn main() -> i64 {
    let ledger = list()
    let b = Batch(txns: parse_all(src), label: "jan")
    commit(ledger, b)
    commit(ledger, b)
    // error[AX0013]: `b` was moved into `commit` at 6:20 and is used again here;
    //                a lin value is consumed once
    0
}
```

**What `check` and `strict` mean.** Under `check`, unannotated parameters and fields are
*shared*, as today: the collector or an arena keeps them alive, and they may be aliased.
Only what is written (`lin`, `aff`, `ref`, `mut`, `lin struct`) is checked. Under `strict`
the defaults change, Swift and Hylo style. An unannotated parameter is `ref`, a `let`
binding and a return value are owned (`aff`), a field is owned by its struct, and sharing has
to be asked for (`shared T`, §4). The strict defaults are chosen so that most signatures need
no annotation (§7 measures this).

## 2. One system with grades

ADR-0157's "what tracking would take" is the core of this. Ownership is the grade discipline
made to follow values instead of names.

**Today** `grade.ax::usage(vars, e)` walks a function body once per graded parameter and
returns an interval `U(lo, hi)`: how often the alias set `vars` is used. Sequencing adds
(`seq`), branches take the hull (`alt`), and a computation of multiplicity `m` scales
(`uscale`: the lambda-argument and `with H` rule). Anything the count cannot follow (a store,
an ungraded callee, a binding pattern) is charged ω by `carries` and refused.

**Proposed.** The walk becomes an abstract interpretation over a *resource environment*.

- The environment maps **places** to states. A place is a name, or a name with a field path
  (`b`, `b.txns`), or a summarised element place (`xs[*]`). The states are
  `Owned(budget)`, `Moved(at)`, `SharedBorrowed(scope, k)`, `UniqueBorrowed(scope)` and
  `Shared`.
- Each expression yields the environment after it, plus the *provenance* of its value: fresh
  owned, a borrow of place P until scope S, shared, or copyable.
- `let`, patterns, returns, fields and container slots transfer the provenance. A bare
  `let y = x` moves, exactly as today. A compound right-hand side now moves too, where today
  it is refused.
- At `if`/`match` the environments join. Moved on some arm means moved. For `lin`, the arms
  must agree or the place "may be dropped on a path". That is today's `alt` rule restated
  per place.
- Loops are already hoisted to `$loop$` helpers (ADR-0116). An outer owned value moved inside
  the body is moved once per iteration, which is the same ω the current `uls_body` charges.
- Scopes (block, `let` body, call, `with`, loop iteration) get ids. Borrows end at their
  scope's exit. Places still `Owned` at scope exit get a *drop* (§6, "two tiers").

**What stays exactly.** The interval algebra stays: `seq`, `alt` and `uscale` become the
*budget* arithmetic of a place. `gr[n]` on a copyable value is still a count, and on a
non-copyable owned value `n > 1` is refused, because there is no implicit copy. `ghost` stays
`gr[0]` and erased; a ghost mention of a place does not consume, borrow, or require it to be
live (specs may talk about moved values). The u·m law stays. A lambda passed to a `gr[1]`
parameter may capture an owned value. An effect operation's declared multiplicity is the `m`
for everything live across it (§6). The flow-refusal law stays as the fallback: what the
environment cannot follow (a closure stored in a container, a call through a function value
with no grade) is refused, as ADR-0157 does today. The ftable's slot 6 (parameter grades)
grows to carry `ref`/`mut`, and a new slot carries the return grade.

**What merges in.** Three existing walks are each a slice of this one:

| Today | Becomes |
|---|---|
| `grade.ax` usage counting (AX0013) | the budget of owned places |
| `grade.ax` `rgn_*` region escape walk (AX0032) | a region is a scope; a region-born value is owned by the region and everything else sees it as a borrow of that scope, so escaping it is the ordinary "borrow outlives its scope" error, interprocedurally |
| `verify.ax` `mt_` token walk (jzbq.5) | `mem_alloc` returns `aff Ptr`, `mem_free` takes `lin Ptr`: double free is "used after move", use after free is the same |

That is invariant 2 kept. The re-fork (`mt_` in `verify.ax`) is undone rather than joined by
a fourth walk.

**What is not a grade.** Three things need machinery that counting cannot give:

- *Exclusivity.* "No other access while a unique borrow is live" depends on the order of
  events. A count cannot express it. It is a state in the environment, not a number in the
  semiring.
- *Derivation.* "This returned borrow comes from parameter `xs`" relates two binders. VISION
  §2.2 already lists **dependency** as one of the binder's facets, so this is that facet, not
  a new system.
- *Drop insertion.* This is an elaboration (it writes code), not a check.

## 3. Lifetimes without lifetime parameters

The rule throughout is that **borrows are second-class in v1**. A `ref`/`mut` value may be
passed down and used, but not stored in a container, a struct field or a closure that
outlives the call, and not returned except as below. This is the line OCaml's locality
modes, Swift's `borrowing` parameters and Hylo draw, and it is why no named lifetimes are
needed.

| Case | Rule | Annotation |
|---|---|---|
| Borrow in a block | lives until the last use inside its scope (non-lexical, as in Rust NLL), never past the scope | none |
| Borrow for a call | `f(xs)` with `xs: ref ..` borrows for the call's duration | none |
| Region | `with Region { .. }` is a scope that owns everything born in it; references to region data are borrows of that scope; `region_result(v)` stays the one copy-out | none |
| Returning a borrow from the only borrowed parameter | `fn first(xs: ref List[T]) -> ref T`: the result borrows from `xs` | `ref` on the return |
| Returning a borrow with two or more borrowed parameters | name the source | `-> ref(xs) T` (names a parameter, as Swift's `@lifetime(borrow xs)` does) |
| Borrow stored in a struct | refused in v1. v2: a struct with a `ref` field becomes itself second-class (cannot escape the scope of its one source), like Swift's `~Escapable` | v2: `ref` on the field |
| Iteration | `for x in xs` borrows `xs` for the loop and binds `x` as `ref T` (a copy when `T` is copyable); `for x in move xs` consumes `xs` and owns each `x` | `move` only when consuming |
| Closure capturing a borrow | the closure is second-class: it may be passed to a parameter but not stored or returned. Artex lambdas already cannot capture a `var`, which keeps this small | none |
| Long-lived graphs (an ftable, a DAG) | not a borrow problem: put them in a region, or use `shared T` (§4) | `shared` |

```artex
// proposed
fn find(xs: ref List[Posting], acct: ref Str) -> ref(xs) Posting { ... }
fn each_amount(ps: ref List[Posting], k: ref (ref Posting) -> i64) -> i64 {
    var s := 0
    for p in ps { s := s + k(p) }       // p: ref Posting, valid inside one iteration
    s
}
```

**How others answer this.** Rust: named lifetimes, elision and NLL; the most expressive and
the steepest. Swift: `borrowing`/`consuming`/`inout` conventions, and `~Escapable` with
dependencies that name a parameter. Mojo: `read`/`mut`/`owned` conventions, origins inferred.
Austral: linear types and explicit borrow regions; trivial to check, verbose to write. Vale:
region borrowing plus run-time generation checks. Lobster: compile-time reference counting.
Koka/Perceus: precise counting with reuse, in-place update at count one. OCaml 5: `local` and
`unique` modes beside types. Hylo: mutable value semantics, no first-class references at all.

**What fits Artex.** Hylo and Swift conventions plus OCaml's locality idea fit best, for three
reasons:

1. They put ownership on *parameters and bindings*, the exact slot Artex's grades already
   occupy (`x: lin T`). A mode in the grade slot is invariant 2. A lifetime parameter is a new
   kind of binder.
2. Artex data is already mostly values (finding 1), and mutable value semantics is the model
   for that.
3. Regions already are Artex's "scope = lifetime" (ADR-0153), and second-class borrows reduce
   lifetimes to scopes.

From the others, take Austral's strictness for `lin` (no implicit drop), Vale's run-time
generation check for the debugging allocator (§5), and Perceus' reuse as a later native
optimisation (ADR-0153 already says so). The price is that some Rust programs (structs of
references, iterators as stored objects) are refused in v1 and must use indices, regions or
`shared`.

## 4. The three memory modes, precisely

| | Collected | Owned | Manual |
|---|---|---|---|
| Allocates | every heap value, from the tracked heap | owned values from the general allocator; region-born values from the region's arena | whatever allocator is in scope (§5); `list()` and friends use the ambient one |
| Frees | the collector, when unreachable; regions at exit | each owned value at its owner's scope end (drop); a region's arena at its exit; `shared` values when their count reaches 0 | the program: `mem_free`, `defer`, `allocator.free`, arena reset |
| Safety rests on | the collector | the ownership check | the programmer, plus the debugging allocator at run time |

**The matrix** (memory mode × ownership level):

| | `off` | `check` | `strict` |
|---|---|---|---|
| **Collected** | allowed (today with `AX_GC=1`) | allowed: stated ownership is checked, the collector still frees | allowed: everything owned. The collector still links but has little to do, so this is the path toward dropping it |
| **Owned** | **refused**: nothing would make freeing safe. The message points at Manual | allowed. Owned values are freed at scope end. Unannotated (shared) values are allocated in the innermost region, or in the never-freed process arena outside any region. They are never freed early, so they can never dangle: safe, but it can leak | allowed: safe and, apart from `shared` cycles, leak-free |
| **Manual** | **allowed, marked unsafe**: today's native default. The build receipt says "memory safety: not checked", and `AX_ALLOC=debug` is available | allowed: annotated code checked, raw frees checked by the (merged) token walk | allowed: Zig's allocators with Rust's checking. Explicit allocators, everything owned |

**Granularity.** The memory mode is per build (owner ruling, ADR-0167). Inside a build there
are three narrower settings:

- *Per scope*: `with Region { .. }` in every mode, and in Manual `with Using(a) { .. }`
  makes allocator `a` ambient (§5).
- *Per module*: a module may declare `memory manual` at its top. It may then use raw frees and
  `Ptr` arithmetic inside a Collected or Owned program. Its public signatures must carry full
  ownership annotations, and the check holds callers to them. This is Rust's "unsafe inside,
  safe API outside".
- *Per value*: an owned value inside a Collected program is ordinary. Its drop runs at scope
  end, and reclaiming it is either a free or left to the collector (same observable
  behaviour, so an optimisation choice).

**Boundaries.** Each crossing has a stated rule, in the manner of the ADR-0159 Cast.

| From → to | Rule |
|---|---|
| shared value → `ref` parameter | free: the collector (or region) keeps it alive for the call |
| shared value → owning (`aff`/`lin`) parameter | refused (as ADR-0157 refuses today); write `copy(v)` for an explicit deep copy (the `region_result` walker) |
| owned value → ungraded parameter, Collected | allowed: ownership ends there and the collector takes over (no cliff) |
| owned value → ungraded parameter, Owned | allowed only inside a region (the region becomes its owner); otherwise refused, naming the parameter |
| `shared T` → owned | `unique(s)`: a run-time check that the count is 1, otherwise a named death or `copy`. This is the only run-time uniqueness check that is cheap. Under a tracing collector uniqueness cannot be tested, so none is offered there |
| `Dyn` → `T` | the existing Cast. If the `Dyn` was owned, ownership moves with it. In Owned mode `Dyn` is an ordinary owned tagged value (fixnums copyable, heap values owned). It is never a raw word (§5) |
| owned → Manual module | by signature: `lin Ptr` hands over a block, `into_raw(x) -> lin Ptr` and `from_raw[T](p: lin Ptr) -> aff T` are the only conversions, and are legal only in `memory manual` modules |

**`shared T`** is a reference-counted, immutable-content box (Rust's `Rc`). It is the one
answer to "genuinely shared data without a collector". Its reference-count updates are elided
where ownership shows them redundant (Lobster's idea). Cycles leak, and the debugging
allocator reports them. It is v2 (stage 8), and Owned mode works without it because regions
cover most sharing.

## 5. Manual mode's surface

**Allocators as values.**

```artex
// proposed
struct Allocator {
    alloc: (Word, Word) -> Ptr,             // size, align
    resize: (Ptr, Word, Word) -> Ptr,       // may move; old pointer consumed
    free: (Ptr, Word) -> i64,
    name: Str,
}

fn general() -> Allocator                  // libc-backed malloc/free
fn arena(backing: ref Allocator) -> aff Arena          // bump; free is void; reset() frees all
fn fixed(buf: mut Bytes) -> aff Arena                  // bump inside a caller-owned buffer; no backing
fn never_free() -> Allocator                           // today's native default, named
fn debug(backing: ref Allocator) -> aff DebugAlloc     // see below

fn parse_file(path: ref Str, a: ref Allocator) -> aff Journal {
    with Using(a) {                         // list(), concat, structs below allocate from `a`
        ...
    }
}
```

Zig passes the allocator to every container constructor. Artex's builtins allocate from an
ambient context at one chokepoint (the interposed `@malloc`, ADR-0153). So the Artex form is
`with Using(a) { .. }`, which points the chokepoint at a value, plus explicit `a.alloc(..)`
for raw blocks. `Region` is then `Using(arena(..))` with automatic reset at exit. **This
narrowly reopens ADR-0153 row 1** (the `Alloc` family is closed; no user handlers): the
family stays closed as *handlers*, but its manual member takes an allocator *value* with a
fixed record shape. See §10.

**`defer`: yes, as sugar.** Today `defer` is an unbound variable [ran]. Handlers and regions
can express scope exit, but only for memory (regions) or at the price of a handler frame.
`defer e` runs `e` when the enclosing block exits by any path: normal, `break`, abort,
`try` unwinding. It desugars at parse time, like `for`, so every tier sees the same core
code. Under Owned, `defer` is rarely needed because drops do the same job. It stays useful
in Manual and in FFI code.

```artex
// proposed
fn copy_out(a: ref Allocator, n: Word) -> i64 {
    let p = a.alloc(n, 8)
    defer a.free(p, n)               // the token walk sees `p` consumed at block exit
    fill(p, n)
    checksum(p, n)
}
```

**Explicit free.** `mem_free(p)` and `a.free(p, n)` consume a `lin Ptr`. That is the jzbq.5
token discipline expressed as a grade, so `check` reports it, where today only `verify` does.

**Regions without the collector** are the arena case: `with Region` allocates from a fresh
arena whose memory returns to the backing allocator at exit. Two things are needed. The
interposer must run at `AX_GC=0`, which it does not today (finding 4). And the escape rule
must be *sound*, not best-effort (finding 3), which is the borrow rule of §3.

**The debugging allocator** (`AX_ALLOC=debug`, any mode) is the run-time counterpart of
Owned's static proof, in ADR-0167's sense:

- Each block gets a header with state (live/freed), a generation and the allocation site.
- A freed block is poisoned and quarantined (address never reused in a debug build).
- A second free is a named death. So is a free of an interior or foreign pointer.
- A load through a freed block is a named death: with page protection for large blocks, and a
  generation check at the dereference for small ones. That second case needs the debug
  deref-lowering lane ADR-0153 row 7 skipped. It is in stage 7.
- At exit, a leak report lists every live block by allocation site.

The arena header's spare word (ADR-0153) holds the generation.

**A raw-word type separate from `Dyn` (artex-l6u5).** Two types:

- `Word`: an untagged 64-bit machine word. It is copyable and has no owner. Its arithmetic
  wraps; ordered compares are unsigned with `ult`/`ugt`, and signed with `<` only after
  `word_to_int(w)`, which checks that the value fits 62 bits.
- `Ptr`: a `Word` known to be an address. `mem_alloc` returns `aff Ptr`, `mem_free` takes
  `lin Ptr`, and `load64`/`store64` take `ref Ptr`/`mut Ptr`.

Neither converts to `Dyn` implicitly. This removes the ADR-0156 special case ("raw words
count as integers") at its root: the typechecker knows which words are raw. `load64`
returns `Word`, and turning a `Word` back into a `Ptr` is `ptr_from(w)`, legal only in a
`memory manual` module. The runtime's own source (`rt.ax`, `gc.ax`, `std::sb`, `wire`) is
the first customer and would declare `memory manual`.

## 6. Interactions that will bite

**Effects and multi-shot replay.** Under replay a body re-runs from the handler's install
point. So a value that came from outside the extent and is consumed inside is consumed once
per run (ADR-0157 item 3; finding 6). In Owned mode that is a double free, not just a
repeated print. Rules:

- (a) A value *born inside* the replay extent is owned per run and dropped per run (the
  arena-per-run precedent of ADR-0153).
- (b) Inside a body that may reach a multi-shot op, an outer value may be `ref`-borrowed but
  not moved or `mut`-borrowed. This refines ADR-0157's blanket refusal, which refused any use.
  The native emitter's "mutates a value that existed before the handler was installed" test
  is the same born-outside fact, now checked instead of demoted.
- (c) The **one-shot non-tail** hole (handler unknown inside the function) is the dangerous
  one. In Owned mode a drop that runs inside any active replay extent is *deferred* to the
  extent's exit: the driver keeps a set of addresses to free, so a replayed drop adds the same
  address twice and frees it once. Outside a driver this costs one branch per drop.
- (d) Native delimited capture (ADR-0087) removes the replay problem at the root, and then
  (c) becomes unnecessary.

Abort (`try`, `gr[0..1]` ops) must run the drops of everything live on the unwound path. It
is the same elaborated drop list (below), run by the abort path.

**Closures.** A closure capturing an owned value owns it. Calling it through a `gr[1]`
parameter consumes the capture once (today's u·m rule). A closure capturing a borrow is
second-class (§3). A closure called through an ungraded function value cannot consume a
capture: refused, as today.

**Pattern matching.** `match b { Batch(txns, label) => .. }` on an owned `b` moves every
field into its binder and drops `b`'s shell. On a `ref b` the binders are borrows. Wildcard
fields are dropped. Partial moves through a field read (`let t = b.txns` on an owned `b`)
are **refused in v1**: field reads on an owned value yield a borrow (or a copy, for a
copyable field), and moving out of a field goes through `match`. This keeps drop elaboration
simple. Rust allows partial moves and pays for it in drop flags.

**Collections.** A list owns its elements.

- `push(xs: mut List[T], v: T)` moves `v` in.
- `get(xs: ref List[T], i) -> ref T` borrows. For a copyable `T` it is a plain copy, so all
  numeric code is unchanged.
- `take(xs: mut List[T], i) -> T` (swap-remove) and `pop` move out.
- `set` drops the old element.
- `keys(d: ref Dict[K, V])` returns a list of copied keys.

Today's consume-once builtin table (`gd_consume_builtin`) becomes a signature table giving
each builtin argument's mode. It is data, and it grows by evidence, as now.

**Generics.** Artex has no trait bounds [ADR: `types.md`]. A type parameter is treated as
possibly owned: generic code may borrow and move a `T`, never copy it implicitly. So
`fn first[T](xs: List[T]) -> T { get(xs, 0) }` becomes `-> ref T` under `strict`. A
`[T: copy]` bound is the one bound needed (§9, question 6).

**The two tiers.** Ownership checking is a front-end pass, so both tiers get the same
verdict for free. Drops are **elaborated into the core AST** before the tiers split: explicit
`drop(x)` calls at scope exits, on abort paths and on `break`, the way `for` desugars today.
Each tier then executes the same drops. Release functions (closing a file) are observable,
so both tiers must run them, and this makes them run at the same points. Reclaiming memory
is unobservable: native frees, and the interpreter, whose values are host-managed
(ADR-0166), treats the reclamation half of `drop` as a no-op. The ADR-0152 differential gate
holds by construction. The one observable difference is the debugging allocator's reports,
which are native-only by design.

**Proofs and ghost code.** Ghost values are not owned. A ghost mention neither consumes nor
borrows, and `old(xs)` may name a moved value. What the verifier gains:

- *Frame conditions for free.* A call that takes `xs` as `ref`, or not at all, cannot change
  `len(xs)`. That is the missing fact behind ADR-0158 §5: upper bounds on a list's length can
  now be kept across calls.
- *Content reasoning.* A uniquely owned list has no aliases, so it can be modelled as a
  mathematical sequence value. That is the precondition for giving the solver a sequence
  theory, which is today's "the solver cannot see inside lists".
- *Purity.* ADR-0161 round 3's freshness heuristic becomes a fact: an owned local is fresh by
  construction, and a function whose collection parameters are all `ref` and which performs
  no effect is pure over them.

**Concurrency.** Today's nursery runs to completion (`with n = Crib { n.spawn(f) }`,
ADR-0143), and its capability dies at scope close (ADR-0139 V3), so borrows into `spawn` are
already safe. Ownership pays off when an interleaving scheduler arrives: a task may capture
`ref` borrows whose scope encloses the nursery, `mut` borrows no sibling holds, and owned
values by move. That is Rust's scoped-threads rule, which is data-race freedom, checked by
§3 with the nursery as the borrow scope.

**FFI and hardware (invariant 6).** A device handle, a DMA buffer or a file descriptor is a
`lin` or `aff` value with a release function, and ownership transfer across the FFI is written
on the extern signature:

```artex
// proposed
extern fn c_strdup(s: ref Str) -> aff Ptr
extern fn c_free(p: lin Ptr)
extern fn dma_submit(dev: mut Device, buf: lin DmaBuf) -> lin Pending
extern fn dma_wait(p: lin Pending) -> lin DmaBuf      // the buffer comes back when the device is done
```

A new machine's resources become grades and its operations effects, without touching the
compiler core. The `lin Pending` token makes "you must wait before touching the buffer"
unforgeable.

## 7. What it buys, and what it costs

**Deterministic freeing (estimates, from `bench/results/2026-12-13-ed9cd34-adr0169.tsv`):**

| workload | no collector | collector | C -O2 | Owned (estimate) |
|---|---|---|---|---|
| closures | 1,193 MB, 1.01 s | 8 MB, 0.62 s | 8 MB, 0.05 s | ~8 MB: each stage's list is dropped when the next stage is built; time at or below the collector's, because a free per list beats a trace |
| binary_trees | 405 MB, 0.22 s | 36 MB, 0.69 s (region 11 MB, 0.13 s) | 8 MB, 0.11 s | 8-12 MB; time between region and C, since C also does a malloc/free per node |
| ledger | 91 MB, 0.11 s | 132 MB, 0.31 s | 17 MB, 0.02 s | 25-35 MB: line and token strings are dropped after parsing; the live set is the journal plus ~112k postings |
| dict_str | 534 MB | 849 MB | 68 MB | unknown: the dict's own layout dominates, and ownership does not change it |

These are estimates from live-set reasoning, not prototypes. Stage 6's gate is to measure
them.

**Inline structs and non-copying slices.** Immutable structs could already be stored inline;
ownership adds freeing that storage and makes interior pointers safe in Owned mode without
teaching a conservative collector about them. A list slice can be a view instead of a copy
exactly when it is a `ref` borrow. A `Str` view is already sound under the collector and
becomes a borrow of its parent under Owned.

**Check elision.** `for x in xs` over a `ref` borrow cannot see `len(xs)` change, so the
per-iteration bounds check is provably dead. That feeds ADR-0167's "proofs pay for
themselves".

**Annotation burden, shown on `apps/ledger/book.ax`** (`balances`, `ancestors`, `rollup`;
53 lines today). *Not compiled.*

Under `check` nothing is required, and the program checks unchanged. Writing four words buys
the verifier facts:

```artex
// proposed, `check`: four optional annotations; everything else unchanged
pub fn balances(txns: ref List[Txn]) -> aff Dict[Str, i64] {   // ref: balances cannot change txns
    let bal: Dict[Str, i64] = dict()
    var i := 0
    while i < len(txns) {
        let t: Txn = get(txns, i)                 // a borrow; the existing type annotation stays valid
        let ps: List[Posting] = t.postings
        var j := 0
        while j < len(ps) {
            let p: Posting = get(ps, j)
            insert(bal, p.account, get_or(bal, p.account, 0) + p.amount)
            j := j + 1
        }
        i := i + 1
    }
    bal
}
pub fn ancestors(acct: ref Str) -> aff List[Str] { ... unchanged body ... }
pub fn rollup(bal: Dict[Str, i64]) -> Dict[Str, i64] { ... unchanged ... }
```

Under `strict` the defaults (parameters `ref`, lets and returns owned) cover the signatures.
The burden moves to the three places where a borrowed string becomes owned data:

```artex
// proposed, `strict`: zero signature annotations, three `copy` calls
pub fn balances(txns: List[Txn]) -> Dict[Str, i64] {          // txns: ref by default
    let bal: Dict[Str, i64] = dict()                          // owned
    for t in txns {                                           // t: ref Txn
        for p in t.postings {                                 // p: ref Posting
            let old = get_or(bal, p.account, 0)               // lookup by borrowed key: no copy
            insert(bal, copy(p.account), old + p.amount)      // a dict owns its keys: COPY 1
        }
    }
    bal                                                       // moved to the caller
}

pub fn ancestors(acct: Str) -> List[Str] {
    let out: List[Str] = list()
    var i := 0
    while i < len(acct) {
        if ord(acct[i]) == 58 { push(out, copy(acct[0:i])) }  // a slice is a view: COPY 2
        i := i + 1
    }
    push(out, copy(acct))                                     // acct is borrowed: COPY 3
}

pub fn rollup(bal: Dict[Str, i64]) -> Dict[Str, i64] {
    let out: Dict[Str, i64] = dict()
    for name in keys(bal) {                                   // keys() returns owned copies
        let amt = get(bal, name)
        for a in move ancestors(name) {                       // consume the fresh list
            insert(out, a, get_or(out, a, 0) + amt)           // a is owned: moved in, no copy
        }
    }
    out
}
```

Two of the three copies (in `ancestors`) are copies today too, because slices copy. The only
new cost is `copy(p.account)` in `balances`, which Rust pays too (`.clone()`). The `while`
loops became `for` loops by choice, not necessity. The rewrite needs `insert`-by-borrowed-key
in the builtin signature table to avoid a fourth copy.

**Compile-time cost.** `ax check` on the ledger takes 0.55 s today [ran]. ADR-0153 measured
the jzbq.5 token walk at +4.7% of verify time on `emit.ax`. The ownership walk is one
abstract interpretation per function, replacing one count walk per graded parameter plus the
region walk plus the token walk. Estimate: +10-25% of `check` under `strict`, near zero
under `check`. A gate should hold it under +25%.

**Learning curve and cliff risk (invariant 1).** The path from `off` to `strict` runs one
function at a time:

- `off` → `check` changes nothing until a word is written. Each `ref`, `mut`, `aff` or `lin`
  is checked where it is written, and callers are affected only at the boundary rules of §4.
- `check` → `strict` per function: a function or module attribute `@ownership(strict)` (or a
  `ownership strict` line at the top of a module) applies strict defaults to that unit.
  Its unannotated parameters become `ref`, which only *tightens* what the function may do
  and never what its callers may pass. So opting in one function cannot break its callers.
- Flipping the build default to `strict` is then a no-op for a codebase that got there unit
  by unit. This is why §10 asks for per-unit granularity earlier than ADR-0167's "per build
  first".

The learning curve is Swift's, not Rust's: one concept of owner, two borrow words, no
lifetime variables. The hard messages are "`b` was moved at L:C" and "`xs` is borrowed by
`it` until L:C". They should always name both positions.

## 8. A staged plan

Each stage ships alone, under the self-host gate (`rebuild-native.sh` fixpoint plus
`ax-test.sh`) and the ADR-0152 differential gate.

| # | Stage | Size | Proven by |
|---|---|---|---|
| 0 | Grade words are parsed, not swallowed: `-> lin T`, `field: lin T` and unknown words in a type position are an error until stage 1 gives them meaning (finding 2). Separately, make the region walk refuse a region-born value passed to an ungraded parameter, as ADR-0157 rule 1 does for grades (finding 3) | S (days) | the `/tmp/axown` probes `e9b`, `e9e`, `esc.ax` as `grade_tests` refusals; no corpus file rejected |
| 1 | artex-ek33: grades in return types, `let lin`/`let aff`, moves through `let`, compound right-hand sides and returns; the resource environment replaces name counting in `grade.ax` | M (1-2 weeks) | ADR-0157's return hole refused; all existing AX0013 snippets give identical verdicts |
| 2 | Owned fields, `lin struct`, `match` moves, partial-move refusal | M | **the ledger batch example (§1) checks, and its double commit is refused**: the first stage where it is expressible |
| 3 | Borrows: `ref`/`mut` parameters, lexical and non-lexical scopes, `-> ref T` / `-> ref(x) T`, second-class rule; the `rgn_*` walk folds in (region = scope) | L (3-4 weeks) | `esc.ax` refused for the right reason; AX0032's pins pass as borrow errors; the ledger checks with `ref` on its read-only parameters |
| 4 | Owned containers and iteration: builtin signature table, `for .. in move`, `take`; `mt_` token walk folds in as `Ptr` grades | M | memtok_tests' 20 verdicts reproduced by `check`; a `List[aff File]` closes every file exactly once |
| 5 | Regions without the collector: interposer at `AX_GC=0`, arena freed at exit, escape soundness from stage 3 | M | **first stage that frees memory without the collector**: `r1.ax` at `AX_GC=0` falls from 214 MB to ~8 MB; region_tests at `AX_GC=0` |
| 6 | Owned mode: drop elaboration into the core AST, both tiers; deferred drops inside replay extents; abort-path drops; `--memory=owned` with `check` | L | the bench rows of §7 measured; difftier clean; a release function observed once on both tiers; a fuzz pass of owned programs under the debugging allocator finds no double free |
| 7 | Manual surface: `Word`/`Ptr` (artex-l6u5), `Allocator` values, `with Using`, `defer`, `memory manual` modules, the debugging allocator | L | rt.ax/sb/wire ported to `Word`/`Ptr` with ADR-0156's raw-word special case deleted; debug allocator catches `m2.ax`'s use-after-free and double free at run time |
| 8 | Mode boundaries and `strict`: the §4 boundary table, `shared T`, `unique()`, `@ownership(strict)` per unit, the build receipt line | M | a Collected program calling an Owned-checked module and a `memory manual` module, all three configurations green; the matrix's refused cells refuse by name |

Stages 1-4 are useful under the collector alone: they give the verifier facts and close the
grade holes. Stage 5 is the first memory win without the collector.

## 9. Open questions for the owner

1. **Borrow spelling.** `ref`/`mut` in the grade slot, or Swift's
   `borrowing`/`inout`/`consuming`? *Recommend `ref`/`mut`*: short, in the slot grades
   already use. `mut` reads correctly for lists, the only mutable data.
2. **A word for owned.** Keep `aff` as "owned, droppable", or add `own` as its alias?
   *Recommend keeping `aff`/`lin`* (one scale, already documented), and saying "owned" in
   messages.
3. **Mark borrows at call sites?** Rust writes `&mut x`. *Recommend no marks in v1*, except
   that a `mut` argument appears in the diagnostic. Revisit if reviews show confusion.
4. **What `strict` forbids beyond `check`.** *Recommend*: unannotated parameters mean `ref`;
   no implicit sharing; `Dyn` parameters own their argument (move); no `shared` without
   writing it. It should *not* forbid regions or `memory manual` modules (the receipt
   records them).
5. **Owned mode per build or per module?** *Recommend per build* (owner ruling), with
   `memory manual` modules as the only per-module exception. A per-module Owned/Collected
   split would put a collector boundary inside one binary, which is a much harder
   interposer story.
6. **A `[T: copy]` bound.** It is the first bound the language would have. *Recommend
   adding exactly this one*, in stage 4, rather than a trait system.
7. **Second-class references first?** *Recommend yes*: ship stage 3 without borrows in
   structs or stored iterators, and add the `~Escapable`-style struct only on evidence from
   real code.
8. **Ownership level granularity.** ADR-0167 starts per build. *Recommend a per-unit
   `@ownership(strict)` in stage 8* (it only tightens, so it cannot break callers). Without
   it, `check` → `strict` is a cliff.
9. **Deferred drops in replay extents, or wait for ADR-0087?** *Recommend deferred drops* as
   the stage-6 rule, so Owned mode is not blocked on native capture, and delete them when
   ADR-0087 lands.

## 10. Where I think the direction needs adjusting

- **Fix the region escape first** (finding 3). Stage 0's refusal takes days. Waiting for
  stage 3 leaves a checked use-after-free open for months.
- **"Allocators as values" conflicts with ADR-0153 row 1** (the `Alloc` handler family is
  intrinsic and closed). The design above keeps the family closed and lets its manual member
  take an allocator *value* of a fixed shape. That is still an amendment to a signed ADR and
  should be ruled on explicitly, not slipped in.
- **Owned mode is not sound with effects until replay is handled.** Under replay, a drop in
  a re-run prefix is a double free. Either the deferred-drop rule (§6) or ADR-0087 has to be
  on Owned mode's critical path. ADR-0157's "no stopgap for the replay hole" was right when
  the hole only duplicated a print. In Owned mode it frees memory twice.
- **Per-build ownership granularity contradicts invariant 1.** A user cannot reach `strict`
  incrementally if `strict` is a build switch. Per-unit opt-in should come with `strict`
  itself (question 8).
- **The compiler itself will not run in Owned `strict` any time soon.** It is built on shared
  `Dyn` dictionaries (the ftable is mutated from everywhere). Its realistic path is the one
  ADR-0153 already took: regions per phase, and stage 5 making them work at `AX_GC=0`. Owned
  mode's first customers should be new programs, the runtime's own manual code, and FFI or
  hardware code. "Lets the compiler and runtime stop leaking" (ADR-0168) is true for the
  runtime and only through regions for the compiler.
- **Move the jzbq.5 token walk into `check`** (finding 5; stage 4). Above `off`, a double
  free should fail the build. This changes `verify`'s current contract, so it needs a ruling.

## Appendix: what was run

Scratch programs are in `/tmp/axown/` (each run under `ulimit -v 6000000; timeout 60`):
`e1`-`e9` and `g1`-`g4` (grades), `r0`/`r1` and their GC twins (regions), `esc` (region
escape), `m1`/`m2` (token walk), `ms1` (replay), plus `check` and `verify --no-z3` timings on
the ledger. Benchmark numbers come from the checked-in results file. Statements about the
interpreter's region no-op, the replay driver, freshness, length bounds and the nursery come
from ADRs 0143, 0153, 0157, 0158, 0161 and 0166, and from `lib/std/region.ax`'s header.
