#!/usr/bin/env python3
"""Run many test units as one program (artex-j5k3). scripts/ax-test.sh calls it.

About seventy test units import the compiler. Alone, each of them compiles the compiler again: 95% of the
suite's work. A bundle is a unit that `use`s many test units, so the compiler is compiled once; the runner
of `ax test` gives each test its own result and goes on after a test that ends the process (ADR-0187).

  ax-test-bundle.py plan                      <group> TAB <unit>.. for each group, on standard output
  ax-test-bundle.py native RES GROUP UNIT..   write the bundle, run it; RES/<unit>.ax.log and .rc per unit
  ax-test-bundle.py interp RES NAME UNIT..    some units of one group on the interpreter; .ilog, .irc, .isec
                                              (fewer units cannot give a name a new meaning: the last
                                              definer of a clean bundle is in every program that needs it)

Which units go where: every `*_tests.ax` that imports the compiler is in group `main`, unless
compiler/selfhost/tests/bundles.txt gives it another group or `alone`. Exit 3: the bundle gave no results.
"""
import os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SH = ROOT + "/compiler/selfhost"
TESTS = SH + "/tests"
USE = re.compile(r"^\s*(?:pub\s+)?use\s+(\w+(?:::\w+)*)", re.M)
TEST = re.compile(r"^(?:pub\s+)?fn\s+(test_\w+)", re.M)
RESULT = re.compile(r"  (PASS|FAIL) (\w+)")


def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def imports_compiler(path, seen):
    if path.endswith("/selfhost/llvm.ax"):
        return True
    if path in seen:
        return False
    seen.add(path)
    for use in USE.findall(read(path)):
        dep = f"{SH}/{use.replace('::', '/')}.ax"
        if not use.startswith("std::") and os.path.exists(dep) and imports_compiler(dep, seen):
            return True
    return False


def plan():
    names = [f[:-3] for f in sorted(os.listdir(TESTS)) if f.endswith("_tests.ax")]
    given = {}
    for line in read(TESTS + "/bundles.txt").splitlines():
        if line and not line.startswith("#"):
            unit, group, why = line.split("\t", 2)
            if unit not in names or not why.strip():
                sys.exit(f"ax-test-bundle: bundles.txt: `{unit}` is not a test unit or has no reason")
            given[unit] = group
    groups = {}
    for unit in names:
        group = given.get(unit) or ("main" if imports_compiler(f"{TESTS}/{unit}.ax", set()) else "alone")
        if group != "alone":
            groups.setdefault(group, []).append(unit)
    for group, units in groups.items():
        print("\t".join([group] + units))


def keys_of(units):
    """[(unit, test, its name in the bundle)]: of equal names all but the last are renamed (ADR-0122)."""
    last, rows = {}, []
    for unit in units:
        for test in TEST.findall(read(f"{TESTS}/{unit}.ax")):
            last[test] = unit
            rows.append((unit, test))
    return [(u, t, t if last[t] == u else f"tests__{u}__{t}") for u, t in rows]


def split(text, rows):
    """Per unit: its lines, with each test's own output before its result line. Rest: lines of no test."""
    where = {key: (unit, test) for unit, test, key in rows}
    logs, got, held = {}, {}, []
    for line in text.splitlines(keepends=True):
        m = RESULT.match(line)
        if m and m.group(2) in where:
            unit, test = where[m.group(2)]
            logs.setdefault(unit, {})[test] = held + [line.replace(m.group(2), test, 1)]
            got.setdefault(unit, {})[test] = m.group(1)
            held = []
        else:
            held.append(line)
    return logs, got, held


def write_unit(res, unit, log, rc, head, tests, got):
    missing = [t for t in tests if t not in got]
    bad = sum(got[t] == "FAIL" for t in got)
    with open(f"{res}/{unit}.ax.{log}", "w") as f:
        f.write(head)
        f.writelines(got.lines)
        f.write(f"  {len(got) - bad} passed, {bad} failed\n")
        for t in missing:
            f.write(f"==> FAIL: {unit}: {t} gave no result\n")
    with open(f"{res}/{unit}.ax.{rc}", "w") as f:
        f.write(f"{1 if bad or missing else 0}\n")


class Results(dict):
    lines = ()


def finish(res, units, rows, text, log, rc, head):
    logs, got, rest = split(text, rows)
    for unit in units:
        r = Results(got.get(unit, {}))
        tests = [t for u, t, _ in rows if u == unit]
        r.lines = [line for t in tests for line in logs.get(unit, {}).get(t, [])]   # in the order of the source
        write_unit(res, unit, log, rc, head.format(unit), tests, r)
    return rest


def run(cmd, env):
    p = subprocess.run(cmd, env=dict(os.environ, **env), cwd=ROOT, stdin=subprocess.DEVNULL,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return p.returncode, p.stdout.decode("utf-8", "replace")


def write_bundle(name, units):
    src = f"{TESTS}/bundle_{name}__ntest.ax"
    with open(src, "w") as f:
        f.writelines(f"use tests::{u}\n" for u in units)
    return src


def native(res, group, units):
    src = write_bundle(group, units)
    check = f"{TESTS}/bundle_check_{group}__ntest.ax"     # `ax test` writes files beside the unit
    with open(check, "w") as f:
        f.write(read(TESTS + "/bundle_names.ax"))
    with ThreadPoolExecutor() as pool:
        names = pool.submit(run, [ROOT + "/scripts/ax", "test", check],
                            {"AX_BUNDLE": src, "AX_BACKEND": "own"})
        rc, text = run([ROOT + "/scripts/ax", "test", src], {})
        nrc, ntext = names.result()
    rest = finish(res, units, keys_of(units), text, "log", "rc", "==> ax test {}.ax\n")
    # a unit on the interpreter would take the whole bundle there: as wrong as no result at all
    if not re.search(r"^  \d+ passed, \d+ failed$", text, re.M) or re.search(r"^note: ", text, re.M):
        print(f"==> FAIL: the test bundle `{group}` did not run natively (rc {rc}); each of its units runs alone.")
        print("    Give the unit named here another group or `alone` in compiler/selfhost/tests/bundles.txt:")
        print("".join("    " + line + "\n" for line in (text or "(no output)").splitlines()[:12]))
        return 3
    print(f"==> test bundle `{group}`: {len(units)} units in one program; {ntext.strip().splitlines()[0]}")
    if nrc != 0:
        print(f"==> FAIL: in the bundle `{group}` a name means another function than in the unit alone:\n{ntext}")
        return 1
    extra = [line for line in rest if line.startswith("error:")]
    if rc != 0 and extra:
        print("".join(extra))
        return 1
    return 0


def interp(res, name, units):
    src, rows, t0 = write_bundle(name, units), keys_of(units), time.time()
    rc, text = run(["timeout", str(300 * len(units)), ROOT + "/compiler/target/native/axc", "interp-test", src], {})
    rest = finish(res, units, rows, text, "ilog", "irc", "")
    for unit in units:
        if rc != 0 and rest:   # said before or after the tests, so it is about each of these units
            with open(f"{res}/{unit}.ax.ilog", "a") as f:
                f.writelines(line for line in rest if line.startswith("error:"))
        with open(f"{res}/{unit}.ax.isec", "w") as f:
            f.write(f"{int(time.time() - t0)}\n")
    return 0


def main():
    mode, args = sys.argv[1], sys.argv[2:]
    if mode == "plan":
        return plan()
    if mode == "native":
        return native(args[0], args[1], args[2:])
    return interp(args[0], args[1], args[2:])


if __name__ == "__main__":
    sys.exit(main())
