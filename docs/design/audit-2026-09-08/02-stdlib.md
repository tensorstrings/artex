# Artex audit — axis 02: standard library & builtins coverage vs peer languages

Re-census at HEAD 1fe8ef9 (2026-09-08). Prior census: docs/design/completeness-census-options.md
§1.3 (2026-08-30, ADR-0149). Since then W3 landed dict-as-hash / time / rand / json / sort_by /
set / option — this report measures what a Go/Rust/Python/Swift stdlib user STILL finds missing.

Probe workspace: /tmp/artex-audit/std/ (38 probe units `p01..p31`, runner `run.sh`, viewer
`view.sh`, plus `census/` = 149 one-name `ax check` micro-units driven by `census.sh`, results in
`census.log`). Every axc invocation ran under `timeout 60` + `ulimit -v 8000000`; logs are
`<probe>.{check,run,interp}.log`. Interp tier = `compiler/target/native/axc interp-run` with
`AX_STD_DIR=lib/std` (30 of the 38 probes were run on both tiers).

## 0. Inventory (what exists)

`lib/std/` — 19 modules, 4218 lines, 273 `pub fn`, 268 of them with a `///` contract (98%):

| module | pub fns | surface |
|---|---|---|
| str | 33 | split/join/trim{,_start,_end}/replace/repeat/find/find_opt/rfind/index_of/count/contains/starts_with/ends_with/to_upper/to_lower/pad_{start,end}/lines/split_whitespace/chars/bytes/byte_at/is_{digit,alpha,alnum,space,upper,lower}/reverse/slice/parse_int |
| list | 26 | map/filter/fold/fold_until/each/find/find_opt/find_index/any/all/contains/reverse/append/flatten/flat_map/take/drop/zip/sort/sort_by/max_by/min_by/join/index_map/range_list/enumerate |
| dict | 8 | from_list/get_or/delete/update/has_key/values/fold/to_list (+ builtins dict/insert/get/has/keys/dict_copy) |
| set | 11 | empty/add/contains/size/from_list/to_list/remove/union/intersect/difference/subset (Str elements only) |
| option | 11 | Option/Result enums, is_some/is_none/is_ok/is_err/unwrap/unwrap_or/map/and_then/map_err/ok/err |
| json | 7 | parse_json -> Result, emit_json, j_get/j_at -> Option, j_str_or/j_int_or/j_bool_or |
| sb | 8 | sb_new/sb_push/sb_push_char/sb_push_i64/sb_len/sb_build/sb_join/str_repeat |
| time | 4 | now_ns/mono_ns/now_ms/mono_ms (no sleep, no formatting) |
| rand | 5 | new(seed)/next/range/float01/seeded |
| proc | 5 | proc_libc/proc_fork/proc_kill/proc_wait/proc_wait_timeout (fork only, no exec/spawn) |
| net | 12 | net_socket/listen/accept/connect{,_res}/read/write/close, poll_ready, echo helpers (TCP only) |
| vec/mat/t3 | 29 | f32 linalg pack (native-only) |
| wire | 4 | binary serialization of the value model |
| region/ad/trace/quantum | 110 | memory regions, autodiff, graph tracing, quantum sim (out of scope here) |

Builtins (eval.ax `is_builtin` + verify.ax `ub_names1..6`): len/char_at/substr/concat/ord/chr/
int_to_str/str_to_int/to_str/fstr/fval/itof/ftoi, list/push/set/get/dict/insert/has/keys/dict_copy,
index_at/slice_of/slice_from (`e[i]`, `e[a:b]`), math sqrt/cbrt/exp/log/log2/log10/pow/sin/cos/
tan/asin/acos/atan/atan2/sinh/cosh/tanh/floor/ceil/round/trunc/hypot, abs/min/max/clamp, IO
print/read_line/read_file/write_file/system/getenv/argv/sys_exit, the raw mem/sys/dlsym floor.

## 1. Gap matrix

