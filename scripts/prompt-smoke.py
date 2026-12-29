#!/usr/bin/env python3
"""The prompt at a terminal (ADR-0248): press keys, and compare what a terminal would show.

usage: scripts/prompt-smoke.py [path of ax]
A small terminal below understands what the prompt draws. Anything else on its input is an error.
"""
import fcntl, os, pty, re, select, shutil, signal, struct, subprocess, sys, tempfile, termios, time

AX = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "ax"))
UP, DOWN, RIGHT, LEFT = ("\x1b[" + c for c in "ABCD")
HOME, END, DEL, BACK, ALT_ENTER, SHIFT_ENTER = "\x1b[H", "\x1b[F", "\x1b[3~", "\x7f", "\x1b\r", "\x1b[13;2u"
SEQ = re.compile(r"\x1b\[([?><]?)([0-9;]*)([A-Za-z~])")


class Screen:
    def __init__(self, cols):
        self.w, self.rows, self.r, self.c = cols, [[]], 0, 0

    def feed(self, s):
        i = 0
        while i < len(s):
            ch = s[i]
            if ch == "\x1b":
                m = SEQ.match(s, i)
                assert m, repr(s[i:i + 12])
                self.seq(m[1], m[2], m[3])
                i = m.end()
                continue
            if ch == "\r": self.c = 0
            elif ch == "\n": self.r += 1
            else:
                k = 2 if "\u2e80" <= ch <= "\ud7a3" else 1
                if self.c + k > self.w: self.r, self.c = self.r + 1, 0
                self.fill()
                row = self.rows[self.r]
                row += [" "] * (self.c + k - len(row))
                row[self.c:self.c + k] = [ch] + [""] * (k - 1)
                self.c += k
            self.fill()
            i += 1

    def fill(self):
        while len(self.rows) <= self.r: self.rows.append([])

    def seq(self, p, args, f):
        n = int(args) if args.isdigit() else 1
        if p: pass                      # modes: the cursor's look, pastes, keys
        elif f == "m": pass
        elif f == "A": self.r -= n; assert self.r >= 0
        elif f == "C": self.c += n
        elif f == "H": self.r = self.c = 0
        elif f == "J":
            if args == "2": self.rows = [[]]
            else: self.rows[self.r:] = [self.rows[self.r][:self.c]]
            self.fill()
        else: raise AssertionError((p, args, f))

    def text(self): return "\n".join("".join(r).rstrip() for r in self.rows).rstrip("\n")


class Term:
    def __init__(self, cols=60, env=None):
        self.home = tempfile.mkdtemp()
        e = {k: v for k, v in os.environ.items() if not k.startswith("AX_")}
        e.update(HOME=self.home, TERM="xterm", XDG_STATE_HOME=self.home + "/state", **(env or {}))
        self.pid, self.fd = pty.fork()
        if self.pid == 0:
            os.chdir(self.home)
            signal.signal(signal.SIGINT, signal.SIG_DFL)     # a shell's background job ignores it, a terminal's does not
            time.sleep(0.05)
            os.execve(AX, [AX], e)
        fcntl.ioctl(self.fd, termios.TIOCSWINSZ, struct.pack("HHHH", 24, cols, 0, 0))
        self.s, self.raw = Screen(cols), ""
        self.wait("ax> ")

    def read(self, quiet):
        while select.select([self.fd], [], [], quiet)[0]:
            try: b = os.read(self.fd, 65536)
            except OSError: return False
            if not b: return False      # the end on macOS; Linux gives an error
            while True:
                try: t = b.decode(); break
                except UnicodeDecodeError: b += os.read(self.fd, 1)
            self.raw += t
            # a sequence cut in two
            k = self.raw.rfind("\x1b")
            cut = k if k >= 0 and not SEQ.match(self.raw, k) else len(self.raw)
            self.s.feed(self.raw[:cut])
            self.raw = self.raw[cut:]
        return True

    def wait(self, last, limit=20):
        end = time.time() + limit
        while time.time() < end:
            self.read(0.05)
            if self.s.text().split("\n")[-1].startswith(last.rstrip()): return
        raise AssertionError(f"no {last!r}:\n{self.s.text()}")

    def keys(self, *ks):
        for k in ks: os.write(self.fd, k.encode())
        self.read(0.15)
        return self

    def shows(self, *want):
        """the last lines of the screen"""
        end = time.time() + 20
        while True:
            got = self.s.text().split("\n")[-len(want):]
            if got == list(want): return self
            if time.time() > end: raise AssertionError(f"want {want}\ngot  {got}\nscreen:\n{self.s.text()}")
            self.read(0.05)

    def at(self, row, col):
        """the cursor, its row counted from the last line"""
        n = len(self.s.text().split("\n"))
        got = (self.s.r - n + 1, self.s.c)
        assert got == (row, col), f"cursor {got}, expected {(row, col)}\n{self.s.text()}"
        return self

    def ends(self):
        end = time.time() + 20
        while self.read(0.05) and time.time() < end: pass
        return os.waitstatus_to_exitcode(os.waitpid(self.pid, 0)[1])


