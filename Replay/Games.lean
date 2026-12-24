/-
One replay runner for the smaller games. Requests arrive on standard input, one per line,
with fields separated by tabs. The first field names the game and the second is an id that
is echoed back.
-/
import Rulebook
import Std.Data.HashSet

def nats (s : String) : List Nat := ((s.splitOn " ").filter (· ≠ "")).map String.toNat!

/-- touch  id  number  reported  tipped  wentOut  fouled  season
The ruling on a first touch of a forward pass by an offensive player at an eligible spot. The
flags are 1 or 0. The answer is legal, five for a five-yard foul, or down for a loss of down,
followed by the yards that the ruling costs in that season. -/
def touch (num : Nat) (reported tipped wentOut fouled : String) (season : Nat) : String :=
  let f : Eligibility.Facts :=
    ⟨Eligibility.eligibleNumber num, reported == "1", true, wentOut == "1", fouled == "1", tipped == "1"⟩
  let r := Eligibility.rule f
  let name := match r with
    | .legal => "legal"
    | .fiveYards => "five"
    | .lossOfDown => "down"
  s!"{name} {Eligibility.yards (decide (2016 ≤ season)) r}"

/-- card  id  snap  down  toGo  toGoal
The situations of the play caller's header that hold on a snap, the plays on their menus, the
plays that every one of those menus names, and the runs among the plays. Numbers are those of
the card. A snap that no situation covers answers none. -/
def cardSnap (down toGo toGoal : Nat) : String :=
  let xs := Playbook.situations.filter (·.applies ⟨down, toGo, toGoal⟩)
  if xs.isEmpty then "none - - 0/0" else
  let menus := xs.map Playbook.offMenu
  let union := menus.flatten.eraseDups
  let inter := union.filter fun p => menus.all (·.contains p)
  let nums (l : List Playbook.Play) :=
    if l.isEmpty then "-" else ",".intercalate (l.map fun p => toString p.number)
  let names := ",".intercalate (xs.map (·.name))
  s!"{names} {nums union} {nums inter} {(union.filter Playbook.isRun).length}/{union.length}"

/-- card  id  play  number
The counter to a play, the call drawn against it, whether it is a run, and the routes that
name it in the two periods of the record. -/
def cardPlay (n : Nat) : String :=
  match Playbook.plays[n - 1]? with
  | none => "bad"
  | some p =>
    let run := if Playbook.isRun p then 1 else 0
    let early := "|".intercalate (Playbook.routesEarly p)
    let late := "|".intercalate (Playbook.routesLate p)
    s!"{(Playbook.counter p).number};{(Playbook.answer p).number};{run};{early};{late}"

/-- card  id  call  number
The adjustment to a call, the play it is drawn against, the play the defense expects next, and
the coverage that names it in the record. -/
def cardCall (n : Nat) : String :=
  match Playbook.calls[n - 1]? with
  | none => "bad"
  | some c =>
    let p := Playbook.beats c
    s!"{(Playbook.adjust c).number};{p.number};{(Playbook.expected p).number};{(Playbook.coverage c).getD "-"}"

/-- dismissal  id  call  kind
`call` is fair, noball or wide. `kind` is the method as the record names it. The answer is
stands or barred under Laws 21.18 and 22.9, or other for an entry that is not one of the eight
methods a delivery can bring about. -/
def dismissal (call kind : String) : String :=
  let c : Cricket.Call := match call with
    | "noball" => .noBall | "wide" => .wide | _ => .fair
  let m : Option Cricket.Method := match kind with
    | "bowled" => some .bowled | "caught" => some .caught | "caught and bowled" => some .caught
    | "hit the ball twice" => some .hitTwice | "hit wicket" => some .hitWicket
    | "lbw" => some .lbw | "obstructing the field" => some .obstructing
    | "run out" => some .runOut | "stumped" => some .stumped | _ => none
  match m with
  | none => "other"
  | some m => if Cricket.allowed c m then "stands" else "barred"