Status legend: OK = works as a peer-language user expects; PARTIAL = exists with a caveat;
MISSING = no fn/builtin (census AX0004); SILENT = returns a sentinel/wrong value instead of an
error; CRASH = signal/abort; DIVERGE = native and interp tiers disagree. Evidence = probe file
(all under /tmp/artex-audit/std/) or census name.

### Strings

| expected op | status | evidence | tracked |
|---|---|---|---|
| split / join / trim* / replace / repeat / lines / split_whitespace | OK | p01 | — |
| find / index_of / rfind / count / contains / starts_with / ends_with | OK (find/index_of return -1 sentinel; `find_opt` is the Option twin) | p01 | ADR-0149 W2 |
| to_upper / to_lower | PARTIAL — ASCII only (`to_upper("héllo")` = `HéLLO`) | p02 | artex-msvc.36 |
| pad_start / pad_end | OK | p01 | — |
| slicing `s[a:b]`, `s[i]`, `slice` | OK (clamping) | p01 | — |
| parse int | PARTIAL — `parse_int` -> Option (good); builtin `str_to_int("abc")`=0, `"12abc"`=12, `"99999999999999999999"`=-1457092405402533889 (SILENT) | p01, p20 | NEW |
| parse float | MISSING as a std fn; builtin `fval("abc")`=0.0, `fval("2.5xyz")`=2.5 (SILENT) | p03, census parse_float/str_to_float/to_float | NEW |
| format / printf / precision (`"%.2f"`, `format("{:>8}", x)`) | MISSING — interpolation + pad only; the only precision control is `round(x*100)/100` | p03, census format/fmt/sprintf/to_fixed | census 1.3 rank 9, no bead |
| char ops ord/chr | PARTIAL — `chr(300)`=`","`, `chr(-1)`=garbage byte, `chr(0x1F600)`=space (SILENT, differs per tier), `ord("")`=0, `ord("ab")`=97 | p02, p20 | artex-msvc.36 |
| bytes / byte_at | OK | p01 | — |
| unicode: len / chars / reverse / index | PARTIAL — everything is bytes: `len("héllo")`=6, `chars("héllo")` yields 6 raw bytes, `reverse("hé")` and `"héllo"[1]` produce invalid UTF-8, `split("日本語","")` = 9 bytes | p02 | artex-msvc.36 |
| strip_prefix / strip_suffix / split_once / splitn / capitalize / center | MISSING | census | NEW (minor) |
| string `<` `==` | OK (byte-lex; `"B" < "a"` true) | p01 | — |
| string builder | OK — sb module, O(n) | p17 | — |
| `Str + Int` | refused NAMED at check (AX0005) — good | p20 | — |

### Collections — list

| expected op | status | evidence | tracked |
|---|---|---|---|
| map/filter/fold/any/all/zip/enumerate/flat_map/flatten/take/drop/reverse/append/`+` | OK | p05 | — |
| sort / sort_by / max_by / min_by | OK functionally; **sort is insertion sort O(n²): 5000 reversed ints = 683 ms** (50k would be ~70 s) | p05, p30 | NEW (perf) |
| sort of mixed-type list | DIVERGE — native `[1.5, 3, a]`, interp `[a, 1.5, 3]` (docs say "unspecified") | p06 | — |
| sum / product / min / max of a list | MISSING — `min([3,1,2])` passes check and returns 2 native / `<closure>` interp (SILENT+DIVERGE); `max([3,1,2])` returns the list | p31, census | NEW |
| first / last / head / tail / pop / insert_at / remove_at | MISSING (idioms: `xs[len-1]`, `xs[0:len-1]`, `drop`) | p19, census | NEW (minor) |
| index_of(elem) / position | MISSING — only predicate `find_index` | census | NEW (minor) |
| dedup / unique / chunk / windows / group_by / partition / unzip / transpose / zip_with | MISSING | census | NEW |
| index OOB `xs[10]`, `get(xs,10)`, `get(xs,-1)`, `[][0]` | SILENT — all return 0 | p06 | artex-bxnr.9 (set OOB no-op), receiver twin artex-bxnr.13 |
| `fold_until` | PARTIAL — protocol is a tagged pair `[continue, acc]`; a plain-int-returning callback SEGFAULTs native (interp prints 0) | p05b | artex-bxnr.13 class (get on fixnum receiver) |
| enumerate tuples | PARTIAL — `let (i, x) = e[0]` works; `t[0]`/`t[1]` on a tuple SILENTLY return 0; `p.0` is refused at check but runs in interp (DIVERGE); `for (i,x) in` misdiagnosed | p28, p28b | artex-msvc.19, msvc.7, msvc.8 |
| structural `==` on lists | OK (`[1,[2]] == [1,[2]]` true) | p06 | — |
| `concat([[1],[2]])` (Str builtin fed a list) | CRASH native SIGSEGV; interp "" | p31 | NEW — builtins take Dyn, no shape check |
| stack/queue/deque | none; list-as-stack works, `drop(q,1)` queue is O(n) per pop (5000 pops = 67 ms native; interp OOM-segfaults GC-off, times out GC-on) | p19 | artex-msvc.38 (interp GC default) |

