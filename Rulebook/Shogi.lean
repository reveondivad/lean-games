/-
Shogi, as played under the rules of the Japan Shogi Association.

The board is nine by nine. Square `i` is in row `i / 9` and column `i % 9`. Row 0 is rank a,
the far side for Black, and column 0 is file 9. Black, who moves first, advances toward
row 0. A captured piece goes to the captor's hand and can be dropped back on the board.
-/
import Rulebook.Goals

namespace Shogi
open Rulebook

inductive Kind where
  | pawn | lance | knight | silver | gold | bishop | rook | king
  deriving DecidableEq

structure Piece where
  black : Bool
  kind : Kind
  promoted : Bool
  deriving DecidableEq

abbrev Board := Array (Option Piece)

def pieceAt (b : Board) (i : Nat) : Option Piece := (b[i]?).getD none

def put (b : Board) (i : Nat) (v : Option Piece) : Board := b.setIfInBounds i v

/-- Where a kind is counted in a hand. A hand lists pawns, lances, knights, silvers, golds,
bishops and rooks. -/
def Kind.slot : Kind → Nat
  | .pawn => 0 | .lance => 1 | .knight => 2 | .silver => 3
  | .gold => 4 | .bishop => 5 | .rook => 6 | .king => 7

def handKinds : List Kind := [.pawn, .lance, .knight, .silver, .gold, .bishop, .rook]

structure Position where
  board : Board
  blackToMove : Bool
  handB : List Nat
  handW : List Nat
  deriving DecidableEq

inductive Move where
  | step (src dst : Nat) (promote : Bool)
  | drop (kind : Kind) (dst : Nat)
  deriving DecidableEq

/-! ## How the pieces move -/

def orth : List (Int × Int) := [(1, 0), (-1, 0), (0, 1), (0, -1)]
def diag : List (Int × Int) := [(1, 1), (1, -1), (-1, 1), (-1, -1)]

def goldSteps (f : Int) : List (Int × Int) :=
  [(f, -1), (f, 0), (f, 1), (0, -1), (0, 1), (-f, 0)]

/-- Single steps of a piece. `f` is the row direction it advances in. A promoted pawn,
lance, knight or silver moves as a gold. A promoted bishop or rook adds the king's steps
it lacks. -/
def steps (pc : Piece) : List (Int × Int) :=
  if pc.promoted then
    match pc.kind with
    | .bishop => orth
    | .rook => diag
    | _ => goldSteps (if pc.black then -1 else 1)
  else
    match pc.kind with
    | .pawn => [(if pc.black then -1 else 1, 0)]
    | .knight => [(if pc.black then -2 else 2, -1), (if pc.black then -2 else 2, 1)]
    | .silver =>
      [(if pc.black then -1 else 1, -1), (if pc.black then -1 else 1, 0),
        (if pc.black then -1 else 1, 1), (if pc.black then 1 else -1, -1),
        (if pc.black then 1 else -1, 1)]
    | .gold => goldSteps (if pc.black then -1 else 1)
    | .king => orth ++ diag
    | _ => []

/-- Lines a piece runs along. -/
def rays (pc : Piece) : List (Int × Int) :=
  match pc.kind with
  | .lance => if pc.promoted then [] else [(if pc.black then -1 else 1, 0)]
  | .bishop => diag
  | .rook => orth
  | _ => []

def onBoard (r c : Int) : Bool := 0 ≤ r && r < 9 && 0 ≤ c && c < 9

def sq (r c : Int) : Nat := (r * 9 + c).toNat

def isOwn (b : Board) (black : Bool) (i : Nat) : Bool :=
  match pieceAt b i with
  | some pc => pc.black == black
  | none => false

def ray (b : Board) (black : Bool) (dr dc : Int) : Nat → Int → Int → List Nat
  | 0, _, _ => []
  | n + 1, r, c =>
    if onBoard (r + dr) (c + dc) then
      match pieceAt b (sq (r + dr) (c + dc)) with
      | none => sq (r + dr) (c + dc) :: ray b black dr dc n (r + dr) (c + dc)
      | some pc => if pc.black = black then [] else [sq (r + dr) (c + dc)]
    else []

def targets (b : Board) (i : Nat) (pc : Piece) : List Nat :=
  ((steps pc).filterMap fun d =>
    if onBoard (Int.ofNat (i / 9) + d.1) (Int.ofNat (i % 9) + d.2)
        && !isOwn b pc.black (sq (Int.ofNat (i / 9) + d.1) (Int.ofNat (i % 9) + d.2)) then
      some (sq (Int.ofNat (i / 9) + d.1) (Int.ofNat (i % 9) + d.2))
    else none) ++
  (rays pc).flatMap fun d => ray b pc.black d.1 d.2 8 (Int.ofNat (i / 9)) (Int.ofNat (i % 9))

