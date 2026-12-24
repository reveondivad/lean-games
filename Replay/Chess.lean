/-
Replay runner for the chess model. Requests arrive on standard input, one per line,
with fields separated by tabs.

  P  id  fen  depth          -> id  number of move sequences of that length
  G  id  fen  moves          -> id  verdict  plies  legal  hashMoves  hashFens  finalFen  status  mirror
  D  id  fen  moves          -> one line per position, for finding the first difference

`moves` are in long algebraic form (e2e4, e7e8q) separated by spaces.
-/
import Rulebook.Chess
open Chess

def kindOfChar (c : Char) : Option Kind :=
  match c.toLower with
  | 'p' => some .pawn | 'n' => some .knight | 'b' => some .bishop
  | 'r' => some .rook | 'q' => some .queen | 'k' => some .king
  | _ => none

def charOfKind : Kind → Char
  | .pawn => 'p' | .knight => 'n' | .bishop => 'b' | .rook => 'r' | .queen => 'q' | .king => 'k'

def charOfPiece (pc : Piece) : Char :=
  if pc.color = .white then (charOfKind pc.kind).toUpper else charOfKind pc.kind

def emptyBoard : Board := (List.replicate 64 none).toArray

def parseBoard (s : String) : Board := Id.run do
  let mut b := emptyBoard
  let mut rank := 7
  let mut file := 0
  for ch in s.toList do
    if ch = '/' then
      rank := rank - 1
      file := 0
    else if ch.isDigit then
      file := file + (ch.toNat - 48)
    else
      match kindOfChar ch with
      | some k =>
        b := put b (rank * 8 + file) (some ⟨if ch.isUpper then .white else .black, k⟩)
        file := file + 1
      | none => pure ()
  return b

def sqName (i : Nat) : String :=
  ("".push (Char.ofNat (97 + i % 8))).push (Char.ofNat (49 + i / 8))

def parseSq (f r : Char) : Nat := (r.toNat - 49) * 8 + (f.toNat - 97)

def parseUci (s : String) : Move :=
  match s.toList with
  | [a, b, c, d] => ⟨parseSq a b, parseSq c d, none⟩
  | [a, b, c, d, e] => ⟨parseSq a b, parseSq c d, kindOfChar e⟩
  | _ => ⟨0, 0, none⟩

def uci (m : Move) : String :=
  sqName m.src ++ sqName m.dst ++
    (match m.promo with
     | some k => "".push (charOfKind k)
     | none => "")

def parseFen (s : String) : State :=
  match s.splitOn " " with
  | b :: t :: c :: e :: rest =>
    let cs := c.toList
    let ep := match e.toList with
      | [f, r] => some (parseSq f r)
      | _ => none
    let clock := match rest with
      | n :: _ => n.toNat!
      | [] => 0
    ⟨⟨parseBoard b, if t = "w" then .white else .black,
      cs.contains 'K', cs.contains 'Q', cs.contains 'k', cs.contains 'q', ep⟩, clock⟩
  | _ => start

def rowString (b : Board) (r : Nat) : String := Id.run do
  let mut out := ""
  let mut gap := 0
  for f in [0:8] do
    match pieceAt b (r * 8 + f) with
    | none => gap := gap + 1
    | some pc =>
      if gap > 0 then out := out ++ toString gap
      gap := 0
      out := out.push (charOfPiece pc)
  if gap > 0 then out := out ++ toString gap
  return out

/-- The four fields that identify a position for Article 9.2.3. The en passant square is
shown only when an en passant capture is legal, and a castling right only while the king
and the rook stand on their squares. -/
def keyOf (p : Position) (legal : List Move) : String :=
  let b := p.board
  let rows := String.intercalate "/" ([7, 6, 5, 4, 3, 2, 1, 0].map (rowString b))
  let has (flag : Bool) (k r : Nat) (c : Color) : Bool :=
    flag && pieceAt b k == some ⟨c, .king⟩ && pieceAt b r == some ⟨c, .rook⟩
  let cast :=
    (if has p.wk 4 7 .white then "K" else "") ++ (if has p.wq 4 0 .white then "Q" else "") ++
    (if has p.bk 60 63 .black then "k" else "") ++ (if has p.bq 60 56 .black then "q" else "")
  let ep := match p.ep with
    | some t =>
      if legal.any (fun m => m.dst == t && m.dst % 8 != m.src % 8 &&
          (match pieceAt b m.src with
           | some pc => pc.kind == .pawn
           | none => false)) then sqName t else "-"
    | none => "-"
  rows ++ " " ++ (if p.turn = .white then "w" else "b") ++ " " ++
    (if cast = "" then "-" else cast) ++ " " ++ ep