### Collections — dict / set

| expected op | status | evidence | tracked |
|---|---|---|---|
| dict()/insert/get/has/keys, from_list/get_or/delete/update/values/fold/to_list, `d["k"]` | OK | p07 | — |
| `get(d, missing)` | SILENT 0 (use `get_or`/`has`) | p07 | — |
| `len(d)` | DIVERGE — native 3, interp 0 (set.ax header documents it; `size` walks sorted keys O(n log n)) | p07 | documented in set.ax, no bead |
| keys order | sorted, not insertion order; no unsorted/insertion-order accessor | p07 | — |
| non-Str keys | refused NAMED both tiers (ADR-0152); set.add(3) refused at check AX0005 | p07b, p08b | — |
| merge / items / remove-in-place / clear | MISSING (`delete` copies O(n)) | census | NEW (minor) |
| printing a dict | POLISH — `print(d)` renders `{3 keys}`; nested dicts, proc_wait results and JSON objects all print as `{n keys}` | p07, p13, p16 | NEW |
| set: empty/add/contains/size/union/intersect/difference/subset | OK (Str elements only) | p08 | — |
| typed numeric vec | OK — `[..] as Vec[f32, N]`, vdot/vsum/vscale/vnorm2; native-only | p21 | — |
| option/result combinators | OK core; `OptFail` effect is not `pub` (importing it is AX0007) yet `handle OptFail(c)` works unimported | p09 | artex-msvc.10 (richer combinators) |

### IO

| expected op | status | evidence | tracked |
|---|---|---|---|
| stdout print | OK (`print` = render + newline; no print-without-newline, no `println` alias) | all | — |
| stderr | MISSING — no `eprint`; only the raw `sys_write(2, ptr, n)` floor | p22, census | NEW |
| stdin read line | PARTIAL — `read_line()` works native; **EOF and an empty line are both `""`** (a blank line ends any read loop; p10 stopped at 2 of 3 numbers); **interp: `unknown fn read_line`** (DIVERGE) | p10 | NEW |
| stdin read all / read bytes | MISSING (`read_n` fixed-byte raw floor only) | census | artex-msvc.35 (streaming) |
| file read/write | OK for the happy path (`write_file` returns bytes written) | p11 | — |
| read missing file | SILENT — `""` indistinguishable from an empty file | p11 | artex-msvc.35 |
| write to bad path | SILENT 0 | p11c | artex-msvc.35 |
| `read_file` on a DIRECTORY | CRASH — returns a Str with len -1, then the next allocation aborts with a glibc malloc assertion (both tiers) | p11, p11b | NEW |
| append / exists / delete / list_dir / mkdir / rename / stat / path join/basename/dirname | MISSING | census | artex-msvc.35 |

### Process / environment / time

