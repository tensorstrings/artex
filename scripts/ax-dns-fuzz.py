#!/usr/bin/env python3
"""Fuzz of `std::dns` and of the names in `std::net` and `std::http` (ADR-0292). Two parts, all on this machine:

  strict   answers made from good and bad parts and then damaged. What `std::dns::answer_of` says is held against a second reader in this file, written
           from RFC 1035. A fault or an endless loop ends the driver, and that is an error too.
  live     `lookup`, `connect` and `get` ask servers in this file, over 127.0.0.1: some lie, are silent, fail, shorten, or send from another port.

usage: ax-dns-fuzz.py [seed] [messages] [--llvm]"""
import http.server, os, random, socket, struct, subprocess, sys, tempfile, threading, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AX = ROOT + "/scripts/ax"

DRIVER = r"""
use std::bytes::{from_str, to_str}
use std::dns::{Addresses, Failed, Malformed, NoAddress, NoName, NotOurs, Shortened, answer_of, question}
use std::encoding::{from_hex, to_hex}
use std::http::{get, why}
use std::net::{Names, Net, Network, connect, ip_text, lookup}
use std::option::{Err, None, Ok, Some}
use std::str::{join, split}
use std::stream::{Stream, Streams, flush, line, put_line, reader, writer}
use std::sys::{text}
fn raw(s: Str) -> Str { match from_hex(s) { Some(b) => to_str(b), None => panic("no hex: ${s}") } }
fn read(x: Str, id: i64, name: Str, kind: i64) -> Str {
    match answer_of(from_str(x), id, name, kind) {
        Addresses(ips) => join([to_hex(ip) for ip in ips], " ")
        NoAddress => "none", NoName => "unknown", Shortened => "short", Failed(n) => "fail${n}", Malformed => "bad", NotOurs => "other"
    }
}
fn one(x: List[Str]) -> Str performs Net, Stream {
    if x[0] == "read" { read(raw(x[4]), str_to_int(x[1]), raw(x[2]), str_to_int(x[3])) }
    else if x[0] == "ask" { to_hex(question(str_to_int(x[1]), raw(x[2]), str_to_int(x[3]))) }
    else if x[0] == "look" { match lookup(x[1], ms: str_to_int(x[2])) { Ok(ips) => join([ip_text(ip) for ip in ips], " "), Err(e) => text(e) } }
    else if x[0] == "connect" { match connect(x[1], str_to_int(x[2]), ms: str_to_int(x[3])) { Ok(c) => { std::net::close(c)  "ok" }, Err(e) => text(e) } }
    else { match get(x[1], timeout: 5000) { Ok(r) => "${r.status} ${r.body}", Err(p) => why(p) } }
}
fn go() -> i64 performs Net, Stream {
    let r = reader(0)
    let w = writer(1)
    var on := true
    while on {
        match line(r) { Some(s) => { put_line(w, one(split(s, " ")))  if argv(1) == "live" { flush(w) } }, None => { on := false } }
    }
    flush(w)
}
fn main() -> i64 { with Network { with Streams { if argv(1) == "live" { with Names("127.0.0.9 inhosts\n", raw(argv(2))) { go() } } else { go() } } } }
"""

A, AAAA, CNAME = 1, 28, 5
def wire(name): return b"".join(bytes([len(p)]) + p.encode() for p in name.split(".")) + b"\0"

# ─── the second reader ───────────────────────────────────────────────────────────────────────
class Bad(Exception): pass

def labels(d, at):
    """the parts of a name, in small letters, and the place behind it. Recursive, where the one in Artex is a loop"""
    def go(at, before, size, jumps):
        if at >= len(d): raise Bad
        n = d[at]
        if n == 0: return [], at + 1
        if n >> 6 == 3:
            if at + 1 >= len(d): raise Bad
            to = (n & 63) * 256 + d[at + 1]
            if to < 12 or to >= before or jumps == 127: raise Bad
            return go(to, to, size, jumps + 1)[0], at + 2
        size += n + 1
        if n >> 6 or at + 1 + n > len(d) or size + 1 > 255: raise Bad
        rest, end = go(at + 1 + n, before, size, jumps)
        return [d[at + 1:at + 1 + n].lower()] + rest, end
    return go(at, at, 0, 0)

