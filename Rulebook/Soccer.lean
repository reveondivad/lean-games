/-
Association football. Law 10: kicks from the penalty mark, and league points for a win,
a draw and a loss.
-/
import Rulebook.Goals

namespace Soccer
open Rulebook

/-- Kicks from the penalty mark. Side A kicks first and the sides alternate. -/
structure Kicks where
  ka : Nat
  kb : Nat
  ga : Nat
  gb : Nat
  deriving DecidableEq, Repr

/-- The kicks are over. Within the first five each, a side wins when the other can no longer
catch it. After that, a side wins when it leads after an equal number of kicks. -/
def Decided (s : Kicks) : Prop :=
  if s.ka ≤ 5 ∧ s.kb ≤ 5 then s.gb + (5 - s.kb) < s.ga ∨ s.ga + (5 - s.ka) < s.gb
  else s.ka = s.kb ∧ s.ga ≠ s.gb

instance (s : Kicks) : Decidable (Decided s) := by unfold Decided; infer_instance

def kick (s : Kicks) (goal : Bool) : Kicks :=
  if s.ka = s.kb then ⟨s.ka + 1, s.kb, s.ga + goal.toNat, s.gb⟩
  else ⟨s.ka, s.kb + 1, s.ga, s.gb + goal.toNat⟩

def shootout : Rules Kicks Bool Kicks where
  yields s goal s' := ¬ Decided s ∧ s' = kick s goal
  ok s := s.kb ≤ s.ka ∧ s.ka ≤ s.kb + 1 ∧ s.ga ≤ s.ka ∧ s.gb ≤ s.kb

theorem shootout_safe : Safe shootout := by
  intro s goal s' hok h
  obtain ⟨_, rfl⟩ := h
  obtain ⟨h1, h2, h3, h4⟩ := hok
  have hg : goal.toNat ≤ 1 := by cases goal <;> decide
  show (kick s goal).kb ≤ (kick s goal).ka ∧ (kick s goal).ka ≤ (kick s goal).kb + 1 ∧
    (kick s goal).ga ≤ (kick s goal).ka ∧ (kick s goal).gb ≤ (kick s goal).kb
  unfold kick
  split <;> dsimp only <;> omega

/-- No shootout is decided before the sixth kick. -/
theorem not_decided_before_six (s : Kicks) (hok : shootout.ok s) (h : s.ka + s.kb < 6) :
    ¬ Decided s := by
  obtain ⟨h1, h2, h3, h4⟩ := hok
  unfold Decided
  split <;> omega

/-- Six kicks can decide it: three goals against three misses. -/
theorem six_kicks_can_decide : Decided ⟨3, 3, 3, 0⟩ := by decide

theorem level (n : Nat) : ¬ Decided ⟨5 + n, 5 + n, 5 + n, 5 + n⟩ := by
  unfold Decided
  split <;> (try dsimp only at *) <;> omega

theorem ahead (n : Nat) : ¬ Decided ⟨5 + n + 1, 5 + n, 5 + n + 1, 5 + n⟩ := by
  unfold Decided
  split <;> (try dsimp only at *) <;> omega

theorem kick_level (n : Nat) :
    kick ⟨5 + n, 5 + n, 5 + n, 5 + n⟩ true = ⟨5 + n + 1, 5 + n, 5 + n + 1, 5 + n⟩ := by
  unfold kick
  split
  · rfl
  · rename_i h; exact absurd rfl h

theorem kick_ahead (n : Nat) :
    kick ⟨5 + n + 1, 5 + n, 5 + n + 1, 5 + n⟩ true =
      ⟨5 + (n + 1), 5 + (n + 1), 5 + (n + 1), 5 + (n + 1)⟩ := by
  unfold kick
  split
  · rename_i h; dsimp only at h; omega
  · rfl

/-- Sudden death need not end. Both sides score with every kick. -/
theorem sudden_death_not_terminating : ¬ Terminating shootout := by
  intro ⟨clock, h⟩
  have key : ∀ n, clock ⟨5 + n, 5 + n, 5 + n, 5 + n⟩ + n ≤ clock ⟨5, 5, 5, 5⟩ := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ n ih =>
      have s1 := h ⟨5 + n, 5 + n, 5 + n, 5 + n⟩ true _
        (by refine ⟨?_, ?_, ?_, ?_⟩ <;> (try dsimp only) <;> omega) ⟨level n, rfl⟩
      have s2 := h ⟨5 + n + 1, 5 + n, 5 + n + 1, 5 + n⟩ true _
        (by refine ⟨?_, ?_, ?_, ?_⟩ <;> (try dsimp only) <;> omega) ⟨ahead n, rfl⟩
      rw [kick_level] at s1
      rw [kick_ahead] at s2
      omega
  have := key (clock ⟨5, 5, 5, 5⟩ + 1)
  omega

/-- League points for one side of a match, with `win` points for a win. -/
def points (win gf ga : Nat) : Nat := if ga < gf then win else if gf = ga then 1 else 0

/-- With three points for a win a match hands out three points, or two when it is drawn. -/
theorem three_points_handed_out (gf ga : Nat) :
    points 3 gf ga + points 3 ga gf = if gf = ga then 2 else 3 := by
  unfold points
  by_cases h1 : ga < gf
  · have h2 : ¬ gf < ga := by omega
    have h3 : gf ≠ ga := by omega
    have h4 : ga ≠ gf := by omega
    simp [h1, h2, h3, h4]
  · by_cases h2 : gf < ga
    · have h3 : gf ≠ ga := by omega
      have h4 : ga ≠ gf := by omega
      simp [h1, h2, h3]
    · have h3 : gf = ga := by omega
      subst h3
      simp

/-- With two points for a win every match hands out two points. -/
theorem two_points_handed_out (gf ga : Nat) : points 2 gf ga + points 2 ga gf = 2 := by
  unfold points
  by_cases h1 : ga < gf
  · have h2 : ¬ gf < ga := by omega
    have h3 : gf ≠ ga := by omega
    have h4 : ga ≠ gf := by omega
    simp [h1, h2, h4]
  · by_cases h2 : gf < ga
    · have h3 : gf ≠ ga := by omega
      have h4 : ga ≠ gf := by omega
      simp [h1, h2, h3]
    · have h3 : gf = ga := by omega
      subst h3
      simp

end Soccer