| expected op | status | evidence | tracked |
|---|---|---|---|
| argv(i) | OK native (OOB -> ""); **interp: `unknown fn argv`** (DIVERGE) | p12 | NEW |
| getenv | OK; missing var = "" (SILENT, no Option twin) | p12 | — |
| exit code | OK — `main`'s return IS the exit code; `sys_exit(42)` works | p12, p27 | — |
| system(cmd) | OK returns status | p11 | — |
| spawn / exec / run-and-capture / cwd / chdir / env listing | MISSING — proc has fork/wait/kill only (documented decision) | p13, census | proc.ax header (exec "deferred") |
| now/mono clocks | OK both tiers | p14 | — |
| sleep | MISSING | p26, census | NEW |
| date/time formatting, calendar | MISSING (time.ax: "no formatting, no date math") | census | NEW |

### Math / numbers

| expected op | status | evidence | tracked |
|---|---|---|---|
| floor/ceil/round/trunc/abs/min/max/clamp/pow/sqrt/hypot/atan2/log/exp/trig | OK, polymorphic int/float | p03 | — |
| int `/` `%` semantics | truncating, `-7/2`=-3, `-7%2`=-1 (C/Rust/Go style) — fine, documented in tour 05 | p04b | — |
| int division by zero | SILENT 0 native; **SIGFPE (rc 136) interp** — DIVERGE + CRASH | p04b | NEW |
| int overflow | SILENT — 63-bit fixnums wrap: `4611686018427387903 + 1` prints `-,` (garbage render), `2 * 2^62-1` = -2; literals past 2^62-1 are refused at check (AX0030, good) but arithmetic isn't | p04, p04b | NEW |
| bignum | MISSING | — | artex-v4dh.1 |
| float exponent literals `1e21`, `1.5e-7` | MISSING — lexes as `1` + identifier `e21` (AX0003 "unbound variable e21"); yet `print(1e20)` RENDERS `1e20` (print/parse asymmetry) | p03, p25 | NEW |
| float printing | POLISH — 17 significant digits (`1.0/3.0` = `0.33333333333333332`, `atan2(1,1)` = `0.78539816339744832`) vs shortest-round-trip in Go/Python/Rust | p03, p25 | NEW |
| NaN / inf | OK — `1.0/0.0`=inf, `sqrt(-1.0)`=nan, `nan != nan`; no `is_nan`/`is_inf`/constants | p03, census | NEW (minor) |
| `3.0 == 3` | false (arithmetic widens, equality does not) — surprising vs Python/JS | p03 | — |
| gcd/lcm/isqrt/ipow/signum | MISSING | census | NEW (minor) |
| bit ops | MISSING (`1 << 4` is a parse error) | p04, census | artex-v4dh.2 |
| polymorphic builtins on a wrong shape | `abs("x")`, `len(5)`: no check error; native crashed earlier in the probe, interp answers 0 | p31 | NEW (builtin arg-shape checking) |

### Rand / hashing / encoding / regex

| expected op | status | evidence | tracked |
|---|---|---|---|
| seeded PRNG, range, float01, seeded() | OK; deterministic cross-tier | p15 | — |
| shuffle / choice / sample | MISSING | census | NEW (minor) |
| hash(str), crc32, sha256, md5 | MISSING (poseidon lives in compiler/selfhost, not lib/std) | p23, census | NEW |
| base64 / hex / utf8 encode-decode | MISSING (hex is a 3-line user fn — p25) | census | NEW |
| json | OK — Result/Option-shaped, round-trips, named parse errors, both tiers | p16 | — |
| regex | MISSING | — | artex-msvc.34 |
| wire (binary) | OK | — | — |

### Errors / assertions / debugging

| expected op | status | evidence | tracked |
|---|---|---|---|
| assert / assert_eq / panic / unreachable / todo | MISSING — tests use `tests::prelude::{chk, chk_i, chk_s}`, unavailable to programs | census | NEW |
| dbg / debug-print | MISSING; `print`/`to_str` are the total renderer, but dicts render as `{n keys}` | p07 | NEW |
| type predicates (is_str/is_int/is_list/type_of) | MISSING — no way to inspect a Dyn at runtime except `match` on ctor shapes | census | NEW (minor) |
| named runtime deaths | good where they exist (dict key law, Str+Int, OOB literal) | p07b, p20, p04 | — |

