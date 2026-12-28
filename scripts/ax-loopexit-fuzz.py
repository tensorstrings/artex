#!/usr/bin/env python3
"""Loop invariants against execution (ADR-0234).

Makes loops with random exits (`break`, `continue`, `return`), a random invariant and a claim after the loop, asks
`ax verify`, and runs each accepted loop here for 18 inputs. An accepted invariant must hold at every loop head, and a
proved claim after the loop. Every child runs under 2 GB.

    scripts/ax-loopexit-fuzz.py [first seed] [seeds] [jobs]
"""
import os,random,resource,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); N=R+'/compiler/target/native/axc'; D=tempfile.mkdtemp()
V=['s','i','n']
def ex(r): return r.choice(['s','i','n','%d'%r.randint(-3,9),'s + %d'%r.randint(-2,3),'i + %d'%r.randint(-1,3),'s - i','n - i','s + i'])
def cond(r): return '%s %s %s'%(r.choice(V),r.choice(['<','<=','==','>','>=','!=']),ex(r))
def block(r,d,loop):
    o=[]
    for _ in range(r.randint(1,3)):
        k=r.random()
        if k<.45: o.append(('set',r.choice('si'),ex(r)))
        elif k<.9 and d<2: o.append(('if',cond(r),block(r,d+1,loop),block(r,d+1,loop) if r.random()<.4 else []))
        elif d>0: o.append((r.choice(['break','continue','return']),ex(r))); break
    return o or [('set','s','s')]
def txt(b):
    t=''
    for x in b:
        if x[0]=='set': t+=' %s := %s '%(x[1],x[2])
        elif x[0]=='if': t+=' if %s {%s}'%(x[1],txt(x[2]))+(' else {%s} '%txt(x[3]) if x[3] else ' ')
        elif x[0]=='return': t+=' return %s '%x[1]
        else: t+=' %s '%x[0]
    return t
class Out(Exception): pass
def ev(e,s): return eval(e.replace('&&',' and ').replace('||',' or '),{},s)
def run(b,s):
    for x in b:
        if x[0]=='set': s[x[1]]=ev(x[2],s)
        elif x[0]=='if':
            q=run(x[2] if ev(x[1],s) else x[3],s)
            if q: return q
        else: return x[0]
    return None
def mk(seed):
    r=random.Random(seed); fs=[]
    for j in range(12):
        body=[('set','i','i + 1')]+block(r,0,1) if r.random()<.7 else block(r,0,1)+[('set','i','i + 1')]
        # the two starts are parameters or numbers, so that invariants are often true at the start
        inv=' && '.join(r.choice(['0 <= s','0 <= i','s <= i','s <= 9','i <= n + 1','s >= 0 - 5','i >= s','s != 7','s <= n','0 - 9 <= s']) for _ in range(r.randint(1,2)))
        fs.append((r.randint(-1,2),r.randint(-1,2),r.choice(['i < n','s < n','i <= n','i < 6']),inv,body,r.choice(['i - n','s','i','n - i','s + 1','9 - s','s - n','i - s','6 - i'])))
    return fs
def prog(fs): return 'fn g(x: i64 where 0 <= x) -> i64 { x }\n'+''.join('fn f%d(n: i64) -> i64 { var s := %d  var i := %d  while %s where %s {%s}  g(%s) }\n'%(j,f[0],f[1],f[2],f[3],txt(f[4]),f[5]) for j,f in enumerate(fs))+'fn main() -> i64 { 0 }\n'
lim=lambda: resource.setrlimit(resource.RLIMIT_AS,(2<<30,2<<30))
def ax(c,f): return subprocess.run([N,c,f],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=60,preexec_fn=lim,env=dict(os.environ,AX_STD_DIR=R+'/lib/std')).stdout
def one(seed):
    fs=mk(seed); p='%s/p%d.ax'%(D,seed); bad=[]; acc=[]
    # drop the functions whose invariant is refused: the first error names one line at a time, so test each alone
    for f in fs:
        open(p,'w').write(prog([f])); o=ax('verify',p)
        if 'AX0022' in o: continue
        if 'loopinv' not in o: bad.append(('odd',o[:200],prog([f]))); continue
        pr='1/1 call-site' in o; acc.append(pr)
        for n in range(-4,14):
            s=dict(s=f[0],i=f[1],n=n); ret=False
            for _ in range(60):
                if not ev(f[3],s): bad.append(('INV',n,dict(s),prog([f]))); break
                if not ev(f[2],s): break
                q=run(f[4],s)
                if q=='break': break
                if q=='return': ret=True; break
            else: continue
            if bad: break
            if pr and not ret and ev(f[5],s)<0: bad.append(('POST',n,dict(s),prog([f]))); break
    os.remove(p); return bad,acc
a,k,j=[int(x) for x in sys.argv[1:4]]+[1,200,4][len(sys.argv)-1:]; b=a+k
with ThreadPoolExecutor(j) as ex_: res=list(ex_.map(one,range(a,b)))
acc=[x for r in res for x in r[1]]; bad=[x for r in res for x in r[0]]
print((b-a)*12,'loops,',len(acc),'invariants accepted,',sum(acc),'claims after the loop proved,',len(bad),'WRONG')
for x in bad[:3]: print(*x)
os.rmdir(D)
sys.exit(1 if bad or not sum(acc) else 0)