def second(d, ident, name, kind):
    try:
        if len(d) < 12: return "other"
        i, flags, nq, na, _, _ = struct.unpack(">6H", d[:12])
        if i != ident or not flags & 0x8000 or flags & 0x7800 or nq != 1: return "other"
        q, at = labels(d, 12)
        if b"".join(bytes([len(p)]) + p for p in q) + b"\0" != name or len(d) < at + 4 or struct.unpack(">2H", d[at:at + 4]) != (kind, 1): return "other"
    except Bad: return "other"
    if flags & 0x200: return "short"
    if flags & 15: return "unknown" if flags & 15 == 3 else f"fail{flags & 15}"
    at += 4
    ips, alias = {}, {}
    try:
        for _ in range(na):
            owner, at = labels(d, at)
            if at + 10 > len(d): raise Bad
            k, cls, _, n = struct.unpack(">2HIH", d[at:at + 10])
            at += 10
            if at + n > len(d): raise Bad
            if cls == 1 and k == kind:
                if n != (4 if kind == A else 16): raise Bad
                ips.setdefault(tuple(owner), []).append(d[at:at + n].hex())
            elif cls == 1 and k == CNAME:
                to, end = labels(d, at)
                if end != at + n: raise Bad
                alias.setdefault(tuple(owner), tuple(to))
            at += n
        x = tuple(q)
        for _ in range(17):
            if x in ips: return " ".join(ips[x])
            if alias.get(x, ()) == (): return "none"
            x = alias[x]
        raise Bad
    except Bad: return "bad"

# ─── answers ─────────────────────────────────────────────────────────────────────────────────
def make(g):
    ident, kind = g.randrange(65536), g.choice([A, AAAA])
    names = ["a.b", "c.b", "B", "x" * 63 + ".b", ".".join(["yy"] * 80), "www.a.b"]
    ask = g.choice(names[:4])
    d = bytearray(struct.pack(">6H", ident if g.random() < 0.97 else 7, g.choice([0x8180] * 20 + [0x8183, 0x8182, 0x8185, 0x8380, 0x0100, 0x8980, 0x8580]), 1 if g.random() < 0.98 else g.randrange(3), 0, 0, 0))
    places = {}
    def put(name):
        # whole, or its end as a pointer to an earlier one
        parts = name.split(".")
        for i in range(len(parts)):
            tail = ".".join(parts[i:])
            if tail in places and g.random() < 0.7: return d.extend(struct.pack(">H", 0xC000 | places[tail]))
            if len(d) < 16384: places.setdefault(tail, len(d))
            p = parts[i].encode()
            d.extend(bytes([len(p)]) + (p.upper() if g.random() < 0.2 else p))
        d.append(0)
    put(ask if g.random() < 0.97 else "z")
    d.extend(struct.pack(">2H", kind if g.random() < 0.98 else 16, 1))
    n = g.choice([0, 1, 1, 2, 3, 4, 6, 25])
    d[6:8] = struct.pack(">H", n if g.random() < 0.95 else g.randrange(65536))
    chain = [ask] + g.sample(names, len(names))
    for i in range(n):
        how = g.random()
        put(chain[min(i, 6)] if g.random() < 0.6 else g.choice(names))
        k = CNAME if how < 0.45 else kind if how < 0.9 else g.choice([A, AAAA, 16, 41])
        d.extend(struct.pack(">2HI", k, 1 if g.random() < 0.97 else 3, 60))
        at = len(d)
        d.extend(b"\0\0")
        if k == CNAME: put(chain[min(i + 1, 6)] if g.random() < 0.7 else g.choice(names))
        else: d.extend(bytes(g.randrange(256) for _ in range({A: 4, AAAA: 16}.get(k, g.randrange(9)) if g.random() < 0.97 else g.randrange(20))))
        d[at:at + 2] = struct.pack(">H", len(d) - at - 2 if g.random() < 0.98 else g.randrange(40))
    if g.random() < 0.4:
        for _ in range(g.choice([1, 1, 2, 5])):
            if len(d) < 13: break
            i, how = g.randrange(12 if g.random() < 0.8 else 0, len(d)), g.randrange(4)
            if how == 0: d[i] = g.choice([0, 1, 5, 12, 63, 64, 128, 192, 193, 255])
            elif how == 1: d[i:i + 2] = struct.pack(">H", 0xC000 | g.choice([i, i - 1, i + 1, 12, 0, g.randrange(len(d))]) & 0x3FFF)
            elif how == 2: del d[g.randrange(i, len(d)):]
            else: d.insert(i, g.choice([0, 1, 63, 192]))
    return ident, wire(ask.lower()), kind, bytes(d)

