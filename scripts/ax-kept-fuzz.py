#!/usr/bin/env python3
"""ax-kept-fuzz: random programs that keep functions which perform (in lists, fields, variables, results of functions) and
call them later, under handlers with and without values, handlers whose clauses ask further out, stop the block or work on after
`resume`, `try`, `defer`, loops that are left early, functions that hand them on, and tasks of std::task (ADR-0295).
The nearest handler around the call must answer.
The native program must print and stop like both interpreters; one program in three is also run with the collector, one with
AX_DROPS=check, one with LLVM. A fallback to the interpreter is a failure.
usage: ax-kept-fuzz.py [seed] [programs] [jobs]"""
import random,subprocess as S,sys,os,tempfile
from concurrent.futures import ThreadPoolExecutor
seed,count,jobs=[int(a) for a in (sys.argv[1:]+['1','100','4'][len(sys.argv)-1:])]
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE='''use std::task::{group, scope, spawn}
effect Ask { ask(n: i64) -> i64 }
effect Log { note(s: Str) -> i64 }
effect Fail { fail(n: i64) -> Never }
effect Stop { stop(n: i64) -> Never }
handler Out for Ask { ask(n) => resume(n + 1) }
handler Val(k: i64) for Ask { ask(n) => resume((n * k + 3) % 101) }
handler Via for Ask { ask(n) => resume(ask(n + 1) + 10) }
handler Tells for Ask {
    ask(n) => {
        note("a${n}")
        resume(n * 2 % 101)
    }
}
handler Quit for Ask { ask(n) => if n % 5 == 0 { 0 - n } else { resume(n) } }
handler Dbl for Ask {
    ask(n) => {
        let r = resume(n + 2)
        r * 2 % 211
    }
}
handler Far for Ask {
    ask(n) => {
        let r = resume(ask(n + 1) % 50)
        r + ask(r % 7)
    }
}
handler Never for Ask { ask(n) => if n > 90 { fail(n) } else { resume(n + 4) } }
handler Into(xs: List[Str]) for Log {
    note(s) => {
        push(xs, s)
        resume(len(xs))
    }
}
handler Pre(p: Str) for Log { note(s) => resume(note(p + s)) }
fn add(ts: List[i64], n: i64) -> i64 {
    push(ts, n + len(ts))
    0
}
struct Job { run: (i64) -> i64, k: i64 }
fn quiet(n: i64) -> i64 { n % 13 }
fn asks(n: i64) -> i64 performs ask { ask(n) + ask(n + 1) }
fn down(n: i64) -> i64 performs ask, note { if n <= 0 { note("end") } else { ask(n) + down(n - 1) } }
fn odd(n: i64) -> i64 performs fail { if n % 3 == 1 { fail(n) } else { n } }
fn quits(n: i64) -> i64 performs stop { if n % 4 == 2 { stop(n) } else { n + 2 } }
fn call(f: Dyn, n: i64) -> i64 { f(n) }
fn under(f: Dyn, n: i64) -> i64 { with Val(n % 7) { f(n) + 1 } }
fn nest(f: Dyn, n: i64) -> i64 { if n % 5 == 0 { f(n) } else { with Via { nest(f, n % 5 - 1) + asks(n) } } }
fn all(fs: List[Dyn], n: i64) -> i64 {
    var s := 0
    for f in fs { s := (s * 3 + f(n)) % 1009 }
    s
}
fn tidy(f: Dyn, n: i64) -> i64 {
    defer { print("d${n} ") }
    f(n)
}
fn safe(f: Dyn, n: i64) -> i64 { try { f(n) } handle Fail(e) => e + 500 }
fn upto(fs: List[Dyn], n: i64) -> i64 {
    var s := 0
    for i in 0..n {
        if i == 3 { continue }
        s := (s + with Val(i + 2) {
            if s > 400 { break }
            fs[i % len(fs)](i)
        }) % 1009
    }
    s
}
fn mk(k: i64) -> Dyn { with Val(50) { fn(n) => ask(n + k) } }
'''
def ex(r,vs,fs,d):
    k=r.randrange(19 if d>0 else 3); e=lambda:ex(r,vs,fs,d-1); f=lambda:fn(r,vs,fs,d-1)
    if k==0: return str(r.randrange(9))
    if k in(1,2): return r.choice(vs)
    if k==3: return f"({e()} + {e()}) % 211"
    if k==4: return f"(if {e()} % 2 == 0 {{ {e()} }} else {{ {e()} }})"
    if k==5: return f"{r.choice(['ask','asks','quiet','odd','quits'])}({e()})"
    if k==6: return f"down({e()} % 4)"
    if k==7: return f"note(\"n${{{r.choice(vs)}}}\")"
    if k==8: return f"(with {r.choice(['Out','Via','Tells','Quit','Dbl','Far','Never','Val('+r.choice(vs)+')'])} {{ {e()} }})"
    if k==9: return f"(with Pre(\"p${{{r.choice(vs)}}}\") {{ {e()} }})"
    if k==10: return f"(try {{ {e()} }} handle {r.choice(['Fail','Stop'])}(e) => (e + {ex(r,vs,fs,max(d-2,0))}) % 211)"
    if k in(11,12): return f"{r.choice(['call','under','safe','tidy','nest'])}({f()}, {e()})"
    if k==13: return f"{r.choice(['all','upto'])}([{', '.join(f() for _ in range(r.randrange(1,4)))}], {e()} % 6)"
    if k==14: return f"(Job({f()}, 1).run)({e()})"
    if k in(17,18): return tasks(r,vs,fs,d)
    if fs: return f"{r.choice(fs)}({e()})"
    return f"mk({e()})({e()})"
