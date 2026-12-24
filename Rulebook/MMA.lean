/-
Mixed martial arts in two editions. The first UFC events of 1993 had no rounds, no time limit
and no judges. The Unified Rules, approved in 2001, set rounds of five minutes and allow at
most five of them. The state counts the minutes fought.
-/
import Rulebook.Goals
import Rulebook.Scorecard

namespace MMA
open Rulebook

/-- No time limit. Another minute whenever both fighters go on. -/
def noTimeLimit : Rules Nat Bool Nat where
  yields m bothGoOn m' := bothGoOn = true ∧ m' = m + 1
  ok _ := True

/-- Unified Rules with `n` rounds of five minutes. -/
def unified (n : Nat) : Rules Nat Bool Nat where
  yields m bothGoOn m' := bothGoOn = true ∧ m < 5 * n ∧ m' = m + 1
  ok m := m ≤ 5 * n

theorem no_time_limit_not_terminating : ¬ Terminating noTimeLimit := by
  intro ⟨clock, h⟩
  have key : ∀ n, clock n + n ≤ clock 0 := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ n ih =>
      have step := h n true (n + 1) trivial ⟨rfl, rfl⟩
      omega
  have := key (clock 0 + 1)
  omega

theorem unified_terminating (n : Nat) : Terminating (unified n) := by
  refine ⟨fun m => 5 * n - m, ?_⟩
  intro m _ m' _ h
  obtain ⟨_, hlt, rfl⟩ := h
  show 5 * n - (m + 1) < 5 * n - m
  omega

/-- Two editions of one sport. The rules of 1993 name no end and the Unified Rules do. -/
theorem two_editions : ¬ Terminating noTimeLimit ∧ ∀ n, Terminating (unified n) :=
  ⟨no_time_limit_not_terminating, unified_terminating⟩

/-- A bout under the Unified Rules never runs past its scheduled minutes. -/
theorem unified_safe (n : Nat) : Safe (unified n) := by
  intro m _ m' _ h
  obtain ⟨_, hlt, rfl⟩ := h
  show m + 1 ≤ 5 * n
  omega

/-- The rules cap a bout at five rounds, so no bout lasts more than 25 minutes. -/
theorem at_most_25_minutes (n m : Nat) (hn : n ≤ 5) (hm : (unified n).ok m) : m ≤ 25 := by
  have : m ≤ 5 * n := hm
  omega

/-- Seconds fought when a bout ends in round `round` at `secs` seconds of that round. The
periods are given in minutes. `none` means the record runs past a period or names a round the
format does not have. -/
def elapsed (periods : List Nat) (round secs : Nat) : Option Nat :=
  if round = 0 ∨ periods.length < round then none
  else if 60 * periods.getD (round - 1) 0 < secs then none
  else some (60 * (periods.take (round - 1)).foldl (· + ·) 0 + secs)

/-- A three-round bout that goes the distance has lasted 900 seconds, and a five-round bout
1,500. -/
theorem full_distance :
    elapsed [5, 5, 5] 3 300 = some 900 ∧ elapsed [5, 5, 5, 5, 5] 5 300 = some 1500 ∧
    elapsed [5, 5, 5] 4 10 = none ∧ elapsed [5, 5, 5] 2 301 = none := by decide

end MMA
