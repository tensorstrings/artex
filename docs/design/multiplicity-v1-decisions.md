# Multiplicity ceilings — the two open decisions, explained from the ground up

*A pre-ADR decision brief for beads `artex-ytea`/`artex-l5me` (+ the runtime bugs
`artex-caql`/`8y8i`/`jo27`). Sibling of `ergonomics-v1-options.md`. Everything here is
grounded in the 2026-08-07 research dossier and adversarial critique (probe programs
preserved at `/tmp/p*.ax`; the probe table is in the critique record on the beads).*

---

## Part 0 — the machinery, from first principles

### 0.1 What actually happens when an effect op runs

Take the simplest possible program:

```
effect Ask { ask() -> i64 }

handler Cfg for Ask {
    ask() => resume(7)
}

fn main() -> i64 {
    with Cfg {
        ask() + 1          // ← the op fires here
    }
}
```

Step by step, what the machine does at `ask()`:

1. Execution reaches `ask()` inside the `with Cfg { … }` region and **stops**.
2. Everything that was *going to happen next* — here, "`+ 1`, then return from the
   block" — is packaged up as a value. That value is called the **continuation**. Think
   of it as a function: `k(x) = x + 1`.
3. The handler's clause for `ask` runs, with `resume` bound to that continuation `k`.
4. The clause says `resume(7)` — i.e. `k(7)` — so the suspended rest-of-block runs
   with `7` in the hole: `7 + 1 = 8`. That value comes back to the clause, which
   returns it, and the whole `with` block yields **8**.

The crucial mental shift: **the handler clause is in charge of the rest of the block**.
`resume` is not a keyword that "returns" — it is *calling the rest of the program as a
function*. And once you see that, the question "how many times may the clause call it?"
becomes obviously meaningful, because a function can be called zero, one, or many times.

### 0.2 The three behaviors, each traced

**Resume once — the normal case** (traced above: yields 8).

**Resume never — the "drop" clause:**

```
handler Bail for Ask {
    ask() => 41              // no resume anywhere
}
fn main() -> i64 { with Bail { ask() + 1 } }
```

Trace: `ask()` fires → the continuation `k(x) = x + 1` is packaged → the clause runs →
it returns `41` *without ever calling k*. The `+ 1` **never executes** — it is
abandoned, and `41` becomes the value of the whole `with` block. Result: **41**, not 42.

This is not exotic. It is exactly how error recovery works: `try { … } handle
Fail(e) => -1` is a drop-clause — when `raise` fires, the rest of the try-body is
abandoned and `-1` replaces it. Dropping the continuation IS early exit. (The `Fail`
op is declared `-> Never`, i.e. ceiling 0, so *that* family is already explicit; the
open question is about ops like `ask` that *normally* resume but whose handler
*sometimes* chooses to bail — "return a default and abandon the block".)

**Resume twice — multi-shot:**

```
handler Fork for Ask {
    ask() => resume(1) + resume(2)
}
fn main() -> i64 { with Fork { ask() * 10 } }
```

Trace: `k(x) = x * 10`. The clause computes `k(1) + k(2)` = `10 + 20` = **30**. The
body of the block *ran twice*, once per resume. This is the substrate for search,
backtracking, and probabilistic programming — and it is also why multiplicity is a
*resource* question: anything the block does (use a file handle, consume a linear
value, mutate) happens **once per resume**.

### 0.3 Why the language must care: the resource collision

Artex has usage grades: `lin x` means "x is used exactly once". Now put the two
features in one room:

```
fn f(secret: lin Key) -> i64 {
    with Fork {                 // Fork's ask resumes TWICE
        ask() + use_key(secret) // source text uses `secret` once...
    }
}
```

The *source* uses `secret` once. The *execution* uses it twice — the block replays.
The linearity promise is broken and today's checker doesn't see it (that under-count
is the just-filed bug `artex-52o6`). To ever check this, the checker must know **how
many times a region can replay** — which is exactly the op's resume ceiling. That is
what `ytea` declares and checks, and why `l5me`'s counted grades multiply by it
(the `u·m` law: usage-inside × times-invoked).

