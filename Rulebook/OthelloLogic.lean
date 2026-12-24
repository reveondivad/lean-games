import Rulebook.Logic
import Rulebook.Othello

/-!
# Othello. No deadlock

A player must move when a move exists. The rules give a player without a move a pass, and they
end the game when neither player has a move. No position is left without a ruling.
-/

namespace Othello
open Rulebook

/-- The game is over when neither player can move. -/
def over (s : State) : Prop :=
  hasMove s.board s.turn = false ∧ hasMove s.board (!s.turn) = false

/-- **No deadlock.** In every position that is not over, the player to move has a legal move
or a pass. -/
theorem no_deadlock (s : State) : ¬ Stuck game over s := by
  intro ⟨_, hover, hno⟩
  cases h1 : hasMove s.board s.turn with
  | true =>
    simp only [hasMove, List.any_eq_true, decide_eq_true_eq] at h1
    obtain ⟨i, _, hi⟩ := h1
    exact hno (some i) ⟨place s.board s.turn i, !s.turn⟩ (by simp [game, next, hi])
  | false =>
    cases h2 : hasMove s.board (!s.turn) with
    | true => exact hno none ⟨s.board, !s.turn⟩ (by simp [game, next, h1, h2])
    | false => exact hover ⟨h1, h2⟩

end Othello
