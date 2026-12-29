import Fixnum
/-
A small core of Artex, its meaning, a checker, a compile step to words, and the proof that the step keeps the
meaning. Lean 4 core only. Check with:  compiler/proofs/core/check.sh      (made with Lean 4.37.1)

The core: integers of 63 bits, Bools, `let`, `if`, and calls of top-level functions, recursion included.
`a && b` is `if a { b } else { false }`, `a || b` is `if a { true } else { b }`, `!a` is `if a { false } else
{ true }` and `-a` is `0 - a`, as in llvm.ax. No closures, no heap, no effects, no floats, no Dyn.

`eval` is the meaning: an interpreter with a clock (a functional big-step semantics). `timeout` at every clock
is a program that does not end. `compile` follows `emit_ll` for these forms, with its choices: a literal
divisor drops tests (`ll_divlit`), and `x + 1` under a live `x < b` drops the overflow test (`ll_ltb_inc`).
Names are numbers here (de Bruijn): 0 is the innermost. So a name cannot be captured, and the proof says
nothing about how llvm.ax finds the slot of a name.

WHAT IT IS NOT: a proof about llvm.ax itself. `compile` is a second text of the same rules; check.sh compares the
instruction runs with the emitted text and the results with the three tiers. One known difference in shape: for
`if a < b` llvm.ax branches on the comparison itself, and here the Bool word is made first and compared with 6.
Below the target there are still LLVM or own.ax, the assembler, the runtime and the machine.
-/
namespace Artex

inductive Ty | int | bool
  deriving Repr, DecidableEq

inductive Val | int (n : Int) | bool (b : Bool)
  deriving Repr, DecidableEq

inductive Expr
  | lit (n : Int)
  | blit (b : Bool)
  | var (i : Nat)
  | bin (o : Op) (a b : Expr)
  | letE (a b : Expr)
  | ite (c t e : Expr)
  | call (f : Nat) (args : List Expr)

structure Fn where
  params : List Ty
  ret : Ty
  body : Expr

abbrev Prog := List Fn

/-! ### Meaning -/

def isCmp : Op → Bool
  | .lt | .le | .gt | .ge | .eq | .ne => true
  | _ => false

def prim (o : Op) : Val → Val → Res Val
  | .int a, .int b => if isCmp o then .val (.bool (cmpInt o a b)) else (arith o a b).map .int
  | .bool a, .bool b => match o with
    | .eq => .val (.bool (a == b))
    | .ne => .val (.bool (a != b))
    | _ => .stuck
  | _, _ => .stuck

/-- the arguments of a call, from left to right. -/
def evalArgs {α β : Type} (ev : α → Res β) : List α → Res (List β)
  | [] => .val []
  | a :: as => (ev a).bind fun v => (evalArgs ev as).bind fun vs => .val (v :: vs)

def eval (P : Prog) : Nat → List Val → Expr → Res Val
  | 0, _, _ => .timeout
  | k + 1, env, e => match e with
    | .lit n => if Fits n then .val (.int n) else .stuck
    | .blit b => .val (.bool b)
    | .var i => match env[i]? with | some v => .val v | none => .stuck
    | .bin o a b => (eval P k env a).bind fun x => (eval P k env b).bind fun y => prim o x y
    | .letE a b => (eval P k env a).bind fun x => eval P k (x :: env) b
    | .ite c t e => (eval P k env c).bind fun v => match v with
      | .bool true => eval P k env t
      | .bool false => eval P k env e
      | .int _ => .stuck
    | .call f args => match P[f]? with
      | some d => (evalArgs (eval P k env) args).bind fun vs => eval P k vs d.body
      | none => .stuck

/-! ### The checker -/

def opTy (o : Op) : Ty → Ty → Option Ty
  | .int, .int => some (if isCmp o then .bool else .int)
  | .bool, .bool => match o with | .eq | .ne => some .bool | _ => none
  | _, _ => none

