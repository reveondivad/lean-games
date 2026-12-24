/-
A half of football as a count of plays. The clock holds `T` seconds. A timed down takes at
least one second. A kickoff that is not returned takes none, because the clock starts when the
ball is touched in the field of play. A try takes none. With no fouls the half holds at most
`3 * T` plays, and that number is reached. A foul by the defense on the last timed down extends
the half by an untimed down (NFL Rule 4-8-2), and then no bound holds.
-/
import Rulebook.Goals

namespace Half
open Rulebook

inductive Phase where
  | kickoff | scrimmage | try_ | untimed | over
  deriving DecidableEq, Repr

structure State where
  /-- Seconds left in the half. -/
  clock : Nat
  phase : Phase
  deriving DecidableEq, Repr

/-- One play of a half without fouls. `t` is the time the play takes off the clock. -/
inductive Step : State → State → Prop where
  | touchback {c : Nat} : 0 < c → Step ⟨c, .kickoff⟩ ⟨c, .scrimmage⟩
  | returned {c t : Nat} : 0 < t → t < c → Step ⟨c, .kickoff⟩ ⟨c - t, .scrimmage⟩
  | returnedOut {c t : Nat} : 0 < c → c ≤ t → Step ⟨c, .kickoff⟩ ⟨0, .over⟩
  | returnScore {c t : Nat} : 0 < c → 0 < t → Step ⟨c, .kickoff⟩ ⟨c - t, .try_⟩
  | down {c t : Nat} : 0 < t → t < c → Step ⟨c, .scrimmage⟩ ⟨c - t, .scrimmage⟩
  | lastDown {c t : Nat} : 0 < c → c ≤ t → Step ⟨c, .scrimmage⟩ ⟨0, .over⟩
  | touchdown {c t : Nat} : 0 < c → 0 < t → Step ⟨c, .scrimmage⟩ ⟨c - t, .try_⟩
  /-- A field goal or a safety with time left. A kickoff follows. -/
  | otherScore {c t : Nat} : 0 < t → t < c → Step ⟨c, .scrimmage⟩ ⟨c - t, .kickoff⟩
  | tryThenKick {c : Nat} : 0 < c → Step ⟨c, .try_⟩ ⟨c, .kickoff⟩
  | tryAtTheEnd : Step ⟨0, .try_⟩ ⟨0, .over⟩

/-- The same half with the extension of Rule 4-8-2. -/
inductive StepF : State → State → Prop where
  | clean {a b : State} : Step a b → StepF a b
  | foulOnLastDown {c t : Nat} : 0 < c → c ≤ t → StepF ⟨c, .scrimmage⟩ ⟨0, .untimed⟩
  | foulAgain : StepF ⟨0, .untimed⟩ ⟨0, .untimed⟩
  | untimedDown : StepF ⟨0, .untimed⟩ ⟨0, .over⟩

/-- `Plays r a n b`: `n` plays under `r` lead from `a` to `b`. -/
inductive Plays (r : State → State → Prop) : State → Nat → State → Prop where
  | nil {a : State} : Plays r a 0 a
  | cons {a m b : State} {n : Nat} : r a m → Plays r m n b → Plays r a (n + 1) b

theorem Plays.append {r : State → State → Prop} {a b c : State} {n m : Nat}
    (h₁ : Plays r a n b) (h₂ : Plays r b m c) : Plays r a (n + m) c := by
  induction h₁ with
  | nil => simpa using h₂
  | cons hs _ ih =>
    have h := Plays.cons hs (ih h₂)
    rwa [Nat.add_right_comm] at h

/-- The most plays that can still follow. -/
def pot : State → Nat
  | ⟨c, .kickoff⟩ => 3 * c
  | ⟨c, .scrimmage⟩ => 3 * c - 1
  | ⟨c, .try_⟩ => 3 * c + 1
  | ⟨_, .untimed⟩ => 0
  | ⟨_, .over⟩ => 0

theorem step_pot {a b : State} (h : Step a b) : pot b + 1 ≤ pot a := by
  cases h <;> simp only [pot] <;> omega

theorem plays_pot {a b : State} {n : Nat} (h : Plays Step a n b) : n + pot b ≤ pot a := by
  induction h with
  | nil => simp
  | cons hs _ ih =>
    have := step_pot hs
    omega

/-- **The bound.** A half of `T` seconds without fouls holds at most `3 * T` plays. -/
theorem half_bound {T n : Nat} {e : State} (h : Plays Step ⟨T, .kickoff⟩ n e) : n ≤ 3 * T := by
  have := plays_pot h
  simp only [pot] at this
  omega

theorem three_plays (c : Nat) (h : 0 < c) : Plays Step ⟨c + 1, .kickoff⟩ 3 ⟨c, .kickoff⟩ := by
  refine .cons (.touchback (by omega)) (.cons ?_ (.cons (.tryThenKick h) .nil))
  have h2 : Step ⟨c + 1, .scrimmage⟩ ⟨c + 1 - 1, .try_⟩ := .touchdown (by omega) (by omega)
  simpa using h2

/-- **The bound is reached.** A touchdown each second, a try and a kickoff that is not
returned fill the half with exactly `3 * T` plays. -/
theorem bound_attained : ∀ T, 0 < T → Plays Step ⟨T, .kickoff⟩ (3 * T) ⟨0, .over⟩
  | 0, h => absurd h (Nat.lt_irrefl 0)
  | 1, _ => by
    refine .cons (.touchback (by omega)) (.cons ?_ (.cons .tryAtTheEnd .nil))
    have h2 : Step ⟨1, .scrimmage⟩ ⟨1 - 1, .try_⟩ := .touchdown (by omega) (by omega)
    simpa using h2
  | T + 2, _ => by
    have h := (three_plays (T + 1) (by omega)).append (bound_attained (T + 1) (by omega))
    have e : 3 + 3 * (T + 1) = 3 * (T + 2) := by omega
    rw [e] at h
    exact h

/-- A half without fouls, as a rulebook of play. -/
def clean : Rules State Unit State where
  yields a _ b := Step a b
  ok _ := True

/-- A half with the extension for a foul by the defense. -/
def fouls : Rules State Unit State where
  yields a _ b := StepF a b
  ok _ := True

theorem clean_terminating : Terminating clean := by
  refine ⟨pot, ?_⟩
  intro a _ b _ h
  have := step_pot h
  omega

/-- With the extension the half need not end. Each foul buys one more untimed down. -/
theorem fouls_not_terminating : ¬ Terminating fouls := by
  intro ⟨clock, h⟩
  have := h ⟨0, .untimed⟩ () ⟨0, .untimed⟩ trivial .foulAgain
  omega

theorem untimed_downs (n : Nat) : Plays StepF ⟨0, .untimed⟩ (n + 1) ⟨0, .over⟩ := by
  induction n with
  | zero => exact .cons .untimedDown .nil
  | succ n ih => exact .cons .foulAgain ih

/-- **No bound with fouls.** For every `n` some legal half holds `n + 3` plays. -/
theorem no_bound_with_fouls (T n : Nat) (hT : 0 < T) :
    Plays StepF ⟨T, .kickoff⟩ (n + 3) ⟨0, .over⟩ := by
  have h := Plays.cons (r := StepF) (.clean (.touchback hT))
    (Plays.cons (.foulOnLastDown hT (Nat.le_refl T)) (untimed_downs n))
  exact h

end Half
