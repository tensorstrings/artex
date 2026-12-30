#!/usr/bin/env python3
"""Fuzz of `std::http` (ADR-0291). Four parts, all on this machine:

  strict   messages made from good and bad parts and then damaged. The answer of `std::http`, for the bytes cut at random places, is held against
           a second strict reader in this file, written from RFC 9112 with regular expressions: the same messages, and refused at the same one.
  python   what `std::http` accepts, Python's http.server and http.client read in the same way (they accept much more).
  written  what Python's http.client writes, `std::http` reads; what `std::http` writes, both readers here read.
  live     Python's client against our server and our client against Python's server, over 127.0.0.1.

usage: ax-http-fuzz.py [seed] [messages] [--llvm]"""
import email.utils, http.client, http.server, io, os, random, re, socket, subprocess, sys, tempfile, threading

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AX = ROOT + "/scripts/ax"
LINE, HEADERS, HEAD, BODY = 200, 8, 600, 300

DRIVER = r"""
use std::bytes::{buf, buf_cut, buf_size, from_str, to_str}
use std::encoding::{from_hex, to_hex}
use std::http::{Limits, Message, Reply, answer, answers, answers_head, ask, body, client, feed, finish, header, headers, method, next, path, query, reason, requests, serve, status, stays, target, why, write_answer, write_request}
use std::net::{Net, Network}
use std::option::{Err, None, Ok, Option, Some}
use std::str::{join, split}
use std::stream::{Stream, Streams, line, reader, writer, put_line, flush}
fn hex(s: Str) -> Str { to_hex(from_str(s)) }
fn text(s: Str) -> Str { match from_hex(s) { Some(b) => to_str(b), None => panic("no hex: ${s}") } }
fn show(m: Message) -> Str {
    let hs = join(["${hex(h.0)}=${hex(h.1)}" for h in headers(m)], ",")
    if status(m) == 0 { "${hex(method(m))} ${hex(target(m))} ${hs}; ${hex(body(m))} ${stays(m)}" } else { "${status(m)} ${hex(reason(m))} ${hs}; ${hex(body(m))} ${stays(m)}" }
}
fn read_all(kind: Str, pieces: List[Str]) -> Str {
    let l = Limits(line: 200, headers: 8, head: 600, body: 300)
    let m = if kind == "Q" { requests(limits: l) } else { answers_head(answers(limits: l), kind == "H") }
    let out: List[Str] = []
    for p in pieces {
        var r := feed(m, from_str(text(p)))
        var go := true
        while go {
            match r {
                Ok(true) => { push(out, show(m))  r := next(m) }
                Ok(false) => { go := false }
                Err(p) => { push(out, "!${p}")  return join(out, "|") }
            }
        }
    }
    match finish(m) { Ok(true) => { push(out, show(m)) }, Ok(false) => out, Err(p) => { push(out, "!${p}") } }
    join(out, "|")
}
fn pairs(s: Str) -> List[(Str, Str)] { let out: List[(Str, Str)] = []  for x in split(s, ",") { if x != "" { let k = split(x, "=")  push(out, (text(k[0]), text(k[1]))) } }  out }
fn site(r: Message, w: Reply) -> i64 {
    let hs = join(["${hex(h.0)}=${hex(h.1)}" for h in headers(r)], ",")
    answer(w, 200, "text/plain", "${method(r)} ${target(r)} ${hs} ${hex(body(r))}")
    0
}
fn go() -> i64 performs Net, Stream {
    let what = argv(1)
    if what == "serve" {
        match std::net::listen("127.0.0.1", 0) {
            Err(e) => { print(std::sys::text(e)) }
            Ok(l) => {
                match std::net::local(l) { Ok(a) => { print(a.port) }, Err(e) => { print(e) } }
                serve(l, site)
            }
        }
        return 1
    }
    let r = reader(0)
    let w = writer(1)
    let c = client(if what == "ask" { argv(2) } else { "http://127.0.0.1" })
    while true {
        match line(r) {
            None => { flush(w)  return 0 }
            Some(s) => {
                let x: List[Str] = split(s, " ")
                if what == "read" { put_line(w, read_all(x[0], x[1:len(x)])) }
                else if what == "write" {
                    let b = buf(16)
                    let r = if x[0] == "Q" { write_request(b, text(x[1]), text(x[2]), text(x[3]), headers: pairs(x[4]), body: text(x[5])) } else { write_answer(b, str_to_int(x[1]), headers: pairs(x[4]), body: text(x[5])) }
                    put_line(w, match r { Ok(_) => hex(to_str(buf_cut(b, 0, buf_size(b)))), Err(p) => "!${p}" })
                }
                else {
                    match c {
                        Err(p) => { put_line(w, why(p)) }
                        Ok(c) => match ask(c, text(x[1]), text(x[2]), headers: pairs(x[3]), body: text(x[4])) { Err(p) => { put_line(w, "!${why(p)}") }, Ok(r) => { put_line(w, "${r.status} ${hex(r.body)}") } }
                    }
                }
            }
        }
    }
    0
}
fn main() -> i64 { with Network { with Streams { go() } } }
"""

