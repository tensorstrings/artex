#!/usr/bin/env python3
"""Wall time, peak memory by process, and phase timings of the Artex toolchain (artex-9dz, artex-2go.1).

    python3 bench/memory.py [--axc PATH] [--runs N] [--only SUBSTRING] [--units a,b] [--gc 0|1] [--json OUT]

Works on temporary copies of apps/ledger and compiler/selfhost. For the ledger and the compiler each
command is measured cold (empty runtime cache), warm (the same input again) and after one edit (a new
function in the entry file). A sample whose exit code, verdict text or test count is wrong is rejected
and makes the run fail. Peaks: per program, the largest resident size of any one process running it
(sampled, and the kernel's high-water mark where /proc has it); `tree`, the largest sum over the live
processes. Phases are the compiler's AX_PHASE_MEM lines, timed on arrival.
"""
import argparse, json, os, re, shutil, statistics, subprocess, sys, tempfile, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LINUX = os.path.isdir("/proc/self")


def tree(root):
    """[(program, rss_kb, high_water_kb)] of `root` and its descendants."""
    procs, kids = {}, {}
    if LINUX:
        for d in os.listdir("/proc"):
            if not d.isdigit():
                continue
            try:
                with open(f"/proc/{d}/status") as f:
                    st = dict(l.rstrip("\n").split(":\t", 1) for l in f if ":\t" in l)
                kb = lambda k: int(st.get(k, "0").split()[0])
                procs[int(d)] = (st["Name"], kb("VmRSS"), kb("VmHWM"))
                kids.setdefault(int(st["PPid"]), []).append(int(d))
            except (OSError, KeyError, ValueError):
                pass
    else:
        out = subprocess.run(["ps", "-axo", "pid=,ppid=,rss=,comm="], capture_output=True, text=True).stdout
        for l in out.splitlines():
            p = l.split(None, 3)
            if len(p) == 4:
                procs[int(p[0])] = (os.path.basename(p[3]), int(p[2]), int(p[2]))
                kids.setdefault(int(p[1]), []).append(int(p[0]))
    todo, res = [root], []
    while todo:
        n = todo.pop()
        if n in procs:
            res.append(procs[n])
        todo += kids.get(n, [])
    return res


def label(name):
    name = name.strip("()")     # macOS shows an exiting process this way
    if name.startswith("axc"):
        return "axc"
    if name.startswith("clang") or name in ("ld", "ld.lld", "ld-prime"):
        return "clang"
    if name in ("sh", "bash", "dash", "zsh", "ps"):
        return "shell"
    return "program"


