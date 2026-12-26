/-
POWER (ADR-0194, `az_pow_try` and `az_pow_go` in compiler/selfhost/algebra.ax): N steps of a loop that is
linear modulo m are the N-th power of a matrix, by repeated squaring. Lean 4 core, no imports.

A state has three parts, and every variable of the loop must be in one of them:
  `red`   ends each step reduced modulo m      (the states the matrix computes)
  `cur`   goes up or down by the constant k    (the cursor)
  `rest`  is the same after a step             (everything else)
`step` is one pass of the original loop; `none` is a death. `facts` below lists what the pass must check.
A state that starts at m or above and is only reduced (`s := s % m`) belongs to `red`. The pass once put it
in `rest`, where the hypothesis is false (artex-51ev); `not_rest` is that program.
-/
namespace MatrixPower

def sum : Nat → (Nat → Nat) → Nat
  | 0, _ => 0
  | k + 1, f => sum k f + f k

theorem sum_congr (r : Nat) (f g : Nat → Nat) (h : ∀ k, k < r → f k = g k) : sum r f = sum r g := by
  induction r with
  | zero => rfl
  | succ r ih => simp only [sum]; rw [ih (fun k hk => h k (by omega)), h r (by omega)]

theorem sum_add (r : Nat) (f g : Nat → Nat) : sum r (fun k => f k + g k) = sum r f + sum r g := by
  induction r with
  | zero => rfl
  | succ r ih => simp only [sum]; rw [ih]; omega

theorem sum_zero (r : Nat) : sum r (fun _ => 0) = 0 := by
  induction r with
  | zero => rfl
  | succ r ih => simp only [sum]; rw [ih]

theorem sum_left (r c : Nat) (f : Nat → Nat) : sum r (fun k => c * f k) = c * sum r f := by
  induction r with
  | zero => rfl
  | succ r ih => simp only [sum]; rw [ih, Nat.mul_add]

theorem sum_right (r c : Nat) (f : Nat → Nat) : sum r (fun k => f k * c) = sum r f * c := by
  induction r with
  | zero => simp [sum]
  | succ r ih => simp only [sum]; rw [ih, Nat.add_mul]

theorem sum_swap (r q : Nat) (f : Nat → Nat → Nat) :
    sum r (fun i => sum q (fun j => f i j)) = sum q (fun j => sum r (fun i => f i j)) := by
  induction r with
  | zero => simp only [sum]; rw [sum_zero]
  | succ r ih => simp only [sum]; rw [ih, sum_add]

/-- terms may be replaced by terms with the same remainder. -/
theorem sum_mod (r m : Nat) (f g : Nat → Nat) (h : ∀ k, k < r → f k % m = g k % m) :
    sum r f % m = sum r g % m := by
  induction r with
  | zero => rfl
  | succ r ih =>
    simp only [sum]
    rw [Nat.add_mod, ih (fun k hk => h k (by omega)), h r (by omega), ← Nat.add_mod]

/-- the emitted code for M*v and M*M (`az_mv`, `az_mm`): every product reduced, then the sum. -/
def mv (r m : Nat) (M : Nat → Nat → Nat) (v : Nat → Nat) : Nat → Nat :=
  fun i => sum r (fun k => M i k * v k % m) % m
def mm (r m : Nat) (M : Nat → Nat → Nat) : Nat → Nat → Nat :=
  fun i j => sum r (fun k => M i k * M k j % m) % m

theorem mv_mod (r m : Nat) (M : Nat → Nat → Nat) (v : Nat → Nat) (i : Nat) :
    mv r m M v i = sum r (fun k => M i k * v k) % m :=
  sum_mod r m _ _ (fun _ _ => Nat.mod_mod _ _)

