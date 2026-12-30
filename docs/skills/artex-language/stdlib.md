# Standard library quick reference

The full reference is `docs/reference/stdlib.md`. This page lists what a typical program uses.
Import module functions by name: `use std::list::{map, filter}`; builtins need no import.
`Some`/`None`/`Ok`/`Err` need no import either; the `std::option` functions do.

## Builtins

| Function | Meaning |
|---|---|
| `print(v)` / `eprint(v)` | render a value and a newline to stdout / stderr (one argument only; do not end the string with `\n` yourself) |
| `to_str(v)` | the text `print` would write |
| `len(x)` | bytes of a `Str`, elements of a list |
| `get(x, i)`, `x[i]` | list element, dict value, string byte; dies if absent |
| `get_or(x, i, d)` | the same, or `d` when absent |
| `push(xs, v)` | append in place; returns the same list |
| `set(xs, i, v)` | replace in place (out of range: dies named; it never appends) |
| `list()`, `dict()` | empty list, empty dict |
| `insert(d, k, v)` / `has(d, k)` / `keys(d)` / `dict_copy(d)` | dict write (key `Str`) / membership / sorted keys / shallow copy |
| `concat(a, b)`, `a + b` | join strings |
| `substr(s, start, n)`, `s[a:b]`, `char_at(s, i)` | byte-wise string access (`char_at` past the end is `""`) |
| `ord(s)`, `chr(n)` | byte value of a one-byte string, and back |
| `int_to_str(n)`, `str_to_int(s)` | decimal text; `str_to_int("junk")` is 0 (use `std::str::parse_int`) |
| `itof(n)`, `ftoi(x)` | integer to float, float to integer (truncating) |
| `abs min max clamp` | keep integers integers |
| `sqrt pow exp log floor ceil round ...` | return floats |
| `wrapping_add`, `wrapping_sub`, `wrapping_mul` | arithmetic that wraps on purpose |
| `bool_to_int(b)` | 1 or 0 |
| `read_file(p)`, `write_file(p, s)` | whole files; `read_file` dies on a missing file |
| `read_line()` | a line of stdin (`""` at end of input and for a blank line; see `std::io`) |
| `argv(i)`, `getenv(name)` | arguments (`argv(0)` is the program; past the end `""`), environment |
| `panic(msg)`, `assert(c, msg)`, `exit(n)` | stop (101, 101, n); a failed `assert` on a comparison prints both sides |

## `std::list`

`map(xs, f)`, `filter(xs, f)`, `fold(xs, init, f)` (`f(acc, x)`), `each(xs, f)`,
`find_opt(xs, f)`, `find_index(xs, f)`, `any(xs, f)`, `all(xs, f)`, `contains(xs, x)`,
`reverse(xs)`, `append(xs, ys)` (new list; `append(xs, [])` copies), `flatten`, `flat_map`,
`take(xs, n)`, `drop(xs, n)`, `zip(xs, ys)` (pairs as 2-lists), `sort(xs)` (ascending, stable,
O(n log n)), `sort_by(xs, cmp)` (`cmp(a, b)` negative/zero/positive), `sort_by_key(xs, key)` (all
three return a new list and leave `xs` unchanged, measured), `max_by`, `min_by`,
`join(xs, sep)`, `index_map(xs, f)` (`f(i, x)`), `range_list(a, b)`, `enumerate(xs)` (tuples),
`get_opt(xs, i)`, `first(xs)`, `last(xs)`, `min_of(xs)`, `max_of(xs)` (Options), `index_of(xs, x)` (or
-1), `sum(xs)`, `product(xs)` (integers), `sum_f64(xs)`, `product_f64(xs)` (floats), `dedup(xs)`,
`group_by(xs, key)` (`(key, elements)` tuples), `partition(xs, f)`, `unzip(pairs)` (tuples of two lists),
`zip_with(xs, ys, f)`, `chunk(xs, n)`, `windows(xs, n)`, `insert_at(xs, i, x)`, `remove_at(xs, i)`.

## `std::str`

`split(s, sep)`, `join(xs, sep)`, `contains(s, sub)`, `starts_with`, `ends_with`,
`index_of(s, sub)` (or -1), `find_opt`, `rfind`, `count`, `parse_int(s) -> Option` (accepts a
leading `-`, not surrounding spaces: `trim` first), `split("a,1,2", ",")` gives 3 parts,
`trim`, `trim_start`, `trim_end`, `to_upper`, `to_lower` (ASCII), `replace(s, from, to)`,
`repeat(s, n)`, `pad_start(s, n, p)`, `pad_end`, `fmt_fixed(x, digits)` (a float with that many decimals), `lines(s)` (keeps blank lines; a trailing
newline adds no empty element), `split_whitespace(s)`, `chars(s)`,
`bytes(s)`, `is_digit`, `is_alpha`, `is_alnum`, `is_space`, `reverse(s)`.

`std::generic` has `map`, `filter`, `fold`, `sort`, `contains`, `index_of`, `dedup`, `min_of`, `max_of`
and `join_show` with real element types: use them when the element type is known, for the check then
finds a wrong element. Own types need an `instance Ord[..]`, `Eq[..]` and so on.

`std::list` and `std::str` both have `join`, `reverse`, `contains`, `index_of`: import one, or qualify
(`std::str::join(..)`), or a bare name imported from both is `AX0023`.

## `std::dict`

`from_list(pairs)`, `get_or(d, k, dflt)`, `has_key`, `delete(d, k)` (new dict), `update(d, k, f)`,
`values(d)`, `to_list(d)` (`[k, v]` pairs in key order), `fold(d, init, f)` (`f(acc, k, v)`).

## `std::option`

`is_some`, `is_none`, `is_ok`, `is_err`, `unwrap_or(o, d)`, `map(o, f)`, `and_then(o, f)`,
`map_err`, `ok`, `err`, `unwrap(o)` (performs `opt_fail` on `None`; handle with
`try { .. } handle OptFail(c) => ..`).

## Others

- `std::io`: `read_line_opt() -> Option[Str]`, `read_all()`, `read_file_opt(path)`,
  `path_exists(path)`.
- `std::sb`: string builder for long strings: `sb_new(cap)`, `sb_push(b, s)`,
  `sb_push_i64(b, n)`, `sb_build(b)`, `sb_join(xs, sep)`.
- `std::hashdict`, `std::hashset`: dict and set with keys of any type `==` compares (`hd_new`,
  `hd_insert`, `hd_get_or`, `hs_add`, `hs_has`, ...), in insertion order.
- `std::set` (string sets over dicts), `std::rand`, `std::json`.
- `std::time`: `now_ms()`, `mono_ms()`, `sleep_ms(n)`; UTC dates: `utc_from_secs(n)`, `utc_to_secs(t)`,
  `utc_iso(t)`, `utc_parse(s) -> Option`.
- `std::task`: `scope(f)`, `spawn(f)`, `group(f)`: tasks that end with their scope. They run one after the
  other, after `f`; no waiting for several things at once yet.
- `std::region`: `region(f)`, `region_result(v)`; and the `with Region { .. }` form.
- `std::prop`: seeded property tests with shrinking and replay tokens:
  `prop_check(name, gen, pred, seed)` inside a `test_*` function; generators `gen_int`, `gen_list`,
  `gen_str`, `gen_pair`, `gen_choice`, `gen_map`, ...
- `std::mc`: model checking (see the `artex-machines` skill).
