/-
Xiangqi, Chinese chess.

The board has nine files and ten ranks. Square `i` is on rank `i / 9` and file `i % 9`.
Rank 0 is Red's back rank and Red moves first. The river lies between ranks 4 and 5. Each
palace is the three central files on a side's three back ranks.
-/
import Rulebook.Goals

namespace Xiangqi
open Rulebook

inductive Kind where
  | general | advisor | elephant | horse | chariot | cannon | soldier
  deriving DecidableEq

structure Piece where
  red : Bool
  kind : Kind
  deriving DecidableEq

abbrev Board := Array (Option Piece)

def pieceAt (b : Board) (i : Nat) : Option Piece := (b[i]?).getD none

def put (b : Board) (i : Nat) (v : Option Piece) : Board := b.setIfInBounds i v

structure Position where
  board : Board
  redToMove : Bool
  deriving DecidableEq

structure Move where
  src : Nat
  dst : Nat
  deriving DecidableEq

def onBoard (r c : Int) : Bool := 0 ≤ r && r < 10 && 0 ≤ c && c < 9

def sq (r c : Int) : Nat := (r * 9 + c).toNat

def cell (b : Board) (r c : Int) : Option Piece :=
  if onBoard r c then pieceAt b (sq r c) else none

def inPalace (red : Bool) (r c : Int) : Bool :=
  3 ≤ c && c ≤ 5 && (if red then 0 ≤ r && r ≤ 2 else 7 ≤ r && r ≤ 9)

def ownSide (red : Bool) (r : Int) : Bool := if red then r ≤ 4 else 5 ≤ r

def orth : List (Int × Int) := [(1, 0), (-1, 0), (0, 1), (0, -1)]
def diag : List (Int × Int) := [(1, 1), (1, -1), (-1, 1), (-1, -1)]

/-- Squares a chariot reaches along one line, the first piece met included. -/
def run (b : Board) (dr dc : Int) : Nat → Int → Int → List Nat
  | 0, _, _ => []
  | n + 1, r, c =>
    if onBoard (r + dr) (c + dc) then
      match pieceAt b (sq (r + dr) (c + dc)) with
      | none => sq (r + dr) (c + dc) :: run b dr dc n (r + dr) (c + dc)
      | some _ => [sq (r + dr) (c + dc)]
    else []

/-- The first piece on a line, if any. -/
def firstPiece (b : Board) (dr dc : Int) : Nat → Int → Int → Option Nat
  | 0, _, _ => none
  | n + 1, r, c =>
    if onBoard (r + dr) (c + dc) then
      match pieceAt b (sq (r + dr) (c + dc)) with
      | none => firstPiece b dr dc n (r + dr) (c + dc)
      | some _ => some (sq (r + dr) (c + dc))
    else none

/-- A cannon moves along empty squares and captures the first piece beyond exactly one
piece that it jumps. -/
def cannonLine (b : Board) (dr dc : Int) (r c : Int) : List Nat :=
  ((run b dr dc 10 r c).filter fun t => (pieceAt b t).isNone) ++
  (match firstPiece b dr dc 10 r c with
    | some screen =>
      (match firstPiece b dr dc 10 (Int.ofNat (screen / 9)) (Int.ofNat (screen % 9)) with
        | some t => [t]
        | none => [])
    | none => [])

/-- Where a piece on rank `r`, file `c` may go, before asking whose piece stands there. -/
def reach (b : Board) (pc : Piece) (r c : Int) : List Nat :=
  match pc.kind with
  | .general =>
    (orth.filterMap fun (d : Int × Int) => if inPalace pc.red (r + d.1) (c + d.2) then some (sq (r + d.1) (c + d.2)) else none) ++
    -- The generals may not face each other on an open file. Written as a capture, so that
    -- a move which opens the file leaves the mover's general attacked.
    (match firstPiece b (if pc.red then 1 else -1) 0 10 r c with
      | some t => if pieceAt b t == some ⟨!pc.red, .general⟩ then [t] else []
      | none => [])
  | .advisor =>
    diag.filterMap fun (d : Int × Int) => if inPalace pc.red (r + d.1) (c + d.2) then some (sq (r + d.1) (c + d.2)) else none
  | .elephant =>
    diag.filterMap fun (d : Int × Int) =>
      if onBoard (r + 2 * d.1) (c + 2 * d.2) && ownSide pc.red (r + 2 * d.1)
          && (cell b (r + d.1) (c + d.2)).isNone then
        some (sq (r + 2 * d.1) (c + 2 * d.2))
      else none
  | .horse =>
    orth.flatMap fun (d : Int × Int) =>
      if onBoard (r + d.1) (c + d.2) && (cell b (r + d.1) (c + d.2)).isNone then
        -- One step straight, then one step diagonally outward on either side.
        [((2 * d.1 + d.2 : Int), (2 * d.2 + d.1 : Int)), (2 * d.1 - d.2, 2 * d.2 - d.1)].filterMap
          fun (e : Int × Int) =>
          if onBoard (r + e.1) (c + e.2) then some (sq (r + e.1) (c + e.2)) else none
      else []
  | .chariot => orth.flatMap fun (d : Int × Int) => run b d.1 d.2 10 r c
  | .cannon => orth.flatMap fun (d : Int × Int) => cannonLine b d.1 d.2 r c
  | .soldier =>
    ([(if pc.red then (1 : Int) else -1, (0 : Int))] ++
      (if ownSide pc.red r then [] else [(0, 1), (0, -1)])).filterMap fun (d : Int × Int) =>
        if onBoard (r + d.1) (c + d.2) then some (sq (r + d.1) (c + d.2)) else none