### 0.4 What a ceiling is, and who reads it

A ceiling is a declared bound on the clause's resume count, written as a grade prefix
on the op declaration:

```
effect Choice {
    gr[*]    choose() -> i64      // any number of resumes (search)
    gr[0..1] hint()   -> i64      // may bail
    gr[1]    tick()   -> i64      // must resume exactly once
    // and `raise(c) -> Never` is, semantically, gr[0]
}
```

Three different machines read that bound:

- **The checker** (ytea's new pass): walks each handler clause counting its actual
  `resume` usage and rejects violations — double-resume under `gr[1]`, a possible
  drop under `gr[1]`, etc. This is where double-resume bugs become compile errors.
- **The optimizer**: a clause that provably resumes once, in tail position, needs no
  continuation machinery at all — the perform compiles to a plain function call
  (this path exists today and is fast). The ceiling is what will let the compiler
  *trust* that classification instead of re-deriving it structurally, and it is the
  fact the future evidence-passing lowering (`artex-udct`) keys on.
- **The runtime**: multi-shot ops route to the replay driver; one-shot ops take the
  cheap path. Today that routing exists but is keyed on an ad-hoc marker; the
  ceiling becomes its single source of truth.

---

## Part 1 — Decision 1: the meaning of a *bare* op declaration

`effect Ask { ask() -> i64 }` — no grade written. This is what ~every user writes
~every time. The declared vocabulary needs a default, and the default is a semantic
contract, not a syntax nicety. Two candidates:

### Option A — bare means `gr[0..1]` ("at most once"; the affine default)

The handler may resume once, or may bail. Both `Cfg` (resume(7)) and `Bail` (41)
above are legal handlers for a bare `ask`.

**Every consequence we can enumerate:**

- **Existing code**: the corpus's three drop-clauses (shape: `ask() => 41` — answer
  without resuming) remain legal. Nothing migrates.
- **What callers may assume**: at a call site `ask() + 1`, you may NOT assume the
  `+ 1` runs. Any bare op is a potential early exit — semantically like calling a
  function that might throw. (This is already true of today's untyped reality; A
  makes it the *documented* contract.)
- **Compiled-code shape**: every bare op's lowering keeps an abort path (the "clause
  chose not to resume" branch). The tail-resume fast path still applies when the
  clause is in fact `resume(...)`-shaped — A does not slow the common case — but the
  *contract* permits abort, so no consumer may ever delete that branch based on the
  declaration alone.
- **Annotation pressure**: zero for the common patterns. You annotate only the exotic
  (`gr[*]`, `gr[1]` when you want the guarantee).
- **Evolution**: A → B later (tightening the default) is a breaking change to every
  drop-clause in every user's code. B → A later (loosening) breaks nobody. So
  choosing A now is the *reversible* choice only in the sense that individual ops
  can opt into `gr[1]`; the default itself is hard to tighten once code exists.
- **Precedent**: OCaml's effect handlers are one-shot-at-most (drop allowed,
  discontinue explicit); Koka's default op kind (`ctl`) gives the clause full
  control including drop, with `fun`/`tail` as the *opt-in* restricted kinds.
  Effekt similarly. **No mainstream effect system defaults to must-resume.**
- **Consistency with Artex's own §5 pattern**: every gradual-vs-strict fork so far
  (row checking, module strictness) resolved as *permissive default, strict opt-in*.
  A is that shape: `gr[1]` remains available op-by-op for those who want the wall.

### Option B — bare means `gr[1]` ("exactly once")

The handler of a bare op MUST resume exactly once. `Bail` becomes a compile error
against a bare `ask`; its author must change the *declaration* to
`gr[0..1] ask() -> i64` (or the clause to resume).

**Every consequence:**

- **Existing code**: the three corpus drop-clauses become errors (AX0027) at the
  next check. Known, small, one-time migration — *in our corpus*. In user corpora
  post-1.0 it would be a breaking default; deciding B now (pre-1.0) is the only
  cheap time.
