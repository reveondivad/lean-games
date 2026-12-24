/-
Racing. A race is a count of laps by the leader and a clock. A drone race under the FAI rules
is three laps and the first across the line wins. A Formula 1 Grand Prix is the least number of
laps that exceeds 305 km, with a limit of two hours of racing. The first rule bounds the laps
and not the time. The second bounds both.
-/
import Rulebook.Goals

namespace Racing
open Rulebook

structure Race where
  /-- Laps the leader has completed. -/
  laps : Nat
  /-- Seconds of racing so far. -/
  time : Nat
  deriving DecidableEq, Repr

/-- A race over a set distance of `n` laps. The input is the time of the leader's next lap. -/
def distance (n : Nat) : Rules Race Nat Race where
  yields r t r' := r.laps < n ∧ r' = ⟨r.laps + 1, r.time + t⟩
  ok r := r.laps ≤ n

theorem distance_terminating (n : Nat) : Terminating (distance n) := by
  refine ⟨fun r => n - r.laps, ?_⟩
  intro r t r' _ h
  obtain ⟨hl, rfl⟩ := h
  show n - (r.laps + 1) < n - r.laps
  omega

theorem distance_safe (n : Nat) : Safe (distance n) := by
  intro r t r' _ h
  obtain ⟨hl, rfl⟩ := h
  show r.laps + 1 ≤ n
  omega

/-- A distance alone does not bound the time. A lap may take as long as it takes. -/
theorem a_lap_may_take_any_time (n T : Nat) (h : 0 < n) :
    (distance n).yields ⟨0, 0⟩ (T + 1) ⟨1, 0 + (T + 1)⟩ := ⟨h, rfl⟩

/-- A race over `n` laps with a limit of `limit` seconds. The leader starts another lap while
laps and time remain. No lap takes more than `slowest` seconds. -/
def timed (n limit slowest : Nat) : Rules Race Nat Race where
  yields r t r' := r.laps < n ∧ r.time < limit ∧ 0 < t ∧ t ≤ slowest ∧ r' = ⟨r.laps + 1, r.time + t⟩
  ok r := r.time < limit + slowest

/-- The clock ends the race whatever the number of laps. -/
theorem timed_terminating (n limit slowest : Nat) : Terminating (timed n limit slowest) := by
  refine ⟨fun r => limit - r.time, ?_⟩
  intro r t r' _ h
  obtain ⟨_, ht, hp, _, rfl⟩ := h
  show limit - (r.time + t) < limit - r.time
  omega

/-- The race time stays below the limit plus one lap. -/
theorem timed_safe (n limit slowest : Nat) : Safe (timed n limit slowest) := by
  intro r t r' _ h
  obtain ⟨_, ht, _, hs, rfl⟩ := h
  show r.time + t < limit + slowest
  omega

end Racing
