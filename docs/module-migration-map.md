# Module Migration Map — flat namespace → per-module scoping (ADR-0064)

**Bead:** `artex-0tb.1`. **Status:** HISTORICAL — this was the pre-migration analysis; the
migration it planned is DONE (the ilt3 flip, ADR-0098: the selfhost source is module-dialect,
with `use`/selector imports/`pub` live). The module lists below are a snapshot of the unit as it
was then and are NOT current — `artex.ax`'s actual `use` list is the authority (it now also
includes `visibility`, `resolve`, `ugrade`, `smt`, which this map predates). Kept as design
history for how the export surfaces were derived.

This map guides the per-file migration of the self-hosted compiler
(`compiler/selfhost/*.ax`) from the single flat namespace of ADR-0012 to per-module
scoping under ADR-0064: **private-by-default**, `pub` for export, qualified
`module::name`, explicit `use` imports.

For each module in the compiler **unit** it records:

- **declares** — top-level `fn`/`enum`/`type` names the module defines (count).
- **must-be-`pub`** — declared names that *other* unit modules reference; these are the
  module's export surface and must be marked `pub`.
- **external refs to qualify** — names the module uses that are *declared elsewhere*;
  each must become `module::name` (or arrive via `use`).

## Scope: the unit vs. the standalone demos

The compiler **unit** is the transitive `use`-closure of the entry `artex.ax`
(`compiler/selfhost/artex.ax`, `use` list):

> **lexer, ast, parse, eval, emit, llvm, vm, verify, acir, typeck, grade, lia** + the
> entry **artex**.

Per `ARCHITECTURE.md` §2, the earlier rungs — **`lang.ax`, `tc.ax`, `fmt.ax`,
`parser.ax`, `bc_abi.ax`** — are standalone self-hosting *demos*, kept as history, **not
part of the unit**. Other files in the directory (`clos_probe.ax`, `effects_demo.ax`,
`emit_*.ax`, `grade_demo.ax`, `mc.ax`, `proofck*.ax`, `typeck_demo.ax`) are demos/probes
outside the `use`-closure. **All of the above are excluded from this migration map** —
they should migrate separately (each is its own small unit) and are noted here only so the
later source pass does not accidentally fold them in.

## Methodology & caveats (read before acting)

- Declarations = top-level `fn`/`enum`/`type`; enum **variant constructors** (e.g.
  `AAdd`, `AR`, `PR`, `AVInt`) are treated as part of their enum's export surface — under
  a module system, `pub enum AE` should re-export its variants, so a `pub` on the enum
  covers them.
- Cross-references are computed by whole-identifier scan over each module's source **after
  stripping `//` comments and string literals** (so prose/comments do not inflate the
  graph). The naive pass without stripping badly over-counted (`eval` fan-in 9 vs. the real
  3), because names like `eval`, `emit`, `parse`, `perform` recur constantly in comments.
- **Known false positives — LOCAL VARIABLE SHADOWING.** Token-based analysis cannot
  distinguish a call to another module's function from a `let`-bound local with the same
  short name. The later source pass must ignore these spurious edges:
  - `lia::lt` ← `emit` — spurious: `emit.ax` has `let lt = len(tc)`.
  - `emit::app` ← `llvm` — spurious: `llvm.ax` has `let app = cat(...)`.
  - `grade::alt` ← `emit`, `emit::alt` — spurious: no real `alt(` call site in `emit`.
  - Treat any single-edge, short-name (≤3 char) export with skepticism; verify the call
    site before adding `pub`. The high-fan-in structural conclusions below are robust to
    this noise.
- **`main` collision.** Every module defines its own demo `main()`; only the entry's
  wins today (last-in-the-flat-table). Under modules each `main` is naturally
  module-private — leave them un-`pub`; the entry `artex::main` is the real entry. This is
  the *only* declaration-name collision across the whole unit.
- One genuine **back-edge to the entry module**: `emit.ax` (`run_compiled_file`) calls
  `artex::unit_src`. This is an upward dependency from a lower module into the driver —
  flag it in review; either `unit_src` moves down out of `artex`, or `artex::unit_src`
  must be `pub` and imported by `emit`.

## Highest fan-in modules (the dependency hubs)

Fan-in = number of *distinct other unit modules* that reference a module's exports
(functions + enum types/variants). Migrate and stabilize the top of this list first — a
churn in their export surface ripples everywhere.

