/-
Othello under the World Othello Federation rules. A move places a disc that outflanks at
least one line of opposing discs and turns them over. A player with no move passes, and
the game ends when neither player can move. `true` is Black, who moves first.
-/
import Rulebook.Goals
import Rulebook.Grid

namespace Othello
open Rulebook

abbrev Board := List (Option Bool)

def dirs : List (Int × Int) :=
  [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]

def onBoard (f r : Int) : Bool := 0 ≤ f && f < 8 && 0 ≤ r && r < 8

def sq (f r : Int) : Nat := (r * 8 + f).toNat

/-- The opposing discs in one direction that a disc of `p` would outflank. -/
def ray (b : Board) (p : Bool) (df dr : Int) : Nat → Int → Int → List Nat → List Nat
  | 0, _, _, _ => []
  | n + 1, f, r, acc =>
    if onBoard (f + df) (r + dr) then
      match Grid.get b (sq (f + df) (r + dr)) with
      | none => []
      | some q =>
        if q = p then acc
        else ray b p df dr n (f + df) (r + dr) (sq (f + df) (r + dr) :: acc)
    else []

def flips (b : Board) (p : Bool) (i : Nat) : List Nat :=
  dirs.flatMap fun d => ray b p d.1 d.2 7 (Int.ofNat (i % 8)) (Int.ofNat (i / 8)) []

def Legal (b : Board) (p : Bool) (i : Nat) : Prop :=
  i < 64 ∧ (Grid.get b i).isNone = true ∧ (flips b p i).isEmpty = false

instance (b : Board) (p : Bool) (i : Nat) : Decidable (Legal b p i) := by
  unfold Legal
  infer_instance

/-- Turn over the disc on a square. An empty square stays empty. -/
def flipAt (b : Board) (i : Nat) : Board :=
  match Grid.get b i with
  | some q => Grid.set b i (some (!q))
  | none => b

def flipAll (b : Board) (js : List Nat) : Board := js.foldl flipAt b

def place (b : Board) (p : Bool) (i : Nat) : Board :=
  Grid.set (flipAll b (flips b p i)) i (some p)

def hasMove (b : Board) (p : Bool) : Bool := (List.range 64).any fun i => decide (Legal b p i)

structure State where
  board : Board
  turn : Bool

/-- A move on square `i`, or a pass when the player cannot move and the opponent can. -/
def next (s : State) : Option Nat → Option State
  | some i => if Legal s.board s.turn i then some ⟨place s.board s.turn i, !s.turn⟩ else none
  | none =>
    if hasMove s.board s.turn = false ∧ hasMove s.board (!s.turn) = true then
      some ⟨s.board, !s.turn⟩
    else none

def start : State :=
  ⟨Grid.set (Grid.set (Grid.set (Grid.set (List.replicate 64 none) 27 (some false)) 36 (some false))
    28 (some true)) 35 (some true), true⟩

/-! ## Every move adds exactly one disc -/

theorem length_flipAt (b : Board) (i : Nat) : (flipAt b i).length = b.length := by
  unfold flipAt
  split
  · exact Grid.length_set ..
  · rfl

theorem filled_flipAt (b : Board) (i : Nat) : Grid.filled (flipAt b i) = Grid.filled b := by
  unfold flipAt
  split
  · next q h =>
    have h1 := Grid.filled_set b i (some (!q)) (Grid.get_some_lt h)
    rw [h] at h1
    simp only [Grid.unit] at h1
    omega
  · rfl

theorem isNone_flipAt (b : Board) (j i : Nat) :
    (Grid.get (flipAt b j) i).isNone = (Grid.get b i).isNone := by
  unfold flipAt
  split
  · next q h =>
    rw [Grid.get_set]
    split
    · next hc => rw [hc.1, h]; rfl
    · rfl
  · rfl

