/-
What a theory can say about its own proofs. Lean 4 core, no imports.

ASSUMED (the fields of `Theory`): a set of provable sentences closed under the usual rules, a sentence
former `box` ("... is provable"), three laws linking the two (D1-D3), and self-reference (`fix`).
For a real system these fields are the hard work: one must code sentences and proofs as numbers and
prove D3 inside the system. That is NOT done here.
PROVED: from the fields alone, Löb's theorem and Gödel's second theorem, and what is left that a theory
can say. `clock` at the end is a consistent `Theory`, so the assumptions do not contradict each other.
-/
namespace SelfProof

structure Theory where
  /-- sentences -/
  S : Type
  /-- `Pr a`: the theory proves `a` -/
  Pr : S → Prop
  /-- a false sentence, "if a then b", and "a is provable in this theory" -/
  bot : S
  imp : S → S → S
  box : S → S
  /-- the usual rules: modus ponens and two logical axioms -/
  mp : ∀ {a b}, Pr (imp a b) → Pr a → Pr b
  k : ∀ a b, Pr (imp a (imp b a))
  s : ∀ a b c, Pr (imp (imp a (imp b c)) (imp (imp a b) (imp a c)))
  /-- D1: it can check its own proofs. D2: it knows modus ponens. D3: it knows D1. -/
  d1 : ∀ {a}, Pr a → Pr (box a)
  d2 : ∀ a b, Pr (imp (box (imp a b)) (imp (box a) (box b)))
  d3 : ∀ a, Pr (imp (box a) (box (box a)))
  /-- self-reference: some sentence `l` says "if I am provable then a" -/
  fix : ∀ a, ∃ l, Pr (imp l (imp (box l) a)) ∧ Pr (imp (imp (box l) a) l)

namespace Theory
variable (T : Theory)

/-- "I am consistent": no proof of the false sentence. -/
def con : T.S := T.imp (T.box T.bot) T.bot
/-- The same, said from outside. -/
def Consistent : Prop := ¬ T.Pr T.bot

variable {T}

/-- chaining: from a → b and b → c get a → c -/
theorem trans {a b c : T.S} (h : T.Pr (T.imp a b)) (g : T.Pr (T.imp b c)) : T.Pr (T.imp a c) :=
  T.mp (T.mp (T.s _ _ _) (T.mp (T.k _ _) g)) h

/-- from a → (b → c) and a → b get a → c -/
theorem ap {a b c : T.S} (h : T.Pr (T.imp a (T.imp b c))) (g : T.Pr (T.imp a b)) : T.Pr (T.imp a c) :=
  T.mp (T.mp (T.s _ _ _) h) g

/-- "provable" passes through a proved implication -/
theorem box_mono {a b : T.S} (h : T.Pr (T.imp a b)) : T.Pr (T.imp (T.box a) (T.box b)) :=
  T.mp (T.d2 _ _) (T.d1 h)

/-- The common step: a sentence `l` that implies "if I am provable then a", if provable, makes `a` provable. -/
theorem collapse {a l : T.S} (h : T.Pr (T.imp l (T.imp (T.box l) a))) :
    T.Pr (T.imp (T.box l) (T.box a)) :=
  ap (trans (box_mono h) (T.d2 _ _)) (T.d3 _)

/-- **Löb.** A theory that proves "if a is provable then a" already proves `a`. -/
theorem loeb {a : T.S} (h : T.Pr (T.imp (T.box a) a)) : T.Pr a :=
  let ⟨_, to, from_⟩ := T.fix a
  have lift := trans (collapse to) h
  T.mp lift (T.d1 (T.mp from_ lift))

/-- **Gödel's second theorem.** A consistent theory does not prove "I am consistent". -/
theorem second (hT : T.Consistent) : ¬ T.Pr T.con := fun h => hT (loeb h)

/-- from x → y get (y → z) → (x → z) -/
theorem pre {x y : T.S} (z : T.S) (h : T.Pr (T.imp x y)) : T.Pr (T.imp (T.imp y z) (T.imp x z)) :=
  ap (trans (T.k _ _) (T.s _ _ _)) (T.mp (T.k _ _) h)

