# ADR-0186: An Array Inside Another Value Carries Its Length

- Status: **proposed** (implemented; the owner has not confirmed it)
- Date: 2026-12-24
- Refines: ADR-0128 (`e[i]`), ADR-0135 (elementwise), ADR-0136 (literals), ADR-0147 (the `$buf` box)
- Issues: artex-dgj, artex-ptv, artex-i40t

## Context

An f32 array variable is a bare pointer to its elements; the length exists only in its type. That is
fast, and it works while the static type follows the value. Inside a tuple, list, dict, struct field,
enum payload or closure result the type is often lost, and then:

- `g()[0][1]` on a `List[Vec[f32, 2]]` printed 2: the array was in ADR-0147's box
  `$buf(pointer, count, kind)` and generic indexing read the box's second field, the count.
- `t.1[1]` on an `(i64, Array[f32, 2])` died, or printed `<value>` (native) or an address
  (interpreter) when the array came from a variable.
- a typed read of an ordinary List packed the whole list again for every element.

## Decision

1. **Where the box is.** An f32 array stored inside another value, or passed where the type is `Dyn`,
   is the `$buf` box (9 has the exception). Variables, parameters and results whose declared or inferred type is an
   array hold the bare pointer, as before. The boundary pass (`typeck.ax`, `bd_*`) puts the box on.
2. **Generic operations read the box as a sequence of numbers**: `get` and `e[i]` with bounds checks,
   `get_or`, `len`, slices, `for`, `print`, `==`. Both tiers do the same.
3. **Reading one back into an array position opens the box once** (`arrf_open`): a `let`, a pattern
   variable, an operand of `+ - * /`, a typed argument, a declared array result. The count is checked
   against the declared one, and a mismatch dies by name. After that the code runs on the bare pointer.
4. **`==`** compares element by element, also between an array and a List.
5. **Region promotion** (`region_result`) copies an array inside the value; it used to refuse.
6. **A dimension that is a variable** boxes when it can be computed there from the enclosing function's
   own dimension parameters.
7. **A typed read of a List** reads the one element.
8. **A dimension nobody can infer** is a named death on the path that skips the checker
   (`axc interp-run`), not the number 0. `check` refuses such a program as before.
9. **Raw memory operations get the bare pointer.** `store_f32`, `mem_free` and the like cannot tell a box
   from uninitialized memory. An array passed to one, or to a function parameter that reaches one
   (`fn fill(c: Dyn)`, the output buffer of `matmul`), is not boxed, and one read from another value is
   opened first.

## Alternatives

- Store an ordinary List instead: every store copies and boxes each element, and the gradient code
  stores arrays in graph nodes all the time.
- A length header on every array: the bare pointer is what BLAS, `load_f32` and `std::ad` use.
- Leave declared struct and enum fields bare: a field read through a `Dyn` value, and printing the
  struct, would still have no length.

## Consequences

- Storing an array in a struct field or enum payload costs one small allocation, where it was free.
- The `check` verdicts do not change. An element of a `List[Vec[f32, 2]]` is still `Dyn` to the checker,
  so `ps[0] + ps[1]` needs a typed `let` for one side.
- `let l: List[f64] = a` for an array `a` still dies by name: an array is not a List.
- Tests: `nestlit_tests.ax`.
