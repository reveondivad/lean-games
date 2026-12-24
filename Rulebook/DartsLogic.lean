import Rulebook.Logic
import Rulebook.Darts

/-!
# Darts. A bust rule with a hole, and the text that closes it

A leg must finish on a double. The lowest double scores 2, so a player who is left on 1 can
never finish. Two rule texts state the bust rule. The short text voids a visit that scores more
than the player requires. The full text also voids a visit that reaches zero without a double
and a visit that leaves a score of one.

Under the short text a player on 2 who hits a single 1 stands on 1, and no visit from there
ends the leg. That is a duty which no action can meet. Under the full text it cannot happen,
and from every score of 2 or more some line of play ends the leg.

A score of 0 stands for a leg that is won.
-/

namespace Darts
open Rulebook

/-- A visit: the darts before the last, the last dart, and whether the last dart is a double. -/
structure Visit where
  before : List Nat
  last : Nat
  double : Bool

def Visit.total (v : Visit) : Nat := v.before.sum + v.last

/-- Each dart is a miss or a score the board can give, and a double is a double. -/
def Visit.fits (v : Visit) : Prop :=
  (∀ x ∈ v.before, x = 0 ∨ x ∈ anyDart) ∧ (v.last = 0 ∨ v.last ∈ anyDart) ∧
    (v.double = true → v.last ∈ doubles)

/-- **The short text.** Only a visit that scores more than is required does not count. -/
inductive Short : Nat → Visit → Nat → Prop
  | win {s : Nat} {v : Visit} : v.total = s → v.double = true → Short s v 0
  | bust {s : Nat} {v : Visit} : s < v.total → Short s v s
  | count {s : Nat} {v : Visit} : v.total < s → Short s v (s - v.total)

/-- **The full text.** A visit also does not count if it reaches zero without a double, or if
it leaves a score of one. -/
inductive Full : Nat → Visit → Nat → Prop
  | win {s : Nat} {v : Visit} : v.total = s → v.double = true → Full s v 0
  | over {s : Nat} {v : Visit} : s < v.total → Full s v s
  | noDouble {s : Nat} {v : Visit} : v.total = s → v.double = false → Full s v s
  | leavesOne {s : Nat} {v : Visit} : v.total + 1 = s → Full s v s
  | count {s : Nat} {v : Visit} : v.total + 1 < s → Full s v (s - v.total)

/-- A score makes sense unless it is 1. -/
def short : Rules Nat Visit Nat := ⟨Short, fun s => s ≠ 1⟩
def full : Rules Nat Visit Nat := ⟨Full, fun s => s ≠ 1⟩

/-- The same rules with visits that the board can give. -/
def playable (r : Rules Nat Visit Nat) : Rules Nat Visit Nat :=
  ⟨fun s v s' => v.fits ∧ r.yields s v s', r.ok⟩

/-! ## The short text -/

/-- **Gap.** On 2, a single 2 reaches zero without a double. The short text has no ruling. -/
theorem short_not_complete : ¬ Complete short := by
  intro h
  obtain ⟨o, ho⟩ := h 2 ⟨[], 2, false⟩ (by show (2 : Nat) ≠ 1; decide)
  have ho' : Short 2 ⟨[], 2, false⟩ o := ho
  cases ho' with
  | win h1 h2 => simp at h2
  | bust h1 => simp [Visit.total] at h1
  | count h1 => simp [Visit.total] at h1

/-- On 2, a single 1 leaves 1. -/
theorem short_leaves_one : Short 2 ⟨[], 1, false⟩ 1 :=
  Short.count (s := 2) (v := ⟨[], 1, false⟩) (by decide)

/-- **Play does not stay legal.** The short text lets a player reach a score of 1. -/
theorem short_not_safe : ¬ Safe short := by
  intro h
  exact h 2 ⟨[], 1, false⟩ 1 (by show (2 : Nat) ≠ 1; decide) short_leaves_one rfl

theorem two_le_double : ∀ d ∈ doubles, 2 ≤ d := by decide

/-- On 1, every visit that the board can give leaves 1. -/
theorem stuck_on_one (v : Visit) (hv : v.fits) (s' : Nat) (h : Short 1 v s') : s' = 1 := by
  cases h with
  | win h1 h2 =>
    have h3 := two_le_double v.last (hv.2.2 h2)
    simp only [Visit.total] at h1
    omega
  | bust _ => rfl
  | count h1 =>
    simp only [Visit.total] at h1 ⊢
    omega

/-- **Impossible mandate.** From a score of 1 no line of play ends the leg. -/
theorem short_strands : ¬ CanEnd (playable short) (fun s => s = 0) 1 := by
  have key : ∀ s, CanEnd (playable short) (fun s => s = 0) s → s ≠ 1 := by
    intro s hs
    induction hs with
    | now h0 =>
      intro h1
      have h0' : _ = 0 := h0
      omega
    | later hy _ ih =>
      intro h1
      subst h1
      exact ih (stuck_on_one _ hy.1 _ hy.2)
  intro h
  exact key 1 h rfl

