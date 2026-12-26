/-
The index join (ADR-0209, compiler/selfhost/join.ax): the inner loop that goes from one place of a
chain to the next gives the same result as the loop over every place. Lean 4 core, no imports.

`σ` is everything a pass can change: the loop state and the output so far. `step j s` is one pass of the
original body at place `j`; `none` is a death. The proof never looks inside `step`. It needs one fact,
which `jn_facts` checks on the program: a pass whose keys differ changes nothing.
-/
namespace IndexJoin
variable {σ κ : Type}

/-- the original loop: `k` passes from place `i`. -/
def all (step : Nat → σ → Option σ) : Nat → Nat → σ → Option σ
  | 0, _, s => some s
  | k + 1, i, s => (step i s).bind (all step k (i + 1))

/-- the loop of `inner$j`: from `i` to `next i`, while the place is below `n`. `k` bounds the passes. -/
def hop (step : Nat → σ → Option σ) (next : Nat → Nat) (n : Nat) : Nat → Nat → σ → Option σ
  | 0, _, s => some s
  | k + 1, i, s => if i < n then (step i s).bind (hop step next n k (next i)) else some s

theorem all_skip (step : Nat → σ → Option σ) (a b i : Nat) (s : σ)
    (h : ∀ j, i ≤ j → j < i + a → step j s = some s) :
    all step (a + b) i s = all step b (i + a) s := by
  induction a generalizing i with
  | zero => simp
  | succ a ih =>
    have e : a + 1 + b = (a + b) + 1 := by omega
    rw [e, all, h i (by omega) (by omega)]
    simp only [Option.bind_some]
    rw [ih (i + 1) (fun j h1 h2 => h j (by omega) (by omega))]
    congr 1; omega

/-- places of slot `c`, and nothing of slot `c` between `i` and `next i`. -/
structure Chain (slot : Nat → Nat) (next : Nat → Nat) (n : Nat) : Prop where
  up : ∀ i, i < n → i < next i ∧ next i ≤ n
  same : ∀ i, i < n → next i < n → slot (next i) = slot i
  gap : ∀ i j, i < n → i < j → j < next i → slot j ≠ slot i

theorem hop_eq_all (step : Nat → σ → Option σ) (slot next : Nat → Nat) (n c : Nat)
    (ch : Chain slot next n)
    (idle : ∀ j s, j < n → slot j ≠ c → step j s = some s) :
    ∀ k i s, n - i ≤ k → i ≤ n → (i < n → slot i = c) →
      hop step next n k i s = all step (n - i) i s := by
  intro k
  induction k with
  | zero => intro i s hk hi _; have : n - i = 0 := by omega
            rw [this]; rfl
  | succ k ih =>
    intro i s hk hi hc
    by_cases h : i < n
    · have hu := ch.up i h
      have e : n - i = (n - i - 1) + 1 := by omega
      rw [e, hop, if_pos h, all]
      cases hs : step i s with
      | none => rfl
      | some t =>
        simp only [Option.bind_some]
        rw [ih (next i) t (by omega) hu.2 (fun hn => by rw [ch.same i h hn]; exact hc h)]
        have e2 : n - i - 1 = (next i - (i + 1)) + (n - next i) := by omega
        rw [e2, all_skip step _ _ (i + 1) t (fun j h1 h2 =>
          idle j t (by omega) (fun hj => ch.gap i j h (by omega) (by omega) (by rw [hj, hc h])))]
        congr 1; omega
    · have : n - i = 0 := by omega
      rw [this, hop, if_neg h]; rfl

/-- the index after places `i .. n-1` were added from the last down (`inner$h` with `$tb$jadd`). -/
structure Index where
  head : Nat → Nat
  next : Nat → Nat

def build (slot : Nat → Nat) (n : Nat) : Nat → Index
  | 0 => ⟨fun _ => n, fun _ => n⟩
  | k + 1 =>
    let t := build slot n k
    let i := n - (k + 1)
    ⟨fun c => if c = slot i then i else t.head c, fun j => if j = i then t.head (slot i) else t.next j⟩

