import Rulebook.Golf
open Golf

/-!
Batch runner: reads tab-separated requests on stdin, answers one line each on stdout.
All rule logic lives in `Golf.lean`; this file only parses and prints.

    S <par> <strokes>                 ->  score name, e.g. `BIRDIE`, or `MALFORMED`
    B <score name>                    ->  Modified Stableford points
    T <id> <pars> <strokes>           ->  `<total strokes> <to par>`      (comma-separated lists)
    P <id> <score names>              ->  total Modified Stableford points (comma-separated list)
    C <id> <n> <scores>               ->  cut line for "low n and ties"   (comma-separated list)
    W <id> <n> <w> <scores>           ->  cut line for "low n and ties, or within w of the lead"
    M <N> <k> <m>                     ->  `1` if an N-hole match can be won on hole k, m up, else `0`
-/

def showName : ScoreName → String
  | .doubleEagle => "DOUBLE_EAGLE"
  | .eagle => "EAGLE"
  | .birdie => "BIRDIE"
  | .par => "PAR"
  | .bogey => "BOGEY"
  | .doubleBogey => "DOUBLE_BOGEY"
  | .tripleBogey => "TRIPLE_BOGEY"
  | .other => "OTHER"

def parseName (s : String) : Option ScoreName :=
  [ScoreName.doubleEagle, .eagle, .birdie, .par, .bogey, .doubleBogey, .tripleBogey, .other].find?
    (showName · == s)

def nats (s : String) : Option (List Nat) := (s.splitOn ",").mapM (·.toNat?)

def answer (line : String) : String :=
  match line.splitOn "\t" with
  | ["S", p, s] =>
    match p.toInt?, s.toInt? with
    | some p, some s => if wellFormed p s then showName (scoreName p s) else "MALFORMED"
    | _, _ => "ERR"
  | ["B", n] => match parseName n with
    | some n => toString (modifiedStableford n)
    | none => "ERR"
  | ["T", _, ps, ss] =>
    match nats ps, nats ss with
    | some ps, some ss => s!"{total ss} {toPar (ps.zip ss)}"
    | _, _ => "ERR"
  | ["P", _, ns] =>
    match (ns.splitOn ",").mapM parseName with
    | some ns => toString (ns.foldl (fun acc n => acc + modifiedStableford n) 0)
    | none => "ERR"
  | ["C", _, n, ss] =>
    match n.toNat?, nats ss with
    | some n, some ss => toString (cutLine n ss)
    | _, _ => "ERR"
  | ["W", _, n, w, ss] =>
    match n.toNat?, w.toNat?, nats ss with
    | some n, some w, some ss => toString (cutLineWithin n w ss)
    | _, _, _ => "ERR"
  | ["M", n, k, m] =>
    match n.toNat?, k.toNat?, m.toNat? with
    | some n, some k, some m => if decide (WinsBy n k m) then "1" else "0"
    | _, _, _ => "ERR"
  | _ => "ERR"

partial def loop (inp out : IO.FS.Stream) : IO Unit := do
  let line ← inp.getLine
  if line.isEmpty then return
  out.putStrLn (answer ((line.splitOn "\n").headD ""))
  loop inp out

def main : IO Unit := do
  loop (← IO.getStdin) (← IO.getStdout)