# ─── the second reader ───────────────────────────────────────────────────────────────────────
TOKEN = rb"[!#$%&'*+\-.^_`|~0-9A-Za-z]+"
REQ = re.compile(rb"(" + TOKEN + rb") ([!-\"$-~]+) HTTP/(\d)\.(\d)")
STA = re.compile(rb"HTTP/(\d)\.(\d) (\d{3})(?: ([\t -~\x80-\xff]*))?")
HDR = re.compile(rb"(" + TOKEN + rb"):[ \t]*((?:[!-~\x80-\xff](?:[\t -~\x80-\xff]*[!-~\x80-\xff])?)?)[ \t]*")
HOST = re.compile(rb"[A-Za-z0-9\-._~%!$&'()*+;=:\[\]]*")
CHUNK = re.compile(rb"([0-9A-Fa-f]+)([ \t]*(?:;[\t -~\x80-\xff]*)?)")
class Bad(Exception): pass

def take_line(d, at, most):
    """the line at `at` without its end, and where the next one starts"""
    k = d.find(b"\r\n", at)
    if k < 0 or k - at > most: raise Bad
    return d[at:k], k + 2

def take_headers(d, at, left, store):
    out = []
    while True:
        s, n = take_line(d, at, LINE)
        left -= n - at
        if left < 0: raise Bad
        at = n
        if s == b"": return out, at, left
        m = HDR.fullmatch(s)
        if not m or (store and len(out) == HEADERS): raise Bad
        out.append((m[1], m[2]))

def one(kind, d, at):
    start = at
    if kind == "Q" and d[at:at + 2] == b"\r\n": at += 2
    s, n = take_line(d, at, LINE)
    m = (REQ if kind == "Q" else STA).fullmatch(s)
    if not m or n - start > HEAD: raise Bad
    major, minor = (m[3], m[4]) if kind == "Q" else (m[1], m[2])
    if major != b"1": raise Bad
    old = minor == b"0"
    hs, at, _ = take_headers(d, n, HEAD - (n - start), True)
    low = [(k.lower(), v) for k, v in hs]
    def all_of(name): return [v for k, v in low if k == name]
    ln, te, ho = all_of(b"content-length"), all_of(b"transfer-encoding"), all_of(b"host")
    if len(ho) > 1 or any(not HOST.fullmatch(h) for h in ho): raise Bad
    if ln and (len(ln) > 1 or not re.fullmatch(rb"\d+", ln[0])): raise Bad
    if te and ([t.lower() for t in te] != [b"chunked"] or old): raise Bad
    if ln and te: raise Bad
    if kind == "Q":
        t = m[2]
        if not ho and not old: raise Bad
        if not (HOST.fullmatch(t) if m[1] == b"CONNECT" else t[:1] == b"/" or re.match(rb"(?i)https?://.", t) or (t == b"*" and m[1] == b"OPTIONS")): raise Bad
        first = (m[1], t)
    else:
        code = int(m[3])
        if code < 100: raise Bad
        first = (str(code).encode(), m[4] or b"")
    body = b""
    if kind == "H" or (kind == "A" and (code < 200 or code in (204, 304))): pass
    elif te:
        extra = 0
        while True:
            s, n = take_line(d, at, LINE)
            c = CHUNK.fullmatch(s)
            if not c or c[2].strip(b" \t") == b"" and c[2]: raise Bad
            size = int(c[1], 16)
            extra += len(c[2])
            if len(body) + size > BODY or extra > HEAD: raise Bad
            if size == 0: break
            if d[n + size:n + size + 2] != b"\r\n": raise Bad
            body += d[n:n + size]
            at = n + size + 2
        _, at, _ = take_headers(d, n, HEAD - extra, False)
    elif ln:
        size = int(ln[0])
        if size > BODY or len(d) - at < size: raise Bad
        body = d[at:at + size]
        at += size
    elif kind == "A":
        body = d[at:]
        if len(body) > BODY: raise Bad
        at = len(d)
    words = [w.strip(b" \t").lower() for v in all_of(b"connection") for w in v.split(b",")]
    stays = b"close" not in words and (not old or b"keep-alive" in words)
    return (*first, hs, body, stays), at

