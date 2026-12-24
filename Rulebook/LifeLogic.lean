import Rulebook.Logic
import Rulebook.Life

/-!
# Life. The four sentences and the case they leave out

The rules of Life are usually given as four sentences. A live cell with two or three live
neighbors survives. A live cell with fewer than two dies of isolation. A live cell with more
than three dies of overcrowding. An empty cell with exactly three live neighbors becomes a live
cell. No sentence speaks of an empty cell with any other count. The reader supplies that it
stays empty.
-/

namespace Life
open Rulebook

/-- A case: whether the cell is alive, and how many of its eight neighbors are. -/
def sentences : Book (Bool × Nat) Bool :=
  [⟨"survival", fun f => f.1 && (f.2 == 2 || f.2 == 3), true⟩,
   ⟨"isolation", fun f => f.1 && decide (f.2 < 2), false⟩,
   ⟨"overcrowding", fun f => f.1 && decide (3 < f.2), false⟩,
   ⟨"birth", fun f => !f.1 && f.2 == 3, true⟩]

/-- The 18 cases. -/
def cells : List (Bool × Nat) := [true, false].flatMap fun a => (List.range 9).map fun k => (a, k)

/-- **No conflict.** No two of the four sentences disagree. -/
theorem sentences_no_conflict : ∀ f ∈ cells, sentences.conflict f = false := by decide

/-- **Gaps.** Eight of the 18 cases have no sentence: an empty cell with any count but three. -/
theorem sentences_gaps :
    cells.filter sentences.gap =
      [(false, 0), (false, 1), (false, 2), (false, 4), (false, 5), (false, 6), (false, 7),
       (false, 8)] := by decide

/-- With the unstated default that such a cell stays empty, the four sentences are the rule. -/
theorem default_gives_the_rule :
    ∀ f ∈ cells, sentences.withJudge (fun _ => false) f = rule f.1 f.2 := by decide

/-- The four sentences alone are not a complete rule. -/
theorem sentences_not_complete : ¬ Complete (sentences.literal fun _ => True) :=
  Book.not_complete_of_gap _ _ (false, 0) trivial (by decide)

end Life
