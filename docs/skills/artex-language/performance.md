# Performance

Numbers from `bench/README.md` (2026-12-13, shared machine, single-threaded, native typed Artex
against C `-O2`, ns per unit of work). Treat differences under ~10% as noise.

| Workload | vs C | What it is |
|---|---|---|
| floatloop, strbuild, list_sum, dict_str, enum_interp | 0.9-1.4x | float loop, `std::sb`, typed list sum, string-keyed dict, enum `match` interpreter |
| intloop, fib, strscan, binary_trees | 1.8-2.3x | tagged 63-bit integers with overflow checks; byte scanning with `ord(s[i])`; one heap cell per node |
| effect_resume | 4.9x | a tail-resumptive handler called per iteration |
| ledger (the real application) | 5.5x | parsing, structs, dicts, sorting; about 3x faster than CPython |
| closures | 20x | map/filter/fold building a list per stage, an indirect call per element |

## What compiles to tight code

- Typed integer and float arithmetic in `while`/`for` loops and tail recursion.
- `ord(s[i])`, `s[i] == "x"`, `char_at(s, i)`: no allocation (one-byte strings are constants).
- String literals and fieldless constructors (`None`, `Nil`): constants, no allocation.
- `if`/`match` statements that update `var`s, and loops with several `var`s: stack slots.
- `try ... handle`: an early exit, no allocation.
- Handlers whose clauses end in `resume(..)`: a direct call per operation.

## What allocates

- Every list, dict, struct, enum value with fields, closure, and every string built at run time
  (`+`, `concat`, `substr`, slices, `int_to_str`, `${}`).
- `map`/`filter`/`fold` build a new list per stage.
- A native build **never frees** unless built with `AX_GC=1`. Short-lived allocation in a long
  loop grows memory without bound. Options:
  - `AX_GC=1 scripts/ax build f.ax`: the conservative collector, 2-3x slower on
    allocation-heavy work (ledger 2.8x, binary_trees 3.1x).
  - `with Region { .. }` around scratch work, returning a copy made with `region_result(v)`
    (`std::region`): cheapest (binary_trees 0.6x of the no-GC time). Regions do nothing without
    `AX_GC=1` or `AX_MEMORY=manual`. An outer list or dict may grow inside one. A value built
    inside (list, dict, string, float) leaves only through `region_result`, whether returned or
    stored outward; `ax check` refuses the rest (`AX0032`) except behind indirect calls and unknown
    guards in helpers.

## What forces the interpreter (100-2000x slower)

The whole program runs on the interpreter when one effect region cannot be compiled:

- a handler clause that does work after `resume`, or resumes more than once, around a body that
  does I/O or mutates a list made before the handler;
- `resume` inside a loop in a clause body;
- a performing lambda passed to another function under `try`;
- multi-shot handlers in general (`gr[*]`).

`ax run`/`ax build` print one `note: not AOT-native — ...` line naming the cause.
`scripts/ax check --native f.ax` lists all causes (exit 0 means fully native).
`scripts/ax build --native-only f.ax` (or `AX_NATIVE_ONLY=1`) makes a fallback an error: use it
for programs that must stay fast.

## What typing buys

Little speed on most workloads (`Dyn`/typed is about 1.0x), except integer loops whose state the
compiler can prove integer (intloop: typed is 2.2x faster). Type for correctness first.

## Measuring

`/usr/bin/time -f '%e s %M KB' ./prog` on the built executable; build once with `scripts/ax build`.
Do not time `ax run` (it includes compiling). Keep sizes small and memory capped on shared
machines.