/-! ## Promotion -/

/-- The three far rows. -/
def inZone (black : Bool) (i : Nat) : Bool := if black then i / 9 < 3 else 6 ≤ i / 9

def canPromote (pc : Piece) : Bool := !pc.promoted && pc.kind != .gold && pc.kind != .king

/-- A piece of this kind on square `i` could never move again. A pawn or a lance may not
stand on the last row, nor a knight on the last two. -/
def stuck (black : Bool) (k : Kind) (i : Nat) : Bool :=
  match k with
  | .pawn => (if black then i / 9 else 8 - i / 9) == 0
  | .lance => (if black then i / 9 else 8 - i / 9) == 0
  | .knight => (if black then i / 9 else 8 - i / 9) < 2
  | _ => false

/-- Promotion is offered when a move starts or ends in the zone, and it is compulsory when
the piece would otherwise be stuck. -/
def stepMoves (b : Board) (i : Nat) (pc : Piece) : List Move :=
  (targets b i pc).flatMap fun t =>
    (if canPromote pc && (inZone pc.black i || inZone pc.black t) then [Move.step i t true] else []) ++
    (if pc.promoted || !stuck pc.black pc.kind t then [Move.step i t false] else [])

def boardMoves (b : Board) (black : Bool) : List Move :=
  (List.range 81).flatMap fun i =>
    match pieceAt b i with
    | some pc => if pc.black = black then stepMoves b i pc else []
    | none => []

/-- Side `black` could capture the other king. -/
def attacksKing (b : Board) (black : Bool) : Bool :=
  (boardMoves b black).any fun m =>
    match m with
    | .step _ t _ => pieceAt b t == some ⟨!black, .king, false⟩
    | .drop _ _ => false

/-! ## Drops -/

def hand (p : Position) (black : Bool) : List Nat := if black then p.handB else p.handW

/-- An unpromoted pawn of that side already stands on the file. -/
def pawnOnFile (b : Board) (black : Bool) (c : Nat) : Bool :=
  (List.range 9).any fun r => pieceAt b (r * 9 + c) == some ⟨black, .pawn, false⟩

/-- A piece in hand may be dropped on an empty square where it is not stuck. A pawn may not
be dropped on a file that already holds an unpromoted pawn of the same side. -/
def dropMoves (p : Position) : List Move :=
  handKinds.flatMap fun k =>
    if 0 < (hand p p.blackToMove).getD k.slot 0 then
      (List.range 81).filterMap fun t =>
        if (pieceAt p.board t).isNone && !stuck p.blackToMove k t
            && !(k == .pawn && pawnOnFile p.board p.blackToMove (t % 9)) then
          some (Move.drop k t)
        else none
    else []

/-! ## Making a move -/

def bump (h : List Nat) (slot : Nat) (up : Bool) : List Nat :=
  h.set slot (if up then h.getD slot 0 + 1 else h.getD slot 0 - 1)

def gain (h : List Nat) (captured : Option Piece) : List Nat :=
  match captured with
  | some q => bump h q.kind.slot true
  | none => h

def play (p : Position) (m : Move) : Position :=
  match m with
  | .step s t promote =>
    match pieceAt p.board s with
    | none => { p with blackToMove := !p.blackToMove }
    | some pc =>
      { board := put (put p.board s none) t (some ⟨pc.black, pc.kind, pc.promoted || promote⟩)
        blackToMove := !p.blackToMove
        handB := if p.blackToMove then gain p.handB (pieceAt p.board t) else p.handB
        handW := if p.blackToMove then p.handW else gain p.handW (pieceAt p.board t) }
  | .drop k t =>
    { board := put p.board t (some ⟨p.blackToMove, k, false⟩)
      blackToMove := !p.blackToMove
      handB := if p.blackToMove then bump p.handB k.slot false else p.handB
      handW := if p.blackToMove then p.handW else bump p.handW k.slot false }

/-! ## Legal moves -/

def inCheck (p : Position) : Bool := attacksKing p.board (!p.blackToMove)

/-- Moves that follow the rules above and do not leave the mover's king to be taken. -/
def safeMoves (p : Position) : List Move :=
  (boardMoves p.board p.blackToMove ++ dropMoves p).filter fun m =>
    !attacksKing (play p m).board (!p.blackToMove)