/-- `h` is the first place of slot `c` from `lo` on, or `n`. -/
def First (slot : Nat → Nat) (n lo c h : Nat) : Prop :=
  lo ≤ h ∧ h ≤ n ∧ (h < n → slot h = c) ∧ ∀ j, lo ≤ j → j < h → slot j ≠ c

theorem build_ok (slot : Nat → Nat) (n k : Nat) (hk : k ≤ n) :
    (∀ c, First slot n (n - k) c ((build slot n k).head c)) ∧
    (∀ i, n - k ≤ i → i < n → First slot n (i + 1) (slot i) ((build slot n k).next i)) := by
  induction k with
  | zero => exact ⟨fun c => ⟨by simp [build], by simp [build], by simp [build], fun j h1 h2 => by simp [build] at h2; omega⟩,
                   fun i h1 h2 => by omega⟩
  | succ k ih =>
    obtain ⟨hh, hn⟩ := ih (by omega)
    have el : n - (k + 1) + 1 = n - k := by omega
    constructor
    · intro c
      by_cases hc : c = slot (n - (k + 1))
      · simp only [build, if_pos hc]
        exact ⟨by omega, by omega, fun _ => hc.symm, fun j h1 h2 => by omega⟩
      · simp only [build, if_neg hc]
        obtain ⟨a, b, d, e⟩ := hh c
        refine ⟨by omega, b, d, fun j h1 h2 => ?_⟩
        by_cases hj : j = n - (k + 1)
        · rw [hj]; exact fun h => hc h.symm
        · exact e j (by omega) h2
    · intro i h1 h2
      by_cases hi : i = n - (k + 1)
      · simp only [build, if_pos hi]
        rw [hi, el]; exact hh _
      · simp only [build, if_neg hi]
        exact hn i (by omega) h2

theorem build_chain (slot : Nat → Nat) (n : Nat) : Chain slot (build slot n n).next n := by
  have h := (build_ok slot n n (Nat.le_refl n)).2
  refine ⟨fun i hi => ?_, fun i hi hn => ?_, fun i j hi h1 h2 => ?_⟩
  · obtain ⟨a, b, _, _⟩ := h i (by omega) hi; exact ⟨by omega, b⟩
  · exact (h i (by omega) hi).2.2.1 hn
  · exact (h i (by omega) hi).2.2.2 j (by omega) h2

/-- THE JOIN. `key j` is the key at place `j`, `x` the key looked for, `hash` any function at all: a
    collision costs a pass, never a result. A pass with another key changes nothing (`idle`). Then the
    loop over the chain that starts at `head (hash x)` is the original loop from 0 to n. -/
theorem join (key : Nat → κ) (x : κ) (hash : κ → Nat) (n : Nat) (step : Nat → σ → Option σ)
    (idle : ∀ j s, j < n → key j ≠ x → step j s = some s) (s : σ) :
    hop step (build (fun j => hash (key j)) n n).next n n
        ((build (fun j => hash (key j)) n n).head (hash x)) s = all step n 0 s := by
  let slot := fun j => hash (key j)
  obtain ⟨_, hb, hc, hd⟩ := (build_ok slot n n (Nat.le_refl n)).1 (hash x)
  have quiet : ∀ j s, j < n → slot j ≠ hash x → step j s = some s :=
    fun j s hj hs => idle j s hj (fun e => hs (by show hash (key j) = hash x; rw [e]))
  rw [hop_eq_all step slot _ n (hash x) (build_chain slot n) quiet n _ s (by omega) hb hc]
  have e := all_skip step ((build slot n n).head (hash x)) (n - (build slot n n).head (hash x)) 0 s
    (fun j _ h2 => quiet j s (by omega) (hd j (by omega) (by omega)))
  rw [Nat.zero_add] at e
  rw [← e]
  congr 1; omega

#print axioms join
end IndexJoin
