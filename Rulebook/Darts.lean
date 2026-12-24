/-
Darts. The standard 501 leg with a double to finish. A leg is won by bringing the score to exactly zero with a dart in a
double. The bull at 50 counts as a double.
-/
import Rulebook.Goals

namespace Darts
open Rulebook

def numbers : List Nat := (List.range 20).map (· + 1)

/-- What a dart can score when it finishes a leg. -/
def doubles : List Nat := numbers.map (2 * ·) ++ [50]

/-- What any dart can score. -/
def anyDart : List Nat := numbers ++ numbers.map (2 * ·) ++ numbers.map (3 * ·) ++ [25, 50]

/-- `r` is the total of no darts or of one dart. -/
def oneOrNone (r : Nat) : Bool := r == 0 || anyDart.contains r

/-- `r` is the total of at most two darts. -/
def twoOrFewer (r : Nat) : Bool :=
  oneOrNone r || anyDart.any fun x => x ≤ r && oneOrNone (r - x)

/-- Every total that at most two darts can make, written out. -/
def twoTotals : List Nat :=
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24,
   25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
   48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70,
   71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93,
   94, 95, 96, 97, 98, 99, 100, 101, 102, 104, 105, 107, 108, 110, 111, 114, 117, 120]

/-- `t` can be taken out with at most three darts, the last one a double. -/
def finishable (t : Nat) : Bool := doubles.any fun d => d ≤ t && twoTotals.contains (t - d)

def finishableIn (n : Nat) (t : Nat) : Bool :=
  match n with
  | 0 => false
  | 1 => doubles.contains t
  | 2 => doubles.any fun d => d ≤ t && oneOrNone (t - d)
  | _ => finishable t

/-- The seven scores at or below 170 that three darts cannot take out. -/
def bogeys : List Nat := [159, 162, 163, 165, 166, 168, 169]

/-- The written list is exactly what two darts can total. -/
theorem twoTotals_correct : ∀ r, r < 181 → twoOrFewer r = twoTotals.contains r := by
  decide +kernel

/-- The three-dart finishes are 2 to 170 without the seven bogey numbers. -/
theorem three_dart_finishes :
    ∀ t, t < 181 → finishable t = (decide (2 ≤ t ∧ t ≤ 170) && !bogeys.contains t) := by
  decide +kernel

/-- The highest finish is 110 with two darts and 50 with one. -/
theorem two_dart_finishes :
    finishableIn 2 110 = true ∧ (∀ t, t < 181 → 110 < t → finishableIn 2 t = false) ∧
    finishableIn 1 50 = true ∧ (∀ t, t < 181 → 50 < t → finishableIn 1 t = false) := by
  decide +kernel

/-! ## The nine-dart leg -/

theorem dart_le_sixty : ∀ d ∈ anyDart, d ≤ 60 := by decide +kernel

theorem sum_le (ds : List Nat) (h : ∀ d ∈ ds, d ≤ 60) : ds.sum ≤ 60 * ds.length := by
  induction ds with
  | nil => simp
  | cons d ds ih =>
    have h1 := h d (by simp)
    have h2 := ih (fun x hx => h x (by simp [hx]))
    simp only [List.sum_cons, List.length_cons]
    omega

/-- Eight darts cannot score 501. -/
theorem no_eight_dart_leg (ds : List Nat) (h : ∀ d ∈ ds, d ∈ anyDart) (hl : ds.length ≤ 8) :
    ds.sum ≠ 501 := by
  have h1 := sum_le ds (fun d hd => dart_le_sixty d (h d hd))
  omega

/-- Nine can. Seven treble twenties, treble nineteen and double twelve. -/
theorem nine_dart_leg :
    ([60, 60, 60, 60, 60, 60, 60, 57, 24].sum = 501) ∧
    (∀ d ∈ [60, 60, 60, 60, 60, 60, 60, 57, 24], d ∈ anyDart) ∧ 24 ∈ doubles := by
  decide +kernel

/-! ## A leg need not end -/

/-- A visit of darts that all miss leaves the score where it was. -/
def afterVisit (score : Nat) (ds : List Nat) (lastIsDouble : Bool) : Nat :=
  if ds.sum = score ∧ lastIsDouble = true then 0
  else if score ≤ ds.sum + 1 then score   -- bust, the score goes back
  else score - ds.sum

def leg : Rules Nat (List Nat × Bool) Nat where
  yields s v s' := 0 < s ∧ s' = afterVisit s v.1 v.2
  ok _ := True

theorem leg_not_terminating : ¬ Terminating leg := by
  intro ⟨clock, h⟩
  have h1 := h 501 ([0, 0, 0], false) 501 trivial (And.intro (by decide) (by decide))
  omega

end Darts