/-- tennis  id  first  setsToWin  level  target  winners
`first` is 1 or 2. `target` 0 means an advantage deciding set. `winners` is a string of 1 and 2.
The answer lists sets, games and server before every point, then the final sets and games. -/
def tennis (first sets level target : Nat) (ws : String) : String := Id.run do
  let f : Tennis.Format := ⟨sets, if target = 0 then .advantage else .tiebreak level target⟩
  let mut s := Tennis.start (if first = 1 then .a else .b)
  let mut out := ""
  for c in ws.toList do
    let srv := if Tennis.serving f s = .a then 1 else 2
    out := out ++ s!"{s.setsA},{s.setsB},{s.gamesA},{s.gamesB},{srv};"
    s := Tennis.point f s (if c = '1' then .a else .b)
  return out ++ s!"{s.setsA},{s.setsB},{s.gamesA},{s.gamesB}"

def strainOf : Nat → Bridge.Strain
  | 0 => .clubs | 1 => .diamonds | 2 => .hearts | 3 => .spades | _ => .notrump

def riskOf : Nat → Bridge.Risk
  | 0 => .undoubled | 1 => .doubled | _ => .redoubled

/-- snooker  id  free  values. The score of the break, or `illegal`. -/
def snooker (free : Nat) (vs : List Nat) : String :=
  match Snooker.run ⟨15, if free = 1 then .free else .red⟩ vs with
  | some s => toString s
  | none => "illegal"

def editionOf : String → Kickoff.Edition
  | "nfl1994" => .nfl1994 | "nfl2011" => .nfl2011 | "nfl2016" => .nfl2016 | "nfl2023" => .nfl2023
  | "nfl2024" => .nfl2024 | "nfl2025" => .nfl2025 | "ncaa" => .ncaa | _ => .nfhs

/-- kickoff  id  edition  ending  yard. The kick line and the spot of the next series, or `-`. -/
def kickoff (ed kind : String) (y : Nat) : String :=
  let e := editionOf ed
  let d : Kickoff.Dead := if kind == "fly" then .onTheFly else if kind == "bounce" then .afterBounce else .fairCatch y
  match Kickoff.spot e d with
  | some s => s!"{Kickoff.kickLine e} {s}"
  | none => s!"{Kickoff.kickLine e} -"

def verdictOf (s : String) : Scorecard.Verdict :=
  match s.splitOn "-" with
  | [a, b] => Scorecard.verdict (a.toNat!, b.toNat!)
  | _ => .level

/-- decision  id  cards. Three cards such as `29-28 28-29 29-28`, red first. -/
def decisionOf (cards : String) : String :=
  match ((cards.splitOn " ").filter (· ≠ "")).map verdictOf with
  | [a, b, c] =>
    match Scorecard.decision a b c with
    | .unanimous .red => "unanimous red"
    | .unanimous .blue => "unanimous blue"
    | .split .red => "split red"
    | .split .blue => "split blue"
    | .majority .red => "majority red"
    | .majority .blue => "majority blue"
    | .draw =>
      match Scorecard.drawKind a b c with
      | .unanimous => "draw unanimous"
      | .majority => "draw majority"
      | .split => "draw split"
  | _ => "bad"

/-- mma  id  periods  round  seconds. Seconds fought, or `past` when the record runs past the format. -/
def mma (periods : List Nat) (round secs : Nat) : String :=
  match MMA.elapsed periods round secs with
  | some t => toString t
  | none => "past"

def fnv (s : String) : UInt64 :=
  s.toList.foldl (fun h c => (h ^^^ c.toNat.toUInt64) * 1099511628211) 14695981039346656037

def digits (cs : List Char) : Nat := cs.foldl (fun n d => n * 10 + (d.toNat - 48)) 0

/-- Connect Four cells in the order a1 to a6, then b1 to b6, and so on. -/
def c4key (cols : ConnectFour.Cols) : String :=
  (List.range 7).foldl (fun s c =>
    (List.range 6).foldl (fun s r =>
      s.push (match (cols.getD c [])[r]? with
        | some true => 'x'
        | some false => 'o'
        | none => 'b')) s) ""