## 2. Ranked gap list

Severity: BLOCKER = cannot write a normal CLI/tool program without a workaround at the raw floor;
MAJOR = a working programmer hits it weekly; MINOR = occasional; POLISH = cosmetic/consistency.
Size: S < 1 day, M = days, L = a rung/ADR.

1. **BLOCKER — stdin line reading cannot detect EOF, and no read-all.** `read_line()` returns `""`
   for both EOF and a blank line (p10 lost a line after a blank). Any filter-style tool (`cat`,
   `wc`, `sort` over stdin) is unwritable correctly. Rec: `read_line() -> Option[Str]` (or a
   `read_line_opt` twin per the W2 idiom) + `read_all() -> Str`. Also teach `read_line`/`argv`
   to the interp tier (unknown-fn today). Size S. NEW.
2. **BLOCKER — no stderr.** No `eprint`; diagnostics from user programs go to stdout. Rec: `eprint`
   builtin over `sys_write(2, ..)` (rt.ax already has the fd-2 floor). Size S. NEW.
3. **MAJOR — read_file on a directory corrupts the heap** (len = -1 Str, glibc abort on next
   alloc, both tiers); read of a missing file is `""`. Rec: clamp `sys_read < 0` to a NAMED death
   or, with msvc.35, `read_file_opt -> Result`. Size S for the crash, M for std/fs. Tracked partly
   as artex-msvc.35; crash is NEW.
4. **MAJOR — integer division by zero: silent 0 native, SIGFPE interp; fixnum overflow silently
   wraps and renders garbage (`-,`).** Rec: NAMED death on `/ 0` and `% 0` both tiers (the
   ADR-0140 loud-death doctrine already covers non-numeric operands), overflow either trap
   (checked add/mul via llvm.*.with.overflow) or document wrap in tour 05. Size S/M. NEW.
5. **MAJOR — no format/precision for floats + 17-digit float printing + no exponent literals.**
   `"${1.0/3.0}"` = `0.33333333333333332`; there is no way to say `%.2f` or width-align a float
   except `round(x*100)/100` and `pad_start(fstr(x))`; `1e-7` does not lex although `print`
   emits `1e20`. Rec: (a) shortest-round-trip rendering (Ryu/`%.17g`-then-shorten), (b)
   `fmt_fixed(x, digits)` + `fmt_width` in std/str (or a `format` mini-language), (c) lex
   exponent literals. Size M. NEW (census 1.3 rank 9 noted it; no bead).
6. **MAJOR — `sort` is O(n²) insertion sort.** 5000 elements = 683 ms; JSON/k-nucleotide-sized
   inputs become minutes. Rec: merge sort (stable, pure Artex, ~40 lines) for `sort`/`sort_by`.
   Size S. NEW (artex-foye.3 will hit it).
7. **MAJOR — list aggregates missing: sum/min/max/first/last/dedup/chunk/windows/group_by/
   partition/index_of(elem).** Worse, `min([..])`/`max([..])`/`concat([..])` pass `ax check`
   and misbehave (2 / the list itself / SEGFAULT). Rec: add the std/list fns (S) and give the
   polymorphic builtins a shape check or a NAMED runtime refusal (M). NEW.
8. **MAJOR — no std/fs** (exists/append/delete/list_dir/mkdir/rename/stat/path ops) — tracked
   artex-msvc.35; and **no sleep / date formatting** (NEW, S via the dlsym seam: `nanosleep`,
   `strftime`).
9. **MAJOR — Unicode is bytes everywhere** (`len`, `chars`, `reverse`, `s[i]`, `to_upper`, `chr`
   > 255 silently wrong) with no stated law. Tracked artex-msvc.36 (decision). Rec: at minimum
   `chars` = code points and `chr`/`ord` = UTF-8 encode/decode; make `to_upper` honest in doc.
   Size M.
