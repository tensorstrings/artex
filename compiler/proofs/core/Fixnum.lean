/-
The tagged-integer instruction sequences the compiler emits, and what they compute. Lean 4 core, no imports.
Check with:  lean compiler/proofs/core/Fixnum.lean      (made with Lean 4.37.1)

An Artex `i64` is an integer of 63 bits, from -2^62 to 2^62 - 1. At run time it is the 64-bit word 2n + 1.
`true` is the word 6 and `false` is 2 (ADR-0172). llvm.ax writes a short run of LLVM instructions for each
operator. This file writes those runs down as DATA (`seqAdd` ..), gives the instructions a meaning (`step`),
and proves for all operands that a run ends in the word of the mathematical result, or in the right trap.

WHAT IS TRUSTED HERE: that `step` is what LLVM and our own backend do for these eleven instructions, and that
the sequences below are those of llvm.ax. `check.sh` compares them with the text the compiler emits.
A division by zero in `step` is `stuck`: LLVM leaves it undefined. The theorems show it is never reached.
-/
namespace Artex

abbrev Word := BitVec 64

/-- the integers an Artex `i64` can hold. -/
def Fits (n : Int) : Prop := -4611686018427387904 ≤ n ∧ n ≤ 4611686018427387903
instance (n : Int) : Decidable (Fits n) := inferInstanceAs (Decidable (_ ∧ _))

def tag (n : Int) : Word := BitVec.ofInt 64 (2 * n + 1)
def bword (b : Bool) : Word := if b then 6#64 else 2#64

inductive Op | add | sub | mul | div | rem | lt | le | gt | ge | eq | ne
  deriving Repr, DecidableEq

/-- the two deaths of integer arithmetic (ADR-0154): `ax_rt_ovf_<op>` and `ax_rt_div0_<op>`. -/
inductive Trap | ovf (o : Op) | div0 (o : Op)
  deriving Repr, DecidableEq

inductive Res (α : Type) | val (a : α) | trap (t : Trap) | stuck | timeout
  deriving Repr, DecidableEq

def Res.bind {α β : Type} : Res α → (α → Res β) → Res β
  | .val a, f => f a
  | .trap t, _ => .trap t
  | .stuck, _ => .stuck
  | .timeout, _ => .timeout

/-! ### The instructions -/

/-- what an LLVM name holds: an i64, an i1, or the pair of a `with.overflow` call. -/
inductive LV | w (x : Word) | b (x : Bool) | p (x : Word) (o : Bool)

/-- an operand: the n-th name of this run (0 and 1 are the two operands), or a constant. -/
inductive Arg | r (i : Nat) | c (x : Word)

inductive Bin | add | ashr | shl | or | sdiv | srem
inductive Ovf | sadd | ssub | smul
inductive Pred | eq | ne | slt | sle | sgt | sge

inductive Ins
  | bin (o : Bin) (a b : Arg)        -- %t = add/ashr/shl/or/sdiv/srem i64 a, b
  | ovf (o : Ovf) (a b : Arg)        -- %t = call {i64, i1} @llvm.s<op>.with.overflow.i64(i64 a, i64 b)
  | ext0 (r : Nat)                   -- %t = extractvalue {i64, i1} %r, 0
  | ext1 (r : Nat)                   -- %t = extractvalue {i64, i1} %r, 1
  | icmp (p : Pred) (a b : Arg)      -- %t = icmp <p> i64 a, b
  | sel (r : Nat) (x y : Word)       -- %t = select i1 %r, i64 x, i64 y
  | trapIf (r : Nat) (t : Trap)      -- br i1 %r, label %axtrap, label %axok   (defines no name)

def word (env : List LV) : Arg → Option Word
  | .c x => some x
  | .r i => match env[i]? with | some (.w x) => some x | _ => none

def Bin.run (o : Bin) (x y : Word) : Option Word :=
  match o with
  | .add => some (x + y)
  | .ashr => some (x.sshiftRight y.toNat)
  | .shl => some (x <<< y.toNat)
  | .or => some (x ||| y)
  | .sdiv => if y.toInt = 0 ∨ (x.toInt = -9223372036854775808 ∧ y.toInt = -1) then none else some (x.sdiv y)
  | .srem => if y.toInt = 0 ∨ (x.toInt = -9223372036854775808 ∧ y.toInt = -1) then none else some (x.srem y)