| rank | module | fan-in | why it's a hub |
|-----:|--------|:------:|----------------|
| 1 | **lexer** | 8 | `lex` is the front door — every stage re-lexes source strings. |
| 1 | **ast**   | 8 | the shared vocabulary: `AE`/`AV`/`APat` + variants + token helpers used by every stage. |
| 3 | **parse** | 7 | `parse` / `parse_defs` / the `elaborate_*` pass feed every back end and checker. |
| 4 | **emit**  | 4 | bytecode emitter; `llvm` builds on its primitives, `vm` runs its output, `verify` reuses `bc1`/`bc2`. |
| 5 | eval / verify / typeck / grade | 3 | evaluator + the three front-end checkers. |
| 9 | llvm / vm | 2 | back ends; consumed narrowly. |
| 11| lia / artex | 1 | LIA discharge; the entry/driver. |
| 13| acir | 0 | leaf — a demo lowering, nothing depends on it. |

**Bottom line:** `lexer`, `ast`, and `parse` are the three modules "everything depends
on." Their `pub` surfaces (below) are the load-bearing API of the whole unit; get those
right first, then `emit`, then the checkers/back ends.

---

## Per-module tables

### lexer.ax  (declares 17 · fan-in 8)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `lex` | fn | artex, emit, eval, grade, llvm, parse, typeck, verify |
| `is_digit` | fn | artex |

**external refs to qualify:** none (lexer is a true leaf provider).

### ast.ax  (declares 19 · fan-in 8)

The shared type vocabulary. All these enums (and their variants) are cross-module.

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `AE` | enum (+ all variants `ANum`..`APerform`) | emit, eval, grade, llvm, parse, typeck, verify |
| `AV` | enum (+ `AVInt`,`AVStr`,`AVData`,`AVList`,`AVMap`,`AVClosure`) | eval; variants also in emit, llvm, typeck |
| `APat` | enum (+ `PWild`,`PVar`,`PCtor`,`PInt`,`POr`) | emit, eval, llvm, parse, typeck |
| `AArm` | enum (+ `Arm`) | emit, eval, grade, llvm, parse, typeck |
| `AP` | enum (+ `AR`) | parse, verify |
| `Et` | enum (+ `ET`) | parse, typeck |
| `Pp` | enum (+ `PR`) | parse |
| `Pq` | enum (+ `PQ`) | parse |
| `Uu` | enum (+ `U`) | grade |
| `name_of` | fn | artex, parse, typeck, verify |
| `is_id_tok` | fn | parse, verify |
| `skip_comma` | fn | parse, typeck |
| `int_value`, `str_text`, `float_text`, `is_int_tok`, `is_str_tok`, `is_float_tok`, `is_upper` | fn | parse |

**external refs to qualify:** none.

### parse.ax  (declares 95 · fan-in 7)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `parse_defs` | fn | emit, eval, grade, llvm, typeck, verify |
| `parse` | fn | artex, eval, grade, typeck |
| `elaborate_arrays` | fn | emit, eval, llvm |
| `elab`, `elaborate_fields` | fn | emit, llvm |
| `parse_expr`, `qual_end` | fn | verify |
| `skip_to_brace`, `skip_type` | fn | typeck |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `ast` | `AE`, `AP`, `APat`, `Et`, `Pp`, `Pq` + variants (`AAdd`…`APerform`, `AR`, `ET`, `PR`, `PQ`, `PWild`…`POr`, `Arm`); `name_of`, `is_id_tok`, `skip_comma`, `int_value`, `str_text`, `float_text`, `is_int_tok`, `is_str_tok`, `is_float_tok`, `is_upper` |
| `lexer` | `lex` |
| `vm` | `streq` |

### eval.ax  (declares 95 · fan-in 3)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `gather_run`, `group_members`, `group_size`, `is_lam` | fn | emit, llvm |
| `eval`, `as_i`, `str_of`, `run_program`, `run_program_str`, `run_unit_av` | fn | artex |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `ast` | `AE`, `AV`, `APat` + variants (`ANum`…`APerform`, `AVInt`…`AVClosure`, `PWild`…`POr`, `Arm`) |
| `lexer` | `lex` |
| `parse` | `parse`, `parse_defs`, `elaborate_arrays` |
| `llvm` | `fv_collect` |

### emit.ax  (declares 61 · fan-in 4)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `alloc`, `cat`, `handler_ops`, `match_is_legacy`, `member_names`, `ops_of_effect`, `pat_catchall`, `try_params` | fn | llvm |
| `app` | fn | llvm — **verify: likely spurious (local `let app`)** |
| `bc1`, `bc2` | fn | verify |
| `compile_bc` | fn | vm |
| `emit` | fn | artex |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `ast` | `AE`, `APat` + variants |
| `parse` | `elab`, `elaborate_arrays`, `elaborate_fields`, `parse_defs` |
| `eval` | `gather_run`, `group_members`, `group_size`, `is_lam` |
| `typeck` | `tc`, `tc_ok` |
| `grade` | `gd_ok`; ~~`alt`~~ (**spurious**) |
| `lexer` | `lex` |
| `lia` | ~~`lt`~~ (**spurious — local `let lt`**) |
| `artex` | `unit_src` (**back-edge into the entry — flag; move `unit_src` down or import it**) |

