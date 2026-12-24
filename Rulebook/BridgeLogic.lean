import Rulebook.Logic
import Rulebook.Bridge

/-!
# Bridge. The cliff at the contract line

A scoring table has a cliff where one unit of play moves the score by far more than the units
around it. In duplicate bridge every trick adds to the score, and the trick that makes the
contract adds the most.
-/

namespace Bridge
open Rulebook

/-- **The cliff.** The trick that makes the contract is worth between 120 and 3,380 points.
The largest step is seven notrump redoubled and vulnerable. Any other trick can be worth as
little as 20. -/
theorem the_line_is_a_cliff :
    (∀ c ∈ contracts, 120 ≤ jump (result c) (c.1 + 5) ∧ jump (result c) (c.1 + 5) ≤ 3380) ∧
    jump (result (7, .notrump, .redoubled, true)) 12 = 3380 ∧
    (∀ c ∈ contracts, ∀ t, t < 13 → 20 ≤ jump (result c) t) := by decide +kernel

end Bridge