def Ovf.run (o : Ovf) (x y : Word) : LV :=
  match o with
  | .sadd => .p (x + y) (x.saddOverflow y)
  | .ssub => .p (x - y) (x.ssubOverflow y)
  | .smul => .p (x * y) (x.smulOverflow y)

def Pred.run (p : Pred) (x y : Word) : Bool :=
  match p with
  | .eq => x == y
  | .ne => x != y
  | .slt => x.slt y
  | .sle => x.sle y
  | .sgt => y.slt x
  | .sge => y.sle x

/-- one instruction: the names so far, with the new one at the end. -/
def step (env : List LV) : Ins → Res (List LV)
  | .bin o a b => match word env a, word env b with
    | some x, some y => match o.run x y with | some z => .val (env ++ [.w z]) | none => .stuck
    | _, _ => .stuck
  | .ovf o a b => match word env a, word env b with
    | some x, some y => .val (env ++ [o.run x y])
    | _, _ => .stuck
  | .ext0 r => match env[r]? with | some (.p x _) => .val (env ++ [.w x]) | _ => .stuck
  | .ext1 r => match env[r]? with | some (.p _ o) => .val (env ++ [.b o]) | _ => .stuck
  | .icmp p a b => match word env a, word env b with
    | some x, some y => .val (env ++ [.b (p.run x y)])
    | _, _ => .stuck
  | .sel r x y => match env[r]? with | some (.b c) => .val (env ++ [.w (if c then x else y)]) | _ => .stuck
  | .trapIf r t => match env[r]? with | some (.b c) => if c then .trap t else .val env | _ => .stuck

/-- run the instructions, then read the operand that holds the result. -/
def run : List Ins → Arg → List LV → Res Word
  | [], out, env => match word env out with | some x => .val x | none => .stuck
  | i :: is, out, env => (step env i).bind (run is out)

/-- a sequence and its result, on two operand words. -/
structure Seq where
  code : List Ins
  out : Arg

def Seq.on (s : Seq) (x y : Word) : Res Word := run s.code s.out [.w x, .w y]

/-! ### The sequences of llvm.ax

The two operands are the names 0 and 1; each instruction but `trapIf` makes the next name. -/