mutual
def infer (P : Prog) (Γ : List Ty) : Expr → Option Ty
  | .lit n => if Fits n then some .int else none
  | .blit _ => some .bool
  | .var i => Γ[i]?
  | .bin o a b => match infer P Γ a, infer P Γ b with
    | some s, some t => opTy o s t
    | _, _ => none
  | .letE a b => match infer P Γ a with | some s => infer P (s :: Γ) b | none => none
  | .ite c t e => match infer P Γ c, infer P Γ t, infer P Γ e with
    | some .bool, some s, some s' => if s = s' then some s else none
    | _, _, _ => none
  | .call f args => match P[f]? with
    | some d => if inferArgs P Γ args = some d.params then some d.ret else none
    | none => none
def inferArgs (P : Prog) (Γ : List Ty) : List Expr → Option (List Ty)
  | [] => some []
  | a :: as => match infer P Γ a, inferArgs P Γ as with
    | some t, some ts => some (t :: ts)
    | _, _ => none
end

def checkFn (P : Prog) (d : Fn) : Bool := infer P d.params d.body = some d.ret
def checkProg (P : Prog) : Bool := P.all (checkFn P)

/-! ### The target: words, slots and the emitted sequences -/

inductive Low
  | imm (x : Word)
  | slot (i : Nat)                    -- load i64, i64* %x.a
  | op (s : Seq) (a b : Low)          -- a, then b, then the sequence
  | letS (a b : Low)                  -- store into a fresh slot
  | br (c t e : Low)                  -- icmp eq c, 6 ; br
  | call (f : Nat) (args : List Low)

def lowEval (P : List Low) : Nat → List Word → Low → Res Word
  | 0, _, _ => .timeout
  | k + 1, env, e => match e with
    | .imm x => .val x
    | .slot i => match env[i]? with | some x => .val x | none => .stuck
    | .op s a b => (lowEval P k env a).bind fun x => (lowEval P k env b).bind fun y => s.on x y
    | .letS a b => (lowEval P k env a).bind fun x => lowEval P k (x :: env) b
    | .br c t e => (lowEval P k env c).bind fun x => if x == 6#64 then lowEval P k env t else lowEval P k env e
    | .call f args => match P[f]? with
      | some d => (evalArgs (lowEval P k env) args).bind fun vs => lowEval P k vs d
      | none => .stuck

/-! ### The compile step -/

/-- `x + 1` or `1 + x` for an `x` that is known to be below something. -/
def incVar (F : List Nat) : Expr → Expr → Option Nat
  | .var x, .lit n => if n = 1 ∧ x ∈ F then some x else none
  | .lit n, .var x => if n = 1 ∧ x ∈ F then some x else none
  | _, _ => none

/-- the sequence for `a o b`; `b` is looked at only when it is a literal divisor. -/
def seqOf (o : Op) (b : Expr) : Seq :=
  match o with
  | .add => seqAdd
  | .sub => seqSub
  | .mul => seqMul
  | .div => match b with
    | .lit n => if n = 0 then seqDiv else if n = -1 then seqDivM1 else seqDivLit
    | _ => seqDiv
  | .rem => match b with
    | .lit n => if n = 0 then seqRem else seqRemLit
    | _ => seqRem
  | .lt => seqCmp .slt | .le => seqCmp .sle | .gt => seqCmp .sgt | .ge => seqCmp .sge
  | .eq => seqCmp .eq | .ne => seqCmp .ne

/-- the variable that `if c` proves to be below something: `c` is `x < b`. -/
def below : Expr → List Nat
  | .bin .lt (.var x) _ => [x]
  | _ => []

