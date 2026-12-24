/-
Go. Capture, suicide and scoring on an n by n board. `true` is Black.

Two points on which rule sets differ are parameters or separate functions here.
Tromp-Taylor and New Zealand rules allow a move that removes its own chain. Japanese,
Chinese and AGA rules forbid it. Area scoring counts stones and surrounded points.
Territory scoring counts surrounded points and prisoners.
-/
import Rulebook.Goals
import Rulebook.Grid

namespace Go
open Rulebook

abbrev Board := List (Option Bool)

/-- The points next to point `i`. -/
def nbrs (n i : Nat) : List Nat :=
  (if n ≤ i then [i - n] else []) ++ (if i + n < n * n then [i + n] else []) ++
  (if 0 < i % n then [i - 1] else []) ++ (if i % n + 1 < n then [i + 1] else [])

/-- The chain of stones that contains the stone on `i`. -/
def chain (n : Nat) (b : Board) (i : Nat) : List Nat :=
  match Grid.get b i with
  | some c => Grid.flood (nbrs n) (fun j => Grid.get b j == some c) (4 * n * n + 8) [i] []
  | none => []

def hasLiberty (n : Nat) (b : Board) (stones : List Nat) : Bool :=
  stones.any fun i => (nbrs n i).any fun j => (Grid.get b j).isNone

def removeAll (b : Board) (stones : List Nat) : Board :=
  stones.foldl (fun b i => Grid.set b i none) b

/-- Take every chain of colour `c` next to `i` that has no liberty. Returns the board and
the number of stones taken. -/
def capture (n : Nat) (b : Board) (c : Bool) (i : Nat) : Board × Nat :=
  (nbrs n i).foldl (fun acc j =>
    if Grid.get acc.1 j = some c then
      if hasLiberty n acc.1 (chain n acc.1 j) then acc
      else (removeAll acc.1 (chain n acc.1 j), acc.2 + (chain n acc.1 j).length)
    else acc) (b, 0)

/-- A stone of colour `p` on point `i`. The result is the board, the stones captured and
the stones the mover lost to suicide. `none` means the move is not allowed. -/
def play (n : Nat) (suicideAllowed : Bool) (b : Board) (p : Bool) (i : Nat) :
    Option (Board × Nat × Nat) :=
  if n * n ≤ i ∨ (Grid.get b i).isSome = true then none
  else
    let after := capture n (Grid.set b i (some p)) (!p) i
    let own := chain n after.1 i
    if hasLiberty n after.1 own then some (after.1, after.2, 0)
    else if suicideAllowed then some (removeAll after.1 own, after.2, own.length)
    else none

def stones (b : Board) (c : Bool) : Nat := (b.filter (· == some c)).length

/-- Empty points that reach stones of one colour only, counted for Black and for White. -/
def surrounded (n : Nat) (b : Board) : Nat × Nat :=
  let r := (List.range (n * n)).foldl (fun (acc : List Nat × Nat × Nat) i =>
    if (Grid.get b i).isSome || acc.1.contains i then acc
    else
      let reg := Grid.flood (nbrs n) (fun j => (Grid.get b j).isNone) (4 * n * n + 8) [i] []
      let tb := reg.any fun j => (nbrs n j).any fun k => Grid.get b k == some true
      let tw := reg.any fun j => (nbrs n j).any fun k => Grid.get b k == some false
      (reg ++ acc.1, acc.2.1 + (if tb && !tw then reg.length else 0),
        acc.2.2 + (if tw && !tb then reg.length else 0))) ([], 0, 0)
  (r.2.1, r.2.2)

/-- Black's area score minus White's, before komi. -/
def areaMargin (n : Nat) (b : Board) : Int :=
  (Int.ofNat (stones b true) + Int.ofNat (surrounded n b).1) -
    (Int.ofNat (stones b false) + Int.ofNat (surrounded n b).2)

/-! ## Area scoring against territory scoring -/

/-- If the stones on the board are the stones played less the stones lost, then the area
margin is the territory margin plus the difference in stones played. The two systems
can disagree only by that difference. -/
theorem area_minus_territory (stonesB stonesW pointsB pointsW playedB playedW lostB lostW : Int)
    (hB : stonesB = playedB - lostB) (hW : stonesW = playedW - lostW) :
    (stonesB + pointsB) - (stonesW + pointsW) =
      ((pointsB + lostW) - (pointsW + lostB)) + (playedB - playedW) := by omega

/-! ## Small boards the kernel can check -/

def corner : Board := [some false, some true, none, none, none, none, none, none, none]

/-- A white stone in the corner of a 3 by 3 board is captured when Black takes its last liberty. -/
theorem corner_capture :
    play 3 false corner true 3 =
      some ([none, some true, none, some true, none, none, none, none, none], 1, 0) := by
  decide +kernel

def eye : Board := [none, some true, none, some true, none, none, none, none, none]

/-- White playing into that corner is suicide. One family of rules forbids it and the
other removes the stone. -/
theorem suicide_rules_differ :
    play 3 false eye false 0 = none ∧ play 3 true eye false 0 = some (eye, 0, 1) := by
  decide +kernel

theorem corner_scores : areaMargin 3 eye = 9 := by decide +kernel

end Go
