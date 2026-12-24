/-
Chess before the reform of the late fifteenth century. The counsellor (fers) stepped one square
diagonally and the elephant (alfil) leapt two squares diagonally. The reform gave their squares
to the queen and the bishop. Squares are numbered 0 to 63, with file `s % 8` and rank `s / 8`.
All statements are about an empty board.
-/
namespace OldChess

/-- `a` and `b` are exactly `d` apart. -/
def apart (d a b : Nat) : Bool := a + d == b || b + d == a

def fers (s t : Nat) : Bool := apart 1 (s % 8) (t % 8) && apart 1 (s / 8) (t / 8)

def alfil (s t : Nat) : Bool := apart 2 (s % 8) (t % 8) && apart 2 (s / 8) (t / 8)

def bishop (s t : Nat) : Bool :=
  s != t && (s % 8 + t / 8 == t % 8 + s / 8 || s % 8 + s / 8 == t % 8 + t / 8)

def rook (s t : Nat) : Bool := s != t && (s % 8 == t % 8 || s / 8 == t / 8)

def queen (s t : Nat) : Bool := bishop s t || rook s t

/-- The squares a piece can move to from `s`. -/
def moves (piece : Nat → Nat → Bool) (s : Nat) : List Nat := (List.range 64).filter (piece s)

/-- A set of squares is a number whose bit `t` says whether square `t` is in the set. -/
def movesMask (piece : Nat → Nat → Bool) (s : Nat) : Nat :=
  (List.range 64).foldl (fun m t => if piece s t then m ||| (1 <<< t) else m) 0

/-- One more move: the squares seen so far and those one move from them. -/
def grow (piece : Nat → Nat → Bool) (seen : Nat) : Nat :=
  (List.range 64).foldl (fun m u => if seen.testBit u then m ||| movesMask piece u else m) seen

def iter (f : Nat → Nat) : Nat → Nat → Nat
  | 0, m => m
  | n + 1, m => iter f n (f m)

/-- The squares a piece reaches from `s` in at most `rounds` moves. -/
def reach (piece : Nat → Nat → Bool) (rounds s : Nat) : Nat := iter (grow piece) rounds (1 <<< s)

def size (m : Nat) : Nat := ((List.range 64).filter m.testBit).length

/-- After `rounds` moves the piece has reached `n` squares, and one more move adds none. -/
def settles (piece : Nat → Nat → Bool) (rounds s n : Nat) : Bool :=
  grow piece (reach piece rounds s) == reach piece rounds s && size (reach piece rounds s) == n

/-- **The elephant reaches eight squares.** From any square of the board the alfil can ever
stand on eight squares of the sixty-four. -/
theorem alfil_reaches_eight :
    ((List.range 64).all fun s => settles alfil 4 s 8) = true := by decide +kernel

/-- The four elephants of the opening position, on c1, f1, c8 and f8, can never meet. Their
circuits share no square. -/
theorem elephants_never_meet :
    ([(2, 5), (2, 58), (2, 61), (5, 58), (5, 61), (58, 61)].all fun p =>
      reach alfil 4 p.1 &&& reach alfil 4 p.2 == 0) = true := by decide +kernel

/-- The counsellor on d1 or d8 reaches the 32 squares of its color, in up to seven moves. -/
theorem fers_reaches_32 : (settles fers 7 3 32 && settles fers 7 59 32) = true := by
  decide +kernel

/-- A bishop reaches 32 squares within two moves, and the queen all 64. -/
theorem bishop_reaches_32 : (settles bishop 2 2 32 && settles bishop 2 5 32) = true := by
  decide +kernel

theorem queen_reaches_64 : settles queen 2 3 64 = true := by decide +kernel

/-- The reform changed how far a piece goes in one move and left its squares alone. The old
counsellor on d1 and the bishop on f1 reach the same 32 squares. -/
theorem same_squares_slower : (reach fers 7 3 == reach bishop 2 5) = true := by decide +kernel

/-- The most squares one move can reach from the best square. -/
def mobility (piece : Nat → Nat → Bool) : Nat :=
  ((List.range 64).map fun s => (moves piece s).length).foldl max 0

/-- **The reform in four numbers.** The counsellor moved to at most 4 squares and the queen
moves to 27. The elephant moved to at most 4 and the bishop moves to 13. -/
theorem reform_mobility :
    mobility fers = 4 ∧ mobility queen = 27 ∧ mobility alfil = 4 ∧ mobility bishop = 13 := by
  decide +kernel

end OldChess
