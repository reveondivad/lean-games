/-
Basketball. NBA Rule 5: a free throw scores 1 and a field goal 2 or 3, and a game that is
level after the fourth period goes to overtime as often as needed.
-/
import Rulebook.Goals

namespace Basketball
open Rulebook

structure Game where
  /-- The period about to be played. Periods 1 to 4 are regulation. -/
  period : Nat
  home : Nat
  away : Nat
  deriving DecidableEq, Repr

def legalValue (v : Nat) : Bool := v == 1 || v == 2 || v == 3

/-- Another period may be played: regulation is not over, or the score is level. -/
def live (g : Game) : Prop := g.period ≤ 4 ∨ g.home = g.away

instance (g : Game) : Decidable (live g) := by unfold live; infer_instance

/-- The game after a period in which the two sides scored `pts`. -/
def after (g : Game) (pts : Nat × Nat) : Game := ⟨g.period + 1, g.home + pts.1, g.away + pts.2⟩

/-- The NBA rule. Play on while the game is live. -/
def nba : Rules Game (Nat × Nat) Game where
  yields g pts g' := live g ∧ g' = after g pts
  ok g := 1 ≤ g.period

/-- A rule that lets a level score stand after four periods, as a league with draws would. -/
def fourPeriods : Rules Game (Nat × Nat) Game where
  yields g pts g' := g.period ≤ 4 ∧ g' = after g pts
  ok g := 1 ≤ g.period

theorem nba_safe : Safe nba := by
  intro g pts g' _ h
  obtain ⟨_, rfl⟩ := h
  show 1 ≤ g.period + 1
  omega

/-- A finished game has a winner. -/
theorem final_not_level (g : Game) (h : ¬ live g) : g.home ≠ g.away := by
  intro e
  exact h (Or.inr e)

theorem four_periods_terminating : Terminating fourPeriods := by
  refine ⟨fun g => 5 - g.period, ?_⟩
  intro g pts g' _ h
  obtain ⟨hp, rfl⟩ := h
  show 5 - (g.period + 1) < 5 - g.period
  omega

/-- Overtime need not end. Scoreless periods keep the game level for ever. -/
theorem nba_not_terminating : ¬ Terminating nba := by
  intro ⟨clock, h⟩
  have key : ∀ n, clock ⟨5 + n, 0, 0⟩ + n ≤ clock ⟨5, 0, 0⟩ := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ n ih =>
      have step := h ⟨5 + n, 0, 0⟩ (0, 0) ⟨5 + (n + 1), 0, 0⟩ (by show 1 ≤ 5 + n; omega)
        ⟨Or.inr rfl, rfl⟩
      omega
  have := key (clock ⟨5, 0, 0⟩ + 1)
  omega

/-- Every total except 1 can be made from field goals alone. -/
theorem field_goal_totals (n : Nat) (h : n ≠ 1) : ∃ twos threes, n = 2 * twos + 3 * threes := by
  by_cases e : n % 2 = 0
  · exact ⟨n / 2, 0, by omega⟩
  · exact ⟨(n - 3) / 2, 1, by omega⟩

end Basketball
