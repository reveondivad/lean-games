import Rulebook.Goals
import Rulebook.Football

/-!
# The eight goals, worked through for football

Each section takes one goal from `Rulebook.Goals` and either proves it for the part of the 2026 NFL
rulebook modeled in `Rulebook.Football`, or says why it is still open.
-/

namespace NFL
open Rulebook

/-! ## Goals 1 to 3. Complete, Consistent, DecidedBy: the ruling on a down

Two articles, each taken on its own words. Rule 7-3-1(a) gives a new series when the ball is dead at
or beyond the line to gain. Rule 3-38 scores a touchdown when the ball is dead on or behind the
opponent's goal line. The line to gain is never past the goal line (Rule 3-8-3), so on every
touchdown both fire at once. -/

inductive Ruling where
  | touchdown | newSeries | nextDown | turnoverOnDowns
  deriving DecidableEq, Repr

/-- The clauses as independent sentences. The input is the gain in yards. -/
inductive Literal : Situation → Int → Ruling → Prop where
  | touchdown {s g} : s.toGoal ≤ g → Literal s g .touchdown
  | newSeries {s g} : s.toGo ≤ g → Literal s g .newSeries
  | nextDown {s g} : g < s.toGo → s.down < 4 → Literal s g .nextDown
  | turnover {s g} : g < s.toGo → 4 ≤ s.down → Literal s g .turnoverOnDowns

def literal : Rules Situation Int Ruling := ⟨Literal, Situation.WF⟩

/-- Goal 1 holds for the literal reading: it has no gaps. -/
theorem literal_complete : Complete literal := by
  intro s g _
  by_cases h1 : s.toGo ≤ g
  · exact ⟨_, .newSeries h1⟩
  · by_cases h2 : s.down < 4
    · exact ⟨_, .nextDown (by omega) h2⟩
    · exact ⟨_, .turnover (by omega) (by omega)⟩

/-- **Goal 2 fails for the literal reading.** First and goal at the 5, a gain of 5: one clause says
touchdown and another says first down. -/
theorem literal_not_consistent : ¬ Consistent literal := by
  intro h
  have := h ⟨1, 5, 5⟩ 5 .touchdown .newSeries (by simp [literal, Situation.WF])
    (.touchdown (by decide)) (.newSeries (by decide))
  cases this

/-- The same clauses with the priority every reader supplies: a score ends the down. -/
inductive Prioritized : Situation → Int → Ruling → Prop where
  | touchdown {s g} : s.toGoal ≤ g → Prioritized s g .touchdown
  | newSeries {s g} : g < s.toGoal → s.toGo ≤ g → Prioritized s g .newSeries
  | nextDown {s g} : g < s.toGo → s.down < 4 → Prioritized s g .nextDown
  | turnover {s g} : g < s.toGo → 4 ≤ s.down → Prioritized s g .turnoverOnDowns

def prioritized : Rules Situation Int Ruling := ⟨Prioritized, Situation.WF⟩

/-- The referee's procedure. -/
def rule (s : Situation) (g : Int) : Ruling :=
  if s.toGoal ≤ g then .touchdown
  else if s.toGo ≤ g then .newSeries
  else if s.down < 4 then .nextDown
  else .turnoverOnDowns

/-- **Goal 3.** With the priority stated, the procedure gives exactly the rulings of the clauses. -/
theorem prioritized_decidedBy : DecidedBy prioritized rule := by
  intro s g o hs
  simp only [prioritized, Situation.WF] at hs
  constructor
  · intro h
    cases h <;> simp only [rule] <;> split <;>
      first | rfl | omega | (split <;> first | rfl | omega | (split <;> first | rfl | omega))
  · intro h
    subst h
    simp only [rule]
    split
    · exact .touchdown (by assumption)
    · split
      · exact .newSeries (by omega) (by assumption)
      · split
        · exact .nextDown (by omega) (by assumption)
        · exact .turnover (by omega) (by omega)

/-- **Goals 1 and 2** for the prioritized rules. -/
theorem prioritized_sound : Complete prioritized ∧ Consistent prioritized :=
  complete_and_consistent_of_decidedBy prioritized_decidedBy

/-! ## Goal 4. Safe -/

/-- Play from scrimmage: the next situation, for whichever team then has the ball. -/
def scrimmage : Rules Situation Int Situation :=
  ⟨fun s g s' => afterPlay s g = .next s' ∨ afterPlay s g = .newSeriesOpp s', Situation.WF⟩