mutual
/-- `F` holds the variables known to be below some integer (`$ltb` in llvm.ax). -/
def compile (F : List Nat) : Expr → Low
  | .lit n => .imm (tag n)
  | .blit b => .imm (bword b)
  | .var i => .slot i
  | .bin o a b => match (if o = .add then incVar F a b else none) with
    | some x => .op seqInc (.slot x) (.imm 2#64)
    | none => .op (seqOf o b) (compile F a) (compile F b)
  | .letE a b => .letS (compile F a) (compile (F.map (· + 1)) b)
  | .ite c t e => .br (compile F c) (compile (below c ++ F) t) (compile F e)
  | .call f args => .call f (compileArgs F args)
def compileArgs (F : List Nat) : List Expr → List Low
  | [] => []
  | a :: as => compile F a :: compileArgs F as
end

def compileProg (P : Prog) : List Low := P.map fun d => compile [] d.body

/-! ### The proof -/

def enc : Val → Word
  | .int n => tag n
  | .bool b => bword b

def Val.Ok : Val → Prop
  | .int n => Fits n
  | .bool _ => True

def EnvOk (env : List Val) : Prop := ∀ v ∈ env, v.Ok

/-- every variable of `F` holds an integer below the largest one. -/
def Known (F : List Nat) (env : List Val) : Prop :=
  ∀ x ∈ F, ∃ n, env[x]? = some (.int n) ∧ Fits n ∧ n < 4611686018427387903

/-- the word result `w` is the word of the result `r`, and `r` is a legal value. -/
def Same (r : Res Val) (w : Res Word) : Prop := w = r.map enc ∧ ∀ v, r = .val v → v.Ok

theorem arith_fits {o : Op} {a b n : Int} (ha : Fits a) (h : arith o a b = .val n) : Fits n := by
  cases o <;> simp only [arith, chk] at h <;> (repeat' split at h) <;>
    simp_all only [Res.val.injEq, reduceCtorEq] <;> subst h <;> first | assumption | exact fits_tmod b ha

theorem bword_inj {a b : Bool} : bword a = bword b ↔ a = b := by cases a <;> cases b <;> decide

theorem map_map_enc (r : Res Int) : (r.map Val.int).map enc = r.map tag := by cases r <;> rfl

/-- each operator: the chosen sequence on the words gives the word of the result. -/
theorem prim_sim (o : Op) (b : Expr) (x y : Val) (hx : x.Ok) (hy : y.Ok)
    (hb : ∀ n, b = .lit n → y = .int n) (hs : prim o x y ≠ .stuck) :
    Same (prim o x y) ((seqOf o b).on (enc x) (enc y)) := by
  match x, y with
  | .int m, .int n =>
    have hx : Fits m := hx
    have hy : Fits n := hy
    have ar : ∀ s : Seq, isCmp o = false → Computes s m n (arith o m n) →
        Same (prim o (.int m) (.int n)) (s.on (enc (.int m)) (enc (.int n))) := by
      intro s hc h
      have e : prim o (.int m) (.int n) = (arith o m n).map .int := by simp [prim, hc]
      rw [e]
      refine ⟨by rw [map_map_enc]; exact h, ?_⟩
      intro v hv
      cases hr : arith o m n with
      | val k => rw [hr] at hv; cases hv; exact arith_fits hx hr
      | _ => rw [hr] at hv; cases hv
    have cm : ∀ p, cmpPred o = some p → isCmp o = true →
        Same (prim o (.int m) (.int n)) ((seqCmp p).on (enc (.int m)) (enc (.int n))) := by
      intro p hp hc
      have e : prim o (.int m) (.int n) = .val (.bool (cmpInt o m n)) := by simp [prim, hc]
      rw [e]
      exact ⟨seqCmp_correct hp hx hy, fun v hv => by cases hv; trivial⟩
    cases o with
    | add => exact ar _ rfl (seqAdd_correct hx hy)
    | sub => exact ar _ rfl (seqSub_correct hx hy)
    | mul => exact ar _ rfl (seqMul_correct hx hy)
    | div =>
      simp only [seqOf]
      split
      · rename_i k
        have : n = k := by have := hb k rfl; cases this; rfl
        subst this
        split
        · exact ar _ rfl (seqDiv_correct hx hy)
        · rename_i h0
          split
          · exact ar _ rfl (seqDivM1_correct hx hy h0)
          · rename_i h1; exact ar _ rfl (seqDivLit_correct hx hy h0 h1)
      · exact ar _ rfl (seqDiv_correct hx hy)
    | rem =>
      simp only [seqOf]
      split
      · rename_i k
        have : n = k := by have := hb k rfl; cases this; rfl
        subst this
        split
        · exact ar _ rfl (seqRem_correct hx hy)
        · rename_i h0; exact ar _ rfl (seqRemLit_correct hx hy h0)
      · exact ar _ rfl (seqRem_correct hx hy)
    | lt => exact cm _ rfl rfl
    | le => exact cm _ rfl rfl
    | gt => exact cm _ rfl rfl
    | ge => exact cm _ rfl rfl
    | eq => exact cm _ rfl rfl
    | ne => exact cm _ rfl rfl
  | .bool m, .bool n =>
    cases o <;> simp only [prim, ne_eq, not_true_eq_false] at hs <;>
      refine ⟨?_, fun v hv => by cases hv; trivial⟩ <;> simp only [seqOf] <;> cases m <;> cases n <;> decide
  | .int _, .bool _ => exact absurd rfl hs
  | .bool _, .int _ => exact absurd rfl hs

theorem known_map {F : List Nat} {env : List Val} (v : Val) (h : Known F env) : Known (F.map (· + 1)) (v :: env) := by
  intro x hx
  obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hx
  simpa using h y hy

theorem known_nil (env : List Val) : Known [] env := fun _ h => by cases h

theorem Res.ne_stuck_bind {α β : Type} {r : Res α} {f : α → Res β} (h : r.bind f ≠ .stuck) : r ≠ .stuck := by
  intro e; rw [e] at h; exact h rfl

theorem prim_ok {o : Op} {x y v : Val} (hx : x.Ok) (h : prim o x y = .val v) : v.Ok := by
  match x, y with
  | .int m, .int n =>
    simp only [prim] at h
    split at h
    · cases h; trivial
    · cases hr : arith o m n with
      | val k => rw [hr] at h; cases h; exact arith_fits hx hr
      | _ => rw [hr] at h; cases h
  | .bool _, .bool _ => cases o <;> cases h <;> trivial
  | .int _, .bool _ => cases h
  | .bool _, .int _ => cases h

theorem Res.bind_val {α β : Type} {r : Res α} {f : α → Res β} {b : β} (h : r.bind f = .val b) :
    ∃ a, r = .val a ∧ f a = .val b := by
  cases r with
  | val a => exact ⟨a, rfl, h⟩
  | _ => cases h

/-- every integer the core computes fits. -/
theorem evalOk (P : Prog) : ∀ k env e v, EnvOk env → eval P k env e = .val v → v.Ok := by
  intro k
  induction k with
  | zero => intro _ _ _ _ h; cases h
  | succ k ih =>
    intro env e v he h
    have hargs : ∀ args vs, evalArgs (eval P k env) args = .val vs → EnvOk vs := by
      intro args
      induction args with
      | nil => intro vs h; cases h; exact fun _ h => by cases h
      | cons a as iha =>
        intro vs h
        obtain ⟨x, h1, h2⟩ := Res.bind_val h
        obtain ⟨xs, h3, h4⟩ := Res.bind_val h2
        cases h4
        intro u hu
        cases hu with
        | head => exact ih env a _ he h1
        | tail _ hu => exact iha xs h3 u hu
    cases e with
    | lit n =>
      simp only [eval] at h
      split at h
      · cases h; assumption
      · cases h
    | blit b => cases h; trivial
    | var i =>
      simp only [eval] at h
      split at h
      · rename_i w hw; cases h; exact he _ (List.mem_of_getElem? hw)
      · cases h
    | bin o a b =>
      obtain ⟨x, h1, h2⟩ := Res.bind_val h
      obtain ⟨y, _, h4⟩ := Res.bind_val h2
      exact prim_ok (ih env a x he h1) h4
    | letE a b =>
      obtain ⟨x, h1, h2⟩ := Res.bind_val h
      refine ih (x :: env) b v ?_ h2
      intro u hu
      cases hu with
      | head => exact ih env a x he h1
      | tail _ hu => exact he u hu
    | ite c t e =>
      obtain ⟨x, _, h2⟩ := Res.bind_val h
      match x with
      | .bool true => exact ih env t v he h2
      | .bool false => exact ih env e v he h2
      | .int _ => cases h2
    | call f args =>
      simp only [eval] at h
      split at h
      · obtain ⟨vs, h1, h2⟩ := Res.bind_val h
        exact ih vs _ v (hargs args vs h1) h2
      · cases h

/-- a true `x < b` puts `x` below the largest integer. -/
theorem known_below {P : Prog} {k : Nat} {env : List Val} (c : Expr)
    (h : eval P k env c = .val (.bool true)) (hv : ∀ j < k, ∀ e v, eval P j env e = .val v → v.Ok) :
    Known (below c) env := by
  match c with
  | .bin .lt (.var x) b =>
    intro y hy
    have hy : y = x := by simpa [below] using hy
    subst hy
    cases k with
    | zero => cases h
    | succ k =>
      obtain ⟨v, h1, h2⟩ := Res.bind_val h
      obtain ⟨w, h3, h4⟩ := Res.bind_val h2
      have hwo := hv k (by omega) _ _ h3
      have hvo := hv k (by omega) _ _ h1
      have hx : env[y]? = some v := by
        cases k with
        | zero => cases h1
        | succ k =>
          simp only [eval] at h1
          split at h1
          · rename_i u hu; cases h1; exact hu
          · cases h1
      match v, w with
      | .int m, .int n =>
        refine ⟨m, hx, hvo, ?_⟩
        have : m < n := by simpa [prim, isCmp, cmpInt] using h4
        have h1 : Fits m := hvo
        have h2 : Fits n := hwo
        unfold Fits at h1 h2; omega
      | .bool _, .bool _ => cases h4
      | .int _, .bool _ => cases h4
      | .bool _, .int _ => cases h4
  | .lit _ | .blit _ | .var _ | .letE _ _ | .ite _ _ _ | .call _ _ => exact known_nil env
  | .bin .lt (.lit _) _ | .bin .lt (.blit _) _ | .bin .lt (.bin _ _ _) _ | .bin .lt (.letE _ _) _
  | .bin .lt (.ite _ _ _) _ | .bin .lt (.call _ _) _ => exact known_nil env
  | .bin .add _ _ | .bin .sub _ _ | .bin .mul _ _ | .bin .div _ _ | .bin .rem _ _ | .bin .le _ _
  | .bin .gt _ _ | .bin .ge _ _ | .bin .eq _ _ | .bin .ne _ _ => exact known_nil env

theorem incVar_some {F : List Nat} {a b : Expr} {x : Nat} (h : incVar F a b = some x) :
    x ∈ F ∧ ((a = .var x ∧ b = .lit 1) ∨ (a = .lit 1 ∧ b = .var x)) := by
  unfold incVar at h
  split at h <;> simp at h <;> obtain ⟨⟨h1, h2⟩, h3⟩ := h <;> subst h1 <;> subst h3 <;> simp [h2]

/-- THE STEP KEEPS THE MEANING, at every clock, for every expression that does not get stuck. -/
theorem sim (P : Prog) : ∀ k env F e, EnvOk env → Known F env → eval P k env e ≠ .stuck →
    Same (eval P k env e) (lowEval (compileProg P) k (env.map enc) (compile F e)) := by
  intro k
  induction k with
  | zero => intro env F e _ _ _; exact ⟨rfl, fun v hv => by cases hv⟩
  | succ k ih =>
    intro env F e he hF hs
    have hargs : ∀ args, evalArgs (eval P k env) args ≠ .stuck →
        evalArgs (lowEval (compileProg P) k (env.map enc)) (compileArgs F args)
          = (evalArgs (eval P k env) args).map (List.map enc)
        ∧ ∀ vs, evalArgs (eval P k env) args = .val vs → EnvOk vs := by
      intro args
      induction args with
      | nil => intro _; exact ⟨rfl, fun vs h => by cases h; exact fun _ h => by cases h⟩
      | cons a as iha =>
        intro h
        simp only [evalArgs] at h
        obtain ⟨h1, h2⟩ := ih env F a he hF (Res.ne_stuck_bind h)
        simp only [evalArgs, compileArgs, h1]
        cases hr : eval P k env a with
        | val v =>
          rw [hr] at h
          simp only [Res.bind] at h
          obtain ⟨h3, h4⟩ := iha (Res.ne_stuck_bind h)
          simp only [Res.map, Res.bind, h3]
          cases hq : evalArgs (eval P k env) as with
          | val vs =>
            refine ⟨rfl, fun ws hw => ?_⟩
            simp only [Res.val.injEq] at hw; subst hw
            intro u hu
            cases hu with
            | head => exact h2 v hr
            | tail _ hu => exact h4 vs hq u hu
          | _ => exact ⟨rfl, fun _ hw => by cases hw⟩
        | _ => exact ⟨rfl, fun _ hw => by cases hw⟩
    cases e with
    | lit n =>
      by_cases h : Fits n
      · simp only [eval, h, ite_true, compile, lowEval]
        exact ⟨rfl, fun v hv => by cases hv; exact h⟩
      · exact absurd (by simp [eval, h]) hs
    | blit b => exact ⟨rfl, fun v hv => by cases hv; trivial⟩
    | var i =>
      simp only [eval, compile, lowEval, List.getElem?_map] at *
      cases h : env[i]? with
      | none => rw [h] at hs; exact absurd rfl hs
      | some v => exact ⟨rfl, fun u hu => by cases hu; exact he v (List.mem_of_getElem? h)⟩
    | bin o a b =>
      simp only [compile]
      split
      · rename_i x hx
        have ho : o = .add := by
          by_cases h : o = .add
          · exact h
          · simp [h] at hx
        subst ho
        rw [ite_eq_left rfl] at hx
        obtain ⟨hm, hab⟩ := incVar_some hx
        obtain ⟨n, h1, h2, h3⟩ := hF x hm
        have one : Fits 1 := by decide
        have hi := seqInc_correct h3 2#64
        cases k with
        | zero => rcases hab with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> exact ⟨rfl, fun v hv => by cases hv⟩
        | succ k =>
          have e1 : eval P (k + 2) env (.bin .add a b) = .val (.int (n + 1)) := by
            rcases hab with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
            · simp [eval, h1, one, Res.bind, prim, isCmp, hi.2 h2, Res.map]
            · simp [eval, h1, one, Res.bind, prim, isCmp, Res.map,
                show arith .add 1 n = .val (n + 1) by rw [← hi.2 h2]; simp [arith, Int.add_comm]]
          rw [e1]
          refine ⟨?_, fun v hv => ?_⟩
          · simp [lowEval, List.getElem?_map, h1, Res.bind, enc, hi.1, Res.map]
          · cases hv; exact arith_fits h2 (hi.2 h2)
      · simp only [eval] at hs
        simp only [eval, lowEval]
        obtain ⟨h1, h2⟩ := ih env F a he hF (Res.ne_stuck_bind hs)
        rw [h1]
        cases ha : eval P k env a with
        | val x =>
          rw [ha] at hs
          simp only [Res.bind] at hs
          obtain ⟨h3, h4⟩ := ih env F b he hF (Res.ne_stuck_bind hs)
          simp only [Res.map, Res.bind, h3]
          cases hb : eval P k env b with
          | val y =>
            rw [hb] at hs
            simp only
            refine prim_sim o b x y (h2 x ha) (h4 y hb) ?_ hs
            intro n hn
            subst hn
            cases k with
            | zero => simp [eval] at hb
            | succ k => simp only [eval] at hb; split at hb <;> simp_all
          | _ => exact ⟨rfl, fun _ hw => by cases hw⟩
        | _ => exact ⟨rfl, fun _ hw => by cases hw⟩
    | letE a b =>
      simp only [eval] at hs
      simp only [eval, compile, lowEval]
      obtain ⟨h1, h2⟩ := ih env F a he hF (Res.ne_stuck_bind hs)
      rw [h1]
      cases ha : eval P k env a with
      | val x =>
        rw [ha] at hs
        refine ih (x :: env) (F.map (· + 1)) b ?_ (known_map x hF) hs
        intro v hv
        cases hv with
        | head => exact h2 x ha
        | tail _ hv => exact he v hv
      | _ => exact ⟨rfl, fun _ hw => by cases hw⟩
    | ite c t e =>
      simp only [eval] at hs
      simp only [eval, compile, lowEval]
      obtain ⟨h1, h2⟩ := ih env F c he hF (Res.ne_stuck_bind hs)
      rw [h1]
      cases hc : eval P k env c with
      | val v =>
        rw [hc] at hs
        match v with
        | .int _ => exact absurd rfl hs
        | .bool false => exact ih env F e he hF hs
        | .bool true =>
          refine ih env (below c ++ F) t he ?_ hs
          intro x hx
          rcases List.mem_append.mp hx with hx | hx
          · exact known_below c hc (fun j hj e' v' h' => evalOk P j env e' v' he h') x hx
          · exact hF x hx
      | _ => exact ⟨rfl, fun _ hw => by cases hw⟩
    | call f args =>
      simp only [eval] at hs
      simp only [eval, compile, lowEval, compileProg, List.getElem?_map]
      cases hf : P[f]? with
      | none => rw [hf] at hs; exact absurd rfl hs
      | some d =>
        rw [hf] at hs
        simp only at hs
        obtain ⟨h1, h2⟩ := hargs args (Res.ne_stuck_bind hs)
        simp only [Option.map_some]
        rw [show (P.map fun d => compile [] d.body) = compileProg P from rfl, h1]
        cases ha : evalArgs (eval P k env) args with
        | val vs =>
          rw [ha] at hs
          exact ih vs [] d.body (h2 vs ha) (known_nil vs) hs
        | _ => exact ⟨rfl, fun _ hw => by cases hw⟩

/-! ### The checker is sound -/

def Val.ty : Val → Ty
  | .int _ => .int
  | .bool _ => .bool

/-- a result of type `t`: not stuck, and a value has the type. -/
def Good (r : Res Val) (t : Ty) : Prop := r ≠ .stuck ∧ ∀ v, r = .val v → v.ty = t

theorem prim_good {o : Op} {x y : Val} {t : Ty} (h : opTy o x.ty y.ty = some t) : Good (prim o x y) t := by
  match x, y with
  | .int m, .int n =>
    simp only [Val.ty, opTy, Option.some.injEq] at h
    simp only [prim]
    split
    · rename_i hc; rw [hc] at h; subst h
      exact ⟨fun h => (by cases h), fun v hv => by cases hv; rfl⟩
    · rename_i hc; simp only [hc, Bool.false_eq_true, ite_false] at h; subst h
      have : arith o m n ≠ .stuck := by
        cases o <;> simp only [isCmp, not_true_eq_false] at hc <;> simp only [arith, chk] <;>
          (repeat' split) <;> intro h <;> cases h
      cases hr : arith o m n with
      | stuck => exact absurd hr this
      | val k => exact ⟨fun h => (by cases h), fun v hv => by cases hv; rfl⟩
      | _ => exact ⟨fun h => (by cases h), fun v hv => by cases hv⟩
  | .bool _, .bool _ =>
    cases o <;> simp only [Val.ty, opTy, reduceCtorEq, Option.some.injEq] at h <;> subst h <;>
      exact ⟨fun h => (by cases h), fun v hv => by cases hv; rfl⟩
  | .int _, .bool _ => cases h
  | .bool _, .int _ => cases h

theorem Good.bind {r : Res Val} {s t : Ty} {f : Val → Res Val} (h : Good r s)
    (hf : ∀ v, v.ty = s → Good (f v) t) : Good (r.bind f) t := by
  cases r with
  | val v => exact hf v (h.2 v rfl)
  | stuck => exact absurd rfl h.1
  | _ => exact ⟨fun h => (by cases h), fun v hv => by cases hv⟩

/-- A CHECKED PROGRAM NEVER GETS STUCK, and its value has the declared type. -/
theorem infer_sound (P : Prog) (hP : checkProg P = true) :
    ∀ k env e t, infer P (env.map Val.ty) e = some t → Good (eval P k env e) t := by
  intro k
  induction k with
  | zero => intro _ _ _ _; exact ⟨fun h => (by cases h), fun v hv => by cases hv⟩
  | succ k ih =>
    intro env e t h
    have hargs : ∀ args ts, inferArgs P (env.map Val.ty) args = some ts →
        evalArgs (eval P k env) args ≠ .stuck ∧
        ∀ vs, evalArgs (eval P k env) args = .val vs → vs.map Val.ty = ts := by
      intro args
      induction args with
      | nil =>
        intro ts h
        simp only [inferArgs, Option.some.injEq] at h; subst h
        exact ⟨fun h => (by cases h), fun vs h => by cases h; rfl⟩
      | cons a as iha =>
        intro ts h
        simp only [inferArgs] at h
        split at h
        · rename_i s ss h1 h2
          cases h
          have g := ih env a s h1
          obtain ⟨g1, g2⟩ := iha ss h2
          simp only [evalArgs]
          cases hr : eval P k env a with
          | stuck => exact absurd hr g.1
          | val v =>
            simp only [Res.bind]
            cases hq : evalArgs (eval P k env) as with
            | stuck => exact absurd hq g1
            | val vs =>
              refine ⟨fun h => (by cases h), fun ws hw => ?_⟩
              cases hw
              simp only [List.map_cons, g.2 v hr, g2 vs hq]
            | _ => exact ⟨fun h => (by cases h), fun _ h => by cases h⟩
          | _ => exact ⟨fun h => (by cases h), fun _ h => by cases h⟩
        · cases h
    cases e with
    | lit n =>
      simp only [infer] at h
      split at h
      · rename_i hn
        cases h; simp only [eval, hn, ite_true]
        exact ⟨fun h => (by cases h), fun v hv => by cases hv; rfl⟩
      · cases h
    | blit b => simp only [infer] at h; cases h; exact ⟨fun h => (by cases h), fun v hv => by cases hv; rfl⟩
    | var i =>
      simp only [infer, List.getElem?_map] at h
      simp only [eval]
      cases hv : env[i]? with
      | none => rw [hv] at h; cases h
      | some v => rw [hv] at h; cases h; exact ⟨fun h => (by cases h), fun v hv => by cases hv; rfl⟩
    | bin o a b =>
      simp only [infer] at h
      split at h
      · rename_i s s' h1 h2
        refine (ih env a s h1).bind fun x hx => (ih env b s' h2).bind fun y hy => ?_
        exact prim_good (by rw [hx, hy]; exact h)
      · cases h
    | letE a b =>
      simp only [infer] at h
      split at h
      · rename_i s h1
        refine (ih env a s h1).bind fun x hx => ih (x :: env) b t ?_
        rw [List.map_cons, hx]; exact h
      · cases h
    | ite c t' e' =>
      simp only [infer] at h
      split at h
      · rename_i s s' h1 h2 h3
        split at h
        · rename_i hs; subst hs; cases h
          refine (ih env c .bool h1).bind fun x hx => ?_
          match x with
          | .bool true => exact ih env t' _ h2
          | .bool false => exact ih env e' _ h3
          | .int _ => cases hx
        · cases h
      · cases h
    | call f args =>
      simp only [infer] at h
      simp only [eval]
      cases hf : P[f]? with
      | none => rw [hf] at h; cases h
      | some d =>
        rw [hf] at h
        simp only at h
        split at h
        · rename_i ha
          cases h
          obtain ⟨g1, g2⟩ := hargs args _ ha
          simp only
          have hd : infer P d.params d.body = some d.ret := by
            have := List.all_eq_true.mp hP d (List.mem_of_getElem? hf)
            exact of_decide_eq_true this
          cases hr : evalArgs (eval P k env) args with
          | stuck => exact absurd hr g1
          | val vs => exact ih vs d.body d.ret (by rw [g2 vs hr]; exact hd)
          | _ => exact ⟨fun h => (by cases h), fun _ h => by cases h⟩
        · cases h

/-! ### Together -/

/-- For every checked program, every checked expression without free names, and every clock: the words give
exactly the word of the value, or the same trap, or both are still running. Nothing gets stuck, so no
undefined instruction is reached. -/
theorem compile_correct (P : Prog) (e : Expr) (t : Ty) (hP : checkProg P = true) (he : infer P [] e = some t)
    (k : Nat) :
    lowEval (compileProg P) k [] (compile [] e) = (eval P k [] e).map enc
    ∧ lowEval (compileProg P) k [] (compile [] e) ≠ .stuck := by
  have g := infer_sound P hP k [] e t he
  obtain ⟨h1, _⟩ := sim P k [] [] e (fun _ h => by cases h) (known_nil []) g.1
  refine ⟨h1, ?_⟩
  rw [show ([] : List Word) = ([] : List Val).map enc from rfl, h1]
  intro h
  cases hr : eval P k [] e with
  | stuck => exact g.1 hr
  | _ => rw [hr] at h; cases h

end Artex

#print axioms Artex.compile_correct
