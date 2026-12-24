/-
Contract bridge. Laws of Duplicate Bridge 2017, Law 77, the duplicate scoring table.

The score is from the declaring side's point of view. `tricks` is the number of tricks
that side took, from 0 to 13.
-/
import Rulebook.Goals

namespace Bridge
open Rulebook

inductive Strain where
  | clubs | diamonds | hearts | spades | notrump
  deriving DecidableEq

inductive Risk where
  | undoubled | doubled | redoubled
  deriving DecidableEq

def strains : List Strain := [.clubs, .diamonds, .hearts, .spades, .notrump]
def risks : List Risk := [.undoubled, .doubled, .redoubled]
def bools : List Bool := [false, true]

def Strain.trick : Strain → Nat
  | .clubs => 20
  | .diamonds => 20
  | .hearts => 30
  | .spades => 30
  | .notrump => 30

def Risk.factor : Risk → Nat
  | .undoubled => 1
  | .doubled => 2
  | .redoubled => 4

/-- Points for the tricks bid and made. The first trick at notrump is worth 40. -/
def trickScore (level : Nat) (s : Strain) (r : Risk) : Nat :=
  (level * s.trick + (if s = .notrump then 10 else 0)) * r.factor

def overtrick (s : Strain) (r : Risk) (vul : Bool) : Nat :=
  match r with
  | .undoubled => s.trick
  | .doubled => if vul then 200 else 100
  | .redoubled => if vul then 400 else 200

/-- Game or part-score premium, slam premium, and the premium for making a doubled or
redoubled contract. -/
def premium (level : Nat) (s : Strain) (r : Risk) (vul : Bool) : Nat :=
  (if 100 ≤ trickScore level s r then (if vul then 500 else 300) else 50) +
  (if level = 6 then (if vul then 750 else 500)
    else if level = 7 then (if vul then 1500 else 1000) else 0) +
  (match r with
    | .undoubled => 0
    | .doubled => 50
    | .redoubled => 100)

/-- Doubled undertricks. Not vulnerable they cost 100, then 200 each for the second and
third, then 300 each. Vulnerable they cost 200, then 300 each. -/
def doubledPenalty (vul : Bool) (n : Nat) : Nat :=
  if vul then 300 * n - 100
  else if n ≤ 1 then 100 * n
  else if n ≤ 3 then 200 * n - 100
  else 300 * n - 400

/-- The schedule in force before 1987. Not vulnerable, every doubled undertrick after the
first cost 200. -/
def doubledPenaltyOld (vul : Bool) (n : Nat) : Nat :=
  if vul then 300 * n - 100 else 200 * n - 100

def penaltyWith (dbl : Bool → Nat → Nat) (r : Risk) (vul : Bool) (n : Nat) : Nat :=
  match r with
  | .undoubled => n * (if vul then 100 else 50)
  | .doubled => dbl vul n
  | .redoubled => 2 * dbl vul n

def scoreWith (dbl : Bool → Nat → Nat) (level : Nat) (s : Strain) (r : Risk) (vul : Bool)
    (tricks : Nat) : Int :=
  if level + 6 ≤ tricks then
    Int.ofNat (trickScore level s r + (tricks - (level + 6)) * overtrick s r vul +
      premium level s r vul)
  else -Int.ofNat (penaltyWith dbl r vul (level + 6 - tricks))

/-- Law 77. -/
def score : Nat → Strain → Risk → Bool → Nat → Int := scoreWith doubledPenalty

def scoreOld : Nat → Strain → Risk → Bool → Nat → Int := scoreWith doubledPenaltyOld

/-- Every contract with its vulnerability. There are 210. -/
def contracts : List (Nat × Strain × Risk × Bool) :=
  [1, 2, 3, 4, 5, 6, 7].flatMap fun l =>
    strains.flatMap fun s => risks.flatMap fun r => bools.map fun v => (l, s, r, v)

def result (c : Nat × Strain × Risk × Bool) (tricks : Nat) : Int :=
  score c.1 c.2.1 c.2.2.1 c.2.2.2 tricks

def resultOld (c : Nat × Strain × Risk × Bool) (tricks : Nat) : Int :=
  scoreOld c.1 c.2.1 c.2.2.1 c.2.2.2 tricks

/-! ## What the table guarantees -/

/-- No result scores more than 3,160 or less than minus 7,600. -/
theorem score_bounds :
    ∀ c ∈ contracts, ∀ t, t < 14 → -7600 ≤ result c t ∧ result c t ≤ 3160 := by
  decide +kernel

/-- The best result is not the redoubled grand slam at 2,980. It is one notrump redoubled,
vulnerable, with all thirteen tricks. -/
theorem best_and_worst :
    score 1 .notrump .redoubled true 13 = 3160 ∧
    score 7 .notrump .redoubled true 13 = 2980 ∧
    score 7 .notrump .redoubled true 0 = -7600 := by decide +kernel

/-- One more trick is always worth more, at every contract. -/
theorem every_trick_counts :
    ∀ c ∈ contracts, ∀ t, t < 13 → result c t < result c (t + 1) := by decide +kernel

/-- A made contract scores above zero and a defeated one below. No result is zero. -/
theorem made_or_down :
    ∀ c ∈ contracts, ∀ t, t < 14 →
      (c.1 + 6 ≤ t → 0 < result c t) ∧ (t < c.1 + 6 → result c t < 0) := by decide +kernel

/-! ## The 1987 amendment -/

/-- The new schedule changes a result only for a doubled or redoubled contract, not
vulnerable, down four or more. -/
theorem amendment_agrees :
    ∀ c ∈ contracts, ∀ t, t < 14 →
      (c.2.2.1 = .undoubled ∨ c.2.2.2 = true ∨ c.1 + 3 ≤ t) → result c t = resultOld c t := by
  decide +kernel

/-- A vulnerable grand slam in a major or notrump scores 2,210. -/
theorem grand_slam_value :
    score 7 .hearts .undoubled true 13 = 2210 ∧ score 7 .spades .undoubled true 13 = 2210 ∧
    score 7 .notrump .undoubled true 13 = 2220 := by decide +kernel

/-- Before 1987 a side that was not vulnerable could bid seven spades over that slam and
come out ahead by taking only two tricks. -/
theorem old_sacrifice :
    ∀ t, t < 14 → (-2210 < scoreOld 7 .spades .doubled false t ↔ 2 ≤ t) := by decide +kernel

/-- Since 1987 the same sacrifice needs five tricks. -/
theorem new_sacrifice :
    ∀ t, t < 14 → (-2210 < score 7 .spades .doubled false t ↔ 5 ≤ t) := by decide +kernel

end Bridge