# tasks add to a list, as the value of a task is not used; one in eight is started inside a `with` that does not wait
def tasks(r,vs,fs,d):
    e=lambda:ex(r,vs,fs,d-1); job=lambda:f"spawn(fn() => add(ts, {e()}))"
    late=f"with Val(3) {{ {job()} }}" if r.random()<.12 else job()
    inner=f"spawn(fn() => add(ts, group(fn() => {{\n            {job()}\n            {e()}\n        }})))" if d>1 and r.random()<.5 else job()
    return f"{{\n        let ts: List[i64] = []\n        let v = scope(fn() => {{\n    {late}\n    {inner}\n    {e()}\n        }})\n        for t in ts {{ note(\"t${{t % 100}}\") }}\n        v + len(ts)\n    }}"
def fn(r,vs,fs,d):
    k=r.randrange(6)
    if k==0: return r.choice(['asks','quiet','odd','quits'])
    if k==1 and fs: return r.choice(fs)
    if k==2: return f"mk({r.choice(vs)})"
    v=r.choice(['x','y','z']); return f"fn({v}: i64) => {ex(r,vs+[v],fs,max(d,0))}"
def prog(s):
    r=random.Random(s); o=[PRE]; cs=[]
    for i in range(4):
        b=[]; fs=[]
        for j in range(r.randrange(1,4)):
            b.append(f"    let f{j}{r.choice([': Dyn',''])} = {fn(r,['n','m'],fs,2) if r.random()<.6 else 'with Out { '+fn(r,['n','m'],fs,2)+' }'}"); fs.append(f"f{j}")
        b.append(f"    let q: List[Dyn] = [{', '.join(fs)}]")
        fs+= [f"q[{j}]" for j in range(len(fs))]
        o.append(f"fn t{i}(n: i64, m: i64) -> i64 {{\n"+"\n".join(b)+f"\n    {ex(r,['n','m'],fs,3)} + all(q, m)\n}}")
        for a,c in((1,2),(6,0),(13,5)):
            t=f"t{i}({a}, {c})"
            cs.append(f'    print("t{i} ${{try {{ try {{ with Into(xs) {{ with Out {{ {t} }} }} }} handle Fail(e) => 5000 + e }} handle Stop(e) => 7000 + e}}\\n")')
    bare=r.random()<.15        # a call with no handler around; `ax check` refuses it where it can follow the function, not out of a list of Dyn
    o.append("fn main() -> i64 {\n    let xs: List[Str] = list()\n"+"\n".join(cs)+"\n    for x in xs { print(\"${x} \") }\n"+("    let kept: List[Dyn] = [mk(1)]\n    print(\"${kept[0](2)}\\n\")\n" if bare else "")+"    0\n}"); return "\n".join(o)
def run(s):
    d=tempfile.mkdtemp(prefix="kf"); f=d+"/p.ax"; open(f,"w").write(prog(s)); e=dict(os.environ,AX_STD_DIR=R+"/lib/std")
    out=[]
    more=[{"AX_GC":"1"},{"AX_DROPS":"check"},{"AX_BACKEND":"llvm"}][s%3]
    for v in({},more):
        b=S.run([R+"/scripts/ax","build","p.ax"],cwd=d,capture_output=True,text=True,env=dict(e,**v)); m=b.stdout+b.stderr
        if not os.path.exists(d+"/p"): return s,"BUILD",m[:400],d
        if "not AOT-native" in m: return s,"slow",m[:400],d
        out.append((str(v),S.run([d+"/p"],capture_output=True,text=True,timeout=60,env=dict(e,**v)))); os.remove(d+"/p")
    for i in("eval","prep"): out.append((i,S.run([R+"/compiler/target/native/axc","interp-run",f],capture_output=True,text=True,timeout=120,env=dict(e,AX_INTERP=i))))
    err=lambda p: next((l for l in (p.stdout+p.stderr).split("\n") if l.startswith("error: ")), "") if p.returncode else ""
    key=lambda p: (p.stdout.split("error: ")[0].split(),p.returncode,err(p))
    a=out[-2][1]
    for n,p in out:
        if key(p)!=key(a): return s,"RED",f"{n}: {(p.stdout+p.stderr)[-200:]!r} | eval: {(a.stdout+a.stderr)[-200:]!r}",d
    S.run(["rm","-r",d]); return s,"stops" if a.returncode else "ok",err(a),d
c={}
if __name__=="__main__":
    with ThreadPoolExecutor(jobs) as p:
        for s,k,m,d in p.map(run,range(seed,seed+count)):
            c[k]=c.get(k,0)+1
            if k not in("ok","stops") and c[k]<=5: print(s,k,d,m)
    print(c)
    sys.exit(0 if set(c)<={"ok","stops"} and c.get("ok",0)>count//2 else 1)