/-! ## The full text -/

/-- The scorer's procedure. -/
def after (s : Nat) (v : Visit) : Nat :=
  if v.total = s ∧ v.double = true then 0
  else if s ≤ v.total + 1 then s
  else s - v.total

/-- **A scorer can decide.** The full text gives exactly the result of the procedure. -/
theorem full_decidedBy : DecidedBy full after := by
  intro s v o _
  constructor
  · intro h
    have h' : Full s v o := h
    cases h' with
    | win h1 h2 => simp [after, h1, h2]
    | over h1 =>
      unfold after
      rw [ite_eq_right (fun h => by have := h.1; omega), ite_eq_left (by omega)]
    | noDouble h1 h2 => simp [after, h1, h2]
    | leavesOne h1 =>
      unfold after
      rw [ite_eq_right (fun h => by have := h.1; omega), ite_eq_left (by omega)]
    | count h1 =>
      unfold after
      rw [ite_eq_right (fun h => by have := h.1; omega), ite_eq_right (by omega)]
  · intro h
    subst h
    show Full s v (after s v)
    unfold after
    split
    · rename_i h
      exact .win h.1 h.2
    · rename_i h1
      split
      · by_cases h3 : s < v.total
        · exact .over h3
        · by_cases h4 : v.total = s
          · have h5 : v.double = false := by
              cases hd : v.double
              · rfl
              · exact absurd ⟨h4, hd⟩ h1
            exact .noDouble h4 h5
          · exact .leavesOne (by omega)
      · exact .count (by omega)

/-- **No gap and no conflict** in the full text. -/
theorem full_sound : Complete full ∧ Consistent full :=
  complete_and_consistent_of_decidedBy full_decidedBy

/-- **Play stays legal.** Under the full text no player is ever left on 1. -/
theorem full_safe : Safe full := by
  intro s v s' hs h
  have h' : Full s v s' := h
  have hs' : s ≠ 1 := hs
  show s' ≠ 1
  cases h' with
  | win _ _ => omega
  | over _ => exact hs'
  | noDouble _ _ => exact hs'
  | leavesOne _ => exact hs'
  | count h1 => omega

theorem small_doubles : ∀ s, s < 41 → 2 ≤ s → s % 2 = 0 → s ∈ doubles := by decide

theorem double_is_a_dart : ∀ d ∈ doubles, d ∈ anyDart := by decide

/-- **No impossible mandate.** From every score of 2 or more some line of play ends the leg. -/
theorem full_can_end_within : ∀ n s, s ≤ n → 2 ≤ s → CanEnd (playable full) (fun s => s = 0) s := by
  intro n
  induction n with
  | zero => intro s h1 h2; omega
  | succ n ih =>
    intro s h1 h2
    by_cases he : s % 2 = 0
    · by_cases hs : s < 41
      · have hd := small_doubles s hs h2 he
        have hw : Full s ⟨[], s, true⟩ 0 := Full.win (by simp [Visit.total]) rfl
        refine CanEnd.later (i := ⟨[], s, true⟩) (s' := 0) ⟨⟨?_, ?_, ?_⟩, hw⟩ (CanEnd.now rfl)
        · intro x hx; cases hx
        · exact Or.inr (double_is_a_dart s hd)
        · intro _; exact hd
      · have hc : Full s ⟨[], 2, false⟩ (s - (⟨[], 2, false⟩ : Visit).total) :=
          Full.count (by simp [Visit.total]; omega)
        have hc' : Full s ⟨[], 2, false⟩ (s - 2) := by simpa [Visit.total] using hc
        refine CanEnd.later (i := ⟨[], 2, false⟩) (s' := s - 2) ⟨⟨?_, ?_, ?_⟩, hc'⟩
          (ih (s - 2) (by omega) (by omega))
        · intro x hx; cases hx
        · exact Or.inr (by decide)
        · intro h; cases h
    · have hc : Full s ⟨[], 1, false⟩ (s - (⟨[], 1, false⟩ : Visit).total) :=
        Full.count (by simp [Visit.total]; omega)
      have hc' : Full s ⟨[], 1, false⟩ (s - 1) := by simpa [Visit.total] using hc
      refine CanEnd.later (i := ⟨[], 1, false⟩) (s' := s - 1) ⟨⟨?_, ?_, ?_⟩, hc'⟩
        (ih (s - 1) (by omega) (by omega))
      · intro x hx; cases hx
      · exact Or.inr (by decide)
      · intro h; cases h

theorem full_can_end (s : Nat) (h : 2 ≤ s) : CanEnd (playable full) (fun s => s = 0) s :=
  full_can_end_within s s (Nat.le_refl s) h

end Darts