def measure(argv, env, cwd):
    phases, err, peak, best = [], [], {}, 0
    t0 = time.monotonic()
    # the parser recurses deeply; scripts/ax lifts the limit the same way
    argv = ["bash", "-c", 'ulimit -Ss $(ulimit -Hs); exec "$@"', "bash"] + argv
    p = subprocess.Popen(argv, cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    out = []

    def read_err():
        for l in p.stderr:
            m = re.match(r"PHASEMEM (.*): maxrss_kb=(\d+)", l)
            if m:
                phases.append([m.group(1), round(time.monotonic() - t0, 3), int(m.group(2))])
            else:
                err.append(l)

    ts = [threading.Thread(target=read_err), threading.Thread(target=lambda: out.append(p.stdout.read()))]
    for t in ts:
        t.start()
    while p.poll() is None:
        total = 0
        for name, rss, hwm in tree(p.pid):
            total += rss
            k = label(name)
            peak[k] = max(peak.get(k, 0), hwm)
        best = max(best, total)
        time.sleep(0.02)
    wall = time.monotonic() - t0
    for t in ts:
        t.join()
    return dict(rc=p.returncode, wall=round(wall, 3), tree_kb=best, peak_kb=peak, phases=phases,
                out=out[0], err="".join(err))


def test_count(path):
    return len(set(re.findall(r"^(?:pub )?fn (test_\w+)\(\)", open(path).read(), re.M)))


def receipt(r):
    """the proof counts of a verify run: a sample that proves less than the first one is rejected."""
    m = re.search(r"(\d+ proved \(checked\), \d+ assumed, \d+ not proved)", r["out"])
    return m.group(1) if m else ""


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--axc", default=f"{ROOT}/compiler/target/native/axc")
    ap.add_argument("--runs", type=int, default=1)
    ap.add_argument("--only", default="", help="only the measurements whose name contains this")
    ap.add_argument("--units", default="ad,diag,natdim,dynarith,acir", help="compiler test units to run")
    ap.add_argument("--gc", default="0", help="AX_GC for every process")
    ap.add_argument("--json")
    a = ap.parse_args()
    axc = os.path.abspath(a.axc)
    tmp = tempfile.mkdtemp(prefix="artex-mem-")
    led, comp, cache = f"{tmp}/ledger", f"{tmp}/selfhost", f"{tmp}/cache"
    shutil.copytree(f"{ROOT}/apps/ledger", led)
    shutil.copytree(f"{ROOT}/compiler/selfhost", comp)
    env = {k: v for k, v in os.environ.items() if not k.startswith("AX_")}
    host = subprocess.run(["bash", "-c", f'. "{ROOT}/scripts/native-host.sh"; echo $AX_HOST'], capture_output=True, text=True).stdout.strip()
    env.update(AX_HOST=host, AX_GC=a.gc, AX_PHASE_MEM="1", AX_RT_SRC=f"{ROOT}/compiler/selfhost/rt.ax", TMPDIR=tmp,
               AX_GC_SRC=f"{ROOT}/compiler/selfhost/gc.ax", AX_STD_DIR=f"{ROOT}/lib/std", AX_RT_CACHE=cache,
               AX_INTERP_SRC=f"{ROOT}/compiler/selfhost/artex.ax")
    interp = os.path.join(os.path.dirname(axc), "interp.o")
    if os.path.exists(interp):
        env["AX_INTERP_LIB"] = interp

    app = f"{led}/tests/app_tests.ax"
    verified = lambda r: re.search(r"\(\d+ proved, 0 refuted\), 0 rejected", r["out"]) and receipt(r)
    ir = lambda r: "define i64 @ax_axc_main" in r["out"] and r["out"].rstrip().endswith("}")
    jobs = []
    for cmd, f, good in [
        ("check", f"{led}/main.ax", lambda r: r["out"].strip() == "ok"),
        ("build", f"{led}/main.ax", lambda r: "ax: built" in r["out"]),
        ("verify", f"{led}/main.ax", verified),
        ("test", app, lambda r: f"{test_count(app)} passed, 0 failed" in r["out"]),
    ]:
        jobs.append((f"ledger {cmd}", [cmd, f], f, good, True))
    ent = f"{comp}/artex.ax"
    jobs.append(("compiler emit", ["emit", ent, "axc_main"], ent, ir, True))
    jobs.append(("compiler check", ["check", ent], ent, lambda r: r["out"].strip() == "ok", True))
    jobs.append(("compiler verify", ["verify", ent], ent, verified, True))
    jobs.append(("compiler build", ["build", ent], ent, lambda r: "ax: built" in r["out"], True))
    for u in filter(None, a.units.split(",")):
        f = f"{comp}/tests/{u}_tests.ax"
        jobs.append((f"unit {u}", ["test", f], f, lambda r, f=f: f"{test_count(f)} passed, 0 failed" in r["out"], False))

    bad, rows, edits = 0, [], 0
    print(f"{'measurement':30} {'wall s':>8} {'tree MB':>8} {'axc':>7} {'clang':>7} {'program':>8}")
    for name, args, edit, good, states in jobs:
        if a.only not in name:
            continue
        first = None
        for state in ("cold", "warm", "edit") if states else ("warm",):
            runs = []
            for _ in range(a.runs):
                if state == "cold":
                    shutil.rmtree(cache, ignore_errors=True)
                os.makedirs(cache, exist_ok=True)
                if state == "edit":
                    edits += 1
                    with open(edit, "a") as f:
                        f.write(f"\nfn bench_edit_{edits}(x: i64) -> i64 {{ x + {edits} }}\n")
                r = measure([axc] + args, env, tmp)
                first = first or receipt(r)
                if r["rc"] != 0 or not good(r) or receipt(r) != first:
                    bad += 1
                    print(f"REJECTED {name} [{state}]: exit {r['rc']}, wrong verdict or test count\n{r['out'][-400:]}{r['err'][-400:]}")
                    continue
                m = re.search(r"(\d+) passed, 0 failed", r["out"])
                r["tests"] = int(m.group(1)) if m else None
                del r["out"], r["err"]
                runs.append(r)
            if not runs:
                continue
            mb = lambda k: max(r["peak_kb"].get(k, 0) for r in runs) / 1024
            print(f"{name + ' [' + state + ']':30} {statistics.median(r['wall'] for r in runs):8.2f} "
                  f"{max(r['tree_kb'] for r in runs) / 1024:8.0f} {mb('axc'):7.0f} {mb('clang'):7.0f} {mb('program'):8.0f}", flush=True)
            rows.append(dict(name=name, state=state, runs=runs))
    if a.json:
        json.dump(dict(host=host, gc=a.gc, rows=rows), open(a.json, "w"), indent=1)
    shutil.rmtree(tmp)
    sys.exit(1 if bad else 0)


main()