/-- A pawn may not be dropped to give checkmate. The test looks one level deep. It does not
ask whether a pawn drop that answers the check would itself be such a mate. -/
def legalMoves (p : Position) : List Move :=
  (safeMoves p).filter fun m =>
    match m with
    | .drop .pawn _ => !(inCheck (play p m) && (safeMoves (play p m)).isEmpty)
    | _ => true

def mated (p : Position) : Bool := inCheck p && (legalMoves p).isEmpty

/-! ## Small positions the kernel can check -/

def boardOf (l : List (Nat × Piece)) : Board :=
  l.foldl (fun b x => put b x.1 (some x.2)) (List.replicate 81 none).toArray

/-- Black king on 5i, white king on 5a, a black pawn on 5e, and a pawn in Black's hand. -/
def filePos : Position :=
  ⟨boardOf [(76, ⟨true, .king, false⟩), (4, ⟨false, .king, false⟩), (40, ⟨true, .pawn, false⟩)],
    true, [1, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0]⟩

/-- No second pawn on the file, and no pawn on the last row. The pawn in hand can be dropped
on 64 squares. Three squares are occupied, six more lie on the pawn's file and eight more
on the far row. -/
theorem pawn_drop_squares :
    ((legalMoves filePos).filter fun m => match m with
      | .drop _ _ => true
      | .step _ _ _ => false).length = 64 ∧
    Move.drop .pawn 49 ∉ legalMoves filePos ∧ Move.drop .pawn 0 ∉ legalMoves filePos := by
  decide +kernel

/-- White king on 1a, a white knight beside it on 2a, a black gold on 1c, and a pawn in
Black's hand. -/
def cornerPos : Position :=
  ⟨boardOf [(8, ⟨false, .king, false⟩), (7, ⟨false, .knight, false⟩),
      (26, ⟨true, .gold, false⟩), (76, ⟨true, .king, false⟩)],
    true, [1, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0]⟩

/-- The pawn dropped in front of that king would be mate, so the drop is not legal, though
it breaks no other rule. -/
theorem no_mate_by_pawn_drop :
    Move.drop .pawn 17 ∈ safeMoves cornerPos ∧ Move.drop .pawn 17 ∉ legalMoves cornerPos := by
  decide +kernel

/-! ## Without the repetition rule a game need not end -/

structure State where
  pos : Position

def game : Rules State Move State where
  yields s m s' := m ∈ legalMoves s.pos ∧ s' = ⟨play s.pos m⟩
  ok _ := True

def twoKings : Position :=
  ⟨boardOf [(76, ⟨true, .king, false⟩), (4, ⟨false, .king, false⟩)],
    true, [0, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0]⟩

def kingTo (p : Position) (s t : Nat) : Position := play p (.step s t false)

/-- Each king steps aside and back. -/
theorem kings_return :
    Move.step 76 75 false ∈ legalMoves twoKings ∧
    Move.step 4 3 false ∈ legalMoves (kingTo twoKings 76 75) ∧
    Move.step 75 76 false ∈ legalMoves (kingTo (kingTo twoKings 76 75) 4 3) ∧
    Move.step 3 4 false ∈ legalMoves (kingTo (kingTo (kingTo twoKings 76 75) 4 3) 75 76) ∧
    kingTo (kingTo (kingTo (kingTo twoKings 76 75) 4 3) 75 76) 3 4 = twoKings := by
  decide +kernel

/-- The moves alone do not end a game. The repetition rule is what does. -/
theorem game_not_terminating : ¬ Terminating game := by
  intro ⟨clock, h⟩
  obtain ⟨h1, h2, h3, h4, h5⟩ := kings_return
  have a1 := h ⟨twoKings⟩ _ ⟨kingTo twoKings 76 75⟩ trivial (And.intro h1 rfl)
  have a2 := h ⟨kingTo twoKings 76 75⟩ _ ⟨kingTo (kingTo twoKings 76 75) 4 3⟩ trivial
    (And.intro h2 rfl)
  have a3 := h ⟨kingTo (kingTo twoKings 76 75) 4 3⟩ _
    ⟨kingTo (kingTo (kingTo twoKings 76 75) 4 3) 75 76⟩ trivial (And.intro h3 rfl)
  have a4 := h ⟨kingTo (kingTo (kingTo twoKings 76 75) 4 3) 75 76⟩ _
    ⟨kingTo (kingTo (kingTo (kingTo twoKings 76 75) 4 3) 75 76) 3 4⟩ trivial (And.intro h4 rfl)
  rw [h5] at a4
  omega

end Shogi
