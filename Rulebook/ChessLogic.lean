import Rulebook.Logic
import Rulebook.ChessGoals

/-!
# Chess. No deadlock, and no circle in the definition of check

A player must move, and may not leave the king in check. The two duties cannot both be met when
no legal move exists. Articles 5.1.1 and 5.2.1 rule on exactly those positions.

A legal move is one that does not leave the mover's king in check. Check is an attack on the
king. If an attack needed a legal move, the three terms would define each other in a circle.
Articles 3.1.3 and 3.9.1 cut the circle. A piece attacks a square even when it could not legally
move there. The model follows them, and Lean accepts its definitions without any recursion
between the three.
-/

namespace Chess
open Rulebook

/-- A game that is still open has a legal move. -/
theorem open_has_move (s : State) (h : result s = .open) : (legalMoves s.pos).isEmpty = false := by
  cases he : (legalMoves s.pos).isEmpty with
  | false => rfl
  | true =>
    cases hc : inCheck s.pos with
    | true => simp [result, mated, hc, he] at h
    | false => simp [result, mated, stalemated, hc, he] at h

/-- **No deadlock.** A position with no legal move is a checkmate or a stalemate, so the game
is over and has a result. -/
theorem no_deadlock (s : State) : ¬ Stuck (play result) (fun s => result s ≠ .open) s := by
  intro ⟨_, hover, hno⟩
  have ho : result s = .open := Classical.byContradiction hover
  have hm := open_has_move s ho
  cases hl : legalMoves s.pos with
  | nil => simp [hl] at hm
  | cons m ms => exact hno m (s.step m) ⟨ho, by simp [hl], rfl⟩

/-- White king e1 and bishop e2, Black king h5 and rook e8. The bishop is pinned to its king. -/
def pinBoard : Board :=
  boardOf [(4, ⟨.white, .king⟩), (12, ⟨.white, .bishop⟩), (39, ⟨.black, .king⟩),
    (60, ⟨.black, .rook⟩)]

/-- **A pinned piece gives check.** With White to move the bishop has no legal move, and with
Black to move the same bishop has the black king in check. -/
theorem pinned_piece_gives_check :
    ((legalMoves ⟨pinBoard, .white, false, false, false, false, none⟩).all fun m => m.src != 12) = true ∧
    inCheck ⟨pinBoard, .white, false, false, false, false, none⟩ = false ∧
    inCheck ⟨pinBoard, .black, false, false, false, false, none⟩ = true := by decide +kernel

end Chess
