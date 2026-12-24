/-
A board as a list of cells, shared by Othello, Hex and Go.
Reading and writing are plain recursion, so every lemma here is a short induction.
-/

namespace Grid

variable {α : Type}

def get : List (Option α) → Nat → Option α
  | [], _ => none
  | x :: _, 0 => x
  | _ :: xs, i + 1 => get xs i

def set : List (Option α) → Nat → Option α → List (Option α)
  | [], _, _ => []
  | _ :: xs, 0, v => v :: xs
  | x :: xs, i + 1, v => x :: set xs i v

/-- The number of occupied cells. -/
def filled : List (Option α) → Nat
  | [] => 0
  | none :: xs => filled xs
  | some _ :: xs => filled xs + 1

def unit : Option α → Nat
  | none => 0
  | some _ => 1

theorem length_set : ∀ (b : List (Option α)) (i : Nat) (v : Option α),
    (set b i v).length = b.length
  | [], _, _ => rfl
  | _ :: _, 0, _ => rfl
  | x :: xs, i + 1, v => by simp only [set, List.length_cons, length_set xs i v]

theorem get_set : ∀ (b : List (Option α)) (i j : Nat) (v : Option α),
    get (set b i v) j = if j = i ∧ i < b.length then v else get b j
  | [], i, j, v => by simp [set, get]
  | x :: xs, 0, 0, v => by simp [set, get]
  | x :: xs, 0, j + 1, v => by simp [set, get]
  | x :: xs, i + 1, 0, v => by simp [set, get]
  | x :: xs, i + 1, j + 1, v => by
    simp only [set, get, List.length_cons]
    rw [get_set xs i j v]
    simp

theorem get_some_lt : ∀ {b : List (Option α)} {i : Nat} {x : α}, get b i = some x → i < b.length
  | [], _, _, h => by simp [get] at h
  | _ :: _, 0, _, _ => by simp
  | _ :: xs, i + 1, _, h => by
    simp only [get] at h
    have := get_some_lt h
    simp only [List.length_cons]
    omega

/-- Writing one cell changes the count of occupied cells by what went in less what was there. -/
theorem filled_set : ∀ (b : List (Option α)) (i : Nat) (v : Option α), i < b.length →
    filled (set b i v) + unit (get b i) = filled b + unit v
  | [], _, _, h => by simp at h
  | x :: xs, 0, v, _ => by
    cases x <;> cases v <;> simp [set, get, filled, unit] <;> omega
  | x :: xs, i + 1, v, h => by
    have ih := filled_set xs i v (by simpa using h)
    cases x <;> simp only [set, get, filled] <;> omega

theorem filled_le : ∀ (b : List (Option α)), filled b ≤ b.length
  | [] => Nat.le_refl 0
  | none :: xs => by
    have := filled_le xs
    simp only [filled, List.length_cons]
    omega
  | some _ :: xs => by
    have := filled_le xs
    simp only [filled, List.length_cons]
    omega

/-- The cells that satisfy `ok` and connect to the frontier through `nbrs`. -/
def flood (nbrs : Nat → List Nat) (ok : Nat → Bool) : Nat → List Nat → List Nat → List Nat
  | 0, _, seen => seen
  | _ + 1, [], seen => seen
  | fuel + 1, i :: rest, seen =>
    if seen.contains i || !ok i then flood nbrs ok fuel rest seen
    else flood nbrs ok fuel (nbrs i ++ rest) (i :: seen)

end Grid