def test_keys():
    t = Term()
    t.keys("1 + 3", LEFT, BACK, "2", "\r").shows("ax> 1 +23", "24", "ax>")
    t.keys(UP).shows("ax> 1 +23").keys(HOME, DEL, "7", END, "0", "\r").shows("ax> 7 +230", "237", "ax>")
    t.keys(UP, UP).shows("ax> 1 +23").keys(DOWN, DOWN).shows("ax>")
    t.keys("one two", "\x17", "\x17", "\x15").shows("ax>").at(0, 4)
    t.keys("a b c", "\x1b[1;5D", "\x1b[1;5D", "X", "\x03").shows("ax> a Xb c^C", "ax>")
    t.keys('len("né日本")', LEFT, LEFT, BACK, "x", "\r").shows('ax> len("né日x")', "7", "ax>")
    t.keys("\x04")
    assert t.ends() == 0


def test_lines():
    t = Term()
    # Enter goes on while a bracket is open, indents, and a closing bracket goes back
    t.keys("fn sq(n: i64) -> i64 {\r").shows("ax> fn sq(n: i64) -> i64 {", "...").at(0, 8)
    t.keys("n * n\r", "}").shows("ax> fn sq(n: i64) -> i64 {", "...     n * n", "... }").keys("\r", "sq(12)\r").shows("ax> sq(12)", "144", "ax>")
    # the lines of a text are one text: up and down move in it, and the history gives all of it back
    t.keys(UP, UP).shows("ax> fn sq(n: i64) -> i64 {", "...     n * n", "... }").keys(UP, END, " + 1", "\r").keys("sq(12)\r").shows("ax> sq(12)", "145", "ax>")
    for k in (ALT_ENTER, SHIFT_ENTER, "\n", "\x1b[27;2;13~"):
        t.keys("let a = 5", k, "a * 2\r").shows("ax> let a = 5", "... a * 2", "10", "ax>")
    # a paste is taken as it is and waits for Enter
    t.keys("\x1b[200~if true {\r\tprint(1)\r}\x1b[201~").shows("ax> if true {", "...     print(1)", "... }").keys("\r").shows("... }", "1", "ax>")
    # an empty line ends a text that cannot become complete
    t.keys("(1 +\r").keys("\x15", "\r").shows("...", "error: a `(` that is not closed", "ax>")
    # Tab indents, Shift+Tab goes back
    t.keys("{\r", "\t").at(0, 12).keys("\x1b[Z").at(0, 8).keys("\x03")
    t.keys(":quit\r")
    assert t.ends() == 0


def test_long():
    # longer than the terminal is wide, up to the last column exactly
    t = Term(cols=20)
    t.keys("1234567890123456").at(1, 0).keys(LEFT).at(0, 19).keys(END, BACK).at(0, 19)
    t.keys(" + 1111111111111").shows("ax> 123456789012345", "+ 1111111111111")
    t.keys(HOME).at(-1, 4).keys(END, "\r").shows("124567900123456", "ax>")
    t.keys("\x04")
    assert t.ends() == 0


def test_names():
    t = Term()
    t.keys("let counter = 41\r", "coun\t + 1\r").shows("ax> counter + 1", "42", "ax>")
    t.keys("use std::li\t").shows("ax> use std::list").keys("::{rev\t}\r", "rev\t([1, 2])\r").shows("ax> reverse([1, 2])", "[2, 1]", "ax>")
    t.keys("str\t").shows("str_to_int  struct", "ax> str").keys("\x03")
    t.keys("quit()\r")
    assert t.ends() == 0


def test_history():
    t = Term()
    # Ctrl-D only at the prompt: while a line runs, the terminal takes the key for itself
    t.keys("fn f() -> i64 {\r7\r}\r", 'print("a\\\\b")\r').shows('ax> print("a\\\\b")', "a\\b", "ax>").keys("\x04")
    t.ends()
    home = t.home
    u = Term(env={"AX_HISTORY": home + "/state/artex/history"})
    u.keys(UP).shows('ax> print("a\\\\b")').keys(UP).shows("ax> fn f() -> i64 {", "...     7", "... }").keys("\x03\x04")
    assert u.ends() == 0


