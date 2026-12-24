/-
Boxing in three editions. Under the London Prize Ring Rules of 1838 and 1853 a round ended when
a man went down, and the next began if both came to the scratch. The rules set no number of
rounds. The Queensberry rules of 1867 fixed the round at three minutes and still named no last
round. Modern title fights run a set distance, 15 rounds until the 1980s and 12 since.
-/
import Rulebook.Goals
import Rulebook.Scorecard

namespace Boxing
open Rulebook

/-- A bout between rounds: the rounds fought so far. -/
structure Bout where
  rounds : Nat
  deriving DecidableEq, Repr

/-- London Prize Ring. Another round whenever both men come to the scratch. -/
def prizeRing : Rules Bout Bool Bout where
  yields b bothAtScratch b' := bothAtScratch = true ∧ b' = ⟨b.rounds + 1⟩
  ok _ := True

/-- Queensberry, fought to a finish. Timed rounds, and still no last round. -/
def toAFinish : Rules Bout Bool Bout where
  yields b bothFit b' := bothFit = true ∧ b' = ⟨b.rounds + 1⟩
  ok _ := True

/-- A bout over a set distance of `n` rounds. -/
def distance (n : Nat) : Rules Bout Bool Bout where
  yields b bothFit b' := bothFit = true ∧ b.rounds < n ∧ b' = ⟨b.rounds + 1⟩
  ok b := b.rounds ≤ n

theorem prize_ring_not_terminating : ¬ Terminating prizeRing := by
  intro ⟨clock, h⟩
  have key : ∀ n, clock ⟨n⟩ + n ≤ clock ⟨0⟩ := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ n ih =>
      have step := h ⟨n⟩ true ⟨n + 1⟩ trivial ⟨rfl, rfl⟩
      omega
  have := key (clock ⟨0⟩ + 1)
  omega

theorem to_a_finish_not_terminating : ¬ Terminating toAFinish := prize_ring_not_terminating

/-- A set distance ends the bout. -/
theorem distance_terminating (n : Nat) : Terminating (distance n) := by
  refine ⟨fun b => n - b.rounds, ?_⟩
  intro b _ b' _ h
  obtain ⟨_, hlt, rfl⟩ := h
  show n - (b.rounds + 1) < n - b.rounds
  omega

/-- The bout never runs past the distance. -/
theorem distance_safe (n : Nat) : Safe (distance n) := by
  intro b _ b' _ h
  obtain ⟨_, hlt, rfl⟩ := h
  show b.rounds + 1 ≤ n
  omega

/-- Two editions of one sport. The prize ring names no last round and a set distance does. -/
theorem two_editions : ¬ Terminating prizeRing ∧ ∀ n, Terminating (distance n) :=
  ⟨prize_ring_not_terminating, distance_terminating⟩

/-- Seconds of boxing in `n` rounds of three minutes. -/
def boxingSeconds (n : Nat) : Nat := n * 180

/-- The cut from 15 rounds to 12 took nine minutes of boxing off a title fight. -/
theorem fifteen_to_twelve :
    boxingSeconds 15 = 2700 ∧ boxingSeconds 12 = 2160 ∧
    boxingSeconds 15 - boxingSeconds 12 = 540 := by decide

/-- Twelve rounds give each side between 84 and 120 points on a card. -/
theorem twelve_round_card :
    Scorecard.card (List.replicate 12 Scorecard.Round.r109) = (120, 108) ∧
    Scorecard.card (List.replicate 12 Scorecard.Round.b107) = (84, 120) := by decide

end Boxing
