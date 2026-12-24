/-
Chess. FIDE Laws of Chess in force from 1 January 2023.
Article 3 (the moves of the pieces), Article 5 (the end of the game) and Article 9.6.2
(the automatic draw after 75 moves by each player without a pawn move or a capture).

Squares are numbered 0 to 63. Square 0 is a1, square 7 is h1 and square 63 is h8,
so the file of square `i` is `i % 8` and its rank is `i / 8`.

Everything is structural recursion over lists, so the kernel can evaluate any definition
here on a concrete position. No dependencies beyond core Lean.
-/

namespace Chess

inductive Color where
  | white | black
  deriving DecidableEq

def Color.other : Color → Color
  | .white => .black
  | .black => .white

inductive Kind where
  | pawn | knight | bishop | rook | queen | king
  deriving DecidableEq

structure Piece where
  color : Color
  kind : Kind
  deriving DecidableEq

abbrev Board := Array (Option Piece)

/-- The piece on square `i`. A square off the board is empty. -/
def pieceAt (b : Board) (i : Nat) : Option Piece := (b[i]?).getD none

/-- Write `v` on square `i`. Writing off the board changes nothing. -/
def put (b : Board) (i : Nat) (v : Option Piece) : Board := b.setIfInBounds i v

/-- A position in the sense of Article 9.2.3, without the move counter. -/
structure Position where
  board : Board
  turn : Color
  /-- White has not lost the right to castle with the h1 rook (Article 3.8.2.1). -/
  wk : Bool
  wq : Bool
  bk : Bool
  bq : Bool
  /-- The square a pawn has just passed over by advancing two squares (Article 3.7.3.1). -/
  ep : Option Nat
  deriving DecidableEq

structure Move where
  src : Nat
  dst : Nat
  promo : Option Kind
  deriving DecidableEq

/-! ## Article 3.2 to 3.6 and 3.8.1. Pieces other than the pawn -/

def isEmpty (b : Board) (i : Nat) : Bool := (pieceAt b i).isNone

def isOwn (b : Board) (c : Color) (i : Nat) : Bool :=
  match pieceAt b i with
  | some pc => pc.color == c
  | none => false

def isEnemy (b : Board) (c : Color) (i : Nat) : Bool :=
  match pieceAt b i with
  | some pc => pc.color != c
  | none => false

def onBoard (f r : Int) : Bool := 0 ≤ f && f < 8 && 0 ≤ r && r < 8

def sq (f r : Int) : Nat := (r * 8 + f).toNat

/-- Squares reached along one line. The line stops before a piece of colour `c`
and on a piece of the other colour (Articles 3.2 to 3.5). -/
def ray (b : Board) (c : Color) (df dr : Int) : Nat → Int → Int → List Nat
  | 0, _, _ => []
  | n + 1, f, r =>
    if onBoard (f + df) (r + dr) then
      match pieceAt b (sq (f + df) (r + dr)) with
      | none => sq (f + df) (r + dr) :: ray b c df dr n (f + df) (r + dr)
      | some pc => if pc.color = c then [] else [sq (f + df) (r + dr)]
    else []

def slides (b : Board) (c : Color) (i : Nat) (dirs : List (Int × Int)) : List Nat :=
  dirs.flatMap fun d => ray b c d.1 d.2 7 (Int.ofNat (i % 8)) (Int.ofNat (i / 8))

def steps (b : Board) (c : Color) (i : Nat) (offs : List (Int × Int)) : List Nat :=
  offs.filterMap fun d =>
    if onBoard (Int.ofNat (i % 8) + d.1) (Int.ofNat (i / 8) + d.2)
        && !isOwn b c (sq (Int.ofNat (i % 8) + d.1) (Int.ofNat (i / 8) + d.2)) then
      some (sq (Int.ofNat (i % 8) + d.1) (Int.ofNat (i / 8) + d.2))
    else none

def rookDirs : List (Int × Int) := [(1, 0), (-1, 0), (0, 1), (0, -1)]
def bishopDirs : List (Int × Int) := [(1, 1), (1, -1), (-1, 1), (-1, -1)]
def knightOffs : List (Int × Int) :=
  [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]

def pieceTargets (b : Board) (c : Color) (i : Nat) : Kind → List Nat
  | .knight => steps b c i knightOffs
  | .king => steps b c i (rookDirs ++ bishopDirs)
  | .bishop => slides b c i bishopDirs
  | .rook => slides b c i rookDirs
  | .queen => slides b c i (rookDirs ++ bishopDirs)
  | .pawn => []

/-! ## Article 3.7. The pawn -/

inductive PawnStep where
  | push | double | take
  deriving DecidableEq

/-- Where a pawn on square `i` could go on an otherwise suitable board. Geometry only. -/
def pawnCands (c : Color) (i : Nat) : List (Nat × PawnStep) :=
  match c with
  | .white =>
    (if i / 8 < 7 then [(i + 8, .push)] else []) ++
    (if i / 8 = 1 then [(i + 16, .double)] else []) ++
    (if i / 8 < 7 ∧ 0 < i % 8 then [(i + 7, .take)] else []) ++
    (if i / 8 < 7 ∧ i % 8 < 7 then [(i + 9, .take)] else [])
  | .black =>
    (if 0 < i / 8 then [(i - 8, .push)] else []) ++
    (if i / 8 = 6 then [(i - 16, .double)] else []) ++
    (if 0 < i / 8 ∧ 0 < i % 8 then [(i - 9, .take)] else []) ++
    (if 0 < i / 8 ∧ i % 8 < 7 then [(i - 7, .take)] else [])