/-- **Goal 4** for runs and passes. -/
theorem scrimmage_safe : Safe scrimmage := by
  intro s g s' hs h
  have hwf := afterPlay_wf s g hs
  rcases h with h | h <;> rw [h] at hwf <;> exact hwf

/-- Fouls before the snap. The input is the yardage and whether the offense fouled. -/
def presnap : Rules Situation (Nat × Bool) Situation :=
  ⟨fun s i s' => s' = afterPresnapFoul s i.1 i.2, Situation.WF⟩

/-- **Goal 4** for fouls before the snap. -/
theorem presnap_safe : Safe presnap := by
  intro s i s' hs h
  subst h
  exact afterPresnapFoul_wf s i.1 i.2 hs (by omega)

/-! ## Goal 5. Terminating

A whole game ends because the clock runs out (Rule 4), and the clock is not modeled yet, so the goal
is open for the game. What we can prove now is the local version: a series of downs cannot go on. -/

/-- The plays that keep the same series alive. -/
def series : Rules Situation Int Situation :=
  ⟨fun s g s' => afterPlay s g = .next s' ∧ s'.down = s.down + 1, Situation.WF⟩

/-- **Goal 5, for a series.** A series ends within four downs. -/
theorem series_terminating : Terminating series := by
  refine ⟨fun s => 5 - s.down, ?_⟩
  intro s g s' hs h
  have hs' : s.WF := hs
  have h' : afterPlay s g = .next s' ∧ s'.down = s.down + 1 := h
  unfold Situation.WF at hs'
  show 5 - s'.down < 5 - s.down
  omega

/-! ## Goal 6. Symmetric -/

/-- The scoring rules do not care which team is called home. -/
theorem reachable_swap {a b : Nat} (h : Reachable a b) : Reachable b a := by
  induction h with
  | start => exact .start
  | home s _ ih => exact .away s ih
  | away s _ ih => exact .home s ih

/-- **Goal 6** for scoring: a pair of totals is possible exactly when its mirror image is. -/
theorem reachable_symmetric (a b : Nat) : Reachable a b ↔ Reachable b a :=
  ⟨reachable_swap, reachable_swap⟩

/-! ## Goal 7. NoProfitableFoul

Proved here for one foul and one measure of value: a 5-yard foul by the offense before the snap,
valued by field position alone. The goal is open in general, and football is known to break it once
the clock or the kicking game counts. A team near midfield can take a deliberate delay of game to
give its punter more room. -/

/-- The offense's choice before the snap: commit a 5-yard foul (`true`) or not (`false`). -/
def presnapChoice : Rules Situation Bool Situation :=
  ⟨fun s foul s' => s' = if foul then afterPresnapFoul s 5 true else s, Situation.WF⟩

/-- **Goal 7, field position only.** The foul never leaves the offense closer to the goal line. -/
theorem offense_presnap_foul_never_gains :
    NoProfitableFoul presnapChoice (fun _ foul => foul = false) (fun s' => -s'.toGoal) := by
  intro s foul o hs hfoul h
  have hs' : s.WF := hs
  have h' : o = if foul then afterPresnapFoul s 5 true else s := h
  refine ⟨false, s, rfl, ?_, ?_⟩
  · show s = if false then afterPresnapFoul s 5 true else s
    rfl
  · cases foul
    · exact absurd rfl hfoul
    · subst h'
      show -(afterPresnapFoul s 5 true).toGoal ≤ -s.toGoal
      rw [afterPresnapFoul_toGoal]
      unfold Situation.WF at hs'
      simp only [↓reduceIte, penaltyDistance]
      omega

/-! ## Goal 8. AgreesOn -/

/-- **Goal 8.** Stating the priority is a surgical amendment: the literal and prioritized readings
agree on every play that is not a touchdown. -/
theorem prioritized_agreesOn : AgreesOn literal prioritized (fun s g => g < s.toGoal) := by
  intro s g o hg
  constructor
  · intro h
    cases h with
    | touchdown h => omega
    | newSeries h => exact .newSeries hg h
    | nextDown h h' => exact .nextDown h h'
    | turnover h h' => exact .turnover h h'
  · intro h
    cases h with
    | touchdown h => omega
    | newSeries _ h => exact .newSeries h
    | nextDown h h' => exact .nextDown h h'
    | turnover h h' => exact .turnover h h'

end NFL