- **What callers may assume**: `ask() + 1` — the `+ 1` *always runs*. Every bare op
  is transparent control flow. This is a genuinely valuable reasoning property: it
  makes bare effects read like parameterized function calls, and it means a whole
  class of "surprise early exit" bugs cannot exist without a visible `gr[0..1]` in
  the declaration.
- **Compiled-code shape**: a bare op needs *no abort branch at all* — the strongest
  possible shape for the evidence-passing future: perform = call, resume = return,
  nothing else. (Under A, that shape is only available for ops explicitly marked
  `gr[1]`.) How much this matters in practice depends on how much bare-op code ends
  up on hot paths; today's corpus is small and unhot.
- **Annotation pressure**: every "provide a default and bail" handler forever
  requires its op to carry `gr[0..1]`. Error-recovery-flavored APIs pay a visible
  tax; the language's own `try/handle` is unaffected (its `Fail` ops are `-> Never`,
  already explicit).
- **The drop semantics question disappears for bare ops**: under B, the
  tier-divergent drop behavior (bug 8y8i's territory) simply cannot arise for
  unannotated code — the checker forbids the shape. Under A, the 8y8i fix must land
  for the contract to be honest (see Part 2).

### The honest weighing

B buys a stronger reasoning default and a cleaner compilation story, at the price of
breaking with every precedent, taxing the error-recovery idiom, and cutting against
the language's own resolved pattern of permissive-default-strict-opt-in. A keeps the
ecosystem-standard meaning, costs nothing today, and leaves `gr[1]` available where
the guarantee is wanted — but bakes in "any bare op might not come back" as the
permanent reading of unannotated code, and tightening later is effectively
impossible.

The recommendation remains **A**, primarily on the no-cliffs/precedent grounds — but
B is a *real* position, and this is the last cheap moment to take it. If the
long-term vision is "effects read like function calls unless declared otherwise"
(which the evidence-passing endgame gently favors), B is how that vision gets its
default.

---

## Part 2 — Decision 2: sequencing against the broken floor

### 2.1 The three bugs, mechanistically

The critique's probes found the effect runtime wrong in three places. Not
design-gaps — **wrong answers today**, in code anyone can write now.

**Bug 1 — arguments vanish on the driver path (`artex-caql`).**
When a clause is NOT the simple tail-resume shape, the native tier routes the perform
through the replay driver. The emitted call is `ax_ms_perform_op(frame, opid)` —
*frame and op id only*. The op's argument is never passed. So:

```
effect Log { gr[*] log(x: i64) -> i64 }
handler H for Log { log(x) => resume(x) }
with H { log(8) + 100 }      // native: 100.  Correct: 108.  x arrived as 0.
```

Any op *with a payload* whose handler is non-trivial silently receives zero. Search
and PPL handlers — the whole point of `gr[*]` — take arguments as a rule.

**Bug 2 — the interpreter fakes `resume` for one-shot clauses (`artex-8y8i`).**
The interpreter's one-shot path doesn't build a continuation at all: it treats the
clause as if `resume` were the identity function and the clause body were inline.
That's a valid *optimization* exactly when the clause is `resume(<expr>)` in tail
position — and the interpreter applies it to *every* one-shot clause:

```
handler H for Ask { ask() => let v = resume(1)  v * 2 }
with H { ask() + 5 }
// Correct (native): k(x)=x+5; v=k(1)=6; 6*2 = 12.
// Interpreter:      "resume is identity" → v=1; 1*2=2 → then +5 → 7.
```

**7 vs 12 — same program, two tiers, two answers.** And the sharpest fact from the
critique: that clause resumes exactly once — *it violates no ceiling* — so the new
checker would certify it while the divergence persists underneath. The checker
cannot catch this class; only fixing the interpreter's routing (identity **only**
for tail-resume shapes, the real machinery otherwise) closes it.