/-- Every position reachable in `plies` moves with no four in a row on the way, each with the
number of columns where the first player wins at once and where the second player would. -/
def c4Enumerate (plies : Nat) : IO Unit := do
  let mut layer : Array ConnectFour.Cols := #[ConnectFour.empty]
  let mut turn := true
  for _ in [0:plies] do
    let mut seen : Std.HashSet String := {}
    let mut nxt : Array ConnectFour.Cols := #[]
    for cols in layer do
      for c in [0:7] do
        if decide (ConnectFour.Legal ⟨cols, turn⟩ c) then
          let cols' := ConnectFour.drop cols c turn
          let k := c4key cols'
          unless seen.contains k do
            seen := seen.insert k
            nxt := nxt.push cols'
    layer := nxt
    turn := !turn
  IO.println s!"c4layer\t{layer.size}"
  for cols in layer do
    unless ConnectFour.won cols true || ConnectFour.won cols false do
      let wins (p : Bool) := ((List.range 7).filter fun c =>
        ConnectFour.lenAt cols c < 6 && ConnectFour.won (ConnectFour.drop cols c p) p).length
      IO.println s!"c4\t{c4key cols}\t{wins turn}\t{wins (!turn)}"

/-- othello  id  squares. Passes are not recorded, so the model passes when it must. -/
def othello (ms : List Nat) : String := Id.run do
  let mut s := Othello.start
  let mut verdict := "ok"
  let mut k := 0
  let mut passes := 0
  for m in ms do
    unless decide (Othello.Legal s.board s.turn m) do
      match Othello.next s none with
      | some s' =>
        s := s'
        passes := passes + 1
      | none => pure ()
    match Othello.next s (some m) with
    | some s' =>
      s := s'
      k := k + 1
    | none =>
      verdict := s!"illegal:{k + 1}"
      break
  let black := (s.board.filter (· == some true)).length
  let white := (s.board.filter (· == some false)).length
  let over := !Othello.hasMove s.board true && !Othello.hasMove s.board false
  return s!"{verdict}\t{k}\t{black} {white}\t{passes}\t{if over then 1 else 0}"

def cellsOf (s : String) : List (Option Bool) :=
  s.toList.map fun c => if c = 'x' then some true else if c = 'o' then some false else none

def goKey (b : Go.Board) : String :=
  b.foldl (fun s c => s.push (match c with
    | some true => 'x'
    | some false => 'o'
    | none => '.')) ""

