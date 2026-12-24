/-
Three codes of one game. The NFL, the college code (NCAA) and the high school code (NFHS)
differ in the length of a quarter and in what follows a level score. The college code and the
NFL postseason play on until the score is not level. The NFL regular season plays one overtime
period and lets a level score stand.
-/
import Rulebook.Goals
import Rulebook.FootballHalf

namespace Codes
open Rulebook

inductive Code where
  | nfl | ncaa | nfhs
  deriving DecidableEq, Repr

/-- Seconds in a half: two quarters of fifteen minutes, or of twelve in the high school code. -/
def halfSeconds : Code → Nat
  | .nfhs => 2 * 12 * 60
  | _ => 2 * 15 * 60

/-- The most plays a half without fouls can hold under each code. -/
theorem plays_in_a_half (c : Code) {n : Nat} {e : Half.State}
    (h : Half.Plays Half.Step ⟨halfSeconds c, .kickoff⟩ n e) : n ≤ 3 * halfSeconds c :=
  Half.half_bound h

/-- 5,400 plays in the NFL and in college, 4,320 in high school. -/
theorem most_plays : 3 * halfSeconds .nfl = 5400 ∧ 3 * halfSeconds .ncaa = 5400 ∧
    3 * halfSeconds .nfhs = 4320 := by decide

/-- A game after regulation: the overtime periods played, and whether the score is level. -/
structure Extra where
  periods : Nat
  level : Bool
  deriving DecidableEq, Repr

/-- NFL regular season. One overtime period, and a level score then stands as a tie. -/
def nflRegular : Rules Extra Bool Extra where
  yields g lvl g' := g.level = true ∧ g.periods = 0 ∧ g' = ⟨1, lvl⟩
  ok _ := True

/-- NFL postseason and the college code. Another period while the score is level. -/
def untilDecided : Rules Extra Bool Extra where
  yields g lvl g' := g.level = true ∧ g' = ⟨g.periods + 1, lvl⟩
  ok _ := True

theorem nfl_regular_terminating : Terminating nflRegular := by
  refine ⟨fun g => 1 - g.periods, ?_⟩
  intro g lvl g' _ h
  obtain ⟨_, hp, rfl⟩ := h
  show 1 - 1 < 1 - g.periods
  omega

/-- The regular season can end level. -/
theorem regular_season_tie : nflRegular.yields ⟨0, true⟩ true ⟨1, true⟩ := ⟨rfl, rfl, rfl⟩

/-- After the one period no clause applies, so nothing follows a tie. -/
theorem nothing_after_one_period (g g' : Extra) (lvl : Bool) (h : 1 ≤ g.periods) :
    ¬ nflRegular.yields g lvl g' := by
  intro ⟨_, hp, _⟩
  omega

/-- Overtime that runs until a side leads need not end. -/
theorem until_decided_not_terminating : ¬ Terminating untilDecided := by
  intro ⟨clock, h⟩
  have key : ∀ n, clock ⟨n, true⟩ + n ≤ clock ⟨0, true⟩ := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ n ih =>
      have step := h ⟨n, true⟩ true ⟨n + 1, true⟩ trivial ⟨rfl, rfl⟩
      omega
  have := key (clock ⟨0, true⟩ + 1)
  omega

end Codes