def fnvInit : UInt64 := 14695981039346656037

def fnv (h : UInt64) (s : String) : UInt64 :=
  s.toList.foldl (fun h c => (h ^^^ c.toNat.toUInt64) * 1099511628211) h

/-- A sum of per-move hashes, so the order of the moves does not matter. -/
def setHash (ms : List Move) : UInt64 := ms.foldl (fun h m => h + fnv fnvInit (uci m)) 0

/-- Swap the colours and turn the board upside down. -/
def mirror (p : Position) : Position :=
  { board := ((List.range 64).map fun i =>
      (pieceAt p.board (i ^^^ 56)).map fun pc => (⟨pc.color.other, pc.kind⟩ : Piece)).toArray
    turn := p.turn.other
    wk := p.bk, wq := p.bq, bk := p.wk, bq := p.wq
    ep := p.ep.map (· ^^^ 56) }

def mirrorMove (m : Move) : Move := ⟨m.src ^^^ 56, m.dst ^^^ 56, m.promo⟩

def mirrorAgrees (p : Position) (legal : List Move) : Bool :=
  let other := (legalMoves (mirror p)).map mirrorMove
  other.length == legal.length && setHash other == setHash legal

def statusName (s : State) (legal : List Move) (hist : List String) (key : String) : String :=
  match result s with
  | .win _ => "checkmate"
  | .draw => if legal.isEmpty then "stalemate" else "seventyfive"
  | .open => if (hist.filter (· == key)).length ≥ 5 then "fivefold" else "open"

partial def perft (p : Position) (d : Nat) : Nat :=
  if d = 0 then 1
  else if d = 1 then (legalMoves p).length
  else (legalMoves p).foldl (fun n m => n + perft (step p m) (d - 1)) 0

def replay (fen : String) (moves : List String) (debug : Bool) : IO String := do
  let mut s := parseFen fen
  let mut legal := legalMoves s.pos
  let mut key := keyOf s.pos legal
  let mut hist : List String := [key]
  let mut verdict := "ok"
  let mut plies := 0
  let mut total := 0
  let mut hm : UInt64 := fnvInit
  let mut hf : UInt64 := fnvInit
  let mut bad := 0
  for mv in moves do
    total := total + legal.length
    hm := hm * 1099511628211 + setHash legal
    unless mirrorAgrees s.pos legal do bad := bad + 1
    if debug then
      IO.println s!"{plies}\t{key} {s.clock}\t{legal.length}\t{setHash legal}\t{mv}"
    let m := parseUci mv
    unless legal.contains m do
      verdict := s!"ILLEGAL:{plies}:{mv}"
      break
    s := s.step m
    legal := legalMoves s.pos
    key := keyOf s.pos legal
    hist := key :: hist
    hf := fnv hf (key ++ " " ++ toString s.clock)
    plies := plies + 1
  total := total + legal.length
  hm := hm * 1099511628211 + setHash legal
  unless mirrorAgrees s.pos legal do bad := bad + 1
  let st := statusName s legal hist key
  return s!"{verdict}\t{plies}\t{total}\t{hm}\t{hf}\t{key} {s.clock}\t{st}\t{bad}"

partial def loop (stdin : IO.FS.Stream) : IO Unit := do
  let raw ← stdin.getLine
  if raw.isEmpty then return
  let line := (raw.splitOn "\n").headD ""
  match line.splitOn "\t" with
  | ["P", id, fen, d] =>
    IO.println s!"{id}\t{perft (parseFen fen).pos d.toNat!}"
  | ["G", id, fen, moves] =>
    IO.println s!"{id}\t{← replay fen (moves.splitOn " " |>.filter (· ≠ "")) false}"
  | ["D", id, fen, moves] =>
    IO.println s!"{id}\t{← replay fen (moves.splitOn " " |>.filter (· ≠ "")) true}"
  | _ => pure ()
  loop stdin

def main : IO Unit := do
  loop (← IO.getStdin)
