import Rulebook.Logic
import Rulebook.Scorecard

/-!
# Scoring by judges. The six results by decision

The rule names six results from three cards. A unanimous decision has all three judges for one
contestant. A split decision has two for one and one for the opponent. A majority decision has
two for one and one who scores a draw. A unanimous draw has three who score a draw, a majority
draw has two, and a split draw has three judges who score differently.

"Two judges" can be read as exactly two or as at least two. Lean makes the reader choose.
-/

namespace Scorecard
open Rulebook

abbrev Cards := Verdict × Verdict × Verdict

inductive Label where
  | unanimous | split | majority | unanimousDraw | majorityDraw | splitDraw
  deriving DecidableEq, Repr

/-- The number of the three cards that give the verdict `v`. -/
def cardsFor (v : Verdict) (c : Cards) : Nat := count v c.1 c.2.1 c.2.2

/-- The six clauses. `two` is the reading of the words "two judges". -/
def text (two : Nat → Bool) : Book Cards Label :=
  [⟨"unanimous decision", fun c => cardsFor .red c == 3 || cardsFor .blue c == 3, .unanimous⟩,
   ⟨"split decision", fun c => (two (cardsFor .red c) && cardsFor .blue c == 1) ||
      (two (cardsFor .blue c) && cardsFor .red c == 1), .split⟩,
   ⟨"majority decision", fun c => (two (cardsFor .red c) || two (cardsFor .blue c)) &&
      cardsFor .level c == 1, .majority⟩,
   ⟨"unanimous draw", fun c => cardsFor .level c == 3, .unanimousDraw⟩,
   ⟨"majority draw", fun c => two (cardsFor .level c), .majorityDraw⟩,
   ⟨"split draw", fun c => cardsFor .red c == 1 && cardsFor .blue c == 1 &&
      cardsFor .level c == 1, .splitDraw⟩]

def exactlyTwo (k : Nat) : Bool := k == 2
def atLeastTwo (k : Nat) : Bool := decide (2 ≤ k)

def verdicts : List Verdict := [.red, .blue, .level]

/-- All 27 sets of three cards. -/
def allCards : List Cards :=
  verdicts.flatMap fun a => verdicts.flatMap fun b => verdicts.map fun c => (a, b, c)

/-- **Read as exactly two, the six clauses have no gap and no conflict.** -/
theorem exactly_two_sound :
    ∀ c ∈ allCards, (text exactlyTwo).gap c = false ∧ (text exactlyTwo).conflict c = false := by
  decide

/-- **No dead clause.** Each of the six results occurs. -/
theorem every_result_occurs : (text exactlyTwo).dead allCards = [] := by decide

/-- **Read as at least two, one case has two names.** Three level cards are a unanimous draw
and a majority draw. The order of the clauses settles it. -/
theorem at_least_two_conflicts :
    allCards.filter (text atLeastTwo).conflict = [(.level, .level, .level)] ∧
    (text atLeastTwo).first (.level, .level, .level) = some .unanimousDraw := by decide

/-- The clauses agree with the decision function on which results are draws. -/
theorem draws_agree :
    ∀ c ∈ allCards,
      ((text exactlyTwo).first c == some .unanimousDraw ||
       (text exactlyTwo).first c == some .majorityDraw ||
       (text exactlyTwo).first c == some .splitDraw) = (decision c.1 c.2.1 c.2.2 == .draw) := by
  decide

theorem exactly_two_every_case (c : Cards) :
    (text exactlyTwo).gap c = false ∧ (text exactlyTwo).conflict c = false := by
  obtain ⟨x, y, z⟩ := c
  cases x <;> cases y <;> cases z <;> decide

/-- Read as exactly two, the rule gives every set of cards one result. -/
theorem exactly_two_decides :
    Complete ((text exactlyTwo).literal fun _ => True) ∧
    Consistent ((text exactlyTwo).literal fun _ => True) :=
  ⟨Book.complete_of_no_gap _ _ fun c _ => (exactly_two_every_case c).1,
   Book.consistent_of_no_conflict _ _ fun c _ => (exactly_two_every_case c).2⟩

/-- Read as at least two, the rule gives one set of cards two results. -/
theorem at_least_two_not_consistent : ¬ Consistent ((text atLeastTwo).literal fun _ => True) :=
  Book.not_consistent_of_conflict _ _ (.level, .level, .level) trivial (by decide)

end Scorecard
