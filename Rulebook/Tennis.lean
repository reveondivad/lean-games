/-
Tennis. ITF Rules of Tennis, Rule 5 (score in a game), Rule 6 (score in a set),
Rule 7 (score in a match) and the tie-break game.

The model takes one input per point, the side that won it.
-/
import Rulebook.Goals

namespace Tennis
open Rulebook

inductive Side where
  | a | b
  deriving DecidableEq

def Side.other : Side → Side
  | .a => .b
  | .b => .a

/-- How the deciding set is settled. -/
inductive Decider where
  /-- Play on until one side is two games ahead. -/
  | advantage
  /-- At `level` games all, a tie-break to `target` points. -/
  | tiebreak (level target : Nat)
  deriving DecidableEq

structure Format where
  setsToWin : Nat
  decider : Decider

structure State where
  setsA : Nat
  setsB : Nat
  gamesA : Nat
  gamesB : Nat
  ptsA : Nat
  ptsB : Nat
  /-- Who serves this game. In a tie-break, who served its first point. -/
  server : Side
  deriving DecidableEq

def start (first : Side) : State := ⟨0, 0, 0, 0, 0, 0, first⟩

def over (f : Format) (s : State) : Bool := s.setsA == f.setsToWin || s.setsB == f.setsToWin

/-- The target of the tie-break, when the current game is one. -/
def tiebreak (f : Format) (s : State) : Option Nat :=
  if s.setsA + 1 = f.setsToWin ∧ s.setsB + 1 = f.setsToWin then
    match f.decider with
    | .advantage => none
    | .tiebreak level target => if s.gamesA = level ∧ s.gamesB = level then some target else none
  else if s.gamesA = 6 ∧ s.gamesB = 6 then some 7
  else none

/-- One point to the side that has `x`. `none` means that side wins the game.
In a standard game deuce is written 3 all and advantage 4 to 3, so that losing the
advantage point returns the score to deuce, as Rule 5 words it. -/
def afterPoint (target : Nat) (standard : Bool) (x y : Nat) : Option (Nat × Nat) :=
  if target ≤ x + 1 ∧ y + 2 ≤ x + 1 then none
  else if standard = true ∧ x + 1 = 4 ∧ y = 4 then some (3, 3)
  else some (x + 1, y)

def winGame (s : State) (w : Side) (wasTiebreak : Bool) : State :=
  let ga := s.gamesA + (if w = .a then 1 else 0)
  let gb := s.gamesB + (if w = .b then 1 else 0)
  let setWon :=
    wasTiebreak || (if w = .a then decide (6 ≤ ga ∧ gb + 2 ≤ ga) else decide (6 ≤ gb ∧ ga + 2 ≤ gb))
  if setWon then
    { setsA := s.setsA + (if w = .a then 1 else 0)
      setsB := s.setsB + (if w = .b then 1 else 0)
      gamesA := 0, gamesB := 0, ptsA := 0, ptsB := 0, server := s.server.other }
  else
    { s with gamesA := ga, gamesB := gb, ptsA := 0, ptsB := 0, server := s.server.other }

/-- The state after one point. A finished match does not change. -/
def point (f : Format) (s : State) (w : Side) : State :=
  if over f s then s
  else
    match w with
    | .a =>
      match afterPoint ((tiebreak f s).getD 4) (tiebreak f s).isNone s.ptsA s.ptsB with
      | none => winGame s .a (tiebreak f s).isSome
      | some (x, y) => { s with ptsA := x, ptsB := y }
    | .b =>
      match afterPoint ((tiebreak f s).getD 4) (tiebreak f s).isNone s.ptsB s.ptsA with
      | none => winGame s .b (tiebreak f s).isSome
      | some (x, y) => { s with ptsB := x, ptsA := y }

/-- Who serves the next point. In a tie-break the serve changes after the first point
and then after every two. -/
def serving (f : Format) (s : State) : Side :=
  match tiebreak f s with
  | none => s.server
  | some _ => if ((s.ptsA + s.ptsB + 1) / 2) % 2 = 0 then s.server else s.server.other

def playAll (f : Format) (s : State) (ws : List Side) : State := ws.foldl (point f) s

def bestOfThree : Format := ⟨2, .tiebreak 6 7⟩

/-! ## A match can be won with fewer points -/

/-- A game won four points to two, and a game lost to love. -/
def closeGame : List Side := [.a, .a, .b, .b, .a, .a]
def loveGame : List Side := [.b, .b, .b, .b]

/-- A set of four love games lost and then six close games won. -/
def thiefSet : List Side :=
  (List.replicate 4 loveGame).flatten ++ (List.replicate 6 closeGame).flatten

def thief : List Side := thiefSet ++ thiefSet

/-- Side a wins this match two sets to love with 48 points against 56. -/
theorem fewer_points_can_win :
    (playAll bestOfThree (start .a) thief).setsA = 2 ∧
    (playAll bestOfThree (start .a) thief).setsB = 0 ∧
    thief.count .a = 48 ∧ thief.count .b = 56 := by decide +kernel

/-! ## Terminating fails. Deuce can recur forever -/

def play (f : Format) : Rules State Side State where
  yields s w s' := over f s = false ∧ s' = point f s w
  ok _ := True

def deuce : State := ⟨0, 0, 0, 0, 3, 3, .a⟩

/-- Advantage won and lost puts the score back at deuce. -/
theorem deuce_returns : point bestOfThree (point bestOfThree deuce .a) .b = deuce := by
  decide +kernel

theorem play_not_terminating : ¬ Terminating (play bestOfThree) := by
  intro ⟨clock, h⟩
  have h1 := h deuce .a (point bestOfThree deuce .a) trivial
    (And.intro (by decide +kernel) rfl)
  have h2 := h (point bestOfThree deuce .a) .b
    (point bestOfThree (point bestOfThree deuce .a) .b) trivial
    (And.intro (by decide +kernel) rfl)
  rw [deuce_returns] at h2
  omega

/-! ## Symmetric, on one instance -/

def swap (s : State) : State :=
  ⟨s.setsB, s.setsA, s.gamesB, s.gamesA, s.ptsB, s.ptsA, s.server.other⟩

/-- Exchanging the two players in the thief match exchanges the score and nothing else.
One instance, not the general statement. -/
theorem thief_mirrored :
    playAll bestOfThree (start .b) (thief.map Side.other) =
      swap (playAll bestOfThree (start .a) thief) := by decide +kernel

end Tennis