def strict(kind, d):
    out, at = [], 0
    while at < len(d):
        try: m, at = one(kind, d, at)
        except Bad: return out, True
        out.append(m)
    return out, False

def ours(line):
    out = []
    for part in line.split("|") if line else []:
        if part[0] == "!": return out, True
        head, _, tail = part.partition("; ")
        a, b, hs = (head + "  ").split(" ")[:3]
        body, stays = tail.split(" ")
        pairs = [tuple(bytes.fromhex(x) for x in h.split("=")) for h in hs.split(",") if h]
        first = a.encode() if len(a) == 3 and a.isdigit() and part_is_answer else bytes.fromhex(a)
        out.append((first, bytes.fromhex(b), pairs, bytes.fromhex(body), stays == "true"))
    return out, False
part_is_answer = False

# ─── messages ────────────────────────────────────────────────────────────────────────────────
def make(g, kind):
    """one message, most often a good one"""
    odd = g.random() < 0.35
    def pick(good, bad): return g.choice(bad) if odd and g.random() < 0.25 else g.choice(good)
    eol = lambda: pick([b"\r\n"], [b"\n", b"\r", b"\r\r\n", b" \r\n", b"\r\n\r\n"])
    ver = pick([b"HTTP/1.1"] * 6 + [b"HTTP/1.0"], [b"HTTP/2.0", b"http/1.1", b"HTTP/1.", b"HTTP/1.9", b"HTTP/1.1 ", b"HTTP/11"])
    if kind == "Q":
        m = pick([b"GET", b"POST", b"PUT", b"HEAD", b"X-y"], [b"", b"G T", b"options", b"OPTIONS", b"CONNECT", b"G\x00", b"G\xe9"])
        t = pick([b"/", b"/a?b=c", b"/%20", b"http://h/x", b"/a|b", b"/" + b"q" * g.randrange(190)], [b"*", b"a", b"/ b", b"/#x", b"/\x7f", b"/\xc3", b"h:80", b"HTTPS://x", b"http://"])
        first = m + pick([b" "], [b"  ", b"\t"]) + t + b" " + ver
        if g.random() < 0.05: first = b"\r\n" + first
    else:
        code = pick([b"200", b"404", b"500", b"204", b"304", b"100"], [b"20", b"2000", b"099", b"999", b"-20", b"2 0"])
        first = ver + b" " + code + pick([b" OK", b" ", b"", b" Not here"], [b"  x", b" \x00", b"x", b" \xff\t"])
    hs = []
    if kind == "Q" and g.random() < 0.95: hs.append(pick([b"Host: a", b"host:h:80", b"HOST: [::1]"], [b"Host: a b", b"Host : a", b"Host: a/b", b"Host:", b"Host: a,b"]))
    body = b""
    how = g.randrange(4)
    data = bytes(g.choice(b"ab\r\n0;\x00\xff") for _ in range(g.randrange(40)))
    if how == 1:
        n = str(len(data)).encode()
        hs.append(pick([b"Content-Length: " + n, b"content-length:" + n + b" ", b"Content-Length: 0" + n], [b"Content-Length: +" + n, b"Content-Length: " + n + b", " + n, b"Content-Length: 1_0", b"Content-Length: 0x1", b"Content-Length:", b"Content-Length: 99999999999999999999999", b"Content-Length: 301", b"Content-Length : " + n]))
        body = data
    if how == 2:
        hs.append(pick([b"Transfer-Encoding: chunked", b"transfer-encoding: CHUNKED"], [b"Transfer-Encoding: gzip, chunked", b"Transfer-Encoding: chunked, chunked", b"Transfer-Encoding: xchunked", b"Transfer-Encoding: identity", b"Transfer-Encoding: \x0bchunked", b"Transfer-Encoding:"]))
        at = 0
        while at < len(data):
            k = g.randrange(1, len(data) - at + 1)
            size = g.choice([b"%x", b"%X", b"0%x"]) % k
            body += pick([size, size + b";a=b", size + b" ;x"], [size + b" ", b"0x" + size, b"-" + size, b"+" + size, size + b"\n", b"", size + b";\x01", b"f" * 20]) + eol() + data[at:at + k] + eol()
            at += k
        body += pick([b"0", b"000", b"0;x"], [b"", b"0 ", b"00000000000000000"]) + eol() + b"".join(b"T%d: x" % i + eol() for i in range(g.choice([0, 0, 0, 1, 2]))) + b"\r\n"
    for _ in range(g.choice([0, 1, 2, 3, 3, 9 if odd else 1])):
        hs.append(pick([b"A: b", b"X-Long: " + b"v" * g.randrange(150), b"Connection: close", b"Connection: keep-alive, x", b"Accept: */*;q=0.1", b"E:", b"T: \xe9\t x", b"Cookie: a=b; c=d"],
                       [b" fold", b"\tfold", b"A : b", b": b", b"A", b"A\x00: b", b"A: \x00", b"A: b\rC: d", b"A: b\nC: d", b"Content-Length: 3", b"Transfer-Encoding: chunked", b"Host: z", b"A(: b", b"L: " + b"v" * 210]))
    g.shuffle(hs)
    return first + eol() + b"".join(h + eol() for h in hs) + b"\r\n" + body

