#!/usr/bin/env python3
"""ax-fnval-fuzz: random programs that pass functions (lambdas with captures, names, shadowed names) to
map/filter/fold and to functions of their own, under raising, resuming and stopping handlers (ADR-0215).
The native program must print what the interpreter prints for the same program with every such function
hidden behind `op(..)`, which the specializer cannot see through. A fallback to the interpreter also fails,
except for `rw`, which wraps its own argument and calls itself: that needs a stored function (ADR-0215).
usage: ax-fnval-fuzz.py [seed] [programs] [jobs]"""
import random,subprocess as S,sys,os,tempfile
from concurrent.futures import ThreadPoolExecutor
seed,count,jobs=[int(a) for a in (sys.argv[1:]+['1','100','4'][len(sys.argv)-1:])]
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRE='''use std::list::{map, filter, fold, sort_by}
effect Fail { raise(code: i64) -> Never }
effect Ask { ask(x: i64) -> i64 }
handler Add for Ask { ask(x) => resume(x + 100) }
handler Dbl for Ask { ask(x) => { let u = resume(x)  u * 2 } }
handler Quit for Ask { ask(x) => 0 - x }
enum T { P(i64, i64) }
fn rz(a: i64, m: i64) -> i64 performs raise { if a % 7 == m { raise(a) } else { a + 1 } }
fn aq(a: i64) -> i64 performs ask { if a % 3 == 0 { ask(a) } else { a } }
fn b(y: Dyn) -> Dyn { y * 2 + 1 }
fn ap[E](f: (Dyn) -> Dyn performs E, x: Dyn) -> Dyn performs E { f(x) }
fn tw[E](f: (Dyn) -> Dyn performs E, x: Dyn) -> Dyn performs E { ap(f, f(x) % 50) }
fn sh[E](f: (Dyn) -> Dyn performs E, x: Dyn) -> Dyn performs E { let b = x + 3  f(b) - b }
fn sel[E](f: (Dyn) -> Dyn performs E, g: (Dyn) -> Dyn performs E, x: Dyn) -> Dyn performs E { if x % 2 == 0 { f(x) } else { g(x) } }
fn wr[E](f: (Dyn) -> Dyn performs E, x: Dyn) -> Dyn performs E { ap(fn(y) => f(y) + x, x + 1) }
fn rw[E](f: (Dyn) -> Dyn performs E, n: i64) -> Dyn performs E { if n < 1 { f(n) } else { rw(fn(y) => (f(y) + n) % 91, n - 1) } }
fn op(f: Dyn) -> Dyn { f }
fn sum(xs: Dyn) -> i64 { fold(xs, 0, fn(a, x) => (a * 3 + x) % 10007) }
'''
def ex(r,vs,d,ef):
    k=r.randrange(9 if d>0 else 3)
    if k==0: return str(r.randrange(0,9))
    if k in(1,2): return r.choice(vs)
    if k==3: return f"({ex(r,vs,d-1,ef)} + {ex(r,vs,d-1,ef)})"
    if k==4: return f"({ex(r,vs,d-1,ef)} * {r.randrange(1,4)} % 97)"
    if k==5: return f"(if {ex(r,vs,d-1,ef)} % 2 == 0 {{ {ex(r,vs,d-1,ef)} }} else {{ {ex(r,vs,d-1,ef)} }})"
    if k==6:
        if ef=='raise': return f"rz({ex(r,vs,d-1,ef)}, {r.randrange(7)})"
        if ef=='ask': return f"aq({ex(r,vs,d-1,ef)})"
        return r.choice(vs)
    if k==7: return hof(r,vs,d-1,ef)
    return f"b({ex(r,vs,d-1,ef)})" if "b" not in vs else r.choice(vs)
N=[0]
def fnv(*a): return f"@({fnv0(*a)})"
def fnv0(r,vs,d,ef,names):
    if r.random()<.2: return "b"
    v=r.choice(names); return f"fn({v}) => {ex(r,vs+[v],d,ef)}"
