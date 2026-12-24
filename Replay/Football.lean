import Rulebook.Football
open NFL

/-!
Batch runner: reads tab-separated requests on stdin, answers one line each on stdout.
All rule logic lives in `NFL.lean`; this file only parses and prints.

    G <id> <events>                 events like `H:FG A:TD.kick H:SAF`  ->  `<home> <away>`
    D <id> <down> <toGo> <toGoal> <gain>          ->  `next d g t` | `opp d g t` | `td` | `safety`
    P <id> <down> <toGo> <toGoal> <yards> <O|D>   ->  `next d g t`
    R <a> <b>                       ->  `1` if the score a-b is possible, else `0`
-/

def parseTry : String → Option TryResult
  | "none" => some .noPoints
  | "kick" => some .kick
  | "two" => some .two
  | "safB" => some .safetyOnB
  | "defTD" => some .defTouchdown
  | "safA" => some .safetyOnA
  | _ => none

def parseScore (tok : String) : Option Score :=
  match tok.splitOn "." with
  | ["FG"] => some .fieldGoal
  | ["SAF"] => some .safety
  | ["TD", t] => (parseTry t).map .touchdown
  | _ => none

/-- Add one event such as `H:TD.kick` to (home, away). -/
def addEvent (acc : Nat × Nat) (tok : String) : Option (Nat × Nat) :=
  match tok.splitOn ":" with
  | ["H", s] => (parseScore s).map fun sc => (acc.1 + sc.points.1, acc.2 + sc.points.2)
  | ["A", s] => (parseScore s).map fun sc => (acc.1 + sc.points.2, acc.2 + sc.points.1)
  | _ => none

def showSit (tag : String) (s : Situation) : String := s!"{tag} {s.down} {s.toGo} {s.toGoal}"

def answer (line : String) : String :=
  match line.splitOn "\t" with
  | ["G", _, evs] =>
    let toks := (evs.splitOn " ").filter (· ≠ "")
    match toks.foldlM addEvent (0, 0) with
    | some (h, a) => s!"{h} {a}"
    | none => "ERR"
  | ["D", _, d, g, t, y] =>
    match d.toNat?, g.toInt?, t.toInt?, y.toInt? with
    | some d, some g, some t, some y =>
      match afterPlay ⟨d, g, t⟩ y with
      | .next s => showSit "next" s
      | .newSeriesOpp s => showSit "opp" s
      | .touchdown => "td"
      | .safety => "safety"
    | _, _, _, _ => "ERR"
  | ["P", _, d, g, t, y, side] =>
    match d.toNat?, g.toInt?, t.toInt?, y.toInt? with
    | some d, some g, some t, some y => showSit "next" (afterPresnapFoul ⟨d, g, t⟩ y (side == "O"))
    | _, _, _, _ => "ERR"
  | ["R", a, b] =>
    match a.toNat?, b.toNat? with
    | some a, some b => if decide (Possible a b) then "1" else "0"
    | _, _ => "ERR"
  | _ => "ERR"

partial def loop (inp out : IO.FS.Stream) : IO Unit := do
  let line ← inp.getLine
  if line.isEmpty then return
  out.putStrLn (answer ((line.splitOn "\n").headD ""))
  loop inp out

def main : IO Unit := do
  loop (← IO.getStdin) (← IO.getStdout)
