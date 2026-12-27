#!/usr/bin/env python3
# bench/render.py — render a bench/run.sh results TSV as Markdown (one table per workload plus
# the ratio summary). Usage: python3 -I bench/render.py RESULTS.tsv [env.txt] > RESULTS.md
#
# Configurations run at different input sizes (the interpreter and Python get smaller inputs),
# so every comparison is made on time per unit of work (ns/unit, from the BEST wall time):
# a linear extrapolation that includes each configuration's fixed start-up cost. The unit per
# workload is defined in units() below.
import csv
import os
import sys

ORDER = ["c-O2", "c-O0", "rust-O", "rust-debug", "node", "bun", "python",
         "ax-typed", "ax-typed-gc", "ax-dyn", "ax-dyn-gc", "ax-region-gc",
         "ax-own", "ax-own-gc",
         "ax-interp", "ax-interp-gc", "ax-jit"]

UNIT_NAME = {
    "ledger": "transaction", "strscan": "byte", "fib": "call", "binary_trees": "node",
    "closures": "element", "intloop": "iteration", "floatloop": "iteration",
    "strbuild": "number appended", "list_sum": "element", "dict_str": "insert+lookup",
    "enum_interp": "evaluation (17 nodes)", "effect_resume": "perform", "effect_abort": "try",
}


def journal_bytes(n, target):
    p = os.path.join(target, "journals", f"journal-{n}.txt")
    try:
        return os.path.getsize(p)
    except OSError:
        return n * 125


def units(w, args, target):
    a = args.split()
    if w == "ledger":
        return int(a[0][2:])
    if w == "strscan":
        return int(a[0]) * journal_bytes(int(a[1][2:]), target)
    n = int(a[0])
    if w == "fib":
        x, y = 0, 1
        for _ in range(n + 1):
            x, y = y, x + y
        return 2 * x - 1
    if w == "binary_trees":
        total = (2 ** (n + 2) - 1) + (2 ** (n + 1) - 1)
        for d in range(4, n + 1, 2):
            total += 2 ** (n - d + 4) * (2 ** (d + 1) - 1)
        return total
    if w == "closures":
        return n * 1000
    return n


def fnum(x, digits=2):
    if x is None:
        return ""
    if x >= 100:
        return f"{x:,.0f}"
    if x >= 10:
        return f"{x:.1f}"
    return f"{x:.{digits}f}"


def ratio(a, b):
    if a is None or b is None or b == 0:
        return None
    return a / b


def fx(r):
    if r is None:
        return "—"
    if r >= 10:
        return f"{r:,.0f}x"
    if r >= 0.1:
        return f"{r:.1f}x"
    return f"{r:.2g}x"


def main():
    tsv = sys.argv[1]
    env = sys.argv[2] if len(sys.argv) > 2 else None
    target = os.path.join(os.path.dirname(os.path.abspath(tsv)), "..", "target")
    rows = list(csv.DictReader(open(tsv), delimiter="\t"))
    if not rows:
        print("no results")
        return
    commit, date = rows[0]["commit"], rows[0]["date"]
    by_w = {}
    for r in rows:
        by_w.setdefault(r["workload"], {})[r["config"]] = r
        r["nsu"] = None
        if r["status"] == "ok" and r["best_wall_s"]:
            r["nsu"] = float(r["best_wall_s"]) * 1e9 / units(r["workload"], r["args"], target)

    print(f"# Benchmark results — commit `{commit}`, {date}")
    print()
    print(f"These numbers describe commit `{commit}` only: the compiler is changing daily.")
    print("The machine was shared with other compile jobs while this ran, so timings are noisy;")
    print("the tables report the best and the median of the runs. Checked arithmetic (overflow and")
    print("division-by-zero traps) is always on in Artex. All numbers are single-threaded.")
    print()
    if env and os.path.exists(env):
        print("```")
        print(open(env).read().strip().replace("# ", ""))
        print("```")
        print()
    print("Size classes: `full` (compiled languages, node, bun, native Artex), `slow` (Python),")
    print("`interp` (the Artex interpreter and JIT: far smaller inputs, see the README). Comparisons")
    print("across size classes use ns per unit of work from the best wall time, a linear")
    print("extrapolation that includes start-up cost (it flatters nobody at the small sizes:")
    print("start-up is a larger share there).")
    print()

    # ---- summary ----
    print("## Summary: Artex native typed against the others (ratios of ns/unit; >1x = Artex slower)")
    print()
    print("| workload | unit | ax-typed ns/unit | vs C -O2 | vs Rust -O | vs node | vs Python | own backend / typed | dyn / typed | GC time cost | GC peak RSS (off → on) | interp-gc / native | interp-gc / Python |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for w, cs in by_w.items():
        t = cs.get("ax-typed", {}).get("nsu")
        def n(c):
            return cs.get(c, {}).get("nsu")
        def rss(c):
            v = cs.get(c, {}).get("max_rss_kb")
            return int(v) / 1024 if v else None
        gc_t = ratio(n("ax-typed-gc"), t)
        r0, r1 = rss("ax-typed"), rss("ax-typed-gc")
        gc_m = f"{fnum(r0, 0)} → {fnum(r1, 0)} MB" if r0 and r1 else "—"
        tcell = fnum(t) if t is not None else cs.get("ax-typed", {}).get("status", "—")
        if t is None and r1 is not None and n("ax-typed-gc") is not None:
            tcell += f" (gc: {fnum(n('ax-typed-gc'))})"
            t_for = n("ax-typed-gc")
        else:
            t_for = t
        print(f"| {w} | {UNIT_NAME.get(w, '')} | {tcell} | {fx(ratio(t_for, n('c-O2')))} | {fx(ratio(t_for, n('rust-O')))} | "
              f"{fx(ratio(t_for, n('node')))} | {fx(ratio(t_for, n('python')))} | {fx(ratio(n('ax-own') if t is not None else n('ax-own-gc'), t_for))} | {fx(ratio(n('ax-dyn'), t))} | "
              f"{fx(gc_t)} | {gc_m} | {fx(ratio(n('ax-interp-gc'), t_for))} | {fx(ratio(n('ax-interp-gc'), n('python')))} |")
    print()
    print("Where `ax-typed` did not finish (CAP: the 6 GB address-space cap, since a plain native")
    print("build never frees), the ratios use the collected build `ax-typed-gc` instead (marked).")
    print()

    # ---- per workload ----
    for w, cs in by_w.items():
        print(f"## {w}")
        print()
        print(f"Unit: one {UNIT_NAME.get(w, 'unit')}.")
        print()
        print("| config | size | args | status | best s | median s | cpu s | ns/unit | peak RSS MB | binary KB | build s | note |")
        print("|---|---|---|---|---|---|---|---|---|---|---|---|")
        for c in ORDER:
            r = cs.get(c)
            if not r:
                continue
            ok = r["status"] == "ok"
            rss = int(r["max_rss_kb"]) / 1024 if r["max_rss_kb"] else None
            binkb = int(r["bin_bytes"]) / 1024 if r["bin_bytes"] else None
            note = (r["note"] or "").replace("|", "/")[:160]
            print(f"| {c} | {r['size_class']} | `{r['args'].replace('@J', 'J')}` | {r['status']} | "
                  f"{r['best_wall_s'] if ok else ''} | {r['median_wall_s'] if ok else ''} | {r['median_cpu_s'] if ok else ''} | "
                  f"{fnum(r['nsu']) if ok else ''} | {fnum(rss, 0) if rss else ''} | {fnum(binkb, 0) if binkb else ''} | "
                  f"{r['build_s']} | {note} |")
        print()


main()