/-- What the board must show for a candidate to be a move (Articles 3.7.1 to 3.7.3.2).
An en passant capture needs the passed-over square to be empty and the opposing pawn
to stand beside the capturing pawn. -/
def pawnOk (b : Board) (c : Color) (ep : Option Nat) (i : Nat) (x : Nat × PawnStep) : Bool :=
  match x.2 with
  | .push => isEmpty b x.1
  | .double => isEmpty b x.1 && isEmpty b ((i + x.1) / 2)
  | .take =>
    isEnemy b c x.1 ||
      (ep == some x.1 && isEmpty b x.1 &&
        pieceAt b (i / 8 * 8 + x.1 % 8) == some ⟨c.other, .pawn⟩)

def pawnTargets (b : Board) (c : Color) (ep : Option Nat) (i : Nat) : List Nat :=
  ((pawnCands c i).filter (pawnOk b c ep i)).map (·.1)

def promoKinds : List Kind := [.queen, .rook, .bishop, .knight]

/-- Article 3.7.3.3. A pawn that reaches the far rank becomes a queen, rook, bishop or knight. -/
def pawnMoves (b : Board) (c : Color) (ep : Option Nat) (i : Nat) : List Move :=
  (pawnTargets b c ep i).flatMap fun t =>
    if t / 8 = 7 ∨ t / 8 = 0 then promoKinds.map (fun k => (⟨i, t, some k⟩ : Move))
    else [⟨i, t, none⟩]

/-! ## Moves before the king's safety is considered -/

def pieceMoves (b : Board) (ep : Option Nat) (i : Nat) (pc : Piece) : List Move :=
  match pc.kind with
  | .pawn => pawnMoves b pc.color ep i
  | k => (pieceTargets b pc.color i k).map fun t => (⟨i, t, none⟩ : Move)

def movesAt (b : Board) (c : Color) (ep : Option Nat) (i : Nat) : List Move :=
  match pieceAt b i with
  | some pc => if pc.color = c then pieceMoves b ep i pc else []
  | none => []

/-- Every move of colour `c` under Articles 3.2 to 3.8.1, castling excluded. -/
def basicMoves (b : Board) (c : Color) (ep : Option Nat) : List Move :=
  (List.range 64).flatMap (movesAt b c ep)

/-- Colour `c` could capture the other king. Article 3.1.2 defines an attack as a possible
capture, and Article 3.1.3 says the attack counts even when the capture would expose
the attacker's own king. That is why this uses `basicMoves`. -/
def attacksKing (b : Board) (c : Color) (ep : Option Nat) : Bool :=
  (basicMoves b c ep).any fun m => pieceAt b m.dst == some ⟨c.other, .king⟩

/-- Article 3.9.1. The king of the player to move is attacked. -/
def inCheck (p : Position) : Bool := attacksKing p.board p.turn.other none

/-! ## Making a move -/

def placedPiece (pc : Piece) (promo : Option Kind) : Piece :=
  match promo with
  | some k => if pc.kind = .pawn then ⟨pc.color, k⟩ else pc
  | none => pc

/-- The mover is a pawn that changes file onto the empty en passant square. -/
def epFlag (b : Board) (ep : Option Nat) (m : Move) (pc : Piece) : Bool :=
  pc.kind == .pawn && ep == some m.dst && (pieceAt (put b m.src none) m.dst).isNone
    && m.dst % 8 != m.src % 8

def afterEp (b : Board) (flag : Bool) (victim : Nat) : Board :=
  if flag then put b victim none else b

/-- Move whatever stands on `a` to `c`. -/
def relocate (b : Board) (a c : Nat) : Board := put (put b a none) c (pieceAt b a)

/-- Article 3.8.2. When the king moves two squares along its rank, the rook crosses it. -/
def afterCastle (b : Board) (isKing : Bool) (src dst : Nat) : Board :=
  if isKing && dst == src + 2 then relocate b (src / 8 * 8 + 7) (src / 8 * 8 + 5)
  else if isKing && src == dst + 2 then relocate b (src / 8 * 8) (src / 8 * 8 + 3)
  else b

def boardAfter (b : Board) (ep : Option Nat) (m : Move) (pc : Piece) : Board :=
  afterCastle
    (put (afterEp (put b m.src none) (epFlag b ep m pc) (m.src / 8 * 8 + m.dst % 8))
      m.dst (some (placedPiece pc m.promo)))
    (pc.kind == .king) m.src m.dst

