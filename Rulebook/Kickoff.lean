/-
Kickoff. One play under eight codes. The NFL kicked off from its 30-yard line from 1994, moved
the kick to the 35 in 2011, moved the touchback to the 25 in 2016, gave a fair catch behind the
25 the same spot in 2023, and split the touchback in two in 2024 and again in 2025. The college
code and the high school code are two more rulebooks for the same play.
-/
import Rulebook.Goals

namespace Kickoff
open Rulebook

inductive Edition where
  | nfl1994 | nfl2011 | nfl2016 | nfl2023 | nfl2024 | nfl2025 | ncaa | nfhs
  deriving DecidableEq, Repr

/-- The ways a kickoff ends without a return. -/
inductive Dead where
  /-- The ball reaches the end zone in the air and is downed there or leaves it. -/
  | onTheFly
  /-- The ball lands in the field of play, goes into the end zone and is downed there. -/
  | afterBounce
  /-- A fair catch at yard line `y` of the receiving side. -/
  | fairCatch (y : Nat)
  deriving DecidableEq, Repr

/-- The yard line of the kicking side from which it kicks. -/
def kickLine : Edition → Nat
  | .nfl1994 => 30
  | .nfhs => 40
  | _ => 35

/-- The touchback spot, as a yard line of the receiving side. -/
def touchback : Edition → Nat
  | .nfl1994 => 20
  | .nfl2011 => 20
  | .nfhs => 20
  | .nfl2016 => 25
  | .nfl2023 => 25
  | .ncaa => 25
  | .nfl2024 => 30
  | .nfl2025 => 35

/-- Where the next series starts. `none` marks an ending that the model of that edition leaves
out. From 2024 a ball that bounces into the end zone comes out only to the 20. -/
def spot : Edition → Dead → Option Nat
  | e, .onTheFly => some (touchback e)
  | .nfl2024, .afterBounce => some 20
  | .nfl2025, .afterBounce => some 20
  | e, .afterBounce => some (touchback e)
  | .nfl2023, .fairCatch y => some (max y 25)
  | .ncaa, .fairCatch y => some (max y 25)
  | .nfl2024, .fairCatch _ => none
  | .nfl2025, .fairCatch _ => none
  | _, .fairCatch y => some y

/-- One edition as a rulebook: an ending yields a yard line. -/
def rules (e : Edition) : Rules Unit Dead Nat where
  yields _ d y := spot e d = some y
  ok _ := True

/-- The NFL edition that replaced `e`. -/
def next : Edition → Option Edition
  | .nfl1994 => some .nfl2011
  | .nfl2011 => some .nfl2016
  | .nfl2016 => some .nfl2023
  | .nfl2023 => some .nfl2024
  | .nfl2024 => some .nfl2025
  | _ => none

/-- No amendment moved the touchback toward the receiving goal. -/
theorem touchback_never_moves_back (e e' : Edition) (h : next e = some e') :
    touchback e ≤ touchback e' := by
  cases e <;> simp [next] at h <;> subst h <;> decide

/-- Every amendment changed the play. Two successive editions differ on the kick line or on an
ending. -/
theorem every_amendment_bites (e e' : Edition) (h : next e = some e') :
    kickLine e ≠ kickLine e' ∨ ∃ d, spot e d ≠ spot e' d := by
  cases e <;> simp [next] at h <;> subst h
  · exact Or.inl (by decide)
  · exact Or.inr ⟨.onTheFly, by decide⟩
  · exact Or.inr ⟨.fairCatch 10, by decide⟩
  · exact Or.inr ⟨.onTheFly, by decide⟩
  · exact Or.inr ⟨.onTheFly, by decide⟩

/-- The amendment of 2023 touched fair catches behind the 25 and nothing else. -/
theorem amendment_2023_is_narrow :
    AgreesOn (rules .nfl2016) (rules .nfl2023) (fun _ d => ∀ y, d = .fairCatch y → 25 ≤ y) := by
  intro _ d y h
  have e : spot .nfl2023 d = spot .nfl2016 d := by
    cases d with
    | onTheFly => rfl
    | afterBounce => rfl
    | fairCatch z =>
      have hz := h z rfl
      show some (max z 25) = some z
      rw [Nat.max_eq_left hz]
  show spot .nfl2016 d = some y ↔ spot .nfl2023 d = some y
  rw [e]

/-- A transplant. The NFL rule of 2023 is the college rule on every ending. -/
theorem nfl_2023_is_the_college_rule (d : Dead) :
    spot .nfl2023 d = spot .ncaa d ∧ kickLine .nfl2023 = kickLine .ncaa := by
  cases d <;> exact ⟨rfl, rfl⟩

/-- Before 2024 no code tells the two touchbacks apart. -/
theorem one_touchback_before_2024 (e : Edition) (h : e ≠ .nfl2024 ∧ e ≠ .nfl2025) :
    spot e .afterBounce = spot e .onTheFly := by
  cases e <;> first | rfl | exact absurd rfl h.1 | exact absurd rfl h.2

/-- From 2024 a kick that bounces into the end zone costs the receiving side 10 yards, and from
2025 it costs 15. -/
theorem two_touchbacks_from_2024 :
    spot .nfl2024 .onTheFly = some 30 ∧ spot .nfl2024 .afterBounce = some 20 ∧
    spot .nfl2025 .onTheFly = some 35 ∧ spot .nfl2025 .afterBounce = some 20 := by decide

/-- Yards from the kick to the touchback spot. -/
def reach (e : Edition) : Nat := 100 - kickLine e - touchback e

/-- The kick must carry 50 yards to the touchback spot in 1994 and 30 in 2025. -/
theorem reach_by_edition :
    reach .nfl1994 = 50 ∧ reach .nfl2011 = 45 ∧ reach .nfl2016 = 40 ∧ reach .nfl2023 = 40 ∧
    reach .nfl2024 = 35 ∧ reach .nfl2025 = 30 ∧ reach .ncaa = 40 ∧ reach .nfhs = 40 := by decide

/-- One play, three codes, three touchback spots. -/
theorem codes_differ :
    touchback .nfl2025 = 35 ∧ touchback .ncaa = 25 ∧ touchback .nfhs = 20 ∧
    kickLine .nfl2025 = 35 ∧ kickLine .ncaa = 35 ∧ kickLine .nfhs = 40 := by decide

end Kickoff