theorem flipAll_facts : ∀ (js : List Nat) (b : Board),
    (flipAll b js).length = b.length ∧ Grid.filled (flipAll b js) = Grid.filled b ∧
      ∀ i, (Grid.get (flipAll b js) i).isNone = (Grid.get b i).isNone
  | [], _ => ⟨rfl, rfl, fun _ => rfl⟩
  | j :: js, b => by
    have ih := flipAll_facts js (flipAt b j)
    simp only [flipAll, List.foldl_cons] at ih ⊢
    exact ⟨by rw [ih.1, length_flipAt], by rw [ih.2.1, filled_flipAt],
      fun i => by rw [ih.2.2 i, isNone_flipAt]⟩

theorem length_place (b : Board) (p : Bool) (i : Nat) : (place b p i).length = b.length := by
  unfold place
  rw [Grid.length_set, (flipAll_facts _ _).1]

theorem filled_place (b : Board) (p : Bool) (i : Nat) (hi : i < b.length)
    (he : (Grid.get b i).isNone = true) : Grid.filled (place b p i) = Grid.filled b + 1 := by
  obtain ⟨h1, h2, h3⟩ := flipAll_facts (flips b p i) b
  have hs := Grid.filled_set (flipAll b (flips b p i)) i (some p) (by rw [h1]; exact hi)
  have hn : Grid.get (flipAll b (flips b p i)) i = none := by
    have h4 := h3 i
    rw [he] at h4
    cases hg : Grid.get (flipAll b (flips b p i)) i with
    | none => rfl
    | some x => rw [hg] at h4; simp at h4
  rw [hn] at hs
  simp only [Grid.unit] at hs
  unfold place
  omega

/-! ## Safe and Terminating -/

def game : Rules State (Option Nat) State where
  yields s i s' := next s i = some s'
  ok s := s.board.length = 64

def clock (s : State) : Nat :=
  2 * (64 - Grid.filled s.board) + (if hasMove s.board s.turn = true then 0 else 1)

theorem game_safe : Safe game := by
  intro s i s' hok h
  have hlen : s.board.length = 64 := hok
  have h' : next s i = some s' := h
  cases i with
  | some i =>
    simp only [next] at h'
    split at h'
    · cases h'
      show (place s.board s.turn i).length = 64
      rw [length_place]; exact hlen
    · cases h'
  | none =>
    simp only [next] at h'
    split at h'
    · cases h'; exact hlen
    · cases h'

/-- A move fills a square and a pass hands the turn to a player who can move, so the game
ends. It lasts at most sixty moves. -/
theorem game_terminating : Terminating game := by
  refine ⟨clock, ?_⟩
  intro s i s' hok h
  have hlen : s.board.length = 64 := hok
  have h' : next s i = some s' := h
  cases i with
  | some i =>
    simp only [next] at h'
    split at h'
    · next hl =>
      cases h'
      have hf := filled_place s.board s.turn i (by rw [hlen]; exact hl.1) hl.2.1
      have hle := Grid.filled_le (place s.board s.turn i)
      have hl2 := length_place s.board s.turn i
      show 2 * (64 - Grid.filled (place s.board s.turn i)) +
          (if hasMove (place s.board s.turn i) (!s.turn) = true then 0 else 1) <
        2 * (64 - Grid.filled s.board) + (if hasMove s.board s.turn = true then 0 else 1)
      split <;> split <;> omega
    · cases h'
  | none =>
    simp only [next] at h'
    split at h'
    · next hp =>
      cases h'
      show 2 * (64 - Grid.filled s.board) + (if hasMove s.board (!s.turn) = true then 0 else 1) <
        2 * (64 - Grid.filled s.board) + (if hasMove s.board s.turn = true then 0 else 1)
      rw [ite_eq_left hp.2, ite_eq_right (by rw [hp.1]; exact Bool.false_ne_true)]
      omega
    · cases h'

/-- Black has four opening moves. -/
theorem opening_moves :
    ((List.range 64).filter fun i => decide (Legal start.board true i)) = [19, 26, 37, 44] := by
  decide +kernel

end Othello
