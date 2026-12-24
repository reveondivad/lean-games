/-
Snooker. Official Rules of Snooker, Section 3, Rule 3 (mode of play) and Rule 12 (free ball).

A break is the run of pots one player makes in a single turn. A red is worth 1 and the
colours 2 to 7. While reds remain, a red and a colour alternate and the colour is put back.
After the last red and its colour, the six colours go down in ascending order.

Under the rules a free ball takes the value of the ball on at any stage of a frame. This
model has the free ball only at the start of a break, the case that allows 155.
-/

namespace Snooker

inductive Phase where
  /-- A free ball is on. It is potted for 1 and no red leaves the table. -/
  | free
  | red
  | colour
  /-- The colours are being cleared and `k` of them remain. -/
  | clearing (k : Nat)
  deriving DecidableEq

structure Table where
  reds : Nat
  phase : Phase
  deriving DecidableEq

/-- The table after a legal pot worth `v`, or `none` if that pot is not on. -/
def pot (t : Table) (v : Nat) : Option Table :=
  match t.phase with
  | .free => if v = 1 ∧ 0 < t.reds then some ⟨t.reds, .colour⟩ else none
  | .red => if v = 1 ∧ 0 < t.reds then some ⟨t.reds - 1, .colour⟩ else none
  | .colour =>
    if 2 ≤ v ∧ v ≤ 7 then some ⟨t.reds, if t.reds = 0 then .clearing 6 else .red⟩ else none
  | .clearing 0 => none
  | .clearing (k + 1) => if v = 7 - k then some ⟨t.reds, .clearing k⟩ else none

/-- The score of a break, or `none` if some pot in it was not on. -/
def run : Table → List Nat → Option Nat
  | _, [] => some 0
  | t, v :: vs =>
    match pot t v with
    | some t' => (run t' vs).map (· + v)
    | none => none

/-- The value of the last `k` colours. -/
def left : Nat → Nat
  | 0 => 0
  | k + 1 => left k + (7 - k)

/-- The most that can still be scored from a table. -/
def bound (t : Table) : Nat :=
  match t.phase with
  | .free => 8 + 8 * t.reds + 27
  | .red => 8 * t.reds + 27
  | .colour => 7 + 8 * t.reds + 27
  | .clearing k => left k

theorem left_six : left 6 = 27 := by decide

theorem pot_bound {t t' : Table} {v : Nat} (h : pot t v = some t') : bound t' + v ≤ bound t := by
  have h6 := left_six
  obtain ⟨reds, phase⟩ := t
  cases phase with
  | free =>
    simp only [pot] at h
    split at h
    · cases h; simp only [bound]; omega
    · cases h
  | red =>
    simp only [pot] at h
    split at h
    · cases h; simp only [bound]; omega
    · cases h
  | colour =>
    simp only [pot] at h
    split at h
    · cases h
      by_cases hr : reds = 0
      · simp only [bound, hr, ite_true]; omega
      · simp only [bound, hr, ite_false]; omega
    · cases h
  | clearing k =>
    cases k with
    | zero => simp [pot] at h
    | succ k =>
      simp only [pot] at h
      split at h
      · cases h; simp only [bound, left]; omega
      · cases h

theorem run_le_bound : ∀ (vs : List Nat) (t : Table) (s : Nat), run t vs = some s → s ≤ bound t
  | [], _, s, h => by
    simp only [run] at h
    cases h
    exact Nat.zero_le _
  | v :: vs, t, s, h => by
    unfold run at h
    split at h
    · next t' hp =>
      cases hr : run t' vs with
      | none => simp [hr] at h
      | some s' =>
        simp [hr] at h
        have h1 := run_le_bound vs t' s' hr
        have h2 := pot_bound hp
        omega
    · cases h

def fullTable : Table := ⟨15, .red⟩

/-- No break from a full table exceeds 147. -/
theorem maximum_break (vs : List Nat) (s : Nat) (h : run fullTable vs = some s) : s ≤ 147 :=
  run_le_bound vs fullTable s h

/-- Fifteen reds each with the black, then the six colours. -/
def maximum : List Nat := (List.replicate 15 [1, 7]).flatten ++ [2, 3, 4, 5, 6, 7]

theorem maximum_break_exists : run fullTable maximum = some 147 := by decide +kernel

/-- With a free ball before the first red, the limit is 155. -/
theorem maximum_with_free_ball (vs : List Nat) (s : Nat) (h : run ⟨15, .free⟩ vs = some s) :
    s ≤ 155 :=
  run_le_bound vs ⟨15, .free⟩ s h

theorem free_ball_maximum_exists : run ⟨15, .free⟩ ([1, 7] ++ maximum) = some 155 := by
  decide +kernel

end Snooker