/-- The position after a move. Total, so it also answers for moves that are not legal. -/
def step (p : Position) (m : Move) : Position :=
  match pieceAt p.board m.src with
  | none => { p with turn := p.turn.other, ep := none }
  | some pc =>
    { board := boardAfter p.board p.ep m pc
      turn := p.turn.other
      wk := p.wk && m.src != 4 && m.src != 7 && m.dst != 7
      wq := p.wq && m.src != 4 && m.src != 0 && m.dst != 0
      bk := p.bk && m.src != 60 && m.src != 63 && m.dst != 63
      bq := p.bq && m.src != 60 && m.src != 56 && m.dst != 56
      ep :=
        if pc.kind == .pawn && (m.dst == m.src + 16 || m.src == m.dst + 16) then
          some ((m.src + m.dst) / 2)
        else none }

/-- The move is a pawn move or a capture, which restarts the count of Article 9.6.2. -/
def zeroing (p : Position) (m : Move) : Bool :=
  match pieceAt p.board m.src with
  | none => false
  | some pc => pc.kind == .pawn || (pieceAt (put p.board m.src none) m.dst).isSome

/-! ## Article 3.8.2. Castling -/

/-- The king would be attacked on the square it crosses (Article 3.8.2.2). -/
def crossesAttack (p : Position) (src mid : Nat) : Bool :=
  attacksKing (step p ⟨src, mid, none⟩).board p.turn.other none

def castleMoves (p : Position) : List Move :=
  match p.turn with
  | .white =>
    (if p.wk = true ∧ pieceAt p.board 4 = some ⟨.white, .king⟩ ∧
          pieceAt p.board 7 = some ⟨.white, .rook⟩ ∧ isEmpty p.board 5 = true ∧
          isEmpty p.board 6 = true ∧ inCheck p = false ∧ crossesAttack p 4 5 = false
      then [(⟨4, 6, none⟩ : Move)] else []) ++
    (if p.wq = true ∧ pieceAt p.board 4 = some ⟨.white, .king⟩ ∧
          pieceAt p.board 0 = some ⟨.white, .rook⟩ ∧ isEmpty p.board 1 = true ∧
          isEmpty p.board 2 = true ∧ isEmpty p.board 3 = true ∧ inCheck p = false ∧
          crossesAttack p 4 3 = false
      then [(⟨4, 2, none⟩ : Move)] else [])
  | .black =>
    (if p.bk = true ∧ pieceAt p.board 60 = some ⟨.black, .king⟩ ∧
          pieceAt p.board 63 = some ⟨.black, .rook⟩ ∧ isEmpty p.board 61 = true ∧
          isEmpty p.board 62 = true ∧ inCheck p = false ∧ crossesAttack p 60 61 = false
      then [(⟨60, 62, none⟩ : Move)] else []) ++
    (if p.bq = true ∧ pieceAt p.board 60 = some ⟨.black, .king⟩ ∧
          pieceAt p.board 56 = some ⟨.black, .rook⟩ ∧ isEmpty p.board 57 = true ∧
          isEmpty p.board 58 = true ∧ isEmpty p.board 59 = true ∧ inCheck p = false ∧
          crossesAttack p 60 59 = false
      then [(⟨60, 58, none⟩ : Move)] else [])

/-! ## Article 3.9.2. Legal moves -/

/-- The player who has just moved left a king that can be captured. -/
def exposed (p : Position) : Bool := attacksKing p.board p.turn p.ep

/-- A move is legal when it follows Article 3 and does not leave the mover's king attacked. -/
def legalMoves (p : Position) : List Move :=
  (basicMoves p.board p.turn p.ep ++ castleMoves p).filter fun m => !exposed (step p m)

/-! ## Article 5 and Article 9.6.2. How the game ends -/

/-- A position together with the count of half-moves since the last pawn move or capture. -/
structure State where
  pos : Position
  clock : Nat
  deriving DecidableEq

def State.step (s : State) (m : Move) : State :=
  ⟨Chess.step s.pos m, if zeroing s.pos m then 0 else s.clock + 1⟩

/-- Article 5.1.1. -/
def mated (p : Position) : Bool := inCheck p && (legalMoves p).isEmpty

/-- Article 5.2.1. -/
def stalemated (p : Position) : Bool := !inCheck p && (legalMoves p).isEmpty

inductive Result where
  | win (c : Color)
  | draw
  | open
  deriving DecidableEq

/-- The ruling on a state. Checkmate is asked first, as the last sentence of 9.6.2 requires. -/
def result (s : State) : Result :=
  if mated s.pos then .win s.pos.turn.other
  else if stalemated s.pos then .draw
  else if 150 ≤ s.clock then .draw
  else .open

/-! ## The initial position (Article 2.3) -/

def backRow (c : Color) : List (Option Piece) :=
  [Kind.rook, .knight, .bishop, .queen, .king, .bishop, .knight, .rook].map fun k => some (Piece.mk c k)

def startBoard : Board :=
  (backRow .white ++ List.replicate 8 (some (Piece.mk .white .pawn)) ++ List.replicate 32 none ++
    List.replicate 8 (some (Piece.mk .black .pawn)) ++ backRow .black).toArray

def start : State := ⟨⟨startBoard, .white, true, true, true, true, none⟩, 0⟩

example : (legalMoves start.pos).length = 20 := by decide +kernel

end Chess
