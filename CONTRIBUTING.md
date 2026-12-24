# Adding a game

The repository is https://github.com/reveondivad/lean-games. It is released under CC0 1.0, a dedication to the public domain, and a contribution is accepted on the same terms.

We want every game with a written rule text in Lean, proved where it can be proved and replayed where a record exists. `GAMES.md` lists what is done and what is open. This file says how to take a row.

## What counts as a contribution

A contribution can be small. A new row in `GAMES.md` with a rule text and a public record is one. A Lean file with the rules of a game and two theorems is one. So is a replay of a game that already has its theorems, a second edition of a rule that is already here, or a correction to a model that misreads its rulebook. A partial model is welcome when it says what it leaves out.

## Claiming a game

Open an issue named for the game before you start, so that two people do not write the same file. Say which rulebook and which edition you will read. If a week passes with no word on an issue, anyone may take the game over.

## The four steps

Every game in this repository went through the same process, and Section 3 of the paper describes it in full.

**Step one, write the text as clauses.** Read the rulebook and write each clause as a Lean definition, in the order of the text. Put the number of the article beside each definition, and put the edition and its date at the top of the file. Where it matters that a case could have two rulings or none, write the rules as a relation with the structure `Rules` from `Rulebook/Goals.lean`, or as a list of clauses with `Book` from `Rulebook/Logic.lean`. A plain Lean function always gives exactly one answer, and that hides the two faults we most want to find.

**Step two, state hypotheses and settle them.** `Rulebook/Goals.lean` defines eight properties that a rulebook should have. They are `Complete`, `Consistent`, `DecidedBy`, `Safe`, `Terminating`, `Symmetric`, `NoProfitableFoul` and `AgreesOn`. `Rulebook/Logic.lean` adds tests on the clauses of a text, such as `gap`, `conflict` and `dead`. State the ones that apply to your game as theorems. Lean then proves each one or proves a case that breaks it, and either result is a finding. A fault that a later clause of the same rulebook repairs is worth two theorems, one for the fault and one for the repair.

**Step three, replay a record.** Add a request for your game to `Replay/Games.lean`, so that the same definitions compile into the replay program. Add a function with the name of your game to `harness/games_replay.py`. It reads a public archive, or computes the answers with an independent program, sends the cases to the Lean program and compares. It writes `results/<game>/summary.txt` and `results/<game>/mismatches.tsv`. A record of real play is the stronger test. An independent program is acceptable where no record exists.

**Step four, classify every difference.** Trace each mismatch to its source and give it one of four classes. The model is wrong, the harness is wrong, the record is wrong, or the rule itself allows both answers. Fix the first two and report the last two. Then add a line for your game to the function `mutate` in the harness and run the replay once with `FAULT=1`. A comparison that does not notice damaged input is not testing anything.

## The smallest example

Rock paper scissors has two sentences. `Examples/RockPaperScissors.lean` takes them through the steps above, and `lake build` checks it with the rest of the repository. The file is printed here in full.

The first sentence becomes the function `beats`. The text becomes a list of three clauses, two from the first sentence and one from the second. The theorems then say what the text guarantees. The first sentence alone leaves a gap on equal throws. Both sentences together leave no gap and no conflict. The referee's procedure gives the ruling of the clauses, and every clause decides some case. The last theorem is about the game. No throw is best.

```lean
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
```

To start a game of your own, copy the file to `Rulebook/<Game>.lean`, replace the three clauses with the clauses of your rule text, add `import Rulebook.<Game>` to `Rulebook.lean` and run `lake build`. For larger patterns read `Rulebook/Eligibility.lean`, which takes one football rule from its text to the record, and `Rulebook/DartsLogic.lean`, which sets two texts of one rule side by side.

## House rules

The repository uses Lean 4.35.0 with no dependencies. Do not add Mathlib, so that the kernel can evaluate any definition on a concrete position and the build stays short. A proof may not use `sorry`, a new axiom or `native_decide`. Use `decide` for finite questions and add `+kernel` when the default limit is too low.

Name a theorem for what it says. `bowled_takes_precedence` tells a reader more than `thm_32_2`. Give each theorem a comment of one or two sentences that a person who knows the game and not Lean can read.

Rulebooks and archives are other people's work. Paraphrase a rule and cite its article number, and do not paste the text of a rulebook into a file. Do not add archive data to the repository. A harness reads its data from a folder that the user names, and its summary states the source, the date it was read and the license.

Every number in a summary comes from a run. Do not type a result by hand.

## What a pull request needs

| Check | How we verify it |
|---|---|
| The build passes | `lake build` ends with no error |
| No proof is left open | `grep -rw sorry Rulebook Replay` finds nothing |
| The source is named | The top of the file gives the rulebook, its edition and its date, and each clause cites its article |
| At least one goal or clause test is proved | A theorem that uses `Rulebook/Goals.lean` or `Rulebook/Logic.lean` |
| The limits are stated | The file or the row says which parts of the rulebook the model leaves out |
| A replay, if there is one, is reproducible | The command is in `README.md`, and `results/<game>/` holds the summary and the mismatches |
| Damage is noticed | A run with `FAULT=1` reports mismatches |
| The row is updated | `GAMES.md` moves the game from the open tables to the table of games in Lean |

## Commands

```
lake build
python3 harness/games_replay.py .lake/build/bin/games-replay results <game> [data files]
FAULT=1 python3 harness/games_replay.py .lake/build/bin/games-replay /tmp/fault <game> [data files]
```

## What we will not merge

We do not merge a model that claims more than it proves, a replay whose differences are left unexplained, or a file that copies a rulebook's text. We also do not merge rules written from memory when a published text exists. The paper lists the models here that still have that weakness, and replacing them with a reading of the official text is a welcome contribution in itself.
