/-
Hex on an n by n board. Players take turns placing one stone on an empty cell.
`true` wins by joining the top row to the bottom row, `false` by joining the left
column to the right column. Cell `i` is in row `i / n` and column `i % n`.
-/
import Rulebook.Goals
import Rulebook.Grid

namespace Hex
open Rulebook

abbrev Board := List (Option Bool)

/-- The six cells that touch cell `i`. -/
def nbrs (n i : Nat) : List Nat :=
  (if 0 < i / n then [i - n] else []) ++
  (if 0 < i / n ∧ i % n + 1 < n then [i - n + 1] else []) ++
  (if 0 < i % n then [i - 1] else []) ++
  (if i % n + 1 < n then [i + 1] else []) ++
  (if i / n + 1 < n ∧ 0 < i % n then [i + n - 1] else []) ++
  (if i / n + 1 < n then [i + n] else [])

def wins (n : Nat) (b : Board) (p : Bool) : Bool :=
  (Grid.flood (nbrs n) (fun i => Grid.get b i == some p) (6 * n * n + n + 6)
      ((List.range n).map fun k => if p then k else k * n) []).any
    fun i => if p then i / n + 1 == n else i % n + 1 == n

structure State where
  board : Board
  turn : Bool

def Legal (n : Nat) (s : State) (i : Nat) : Prop :=
  i < n * n ∧ (Grid.get s.board i).isNone = true ∧ wins n s.board (!s.turn) = false

instance (n : Nat) (s : State) (i : Nat) : Decidable (Legal n s i) := by
  unfold Legal
  infer_instance

def next (n : Nat) (s : State) (i : Nat) : Option State :=
  if Legal n s i then some ⟨Grid.set s.board i (some s.turn), !s.turn⟩ else none

def game (n : Nat) : Rules State Nat State where
  yields s i s' := next n s i = some s'
  ok s := s.board.length = n * n

theorem game_safe (n : Nat) : Safe (game n) := by
  intro s i s' hok h
  have hlen : s.board.length = n * n := hok
  have h' : next n s i = some s' := h
  unfold next at h'
  split at h'
  · cases h'
    show (Grid.set s.board i (some s.turn)).length = n * n
    rw [Grid.length_set]; exact hlen
  · cases h'

/-- Every move fills a cell, so a game on an n by n board lasts at most n squared moves. -/
theorem game_terminating (n : Nat) : Terminating (game n) := by
  refine ⟨fun s => n * n - Grid.filled s.board, ?_⟩
  intro s i s' hok h
  have hlen : s.board.length = n * n := hok
  have h' : next n s i = some s' := h
  unfold next at h'
  split at h'
  · next hl =>
    cases h'
    have h1 := Grid.filled_set s.board i (some s.turn) (by rw [hlen]; exact hl.1)
    have h2 : Grid.get s.board i = none := by
      cases hg : Grid.get s.board i with
      | none => rfl
      | some x => have h3 := hl.2.1; rw [hg] at h3; simp at h3
    rw [h2] at h1
    simp only [Grid.unit] at h1
    have h4 := Grid.filled_le (Grid.set s.board i (some s.turn))
    rw [Grid.length_set, hlen] at h4
    show n * n - Grid.filled (Grid.set s.board i (some s.turn)) < n * n - Grid.filled s.board
    omega
  · cases h'

/-- On a 2 by 2 board, two stones in one column join top to bottom. -/
theorem small_win : wins 2 [some true, none, some true, none] true = true ∧
    wins 2 [some true, none, some true, none] false = false := by decide +kernel

end Hex