def isOwn (b : Board) (red : Bool) (i : Nat) : Bool :=
  match pieceAt b i with
  | some pc => pc.red == red
  | none => false

def boardMoves (b : Board) (red : Bool) : List Move :=
  (List.range 90).flatMap fun i =>
    match pieceAt b i with
    | some pc =>
      if pc.red = red then
        ((reach b pc (Int.ofNat (i / 9)) (Int.ofNat (i % 9))).filter fun t => !isOwn b red t).map
          fun t => (⟨i, t⟩ : Move)
      else []
    | none => []

/-- Side `red` could capture the other general. -/
def attacksGeneral (b : Board) (red : Bool) : Bool :=
  (boardMoves b red).any fun m => pieceAt b m.dst == some ⟨!red, .general⟩

def play (p : Position) (m : Move) : Position :=
  ⟨put (put p.board m.src none) m.dst (pieceAt p.board m.src), !p.redToMove⟩

def inCheck (p : Position) : Bool := attacksGeneral p.board (!p.redToMove)

/-- A move is legal when it does not leave the mover's general to be taken. The flying
general capture exists only to enforce that, so it is never itself a legal move. -/
def legalMoves (p : Position) : List Move :=
  (boardMoves p.board p.redToMove).filter fun m =>
    !attacksGeneral (play p m).board (!p.redToMove) &&
      pieceAt p.board m.dst != some ⟨!p.redToMove, .general⟩

/-- A player with no legal move has lost, whether in check or not. -/
def lost (p : Position) : Bool := (legalMoves p).isEmpty

/-! ## Small positions the kernel can check -/

def boardOf (l : List (Nat × Piece)) : Board :=
  l.foldl (fun b x => put b x.1 (some x.2)) (List.replicate 90 none).toArray

/-- A red horse on e1 with a red soldier on e2 in front of it. -/
def hobbled : Board := boardOf [(4, ⟨true, .horse⟩), (13, ⟨true, .soldier⟩)]

/-- A piece next to the horse blocks both moves that begin in that direction. -/
theorem horse_leg :
    (reach hobbled ⟨true, .horse⟩ 0 4).length = 2 ∧
    (reach (boardOf [(4, ⟨true, .horse⟩)]) ⟨true, .horse⟩ 0 4).length = 4 := by decide +kernel

/-- A cannon on a1, a red soldier on a4 and a black chariot on a8. -/
def battery : Board :=
  boardOf [(0, ⟨true, .cannon⟩), (27, ⟨true, .soldier⟩), (63, ⟨false, .chariot⟩)]

/-- The cannon takes the chariot over the soldier, and cannot take it once the soldier is gone. -/
theorem cannon_needs_a_screen :
    63 ∈ reach battery ⟨true, .cannon⟩ 0 0 ∧
    63 ∉ (reach (put battery 27 none) ⟨true, .cannon⟩ 0 0).filter (fun t => (pieceAt battery t).isSome) := by
  decide +kernel

/-- The two generals on the e file with one red advisor between them. -/
def facing : Position :=
  ⟨boardOf [(4, ⟨true, .general⟩), (85, ⟨false, .general⟩), (13, ⟨true, .advisor⟩)], true⟩

/-- The advisor may not leave the file, because the generals would face each other. -/
theorem generals_may_not_face :
    inCheck facing = false ∧ (legalMoves facing).all (fun m => m.src != 13) = true ∧
    (boardMoves facing.board true).any (fun m => m.src == 13) = true := by decide +kernel

/-! ## Without rules on repetition a game need not end -/

structure State where
  pos : Position

def game : Rules State Move State where
  yields s m s' := m ∈ legalMoves s.pos ∧ s' = ⟨play s.pos m⟩
  ok _ := True

/-- The generals on different files. -/
def twoGenerals : Position :=
  ⟨boardOf [(3, ⟨true, .general⟩), (86, ⟨false, .general⟩)], true⟩

theorem generals_return :
    (⟨3, 12⟩ : Move) ∈ legalMoves twoGenerals ∧
    (⟨86, 77⟩ : Move) ∈ legalMoves (play twoGenerals ⟨3, 12⟩) ∧
    (⟨12, 3⟩ : Move) ∈ legalMoves (play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩) ∧
    (⟨77, 86⟩ : Move) ∈ legalMoves (play (play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩) ⟨12, 3⟩) ∧
    play (play (play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩) ⟨12, 3⟩) ⟨77, 86⟩ = twoGenerals := by
  decide +kernel

/-- The moves alone do not end a game. Rules on repetition, which differ between
federations and are not modeled here, are what do. -/
theorem game_not_terminating : ¬ Terminating game := by
  intro ⟨clock, h⟩
  obtain ⟨h1, h2, h3, h4, h5⟩ := generals_return
  have a1 := h ⟨twoGenerals⟩ _ ⟨play twoGenerals ⟨3, 12⟩⟩ trivial (And.intro h1 rfl)
  have a2 := h ⟨play twoGenerals ⟨3, 12⟩⟩ _ ⟨play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩⟩ trivial
    (And.intro h2 rfl)
  have a3 := h ⟨play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩⟩ _
    ⟨play (play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩) ⟨12, 3⟩⟩ trivial (And.intro h3 rfl)
  have a4 := h ⟨play (play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩) ⟨12, 3⟩⟩ _
    ⟨play (play (play (play twoGenerals ⟨3, 12⟩) ⟨86, 77⟩) ⟨12, 3⟩) ⟨77, 86⟩⟩ trivial
    (And.intro h4 rfl)
  rw [h5] at a4
  omega

end Xiangqi