**Bug 3 — `resume` inside a loop silently no-ops (`artex-jo27`).**
Loops are compiled by hoisting the loop body into a helper function. The machinery
that re-enters handler context inside such helpers forwards the trail state but
**not the continuation binding** — so a `resume` written inside a `while` in a
clause degrades to identity:

```
handler H for Ask { ask() => { var i = 0  var acc = 0
    while i < 3 { acc := acc + resume(1)  i := i + 1 }  acc } }
with H { ask() * 2 }     // got 3.  Correct: k(1)=2 per resume, ×3 → 6... (18 in the probe's shape)
```

The resume *call* happens; the continuation doesn't. Three iterations of nothing.

### 2.2 Why sequencing is a real decision and not housekeeping

The ceilings campaign's product is a **certificate**: "this handler's resume behavior
is within declared bounds — checked." A certificate's value is exactly the trust it
earns. Now walk the p11 case through the floor-first vs interleave worlds:

- *Checker lands first, floor broken*: `let v = resume(1) v*2` under a bare op —
  ceiling satisfied, check passes, program prints 7 or 12 depending on tier. The
  toolchain has **stamped** a program whose meaning the toolchain itself cannot
  state. Every downstream consumer of the certificate (the optimizer trusting
  ceilings, `udct`'s lowering, eventually AD's handler machinery — which will lean
  on multiplicity *hard*) inherits the rot.
- *Floor lands first*: the same program has one meaning (12) on both tiers before
  any certificate exists. The checker then certifies something true.

This is not abstract: the AD epic's entire design (reverse mode as a non-tail
one-shot handler) lives *precisely* in the shapes bugs 2 and 3 break. Building the
multiplicity layer above them is building the flagship feature's foundation on
known-wrong ground.

### 2.3 The three orderings, as actual plans

**Plan F — floor first (recommended).**
1. Mini-campaign: fix caql (thread op args through the driver call — emission +
   runtime signature), 8y8i (gate the interpreter's identity shortcut on
   `is_tail_resume`, route the rest through the real machinery — the probe suite
   proves the target semantics), jo27 (carry the continuation binding into hoisted
   helpers, or — if that's deep — make resume-in-loop a positioned error until it
   works). Each has a pinned repro; each is a P2 wrong-answer fix justified with or
   without ceilings. Estimated: one gated slice each, possibly one combined gate.
2. Then ytea S1→S3 and l5me S1→S3 exactly as designed, on a floor that honors them.
   Risks: the fixes reveal further floor problems (good — better now); ceilings
   arrive ~2–3 gate-cycles later.

**Plan I — interleave.**
ytea S1 (parse-side `@mc:` recording, fixpoint-neutral, reader-neutral) lands first,
then floor fixes, then S2+. Buys: `@mc:` exists sooner (nothing consumes it sooner).
Costs: a half-landed campaign spanning a runtime repair; S2's check semantics
(especially what to do with resume-in-loop) depend on jo27's outcome anyway; one
gate-holder means no true parallelism — it's a reordering, not a speedup.

**Plan R — floor-by-rejection (the middle path the critique hints at).**
Fix only 8y8i (the load-bearing divergence). For caql and jo27, make the checker
*reject* the affected shapes with positioned errors ("op arguments through
multi-shot handlers are not yet supported"; "resume inside a loop is not yet
supported") instead of fixing the runtime now. Honest — the toolchain never lies —
and cheapest. But it turns two runtime gaps into surface restrictions users see,
and both restrictions sit on the road the AD and PPL futures drive down; they'd
need removing later anyway.

**Why F over R**: R's rejections are honest but push real work into the future while
narrowing today's language; F's fixes are the same work done now, with the campaign
that *needs* them as the forcing function. R is the right shape only if the fixes
turn out to be deep (jo27 is the candidate — if carrying `$kont` through hoisted
helpers proves architectural, reject-now-fix-later for that one bug alone is a
reasonable retreat, and Plan F degrades gracefully into it).

---

*Decisions needed: (1) A or B for the bare-op default; (2) F, I, or R for sequencing.
Everything else from the design session is critic-settled and recorded on the beads.*
