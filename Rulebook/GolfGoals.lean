import Rulebook.Goals
import Rulebook.Golf

/-!
# The eight goals, worked through for golf

Each section takes one goal from `Rulebook.Goals` and either proves it for the part of the Rules of
Golf and PGA TOUR practice modeled in `Rulebook.Golf`, or says why it does not apply yet.
-/

namespace Golf
open Rulebook

/-! ## Goals 1 to 3. Complete, Consistent, DecidedBy: the verdict on a match

Rule 3.2a(3) says who has won. Rule 3.2a(4) covers a match tied after the final hole. Read clause by
clause, with "play on" for everything else. -/

inductive Verdict where
  | wonByA | wonByB | tied | playOn
  deriving DecidableEq, Repr

/-- A match situation that makes sense: no more holes played than the round has, and no lead larger
than the holes played. -/
def MatchState.ok (N : Nat) (s : MatchState) : Prop :=
  s.played ≤ N ∧ s.lead ≤ s.played ∧ -s.lead ≤ s.played

inductive VerdictClause (N : Nat) : MatchState → Unit → Verdict → Prop where
  | wonByA {s} : (N : Int) - s.played < s.lead → VerdictClause N s () .wonByA
  | wonByB {s} : (N : Int) - s.played < -s.lead → VerdictClause N s () .wonByB
  | tied {s} : s.played = N → s.lead = 0 → VerdictClause N s () .tied
  | playOn {s} : s.played < N → ¬ Decided N s → VerdictClause N s () .playOn

def verdictRules (N : Nat) : Rules MatchState Unit Verdict := ⟨VerdictClause N, MatchState.ok N⟩

/-- The referee's procedure. -/
def verdict (N : Nat) (s : MatchState) : Verdict :=
  if (N : Int) - s.played < s.lead then .wonByA
  else if (N : Int) - s.played < -s.lead then .wonByB
  else if s.played = N then .tied
  else .playOn

