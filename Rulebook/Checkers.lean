/-
Checkers, also called English draughts. Squares are numbered 1 to 32 as in the records
and held here as 0 to 31. Black starts on the first twelve squares, moves first and
moves toward higher numbers. `true` is Black.

A man moves one square diagonally forward. A capture jumps an adjacent opposing piece
onto the empty square behind it and must be continued by the same piece while it can jump.
A capture is compulsory. A man that reaches the far row is crowned and its move ends there.
-/
import Rulebook.Goals
import Rulebook.Grid

namespace Checkers
open Rulebook

structure Piece where
  black : Bool
  king : Bool
  deriving DecidableEq

abbrev Board := List (Option Piece)

def rowOf (i : Nat) : Int := Int.ofNat (i / 4)

def colOf (i : Nat) : Int :=
  if (i / 4) % 2 = 0 then Int.ofNat (2 * (i % 4) + 1) else Int.ofNat (2 * (i % 4))

/-- The square at a row and column, if it is a playing square on the board. -/
def square (r c : Int) : Option Nat :=
  if 0 ≤ r ∧ r < 8 ∧ 0 ≤ c ∧ c < 8 ∧ (r + c) % 2 = 1 then some (r.toNat * 4 + c.toNat / 2) else none

def dirs (pc : Piece) : List (Int × Int) :=
  if pc.king then [(1, -1), (1, 1), (-1, -1), (-1, 1)]
  else if pc.black then [(1, -1), (1, 1)]
  else [(-1, -1), (-1, 1)]

/-- A man on the far row becomes a king. -/
def crown (pc : Piece) (i : Nat) : Piece :=
  if pc.king = false ∧ ((pc.black = true ∧ i / 4 = 7) ∨ (pc.black = false ∧ i / 4 = 0)) then
    ⟨pc.black, true⟩
  else pc

/-- One jump by `pc` from square `i`. Each result is the landing square and the board
with the mover lifted and the jumped piece removed. -/
def hops (b : Board) (pc : Piece) (i : Nat) : List (Nat × Board) :=
  (dirs pc).filterMap fun d =>
    match square (rowOf i + d.1) (colOf i + d.2), square (rowOf i + 2 * d.1) (colOf i + 2 * d.2) with
    | some mid, some land =>
      match Grid.get b mid with
      | some q =>
        if q.black ≠ pc.black ∧ (Grid.get b land).isNone = true then
          some (land, Grid.set (Grid.set b i none) mid none)
        else none
      | none => none
    | _, _ => none

/-- Every complete capture by `pc`, which has been lifted from the board and now stands
over square `i`. Each result is the squares landed on and the final board. -/
def jumpsFrom (pc : Piece) : Nat → Board → Nat → List (List Nat × Board)
  | 0, _, _ => []
  | fuel + 1, b, i =>
    (hops b pc i).flatMap fun h =>
      if crown pc h.1 ≠ pc then [([h.1], Grid.set h.2 h.1 (some (crown pc h.1)))]
      else
        match jumpsFrom pc fuel h.2 h.1 with
        | [] => [([h.1], Grid.set h.2 h.1 (some pc))]
        | more => more.map fun m => (h.1 :: m.1, m.2)

structure Move where
  src : Nat
  path : List Nat
  result : Board

def jumps (b : Board) (black : Bool) : List Move :=
  (List.range 32).flatMap fun i =>
    match Grid.get b i with
    | some pc => if pc.black = black then (jumpsFrom pc 12 b i).map fun j => ⟨i, j.1, j.2⟩ else []
    | none => []

def slides (b : Board) (black : Bool) : List Move :=
  (List.range 32).flatMap fun i =>
    match Grid.get b i with
    | some pc =>
      if pc.black = black then
        (dirs pc).filterMap fun d =>
          match square (rowOf i + d.1) (colOf i + d.2) with
          | some j =>
            if (Grid.get b j).isNone then
              some ⟨i, [j], Grid.set (Grid.set b i none) j (some (crown pc j))⟩
            else none
          | none => none
      else []
    | none => []

/-- If any capture exists, the legal moves are the captures. -/
def legalMoves (b : Board) (black : Bool) : List Move :=
  if (jumps b black).isEmpty then slides b black else jumps b black

def start : Board :=
  List.replicate 12 (some ⟨true, false⟩) ++ List.replicate 8 none ++
    List.replicate 12 (some ⟨false, false⟩)

/-- Capturing is compulsory. -/
theorem capture_is_compulsory (b : Board) (black : Bool) (h : (jumps b black).isEmpty = false) :
    legalMoves b black = jumps b black := by
  unfold legalMoves
  rw [h]
  rfl

/-- Black has seven opening moves. -/
theorem opening_moves : (legalMoves start true).length = 7 := by decide +kernel

/-! ## Two kings can shuffle forever -/

structure State where
  board : Board
  blackToMove : Bool

def game : Rules State Nat State where
  yields s k s' := ∃ m, (legalMoves s.board s.blackToMove)[k]? = some m ∧
    s' = ⟨m.result, !s.blackToMove⟩
  ok _ := True

/-- A black king on square 1 and a white king on square 32. -/
def twoKings : Board :=
  Grid.set (Grid.set (List.replicate 32 none) 0 (some ⟨true, true⟩)) 31 (some ⟨false, true⟩)

def shuffle (b : Board) (black : Bool) (k : Nat) : Board :=
  match (legalMoves b black)[k]? with
  | some m => m.result
  | none => b

/-- Each king steps out and back, and the position is the one they started from. -/
theorem kings_return :
    shuffle (shuffle (shuffle (shuffle twoKings true 0) false 0) true 1) false 1 = twoKings := by
  decide +kernel

/-- The model has no drawing rule, so play can go on forever. Tournament play ends such a
game by agreement or by a referee's ruling, which is outside the moves. -/
theorem game_not_terminating : ¬ Terminating game := by
  intro ⟨clock, h⟩
  have step : ∀ (b : Board) (p q : Bool) (k : Nat), q = !p →
      ((legalMoves b p)[k]?).isSome = true → clock ⟨shuffle b p k, q⟩ < clock ⟨b, p⟩ := by
    intro b p q k hq hk
    subst hq
    apply h ⟨b, p⟩ k ⟨shuffle b p k, !p⟩ trivial
    show ∃ m, (legalMoves b p)[k]? = some m ∧ (⟨shuffle b p k, !p⟩ : State) = ⟨m.result, !p⟩
    unfold shuffle
    cases hm : (legalMoves b p)[k]? with
    | none => rw [hm] at hk; simp at hk
    | some m => exact ⟨m, rfl, rfl⟩
  have a1 := step twoKings true false 0 rfl (by decide +kernel)
  have a2 := step (shuffle twoKings true 0) false true 0 rfl (by decide +kernel)
  have a3 := step (shuffle (shuffle twoKings true 0) false 0) true false 1 rfl (by decide +kernel)
  have a4 := step (shuffle (shuffle (shuffle twoKings true 0) false 0) true 1) false true 1 rfl
    (by decide +kernel)
  rw [kings_return] at a4
  omega

end Checkers
