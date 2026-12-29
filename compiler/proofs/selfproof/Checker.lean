/-
A proof checker for the logic of "if .. then .." and "false", in 10 lines, and three things proved about it.
Lean 4 core, no imports.

1. `sound`, `consistent`: what it accepts is true, so it never accepts a proof of False.
2. `level2_faithful`: a second checker with bigger steps accepts nothing new (one link of a Milawa-like chain).
3. `search`: looking for short proofs of False finds a planted bug. This is a test, not a proof.

ASSUMED: nothing beyond Lean itself. There is no conflict with Gödel: Lean is far stronger than this logic.
-/
namespace SelfProof

/-- sentences: false, a named fact, if a then b -/
inductive F where
  | bot
  | var (n : Nat)
  | imp (a b : F)
deriving DecidableEq

/-- proofs: three axioms and modus ponens -/
inductive P where
  | k (a b : F)
  | s (a b c : F)
  | dne (a : F)
  | mp (p q : P)

open F

/-- **The checker**: the sentence a proof proves, or `none` for a wrong proof. -/
def check : P → Option F
  | .k a b => some (imp a (imp b a))
  | .s a b c => some (imp (imp a (imp b c)) (imp (imp a b) (imp a c)))
  | .dne a => some (imp (imp (imp a bot) bot) a)
  | .mp p q => match check p, check q with
    | some (imp a b), some a' => if a = a' then some b else none
    | _, _ => none

/-- when a sentence is true, given which named facts are true -/
def holds (v : Nat → Bool) : F → Bool
  | bot => false
  | var n => v n
  | imp a b => !holds v a || holds v b

theorem check_mp {p q : P} {f : F} (h : check (.mp p q) = some f) :
    ∃ a, check p = some (imp a f) ∧ check q = some a := by
  simp only [check] at h
  split at h
  · next a b a' hp hq =>
    split at h
    · next e => cases h; exact ⟨a, hp, e ▸ hq⟩
    · cases h
  · cases h

theorem sound (v : Nat → Bool) : ∀ (p : P) {f : F}, check p = some f → holds v f = true
  | .k a b, _, h => by cases h; simp only [holds]; cases holds v a <;> cases holds v b <;> rfl
  | .s a b c, _, h => by
    cases h; simp only [holds]; cases holds v a <;> cases holds v b <;> cases holds v c <;> rfl
  | .dne a, _, h => by cases h; simp only [holds]; cases holds v a <;> rfl
  | .mp p q, _, h => by
    obtain ⟨a, hp, hq⟩ := check_mp h
    have h1 := sound v p hp
    have h2 := sound v q hq
    simpa [holds, h2] using h1

theorem consistent (p : P) : check p ≠ some bot := fun h => nomatch sound (fun _ => true) p h

/-! ### A second checker, accepted by the first -/

/-- `new` proves nothing that `old` cannot prove -/
def Faithful {A B : Type} (new : A → Option F) (old : B → Option F) : Prop :=
  ∀ p f, new p = some f → ∃ q, old q = some f

theorem Faithful.trans {A B C : Type} {c : A → Option F} {b : B → Option F} {a : C → Option F}
    (h : Faithful c b) (g : Faithful b a) : Faithful c a := fun p f e =>
  let ⟨q, hq⟩ := h p f e
  g q f hq

/-- bigger steps: `a → a` in one step, and chaining two implications -/
inductive P2 where
  | base (p : P)
  | refl (a : F)
  | chain (p q : P2)

def check2 : P2 → Option F
  | .base p => check p
  | .refl a => some (imp a a)
  | .chain p q => match check2 p, check2 q with
    | some (imp a b), some (imp b' c) => if b = b' then some (imp a c) else none
    | _, _ => none

theorem level2_faithful : Faithful check2 check
  | .base p, _, h => ⟨p, h⟩
  | .refl a, _, h => ⟨.mp (.mp (.s a (imp a a) a) (.k a (imp a a))) (.k a a), by cases h; simp [check]⟩
  | .chain p q, _, h => by
    simp only [check2] at h
    split at h
    · next a b b' c hp hq =>
      split at h
      · next e =>
        cases h; cases e
        obtain ⟨p', hp'⟩ := level2_faithful p _ hp
        obtain ⟨q', hq'⟩ := level2_faithful q _ hq
        exact ⟨.mp (.mp (.s a b c) (.mp (.k (imp b c) a) q')) p', by simp [check, hp', hq']⟩
      · cases h
    · cases h

theorem consistent2 (p : P2) : check2 p ≠ some bot := fun h =>
  let ⟨q, hq⟩ := level2_faithful p _ h
  consistent q hq

/-! ### Searching for a short proof of False -/

/-- `check` with a bug: modus ponens forgets to compare the two sentences -/
def buggy : P → Option F
  | .mp p q => match buggy p, buggy q with
    | some (imp _ b), some _ => some b
    | _, _ => none
  | p => check p

/-- every proof with at most `d` nested uses of modus ponens, over two small sentences -/
def proofs : Nat → List P
  | 0 =>
    let fs := [bot, imp bot bot]
    fs.flatMap fun a => .dne a :: fs.flatMap fun b => .k a b :: fs.map fun c => .s a b c
  | d + 1 =>
    let ps := proofs d
    ps ++ ps.flatMap fun p => ps.map fun q => .mp p q

def search (c : P → Option F) (d : Nat) : Bool := (proofs d).any fun p => c p == some bot

#guard (proofs 2).length == 44310
#guard search buggy 1          -- the bug is found among 210 proofs
#guard !search check 2         -- nothing among 44,310; `consistent` says there never will be

end SelfProof

#print axioms SelfProof.sound
#print axioms SelfProof.consistent
#print axioms SelfProof.level2_faithful
#print axioms SelfProof.consistent2