/-- **Goal 3.** The procedure gives exactly the rulings of the clauses. Unlike the football down,
the clauses need no added priority: on sensible situations they never overlap. -/
theorem verdict_decidedBy (N : Nat) : DecidedBy (verdictRules N) (fun s _ => verdict N s) := by
  intro s u o hs
  have hs' : s.played ≤ N ∧ s.lead ≤ s.played ∧ -s.lead ≤ s.played := hs
  constructor
  · intro h
    show o = verdict N s
    unfold verdict
    cases h with
    | wonByA h1 => (repeat' split) <;> first | rfl | omega
    | wonByB h1 => (repeat' split) <;> first | rfl | omega
    | tied h1 h2 => (repeat' split) <;> first | rfl | omega
    | playOn h1 h2 =>
      simp only [Decided] at h2
      (repeat' split) <;> first | rfl | omega
  · intro h
    subst h
    show VerdictClause N s u (verdict N s)
    cases u
    unfold verdict
    split
    · exact .wonByA (by assumption)
    · split
      · exact .wonByB (by assumption)
      · split
        · exact .tied (by assumption) (by omega)
        · exact .playOn (by omega) (by simp only [Decided]; omega)

/-- **Goals 1 and 2** for the match verdict. -/
theorem verdict_sound (N : Nat) : Complete (verdictRules N) ∧ Consistent (verdictRules N) :=
  complete_and_consistent_of_decidedBy (verdict_decidedBy N)

/-! The cut, as a specification and a procedure. -/

def cutRules (n : Nat) : Rules (List Nat) Unit Nat :=
  ⟨fun scores _ line => IsCutLine n scores line, fun scores => n ≤ scores.length⟩

/-- **Goal 3** for the cut: "low n and ties" is decided by `cutLine`. -/
theorem cut_decidedBy (n : Nat) : DecidedBy (cutRules n) (fun scores _ => cutLine n scores) := by
  intro scores u line hs
  constructor
  · intro h; exact cutLine_unique n scores _ _ h (cutLine_spec n scores hs)
  · intro h; subst h; exact cutLine_spec n scores hs

/-- **Goals 1 and 2** for the cut. -/
theorem cut_sound (n : Nat) : Complete (cutRules n) ∧ Consistent (cutRules n) :=
  complete_and_consistent_of_decidedBy (cut_decidedBy n)

/-! ## Goals 4 and 5. Safe, Terminating: match play -/

/-- One more hole is played only while the match is undecided and holes remain. -/
def matchPlay (N : Nat) : Rules MatchState HoleResult MatchState :=
  ⟨fun s r s' => ¬ Decided N s ∧ s.played < N ∧ s' = step s r, MatchState.ok N⟩

/-- **Goal 4.** -/
theorem matchPlay_safe (N : Nat) : Safe (matchPlay N) := by
  intro s r s' hs h
  have hs' : s.played ≤ N ∧ s.lead ≤ s.played ∧ -s.lead ≤ s.played := hs
  have h' : ¬ Decided N s ∧ s.played < N ∧ s' = step s r := h
  obtain ⟨_, hlt, rfl⟩ := h'
  show (step s r).played ≤ N ∧ (step s r).lead ≤ (step s r).played ∧ -(step s r).lead ≤ (step s r).played
  cases r <;> simp only [step] <;> omega

/-- **Goal 5.** A match of `N` holes is over, won or tied, within `N` holes. -/
theorem matchPlay_terminating (N : Nat) : Terminating (matchPlay N) := by
  refine ⟨fun s => N - s.played, ?_⟩
  intro s r s' hs h
  have h' : ¬ Decided N s ∧ s.played < N ∧ s' = step s r := h
  obtain ⟨_, hlt, rfl⟩ := h'
  show N - (step s r).played < N - s.played
  cases r <;> simp only [step] <;> omega

/-! ## Goal 6. Symmetric -/

def swapSides (s : MatchState) : MatchState := ⟨s.played, -s.lead⟩

def swapResult : HoleResult → HoleResult
  | .win => .loss
  | .loss => .win
  | .tie => .tie

/-- **Goal 6** for match play: the rules treat the two players alike. -/
theorem matchPlay_symmetric (N : Nat) : Symmetric (matchPlay N) swapSides swapResult swapSides := by
  intro s r s' h
  have h' : ¬ Decided N s ∧ s.played < N ∧ s' = step s r := h
  obtain ⟨hd, hlt, rfl⟩ := h'
  show ¬ Decided N (swapSides s) ∧ (swapSides s).played < N ∧
    swapSides (step s r) = step (swapSides s) (swapResult r)
  refine ⟨?_, hlt, ?_⟩
  · simp only [Decided, swapSides] at *; omega
  · cases r
    · show (⟨s.played + 1, -(s.lead + 1)⟩ : MatchState) = ⟨s.played + 1, -s.lead - 1⟩
      congr 1; omega
    · show (⟨s.played + 1, -(s.lead - 1)⟩ : MatchState) = ⟨s.played + 1, -s.lead + 1⟩
      congr 1; omega
    · rfl

theorem countAtOrBelow_perm {a b : List Nat} (h : a.Perm b) (line : Nat) :
    countAtOrBelow a line = countAtOrBelow b line := by
  induction h with
  | nil => rfl
  | cons x _ ih => simp only [countAtOrBelow, ih]
  | swap x y l => simp only [countAtOrBelow]; omega
  | trans _ _ ih1 ih2 => exact ih1.trans ih2

theorem maxScore_perm {a b : List Nat} (h : a.Perm b) : maxScore a = maxScore b := by
  induction h with
  | nil => rfl
  | cons x _ ih => simp only [maxScore, ih]
  | swap x y l => simp only [maxScore]; omega
  | trans _ _ ih1 ih2 => exact ih1.trans ih2

theorem cutLineFrom_congr {a b : List Nat} (n : Nat)
    (h : ∀ line, countAtOrBelow a line = countAtOrBelow b line) :
    ∀ fuel l, cutLineFrom n a fuel l = cutLineFrom n b fuel l := by
  intro fuel
  induction fuel with
  | zero => intro l; rfl
  | succ f ih => intro l; simp only [cutLineFrom, h l, ih]

/-- **Goal 6** for the cut: the line does not depend on the order in which players are listed. -/
theorem cutLine_perm {a b : List Nat} (n : Nat) (h : a.Perm b) : cutLine n a = cutLine n b := by
  unfold cutLine
  rw [maxScore_perm h]
  exact cutLineFrom_congr n (countAtOrBelow_perm h) _ _

/-! ## Goal 7. NoProfitableFoul

Not applicable yet. The model takes strokes per hole as inputs and has no breaches of the Rules in
it. Penalties (Rule 1.3c) are the natural next piece. -/

/-! ## Goal 8. AgreesOn: the cut across editions

The PGA TOUR moved from "low 70 and ties" to "low 65 and ties" in 2019. -/

/-- **Goal 8.** A smaller `n` never raises the line. -/
theorem cutLine_mono {n m : Nat} (scores : List Nat) (hnm : n ≤ m) (hm : m ≤ scores.length) :
    cutLine n scores ≤ cutLine m scores := by
  have hn := cutLine_spec n scores (by omega)
  have hmspec := cutLine_spec m scores hm
  rcases Nat.lt_or_ge (cutLine m scores) (cutLine n scores) with h | h
  · have := hn.2 _ h
    have := hmspec.1
    omega
  · exact h

/-- So the amendment only ever removes players: everyone who makes the cut under the smaller number
would have made it under the larger. -/
theorem madeCut_of_smaller {n m : Nat} (scores : List Nat) (s : Nat) (hnm : n ≤ m)
    (hm : m ≤ scores.length) (h : madeCut n scores s = true) : madeCut m scores s = true := by
  have := cutLine_mono scores hnm hm
  simp only [madeCut, decide_eq_true_eq] at *
  omega

end Golf