/-- the square applied once is the matrix applied twice. -/
theorem mv_mm (r m : Nat) (M : Nat → Nat → Nat) (v : Nat → Nat) :
    mv r m (mm r m M) v = mv r m M (mv r m M v) := by
  funext i
  rw [mv_mod, mv_mod]
  have a : sum r (fun j => mm r m M i j * v j) % m =
      sum r (fun j => sum r (fun k => M i k * M k j * v j)) % m := by
    apply sum_mod; intro j _
    show (sum r (fun k => M i k * M k j % m) % m * v j) % m = _
    rw [sum_right, sum_mod r m _ (fun k => M i k * M k j) (fun _ _ => Nat.mod_mod _ _),
        Nat.mod_mul_mod]
  have b : sum r (fun k => M i k * mv r m M v k) % m =
      sum r (fun k => sum r (fun j => M i k * M k j * v j)) % m := by
    apply sum_mod; intro k _
    rw [mv_mod, Nat.mul_mod_mod, ← sum_left]
    congr 1; apply sum_congr; intro j _; rw [Nat.mul_assoc]
  rw [a, b, sum_swap]

def iter {α : Type} : Nat → (α → α) → α → α
  | 0, _, a => a
  | n + 1, f, a => iter n f (f a)

theorem iter_twice {α : Type} (f : α → α) (n : Nat) (a : α) :
    iter n (fun x => f (f x)) a = iter (2 * n) f a := by
  induction n generalizing a with
  | zero => rfl
  | succ n ih => rw [show 2 * (n + 1) = 2 * n + 1 + 1 by omega]; simp only [iter]; exact ih _

/-- the emitted loop (`az_pow_helper`). `fuel` bounds its passes. -/
def pow (r m : Nat) : Nat → Nat → (Nat → Nat → Nat) → (Nat → Nat) → Nat → Nat
  | 0, _, _, v => v
  | fuel + 1, n, M, v =>
    if 0 < n then pow r m fuel (n / 2) (mm r m M) (if n % 2 = 1 then mv r m M v else v) else v

theorem pow_eq (r m fuel n : Nat) (h : n ≤ fuel) (M : Nat → Nat → Nat) (v : Nat → Nat) :
    pow r m fuel n M v = iter n (mv r m M) v := by
  induction fuel generalizing n M v with
  | zero => have : n = 0 := by omega
            subst this; rfl
  | succ fuel ih =>
    by_cases hn : 0 < n
    · rw [pow, if_pos hn, ih (n / 2) (by omega),
          show mv r m (mm r m M) = fun x => mv r m M (mv r m M x) from funext (mv_mm r m M), iter_twice]
      by_cases ho : n % 2 = 1
      · rw [if_pos ho]
        conv => rhs; rw [show n = 2 * (n / 2) + 1 by omega]
        rfl
      · rw [if_neg ho, show 2 * (n / 2) = n by omega]
    · have : n = 0 := by omega
      subst this; rfl

theorem iter_low (r m n : Nat) (M : Nat → Nat → Nat) (v w : Nat → Nat) (h : ∀ i, i < r → v i = w i) :
    ∀ i, i < r → iter n (mv r m M) v i = iter n (mv r m M) w i := by
  induction n generalizing v w with
  | zero => exact h
  | succ n ih =>
    apply ih; intro i _
    show sum r _ % m = sum r _ % m
    rw [sum_congr r _ (fun k => M i k * w k % m) (fun k hk => by rw [h k hk])]

variable {σ ρ : Type}

def run (step : σ → Option σ) : Nat → σ → Option σ
  | 0, s => some s
  | n + 1, s => (step s).bind (run step n)

/-- what the pass checks about one step from a state in range (`ok t`: after t steps, by the boxes).
    `b` are the monomials the matrix is over, `M` its entries before they are reduced. -/
structure Facts (step : σ → Option σ) (ok : Nat → σ → Prop) (N r p m : Nat) (k : Int)
    (red b : σ → Nat → Nat) (cur : σ → Int) (rest : σ → ρ) (M : Nat → Nat → Nat) : Prop where
  size : p ≤ r
  live : ∀ t s, t < N → ok t s → ∃ s', step s = some s' ∧ ok (t + 1) s'
  small : ∀ t s s', t < N → ok t s → step s = some s' → ∀ i, i < p → red s' i < m
  lin : ∀ t s s', t < N → ok t s → step s = some s' → ∀ i, i < r →
    b s' i % m = sum r (fun j => M i j * b s j) % m
  count : ∀ t s s', t < N → ok t s → step s = some s' → cur s' = cur s + k
  same : ∀ t s s', t < N → ok t s → step s = some s' → rest s' = rest s
  first : ∀ s i, i < p → b s i = red s i
  whole : ∀ s s', (∀ i, i < p → red s i = red s' i) → cur s = cur s' → rest s = rest s' → s = s'