def test_stop():
    # Ctrl-C while a program runs: the prompt comes back with the definitions
    t = Term()
    t.keys("fn two() -> i64 { 2 }\r", "while true { 0 }\r")
    time.sleep(0.4)
    t.keys("\x03").shows("Stopped. Definitions are kept, variables are lost.", "ax>")
    t.keys("two()\r").shows("ax> two()", "2", "ax>")
    # a program reads the terminal as usual
    t.keys("let l = read_line()\r").keys("typed\r").keys("l\r").shows("ax> l", '"typed"', "ax>")
    t.keys("exit()\r")
    assert t.ends() == 0
    # a closed terminal leaves nothing behind
    t = Term()
    assert any(f.startswith("ax.") for f in os.listdir(tempfile.tempdir))
    os.close(t.fd)
    end = time.time() + 20
    while any(f.startswith("ax.") for f in os.listdir(tempfile.tempdir)):
        assert time.time() < end, os.listdir(tempfile.tempdir)
        time.sleep(0.05)


SESSION = r"""
let x = 5
x * x
> 25
let y = 6 y*y
> 36
var c := 1
c := c + 1
for i in 0..3 { c := c + i }
c
> 5
while c < 9 { c := c + 1 }
if c > 3 { "big" } else { "small" }
> "big"
if c > 3 { c := 100 }
c
> 100
x := 3
! cannot rebind `x`
var x := 3
x := 4
x
> 4
fn sq(n: i64) -> i64 { n * n }
fn sq(n: i64) -> i64 {
    n * n + 1
}
sq(12)
> 145
struct P { x: i64, y: i64 }
let p = P(1, 2)  p.y
> 2
p
> P(1, 2)
enum Shape { Circle(r: i64), Square(s: i64) }
match Circle(3) { Circle(r) => r * r, Square(s) => s }
> 9
use std::list::{reverse} reverse([1, 2, 3])
> [3, 2, 1]
use std::list::{rev}
! `rev` is not pub in `std/list`
use std::nothing::{x}
! std/nothing
let xs = [1, "a"]
let same = xs
push(same, {"k": [true, 2.5]})
> [1, "a", {"k": [true, 2.5]}]
xs
> [1, "a", {"k": [true, 2.5]}]
let (a, b) = (1, None)
(b, a)
> (None, 1)
let f = fn(n) => n + x
var x := 50
f(10)
> 14
fn g(n: i64) -> i64 { h(n) }
fn h(n: i64) -> i64 { n + 1 }
g(1)
> 2
effect Say { say(s: Str) -> i64 }
handler Loud for Say { say(s) => { print(s) resume(1) } }
with Loud { say("yo") + 1 }
= yo
> 2
nope
! unbound variable `nope`
1 / 0
! division by zero
xs[7]
! out of bounds
let q = 1 +* 2
! line 1:12
f(1))
! this `)` closes nothing
frob(1)
! error: unknown function `frob`
return 5
! outside a function
fn bad(n: i64) -> i64 { n + }
! line 1:29
print("end")
= end
1 +
2
> 3
"""


def test_session():
    """from a pipe: `>` a value, `=` a line the program prints, `!` part of an error"""
    ls = SESSION.strip("\n").split("\n")
    text = "\n".join(l for l in ls if l[:2] not in ("> ", "= ", "! "))
    r = subprocess.run([AX, "repl"], input=text, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=60)
    out = r.stdout
    for l in ls:
        if l[:2] in ("> ", "= "): assert out.startswith(l[2:] + "\n"), f"want {l}\ngot {out[:400]}"; out = out[len(l) - 1:]
        elif l[:2] == "! ":
            head, sep, rest = out.partition("^\n") if out.startswith("error[") else out.partition("\n")
            assert head.startswith("error") and l[2:] in head and "__" not in head, f"want {l}\ngot {out[:400]}"
            out = rest
    assert out == "" and r.returncode == 0, (out, r)
    # the errors are on standard error, everything else on standard output
    r = subprocess.run([AX, "repl"], input=text, capture_output=True, text=True, timeout=60)
    errs = [l[2:] for l in ls if l[:2] == "! "]
    assert r.stdout == "".join(l[2:] + "\n" for l in ls if l[:2] in ("> ", "= ")), r.stdout
    assert all(e in r.stderr for e in errs) and r.stderr.count("\nerror") + 1 == len(errs), r.stderr


def late(*_): raise AssertionError("not finished after 180 seconds")


pids = {}
for name, f in list(globals().items()):
    if name.startswith("test_"):
        pid = os.fork()
        if pid == 0:
            signal.signal(signal.SIGALRM, late)
            signal.alarm(180)
            os.environ["TMPDIR"] = tempfile.tempdir = d = tempfile.mkdtemp()
            rc = 0
            try: f()
            except BaseException as e:
                print(f"prompt smoke: {name}: {type(e).__name__}: {e}", flush=True)
                rc = 1
            shutil.rmtree(d, ignore_errors=True)
            os._exit(rc)
        pids[pid] = name
bad = 0
for pid in pids: bad += os.waitpid(pid, 0)[1] != 0
print("prompt smoke: " + ("FAILED" if bad else "OK"))
sys.exit(bad > 0)