def damage(g, d):
    d = bytearray(d)
    for _ in range(g.choice([1, 1, 2, 4])):
        if not d: break
        i, how = g.randrange(len(d)), g.randrange(4)
        if how == 0: d[i] = g.choice(b"\r\n \t:;,0aZ\x00\x7f\xff")
        elif how == 1: del d[i]
        elif how == 2: d.insert(i, g.choice(b"\r\n \t:;,0aZ\x00\x7f\xff"))
        else: del d[g.randrange(len(d)):]
    return bytes(d)

# ─── Python's readers ────────────────────────────────────────────────────────────────────────
class Quiet(http.server.BaseHTTPRequestHandler):
    def __init__(self, data): self.rfile, self.wfile, self.failed, self.client_address = io.BytesIO(data), io.BytesIO(), None, ("127.0.0.1", 0)
    def send_error(self, code, *a, **k): self.failed = code
    def log_message(self, *a): pass
class Sock:
    def __init__(self, data=b""): self.data, self.sent = data, b""
    def makefile(self, *a, **k): return io.BytesIO(self.data)
    def sendall(self, d): self.sent += d if isinstance(d, bytes) else bytes(d)
    def close(self): pass

def python_agrees(kind, d, msg):
    """None, or what differs in the first message"""
    first, second, hs, body, stays = msg
    if kind == "Q":
        q = Quiet(d.removeprefix(b"\r\n"))
        q.raw_requestline = q.rfile.readline(65537)
        if not q.parse_request(): return f"http.server refuses it: {q.failed}"
        want = (first.decode("latin1"), re.sub(rb"^//+", b"/", second).decode("latin1"))
        got = (q.command, q.path)
        if first.lower() != b"connect" and got != want: return f"first line {got} {want}"
        got_hs, keeps = q.headers.items(), not q.close_connection
    else:
        # http.client goes on from a 1xx to the next answer by itself, and reads chunks behind a 204 or 304, which have no body
        if first[:1] == b"1" or (first in (b"204", b"304") and any(k.lower() == b"transfer-encoding" for k, _ in hs)): return None
        r = http.client.HTTPResponse(Sock(d), method="HEAD" if kind == "H" else "GET")
        try:
            r.begin()
            if not r.chunked and any(k.lower() == b"transfer-encoding" for k, _ in hs): return None      # it does not take off a blank behind "chunked"
            if r.status != int(first): return f"status {r.status}"
            got = r.read()
        except Exception as e: return f"http.client refuses it: {e!r}"
        if got != body: return f"body {got!r}"
        if r.reason != second.decode("latin1").strip(): return f"reason {r.reason!r}"
        got_hs, keeps = r.headers.items(), None
    want = [(k.decode("latin1"), v.decode("latin1")) for k, v in hs]
    if [(k, v.strip(" \t\r\n")) for k, v in got_hs] != want: return f"headers {got_hs}"
    return None

