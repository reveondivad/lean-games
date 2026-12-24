/-
Connect Four on the standard board of seven columns and six rows.
A column is the list of its discs from the bottom up, so no disc can float.
`true` is the first player.
-/
import Rulebook.Goals

namespace ConnectFour
open Rulebook

abbrev Cols := List (List Bool)

def empty : Cols := List.replicate 7 []

def drop : Cols → Nat → Bool → Cols
  | [], _, _ => []
  | col :: cols, 0, p => (col ++ [p]) :: cols
  | col :: cols, c + 1, p => col :: drop cols c p

def total : Cols → Nat
  | [] => 0
  | col :: cols => col.length + total cols

def lenAt : Cols → Nat → Nat
  | [], _ => 0
  | col :: _, 0 => col.length
  | _ :: cols, c + 1 => lenAt cols c

/-- No column is taller than six. -/
def Short : Cols → Prop
  | [] => True
  | col :: cols => col.length ≤ 6 ∧ Short cols

def cell (cols : Cols) (c r : Int) : Option Bool :=
  if 0 ≤ c ∧ 0 ≤ r then (cols.getD c.toNat [])[r.toNat]? else none

/-- Player `p` has four in a row. -/
def won (cols : Cols) (p : Bool) : Bool :=
  (List.range 7).any fun c => (List.range 6).any fun r =>
    [((1 : Int), (0 : Int)), (0, 1), (1, 1), (1, -1)].any fun d =>
      (List.range 4).all fun k =>
        cell cols (Int.ofNat c + Int.ofNat k * d.1) (Int.ofNat r + Int.ofNat k * d.2) == some p

structure State where
  cols : Cols
  turn : Bool

def Legal (s : State) (c : Nat) : Prop :=
  c < s.cols.length ∧ lenAt s.cols c < 6 ∧ won s.cols (!s.turn) = false

instance (s : State) (c : Nat) : Decidable (Legal s c) := by
  unfold Legal
  infer_instance

def next (s : State) (c : Nat) : Option State :=
  if Legal s c then some ⟨drop s.cols c s.turn, !s.turn⟩ else none

theorem length_drop : ∀ (cols : Cols) (c : Nat) (p : Bool), (drop cols c p).length = cols.length
  | [], _, _ => rfl
  | _ :: _, 0, _ => rfl
  | col :: cols, c + 1, p => by simp only [drop, List.length_cons, length_drop cols c p]

theorem total_drop : ∀ (cols : Cols) (c : Nat) (p : Bool), c < cols.length →
    total (drop cols c p) = total cols + 1
  | [], _, _, h => by simp at h
  | col :: cols, 0, p, _ => by simp only [drop, total, List.length_append, List.length_singleton]; omega
  | col :: cols, c + 1, p, h => by
    have ih := total_drop cols c p (by simpa using h)
    simp only [drop, total]
    omega

theorem short_drop : ∀ (cols : Cols) (c : Nat) (p : Bool), Short cols → lenAt cols c < 6 →
    Short (drop cols c p)
  | [], _, _, _, _ => trivial
  | col :: cols, 0, p, hs, hl => by
    simp only [lenAt] at hl
    simp only [drop, Short, List.length_append, List.length_singleton]
    exact ⟨by omega, hs.2⟩
  | col :: cols, c + 1, p, hs, hl => by
    simp only [lenAt] at hl
    exact ⟨hs.1, short_drop cols c p hs.2 hl⟩

theorem total_le : ∀ (cols : Cols), Short cols → total cols ≤ 6 * cols.length
  | [], _ => Nat.le_refl 0
  | col :: cols, hs => by
    have ih := total_le cols hs.2
    have h1 := hs.1
    simp only [total, List.length_cons]
    omega

def game : Rules State Nat State where
  yields s c s' := next s c = some s'
  ok s := s.cols.length = 7 ∧ Short s.cols

/-- Legal play keeps seven columns of at most six discs. -/
theorem game_safe : Safe game := by
  intro s c s' hok h
  have hok' : s.cols.length = 7 ∧ Short s.cols := hok
  have h' : next s c = some s' := h
  unfold next at h'
  split at h'
  · next hl =>
    cases h'
    exact ⟨by rw [length_drop]; exact hok'.1, short_drop s.cols c s.turn hok'.2 hl.2.1⟩
  · cases h'

/-- Every move adds one disc and the board holds 42, so a game lasts at most 42 moves. -/
theorem game_terminating : Terminating game := by
  refine ⟨fun s => 42 - total s.cols, ?_⟩
  intro s c s' hok h
  have hsafe := game_safe s c s' hok h
  have hok' : s'.cols.length = 7 ∧ Short s'.cols := hsafe
  have h' : next s c = some s' := h
  unfold next at h'
  split at h'
  · next hl =>
    cases h'
    have h1 := total_drop s.cols c s.turn hl.1
    have h2 := total_le _ hok'.2
    have h3 := hok'.1
    show 42 - total (drop s.cols c s.turn) < 42 - total s.cols
    simp only at h2 h3
    omega
  · cases h'

/-- Seven first moves, and a vertical four wins. -/
theorem opening_moves : ((List.range 9).filter fun c => decide (Legal ⟨empty, true⟩ c)).length = 7 := by
  decide +kernel

theorem vertical_four :
    won (drop (drop (drop (drop empty 3 true) 3 true) 3 true) 3 true) true = true := by
  decide +kernel

end ConnectFour
