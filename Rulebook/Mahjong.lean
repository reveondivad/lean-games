/-
Riichi mahjong. The scoring table that turns han and fu into points, as used on Tenhou
and in the 2025 World Riichi Championship rules. Thirteen han and more score as a counted
yakuman at 8,000 basic points. Other rule sets, among them the 2022 World Riichi
Championship rules and M.League, stop such a hand at 6,000.

Basic points are fu times two to the power han plus two, capped at 2,000. Five han and
more go by fixed limits. Every payment is rounded up to the next hundred.
-/
import Rulebook.Goals

namespace Mahjong
open Rulebook

def ceil100 (n : Nat) : Nat := (n + 99) / 100 * 100

/-- Basic points. With `kiriage`, 4 han 30 fu and 3 han 60 fu count as a mangan. -/
def basic (kiriage : Bool) (han fu : Nat) : Nat :=
  if 13 ≤ han then 8000
  else if 11 ≤ han then 6000
  else if 8 ≤ han then 4000
  else if 6 ≤ han then 3000
  else if 5 ≤ han then 2000
  else if kiriage = true ∧ 1920 ≤ fu * 2 ^ (han + 2) then 2000
  else min 2000 (fu * 2 ^ (han + 2))

/-- A win by ron. The discarder pays everything. -/
def ron (kiriage dealer : Bool) (han fu : Nat) : Nat :=
  ceil100 (basic kiriage han fu * (if dealer then 6 else 4))

/-- A win by tsumo. What the dealer pays and what each other player pays. A dealer who
wins is paid the first amount by all three. -/
def tsumo (kiriage : Bool) (han fu : Nat) : Nat × Nat :=
  (ceil100 (basic kiriage han fu * 2), ceil100 (basic kiriage han fu))

def tsumoTotal (kiriage dealer : Bool) (han fu : Nat) : Nat :=
  if dealer then 3 * (tsumo kiriage han fu).1
  else (tsumo kiriage han fu).1 + 2 * (tsumo kiriage han fu).2

/-- The fu values a hand can have. -/
def fus : List Nat := [20, 25, 30, 40, 50, 60, 70, 80, 90, 100, 110]

def bools : List Bool := [false, true]

/-- More han never pays less. -/
theorem han_monotone :
    ∀ k ∈ bools, ∀ d ∈ bools, ∀ f ∈ fus, ∀ h, h < 14 → ron k d h f ≤ ron k d (h + 1) f := by
  decide +kernel

/-- The kiriage option changes exactly two cells of the table. -/
theorem kiriage_agrees :
    ∀ f ∈ fus, ∀ h, h < 15 → ¬ (h = 4 ∧ f = 30) → ¬ (h = 3 ∧ f = 60) →
      basic true h f = basic false h f := by decide +kernel

theorem kiriage_differs :
    basic false 4 30 = 1920 ∧ basic true 4 30 = 2000 ∧
    basic false 3 60 = 1920 ∧ basic true 3 60 = 2000 := by decide +kernel

/-- Rounding each payer up means a self-drawn win never collects less than the same hand
won by ron, and never more than 200 points extra. -/
theorem tsumo_at_least_ron :
    ∀ k ∈ bools, ∀ d ∈ bools, ∀ f ∈ fus, ∀ h, h < 15 → 1 ≤ h →
      ron k d h f ≤ tsumoTotal k d h f ∧ tsumoTotal k d h f ≤ ron k d h f + 200 := by
  decide +kernel

end Mahjong
