import Rulebook.Logic
import Rulebook.Baseball

/-!
# Baseball. The third strike

"Three strikes and you are out" is the rule of the song. The Official Baseball Rules say more.
Rule 5.09(a)(2) puts the batter out when a third strike is legally caught. Rule 5.09(a)(3) puts
the batter out when it is not caught and first base is occupied before two are out. Rule
5.05(a)(2) makes the batter a runner when it is not caught and first base is unoccupied, or
occupied with two out. The three clauses cover the eight cases once each.
-/

namespace Baseball.ThirdStrike
open Rulebook

structure Facts where
  caught : Bool
  firstOccupied : Bool
  twoOut : Bool
  deriving DecidableEq

inductive Ruling where
  | out | runner
  deriving DecidableEq, Repr

def text : Book Facts Ruling :=
  [⟨"5.09(a)(2)", fun f => f.caught, .out⟩,
   ⟨"5.09(a)(3)", fun f => !f.caught && f.firstOccupied && !f.twoOut, .out⟩,
   ⟨"5.05(a)(2)", fun f => !f.caught && (!f.firstOccupied || f.twoOut), .runner⟩]

def cases : List Facts :=
  [false, true].flatMap fun a => [false, true].flatMap fun b => [false, true].map fun c => ⟨a, b, c⟩

/-- **No gap and no conflict.** Every case of a third strike has exactly one ruling. -/
theorem sound (f : Facts) : text.gap f = false ∧ text.conflict f = false := by
  obtain ⟨a, b, c⟩ := f
  cases a <;> cases b <;> cases c <;> decide

/-- **No dead clause.** Each of the three clauses decides some case. -/
theorem every_clause_live : text.dead cases = [] := by decide

theorem consistent : Consistent (text.literal fun _ => True) :=
  Book.consistent_of_no_conflict _ _ fun f _ => (sound f).2

theorem complete : Complete (text.literal fun _ => True) :=
  Book.complete_of_no_gap _ _ fun f _ => (sound f).1

/-- The rule of the song, set beside the text as a clause of its own. -/
def song : Book Facts Ruling := ⟨"three strikes", fun _ => true, .out⟩ :: text

/-- The song contradicts the book in three of the eight cases. -/
theorem song_conflicts : (cases.filter song.conflict).length = 3 := by decide

end Baseball.ThirdStrike