# ─── the run ─────────────────────────────────────────────────────────────────────────────────
def main():
    global part_is_answer
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    seed, count = int(args[0]) if args else 1, int(args[1]) if len(args) > 1 else 20000
    g = random.Random(seed)
    tmp = tempfile.TemporaryDirectory()
    src, exe = tmp.name + "/driver.ax", tmp.name + "/driver"
    with open(src, "w") as f: f.write(DRIVER)
    env = dict(os.environ, **({"AX_BACKEND": "llvm"} if "--llvm" in sys.argv else {}))
    b = subprocess.run([AX, "build", "--native-only", "-o", exe, src], capture_output=True, text=True, env=env)
    if b.returncode: sys.exit("ax-http-fuzz: the driver does not build:\n" + b.stdout + b.stderr)
    def run(what, lines):
        r = subprocess.run([exe, what], input="\n".join(lines) + "\n", capture_output=True, text=True, timeout=300)
        out = r.stdout.split("\n")[:-1]
        if r.returncode or len(out) != len(lines): sys.exit(f"ax-http-fuzz: RED: the driver ended at line {len(out)}: {lines[len(out)] if len(out) < len(lines) else ''}\n{r.stderr[-500:]}")
        return out
    def pieces(d):
        cuts = sorted(g.randrange(len(d) + 1) for _ in range(g.choice([0, 0, 1, 2, 5, 20]))) if d else []
        return " ".join(d[a:b].hex() for a, b in zip([0] + cuts, cuts + [len(d)]) if b > a)
    red = 0
    def fail(part, kind, d, why):
        nonlocal red
        red += 1
        if red <= 10: print(f"RED {part} {kind} {d!r}\n    {why}")

    cases = []
    for _ in range(count):
        kind = g.choice("QQAAH")
        d = b"".join(make(g, kind) for _ in range(g.choice([1, 1, 2, 3])))
        cases.append((kind, damage(g, d) if g.random() < 0.3 else d))
    cases = [(k, d) for k, d in cases if d]
    good = messages = compared = 0
    for (kind, d), line in zip(cases, run("read", [f"{k} {pieces(d)}" for k, d in cases])):
        part_is_answer = kind != "Q"
        got, want = ours(line), strict(kind, d)
        good += not want[1]
        messages += len(want[0])
        if got != want: fail("strict", kind, d, f"std::http {line if got[1] else got}\n    second reader {want}")
        elif got[0]:
            compared += 1
            why = python_agrees(kind, d, got[0][0])
            if why: fail("python", kind, d, why)
    print(f"strict: {len(cases)} inputs, {good} without a fault, {messages} messages; python: {compared} compared")

    # what one side writes, the other reads
    reqs, sent = [], []
    names = ["A", "x-b", "Accept"]
    for _ in range(count // 10):
        m, t = g.choice(["GET", "POST", "PUT", "DELETE"]), g.choice(["/", "/a?b", "/%C3"])
        hs = {k: g.choice(["", "1", "a b", "*/*"]) for k in g.sample(names, g.randrange(4))}
        data = bytes(g.choice(b"ab\r\n0") for _ in range(g.randrange(200)))
        chunked = g.random() < 0.5
        c = http.client.HTTPConnection("h", 80)
        c.sock = Sock()
        c.request(m, t, body=iter([data[:50], data[50:]] if len(data) > 50 else [data]) if chunked else data, headers=hs, encode_chunked=chunked)
        reqs.append((m, t, hs, data))
        sent.append(c.sock.sent)
    part_is_answer = False
    for (m, t, hs, data), d, line in zip(reqs, sent, run("read", ["Q " + pieces(d) for d in sent])):
        got, bad = ours(line)
        if bad or len(got) != 1 or got[0][:2] != (m.encode(), t.encode()) or got[0][3] != data or not {(k.encode(), v.encode()) for k, v in hs.items()} <= set(got[0][2]): fail("written", "Q", d, line)
    lines = []
    for m, t, hs, data in reqs:
        kind = g.choice("QA")
        pairs = ",".join(f"{k.encode().hex()}={v.encode().hex()}" for k, v in hs.items())
        lines.append(" ".join(["Q", m.encode().hex(), b"h".hex(), t.encode().hex(), pairs, data.hex()] if kind == "Q" else ["A", g.choice(["200", "404", "777"]), "", "", pairs, data.hex()]))
    for line, out, (m, t, hs, data) in zip(lines, run("write", lines), reqs):
        kind, d = line[0], bytes.fromhex(out) if out[:1] != "!" else b""
        got, bad = strict(kind, d) if d else ([], True)
        if bad or len(got) != 1 or got[0][3] != data or [h for h in got[0][2] if h[0].lower() not in (b"host", b"content-length")] != [(k.encode(), v.encode()) for k, v in hs.items()]: fail("written", kind, d, line)
        elif why := python_agrees(kind, d, got[0]): fail("written", kind, d, why)
    print(f"written: {len(sent)} by Python, {len(lines)} by std::http")

    # Python's client, our server
    n = min(count // 20, 2000)
    server = subprocess.Popen([exe, "serve"], stdout=subprocess.PIPE, text=True)
    try:
        c = http.client.HTTPConnection("127.0.0.1", int(server.stdout.readline()), timeout=20)
        for i in range(n):
            m, t, hs, data = reqs[i % len(reqs)]
            chunked = i % 2 == 1
            if i % 50 == 7: c.close()
            c.request(m, t, body=iter([data] if data else []) if chunked else data, headers=hs, encode_chunked=chunked)
            r = c.getresponse()
            a = r.read().decode().split(" ")
            if r.status != 200 or a[:2] != [m, t] or bytes.fromhex(a[3]) != data or not email.utils.parsedate_to_datetime(r.headers["date"]): fail("live server", "Q", data, a)
        # a client that says nonsense, or nothing, does not stop it
        c.close()
        for x in [b"", b"\0" * 100, b"GET / HTTP/1.1\r\nHo", b"GET / HTTP/1.1\r\nHost: a\r\n\r\n" * 300]:
            with socket.create_connection(("127.0.0.1", c.port), timeout=20) as s: s.sendall(x)
        c.request("GET", "/last")
        if c.getresponse().read()[:9] != b"GET /last": fail("live server", "Q", b"", "after nonsense")
    except Exception as e: fail("live server", "Q", b"", repr(e))
    finally: server.kill(); server.wait()

    # our client, Python's server
    class Site(http.server.BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"
        def log_message(self, *a): pass
        def answer(self):
            data = self.rfile.read(int(self.headers.get("content-length", 0)))
            out = f"{self.command} {self.path} {data.hex()}".encode()
            how = len(data) % 4
            self.send_response(200)
            if how == 1: self.send_header("Transfer-Encoding", "chunked")
            elif how == 2: self.send_header("Connection", "close"); self.close_connection = True
            else: self.send_header("Content-Length", str(len(out)))
            self.end_headers()
            if how == 1: self.wfile.write(b"".join(b"%x\r\n%s\r\n" % (len(out[i:i + 7]), out[i:i + 7]) for i in range(0, len(out), 7)) + b"0\r\n\r\n")
            else: self.wfile.write(out)
            if how == 3 and len(data) % 8 == 3: self.close_connection = True          # without a word about it
        do_GET = do_POST = do_PUT = do_DELETE = answer
    site = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
    threading.Thread(target=site.serve_forever, daemon=True).start()
    lines = [" ".join(["Q", m.encode().hex(), t.encode().hex(), ",".join(f"{k.encode().hex()}={v.encode().hex()}" for k, v in hs.items()), data.hex()]) for m, t, hs, data in (reqs * (n // len(reqs) + 1))[:n]]
    r = subprocess.run([exe, "ask", f"http://127.0.0.1:{site.server_port}"], input="\n".join(lines) + "\n", capture_output=True, text=True, timeout=120)
    lost = 0
    for (m, t, hs, data), out in zip((reqs * (n // len(reqs) + 1))[:n], r.stdout.split("\n")):
        want = f"200 {f'{m} {t} {data.hex()}'.encode().hex()}"
        # a POST may be lost when the server closes at that moment, and may not be sent twice
        if out != want:
            if m == "POST" and out[:1] == "!": lost += 1
            else: fail("live client", "A", data, out)
    if r.returncode or r.stdout.count("\n") != n or lost > n // 20: fail("live client", "A", b"", f"exit {r.returncode}, {r.stdout.count(chr(10))} answers of {n}, {lost} lost\n{r.stderr[-300:]}")
    site.shutdown()
    print(f"live: {n} requests to our server, {n} by our client ({lost} not sent again)")
    print("ax-http-fuzz: " + (f"RED: {red} differences (seed {seed})" if red else f"ok (seed {seed})"))
    sys.exit(red > 0)

main()
