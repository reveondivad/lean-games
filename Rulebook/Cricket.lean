/-
Cricket, limited overs. Law 17 (the over), Law 18 (scoring runs), Laws 21 and 22 (a no-ball
and a wide add runs and are bowled again), and the result of Law 16.
-/
import Rulebook.Goals

namespace Cricket
open Rulebook

structure Innings where
  /-- Legal deliveries bowled. Six make an over. -/
  balls : Nat
  runs : Nat
  wickets : Nat
  deriving DecidableEq, Repr

inductive Delivery where
  /-- A legal ball. -/
  | fair (runs : Nat) (wicket : Bool)
  /-- A wide or a no-ball. Its runs count and the ball is bowled again. -/
  | again (runs : Nat) (wicket : Bool)

def bowl (s : Innings) : Delivery → Innings
  | .fair r w => ⟨s.balls + 1, s.runs + r, s.wickets + w.toNat⟩
  | .again r w => ⟨s.balls, s.runs + r, s.wickets + w.toNat⟩

/-- The innings is over: ten wickets, the overs bowled, or the target reached. -/
def closed (overs : Nat) (target : Option Nat) (s : Innings) : Bool :=
  decide (10 ≤ s.wickets) || decide (6 * overs ≤ s.balls) ||
    (match target with
     | some t => decide (t ≤ s.runs)
     | none => false)

def innings (overs : Nat) (target : Option Nat) : Rules Innings Delivery Innings where
  yields s d s' := closed overs target s = false ∧ s' = bowl s d
  ok s := s.balls ≤ 6 * overs ∧ s.wickets ≤ 10

/-- The same innings when every ball is legal. -/
def fairOnly (overs : Nat) : Rules Innings (Nat × Bool) Innings where
  yields s d s' := closed overs none s = false ∧ s' = bowl s (.fair d.1 d.2)
  ok s := s.balls ≤ 6 * overs ∧ s.wickets ≤ 10

theorem open_bounds {overs : Nat} {target : Option Nat} {s : Innings}
    (h : closed overs target s = false) : s.wickets < 10 ∧ s.balls < 6 * overs := by
  constructor
  · by_cases c : 10 ≤ s.wickets
    · simp [closed, c] at h
    · omega
  · by_cases c : 6 * overs ≤ s.balls
    · simp [closed, c] at h
    · omega

theorem innings_safe (overs : Nat) (target : Option Nat) : Safe (innings overs target) := by
  intro s d s' _ h
  obtain ⟨hopen, rfl⟩ := h
  obtain ⟨hw, hb⟩ := open_bounds hopen
  cases d with
  | fair r w =>
    have : w.toNat ≤ 1 := by cases w <;> decide
    refine ⟨?_, ?_⟩ <;> dsimp only [bowl] <;> omega
  | again r w =>
    have : w.toNat ≤ 1 := by cases w <;> decide
    refine ⟨?_, ?_⟩ <;> dsimp only [bowl] <;> omega

/-- With legal balls only, an innings ends within six balls for each over. -/
theorem fair_only_terminating (overs : Nat) : Terminating (fairOnly overs) := by
  refine ⟨fun s => 6 * overs - s.balls, ?_⟩
  intro s d s' _ h
  obtain ⟨hopen, rfl⟩ := h
  obtain ⟨_, hb⟩ := open_bounds hopen
  show 6 * overs - (bowl s (.fair d.1 d.2)).balls < 6 * overs - s.balls
  dsimp only [bowl]
  omega

/-- An innings need not end. A bowler can bowl wides for ever. -/
theorem innings_not_terminating (overs : Nat) (h0 : 0 < overs) :
    ¬ Terminating (innings overs none) := by
  intro ⟨clock, h⟩
  have hopen : ∀ n, closed overs none ⟨0, n, 0⟩ = false := by
    intro n
    have : ¬ (6 * overs ≤ 0) := by omega
    simp [closed, this]
  have key : ∀ n, clock ⟨0, n, 0⟩ + n ≤ clock ⟨0, 0, 0⟩ := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ n ih =>
      have step := h ⟨0, n, 0⟩ (.again 1 false) ⟨0, n + 1, 0⟩
        (by refine ⟨?_, ?_⟩ <;> (try dsimp only) <;> omega) ⟨hopen n, rfl⟩
      omega
  have := key (clock ⟨0, 0, 0⟩ + 1)
  omega

inductive Result where
  | firstByRuns (n : Nat)
  | secondByWickets (n : Nat)
  | tie
  deriving DecidableEq, Repr

/-- The result from the two totals and the wickets the side batting second has lost. -/
def result (first second secondWickets : Nat) : Result :=
  if second < first then .firstByRuns (first - second)
  else if first < second then .secondByWickets (10 - secondWickets)
  else .tie

theorem tie_iff (a b w : Nat) : result a b w = .tie ↔ a = b := by
  unfold result
  by_cases h1 : b < a
  · simp [h1]; omega
  · by_cases h2 : a < b
    · simp [h1, h2]; omega
    · simp [h1, h2]; omega

end Cricket