/-- THE JUMP. From 1 step on, the original loop runs its N steps without a death, and ends in the state
    `fin` that the code builds: the powers, the cursor moved by k*N, the rest as it was. -/
theorem power {step : σ → Option σ} {ok : Nat → σ → Prop} {N r p m : Nat} {k : Int}
    {red b : σ → Nat → Nat} {cur : σ → Int} {rest : σ → ρ} {M : Nat → Nat → Nat}
    (F : Facts step ok N r p m k red b cur rest M) (s fin : σ) (h0 : ok 0 s) (hN : 1 ≤ N)
    (hr : ∀ i, i < p → red fin i = pow r m N N (fun i j => M i j % m) (fun i => b s i % m) i)
    (hc : cur fin = cur s + k * N) (hs : rest fin = rest s) :
    run step N s = some fin := by
  let A : Nat → Nat → Nat := fun i j => M i j % m
  have go : ∀ n t s, t + n = N → ok t s → ∃ e, run step n s = some e ∧
      (∀ i, i < r → b e i % m = iter n (mv r m A) (fun i => b s i % m) i) ∧
      cur e = cur s + k * n ∧ rest e = rest s ∧ (1 ≤ n → ∀ i, i < p → red e i < m) := by
    intro n
    induction n with
    | zero => intro t s _ _; exact ⟨s, rfl, fun _ _ => rfl, by simp, rfl, fun h => by omega⟩
    | succ n ih =>
      intro t s ht hk
      have hl : t < N := by omega
      obtain ⟨s', e1, k1⟩ := F.live t s hl hk
      obtain ⟨e, r1, r2, r3, r4, r5⟩ := ih (t + 1) s' (by omega) k1
      refine ⟨e, by simp only [run, e1, Option.bind_some]; exact r1, ?_, ?_, ?_, ?_⟩
      · intro i hi
        rw [r2 i hi]
        show _ = iter n (mv r m A) (mv r m A _) i
        refine iter_low r m n A _ _ (fun j hj => ?_) i hi
        rw [F.lin t s s' hl hk e1 j hj, mv_mod]
        apply sum_mod; intro q _
        show _ = (M j q % m * (b s q % m)) % m
        rw [← Nat.mul_mod]
      · rw [r3, F.count t s s' hl hk e1]
        have : k * ((n + 1 : Nat) : Int) = k * (n : Int) + k := by
          rw [Int.natCast_add, Int.mul_add]; simp
        rw [this]; omega
      · rw [r4, F.same t s s' hl hk e1]
      · intro _ i hi
        by_cases hn : 1 ≤ n
        · exact r5 hn i hi
        · have : n = 0 := by omega
          subst this
          simp only [run, Option.some.injEq] at r1
          subst r1
          exact F.small t s s' hl hk e1 i hi
  obtain ⟨e, r1, r2, r3, r4, r5⟩ := go N 0 s (by omega) h0
  rw [r1]; congr 1
  refine F.whole e fin (fun i hi => ?_) (by rw [r3, hc]) (by rw [r4, hs])
  have hi' : i < r := Nat.lt_of_lt_of_le hi F.size
  rw [hr i hi, pow_eq r m N N (Nat.le_refl N), ← r2 i hi', F.first e i hi, Nat.mod_eq_of_lt (r5 hN i hi)]

/-- `s := s % 2` from 25: its polynomial is `s`, and it is not unchanged. -/
theorem not_rest : ¬ ∀ s : Nat, s % 2 = s := fun h => absurd (h 25) (by decide)

#print axioms power
end MatrixPower
