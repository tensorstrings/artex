# Standard library

The standard library is ordinary Artex source shipped in `lib/std/`. `use std::list` finds it
unless your unit root has its own `std/` directory (which then wins). Signatures are
**subject-first** (`map(xs, f)`), which is what makes the pipe `->` read well. Parameters
typed `Dyn` accept any list, dict or value; the `[E]` parameter on higher-order functions
makes them row-polymorphic (a raising callback is handled by the caller, see
[effects](effects.md)). `ax doc lib/std/list.ax` prints each function's doc comment.

`std::list` works on lists of any values. [`std::generic`](#stdgeneric) has the most used of
its functions with real types, for lists whose element type is known.

Several modules define the same name (`map`, `sort`, `fold`, `join`, `find`, `reverse`,
`contains`, `index_of`, `from_list`, `to_list`). Import the one you mean by selector, or qualify it.

**`pure fn` in the library.** Every library function that the `pure fn` check (`AX0034`,
[verification](verification.md)) accepts is declared `pure fn`, so it may be called in a
`where`, an `assert` or a lemma statement; one whose parameters and result are all `i64` or
`Bool` (`std::str::str_in`, `std::net::net_in`'s helpers) is also a term the solver reasons
about. The marker changes nothing at run time. Since the purity check follows loop
accumulators, function-typed parameters and `break` (ADR-0161, round 3), 398 of the 1133
functions (private helpers included) are pure:

| Module | pure / all | Why the others are not |
|---|---|---|
| `ad` | 65/81 | they mutate a tape or gradient record passed in (`tape_put`, `tape_id`, `rid_next`, ...), call a backward function read out of a node record (`bpull`, `badd`, `bmul`, `bscale`, `tlpull`), or build matrices and vectors through `mat_new` / `mat_tabulate` / `vec_new` (not in the pure builtin set) |
| `app` | 0/1 | it installs handlers for the system |
| `args` | 0/35 | they fill lists and dicts |
| `bytes` | 24/69 | a `Buf` is raw memory; the two readers of floats make a cell by hand |
| `dict` | 7/8 | `update` mutates the dict it is given |
| `dns` | 2/8 | names and messages are made in a buffer |
| `generic` | 4/13 | the operations of an instance may perform effects or change what they are given |
| `host` | 7/26 | they change or read the state of a `Host`, or reach the machine |
| `io` | 1/8 | reading input and files is I/O |
| `json` | 23/34 | the parser and the emitter thread an accumulator through named recursive helpers (`sj_str_go`, `sj_emit_go`, ...) that mutate it: the check follows a fresh list through loop state, not through an argument of another function |
| `hashdict` | 15/25 | `hd_insert`, `hd_remove` and `hd_update` mutate the dict; `hd_from_list` and `hd_copy` fill a fresh one through helpers that do |
| `hashset` | 6/13 | `hs_add` and `hs_remove` mutate the set; the functions that build one call them on a fresh set |
| `list` | 45/53 | `chunk`, `windows`, `insert_at`, `remove_at` stop with a `panic` on a bad size or index; `group_by` fills its groups in place; `truncate`, `clear`, `pop` change their list |
| `mat` | 6/14 | `mat_new` / `mat_tabulate` / `vec_tabulate`, the raw float stores, `getenv` / `dlopen` / `print` |
| `mc` | 9/18 | `mc_add` mutates the graph passed in (and `mc_graph`, `mc_judge_eventually`, `mc_eventually` build through it or read the clock); `mc_check_g` calls invariant predicates read out of the machine record; the report and emit functions print |
| `http` | 3/97 | they read and change a message, or write to a buffer |
| `net` | 2/67 | sockets, raw memory |
| `option` | 10/11 | `unwrap` performs `opt_fail` |
| `proc`, `region` | 0/7, 0/2 | processes, region brackets |
| `time` | 14/20 | the clock and `sleep_ms`; the date functions are pure |
| `prop` | 33/80 | a generator draws from a source that records each choice in place; the shrinker updates its state; reports print |
| `propcert` | 4/6 | they call the JSON parser or build generators |
| `quantum` | 15/27 | the simulator mutates its state record in place (`qs_put`, `qs_rand01`) |
| `rand` | 1/5 | the generator state is mutated in place; `range` prints; `seeded` reads the clock |
| `sb`, `wire` | 0/10, 0/17 | raw memory (`mem_alloc`, `tag`, `load8`, `store8`, `isfix`) |
| `set` | 5/11 | `add` mutates the set; `from_list`, `remove`, `union`, `intersect`, `difference` build their result by calling `add` on a fresh set (an argument of another function, which the check does not follow) |
| `str` | 44/44 | |
| `encoding`, `log` | 2/20, 3/15 | a `Buf` is raw memory; a log is written |
| `fs`, `fake`, `process`, `stream` | 0/39, 0/50, 0/19, 0/27 | they read, write, or change a buffer |
| `path` | 12/12 | |
| `sys` | 6/86 | system calls |
| `t3` | 5/5 | |
| `task` | 0/3 | they start and run tasks |
| `trace` | 5/11 | they mutate the trace or tape passed in, or perform `tr_matmul` |
| `vec` | 5/23 | the raw `f32` loads and stores, `mem_alloc`, `math_fail`, `print` |

What a newly pure list or string function buys: it may be called in a `where`, an `assert` or
a lemma statement, and from other pure code (`map(xs, f)` from a `pure fn` needs `f` to be a
pure function value). It does not make the solver see lists: the result of such a call is
outside the verification profile ([verification](verification.md#the-verification-profile-artex-verify-2)),
and none of the 65 newly pure functions has only `i64` / `Bool` parameters and result, so no new
function became a solver term.

```artex
// Library list functions are `pure fn` now, so a `pure fn` may call them. The lambda passed to
// `map` is checked as pure too: it may not print or mutate what it was given.
use std::list::{map, reverse}

pure fn doubled_rev(xs: List[i64]) -> Dyn {
    reverse(map(xs, fn(x) => x * 2))
}

fn main() -> i64 {
    print(doubled_rev([1, 2, 3]))
    0
}
```

*Snippet: `snippets/stdlib_11.ax`*

Output: `[6, 4, 2]`.

## Builtins (no `use` needed)

| Function | Meaning |
|---|---|
| `print(v)` | render any value and write it with a newline (a Bool shows as `true`/`false`) |
| `eprint(v)` | like `print`, to standard error |
| `len(x)` | length of a `Str` (bytes) or list |
| `get(x, i)` | list element or dict value; an index out of range or a missing key **dies** with a named error |
| `get_or(x, i, default)` | the total form of `get`: the element or value, or `default` when absent |
| `push(xs, v)` | append in place, return the same list |
| `set(xs, i, v)` | replace an element in place; an index out of range (including `len(xs)`) **dies** with a named error |
| `list_cut(xs, n)` | keep the first `n` elements, in place, and return the list; use `truncate`, `clear` and `pop` of `std::list` |
| `list()` / `dict()` | empty list / empty dict |
| `insert(d, k, v)` | set a key in place (key must be a `Str`), returns `d` |
| `has(d, k)` / `keys(d)` / `dict_copy(d)` | membership (a `Bool`) / sorted key list / shallow copy |
| `bool_to_int(b)` | `1` for `true`, `0` for `false`: the explicit `Bool` to `i64` conversion (`n != 0` goes the other way; [types](types.md)) |
| `concat(a, b)`, `a + b` | join two `Str` |
| `char_at(s, i)`, `substr(s, start, len)`, `s[i]`, `s[a:b]` | byte-wise string access |
| `ord(s)` / `chr(n)` | one-byte string to byte value / back |
| `int_to_str(n)` / `str_to_int(s)` | decimal text; `str_to_int("junk")` is `0`, and a number that an `i64` cannot hold stops the program (`std::str::parse_int` gives `None` for both) |
| `to_str(v)` | the rendering used by `print` |
| `copy(t)` / `shared(t)` / `free(t)` | a text of its own / one more owner of the same text / give a text back, in manual mode: [a text in two places](tooling.md#a-text-in-two-places) |
| `itof(n)` / `ftoi(x)` | integer to float / float to integer (truncating) |
| `abs min max clamp` | numeric, type-preserving (`abs` of the most negative `i64` dies as an overflow) |
| `wrapping_add(a, b)`, `wrapping_sub(a, b)`, `wrapping_mul(a, b)` | integer arithmetic that wraps over the 63-bit range on purpose; plain `+ - *` die on overflow ([types](types.md)) |
| `sqrt cbrt exp log log2 log10 pow sin cos tan asin acos atan atan2 sinh cosh tanh floor ceil round trunc hypot` | math, returning floats |
| `read_file(path)` / `write_file(path, text)` | whole-file I/O; `read_file` of a missing or unreadable path **dies** named (the total forms `read_file_opt` and `path_exists` are in `std::io`) |
| `read_line()` | a line of standard input; `""` for both end of input and a blank line (use `std::io`). It takes nothing past the line: a file is read in pieces, a pipe byte by byte |
| `getenv(name)` / `argv(i)` / `system(cmd)` | environment, arguments (`argv(0)` is the program; an `i` past the last argument answers `""`), shell command (returns its status) |
| `panic(msg)` / `assert(cond)` / `exit(n)` | stop with exit code 101 / 101 / `n`; a failed `assert` on a comparison prints both sides |

## `std::list`

Lists are array-backed; `get` is O(1) and `push` is amortised O(1). Every function that
returns a list returns a **new** one (the inputs are not mutated), except the three that make a list
shorter: `truncate`, `clear` and `pop`.

| Function | Meaning |
|---|---|
| `map(xs, f)` | `f` applied to each element |
| `filter(xs, f)` | elements for which `f` holds |
| `fold(xs, init, f)` | left fold: `f(f(init, x0), x1) ...` |
| `fold_until(xs, init, f)` | fold that can stop early (pair protocol; see the source) |
| `each(xs, f)` | call `f` for its effects, returns `xs` |
| `find(xs, f)` | `[found, value]` pair (`[false, 0]` if none) |
| `find_opt(xs, f) -> Option` | first match as `Some(x)` or `None` |
| `find_index(xs, f) -> i64` | index of the first match, or `-1` |
| `any(xs, f)` / `all(xs, f)` | does any / do all elements satisfy `f` |
| `contains(xs, x)` | membership by `==` |
| `reverse(xs)` | reversed copy |
| `append(xs, ys)` | `xs` then `ys`, as a new list (also the way to copy a list) |
| `flatten(xss)` / `flat_map(xs, f)` | remove one nesting level / map then flatten |
| `take(xs, n)` / `drop(xs, n)` | first `n` / all but the first `n` |
| `zip(xs, ys)` | list of `[x, y]` pairs, truncated to the shorter |
| `sort(xs)` | ascending by `<` (numbers or strings), stable, O(n log n) |
| `sort_by(xs, cmp)` | the same with `cmp(a, b)` returning negative, zero or positive |
| `sort_by_key(xs, key)` | the same, ordered by `key(x)` (a number or a `Str`); `key` is called once per element |
| `max_by(xs, cmp)` / `min_by(xs, cmp)` | extreme element as an `Option` |
| `join(xs, sep) -> Str` | the elements as text with `sep` between them; any values, O(n log n) in the length of the text |
| `index_map(xs, f)` | like `map` but `f(i, x)` |
| `range_list(a, b)` | `[a, a+1, ..., b-1]` |
| `enumerate(xs)` | list of `(index, element)` tuples |
| `get_opt(xs, i) -> Option` | `Some(x)` or `None` for an index out of range; the total twin of `get` |
| `first(xs)` / `last(xs) -> Option` | the end elements, `None` on the empty list |
| `index_of(xs, x) -> i64` | index of the first element `== x`, or `-1` |
| `sum(xs) -> i64` / `product(xs) -> i64` | of a `List[i64]`; `0` / `1` on the empty list |
| `sum_f64(xs) -> f64` / `product_f64(xs) -> f64` | of a `List[f64]`; `0.0` / `1.0` on the empty list |
| `min_of(xs)` / `max_of(xs) -> Option` | extreme element by `<`, the first of equals; `None` on the empty list |
| `dedup(xs)` | each distinct element once, where it first appeared (repeats need not be neighbours) |
| `group_by(xs, key)` | list of `(key, elements)` tuples, keys in order of first appearance |
| `partition(xs, f)` | the tuple `(those for which f holds, the others)` |
| `unzip(pairs)` | the tuple `(firsts, seconds)` of a list of pairs, `[x, y]` or `(x, y)` |
| `zip_with(xs, ys, f)` | `f(x, y)` side by side, truncated to the shorter |
| `chunk(xs, n)` | consecutive lists of `n` elements, the last one possibly shorter |
| `windows(xs, n)` | every run of `n` neighbours; none when `n > len(xs)` |
| `insert_at(xs, i, x)` / `remove_at(xs, i)` | a new list with `x` before index `i` (`i == len(xs)` appends) / without element `i` |
| `truncate(xs, n)` / `clear(xs)` | forget the elements from index `n` on / all of them, in place; the room stays, so filling the list again needs no memory |
| `pop(xs) -> Option` | take the last element off, in place: `Some(x)`, or `None` when the list is empty |

- **Bad sizes and indices.** `chunk` and `windows` with `n < 1`, and `insert_at` and `remove_at` with an
  index outside the list, stop the program with a panic that names the value.
- **Two sums.** An empty list does not know its element type, so one `sum` for both kinds would answer
  the integer `0` for an empty list of floats. A list of the wrong kind is a type error.
- **Cost.** All are O(n), except that `windows` builds `n` elements per window. `dedup` and `group_by` hash the rendered
  text of an element or key and compare with `==`, so the values that cannot be `std::hashdict` keys
  do not work there either. `insert_at` and `remove_at` copy the list: do not build a list with them.

```artex
// The three sorts: by `<`, by a key, by a comparator. All are stable and return a new list.
use std::list::{sort, sort_by, sort_by_key}

struct Emp {
    name: Str,
    age: i64,
}

fn main() -> i64 {
    print(sort([3, 1, 2]))
    print(sort(["pear", "fig", "apple"]))
    let es = [Emp(name: "Ann", age: 41), Emp(name: "Bo", age: 29), Emp(name: "Cy", age: 41)]
    // Ann stays before Cy: equal keys keep their input order
    print(sort_by_key(es, fn(e) => e.age))
    // descending age, then name
    print(sort_by(es, fn(a, b) => if a.age != b.age { b.age - a.age } else if a.name < b.name { -1 } else { 1 }))
    0
}
```

*Snippet: `snippets/stdlib_12.ax`*

Output:

```
[1, 2, 3]
[apple, fig, pear]
[Emp(Bo, 29), Emp(Ann, 41), Emp(Cy, 41)]
[Emp(Ann, 41), Emp(Cy, 41), Emp(Bo, 29)]
```

```artex
// Totals, extremes, and cutting a list up. Every function returns a new list and leaves `xs` alone.
use std::list::{sum, sum_f64, max_of, first, dedup, chunk, windows, group_by, partition, zip_with, insert_at}

fn main() -> i64 {
    let xs = [3, 1, 4, 1, 5]
    print(sum(xs))
    print(sum_f64([0.5, 0.25]))
    print(max_of(xs))
    print(first([]))
    print(dedup(xs))
    print(chunk(xs, 2))
    print(windows(xs, 4))
    print(insert_at(xs, 1, 9))
    print(zip_with(xs, [10, 20], fn(x, y) => x * y))
    let (big, small) = partition(xs, fn(x) => x > 2)
    print(big)
    print(small)
    for g in group_by(["fig", "pear", "nut", "plum"], fn(w) => len(w)) {
        let (k, words) = g
        print("${k}: ${words}")
    }
    0
}
```

*Snippet: `snippets/stdlib_16.ax`*

Output:

```
14
0.75
Some(5)
None
[3, 1, 4, 5]
[[3, 1], [4, 1], [5]]
[[3, 1, 4, 1], [1, 4, 1, 5]]
[3, 9, 1, 4, 1, 5]
[30, 20]
[3, 4, 5]
[1, 1]
3: [fig, nut]
4: [pear, plum]
```

## `std::dict`

The runtime dict is an insertion-ordered hash map: `insert`, `has` and lookup are O(1)
expected; `keys(d)` returns keys **sorted**. Keys must be `Str`; `std::hashdict`
(below) takes any other key.

| Function | Meaning |
|---|---|
| `from_list(pairs)` | build from `[k, v]` pairs (later pairs win) |
| `get_or(d, k, default)` | value or `default` when absent |
| `has_key(d, k)` | named spelling of `has` |
| `delete(d, k)` | a **new** dict without `k` |
| `update(d, k, f)` | replace an existing value by `f(value)`; absent key is a no-op |
| `values(d)` | values in `keys(d)` order |
| `to_list(d)` | `[k, v]` pairs in key order |
| `fold(d, init, f)` | `f(acc, k, v)` over entries in key order |

## `std::str`

Strings are immutable; every function returns a new `Str`. Indices and lengths count bytes
and case mapping is ASCII only.

| Function | Meaning |
|---|---|
| `split(s, sep)` / `join(xs, sep)` | split into a list / join a list |
| `contains(s, sub)`, `starts_with`, `ends_with` | substring tests |
| `index_of(s, sub)` / `find(s, sub)` | first byte index or `-1` |
| `find_opt(s, sub) -> Option` | first byte index as `Some(i)` or `None` |
| `rfind(s, sub)` / `count(s, sub)` | last index / number of occurrences |
| `parse_int(s) -> Option` | `Some(n)`, or `None` on anything that is not a decimal integer |
| `trim`, `trim_start`, `trim_end` | strip ASCII whitespace |
| `to_upper(s)` / `to_lower(s)` | ASCII case mapping |
| `replace(s, from, to)` | replace every occurrence |
| `repeat(s, n)` | `s` repeated `n` times |
| `pad_start(s, n, p)` / `pad_end(s, n, p)` | pad to length `n` with `p` |
| `lines(s)` / `split_whitespace(s)` | list of lines / of words |
| `chars(s)` / `bytes(s)` / `byte_at(s, i)` | one-byte strings / byte values / one byte |
| `is_digit`, `is_alpha`, `is_alnum`, `is_space`, `is_upper`, `is_lower` | nonempty and every byte in the class |
| `reverse(s)` | bytes reversed |
| `slice(s, a, b)` | clamped slice, what `s[a:b]` means |
| `fmt_fixed(x, digits)` | the `f64` `x` with exactly `digits` decimals |

`fmt_fixed` rounds the exact value of the float once, to the nearest; an exact tie goes to the even
digit, as in C, Python and Rust. It never writes an exponent; `digits <= 0` gives no point; `nan`,
`inf` and `-inf` ignore `digits`; a negative number that rounds to zero keeps its sign.

```artex
// A fixed number of decimals, correctly rounded, and columns.
use std::str::{fmt_fixed, pad_start}

fn main() -> i64 {
    print(fmt_fixed(2.0 / 3.0, 2))
    print(fmt_fixed(1234.5, 0))      // an exact tie goes to the even digit
    print(fmt_fixed(1.005, 2))       // the f64 written 1.005 is a little less than 1.005
    print(fmt_fixed(-0.001, 2))
    print(fmt_fixed(1.0 / 0.0, 2))
    for x in [3.5, 12.25, 100.0] {
        print(pad_start(fmt_fixed(x, 2), 8, " "))
    }
    0
}
```

*Snippet: `snippets/stdlib_18.ax`*

Output:

```
0.67
1234
1.00
-0.00
inf
    3.50
   12.25
  100.00
```

## `std::option`

`Option[T]` is `Some(T)` or `None`; `Result[T, E]` is `Ok(T)` or `Err(E)`. Both are ordinary
enums in this module, so import the constructors you use. The functions work on both.

| Function | Meaning |
|---|---|
| `is_some`, `is_none`, `is_ok`, `is_err` | tests |
| `unwrap(o)` | the value; on `None`/`Err` it performs the `opt_fail` operation (handle with `try ... handle OptFail(code)`, otherwise the program stops with a named error) |
| `unwrap_or(o, d)` | the value or `d`; never fails |
| `map(o, f)` / `and_then(o, f)` | transform the value / chain a step that returns an Option or Result |
| `map_err(r, f)` | transform the `Err` side |
| `ok(r)` / `err(r)` | `Result` to `Option` of the success / error side |

The effect row is the error channel for failures nobody should have to thread through every
return; `Option`/`Result` is for an absent or failed case that the caller handles right where it
happens.

```artex
use std::list::{map, filter, fold, reverse, take, drop, zip, any, all, contains, range_list, sort, flatten, enumerate, find_opt, join}
use std::option::{unwrap_or}

fn main() -> i64 {
    let xs = range_list(1, 6)
    print(xs)
    print(map(xs, fn(x) => x * 10))
    print(filter(xs, fn(x) => x > 2))
    print(fold(xs, 0, fn(acc, x) => acc + x))
    print(reverse(xs))
    print(take(xs, 2))
    print(drop(xs, 3))
    print(zip(xs, ["a", "b"]))
    print(any(xs, fn(x) => x > 4))
    print(all(xs, fn(x) => x > 4))
    print(contains(xs, 3))
    print(sort([3, 1, 2]))
    print(flatten([[1], [2, 3]]))
    print(enumerate(["a", "b"]))
    print(unwrap_or(find_opt(xs, fn(x) => x > 3), -1))
    print(join(["a", "b", "c"], "-"))
    0
}
```

*Snippet: `snippets/stdlib_1.ax`*

Output:

```
[1, 2, 3, 4, 5]
[10, 20, 30, 40, 50]
[3, 4, 5]
15
[5, 4, 3, 2, 1]
[1, 2]
[4, 5]
[[1, a], [2, b]]
true
false
true
[1, 2, 3]
[1, 2, 3]
[(0, a), (1, b)]
4
a-b-c
```

```artex
use std::str::{split, join, trim, to_upper, replace, starts_with, find, find_opt, parse_int, pad_start, lines, chars, repeat}
use std::option::{unwrap_or}

fn main() -> i64 {
    print(split("a,b,c", ","))
    print(trim("  hi  "))
    print(to_upper("artex"))
    print(replace("a-b-c", "-", "+"))
    print(starts_with("artex", "ar"))
    print(find("artex", "tex"))
    print(unwrap_or(find_opt("artex", "zz"), -1))
    print(unwrap_or(parse_int("42"), 0))
    print(unwrap_or(parse_int("4x2"), 0))
    print(pad_start("7", 3, "0"))
    print(lines("one\ntwo"))
    print(chars("abc"))
    print(repeat("ab", 3))
    0
}
```

*Snippet: `snippets/stdlib_2.ax`*

Output:

```
[a, b, c]
hi
ARTEX
a+b+c
true
2
-1
42
0
007
[one, two]
[a, b, c]
ababab
```

```artex
use std::option::{Some, None, Ok, Err, is_some, unwrap, unwrap_or, map, and_then, ok}
use std::str::{parse_int}

fn half(n: i64) -> Dyn {
    if n % 2 == 0 { Ok(n / 2) } else { Err("odd") }
}

fn main() -> i64 {
    print(unwrap_or(parse_int("21"), 0) * 2)
    print(is_some(parse_int("nope")))
    print(unwrap_or(map(parse_int("20"), fn(x) => x + 1), 0))
    print(unwrap_or(and_then(parse_int("5"), fn(x) => Some(x * x)), 0))
    print(half(8))
    print(half(7))
    print(unwrap_or(ok(half(7)), -1))
    match half(6) {
        Ok(v) => print("half is ${v}"),
        Err(m) => print("error: ${m}"),
    }
    // `unwrap` escalates an absent value into the effect row
    let r = try { unwrap(None) } handle OptFail(code) => -99
    print(r)
    0
}
```

*Snippet: `snippets/stdlib_4.ax`*

Output:

```
42
false
21
25
Ok(4)
Err(odd)
-1
half is 3
-99
```

## `std::generic`

The interfaces `Eq`, `Ord`, `Show` and `Hash` ([types](types.md#interfaces)), with instances for
`i64`, `f64`, `f32`, `Bool`, `Str` and lists (`Hash`: `i64`, `Bool`, `Str` and lists). Give your own
type an instance and the functions take it.

| Interface | Operations |
|---|---|
| `Eq` | `a.eq(b)` |
| `Ord` | `a.lt(b)`; by default from it `gt`, `le`, `ge` |
| `Show` | `a.show()`, a text |
| `Hash` | `a.hash()`, not negative; requires `Eq` |

| Function | Meaning |
|---|---|
| `map(xs, f)`, `filter(xs, f)`, `fold(xs, init, f)` | as in `std::list`; the result has the type `f` gives |
| `contains(xs, x)`, `index_of(xs, x)` | search by `eq`; `index_of` gives an `Option[i64]` |
| `dedup(xs)` | each element once, by `hash` and `eq` |
| `sort(xs)`, `is_sorted(xs)` | by `lt`; stable |
| `min_of(xs)`, `max_of(xs)` | an `Option`, `None` for an empty list |
| `join_show(xs, sep)` | the texts of the elements with `sep` between them |

`let xs: List[i64] = map([1, 2, 3], fn(x) => "s")` is a type error here; with `std::list::map` it is
found when an element is read. `sort` is compiled for the element type and takes less time than
`std::list::sort`: 116 ms and 175 ms for a million integers (one machine, our own backend).

## `std::set`

A set is a dict with a dummy value, so elements must be `Str` (`std::hashset`, below,
takes any other). `add` mutates the set;
`union`, `intersect`, `difference` and `remove` return fresh sets.

| Function | Meaning |
|---|---|
| `empty()` | a new empty set |
| `add(s, x)` | add `x` in place, returns `s` |
| `contains(s, x)` | membership |
| `size(s)` | number of elements |
| `from_list(xs)` / `to_list(s)` | build from a list / sorted list of elements |
| `remove(s, x)` | a new set without `x` |
| `union(a, b)`, `intersect(a, b)`, `difference(a, b)` | new sets |
| `subset(a, b)` | is every element of `a` in `b` |

```artex
use std::dict::{from_list, get_or, delete, values, to_list, fold, has_key}
use std::set::{empty, add, contains, size, union}
use std::set

fn main() -> i64 {
    let d = from_list([["a", 1], ["b", 2]])
    print(get_or(d, "a", 0))
    print(get_or(d, "z", -1))
    print(has_key(d, "b"))
    print(values(d))
    print(to_list(d))
    print(fold(d, 0, fn(acc, k, v) => acc + v))
    let d2 = delete(d, "a")
    print(keys(d2))
    print(keys(d))
    let s = add(add(empty(), "x"), "y")
    print(contains(s, "x"))
    print(size(s))
    print(std::set::to_list(union(s, add(empty(), "z"))))
    0
}
```

*Snippet: `snippets/stdlib_3.ax`*

Output:

```
1
-1
true
[1, 2]
[[a, 1], [b, 2]]
3
[b]
[a, b]
true
2
[x, y, z]
```

## `std::hashdict` and `std::hashset`: any key

`HashDict[K, V]` is a dict whose keys may be any value `==` can compare: `i64`, `Bool`, `f64`,
`Str`, tuples, lists, enums, structs, and nestings of them. `HashSet[T]` is the set over the same
table. They are separate types from the builtin dict and `std::set`, with their own functions.

| Function | Meaning |
|---|---|
| `hd_new()` | empty dict; annotate the binding to fix the types: `let d: HashDict[i64, Str] = hd_new()` |
| `hd_from_list(pairs)` | build from `(k, v)` or `[k, v]` pairs (later pairs win) |
| `hd_insert(d, k, v)` / `hd_remove(d, k)` | set / remove **in place**, return `d`; removing an absent key does nothing |
| `hd_update(d, k, f)` | replace an existing value by `f(value)` in place; absent key is a no-op |
| `hd_get(d, k)` | the value; an absent key stops the program with a panic naming it |
| `hd_get_or(d, k, default)` / `hd_get_opt(d, k) -> Option` | the total forms |
| `hd_has(d, k)` / `hd_len(d)` | membership / number of entries (O(1)) |
| `hd_keys(d)`, `hd_values(d)`, `hd_to_list(d)` | keys, values, `(k, v)` tuples, in insertion order |
| `hd_fold(d, init, f)` | `f(acc, k, v)` in insertion order |
| `hd_copy(d)` / `hd_equal(a, b)` | separate copy / same keys with equal values, in any order |
| `hs_new()`, `hs_from_list(xs)`, `hs_to_list(s)`, `hs_copy(s)` | the set's constructors; `hs_to_list` is in insertion order |
| `hs_add(s, x)` / `hs_remove(s, x)` | **in place**, return `s` |
| `hs_has(s, x)`, `hs_len(s)`, `hs_subset(a, b)`, `hs_equal(a, b)` | tests |
| `hs_union(a, b)`, `hs_intersect(a, b)`, `hs_difference(a, b)` | new sets, `a`'s order first |

- **Equality** of keys is `==` ([types](types.md)): two separately built `(1, "a")` are one key,
  `1` and `1.0` are two, `0.0` and `-0.0` are one. A `Bool` never equals an integer
  (ADR-0172), so `true` and `1` are two keys.
- **Iteration order** is insertion order, always. Overwriting keeps a key's place; removing and
  re-inserting moves it to the end. (`keys` of a builtin dict sorts instead.)
- **Cost**: insert, lookup and remove are O(1) expected in the number of entries, plus the
  rendering of the key. Keys that render alike (`1` and `"1"`, or two dicts of equal size) share a
  bucket: always told apart correctly, but many of them are slow.
- Compare with `hd_equal` / `hs_equal`, not `==`, which sees the internal table. `print` shows the
  table too; print `hd_to_list(d)`.
- **Not usable as keys**: functions, and types with their own `eq` instance (both stop the
  program with a named error at the second operation; an `eq` type nested inside a larger key can
  instead go unnoticed and be treated as different), NaN (never found again), cyclic values (hashing one
  overflows the stack), and a list or dict that you mutate after inserting it. A list literal
  starting with a float literal inside another literal, as in `(1, [0.5])`, is a raw buffer and is
  refused like a function.

```artex
use std::hashdict::{HashDict, hd_new, hd_insert, hd_get, hd_get_or, hd_get_opt, hd_has, hd_remove, hd_update, hd_len, hd_keys, hd_to_list}
use std::hashset::{hs_from_list, hs_add, hs_has, hs_to_list, hs_union, hs_difference}

enum Piece {
    Pawn,
    King(Str),
}

fn main() -> i64 {
    let names: HashDict[i64, Str] = hd_new()
    hd_insert(names, 7, "seven")
    hd_insert(names, -1, "minus one")
    print(hd_get(names, 7))
    print(hd_get_or(names, 8, "?"))
    print(hd_get_opt(names, 8))

    // tuples and enums as keys and values
    let board: HashDict[(i64, i64), Piece] = hd_new()
    hd_insert(board, (4, 0), King("white"))
    hd_insert(board, (0, 1), Pawn)
    hd_insert(board, (4, 7), King("black"))
    print(hd_get(board, (4, 0)))
    hd_remove(board, (0, 1))
    print(hd_keys(board))

    // counting by an enum key; order is first insertion
    let counts: HashDict[Piece, i64] = hd_new()
    for p in [Pawn, King("white"), Pawn, Pawn] {
        hd_insert(counts, p, hd_get_or(counts, p, 0) + 1)
    }
    hd_update(counts, Pawn, fn(n) => n * 10)
    print(hd_to_list(counts))
    print(hd_len(counts))

    let seen = hs_from_list([(1, 2), (3, 4), (1, 2)])
    print(hs_to_list(seen))
    print(hs_has(seen, (3, 4)))
    let more = hs_add(hs_from_list([(3, 4)]), (5, 6))
    print(hs_to_list(hs_union(seen, more)))
    print(hs_to_list(hs_difference(seen, more)))
    0
}
```

*Snippet: `snippets/stdlib_13.ax`*

Output:

```
seven
?
None
King(white)
[(4, 0), (4, 7)]
[(Pawn, 30), (King(white), 1)]
2
[(1, 2), (3, 4)]
true
[(1, 2), (3, 4), (5, 6)]
[(1, 2)]
```

## `std::sb`: string builder

Repeated `concat` or `+` in a loop copies the whole string every time (O(n squared)). The
builder appends in place in O(n) total. It is native-tier only (it does not run on the
interpreter).

| Function | Meaning |
|---|---|
| `sb_new(cap)` | a builder with an initial byte capacity hint |
| `sb_push(b, s)` / `sb_push_i64(b, n)` / `sb_push_char(b, code)` | append text / a decimal integer / one byte; return `b` |
| `sb_len(b)` | bytes so far |
| `sb_build(b)` | the finished `Str` (no copy) |
| `sb_join(xs, sep)` / `str_repeat(s, n)` | `join` of strings / `repeat` through a builder: one copy of each byte |

## `std::bytes`: binary data

`Bytes` never changes, as `Str` never does: reading a number from it and cutting a piece out of it copy nothing. `Buf` grows and can be
written to at any place. `be` in a name means the high byte first (networks, SQLite), `le` the low byte first (ZIP, WAV, x86).

```artex
use std::bytes::{add_str, add_u32be, add_zeros, buf, byte, cut, done, fits, set_be, to_str, u32be}

fn main() -> i64 {
    let b = buf(16)
    add_u32be(b, 0xCAFE)
    add_str(b, "hi")
    add_zeros(b, 2)
    set_be(b, 6, 513, 2)          // two bytes at place 6
    let m = done(b)               // the data moves out, `b` is empty again
    print(u32be(m, 0))
    print(to_str(cut(m, 4, 6)))
    print(byte(m, 7))
    print(fits(m, 6, 4))          // ask before a read whose place comes from the data
    0
}
```

```text
51966
hi
1
false
```

| `Bytes` | Meaning |
|---|---|
| `from_str(s)` / `to_str(b)` | the bytes of a text / the bytes as a text; no copy, no check |
| `size(b)`, `byte(b, at)`, `find_byte(b, x, from)` | length / one byte / place of the first `x`, or -1 |
| `cut(b, from, to)` | a piece, without a copy; both ends are moved inside, as in `s[a:b]` |
| `fits(b, at, n)` | are there `n` bytes from `at` on |
| `u16be u16le u32be u32le`, `i16be i16le i32be i32le` `(b, at)` | 2 or 4 bytes as a number, without and with a sign |
| `ube(b, at, n)` / `ule(b, at, n)` / `signed(x, bits)` | `n` bytes (0 to 7) / the low bits of `x` as a signed number |
| `i64be i64le u64be u64le` `(b, at) -> Option[i64]` | 8 bytes; `None` when the number needs more than the 63 bits of an `i64` |
| `f64be` / `f64le` `(b, at)` | 8 bytes as a float |

| `Buf` | Meaning |
|---|---|
| `buf(room)` / `buf_of(bytes)` | empty, with room to start with / with a copy |
| `done(b) -> Bytes` | the content; no copy, and `b` is empty and can be used again |
| `add(b, bytes)`, `add_str`, `add_byte`, `add_zeros(b, n)` | add at the end; all return `b` |
| `add_u16be add_u16le add_u32be add_u32le add_i64be add_i64le add_f64be add_f64le` `(b, x)`, `add_be(b, x, n)`, `add_le(b, x, n)` | add a number |
| `set_byte(b, at, x)`, `set_be(b, at, x, n)`, `set_le`, `set_bytes(b, at, bytes)`, `move(b, from, to, n)` | write over what is there |
| `buf_size(b)`, `buf_byte(b, at)`, `buf_be(b, at, n)`, `buf_le`, `buf_cut(b, from, to)` | read; `buf_cut` copies |
| `buf_room(b)` | how many bytes it can hold before it must grow |
| `keep(b, n)` / `clear(b)` / `release(b)` | drop all after the first `n` bytes / all, and keep the room / all, and give the memory back |

A place outside of the data and a number that does not fit its bytes are mistakes of the program and stop it. Reading four bytes takes about 5 ns,
adding a byte 4 to 7 ns.

## `std::bits`, `std::sha`

The operators `& | ^ << >> ~` are part of the language ([lexical](lexical.md#operators)). An `i64` has 63 bits.

| Function | Meaning |
|---|---|
| `bits::shr_zero(x, n)` | shift right with zeros from the left |
| `bits::count_ones(x)` / `trailing_zeros(x)` | how many bits are 1 / how many are 0 below the lowest 1 (63 for 0) |
| `bits::bit_length(x)` | how many bits it takes to write `x`; 63 for a negative number |
| `bits::low32(x)` / `rotl32(x, n)` / `rotr32(x, n)` | the low 32 bits / turned left / turned right, `n` in 0..32; the contract says 0 to 4294967295 |
| `sha::sha256(s) -> Str` | the SHA-256 of the bytes of `s` as 64 hexadecimal digits, as `sha256sum` prints it |
| `sha::sha256_raw(s) -> Str` | the same as 32 bytes |
| `sha::sha_new()` / `sha_add(h, s)` / `sha_hex(h)` / `sha_raw(h)` | a hash in pieces, for what does not fit in memory. `h` is a value: `sha_add` answers a new one, and the old one stays as it was |
| `sha::hmac_sha256(key, s) -> Str` | HMAC (RFC 2104): 32 bytes that only someone with the `key` can make |

For a `Bytes`, write `sha256(to_str(b))`; that copies nothing. SHA-256 uses the instructions of the CPU where it has them (ADR-0286), and is then as fast as OpenSSL for long texts.

```artex
use std::bits::{count_ones, rotl32}
use std::sha::{sha256}

fn main() -> i64 {
    let flags = 1 << 3 | 1 << 1
    print(flags & 2 != 0)
    print(flags ^ 2)
    print(count_ones(flags))
    print(rotl32(0x8000_0001, 4))
    print(sha256("abc"))
    0
}
```

```text
true
8
2
24
ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
```

## `std::rand`, `std::time`

| Function | Meaning |
|---|---|
| `rand::new(seed)` | a deterministic generator (same seed, same stream) |
| `rand::next(g)` | next draw in `[0, 2147483562)`; advances `g` in place |
| `rand::range(g, lo, hi)` | uniform integer in `[lo, hi)` |
| `rand::float01(g)` | float in `[0.0, 1.0)` |
| `rand::seeded()` | a generator seeded from the clocks (native only) |
| `time::now_ns()` / `now_ms()` | wall-clock time since the Unix epoch |
| `time::mono_ns()` / `mono_ms()` | monotonic clock for measuring elapsed time |
| `time::sleep_ms(n)` | wait at least `n` milliseconds (`n <= 0`: not at all); returns `0` |
| `time::utc_from_secs(secs)` / `utc_from_ns(ns)` | the `UtcTime` that long after the Unix epoch; negative is before it |
| `time::utc_to_secs(t)` / `utc_to_ns(t)` | back to seconds (drops `nano`) / nanoseconds (years 1824 to 2115) |
| `time::utc_iso(t) -> Str` | ISO 8601, `2026-12-27T09:05:00Z`, with 3, 6 or 9 decimals when `nano` is not 0 |
| `time::utc_parse(s) -> Option` | the `UtcTime` of an ISO 8601 text, or `None` |

```artex
use std::sb::{sb_new, sb_push, sb_push_i64, sb_len, sb_build}
use std::rand::{new, next, range}
use std::time::{mono_ns}

fn main() -> i64 {
    let b = sb_new(16)
    sb_push(b, "n = ")
    sb_push_i64(b, 42)
    sb_push(b, "!")
    print(sb_build(b))
    print(sb_len(b))
    // a seeded generator is deterministic
    let g = new(7)
    let h = new(7)
    print(next(g) == next(h))
    let r = range(g, 10, 20)
    print(r >= 10 && r < 20)
    let t0 = mono_ns()
    print(mono_ns() >= t0)
    0
}
```

*Snippet: `snippets/stdlib_5.ax`*

Output:

```
n = 42!
7
true
true
true
```

### Dates

`UtcTime` has the fields `year month day hour minute second nano`. Dates are UTC only, in the present
(Gregorian) calendar extended to every year: year 0 is 1 BC, and earlier years are negative. As in Unix
time there are no leap seconds. The date functions are pure integer code, with no time zone database.

- **Out-of-range fields carry** in `utc_to_secs` and `utc_to_ns` (month 13, day 40, minute -1), so
  `utc_from_secs(utc_to_secs(t))` puts a computed date in order.
- **`utc_parse`** reads `2026-12-27` (midnight), or a date, `T`, `09:05`, optional seconds and fraction, and
  an offset, which is required: `Z`, `+02:00` or `+02`. The result is in UTC. A time without an
  offset, a date that does not exist, second 60, hour 24 and spaces are `None`.
- Years outside 0 to 9999 are written and read with a sign: `-0044-03-15`, `+12026-01-01`.

```artex
// UTC dates: from seconds to a date and back, text in and out, and date arithmetic by carrying.
use std::time::{UtcTime, sleep_ms, utc_from_secs, utc_iso, utc_parse, utc_to_secs}

fn main() -> i64 {
    let t = utc_from_secs(1709210096)
    print(utc_iso(t))
    print(t.year)
    print(utc_iso(utc_from_secs(-1)))
    // an offset is converted to UTC; a time without one is refused
    if let Some(u) = utc_parse("2024-03-01T01:30:00.5+02:00") { print(utc_iso(u)) } else { 0 }
    print(utc_parse("2024-03-01T01:30:00"))
    print(utc_parse("2023-02-29"))
    // 30 days later: the day may run past the month, and is put in order on the way back
    let later = UtcTime(year: t.year, month: t.month, day: t.day + 30, hour: 0, minute: 0, second: 0, nano: 0)
    print(utc_iso(utc_from_secs(utc_to_secs(later))))
    sleep_ms(5)
    0
}
```

*Snippet: `snippets/stdlib_17.ax`*

Output:

```
2024-02-29T12:34:56Z
2024
1969-12-31T23:59:59Z
2024-02-29T23:30:00.500Z
None
None
2024-03-30T00:00:00Z
```

## `std::json`

`parse_json(s)` returns `Ok(Json)` or `Err(message)`; malformed input never crashes. `Json` is
`JNull | JBool(i64) | JInt(i64) | JFloat(f64) | JStr(Str) | JArr(list) | JObj(dict)`.

| Function | Meaning |
|---|---|
| `parse_json(s) -> Result` | parse exactly one JSON value |
| `emit_json(j) -> Str` | compact text; object keys are sorted |
| `j_get(j, key) -> Option` / `j_at(j, i) -> Option` | object field / array element |
| `j_str_or(j, d)`, `j_int_or(j, d)`, `j_bool_or(j, d)` | typed extraction with a default |

Integers beyond the 63-bit range are refused with a message rather than wrapped.

```artex
use std::json::{parse_json, emit_json, j_get, j_int_or, j_str_or, JInt, JStr, JArr, JNull}
use std::option::{Ok, Err, unwrap_or}

fn main() -> i64 {
    match parse_json("{\"name\": \"artex\", \"n\": 3, \"tags\": [1, 2]}") {
        Ok(j) => {
            print(j_str_or(unwrap_or(j_get(j, "name"), JNull), "?"))
            print(j_int_or(unwrap_or(j_get(j, "n"), JNull), 0))
            print(emit_json(j))
        },
        Err(m) => print("parse error: ${m}"),
    }
    print(emit_json(JArr([JInt(1), JStr("two"), JNull])))
    match parse_json("{oops") {
        Ok(j) => print("?"),
        Err(m) => print("error: ${m}"),
    }
    0
}
```

*Snippet: `snippets/stdlib_6.ax`*

Output:

```
artex
3
{"n":3,"name":"artex","tags":[1,2]}
[1,"two",null]
error: expected '"' (object key) at byte 1
```

## `std::io`

| Function | Meaning |
|---|---|
| `read_line_opt() -> Option[Str]` | one line of standard input: `None` at end of input, `Some("")` for a blank line |
| `read_all() -> Str` | all of standard input |
| `read_file_opt(path) -> Option[Str]` | the file's text as `Some`, or `None` when it cannot be read; the total twin of `read_file` |
| `path_exists(path) -> Bool` | whether the path exists |

```artex
use std::io::{read_line_opt, read_all}
use std::option::{Some, None}

// reads stdin to the end, counting lines (try: printf 'a\n\nb\n' | ./stdlib_7)
fn main() -> i64 {
    var n := 0
    var more := true
    while more {
        match read_line_opt() {
            Some(line) => { n := n + 1 },
            None => { more := false },
        }
    }
    print("lines: ${n}")
    0
}
```

*Snippet: `snippets/stdlib_7.ax`*

Built and run with `printf 'a\n\nb\n' | ./stdlib_7` it prints `lines: 3`; with empty input,
`lines: 0`.

Missing-file handling, with the dying and the total form side by side:

```artex
// read_file on a missing path dies named.
fn main() -> i64 {
    print("reading")
    print(read_file("/no/such/file.txt"))
    0
}
```

*Snippet: `snippets/stdlib_9_die.ax`*

`ax run` output (exit status 1):

```
reading
error: read_file: cannot open `/no/such/file.txt` - no such file or not readable; read_file_opt(path) in std::io is the total form (ADR-0154 F2)
 --> docs/reference/snippets/stdlib_9_die.ax:4:11
  |
4 |     print(read_file("/no/such/file.txt"))
  |           ^
```

```artex
// The total forms for files: path_exists and std::io::read_file_opt.
use std::io::{path_exists, read_file_opt}

fn main() -> i64 {
    print(path_exists("/no/such/file.txt"))
    print(read_file_opt("/no/such/file.txt"))
    0
}
```

*Snippet: `snippets/stdlib_10.ax`*

Output:

```
false
None
```

## `std::region`

| Function | Meaning |
|---|---|
| `region(f)` | run `f()`; memory allocated meanwhile is released when `f` returns |
| `region_result(v)` | copy a heap value so it can leave the region |

`AX0032` rejects a block whose value is allocated in the region: a list, a dict, a built string
such as `"n = ${n}"`, a float, or a constructor with fields, whether written there or returned by a
function the block calls. One such path is enough. Integers, Booleans, string literals and
constructors without fields may leave.
It also rejects `stash(outer, xs)` when `xs` was allocated in the region and
the named helper stores it in the pre-existing `outer` container. This check
follows forwarding calls, helpers that return a parameter or a fresh cell,
and straight-line stores such as `fn stash(o) { push(o, list(1))  0 }`.
For `if on { push(o, list(1)) }`, the checker follows a known Boolean
argument through named calls and local bindings. Calling the helper with
`false` leaves the store inactive. Use `region_result(xs)` to copy the
value out, or keep both containers inside the region.

A list or dict from outside may grow inside a region: `push(outer, 7)` and
`insert(outer, "k${i}", 7)` are fine, because only the stored value has to outlive the region.

A `with Region { }` block may assign a `var` from outside. A value made in the block is copied out before
the memory is released, so no `region_result` is needed:

```
var last := [0]
for i in 0..n { with Region { let t = [i, i * i]  last := t  0 } }
```

A value from outside is not copied, and two names for one list stay two names for one list. A closure or
a raw buffer made in the block cannot be assigned to an outer `var`: `AX0032` names the variable.
`rows := push(rows, [i])` is rejected as a store into `rows`; write `push(rows, region_result([i]))`.

The check can miss a store of a helper's own allocation behind an unknown guard, an
indirect call, or a reference extracted from another container.
Keep region allocations local even when the checker accepts the program.

```artex
use std::region::{region, region_result}

fn main() -> i64 {
    // scratch allocation inside a region is freed when the region ends;
    // only a small value (an integer) leaves it
    let total = region(fn() => {
        var i := 0
        var s := 0
        while i < 100 {
            let tmp = [i, i * 2]
            s := s + get(tmp, 1)
            i := i + 1
        }
        s
    })
    print(total)
    // to carry a heap value out, promote it
    let kept = region(fn() => region_result([1, 2, 3]))
    print(kept)
    0
}
```

*Snippet: `snippets/stdlib_8.ax`*

Output:

```
9900
[1, 2, 3]
```

## `std::mc`: model checking

A bounded explicit-state model checker for state machines written as ordinary Artex: initial
states, `next(s)` returning the list of successor states, and `[name, pred]` invariants. See
[verification](verification.md#model-checking-stdmc) for the verdicts and a worked example.

| Function | Meaning |
|---|---|
| `mc_check(inits, next, invs, opts)` | explore breadth-first; one `McResult` per invariant (`HOLDS`, `VIOLATED` with a shortest trace, or `BOUND`), plus `deadlock` when `opts.deadlock` |
| `mc_eventually(inits, next, name, p, opts)` | "eventually `p`" on every run (no fairness); a violation is a lasso (`loop_at`) or a dead end |
| `mc_opts()` / `McOpts(max_states:, max_depth:, max_ms:, deadlock:)` | the caps (defaults 100000 states, depth 1000, 60 s, no deadlock check); `max_ms: 0` turns the clock off |
| `mc_graph(inits, next, opts)` then `mc_check_g(g, invs, deadlock)`, `mc_judge_eventually(g, name, p)`, `mc_judge_deadlock(g)` | one exploration, several judgements |
| `mc_report(results)` / `mc_line(r)` | print verdicts and traces (returns the number of violations) / one verdict line |
| `mc_emit(results, render)` / `mc_emit_states(g, render)` | tab-separated output for tools |

## `std::prop`: property testing

A property test states a fact about every input, tries it on inputs generated from a seed, and
reduces a failure to a small one. It needs no handler and no change to `ax test`.

```artex
// A property test: the inputs are generated from a seed, and a failure is minimized.
//   scripts/ax test docs/reference/snippets/stdlib_14.ax
use std::list::{any}
use std::prop::{gen_list, gen_int, prop_check, prop_holds, prop_pin}

// the bug: a list of negative numbers has no element above the starting 0.
fn largest_from_zero(xs: Dyn) -> i64 {
    var m := 0
    for x in xs { m := max(m, x) }
    m
}

fn largest(xs: Dyn) -> i64 {
    var m := get(xs, 0)
    for x in xs { m := max(m, x) }
    m
}

fn lists() -> (Dyn) -> Dyn { gen_list(1, 8, gen_int(-1000, 1000)) }

fn test_largest_from_zero_is_an_element() -> i64 {
    prop_check("largest is an element", lists(), fn(xs) => any(xs, fn(x) => x == largest_from_zero(xs)), 42)
}

fn test_largest_is_an_element() -> i64 {
    prop_check("largest is an element", lists(), fn(xs) => any(xs, fn(x) => x == largest(xs)), 42)
}

// the token printed by the failure above, kept as a regression test of the fixed function.
fn test_all_negative_list_stays_fixed() -> i64 {
    prop_pin("prop1/largest%20is%20an%20element/false//42/1.1.0.0/1318459354", "largest is an element", lists(), prop_holds(fn(xs) => any(xs, fn(x) => x == largest(xs))))
}
```

*Snippet: `snippets/stdlib_14.ax`*

`scripts/ax test docs/reference/snippets/stdlib_14.ax` prints (exit status 1, because the first
property is false):

```
  PASS test_all_negative_list_stays_fixed
    FAIL: property `largest is an element`: false (case 3, 51 shrinking runs)
      counterexample: [-1]
      replay: AX_PROP_REPLAY='prop1/largest%20is%20an%20element/false//42/1.1.0.0/1318459354'
  FAIL test_largest_from_zero_is_an_element
  PASS test_largest_is_an_element
  2 passed, 1 failed
```

To run just that input again, in any process and on either tier, set the variable to the token:

```
AX_PROP_REPLAY='prop1/largest%20is%20an%20element/false//42/1.1.0.0/1318459354' scripts/ax test docs/reference/snippets/stdlib_14.ax
```

Properties with another name run as usual. A malformed token fails every property.

| Function | Meaning |
|---|---|
| `prop_check(name, g, pred, seed) -> i64` | 100 cases of a Bool predicate: `0`, or `1` after printing the failure |
| `prop_test(name, g, judge, opts) -> i64` | the same with a judge and options |
| `prop_pin(token, name, g, judge) -> i64` | a permanent regression: `0` while the recorded input passes; `1` when it fails again or the token no longer fits the generator |
| `prop_find(name, g, judge, opts) -> PropResult` | run and minimize without printing: `.verdict` (`"PASSED"` or `"FAILED"`), `.id`, `.value`, `.choices`, `.token`, `.cases`, `.shrinks`, `.complete` |
| `prop_replay(token, name, g, judge) -> Result` | `Ok(PropResult)` or `Err(PropError)` |
| `prop_adopt(name, g, judge, choices, opts) -> Result` | start from known choices and minimize |
| `prop_holds(pred)` | a judge from a Bool predicate; its failure identity is `"false"` |
| `prop_opts(seed)` / `PropOpts(seed:, cases:, max_shrinks:, tier:, announce:)` | defaults: 100 cases, 5000 shrinking runs, tier `""`, no announcing |
| `prop_encode(t)` / `prop_decode(text) -> Result` / `prop_error(e)` | tokens as text / read one / a `PropError` as text |
| `prop_build(g, choices) -> Result` / `prop_samples(g, seed, n)` | the value of a choice sequence / the sequences of `n` random cases, for feeding the same inputs to something else |

A **judge** is `fn(value) -> Str`: `""` when the property holds, otherwise a short stable name of
the failure. Shrinking only accepts inputs that fail with the same name, so give different
failures different names.

| Generator | Value | Shrinks toward |
|---|---|---|
| `gen_int(lo, hi)` | integer, **both ends included** | 0, or the end nearest 0 |
| `gen_bool()` | Bool | `false` |
| `gen_str(alphabet, min, max)` | string of `min` to `max` bytes of `alphabet` (`prop_ascii()` is printable ASCII) | short, early characters |
| `gen_list(min, max, g)` | list | short, simple elements, ordered |
| `gen_pair(a, b)` / `gen_seq(gs)` | tuple / list with one value per generator | each part |
| `gen_elem(xs)` / `gen_choice(gs)` / `gen_weighted([[w, g], ..])` | one of the values / of the generators / with weights | the fewest choices, then the first |
| `gen_const(v)` / `gen_map(g, f)` / `gen_bind(g, f)` | a constant / `f(value)` / the generator `f(value)` | through `g` |
| `gen_rec(label, depth, leaf, step)` | nested values; `step(self)` is the generator of a larger one | a part of itself |
| `gen_path(inits, next, max_steps)` | the states of a random run of a machine in the `std::mc` shape | short runs |

**Writing a generator.** A generator is a function of a choice source, so plain code works too:
`fn(s) => { let n = prop_draw(s, 9)  [n, n + prop_draw(s, 9)] }`. `prop_draw(s, max)` answers an
integer in `[0, max]` and `prop_flip(s, num, den)` answers `1` with that probability. Let 0 lead to
the simplest value, and terminate when every draw is 0. `prop_span(s, label, g)` marks a part the
shrinker should treat as a unit. Take randomness only from the source: anything else is not
replayed. Results keep the choices, not the value, so a judge may mutate what it is given.

**Tokens** are `prop1/<name>/<identity>/<tier>/<seed>/<choices>/<checksum>`. They hold the
minimized choices, so replay does not search again. `PropError` names why one is refused:
`PropMalformed`, `PropVersion`, `PropWrongName`, `PropChoices` (the generator changed) and
`PropWrongFailure` (it fails, but differently).

**Counterexamples from other tools.** `std::prop::prop_path_choices(inits, next, max_steps, trace)`
gives the choices that make `gen_path` rebuild a `std::mc` trace. `std::propcert` reads the file
written by `ax verify --cert`: `prop_witnesses(text)` lists the refuting assignments,
`gen_params([[name, lo, hi], ..])` generates integer parameters, and
`prop_witness_choices(params, witness)` gives the choices for one. Pass the choices to `prop_adopt`
with the property that runs the real code.

Limits:

- A property that stops the program (a panic, an index out of range, an overflow) ends the test run
  and is not minimized. `announce: true` prints a token before each case; the last one printed
  reproduces it.
- The minimum is local. A failure where two choices must change together in an unusual way (a
  product, for instance) can stop short of the smallest input.
- There is no way for a program to ask which tier it runs on, so the tier in a token is whatever
  label `PropOpts` was given.
- The counterexample is printed with `to_str`: a dict shows as `{N keys}` and a Bool inside a
  container as `1` or `0`.
- The certificate file does not name the function or its parameters, so you supply them. Liveness
  loops of `std::mc` replay as a finite run.

## `std::host`: the machine as effects, with fakes for tests

The builtins (`print`, `read_file`) and `std::time` cannot be replaced by a handler. Code written
against `std::host` can: its row names what it uses, `main` installs the real handlers and a test
installs fakes that touch nothing outside the test.

```artex
// Code that names what it needs from the machine, run for real by `main` and against fakes by a
// test.  scripts/ax run / scripts/ax test docs/reference/snippets/stdlib_15.ax
use std::host::{Host, HostClock, HostClockReal, HostClockFake, HostConsole, HostConsoleReal, HostConsoleFake, HostFiles, HostFilesReal, HostFilesFake, host_new, host_set_clock, host_advance, host_file, host_output, host_errors}
use std::option::{Option, Some, None}

// add a line with the time to a diary, then say how long the diary is.
fn note(h: Host, path: Str, what: Str) -> i64 performs host_now_ns, host_append, host_read, host_out, host_err {
    if !host_append(h, path, "${host_now_ns(h) / 1_000_000_000} ${what}\n") {
        host_err(h, "cannot write ${path}")
        1
    } else {
        let text = host_read(h, path)
        match text {
            Some(s) => host_out(h, "${path}: ${len(s)} bytes"),
            None => host_err(h, "cannot read ${path}"),
        }
    }
}

// the real clock, console and files; this path cannot be written, so nothing is left behind
fn main() -> i64 {
    let h = host_new()
    with HostClockReal { with HostConsoleReal { with HostFilesReal {
        print(note(h, "/no/such/dir/diary", "hello"))
    } } }
    0
}

fn test_note_appends() -> i64 {
    let h = host_file(host_set_clock(host_new(), 60_000_000_000), "diary", "59 up\n")
    with HostClockFake { with HostConsoleFake { with HostFilesFake {
        note(h, "diary", "coffee")
        host_advance(h, 5_000_000_000)
        note(h, "diary", "work")
        let ok = host_read(h, "diary") == Some("59 up\n60 coffee\n65 work\n")
        if ok && host_output(h) == "diary: 16 bytes\ndiary: 24 bytes\n" { 0 } else { 1 }
    } } }
}

// a new Host: nothing the other test wrote is here
fn test_note_without_its_directory() -> i64 {
    let h = host_new()
    with HostClockFake { with HostConsoleFake { with HostFilesFake {
        let rc = note(h, "log/diary", "lost")
        if rc == 1 && host_errors(h) == "cannot write log/diary\n" && host_read(h, "diary") == None { 0 } else { 1 }
    } } }
}
```

*Snippet: `snippets/stdlib_15.ax`*

`scripts/ax run docs/reference/snippets/stdlib_15.ax` prints (the first line to standard error):

```
cannot write /no/such/dir/diary
1
```

`scripts/ax test docs/reference/snippets/stdlib_15.ax` prints:

```
  PASS test_note_appends
  PASS test_note_without_its_directory
  2 passed, 0 failed
```

| Effect | Operations | Handlers |
|---|---|---|
| `HostClock` | `host_now_ns(h)` (since the Unix epoch), `host_mono_ns(h)` (never decreases) | `HostClockReal`, `HostClockFake` |
| `HostConsole` | `host_out(h, line)`, `host_err(h, line)`: one line each, newline added | `HostConsoleReal`, `HostConsoleFake` |
| `HostRandom` | `host_random(h, lo, hi)`: uniform in `[lo, hi)` | `HostRandomReal`, `HostRandomFake` |
| `HostFiles` | `host_read(h, path) -> Option[Str]`, `host_write(h, path, text) -> Bool`, `host_append(h, path, text) -> Bool`, `host_list(h, dir) -> Option[List[Str]]` | `HostFilesReal`, `HostFilesFake` |

Importing an effect brings its operations with it. Install one handler for each effect the code
performs; a missing one is `AX0010`. They can be mixed, for example a fake clock with real files.

Every operation takes a `Host`, the value holding the fakes' state, because a clause cannot use
the variables around the `with`. Make one per test with `host_new()`; two of them share nothing. The real handlers use it
only to keep their random generator.

| Function | Meaning |
|---|---|
| `host_new()` | clocks at 0, nothing written, seed 0, no files, the directories `/` and `.` |
| `host_set_clock(h, ns)` / `host_advance(h, ns)` | set the wall clock / move both clocks forward; nothing else moves them |
| `host_seed(h, seed)` | restart the random stream (the one `std::rand::new(seed)` gives, on both tiers) |
| `host_file(h, path, text)` / `host_dir(h, path)` | put a file / a directory in place, with its parents |
| `host_output(h)` / `host_errors(h)` | everything written to the fake standard output / error |
| `host_paths(h)` | every file in the fake file system, sorted |

The first four rows return `h`, so they chain. In both file systems `host_read` is `None` for a missing file
or a directory; `host_write` and `host_append` create the file, and answer `false` when its directory
does not exist or the path is a directory; `host_list` gives names sorted by byte, without `.` and
`..`, or `None` when there is no such directory.

Limits:

- Code that calls `print`, `read_file` or `std::time` directly still reaches the machine.
- The fake has no links or permissions and keeps `/a` and `a` apart. Neither handler can create or remove a directory, or remove a file.
- An effect of your own whose operations do not take a `Host` cannot be forwarded to these handlers
  from inside a handler clause; `apps/ledger/tests/host_tests.ax` shows an adapter that does the file
  work outside.

## `std::app`: the start of a program

```artex
// The one call in `main` that a program with files, streams and other programs needs.
use std::app
use std::fs::{Fs, exists}
use std::option::{Err, Ok}
use std::process::{Exec}

fn work() -> i64 performs Fs, Exec {
    print(exists("/"))
    match std::process::run(["echo", "from echo"]) { Ok(o) => print("${o.code} ${o.out}"), Err(e) => print(std::sys::text(e)) }
    0
}

fn main() -> i64 { std::app::run(fn() => work()) }
```

`std::app::run(f)` is `with Files { with Streams { with Programs { f() } } }`, and answers what `f` answers. Other effects of `f` go to the handlers around the
call. A test calls `work()` with the handlers of `std::fake` instead. A program that needs only files writes `with Files { .. }` and is smaller.

## `std::fs`: files and directories

All of it performs the effect `Fs`. `with Files { .. }` lets the system do it; `with MemoryFiles(d) { .. }` from [`std::fake`](#stdfake-files-streams-and-programs-for-tests)
uses a disk in memory. An error is a value with the path in it.

```artex
use std::fake::{MemoryFiles, all_files, disk, put_file}
use std::fs::{Files, read, replace}
use std::option::{Err, Ok}
use std::sys::{text}

fn upper(path: Str) -> i64 performs fs_load, fs_store {
    match read(path) {
        Err(e) => { print(text(e))  1 }
        Ok(s) => match replace(path, std::str::to_upper(s)) { Err(e) => { print(text(e))  1 }, Ok(_) => 0 }
    }
}

fn main() -> i64 {
    with Files { upper("/no/such/file") }
    let d = put_file(disk(), "/notes", "hello")       // a test: no real file is touched
    with MemoryFiles(d) { upper("/notes")  print(read("/notes")) }
    print(all_files(d))
    0
}
```

```text
read /no/such/file: no such file or directory
Ok(HELLO)
[/notes]
```

| Function | Answer | Meaning |
|---|---|---|
| `read(path)` / `read_most(path, most)` | `Result[Str, Error]` | the whole file / the same, and the error `EFBIG` for a larger one |
| `write(path, s)` / `append(path, s)` | `Result[i64, Error]` | over the old content / at the end |
| `replace(path, s)` | `Result[i64, Error]` | in one step: others, and a crash, see the old content or the new. Waits for the disk |
| `open(path)` / `create(path)` / `extend(path)` | `Result[Reader, Error]` / `Result[Writer, Error]` | piece by piece, with [`std::stream`](#stdstream-reading-and-writing-with-a-buffer); close with `end(r)` / `close(w)` |
| `each_line(path, f)` | `Result[i64, Error]` | `f` for each line; how many there were |
| `look(path)`, `exists`, `is_file`, `is_dir` | `Result[Stat, Error]`, `Bool` | what is there |
| `list(path)` / `walk(path)` | `Result[List[Str], Error]` | the names in a directory / all files below it, both sorted. Links are not followed |
| `make_dir(path)`, `remove(path)`, `remove_all(path)` | `Result[i64, Error]` | with those above it / a file or empty directory / with all in it; nothing there is fine for the last. It refuses the root and names ending in `.` or `..` |
| `rename(from, to)`, `copy_file(from, to)`, `link(target, path)`, `set_mode(path, mode)` | `Result[i64, Error]` | |
| `real_path(path)`, `link_target(path)`, `temp_file(prefix)`, `temp_dir(prefix)` | `Result[Str, Error]` | temporary ones are for this user alone, and the caller removes them |

- A `Str` may hold any bytes, so these are for binary data too; `std::bytes::from_str` copies nothing.
- `Error` has `code`, such as `-ENOENT` of `std::sys`, and `what`. `std::sys::text(e)` puts both into words.
- `replace` keeps the rights of the old file, not its owner. A second name of it (a hard link) keeps the old content.

## `std::path`: names of files

Functions on text. None looks at a disk.

```artex
use std::path::{clean, ext, inside, join, name, parent}

fn main() -> i64 {
    print("${join("src", "main.ax")} ${parent("/usr/lib/x.so")} ${name("/usr/lib/x.so")} ${ext("x.tar.gz")} ${clean("a/./b/../c")}")
    print(inside("site", "img/logo.png"))
    print(inside("site", "../../etc/passwd"))
    0
}
```

```text
src/main.ax /usr/lib x.so .gz a/c
Some(site/img/logo.png)
None
```

| Function | Meaning |
|---|---|
| `join(a, b)` / `at(dir, p)` | `b` below `a`, also when `b` begins with `/` / an absolute `p` stays as it is |
| `clean(p)` | without `.`, `..` and doubled `/`, as far as the text tells |
| `parent(p)`, `name(p)`, `stem(p)`, `ext(p)`, `parts(p)`, `absolute(p)` | the parts |
| `inside(root, p) -> Option[Str]` | `p` below `root`; `None` for one that leads out. For names from outside |
| `relative(from, to) -> Option[Str]` | the way from one directory to a path |

## `std::process`: other programs

Programs are started by the effect `Exec`. `with Programs { .. }` lets the system do it; `with MemoryPrograms(p) { .. }` from
[`std::fake`](#stdfake-files-streams-and-programs-for-tests) gives answers that a test has put there. The arguments are a list, and no shell reads them.

```artex
use std::option::{Err, Ok}
use std::process::{Programs, run}
use std::sys::{text}

fn main() -> i64 {
    with Programs {
        match run(["sort", "-r"], input: "a\nb\n") { Ok(o) => print("${o.code}: ${o.out}"), Err(e) => print(text(e)) }
        match run(["echo", "$(rm x)", "a  b"]) { Ok(o) => print(o.out), Err(e) => print(text(e)) }
        match run(["sleep", "10"], timeout: 50) { Ok(o) => print(o.code), Err(e) => print(text(e)) }
    }
    0
}
```

```text
0: b
a

$(rm x) a  b

run sleep: timed out
```

| Function | Meaning |
|---|---|
| `run(args) -> Result[Output, Error]` | run it to its end; `Output` has `code`, `out` and `err` |
| `spawn(args) -> Result[Child, Error]` | start it and go on; it reads and writes where this program does |
| `wait(c, timeout: ms) -> Result[i64, Error]` | how it ended; without `timeout` however long it takes |
| `stop(c, grace: ms)`, `signal(c, n)` | ask it to end, and end it when it does not / send a signal |

| Named argument | For | Meaning |
|---|---|---|
| `dir: Str` | both | where it starts |
| `env: List[(Str, Str)]`, `only: Bool` | both | variables to add or change / no others |
| `input: Str` | `run` | what it reads; without it an empty input |
| `timeout: i64` | `run` | after so many milliseconds it and all it started are ended, and the answer is the error `ETIMEDOUT` |
| `most: i64` | `run` | more output than this, 64 MB at first, is the error `EFBIG` |
| `stdin`, `stdout`, `stderr` | `spawn` | `Same`, `Nowhere`, `Piped` or `Fd(n)`. The pipes are `c.stdin`, `c.stdout`, `c.stderr`, for `std::stream` |

- An exit code other than 0 is not an `Err`: many programs mean something by it. A program ended by a signal has the code 256 + its number.
- With `timeout` a program runs in a process group of its own, so Ctrl-C at the terminal does not reach it.
- Whoever feeds a child through one pipe and reads it through another can wait for ever when both are full. `run` does both at once.

## `std::args`: options and arguments of a program

A table says what the program takes. Reading, defaults, mistakes and the help all come from it.

```artex
use std::args::{all, argument, command, flag, help, number, on, option, parse, rest, value, whole}
use std::option::{Err, Ok}

fn main() -> i64 {
    let pack = command("pack", "Put files into an archive.", [
        flag("verbose", "v", "say what is done"),
        option("output", "o", "FILE", "where to write", "out.zip"),
        number("level", "l", "N", "how hard to press", 6),
        rest("FILES", "what to put in")])
    // a program writes `let a = parse_or_exit(pack)`; `parse` takes any list
    match parse(pack, ["-vo", "x.zip", "a.txt", "--level=9", "b.txt"]) {
        Ok(a) => print("${value(a, "output")} ${whole(a, "level")} ${on(a, "verbose")} ${all(a, "FILES")}")
        Err(s) => print(s.text)
    }
    match parse(pack, ["--ouput", "x"]) { Ok(_) => 0, Err(s) => print(s.text) }
    print(help(pack, []))
    0
}
```

```text
x.zip 9 true [a.txt, b.txt]
pack: there is no option `--ouput`. Did you mean `--output`?
See `pack --help`.

usage: pack [options] [FILES...]

Put files into an archive.

arguments:
  FILES  what to put in

options:
  -v, --verbose      say what is done
  -o, --output FILE  where to write (out.zip)
  -l, --level N      how hard to press (6)
  -h, --help         show this help

```

| Table | Meaning |
|---|---|
| `command(name, about, items)` / `versioned(c, "1.2")` | a command / the same with `--version` |
| `group(name, about, items, commands)` | one with subcommands. Its options may stand before the subcommand or after it |
| `flag(long, short, help)`, `option(long, short, word, help, default)`, `number(..)`, `many(long, short, word, help)` | options without a value, with one, with a whole number, and one that can be repeated |
| `argument(word, help)`, `maybe(word, help, default)`, `rest(word, help)` | what is no option: needed, not needed, and all that is left |

| Answer | Meaning |
|---|---|
| `parse(c, list) -> Result[Args, Stop]` | reads a list. `Stop` has a `text` to show and a `code`: 0 after `--help`, 2 for a mistake |
| `parse_or_exit(c) -> Args` | reads the arguments of the program; a `Stop` is shown and ends it |
| `value(a, name)`, `whole(a, name)`, `all(a, name)`, `on(a, name)` | the last value or the default / as a number / all of them / was it given |
| `called(a)` | the subcommand, such as `remote add` |

`--name x`, `--name=x`, `-n x`, `-nx` and `-vn x` are understood, and behind `--` nothing is an option. A name that is not in the table stops the program, since that is a mistake
in the program itself.

## `std::log`: what a program says about its work

A function that logs performs `log_write`, the one operation of the effect `Log`. `main` decides where the lines go, and a test reads them.

```artex
use std::fake::{MemoryLog, logged}
use std::log::{Info, Log, LogFields, LogTo, info, text_log, warn}

fn serve(id: Str) -> i64 performs log_write {
    with LogFields([("request", id)]) {
        info("started")
        warn("disk nearly full", [("free", "3 MB")])
    }
}

fn main() -> i64 {
    with LogTo(text_log(2, Info)) { serve("7") }       // 2 is the standard error
    let seen = []
    with MemoryLog(seen) { serve("8") }
    for s in logged(seen) { print(s) }
    0
}
```

```text
INFO started request=8
WARN disk nearly full request=8 free="3 MB"
```

| Name | Meaning |
|---|---|
| `debug`, `info`, `warn`, `problem` `(message, fields)` | the four levels; `fields` is a list of pairs of texts and may be left out |
| `LogTo(text_log(fd, least))` | lines such as `2026-12-29T09:30:00.125Z WARN disk nearly full free="3 MB"`, from the level `least` on: `Debug`, `Info`, `Warn` or `Problem` |
| `LogTo(json_log(fd, least))` | one JSON object on each line, with `time`, `level`, `message` and the fields |
| `LogFields(fields)` | adds fields to all that is logged in its block |
| `level_of(name) -> Option[Level]` | for an option or a variable: `debug`, `info`, `warn`, `error` |
| `stamp(ns) -> Str` | the time as the lines have it: UTC, always three decimals |

- Each record is one `write`. Line ends and control characters are escaped, so data from outside cannot forge a line.
- A dropped record still costs making its message. A log that cannot be written is no error.
- Do not take the names of fields from outside: a second `level` in a JSON object confuses its reader.

## `std::encoding`: base64, hex, URLs, CSV

```artex
use std::bytes::{from_str}
use std::encoding::{from_csv, from_hex, from_query, to_base64, to_csv, to_hex, to_query}

fn main() -> i64 {
    print("${to_base64(from_str("hi!"))} ${to_hex(from_str("hi!"))} ${from_hex("xyz")}")
    print(to_query([("q", "a b"), ("n", "1&2")]))
    print(from_query("q=a+b&n=1%262"))
    print(to_csv([["name", "note"], ["Ann", "a, \"b\""]]))
    print(from_csv("a;\"b;c\"\n", sep: ";"))
    print(from_csv("a,\"b\n"))
    0
}
```

```text
aGkh 686921 None
q=a%20b&n=1%262
Some([(q, a b), (n, 1&2)])
name,note
Ann,"a, ""b"""

Ok([[a, b;c]])
Err(line 1: a quote is not closed)
```

| Function | Meaning |
|---|---|
| `to_base64(bytes)` / `from_base64(s) -> Option[Bytes]` | with `+ / =`, on one line. Only the exact spelling is read: no blanks, no missing `=` |
| `to_base64url(bytes)` / `from_base64url(s)` | with `- _` and without `=` |
| `to_hex(bytes)` / `from_hex(s) -> Option[Bytes]` | small letters; both are read |
| `to_percent(s)` / `from_percent(s) -> Option[Str]` | one part of a URL; `/` is escaped too |
| `to_query(pairs)` / `from_query(s) -> Option[List[(Str, Str)]]` | what stands behind the `?`, and the body of a form. `+` is read as a blank |
| `to_csv(rows)`, `csv_row(row)` / `from_csv(s) -> Result[List[List[Str]], Str]` | `sep: ";"` for another separator. A mistake has its line. `most: n` limits the number of fields, 10 million at first |

Three MB at once with our own backend: base64 151 MB/s and back 90, hex 76 and back 68, CSV 64.

## `std::fake`: files, streams and programs for tests

| Function | Meaning |
|---|---|
| `disk()`, `put_file(d, path, s)`, `all_files(d)` | a disk in memory with `/tmp` / put a file there, with its directories / all paths, sorted |
| `refuse(d, path, e)` | every use of `path` answers the error `e`; 0 ends that |
| `MemoryFiles(d)` | the handler for `Fs`. For readers and writers install `MemoryStreams(d.streams)` too |
| `memory()`, `feed(m, s)`, `attach(m, buf, at_end)` | streams 0, 1 and 2 / a new one that reads `s` / one over a buffer; the last two answer its descriptor |
| `content(m, fd)` | what is in it, read or written |
| `slowly(m, fd, n)`, `failing(m, fd, at, e)` | `n` bytes with each call / the error `e` from byte `at` on |
| `left_open(m)` | how many were not closed |
| `shelf()`, `answer(p, args, Output(code, out, err))`, `started(p)` | programs with their answers ready / what was started. `answer(p, ["git"], ..)` holds for `git` with any arguments that have no answer of their own |
| `MemoryPrograms(p)` | the handler for `Exec`; pipes are in `p.streams` |
| `wires()`, `MemoryNetwork(n)` | connections without sockets / the handler for `Net`; what goes over them is in `n.streams`, so install `MemoryStreams(n.streams)` too |
| `coming(n, s)`, `silent(n, fd)`, `said_to(n, fd)` | a client that has sent `s` and ends, for the next `accept`; its descriptor / it stays connected and says no more / what was written to it |
| `answering(n, f)` | name servers in memory: `f(address, message, over_tcp)` answers a list of messages, and an empty one is silence |
| `MemoryLog(list)`, `logged(list)` | the handler for `Log`, which adds each record to the list / the records as lines without the time |

The disk knows files, directories and symbolic links, and gives the errors the system gives; a test runs the same random operations on both. It keeps rights and
does not enforce them, and has no hard links.

## `std::stream`: reading and writing with a buffer

A `Reader` and a `Writer` over anything with a descriptor: files, pipes, sockets, the terminal. They read and write through the effect `Stream`.
`with Streams { .. }` lets the system do it. `with MemoryStreams(m) { .. }` from [`std::fake`](#stdfake-files-streams-and-programs-for-tests) needs no file, and can be slow or fail as a test wants.

```artex
use std::bytes::{from_str}
use std::option::{None, Some}
use std::stream::{Streams, close, line, problem, put_line, reader_of, writer}

fn main() -> i64 {
    with Streams {
        let r = reader_of(from_str("one\ntwo\n"))       // `reader(fd)` for an open file
        let w = writer(1)                                // 1 is the standard output
        while true { match line(r) { Some(s) => put_line(w, "${len(s)} ${s}"), None => break } }
        if problem(r) < 0 { eprint(std::sys::why(problem(r))) }
        close(w)
    }
}
```

```text
3 one
3 two
```

| `Reader` | Meaning |
|---|---|
| `reader(fd)` / `reader_of(bytes)` | over an open descriptor / over data that is here |
| `line(r) -> Option[Str]` | the next line without `\n` or `\r\n` |
| `until(r, x)`, `take(r, n) -> Option[Bytes]` | up to the next byte `x` / exactly `n` bytes, or `None` and nothing is taken |
| `some(r, n)`, `peek(r)`, `skip(r, n)`, `rest(r, most)` | what is there at once / the next byte, or -1 / leave out / all, but not more than `most` |
| `problem(r)` | 0, or the error that ended the reading. `None` alone does not tell an error from the end |
| `end(r)` | close the descriptor: 0, or the error that ended the reading |
| `longest(r, n)` | the longest line or piece accepted, 16 MB at first; a longer one is the error `-EFBIG` |

| `Writer` | Meaning |
|---|---|
| `writer(fd)`, `put(w, s)`, `put_line(w, s)`, `put_bytes(w, b)` | collects, and writes 64 KB at a time |
| `out(w)` | its `Buf`, for all that `std::bytes` can add: `add_u32be(out(w), 7)` |
| `flush(w)` / `close(w)` | write what was held back / and close: 0, or the first error of this writer |
| `pour(r, w)` | all that is left in a reader |

- **A writer loses what it holds** when the program ends without `flush` or `close`.
- An own handler of `Stream` (one that counts, or records) has three clauses: `stream_read`, `stream_write`, `stream_close`.
- Two million lines of 19 bytes: 60 ns to write a line and 137 ns to read one, on a busy machine where Python took 258 and 132.

## `std::task`: tasks that belong to a scope

```artex
use std::task::{group, scope, spawn}

effect Log {
    note(s: Str) -> i64
}

handler Say(p: Str) for Log {
    note(s) => {
        print("${p}: ${s}")
        resume(0)
    }
}

fn work(n: i64) -> i64 performs Log { note("task ${n}") }

fn main() -> i64 {
    with Say("all") {
        scope(fn() => {
            for n in 1..3 { spawn(fn() => work(n)) }
            spawn(fn() => with Say("three") { group(fn() => spawn(fn() => work(3))) })
            note("started")
        })
    }
}
```

*Snippet: `snippets/stdlib_task.ax`*

```text
all: started
all: task 1
all: task 2
three: task 3
```

| Function | Meaning |
|---|---|
| `scope(f)` | runs `f`, then the tasks that it started and those that they start. Gives what `f` gave |
| `spawn(f) -> i64` | starts `f: () -> i64` as a task of the nearest `scope` or `group`. Its result is dropped |
| `group(f)` | a scope inside a task: the task goes on when the tasks of the group have ended |

- **Tasks do not take turns yet.** A task runs from its start to its end, after the function given to `scope`, and the next one follows, in the order of `spawn`.
  Waiting for many things at once needs a stack for each task, which is not built (ADR-0255).
- **A task uses the handlers around its scope.** Nothing has to be written for that.
- **A handler between the scope and `spawn` has ended when the task runs**, so it cannot answer. If the task performs an operation that this handler
  answers, the program stops. It does not go to another handler in silence:

  ```text
  error: a task performs `note`, and the block of `with Say` that answers it does not wait for the task
  help: open a `group` or `scope` inside `with Say`, or give the task its own `Say`
  ```

- **A Failure in a task** ends the scope: the tasks after it do not run, and the `try` around the scope gets it. A `try` between the scope and `spawn` does not see it.
  A handler around the scope that does not resume ends the scope in the same way.
- A handler around the scope that can run its block more than once (`gr[2]`, `gr[*]`) cannot answer a task. The program stops and says so.

## `std::net`: connections

TCP over IPv4 and IPv6. Making a connection is the effect `Net`: `with Network { .. }` lets the system do it, `MemoryNetwork(n)` from
[`std::fake`](#stdfake-files-streams-and-programs-for-tests) needs no socket. What goes over a connection is read and written with
[`std::stream`](#stdstream-reading-and-writing-with-a-buffer).

```artex
use std::net::{Names, Net, Network, accept, close, connect, ip_text, listen, local, lookup, stop}
use std::option::{Err, None, Ok, Some, unwrap}
use std::stream::{Stream, Streams, flush, line, put_line, reader, writer}
use std::sys::{text}

fn hello() -> Str performs Net, Stream, opt_fail {        // `?` leaves with an error
    let l = listen("127.0.0.1", 0)?                       // port 0: any free one
    let port = match local(l) { Ok(a) => a.port, Err(_) => 0 }
    let there = connect("127.0.0.1", port, ms: 1000)?     // it waits in the queue of the listener
    let here = accept(l)?
    let w = writer(there.fd)
    put_line(w, "hello")
    flush(w)
    let got = match line(reader(here.fd)) { Some(s) => s, None => "nothing" }
    close(here)
    close(there)
    stop(l)
    got
}
fn main() -> i64 {
    with Network { with Streams {
        try { print(hello()) } handle OptFail(_) => print("no connection")
        // these two texts stand for /etc/hosts and /etc/resolv.conf
        with Names("10.0.0.7 db", "") { match lookup("db") { Ok(ips) => print(ip_text(ips[0])), Err(e) => print(text(e)) } }
    } }
    0
}
```

```text
hello
10.0.0.7
```

| Function | Meaning |
|---|---|
| `listen(host, port, waiting: 128) -> Result[Listener, Error]` | `"127.0.0.1"` for programs on this machine, `"0.0.0.0"` or `"::"` for everybody. There is no default |
| `accept(l) -> Result[Conn, Error]` / `stop(l)` | the next connection / take no more |
| `connect(host, port, ms: 30000) -> Result[Conn, Error]` | an address or a name. `ms` is for all of it. The addresses of a name are tried in turn |
| `lookup(name, ms: 10000) -> Result[List[Bytes], Error]` | the addresses of a name, IPv6 and IPv4 in turn |
| `Names(hosts, settings)` | a handler to put inside `with Network`: these texts instead of /etc/hosts and /etc/resolv.conf |
| `hosts_of(text, name)`, `resolver_of(text) -> Resolver` | read such texts |
| `limit(c, ms)`, `close(c)` | how long a read or a write may wait / end it: 0, or an error below 0 |
| `local(l)`, `here(c)`, `there(c)` `-> Result[Addr, i64]` | the addresses of a listener, of this side and of the other side |
| `ip_of(s) -> Option[Bytes]`, `ip_text(ip)`, `addr_text(a)` | 4 or 16 bytes from text / and back / with the port |

A peer that is gone is the error `-EPIPE` of a write and does not end the program.

Names: first /etc/hosts, then the servers in /etc/resolv.conf over UDP, and over TCP when an answer is too long. The next server is asked when one is silent or
fails. `localhost` and the names below it are this machine, and nobody is asked. A name with a dot (`ndots`) is asked for as it is and never with the
endings of `search`. The error is `-ENOHOST` when the name is not known, `-ENODNS` when no server answers, `-ETIMEDOUT` when the time is up.

- Nothing is remembered: each `connect` asks again. /etc/nsswitch.conf is not read, and there is no DNSSEC and no encryption.
- On a Mac, names that only a VPN or Bonjour (`.local`) knows are not found, since they are not in /etc/resolv.conf.
- Only letters, digits, `-` and `_` can be in a name; others have to be written in their `xn--` form.

`std::dns` has the messages alone, as functions over bytes: `wire_name(s)`, `question(id, name, kind)` and `answer_of(bytes, id, name, kind)`.

## `std::http`: HTTP/1.1

One parser and one writer for requests and answers, a client for `http://` and a small server. A handler gets the request and a `Reply` to
write to. Here a fake network carries one connection with two requests:

```artex
use std::fake::{MemoryNetwork, MemoryStreams, coming, said_to, wires}
use std::http::{Message, Reply, answer, body, on, query, serve_next, server}
use std::net::{listen}
use std::option::{Err, Ok}
use std::str::{contains}

fn site(r: Message, w: Reply) -> i64 {
    if on(r, "GET", "/") { answer(w, 200, "text/plain", "you asked for ${query(r)}\n") }
    else if on(r, "POST", "/len") { answer(w, 200, "text/plain", "${len(body(r))}\n") }
    else { answer(w, 404, "text/plain", "not here\n") }
    0
}
fn main() -> i64 {
    let n = wires()
    let c = coming(n, "GET /?a=1 HTTP/1.1\r\nHost: x\r\n\r\nPOST /len HTTP/1.1\r\nHost: x\r\nContent-Length: 5\r\n\r\nhello")
    with MemoryNetwork(n) { with MemoryStreams(n.streams) {
        match listen("127.0.0.1", 80) { Ok(l) => { serve_next(server(l), site) }, Err(_) => { 0 } }
    } }
    let s = said_to(n, c)
    print(contains(s, "you asked for a=1"))
    print(s[len(s) - 2:len(s) - 1])
    0
}
```

```text
true
5
```

A real server is `with Network { with Streams { match listen("127.0.0.1", 8080) { Ok(l) => serve(l, site), .. } } }`, and a client
`get("http://127.0.0.1:8080/")` inside the same two handlers.

| Server | Meaning |
|---|---|
| `serve(l, f, idle: 5000, timeout: 30000, limits) -> Error` | serve all that come, one connection at a time; it ends with the error of the listener |
| `server(l, ..)`, `serve_next(s, f)` | the same for a loop of your own: one connection to its end |
| `on(r, "GET", "/x")`, `method path query target` `(r)`, `header(r, name)`, `headers(r)`, `body(r)` | the request. `on` copies nothing |
| `with_header(w, name, value)`, `answer(w, status, type, body)` | the answer; headers first. Date, length and connection are written for you |

| Client | Meaning |
|---|---|
| `get(url, timeout: 30000)`, `request(method, url, headers, body, timeout, limits)` | one request: `Result[Response, Problem]` with `status`, `reason`, `headers`, `body` |
| `client(url, ..)`, `ask(c, method, target, headers, body)`, `hang_up(c)` | many over one connection |
| `field(r, name) -> Option[Str]` | a header of a `Response` |

| Parser and writer | Meaning |
|---|---|
| `requests(limits)` / `answers(limits)` | an empty message to feed. `answers_head(m, true)`: the answer to a HEAD has no body |
| `feed(m, bytes) -> Result[Bool, Problem]` | the next bytes, cut anywhere: is the message whole? |
| `next(m)` / `finish(m)` | go on to the message behind it / no more bytes will come |
| `status(m)`, `reason(m)`, `stays(m)` | of an answer / does the connection go on |
| `write_request(b, method, host, target, headers, body)`, `write_answer(b, status, headers, body)`, `add_chunk`, `end_chunks` | into a `Buf` |
| `status_of(p)`, `why(p)`, `reason_of(status)`, `http_date(secs)` | a `Problem` as a status / in words |

- **It is strict**, because two programs that read one message in two ways let requests be smuggled past a proxy. Lines end with CR LF; a blank before a
  colon, a folded line, a second `Content-Length` or `Host`, a length together with `Transfer-Encoding` and a malformed chunk size are refused.
- `Limits(line: 8192, headers: 100, head: 65536, body: 16777216)` hold from the first byte.
- **The `Message` is good until the handler ends.** The texts that its functions answer are copies and stay.
- One connection is served at a time. It is kept until it is silent for `idle` ms or another client waits.
- The server itself leaves nothing behind for a request. What a handler makes stays in a default build: build a server with `AX_MEMORY=collected`.
- No TLS, no redirects, no compression, no HTTP/2, and bodies are kept in memory. A server on the internet belongs behind a proxy with TLS.

## `std::sys`: system calls

The calls under `std::fs` and `std::process`, on Linux and on a Mac, for what those two do not have. A call that answers a number answers
the error number with a minus when it fails; any other call answers a `Result` with that number. The numbers are those of Linux on both systems.

```artex
use std::sys::{ENOENT, O_READ, why}

fn main() -> i64 {
    let fd = std::sys::open("/no/such/file", O_READ, 0)
    print("${fd}: ${std::sys::name(fd)}, ${why(fd)}")
    print(fd == -ENOENT)
    0
}
```

```text
-2: ENOENT, no such file or directory
true
```

| Function | Meaning |
|---|---|
| `name(e)` / `why(e)` | an error number, with or without the minus, as `"ENOENT"` / in words |
| `open(path, flags, mode)`, `close(fd)` | `O_READ O_WRITE O_RDWR`, with `O_CREATE O_EXCL O_TRUNC O_APPEND` |
| `read(fd, buf, n)`, `write(fd, bytes, from)`, `write_all(fd, bytes)` | `read` adds to a `Buf` and answers how many bytes; 0 is the end |
| `read_at(fd, buf, n, at)`, `write_at(fd, bytes, at)`, `seek`, `set_size`, `sync`, `lock` | at a place of the file; `sync` waits for the disk, on a Mac too |
| `stat(path, follow)`, `stat_fd(fd)` | a `Stat`: kind, rights, size, time of change, links, and what tells two files apart |
| `mkdir rmdir unlink rename link symlink chmod readlink real_path cwd chdir list_dir` | names and directories |
| `pipe()`, `poll(fds, want, ms)`, `no_sigpipe()`, `is_tty(fd)` | pipes, and waiting for many descriptors |
| `spawn(args, env, dir, fds, group)`, `wait(pid, block)`, `kill(pid, signal)`, `pid()`, `environ()`, `args()` | other programs; the environment and arguments of this one |
| `socket(six, udp)`, `bind(fd, ip, port)`, `listen(fd, n)`, `accept(fd)`, `connect(fd, ip, port, ms)`, `address_of(fd, peer)` | sockets; `ip` has 4 or 16 bytes. [`std::net`](#stdnet-connections) is easier |
| `time_limit(fd, ms)`, `no_delay(fd)`, `end_writing(fd)`, `blocking(fd)` | how long a read or write waits / send small pieces at once / nothing more will be written / let it wait again |
| `ready(fd, want, other, ms)` | wait for one or two descriptors without a list: 1, 2, 3 for both, 0 when the time is up |
| `random(n) -> Bytes` | bytes nobody can guess, for keys and tokens |

- A signal that interrupts a call is no error: the call is made again. `poll` alone answers `-EINTR`.
- Descriptors made here are closed in the programs that this one starts, except those given in `fds`.
- A path with a zero byte inside answers `-EINVAL`. C would cut it there and take another file.

## Numeric and systems modules

These modules are specialised and are only listed; read the header comment of each file in
`lib/std/` for the full contract.

| Module | Functions (selection) | Purpose |
|---|---|---|
| `std::vec` | `vlen vget vdot vaxpy vscale vsum vmap vzip vnorm2 vshow` | vectors of `f32`, `Vec[f32, N]` |
| `std::mat` | `matmul transpose matvec relu mat_at mat_show` | row-major matrices, `Mat[f32, M, N]`; shape errors are compile errors |
| `std::t3` | `t3_at t3_show` | rank-3 tensors |
| `std::ad` | `dnew dvar dadd dmul`, `dfnew ...`, tape and tensor carriers | forward and reverse mode automatic differentiation algebra |
| `std::quantum` | `cnew cadd cmul qsim_new qsim_h qsim_cnot qsim_measure` | a statevector simulator |
| `std::trace` | `trace_cell trace_leaf replay` | capturing a computation graph with a handler |
| `std::net`, the older part | `net_listen net_accept net_connect net_read net_write poll_ready` | TCP sockets as bare numbers (native only). New programs use [the types above](#stdnet-connections) |
| `std::wire` | `wire_frame wire_whole wire_unframe wire_write wire_read` | length-prefixed binary serialisation of values; `wire_whole` tells whether bytes from outside are a complete message |
| `std::proc` | `proc_fork proc_kill proc_wait proc_wait_timeout` | supervised child processes |

I did not exercise these modules for this reference; their behaviour is as described in their
headers.

## Not yet available

- Time zones other than UTC and fixed offsets; date formats other than ISO 8601.
- Unicode string functions.
- A `prelude`: everything outside the builtins needs a `use`.

*Design notes: ADR-0117 (standard library surface), ADR-0149 (Option and Result), ADR-0150 (string builder), ADR-0177 (property testing), ADR-0191 (host effects).*