/-- `ll_addsub_chkv`, `+` -/
def seqAdd : Seq := ⟨[
  .bin .add (.r 1) (.c (-1#64)),     -- 2
  .ovf .sadd (.r 0) (.r 2),          -- 3
  .ext0 3,                           -- 4
  .ext1 3,                           -- 5
  .trapIf 5 (.ovf .add)], .r 4⟩

/-- `ll_addsub_chkv`, `-` -/
def seqSub : Seq := ⟨[
  .bin .add (.r 1) (.c (-1#64)),
  .ovf .ssub (.r 0) (.r 2),
  .ext0 3,
  .ext1 3,
  .trapIf 5 (.ovf .sub)], .r 4⟩

/-- `ll_mul_chkv` -/
def seqMul : Seq := ⟨[
  .bin .ashr (.r 0) (.c 1#64),       -- 2
  .bin .add (.r 1) (.c (-1#64)),     -- 3
  .ovf .smul (.r 2) (.r 3),          -- 4
  .ext0 4,                           -- 5
  .ext1 4,                           -- 6
  .trapIf 6 (.ovf .mul),
  .bin .or (.r 5) (.c 1#64)], .r 7⟩

/-- `ll_divmod_chkv`, `/`, divisor not a literal -/
def seqDiv : Seq := ⟨[
  .bin .ashr (.r 0) (.c 1#64),       -- 2
  .bin .ashr (.r 1) (.c 1#64),       -- 3
  .icmp .eq (.r 3) (.c 0#64),        -- 4
  .trapIf 4 (.div0 .div),
  .bin .sdiv (.r 2) (.r 3),          -- 5
  .icmp .eq (.r 5) (.c 4611686018427387904#64),   -- 6
  .trapIf 6 (.ovf .div),
  .bin .shl (.r 5) (.c 1#64),        -- 7
  .bin .or (.r 7) (.c 1#64)], .r 8⟩

/-- `ll_divmod_chkv`, `/` by a literal that is neither 0 nor -1: no test at all -/
def seqDivLit : Seq := ⟨[
  .bin .ashr (.r 0) (.c 1#64),
  .bin .ashr (.r 1) (.c 1#64),
  .bin .sdiv (.r 2) (.r 3),
  .bin .shl (.r 4) (.c 1#64),
  .bin .or (.r 5) (.c 1#64)], .r 6⟩

/-- `ll_divmod_chkv`, `/` by the literal -1: only the quotient test. (The parser reads `-1` as `0 - 1`, so
source text gives `seqDiv` here; this form is for a literal another pass makes.) -/
def seqDivM1 : Seq := ⟨[
  .bin .ashr (.r 0) (.c 1#64),
  .bin .ashr (.r 1) (.c 1#64),
  .bin .sdiv (.r 2) (.r 3),          -- 4
  .icmp .eq (.r 4) (.c 4611686018427387904#64),   -- 5
  .trapIf 5 (.ovf .div),
  .bin .shl (.r 4) (.c 1#64),
  .bin .or (.r 6) (.c 1#64)], .r 7⟩

/-- `ll_divmod_chkv`, `%`, divisor not a literal -/
def seqRem : Seq := ⟨[
  .bin .ashr (.r 0) (.c 1#64),
  .bin .ashr (.r 1) (.c 1#64),
  .icmp .eq (.r 3) (.c 0#64),
  .trapIf 4 (.div0 .rem),
  .bin .srem (.r 2) (.r 3),
  .bin .shl (.r 5) (.c 1#64),
  .bin .or (.r 6) (.c 1#64)], .r 7⟩

/-- `ll_divmod_chkv`, `%` by a literal that is not 0 -/
def seqRemLit : Seq := ⟨[
  .bin .ashr (.r 0) (.c 1#64),
  .bin .ashr (.r 1) (.c 1#64),
  .bin .srem (.r 2) (.r 3),
  .bin .shl (.r 4) (.c 1#64),
  .bin .or (.r 5) (.c 1#64)], .r 6⟩

/-- `ll_ltb_inc`: `x + 1` where `x < b` is known. No overflow test. -/
def seqInc : Seq := ⟨[.bin .add (.r 0) (.c 2#64)], .r 2⟩

/-- `ll_cmp` then `ll_b_i1` -/
def seqCmp (p : Pred) : Seq := ⟨[.icmp p (.r 0) (.r 1), .sel 2 6#64 2#64], .r 3⟩

/-! ### What the operators mean -/

/-- the result of an operator that gives an integer: the exact number, or an overflow. -/
def chk (o : Op) (n : Int) : Res Int := if Fits n then .val n else .trap (.ovf o)

/-- `/` rounds toward zero and `%` has the sign of the dividend (docs/trust/typed-core.md). -/
def arith (o : Op) (a b : Int) : Res Int :=
  match o with
  | .add => chk .add (a + b)
  | .sub => chk .sub (a - b)
  | .mul => chk .mul (a * b)
  | .div => if b = 0 then .trap (.div0 .div) else chk .div (a.tdiv b)
  | .rem => if b = 0 then .trap (.div0 .rem) else .val (a.tmod b)
  | _ => .stuck

def Res.map {α β : Type} (f : α → β) (r : Res α) : Res β := r.bind (fun a => .val (f a))

/-! ### Facts about words -/

theorem bmod64 (n : Int) (h : -9223372036854775808 ≤ n) (h' : n ≤ 9223372036854775807) :
    n.bmod (2 ^ 64) = n := by
  apply Int.bmod_eq_of_le <;> omega

theorem toInt_ofInt64 (n : Int) (h : -9223372036854775808 ≤ n) (h' : n ≤ 9223372036854775807) :
    (BitVec.ofInt 64 n).toInt = n := by
  rw [BitVec.toInt_ofInt, bmod64 n h h']

theorem toInt_tag {n : Int} (h : Fits n) : (tag n).toInt = 2 * n + 1 := by
  unfold Fits at h; unfold tag; apply toInt_ofInt64 <;> omega

/-- two integers with one word are one integer. -/
theorem tag_inj {a b : Int} (ha : Fits a) (hb : Fits b) (h : tag a = tag b) : a = b := by
  have := congrArg BitVec.toInt h
  rw [toInt_tag ha, toInt_tag hb] at this; omega

theorem toInt_untag {n : Int} (h : Fits n) : ((tag n).sshiftRight 1).toInt = n := by
  rw [BitVec.toInt_sshiftRight, toInt_tag h, Int.shiftRight_eq_div_pow]; omega

theorem tag_pred (n : Int) : tag n + -1#64 = BitVec.ofInt 64 (2 * n) := by
  unfold tag; rw [BitVec.ofInt_add]
  have : BitVec.ofInt 64 1 + -1#64 = 0#64 := by decide
  rw [BitVec.add_assoc, this, BitVec.add_zero]

theorem toInt_pred {n : Int} (h : Fits n) : (tag n + -1#64).toInt = 2 * n := by
  unfold Fits at h; rw [tag_pred]; apply toInt_ofInt64 <;> omega

/-- `shl 1 ; or 1` tags an untagged word. -/
theorem retag (n : Int) : (BitVec.ofInt 64 n) <<< 1 ||| 1#64 = tag n := by
  have e : ∀ x : Word, x <<< 1 ||| 1#64 = x <<< 1 + 1#64 := by
    intro x
    rw [BitVec.add_eq_or_of_and_eq_zero]
    apply BitVec.eq_of_getLsbD_eq
    intro i hi
    cases i <;> simp [BitVec.getLsbD_one]
  rw [e, BitVec.shiftLeft_eq_mul_twoPow, tag, BitVec.ofInt_add, BitVec.ofInt_mul, BitVec.mul_comm]
  rfl

theorem or_tag (n : Int) : BitVec.ofInt 64 (2 * n) ||| 1#64 = tag n := by
  rw [← retag, BitVec.shiftLeft_eq_mul_twoPow, BitVec.ofInt_mul, BitVec.mul_comm]; rfl

theorem of_toInt {x : Word} {n : Int} (h : x.toInt = n) : x = BitVec.ofInt 64 n := by
  rw [← h, BitVec.ofInt_toInt]

/-! ### The theorems: each sequence computes its operator -/

/-- the result of a sequence, as the word of an integer. -/
abbrev Computes (s : Seq) (a b : Int) (r : Res Int) : Prop := s.on (tag a) (tag b) = r.map tag

theorem seqAdd_correct {a b : Int} (ha : Fits a) (hb : Fits b) : Computes seqAdd a b (arith .add a b) := by
  have h1 := toInt_tag ha
  have h2 := toInt_pred hb
  have hv : tag a + (tag b + -1#64) = tag (a + b) := by
    rw [tag_pred]; unfold tag; rw [← BitVec.ofInt_add, show 2 * a + 1 + 2 * b = 2 * (a + b) + 1 by omega]
  have ho : (tag a).saddOverflow (tag b + -1#64) = decide (¬ Fits (a + b)) := by
    unfold BitVec.saddOverflow Fits at *; rw [h1, h2, ← Bool.decide_or]; apply decide_eq_decide.mpr; omega
  simp only [Computes, Seq.on, seqAdd, run, step, word, Bin.run, Ovf.run, Res.bind, List.cons_append,
    List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ, hv, ho, arith, chk, Res.map]
  by_cases hf : Fits (a + b) <;> simp [hf]

theorem seqSub_correct {a b : Int} (ha : Fits a) (hb : Fits b) : Computes seqSub a b (arith .sub a b) := by
  have h1 := toInt_tag ha
  have h2 := toInt_pred hb
  have hv : tag a - (tag b + -1#64) = tag (a - b) := by
    rw [tag_pred, BitVec.sub_eq_iff_eq_add]; unfold tag
    rw [← BitVec.ofInt_add, show 2 * (a - b) + 1 + 2 * b = 2 * a + 1 by omega]
  have ho : (tag a).ssubOverflow (tag b + -1#64) = decide (¬ Fits (a - b)) := by
    unfold BitVec.ssubOverflow Fits at *; rw [h1, h2, ← Bool.decide_or]; apply decide_eq_decide.mpr; omega
  simp only [Computes, Seq.on, seqSub, run, step, word, Bin.run, Ovf.run, Res.bind, List.cons_append,
    List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ, hv, ho, arith, chk, Res.map]
  by_cases hf : Fits (a - b) <;> simp [hf]

theorem untag_eq {n : Int} (h : Fits n) : (tag n).sshiftRight 1 = BitVec.ofInt 64 n := of_toInt (toInt_untag h)

theorem seqMul_correct {a b : Int} (ha : Fits a) (hb : Fits b) : Computes seqMul a b (arith .mul a b) := by
  have h1 := toInt_untag ha
  have h2 := toInt_pred hb
  have e : a * (2 * b) = 2 * (a * b) := by rw [Int.mul_left_comm]
  have hv : (tag a).sshiftRight 1 * (tag b + -1#64) = BitVec.ofInt 64 (2 * (a * b)) := by
    rw [tag_pred, untag_eq ha, ← BitVec.ofInt_mul, e]
  have ho : ((tag a).sshiftRight 1).smulOverflow (tag b + -1#64) = decide (¬ Fits (a * b)) := by
    unfold BitVec.smulOverflow Fits at *; rw [h1, h2, e, ← Bool.decide_or]; apply decide_eq_decide.mpr; omega
  have one : (1#64).toNat = 1 := rfl
  simp only [Computes, Seq.on, seqMul, run, step, word, Bin.run, Ovf.run, Res.bind, List.cons_append, one,
    List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ, hv, ho, arith, chk, Res.map]
  by_cases hf : Fits (a * b) <;> simp [hf, or_tag]

theorem fits_tdiv {a b : Int} (ha : Fits a) (h : ¬ (a = -4611686018427387904 ∧ b = -1)) : Fits (a.tdiv b) := by
  have h1 := Int.natAbs_tdiv_le_natAbs a b
  unfold Fits at *
  by_cases e : a = -4611686018427387904
  · by_cases e' : a.tdiv b = 4611686018427387904
    · exfalso
      have h2 := Int.natAbs_tdiv a b
      rw [e', e] at h2
      simp only [Int.natAbs_neg] at h2
      have h3 : (4611686018427387904 : Nat) = 4611686018427387904 / b.natAbs := h2
      have h4 : b.natAbs = 1 := by
        rcases Nat.lt_or_ge b.natAbs 2 with hl | hg
        · rcases Nat.eq_zero_or_pos b.natAbs with z | z
          · rw [z] at h3; simp at h3
          · omega
        · have := Nat.div_le_div_left (c := 2) (a := 4611686018427387904) hg (by decide); omega
      have h5 : b = 1 ∨ b = -1 := by omega
      rcases h5 with h5 | h5
      · rw [h5, e, Int.tdiv_one] at e'; omega
      · exact h ⟨e, h5⟩
    · omega
  · omega

theorem fits_tmod {a : Int} (b : Int) (ha : Fits a) : Fits (a.tmod b) := by
  have h : (a.tmod b).natAbs ≤ a.natAbs := by rw [Int.natAbs_tmod]; exact Nat.mod_le _ _
  rcases Int.le_total 0 a with p | n
  · have := Int.tmod_nonneg b p
    unfold Fits at *; omega
  · have := Int.tmod_nonneg b (show 0 ≤ -a by omega)
    rw [Int.neg_tmod] at this
    unfold Fits at *; omega

/-- the quotient of two untagged words, for every divisor but 0. -/
theorem sdiv_word {a b : Int} (ha : Fits a) (hb : Fits b) :
    (BitVec.ofInt 64 a).sdiv (BitVec.ofInt 64 b) = BitVec.ofInt 64 (a.tdiv b) := by
  have h1 := toInt_untag ha
  have h2 := toInt_untag hb
  rw [untag_eq ha] at h1; rw [untag_eq hb] at h2
  have h3 := Int.natAbs_tdiv_le_natAbs a b
  apply of_toInt
  rw [BitVec.toInt_sdiv, h1, h2, bmod64] <;> unfold Fits at * <;> omega

theorem srem_word {a b : Int} (ha : Fits a) (hb : Fits b) :
    (BitVec.ofInt 64 a).srem (BitVec.ofInt 64 b) = BitVec.ofInt 64 (a.tmod b) := by
  have h1 := toInt_untag ha
  have h2 := toInt_untag hb
  rw [untag_eq ha] at h1; rw [untag_eq hb] at h2
  apply of_toInt
  rw [BitVec.toInt_srem, h1, h2]

theorem word_zero {b : Int} (hb : Fits b) : (BitVec.ofInt 64 b == 0#64) = decide (b = 0) := by
  have h2 := toInt_untag hb
  rw [untag_eq hb] at h2
  by_cases h : b = 0
  · subst h; rfl
  · have : BitVec.ofInt 64 b ≠ 0#64 := by
      intro e; rw [e] at h2; exact h (by simpa using h2.symm)
    simp [h, this]

/-- the hardware's own division fault cannot happen: an untagged word is never -2^63. -/
theorem no_ub {a b : Int} (ha : Fits a) (hb : Fits b) (h : b ≠ 0) :
    ¬ ((BitVec.ofInt 64 b).toInt = 0 ∨
      ((BitVec.ofInt 64 a).toInt = -9223372036854775808 ∧ (BitVec.ofInt 64 b).toInt = -1)) := by
  have h1 := toInt_untag ha
  have h2 := toInt_untag hb
  rw [untag_eq ha] at h1; rw [untag_eq hb] at h2
  rw [h1, h2]; unfold Fits at *; omega

/-- the quotient test `icmp eq m, 2^62` finds exactly the one quotient that does not fit. -/
theorem quot_test {a b : Int} (ha : Fits a) :
    (BitVec.ofInt 64 (a.tdiv b) == 4611686018427387904#64) = decide (¬ Fits (a.tdiv b)) := by
  have h3 := Int.natAbs_tdiv_le_natAbs a b
  have h4 : (BitVec.ofInt 64 (a.tdiv b)).toInt = a.tdiv b := by
    apply toInt_ofInt64 <;> unfold Fits at ha <;> omega
  by_cases h : a.tdiv b = 4611686018427387904
  · rw [h]; decide
  · have hf : Fits (a.tdiv b) := by unfold Fits at *; omega
    have : BitVec.ofInt 64 (a.tdiv b) ≠ 4611686018427387904#64 := by
      intro e; rw [e] at h4; exact h (h4.symm.trans (by decide))
    simp [hf, this]

theorem seqDiv_correct {a b : Int} (ha : Fits a) (hb : Fits b) : Computes seqDiv a b (arith .div a b) := by
  have one : (1#64).toNat = 1 := rfl
  by_cases h : b = 0
  · subst h
    simp [Computes, Seq.on, seqDiv, run, step, word, Bin.run, Res.bind, Pred.run, untag_eq ha, untag_eq hb,
      arith, Res.map]
  · have u := no_ub ha hb h
    have z := word_zero hb
    have q := quot_test (b := b) ha
    simp only [Computes, Seq.on, seqDiv, run, step, word, Bin.run, Res.bind, Pred.run, one, untag_eq ha,
      untag_eq hb, z, h, u, List.cons_append, List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ,
      ite_false, sdiv_word ha hb, q, arith, chk, Res.map, decide_false, Bool.false_eq_true]
    by_cases hf : Fits (a.tdiv b) <;> simp [hf, retag]

theorem seqDivLit_correct {a b : Int} (ha : Fits a) (hb : Fits b) (h : b ≠ 0) (h' : b ≠ -1) :
    Computes seqDivLit a b (arith .div a b) := by
  have one : (1#64).toNat = 1 := rfl
  have u := no_ub ha hb h
  have hf : Fits (a.tdiv b) := fits_tdiv ha (fun e => h' e.2)
  simp only [Computes, Seq.on, seqDivLit, run, step, word, Bin.run, Res.bind, one, untag_eq ha, untag_eq hb, h, u,
    List.cons_append, List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ, ite_false,
    sdiv_word ha hb, arith, chk, Res.map, hf, ite_true, retag]

theorem seqDivM1_correct {a b : Int} (ha : Fits a) (hb : Fits b) (h : b ≠ 0) :
    Computes seqDivM1 a b (arith .div a b) := by
  have one : (1#64).toNat = 1 := rfl
  have u := no_ub ha hb h
  have q := quot_test (b := b) ha
  simp only [Computes, Seq.on, seqDivM1, run, step, word, Bin.run, Res.bind, Pred.run, one, untag_eq ha,
    untag_eq hb, h, u, List.cons_append, List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ,
    ite_false, sdiv_word ha hb, q, arith, chk, Res.map]
  by_cases hf : Fits (a.tdiv b) <;> simp [hf, retag]

theorem seqRem_correct {a b : Int} (ha : Fits a) (hb : Fits b) : Computes seqRem a b (arith .rem a b) := by
  have one : (1#64).toNat = 1 := rfl
  by_cases h : b = 0
  · subst h
    simp [Computes, Seq.on, seqRem, run, step, word, Bin.run, Res.bind, Pred.run, untag_eq ha, untag_eq hb,
      arith, Res.map]
  · have u := no_ub ha hb h
    have z := word_zero hb
    simp only [Computes, Seq.on, seqRem, run, step, word, Bin.run, Res.bind, Pred.run, one, untag_eq ha,
      untag_eq hb, z, h, u, List.cons_append, List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ,
      ite_false, srem_word ha hb, arith, Res.map, decide_false, Bool.false_eq_true, retag]

theorem seqRemLit_correct {a b : Int} (ha : Fits a) (hb : Fits b) (h : b ≠ 0) :
    Computes seqRemLit a b (arith .rem a b) := by
  have one : (1#64).toNat = 1 := rfl
  have u := no_ub ha hb h
  simp only [Computes, Seq.on, seqRemLit, run, step, word, Bin.run, Res.bind, one, untag_eq ha, untag_eq hb, h, u,
    List.cons_append, List.nil_append, List.getElem?_cons_zero, List.getElem?_cons_succ, ite_false,
    srem_word ha hb, arith, Res.map, retag]

/-- the overflow test may be left out when the operand is known to be below the largest integer. -/
theorem seqInc_correct {a : Int} (h : a < 4611686018427387903) (y : Word) :
    seqInc.on (tag a) y = .val (tag (a + 1)) ∧ (Fits a → arith .add a 1 = .val (a + 1)) := by
  constructor
  · have : tag a + 2#64 = tag (a + 1) := by
      unfold tag
      rw [show 2 * (a + 1) + 1 = (2 * a + 1) + 2 by omega, BitVec.ofInt_add _ 2]; rfl
    simp [Seq.on, seqInc, run, step, word, Bin.run, Res.bind, this]
  · intro ha
    have : Fits (a + 1) := by unfold Fits at *; omega
    simp [arith, chk, this]

/-! ### Comparisons -/

def cmpPred : Op → Option Pred
  | .lt => some .slt | .le => some .sle | .gt => some .sgt | .ge => some .sge | .eq => some .eq | .ne => some .ne
  | _ => none

def cmpInt (o : Op) (a b : Int) : Bool :=
  match o with
  | .lt => decide (a < b) | .le => decide (a ≤ b) | .gt => decide (b < a) | .ge => decide (b ≤ a)
  | .eq => decide (a = b) | .ne => decide (a ≠ b)
  | _ => false

/-- comparing the tagged words compares the integers. -/
theorem seqCmp_correct {o : Op} {p : Pred} (hp : cmpPred o = some p) {a b : Int} (ha : Fits a) (hb : Fits b) :
    (seqCmp p).on (tag a) (tag b) = .val (bword (cmpInt o a b)) := by
  have h1 := toInt_tag ha
  have h2 := toInt_tag hb
  have hr : p.run (tag a) (tag b) = cmpInt o a b := by
    have inj : tag a = tag b ↔ a = b := ⟨tag_inj ha hb, fun h => by rw [h]⟩
    cases o <;> simp only [cmpPred, reduceCtorEq, Option.some.injEq] at hp <;> subst hp <;>
      simp only [Pred.run, cmpInt, BitVec.slt, BitVec.sle, h1, h2]
    · apply decide_eq_decide.mpr; omega
    · apply decide_eq_decide.mpr; omega
    · apply decide_eq_decide.mpr; omega
    · apply decide_eq_decide.mpr; omega
    · by_cases h : a = b <;> simp [h, inj]
    · by_cases h : a = b <;> simp [h, inj, bne]
  simp only [Seq.on, seqCmp, run, step, word, Res.bind, List.cons_append, List.nil_append,
    List.getElem?_cons_zero, List.getElem?_cons_succ, hr, bword]

end Artex

#print axioms Artex.seqAdd_correct
#print axioms Artex.seqSub_correct
#print axioms Artex.seqMul_correct
#print axioms Artex.seqDiv_correct
#print axioms Artex.seqDivLit_correct
#print axioms Artex.seqDivM1_correct
#print axioms Artex.seqRem_correct
#print axioms Artex.seqRemLit_correct
#print axioms Artex.seqInc_correct
#print axioms Artex.seqCmp_correct
