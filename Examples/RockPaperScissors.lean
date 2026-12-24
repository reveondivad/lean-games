import Rulebook.Logic

/-!
# Rock paper scissors. The smallest game, as a pattern to copy

Source: the game as children play it, in two sentences. Rock beats scissors, scissors beats
paper and paper beats rock. Equal throws tie. A file for a published rulebook names the
rulebook, its edition and its date here, and cites an article beside each clause.

The file follows the four steps of the repository on the smallest text we know. It is an
example and is not counted among the rulebooks in `Rulebook/`.
-/

namespace RockPaperScissors
open Rulebook

inductive Throw where
  | rock | paper | scissors
  deriving DecidableEq, Repr

/-- A ruling. The first player wins, the second player wins, or the throws tie. -/
inductive Result where
  | first | second | tie
  deriving DecidableEq, Repr

/-- Sentence 1. Rock beats scissors, scissors beats paper and paper beats rock. -/
def beats : Throw → Throw → Bool
  | .rock, .scissors | .scissors, .paper | .paper, .rock => true
  | _, _ => false

/-- The text as clauses, in the order of the text. A case is a pair of throws. Sentence 1 gives
the first two clauses, one for each player, and sentence 2 gives the third. -/
def text : Book (Throw × Throw) Result :=
  [⟨"1, first player", fun t => beats t.1 t.2, .first⟩,
   ⟨"1, second player", fun t => beats t.2 t.1, .second⟩,
   ⟨"2, equal throws", fun t => t.1 == t.2, .tie⟩]

/-- The procedure a referee follows. -/
def referee (t : Throw × Throw) : Result :=
  if beats t.1 t.2 then .first else if beats t.2 t.1 then .second else .tie

def throws : List Throw := [.rock, .paper, .scissors]

/-- The nine cases. -/
def cases : List (Throw × Throw) := throws.flatMap fun a => throws.map fun b => (a, b)

/-- Sentence 1 on its own, which is the first two clauses. -/
def sentenceOne : Book (Throw × Throw) Result := text.take 2

/-- **Gap.** Sentence 1 alone gives no ruling when both players throw rock. -/
theorem one_sentence_leaves_a_gap : sentenceOne.gap (.rock, .rock) = true := by decide

/-- **No gap and no conflict** with both sentences. Every case has a ruling and none has two. -/
theorem sound (t : Throw × Throw) : text.gap t = false ∧ text.conflict t = false := by
  obtain ⟨a, b⟩ := t
  cases a <;> cases b <;> decide

/-- Goal 1 of `Rulebook/Goals.lean` follows from the absence of a gap. -/
theorem complete : Complete (text.literal fun _ => True) :=
  Book.complete_of_no_gap _ _ fun t _ => (sound t).1

/-- Goal 2 follows from the absence of a conflict. -/
theorem consistent : Consistent (text.literal fun _ => True) :=
  Book.consistent_of_no_conflict _ _ fun t _ => (sound t).2

/-- **A referee can decide.** The clauses give exactly the ruling of the procedure. -/
theorem first_is_referee (t : Throw × Throw) : text.first t = some (referee t) := by
  obtain ⟨a, b⟩ := t
  cases a <;> cases b <;> decide

/-- **No dead clause.** Each of the three clauses decides some case. -/
theorem every_clause_live : text.dead cases = [] := by decide

/-- A property of the game and not of its wording. Every throw loses to some throw, so no
throw is best. -/
theorem no_best_throw (a : Throw) : ∃ b, beats b a = true := by
  cases a
  · exact ⟨.paper, rfl⟩
  · exact ⟨.scissors, rfl⟩
  · exact ⟨.rock, rfl⟩

end RockPaperScissors