/-- **Löb, proved by the theory itself**: "if I prove (if I prove a then a), then I prove a".
Löb's theorem is applied to this very sentence. -/
theorem loeb_inside (a : T.S) : T.Pr (T.imp (T.box (T.imp (T.box a) a)) (T.box a)) :=
  loeb (trans (trans (T.d2 _ _) (pre _ (T.d3 _))) (T.mp (T.s _ _ _) (T.d2 _ _)))

/-- **The theory proves its own limit**: "if I am consistent, I do not prove that I am consistent". -/
theorem second_inside : T.Pr (T.imp T.con (T.imp (T.box T.con) T.bot)) :=
  pre _ (loeb_inside T.bot)

/-! ### Undecidable, therefore true

`g` is like Goldbach's conjecture: if it is false, a counterexample can be checked, so the theory
refutes it. `hg` says the theory knows this. `dne` is classical logic (not-not-a gives a). -/

/-- The theory proves "if I do not refute g, then g". -/
theorem unrefuted_true (dne : ∀ a, T.Pr (T.imp (T.imp (T.imp a T.bot) T.bot) a)) {g : T.S}
    (hg : T.Pr (T.imp (T.imp g T.bot) (T.box (T.imp g T.bot)))) :
    T.Pr (T.imp (T.imp (T.box (T.imp g T.bot)) T.bot) g) :=
  trans (pre _ hg) (dne g)

/-- But a consistent theory never proves "I do not prove x", for any x. So a proof that `g` is
undecidable in T has to come from outside T. -/
theorem no_unprovability (dne : ∀ a, T.Pr (T.imp (T.imp (T.imp a T.bot) T.bot) a))
    (hT : T.Consistent) (x : T.S) : ¬ T.Pr (T.imp (T.box x) T.bot) := fun h =>
  second hT (trans (box_mono (trans (T.k _ _) (dne x))) h)

/-! ### A consistent example, and what Löb is for programs

A sentence is a statement about each moment 0, 1, 2, ... It is "proved" when it holds at every moment,
and `box a` means "a held at every earlier moment". `loeb` here is ordinary strong induction, and it is
the rule behind guarded recursion: to show that a server is always fine, show it is fine now if it was
fine until now. -/

theorem now_of_before {a : Nat → Prop} (h : ∀ n, (∀ m, m < n → a m) → a n) (n : Nat) : a n :=
  Nat.strongRecOn n h

def clock : Theory where
  S := Nat → Prop
  Pr a := ∀ n, a n
  bot _ := False
  imp a b n := a n → b n
  box a n := ∀ m, m < n → a m
  mp h g n := h n (g n)
  k _ _ _ x _ := x
  s _ _ _ _ f g x := f x (g x)
  d1 h _ m _ := h m
  d2 _ _ _ f g m hm := f m hm (g m hm)
  d3 _ _ h _ hm j hj := h j (Nat.lt_trans hj hm)
  fix a := ⟨fun n => (∀ m, m < n → a m) → a n,
    fun _ l bl => l fun m => Nat.strongRecOn m fun m ih hm =>
      bl m hm fun j hj => ih j hj (Nat.lt_trans hj hm),
    fun _ f ba => f fun m hm _ => ba m hm⟩

theorem clock_consistent : clock.Consistent := fun h => h 0

end Theory

/-- **Curry.** Read `true` where Löb reads `provable`: a sentence equivalent to "if I am true then p" makes
every `p` true. The same shape as `fix`, without the box. This is why a logic must not allow
unrestricted recursion. -/
theorem curry {c p : Prop} (h : c ↔ (c → p)) : p :=
  have f : c → p := fun x => h.mp x x
  f (h.mpr f)

/-- "Undecidable, therefore true", seen from outside: `refutes` is "the theory refutes ∀ n, g n", and `hc`
says that it does so whenever some check fails. -/
theorem true_of_unrefuted {g : Nat → Bool} {refutes : Prop}
    (hc : ∀ n, g n = false → refutes) (hu : ¬ refutes) : ∀ n, g n = true := fun n =>
  match h : g n with
  | true => rfl
  | false => (hu (hc n h)).elim

end SelfProof

#print axioms SelfProof.Theory.loeb
#print axioms SelfProof.Theory.second
#print axioms SelfProof.Theory.second_inside
#print axioms SelfProof.Theory.no_unprovability
#print axioms SelfProof.Theory.unrefuted_true
#print axioms SelfProof.Theory.clock_consistent
#print axioms SelfProof.curry
#print axioms SelfProof.true_of_unrefuted