# ─── servers that answer as their names say ──────────────────────────────────────────────────
class Server:
    def __init__(self, who):
        self.who, self.asked = who, []
        while True:
            self.tcp = socket.create_server(("127.0.0.1", 0))
            self.udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            try: self.udp.bind(self.tcp.getsockname()); break
            except OSError: self.tcp.close(); self.udp.close()
        self.port = self.udp.getsockname()[1]
        self.other = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.other.bind(("127.0.0.1", 0))
        threading.Thread(target=self.datagrams, daemon=True).start()
        threading.Thread(target=self.connections, daemon=True).start()
    def datagrams(self):
        while True:
            q, peer = self.udp.recvfrom(4096)
            threading.Thread(target=self.one, args=(q, peer), daemon=True).start()
    def connections(self):
        while True:
            c, _ = self.tcp.accept()
            threading.Thread(target=self.whole, args=(c,), daemon=True).start()
    @staticmethod
    def parts(q):
        name, at = labels(q, 12)
        return b".".join(name).decode(), struct.unpack(">H", q[at:at + 2])[0], q[12:at + 4]
    def answer(self, q, ips=(), flags=0x8180, ident=None, question=None, extra=b"", n=0):
        name, kind, asked = self.parts(q)
        rr = b"".join(b"\xc0\x0c" + struct.pack(">2HIH", A if "." in ip else AAAA, 1, 60, 4 if "." in ip else 16) + socket.inet_pton(socket.AF_INET if "." in ip else socket.AF_INET6, ip) for ip in ips)
        return (q[:2] if ident is None else ident) + struct.pack(">5H", flags, 1, len(ips) + n, 0, 0) + (question or asked) + rr + extra
    def one(self, q, peer):
        name, kind, asked = self.parts(q)
        self.asked.append((name, kind, peer[1], q[:2], "udp"))
        say = lambda d: self.udp.sendto(d, peer)
        how, first, v4 = name.split(".")[0], self.who == 1, kind == A
        good = self.answer(q, ["1.2.3.4"] if v4 else ["2001:db8::1"])
        evil = ["6.6.6.6"] if v4 else ["6::6"]
        flip = bytes([q[0] ^ 1, q[1]])
        if how == "good": say(good)
        elif how == "wrongid": say(self.answer(q, evil, ident=flip)); say(good)
        elif how == "wrongquestion": say(self.answer(q, evil, question=wire("good.test") + asked[-4:])); say(good)
        elif how == "wrongkind": say(self.answer(q, evil, question=asked[:-4] + struct.pack(">2H", 16, 1))); say(good)
        elif how == "wrongport": self.other.sendto(self.answer(q, evil), peer); time.sleep(0.05); say(good)
        elif how == "onlyliars": say(self.answer(q, evil, ident=flip)); self.other.sendto(self.answer(q, evil), peer); say(b""); say(b"x"); say(q)
        elif how == "silent": pass
        elif how == "second" and first: pass
        elif how == "fails" and first: say(self.answer(q, flags=0x8182))
        elif how == "refuses" and first: say(self.answer(q, flags=0x8185))
        elif how == "junk" and first: say(good[:-3])
        elif how == "loop" and first: say(self.answer(q, n=1, extra=b"\xc0" + bytes([12 + len(asked)]) + b"\0" * 20))
        elif how in ("second", "fails", "refuses", "junk", "loop"): say(good)
        elif how in ("short", "shortcut", "shortshort", "shortsilent"): say(self.answer(q, evil, flags=0x8380))
        elif how == "unknown": say(self.answer(q, flags=0x8183))
        elif how == "empty": say(self.answer(q))
        elif how == "nosix": say(good) if v4 else None
        elif how == "sixfails": say(good) if v4 else say(self.answer(q, flags=0x8182))
        elif how == "chain":
            end = struct.pack(">2HIH", kind, 1, 60, 4 if v4 else 16) + (bytes([9, 9, 9, 9]) if v4 else bytes(15) + b"\x09")
            say(self.answer(q, n=3, extra=wire("q.test") + end + b"\xc0\x0c" + struct.pack(">2HIH", CNAME, 1, 60, 8) + wire("p.test") + wire("p.test") + struct.pack(">2HIH", CNAME, 1, 60, 8) + wire("q.test")))
        elif how == "circle": say(self.answer(q, n=2, extra=b"\xc0\x0c" + struct.pack(">2HIH", CNAME, 1, 60, 8) + wire("p.test") + wire("p.test") + struct.pack(">2HIH", CNAME, 1, 60, 2) + b"\xc0\x0c"))
        elif how == "web": say(self.answer(q, ["127.0.0.1"] if v4 else ["::1"]))
        elif how == "deaf": say(self.answer(q, ["127.0.0.2", "127.0.0.1"] if v4 else []))
        else: say(self.answer(q, flags=0x8183))
    def whole(self, c):
        with c:
            f = c.makefile("rb")
            n = f.read(2)
            if len(n) < 2: return
            q = f.read(struct.unpack(">H", n)[0])
            try: name, kind, _ = self.parts(q)
            except (Bad, struct.error): return        # another program on this machine that tries all open ports
            self.asked.append((name, kind, c.getpeername()[1], q[:2], "tcp"))
            m = self.answer(q, [f"10.0.{i // 250}.{i % 250}" for i in range(400)] if kind == A else [])
            if name.startswith("shortsilent"): time.sleep(3); return
            if name.startswith("shortshort"): m = self.answer(q, flags=0x8380)
            m = struct.pack(">H", len(m)) + m
            if name.startswith("shortcut"): m = m[:-1]
            for i in range(0, len(m), 1000): c.sendall(m[i:i + 1000]); time.sleep(0.002)

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    seed, count = int(args[0]) if args else 1, int(args[1]) if len(args) > 1 else 20000
    g = random.Random(seed)
    tmp = tempfile.TemporaryDirectory()
    src, exe = tmp.name + "/driver.ax", tmp.name + "/driver"
    with open(src, "w") as f: f.write(DRIVER)
    env = dict(os.environ, **({"AX_BACKEND": "llvm"} if "--llvm" in sys.argv else {}))
    b = subprocess.run([AX, "build", "--native-only", "-o", exe, src], capture_output=True, text=True, env=env)
    if b.returncode: sys.exit("ax-dns-fuzz: the driver does not build:\n" + b.stdout + b.stderr)
    red = 0
    def fail(part, what, why):
        nonlocal red
        red += 1
        if red <= 10: print(f"RED {part} {what}\n    {why}")

    cases = [make(g) for _ in range(count)]
    lines = [f"read {i} {name.hex()} {kind} {d.hex()}" for i, name, kind, d in cases]
    r = subprocess.run([exe, "read"], input="\n".join(lines) + "\n", capture_output=True, text=True, timeout=300)
    out = r.stdout.split("\n")[:-1]
    if r.returncode or len(out) != len(lines): sys.exit(f"ax-dns-fuzz: RED: the driver ended at line {len(out)}: {lines[len(out)] if len(out) < len(lines) else ''}\n{r.stderr[-500:]}")
    kinds = {}
    for (i, name, kind, d), got in zip(cases, out):
        want = second(d, i, name, kind)
        w = want if want in ("none", "unknown", "short", "bad", "other") else "code" if want[:4] == "fail" else "addresses"
        kinds[w] = kinds.get(w, 0) + 1
        if got != want: fail("strict", f"{name} {kind} {d.hex()}", f"std::dns {got}\n    second reader {want}")
    print(f"strict: {count} answers: " + ", ".join(f"{n} {k}" for k, n in sorted(kinds.items())))

    one, two = Server(1), Server(2)
    dead = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); dead.bind(("127.0.0.1", 0))
    nobody = dead.getsockname()[1]; dead.close()
    class Site(http.server.BaseHTTPRequestHandler):
        def log_message(self, *a): pass
        def do_GET(self):
            self.send_response(200); self.end_headers(); self.wfile.write(f"{self.path} {self.headers['host']}".encode())
    site = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
    threading.Thread(target=site.serve_forever, daemon=True).start()
    web = site.server_port
    def start(servers, wait=1): return subprocess.Popen([exe, "live", ("".join(f"nameserver 127.0.0.1:{p}\n" for p in servers) + f"search lan.test\noptions timeout:{wait} attempts:2\n").encode().hex()], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, bufsize=1)
    both, late, patient = start([one.port, two.port]), start([nobody, two.port]), start([one.port], 9)
    n = 0
    def expect(p, line, want, least=0.0, most=0.9):
        nonlocal n
        n += 1
        t = time.monotonic()
        p.stdin.write(line + "\n")
        got = p.stdout.readline().rstrip("\n")
        t = time.monotonic() - t
        # a busy machine is slow: the upper bound is only there for what must not wait for a time limit
        if got != want or t < least or t > most + 3: fail("live", line, f"got {got!r} after {t:.2f} s, want {want!r} within {least} to {most} s")
    good, gone, none = "2001:db8::1 1.2.3.4", "no name server answers", "no address for this name"
    try:
        for name in ["good", "wrongid", "wrongquestion", "wrongkind", "wrongport", "fails", "refuses", "junk", "loop"]: expect(both, f"look {name}.test 5000", good)
        expect(late, "look good.test 5000", good)
        expect(both, "look second.test 5000", good, least=0.9, most=1.5)
        expect(both, "look chain.test 5000", "::9 9.9.9.9")
        expect(patient, "look nosix.test 20000", "1.2.3.4", least=0.4)
        expect(both, "look sixfails.test 5000", "1.2.3.4")
        for name, why in [("circle", gone), ("shortcut", gone), ("shortshort", gone), ("unknown", none), ("empty", none)]: expect(both, f"look {name}.test 5000", f"look up {name}.test: {why}")
        expect(both, "look silent.test 1500", "look up silent.test: timed out", least=1.4, most=1.8)
        expect(both, "look onlyliars.test 5000", f"look up onlyliars.test: {gone}", least=3.8, most=4.5)
        expect(both, "look shortsilent.test 1500", "look up shortsilent.test: timed out", least=1.4, most=1.8)
        expect(both, "look short.test 5000", " ".join(f"10.0.0.{i}" for i in range(32)))
        expect(both, "look good.test. 5000", good)
        expect(both, "look good 5000", good)        # it is good.lan.test
        expect(both, "look inhosts 5000", "127.0.0.9")
        before = len(one.asked) + len(two.asked)
        for name, want in [("localhost", "127.0.0.1 ::1"), ("x.localhost.", "127.0.0.1 ::1"), ("10.1.2.3", "10.1.2.3"), ("1.2.3", "look up 1.2.3: invalid argument"), ("a..b", "look up a..b: invalid argument"), ("x" * 64, f"look up {'x' * 64}: invalid argument"), ("a." * 127 + "a", f"look up {'a.' * 127}a: invalid argument")]: expect(both, f"look {name} 5000", want)
        if len(one.asked) + len(two.asked) != before: fail("live", "localhost", "a server was asked")
        if [a for a in one.asked if a[0].startswith("good") and a[0] not in ("good.test", "good.lan.test")]: fail("live", "search", one.asked)
        # an IPv6 address where nobody listens, then the IPv4 one
        expect(both, f"get http://web.test:{web}/x", f"200 /x web.test:{web}")
        expect(both, f"get http://localhost:{web}/x", f"200 /x localhost:{web}")
        expect(both, "get http://unknown.test/", none)
        expect(both, f"connect web.test {web} 5000", "ok")
        expect(both, f"connect web.test {nobody} 5000", f"connect to web.test:{nobody}: connection refused")
        if sys.platform == "linux":
            # an address that takes no connections: 2 seconds, then the next one
            full = socket.socket(); full.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); full.bind(("127.0.0.2", web)); full.listen(0)
            fill = []
            for _ in range(4):
                s = socket.socket(); s.setblocking(False); s.connect_ex(("127.0.0.2", web)); fill.append(s)
            expect(both, f"connect deaf.test {web} 9000", "ok", least=1.9, most=2.5)
            expect(both, f"connect 127.0.0.2 {web} 300", f"connect to 127.0.0.2:{web}: timed out", least=0.2)
        # numbers and ports that nobody can guess
        for _ in range(300): expect(both, "look good.test 5000", good)
        last = [a for a in one.asked if a[0] == "good.test"][-600:]
        ports, ids = {a[2] for a in last}, {a[3] for a in last}
        near = sum(abs(a[2] - b[2]) <= 2 for a, b in zip(last[::2], last[2::2]))
        if len(last) < 600 or len(ports) < 250 or len(ids) < 580 or near > 30: fail("live", "random", f"{len(last)} questions, {len(ports)} ports, {len(ids)} numbers, {near} ports beside the one before")
        for p in (both, late, patient):
            p.stdin.close()
            if p.wait(timeout=20): fail("live", "exit", p.returncode)
    finally:
        for p in (both, late, patient): p.kill(); p.wait()
        site.shutdown()
    print(f"live: {n} calls, {len(one.asked) + len(two.asked)} questions, {sum(a[4] == 'tcp' for a in one.asked + two.asked)} of them over TCP")
    print("ax-dns-fuzz: " + (f"RED: {red} differences (seed {seed})" if red else f"ok (seed {seed})"))
    sys.exit(red > 0)

main()