### llvm.ax  (declares 88 · fan-in 2)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `fv_collect` | fn | eval, verify |
| `compile_ll_checked` | fn | emit |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `ast` | `AE`, `APat` + variants |
| `emit` | `alloc`, `cat`, `handler_ops`, `match_is_legacy`, `member_names`, `ops_of_effect`, `pat_catchall`, `try_params` (+ `app` only if real) |
| `eval` | `gather_run`, `group_members`, `group_size`, `is_lam` |
| `parse` | `elab`, `elaborate_arrays`, `elaborate_fields`, `parse_defs` |
| `typeck` | `tc_ok` |
| `grade` | `gd_ok` |
| `lexer` | `lex` |
| `verify` | `parse_unit` |

### vm.ax  (declares 30 · fan-in 2)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `streq` | fn | parse, verify |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `emit` | `compile_bc` |
| `eval` | `arg0`, `perform` |

### verify.ax  (declares 38 · fan-in 3)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `vcgen_fn`, `vcgen_demo`, `vc_for`, `parse_unit` | fn | lia |
| `parse_e`, `vpred` | fn | acir |
| `vis_lint_modules` | fn | artex |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `ast` | `AE`, `AR` + arithmetic variants; `name_of`, `is_id_tok` |
| `parse` | `parse_defs`, `parse_expr`, `qual_end` |
| `emit` | `bc1`, `bc2` |
| `llvm` | `fv_collect` |
| `vm` | `streq` |
| `lexer` | `lex` |

### typeck.ax  (declares 68 · fan-in 3)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `tc_ok` | fn | artex, emit, llvm |
| `tc` | fn | emit |
| `exhaustive` | fn | emit, eval |
| `Ty` | enum (+ `TyInt`…`TyF32`) | parse |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `ast` | `AE`, `AV`, `APat`, `Et` + variants; `name_of`, `skip_comma` |
| `parse` | `parse`, `parse_defs`, `skip_to_brace`, `skip_type` |
| `lexer` | `lex` |
| `eval` | `eval` |

### grade.ax  (declares 18 · fan-in 3)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `gd_ok` | fn | artex, emit, llvm |
| `alt` | fn | emit — **likely spurious (no `alt(` call site)** |
| `usage` | fn | ast, parse |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `ast` | `AE`, `Uu` (+ `U`) + variants |
| `parse` | `parse`, `parse_defs` |
| `lexer` | `lex` |

### lia.ax  (declares 74 · fan-in 1)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `lt` | fn | emit — **spurious (local `let lt` in emit); verify before exporting** |

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `verify` | `parse_unit`, `vc_for`, `vcgen_demo`, `vcgen_fn` |
| `emit` | `emit` |
| `eval` | `gcd` |

### acir.ax  (declares 3 · fan-in 0)

**must-be-`pub`:** none — nothing in the unit depends on `acir` (it is a leaf demo
lowering; consider whether it belongs in the unit's `use` list at all).

**external refs to qualify:**

| owner module | names |
|--------------|-------|
| `parse` | `parse` |
| `verify` | `parse_e`, `vpred` |

### artex.ax  (the entry · declares 21 · fan-in 1)

**must-be-`pub`:**

| name | kind | referenced by |
|------|------|---------------|
| `unit_src` | fn | emit (**back-edge — see caveat; prefer relocating `unit_src`**) |

**external refs to qualify** (the entry imports from everything — expected):

| owner module | names |
|--------------|-------|
| `eval` | `eval`, `as_i`, `str_of`, `run_program`, `run_program_str`, `run_unit_av` |
| `parse` | `parse` |
| `lexer` | `lex`, `is_digit` |
| `emit` | `emit` |
| `typeck` | `tc_ok` |
| `grade` | `gd_ok` |
| `verify` | `vis_lint_modules` |
| `ast` | `name_of` |

---

## Migration order (suggested)

1. **ast** — settle the enum export surface (`pub enum` re-exporting variants) and the
   token-helper `pub fn`s; everything downstream qualifies against it.
2. **lexer** — trivially `pub fn lex` (+ `is_digit`), no external refs.
3. **parse** — depends only on `ast` + `lexer` (+ `vm::streq`); large but shallow.
4. **eval**, then **emit** — the evaluator and bytecode emitter.
5. **typeck / grade / verify / lia** — the checkers/discharge, layered on parse+ast.
6. **llvm / vm** — back ends.
7. **artex** — the entry; resolve the `emit → artex::unit_src` back-edge here (relocate
   `unit_src` to `emit` or a shared loader module rather than exporting from the entry).
8. **acir** — leaf; decide whether it stays in the unit.

Verify every short-name single edge (`lt`, `alt`, `app`, `cat`) against its real call
site before adding `pub`, per the caveats above.