10. **MAJOR — assert/panic/dbg absent from the program surface.** `tests::prelude` chk fns exist
    only for test units. Rec: `assert(cond, msg)` + `panic(msg)` builtins performing a ghost
    effect (the OptFail pattern), `dbg(x)` = eprint + return. Size S. NEW.
11. **MINOR — hashing/encoding**: no hash(str), crc32/sha256, base64/hex. Rec: std/hash (FNV-1a +
    the existing poseidon lifted) and std/enc (hex/base64). Size S/M. NEW.
12. **MINOR — dict**: `len(d)` diverges (3 native / 0 interp), no merge/items/in-place remove, keys
    always sorted (no insertion-order walk though the runtime keeps one). Size S. NEW.
13. **MINOR — process**: no exec/spawn-with-capture, cwd, env listing. Documented deferral in
    proc.ax; Size M. No bead.
14. **MINOR — tuples from enumerate**: `t[0]` silently 0, `.0` check-refused/interp-runs. Tracked
    artex-msvc.7/.19; the `[i]` silent 0 is NEW.
15. **MINOR — fold_until's tagged-pair protocol** crashes native when misused (bxnr.13 class); a
    row-honest `break_` op is "the recorded future". Size S to make it die NAMED.
16. **POLISH — `print(dict)` renders `{n keys}`** (also inside JSON `Ok(JObj({4 keys}))` and
    proc_wait results). Rec: render `{k: v, ..}` sorted. Size S. NEW.
17. **POLISH — regex** (artex-msvc.34), **bignum** (artex-v4dh.1), **bit ops** (artex-v4dh.2):
    tracked; bit ops are the one weekly hit of the three.
18. **POLISH — docs**: tour 10 still says "the runtime dict is an association list — O(n)"
    (stale since W3); no tour chapter touches stdin/argv/files (grep: read_line/read_file appear
    in no .ax/.md under docs/); `ax doc` lists private fns (`str_space`, `vmk`) and the fns of
    IMPORTED modules (is_some.. at the top of `ax doc lib/std/str.ax`), and drops all types
    (census finding, still true).

## 3. API-consistency findings

- **Sentinel-vs-Option is a two-track surface.** Every W2-era fn has an Option twin
  (`find`/`find_opt`, `index_of` -1, `parse_int` vs `str_to_int` 0, `net_connect` dict vs
  `net_connect_res`), but the OLD sentinel forms remain the builtins and the ones the tour
  teaches (`find("artex","tex") == 2`). `get` OOB/missing = 0, `getenv` missing = "",
  `read_file` missing = "", `read_line` EOF = "", `fval` bad = 0.0. A user cannot tell absence
  from a legitimately-zero/empty value in six places.
- **Naming**: `str_to_int` (builtin) vs `parse_int` (std) vs `fval` (float parse, no `parse_float`);
  `int_to_str` vs `fstr` vs `to_str`; `itof`/`ftoi` (Forth-style) beside `to_str`; `sb_*` and
  `net_*`/`proc_*` are prefix-namespaced while list/str/dict rely on module qualification —
  two naming regimes in one stdlib. `set` (builtin list-slot setter) collides with the set
  module's would-be constructor (hence `empty()`).
- **Mutation semantics vary by module**: builtin `insert`/`push`/`set` mutate in place AND return
  the subject; std/dict `delete`/`update` return a fresh copy; set `add` mutates but
  `remove` copies. The `d := insert(d, ..)` idiom the tour teaches hides the in-place mutation
  (`insert(d, "alpha", 99) == d` is true and `d` changed).
- **Booleans render as 1/0** (`print(true)` = `1`, `1 == true` = 1, `true + 1` = 2).
- **Arity/shape of builtins is unchecked**: `min([..])`, `concat([[..]])`, `abs("x")`, `len(5)`
  all pass `ax check` (params are Dyn) — the checker's named-refusal doctrine stops at the
  builtin boundary.
- **Tier parity**: check-time visibility (`OptFail` not pub) and Dyn field access (`p.0`) are
  enforced by `ax check` but the interp runs them; `argv`/`read_line` exist native-only; `len`
  of a dict and mixed sort order differ.
