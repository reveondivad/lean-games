/-
Formula 1. The race distance, the two-hour limit, and six scales of points. The winner scored
8 points from 1950, 9 from 1961, 10 from 1991 and 25 from 2010. The scale of 2003 paid eight
places and the scale of 2010 pays ten.
-/
import Rulebook.Goals
import Rulebook.Racing

namespace FormulaOne
open Rulebook

/-- Laps of a Grand Prix on a circuit of `lap` metres: the least number of whole laps that
exceeds `target` metres. The target is 305,000, and 260,000 in Monaco. -/
def lapsFor (lap target : Nat) : Nat := target / lap + 1

/-- **The lap count is well defined.** It exceeds the target, and one lap fewer does not. -/
theorem laps_exceed (lap target : Nat) (h : 0 < lap) :
    target < lapsFor lap target * lap ∧ (lapsFor lap target - 1) * lap ≤ target := by
  have h1 : target / lap * lap + target % lap = target := by
    rw [Nat.mul_comm]
    exact Nat.div_add_mod target lap
  have h2 : target % lap < lap := Nat.mod_lt _ h
  have h3 : (target / lap + 1) * lap = target / lap * lap + lap := Nat.add_one_mul _ _
  have h4 : target / lap + 1 - 1 = target / lap := Nat.add_sub_cancel (target / lap) 1
  unfold lapsFor
  rw [h3, h4]
  clear h3 h4
  generalize target / lap * lap = x at h1 ⊢
  generalize target % lap = r at h1 h2
  constructor <;> omega

/-- A circuit of 4,361 metres gives 70 laps. -/
theorem seventy_laps : lapsFor 4361 305000 = 70 := by decide

/-- A Grand Prix of `n` laps. Two hours of racing is 7,200 seconds. -/
def grandPrix (n slowest : Nat) : Rules Racing.Race Nat Racing.Race := Racing.timed n 7200 slowest

theorem grand_prix_terminating (n slowest : Nat) : Terminating (grandPrix n slowest) :=
  Racing.timed_terminating n 7200 slowest

inductive Scale where
  | s1950 | s1960 | s1961 | s1991 | s2003 | s2010
  deriving DecidableEq, Repr

/-- Points by finishing place, first place first. -/
def table : Scale → List Nat
  | .s1950 => [8, 6, 4, 3, 2]
  | .s1960 => [8, 6, 4, 3, 2, 1]
  | .s1961 => [9, 6, 4, 3, 2, 1]
  | .s1991 => [10, 6, 4, 3, 2, 1]
  | .s2003 => [10, 8, 6, 5, 4, 3, 2, 1]
  | .s2010 => [25, 18, 15, 12, 10, 8, 6, 4, 2, 1]

/-- The scale in force in a season. -/
def scaleOf (year : Nat) : Scale :=
  if year < 1960 then .s1950 else if year < 1961 then .s1960 else if year < 1991 then .s1961
  else if year < 2003 then .s1991 else if year < 2010 then .s2003 else .s2010

/-- Points for a finishing place, counted from 1. -/
def points (s : Scale) (place : Nat) : Nat :=
  if place = 0 then 0 else (table s).getD (place - 1) 0

/-- A point for the fastest lap was paid until 1959 and again from 2019 to 2024. -/
def fastestLapPoint (year : Nat) : Bool := year < 1960 || (2019 ≤ year && year ≤ 2024)

def total (s : Scale) : Nat := (table s).foldl (· + ·) 0

/-- Points handed out by one race for finishing places, scale by scale. -/
theorem race_totals :
    total .s1950 = 23 ∧ total .s1960 = 24 ∧ total .s1961 = 25 ∧ total .s1991 = 26 ∧
    total .s2003 = 39 ∧ total .s2010 = 101 := by decide

def decreasing : List Nat → Bool
  | a :: b :: rest => b < a && decreasing (b :: rest)
  | _ => true

/-- On every scale a better place scores more. -/
theorem better_place_scores_more (s : Scale) : decreasing (table s) = true := by
  cases s <;> decide

/-- **What a win is worth.** Two wins outscore three second places on the scale of 1991.
On the scales of 2003 and 2010 three second places outscore two wins. -/
theorem two_wins_or_three_seconds :
    3 * points .s1991 2 < 2 * points .s1991 1 ∧
    2 * points .s2003 1 < 3 * points .s2003 2 ∧
    2 * points .s2010 1 < 3 * points .s2010 2 := by decide

/-- The amendment of 1991 changed first place and nothing else. -/
theorem amendment_1991_is_narrow (place : Nat) (h : place ≠ 1) :
    points .s1991 place = points .s1961 place := by
  match place with
  | 0 => rfl
  | 1 => exact absurd rfl h
  | 2 => rfl
  | 3 => rfl
  | 4 => rfl
  | 5 => rfl
  | 6 => rfl
  | n + 7 => rfl

end FormulaOne