def hof(r,vs,d,ef):
    nm=["x","y","z","b1","n","m","b"]
    k=r.randrange(9); a=lambda:ex(r,vs,max(d-1,0),ef); f=lambda:fnv(r,vs,max(d,0),ef,nm)
    if k==0: return f"ap({f()}, {a()})"
    if k==1: return f"tw({f()}, {a()})"
    if k==2: return f"sh({f()}, {a()})"
    if k==3: return f"sel({f()}, {f()}, {a()})"
    if k==6: return f"wr({f()}, {a()})"
    if k==7: return f"rw({f()}, {a()} % 5)"
    L=f"[{', '.join(a() for _ in range(r.randrange(1,4)))}]"
    if k==4: return f"sum(map({L}, {f()}))"
    if k==8: return f"sum(sort_by({L}, @(fn(w, v) => {ex(r,vs+['w','v'],max(d,0),ef)} % 5 - 2)))"
    return f"sum(filter({L}, @(fn(w) => {ex(r,vs+['w'],max(d,0),ef)} % 2 == 0)))"
def prog(s):
    r=random.Random(s); o=[PRE]; cs=[]
    for i in range(6):
        ef=r.choice(['raise','raise','ask','ask','none']); body=hof(r,['n','m'],2,ef)
        if r.random()<.3: body=f"match P(n + 1, m) {{ P(p, q) => {hof(r,['n','m','p','q'],2,ef)} }}"
        if ef=='raise': body=f"try {{ {body} }} handle Fail(c) => 5000 + c"
        if ef=='ask': body=f"with {r.choice(['Add','Dbl','Quit'])} {{ {body} }}"
        o.append(f"fn t{i}(n: i64, m: i64) -> i64 {{ {body} }}"); cs+= [f'print("t{i} ${{t{i}({a}, {c})}}\\n")' for a,c in((1,2),(6,0),(13,5))]
    o.append("fn main() -> i64 {\n"+"\n".join(cs)+"\n0 }"); return "\n".join(o)
def run(s):
    d=tempfile.mkdtemp(prefix="fj"); f=d+"/p.ax"; src=prog(s); open(f,"w").write(src.replace("@(","(")); g=d+"/q.ax"; open(g,"w").write(src.replace("@(","op(")); e=dict(os.environ,AX_STD_DIR=R+"/lib/std",AX_INTERP="eval")
    b=S.run([R+"/scripts/ax","build","p.ax"],cwd=d,capture_output=True,text=True)
    if not os.path.exists(d+"/p"): return s,"BUILD",(b.stdout+b.stderr)[:300],d
    nat="not AOT-native" not in b.stdout+b.stderr
    x=S.run([d+"/p"],capture_output=True,text=True,timeout=60)
    y=S.run([R+"/compiler/target/native/axc","interp-run",g],capture_output=True,text=True,timeout=120,env=e)
    err=lambda p: next((l for l in (p.stdout+p.stderr).split("\n") if l.startswith("error: ")), "") if p.returncode else ""
    if err(x) and err(x)==err(y): return s,"both refuse",(x.stdout+x.stderr)[:200],d
    if (x.stdout.split(),x.returncode)!=(y.stdout.split(),y.returncode): return s,"RED",(x.stdout+x.stderr)[-150:]+" | "+(y.stdout+y.stderr)[-150:],d
    S.run(["rm","-r",d]); m=(b.stdout+b.stderr)[:330]; return s,"ok" if nat else "recursion" if "`rw$" in m else "slow",m,d
c={}
with ThreadPoolExecutor(jobs) as p:
    for s,k,m,d in p.map(run,range(seed,seed+count)):
        c[k]=c.get(k,0)+1
        if k!="ok" and c[k]<=3: print(s,k,d,m)
print(c)
sys.exit(0 if set(c) <= {"ok","both refuse","recursion"} and c.get("ok",0) > count//2 else 1)