/-- go  id  n  black setup  white setup  moves. A move is b or w followed by a point or by p.
Suicide is allowed during replay so that the replay can go on and report it. -/
def go (n : Nat) (setB setW : List Nat) (moves : List String) : String := Id.run do
  let mut b : Go.Board := List.replicate (n * n) none
  for i in setB do b := Grid.set b i (some true)
  for i in setW do b := Grid.set b i (some false)
  let mut hist : Array (UInt64 × Go.Board) := #[(fnv (goKey b), b)]
  let mut verdict := "ok"
  let mut k := 0
  let mut capB := 0
  let mut capW := 0
  let mut selfB := 0
  let mut selfW := 0
  let mut pB := 0
  let mut pW := 0
  let mut repeatAt := 0
  let mut koAt := 0
  let mut suicideAt := 0
  for mv in moves do
    k := k + 1
    match mv.toList with
    | c :: rest =>
      if rest == ['p'] then continue
      let p := c == 'b'
      match Go.play n true b p (digits rest) with
      | none =>
        verdict := s!"occupied:{k}"
        break
      | some (b', taken, lost) =>
        if lost > 0 && suicideAt == 0 then suicideAt := k
        if p then
          capB := capB + taken
          selfB := selfB + lost
          pB := pB + 1
        else
          capW := capW + taken
          selfW := selfW + lost
          pW := pW + 1
        let h := fnv (goKey b')
        if koAt == 0 && hist.size ≥ 2 then
          let e := hist[hist.size - 2]!
          if e.1 == h && e.2 == b' then koAt := k
        if repeatAt == 0 && hist.any (fun e => e.1 == h && e.2 == b') then repeatAt := k
        hist := hist.push (h, b')
        b := b'
    | [] => pure ()
  let sur := Go.surrounded n b
  return s!"{verdict}\t{k}\t{goKey b}\t{capB} {capW}\t{selfB} {selfW}\t{Go.stones b true} {Go.stones b false}\t{sur.1} {sur.2}\t{repeatAt}\t{koAt}\t{suicideAt}\t{pB} {pW}"


def splitNums (tok : String) : List Nat :=
  ((tok.split fun c => c == '-' || c == 'x').toList.map fun t => digits t.toString.toList)

/-- checkers  id  moves, written as 11-15 or 26x17x10x1 with squares numbered from 1. -/
def checkers (toks : List String) : String := Id.run do
  let mut b := Checkers.start
  let mut black := true
  let mut verdict := "ok"
  let mut k := 0
  let mut forced := 0
  for tok in toks do
    let ns := (splitNums tok).map (· - 1)
    let legal := Checkers.legalMoves b black
    if !(Checkers.jumps b black).isEmpty then forced := forced + 1
    let path := ns.drop 1
    let hit := legal.find? fun m =>
      m.src == ns.headD 99 && (m.path == path || (path.length == 1 && m.path.getLast? == path.head?))
    match hit with
    | some m =>
      b := m.result
      black := !black
      k := k + 1
    | none =>
      verdict := s!"illegal:{k + 1}:{tok}"
      break
  let count (p : Bool) := (b.filter fun c => match c with
    | some pc => pc.black == p
    | none => false).length
  let over := (Checkers.legalMoves b black).isEmpty
  return s!"{verdict}\t{k}\t{count true} {count false}\t{if over then 1 else 0}\t{if black then "b" else "w"}\t{forced}"

def cardOf (n : Nat) : Poker.Card := (n / 4, n % 4)

/-- poker  id  contributions  live flags  board cards  hole cards per seat, separated by | -/
def poker (antes contrib : List Nat) (live : String) (board : List Nat) (holes : List String) : String :=
  let vals := holes.map fun h =>
    if (nats h).length == 2 && board.length ≥ 3 then Poker.best ((nats h ++ board).map cardOf) else []
  let pay := Poker.payoutsWithAntes antes contrib (live.toList.map (· == '1')) vals
  " ".intercalate (pay.map toString)


/-! ## Basketball, association football, cricket -/

def words (s : String) : List String := (s.splitOn " ").filter (· ≠ "")

def basketball (periods values : String) : String :=
  let ps := (words periods).map fun p =>
    match p.splitOn ":" with
    | [h, a] => (h.toNat!, a.toNat!)
    | _ => (0, 0)
  let r := ps.foldl (fun (acc : Basketball.Game × String) p =>
    (Basketball.after acc.1 p, if decide (Basketball.live acc.1) then acc.2 else "played on"))
    (⟨1, 0, 0⟩, "ok")
  let status := if r.2 == "ok" && decide (Basketball.live r.1) then "stopped while live" else r.2
  let bad := (words values).filter fun v => !Basketball.legalValue v.toNat!
  s!"{r.1.home} {r.1.away} {r.1.period - 1} {bad.length} {status}"

def shootoutRun (kicks : String) : String :=
  let r := (words kicks).foldl (fun (acc : Soccer.Kicks × String) k =>
    let s := acc.1
    let st := if decide (Soccer.Decided s) then "played on"
      else if k.startsWith "a" != decide (s.ka = s.kb) then "order" else "ok"
    (Soccer.kick s (k.endsWith "1"), if acc.2 == "ok" then st else acc.2)) (⟨0, 0, 0, 0⟩, "ok")
  let st := if r.2 == "ok" && !decide (Soccer.Decided r.1) then "stopped early" else r.2
  s!"{r.1.ka} {r.1.kb} {r.1.ga} {r.1.gb} {st}"

def cricket (overs target dels : String) : String :=
  let tgt : Option Nat := if target == "-" then none else some target.toNat!
  let r := (words dels).foldl (fun (acc : Cricket.Innings × Nat) d =>
    let w := d.endsWith "w"
    let body := if w then d.take (d.length - 1) else d
    let runs := (body.drop 1).toNat!
    let del := if d.startsWith "f" then Cricket.Delivery.fair runs w else Cricket.Delivery.again runs w
    (Cricket.bowl acc.1 del, if Cricket.closed overs.toNat! tgt acc.1 then acc.2 + 1 else acc.2))
    (⟨0, 0, 0⟩, 0)
  s!"{r.1.balls} {r.1.runs} {r.1.wickets} {if Cricket.closed overs.toNat! tgt r.1 then 1 else 0} {r.2}"

/-! ## Shogi -/

def shogiKindOf (c : Char) : Option Shogi.Kind :=
  match c.toLower with
  | 'p' => some .pawn | 'l' => some .lance | 'n' => some .knight | 's' => some .silver
  | 'g' => some .gold | 'b' => some .bishop | 'r' => some .rook | 'k' => some .king
  | _ => none

def shogiLetter (k : Shogi.Kind) (promoted : Bool) : Char :=
  match k, promoted with
  | .pawn, false => 'P' | .pawn, true => 'T' | .lance, false => 'L' | .lance, true => 'U'
  | .knight, false => 'N' | .knight, true => 'M' | .silver, false => 'S' | .silver, true => 'A'
  | .gold, _ => 'G' | .bishop, false => 'B' | .bishop, true => 'H'
  | .rook, false => 'R' | .rook, true => 'D' | .king, _ => 'K'

def shogiStart : Shogi.Position := Id.run do
  let mut b : Shogi.Board := (List.replicate 81 none).toArray
  let mut i := 0
  for ch in "lnsgkgsnl/1r5b1/ppppppppp/9/9/9/PPPPPPPPP/1B5R1/LNSGKGSNL".toList do
    if ch = '/' then continue
    if ch.isDigit then
      i := i + (ch.toNat - 48)
    else
      match shogiKindOf ch with
      | some k =>
        b := Shogi.put b i (some ⟨ch.isUpper, k, false⟩)
        i := i + 1
      | none => pure ()
  return ⟨b, true, [0, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0]⟩

def shogiSq (i : Nat) : String := ("".push (Char.ofNat (48 + 9 - i % 9))).push (Char.ofNat (97 + i / 9))

def shogiUsi : Shogi.Move → String
  | .step s t promote => shogiSq s ++ shogiSq t ++ (if promote then "+" else "")
  | .drop k t => ("".push (shogiLetter k false)).push '*' ++ shogiSq t

def shogiKey (p : Shogi.Position) : String :=
  let cells := (List.range 81).foldl (fun s i =>
    s.push (match Shogi.pieceAt p.board i with
      | some pc => if pc.black then shogiLetter pc.kind pc.promoted else (shogiLetter pc.kind pc.promoted).toLower
      | none => '.')) ""
  cells ++ (if p.blackToMove then " b " else " w ") ++ " ".intercalate (p.handB.map toString) ++ " / " ++
    " ".intercalate (p.handW.map toString)

def setHashOf (xs : List String) : UInt64 := xs.foldl (fun h x => h + fnv x) 0

/-- shogi  id  moves in USI form. Reports legality, the legal move sets, the final position,
how the game stands, and whether the forty pieces were all accounted for throughout. -/
def shogi (moves : List String) : String := Id.run do
  let mut p := shogiStart
  let mut legal := Shogi.legalMoves p
  let mut keys : Array String := #[shogiKey p]
  let mut checks : Array Bool := #[Shogi.inCheck p]
  let mut verdict := "ok"
  let mut k := 0
  let mut total := 0
  let mut hm : UInt64 := 14695981039346656037
  let mut whole := true
  for mv in moves do
    let names := legal.map shogiUsi
    total := total + legal.length
    hm := hm * 1099511628211 + setHashOf names
    match legal.find? (fun m => shogiUsi m == mv) with
    | none =>
      verdict := s!"illegal:{k + 1}:{mv}"
      break
    | some m =>
      p := Shogi.play p m
      legal := Shogi.legalMoves p
      keys := keys.push (shogiKey p)
      checks := checks.push (Shogi.inCheck p)
      k := k + 1
      let onBoard := ((List.range 81).filter fun i => (Shogi.pieceAt p.board i).isSome).length
      if onBoard + p.handB.foldl (· + ·) 0 + p.handW.foldl (· + ·) 0 != 40 then whole := false
  total := total + legal.length
  hm := hm * 1099511628211 + setHashOf (legal.map shogiUsi)
  let key := keys[keys.size - 1]!
  let n := keys.size
  let seen := (keys.toList.filter (· == key)).length
  let mut status := "open"
  if legal.isEmpty then
    status := if Shogi.inCheck p then "checkmate" else "nomoves"
  else if seen ≥ 4 then
    -- The last earlier occurrence of this position, and who was in check since then.
    let mut j := n - 2
    while j > 0 && keys[j]! != key do j := j - 1
    let span := (List.range (n - j)).map (· + j)
    let same := span.filter fun i => (n - 1 - i) % 2 == 0
    let other := span.filter fun i => (n - 1 - i) % 2 == 1
    if same.all (fun i => checks[i]!) then status := "perpetual check by the side that just moved"
    else if other.all (fun i => checks[i]!) then status := "perpetual check by the side to move"
    else status := "fourfold"
  return s!"{verdict}\t{k}\t{total}\t{hm}\t{key}\t{status}\t{if whole then 1 else 0}"

/-! ## Xiangqi -/

def xqLetter : Xiangqi.Kind → Char
  | .general => 'K' | .advisor => 'A' | .elephant => 'B' | .horse => 'N'
  | .chariot => 'R' | .cannon => 'C' | .soldier => 'P'

def xqKindOf (c : Char) : Option Xiangqi.Kind :=
  match c.toLower with
  | 'k' => some .general | 'a' => some .advisor | 'b' => some .elephant | 'n' => some .horse
  | 'r' => some .chariot | 'c' => some .cannon | 'p' => some .soldier
  | _ => none

def xqStart : Xiangqi.Position := Id.run do
  let mut b : Xiangqi.Board := (List.replicate 90 none).toArray
  let mut rank := 9
  let mut file := 0
  for ch in "rnbakabnr/9/1c5c1/p1p1p1p1p/9/9/P1P1P1P1P/1C5C1/9/RNBAKABNR".toList do
    if ch = '/' then
      rank := rank - 1
      file := 0
    else if ch.isDigit then
      file := file + (ch.toNat - 48)
    else
      match xqKindOf ch with
      | some k =>
        b := Xiangqi.put b (rank * 9 + file) (some ⟨ch.isUpper, k⟩)
        file := file + 1
      | none => pure ()
  return ⟨b, true⟩

def xqSq (i : Nat) : String := "".push (Char.ofNat (97 + i % 9)) ++ toString (i / 9 + 1)

def xqUci (m : Xiangqi.Move) : String := xqSq m.src ++ xqSq m.dst

def xqKey (p : Xiangqi.Position) : String :=
  let row (r : Nat) : String := Id.run do
    let mut out := ""
    let mut gap := 0
    for f in [0:9] do
      match Xiangqi.pieceAt p.board (r * 9 + f) with
      | none => gap := gap + 1
      | some pc =>
        if gap > 0 then out := out ++ toString gap
        gap := 0
        out := out.push (if pc.red then xqLetter pc.kind else (xqLetter pc.kind).toLower)
    if gap > 0 then out := out ++ toString gap
    return out
  "/".intercalate ([9, 8, 7, 6, 5, 4, 3, 2, 1, 0].map row) ++ (if p.redToMove then " w" else " b")

def xiangqi (moves : List String) : String := Id.run do
  let mut p := xqStart
  let mut legal := Xiangqi.legalMoves p
  let mut verdict := "ok"
  let mut k := 0
  let mut total := 0
  let mut hm : UInt64 := 14695981039346656037
  for mv in moves do
    total := total + legal.length
    hm := hm * 1099511628211 + setHashOf (legal.map xqUci)
    match legal.find? (fun m => xqUci m == mv) with
    | none =>
      verdict := s!"illegal:{k + 1}:{mv}"
      break
    | some m =>
      p := Xiangqi.play p m
      legal := Xiangqi.legalMoves p
      k := k + 1
  total := total + legal.length
  hm := hm * 1099511628211 + setHashOf (legal.map xqUci)
  return s!"{verdict}\t{k}\t{total}\t{hm}\t{xqKey p}\t{if legal.isEmpty then "lost" else "open"}"

partial def xqPerft (p : Xiangqi.Position) (d : Nat) : Nat :=
  if d = 0 then 1
  else if d = 1 then (Xiangqi.legalMoves p).length
  else (Xiangqi.legalMoves p).foldl (fun n m => n + xqPerft (Xiangqi.play p m) (d - 1)) 0

partial def shogiPerft (p : Shogi.Position) (d : Nat) : Nat :=
  if d = 0 then 1
  else if d = 1 then (Shogi.legalMoves p).length
  else (Shogi.legalMoves p).foldl (fun n m => n + shogiPerft (Shogi.play p m) (d - 1)) 0


def answer (game : String) (args : List String) : String :=
  match game, args with
  | "tennis", [first, sets, level, target, ws] =>
    tennis first.toNat! sets.toNat! level.toNat! target.toNat! ws
  | "baseball", [xs] =>
    match nats xs with
    | [ab, bb, hbp, sh, sf, ci, r, lob, po, placed] =>
      let yes (b : Bool) := if b then "1" else "0"
      yes (Baseball.proves 0 ab bb hbp sh sf ci r lob po) ++ " " ++
        yes (Baseball.proves placed ab bb hbp sh sf ci r lob po)
    | _ => "bad"
  | "bridge", [xs] =>
    match nats xs with
    | [l, s, r, v, t] => toString (Bridge.score l (strainOf s) (riskOf r) (v == 1) t)
    | _ => "bad"
  | "mahjong", [xs] =>
    match nats xs with
    | [k, d, h, f] =>
      let t := Mahjong.tsumo (k == 1) h f
      s!"{Mahjong.ron (k == 1) (d == 1) h f} {t.1} {t.2}"
    | _ => "bad"
  | "darts", [t] => if Darts.finishable t.toNat! then "1" else "0"
  | "snooker", [free, vs] => snooker free.toNat! (nats vs)
  | "othello", [ms] => othello (nats ms)
  | "shogi", [ms] => shogi ((ms.splitOn " ").filter (· ≠ ""))
  | "xiangqi", [ms] => xiangqi ((ms.splitOn " ").filter (· ≠ ""))
  | "shogiperft", [d] => toString (shogiPerft shogiStart d.toNat!)
  | "xqperft", [d] => toString (xqPerft xqStart d.toNat!)
  | "checkers", [ms] => checkers ((ms.splitOn " ").filter (· ≠ ""))
  | "poker", [as, cs, live, board, holes] => poker (nats as) (nats cs) live (nats board) (holes.splitOn "|")
  | "hex", [n, cells] =>
    let b := cellsOf cells
    s!"{if Hex.wins n.toNat! b true then 1 else 0} {if Hex.wins n.toNat! b false then 1 else 0}"
  | "go", [n, sb, sw, ms] => go n.toNat! (nats sb) (nats sw) ((ms.splitOn " ").filter (· ≠ ""))
  | "basketball", [periods, values] => basketball periods values
  | "shootout", [kicks] => shootoutRun kicks
  | "points", [w, gf, ga] => toString (Soccer.points w.toNat! gf.toNat! ga.toNat!)
  | "cricket", [overs, target, dels] => cricket overs target dels
  | "cricketresult", [a, b, w] =>
    match Cricket.result a.toNat! b.toNat! w.toNat! with
    | .firstByRuns n => s!"first runs {n}"
    | .secondByWickets n => s!"second wickets {n}"
    | .tie => "tie"
  | "kickoff", [ed, kind, y] => kickoff ed kind y.toNat!
  | "decision", [cards] => decisionOf cards
  | "mma", [periods, round, secs] => mma (nats periods) round.toNat! secs.toNat!
  | "f1points", [year, place] => toString (FormulaOne.points (FormulaOne.scaleOf year.toNat!) place.toNat!)
  | "f1laps", [lap, target] => toString (FormulaOne.lapsFor lap.toNat! target.toNat!)
  | "halfmax", [secs] => toString (3 * secs.toNat!)
  | "dismissal", [call, kind] => dismissal call kind
  | "card", ["snap", d, g, y] => cardSnap d.toNat! g.toNat! y.toNat!
  | "card", ["play", n] => cardPlay n.toNat!
  | "card", ["call", n] => cardCall n.toNat!
  | "touch", [num, reported, tipped, wentOut, fouled, season] =>
    touch num.toNat! reported tipped wentOut fouled season.toNat!
  | _, _ => "unknown"

partial def loop (stdin : IO.FS.Stream) : IO Unit := do
  let raw ← stdin.getLine
  if raw.isEmpty then return
  let line := (raw.splitOn "\n").headD ""
  match line.splitOn "\t" with
  | ["connect4", _, plies] => c4Enumerate plies.toNat!
  | game :: id :: args => IO.println s!"{id}\t{answer game args}"
  | _ => pure ()
  loop stdin

def main : IO Unit := do
  loop (← IO.getStdin)
