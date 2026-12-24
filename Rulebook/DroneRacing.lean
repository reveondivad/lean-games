/-
Drone racing under the FAI rules for class F9U. Several drones fly a closed circuit together.
A race is three laps, and the first to finish them is placed first.
-/
import Rulebook.Goals
import Rulebook.Racing

namespace DroneRacing
open Rulebook

/-- A heat of three laps. -/
def heat : Rules Racing.Race Nat Racing.Race := Racing.distance 3

theorem heat_terminating : Terminating heat := Racing.distance_terminating 3

/-- No heat runs past three laps for the leader. -/
theorem heat_safe : Safe heat := Racing.distance_safe 3

/-- The rule as modeled sets no time for a heat. One lap may take any number of seconds. -/
theorem no_time_bound (T : Nat) : heat.yields ⟨0, 0⟩ (T + 1) ⟨1, 0 + (T + 1)⟩ :=
  Racing.a_lap_may_take_any_time 3 T (by decide)

/-- **Two codes for one kind of contest.** A Grand Prix of `n` laps is over within two hours
and one lap. A drone heat is over within three laps. Each rule bounds what the other leaves
open. -/
theorem two_ways_to_end (n slowest : Nat) :
    Terminating heat ∧ Terminating (Racing.timed n 7200 slowest) ∧
    Safe (Racing.timed n 7200 slowest) :=
  ⟨heat_terminating, Racing.timed_terminating n 7200 slowest, Racing.timed_safe n 7200 slowest⟩

end DroneRacing