- **Callbacks with protocols**: `fold_until` wants `[continue, acc]`; `sort_by` wants an i64
  comparator; `each` returns its subject "because there is no Unit type" — three ad-hoc
  conventions where peers have one.
- **Closures cannot mutate captures** (`:=` is a statement, AX0018), so every accumulate-in-a-
  callback idiom must be a `fold` or a dict cell — worth a tour note.

## 4. Genuinely good

- Doc-comment discipline: 268/273 pub fns carry a `///` contract; module headers state cost
  models, tier stories, mutation laws and error codes explicitly (dict/set/sb/time/rand/net).
- Option/Result landed cleanly: `parse_json -> Result`, `j_get -> Option`, `if let`, `match`,
  `unwrap` under `try/handle` all work identically on both tiers (p09, p16).
- Named refusals where they exist are excellent: dict non-Str key (with ADR cite), `Str + Int`,
  fixnum literal ceiling (AX0030), unbound fn with "did you mean `print`?".
- Higher-order list fns are row-polymorphic (raising lambdas typecheck through `map`).
- rand is deterministic cross-tier by golden sequence; time/net/proc ride a pure-Artex dlsym
  seam (no C); net_connect refusal is a value (`Err("connect refused")`), listen/connect/close
  round-trip works in a single probe (p18) on BOTH tiers.
- String builder is O(n) and GC-correct; join/concat of 5000 pieces = 4 ms.
- Structural equality on nested lists; slicing clamps; interpolation renders every value.
- Set-as-dict veneer is honest and fast (5000 adds = 4 ms).

## 5. Counts

- Probe units: 38 (`p01`..`p31` incl. b/c variants) + 149 census micro-units = 187 `ax check`
  runs, 38 `ax run`, 30 `interp-run`.
- Missing ops (census, distinct names): 143 of 147 candidates AX0004 (controls sqrt/floor OK;
  `min`/`max`/`concat`/`len(dict)` "exist" only because Dyn params accept any shape). Distinct
  missing FAMILIES: 14 (list aggregates, dict merge/items, string format, parse_float, encoding,
  hashing, fs, stderr, stdin-all, sleep/date, spawn/exec, assert/panic/dbg, type predicates,
  bit ops/bignum/regex — the last three tracked).
- Crashes: 5 observations / 4 root causes — `fold_until` misuse SIGSEGV (native), `read_file`
  on a directory heap-corruption abort (both tiers), `concat(list)` SIGSEGV (native),
  `5 / 0` SIGFPE (interp), 5000-pop loop OOM-SIGSEGV (interp GC-off; times out GC-on).
- Silent-wrongs: 14 — fixnum overflow wrap + garbage render, `/0`=0, `str_to_int` overflow +
  partial parse, `fval` partial/garbage, `chr(300)`/`chr(-1)`/`chr(0x1F600)`, `read_file(dir)`
  len -1, list OOB = 0, dict missing = 0, tuple `t[i]` = 0, `min([..])`/`max([..])`, EOF = "".
- Tier divergences: 10 — `len(dict)`, mixed-sort order, `argv` unknown, `read_line` unknown,
  `/0` (0 vs SIGFPE), `p.0` on Dyn (check refuses/interp runs), non-pub import (same),
  `min([..])` (2 vs `<closure>`), `concat([..])` (SEGV vs ""), `chr(-1)` byte rendering.
- Already tracked: msvc.34 (regex), .35 (fs), .36 (unicode), .10 (option combinators), .7/.19
  (tuples), .38 (interp GC), v4dh.1/.2 (bignum/bits), bxnr.9/.13 (OOB/fixnum receiver).
  NEW (no bead found by `bd search`): stdin EOF/read_all, stderr, read_file(dir) crash, div-by-
  zero + overflow, float format/print/exponent literals, O(n²) sort, list aggregates + builtin
  shape checks, sleep/date, assert/panic/dbg, hashing/encoding, dict len parity + render,
  argv/read_line interp, stale tour-10 dict comment.
