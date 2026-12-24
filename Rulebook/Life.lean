/-
Conway's Game of Life. The whole rulebook is one line: a cell is alive in the next generation
if it has three live neighbours, or if it is alive and has two. The board here is a torus of
`n` by `n` cells, so the patterns are finite and the kernel can run them.
-/
import Rulebook.Goals

namespace Life
open Rulebook

/-- **The rulebook.** `alive` is the cell now and `k` the number of its live neighbours. -/
def rule (alive : Bool) (k : Nat) : Bool := k == 3 || (alive && k == 2)

/-- The rule as a table of the nine neighbour counts. -/
theorem rule_table :
    ((List.range 9).all fun k =>
      rule true k == (k == 2 || k == 3) && rule false k == (k == 3)) = true := by decide

def cell (n : Nat) (g : List Bool) (x y : Nat) : Bool := g.getD ((y % n) * n + x % n) false

def neighbours (n : Nat) (g : List Bool) (x y : Nat) : Nat :=
  ([(n - 1, n - 1), (0, n - 1), (1, n - 1), (n - 1, 0), (1, 0), (n - 1, 1), (0, 1), (1, 1)].filter
    fun d => cell n g (x + d.1) (y + d.2)).length

/-- One generation. -/
def step (n : Nat) (g : List Bool) : List Bool :=
  (List.range (n * n)).map fun i => rule (g.getD i false) (neighbours n g (i % n) (i / n))

def run (n : Nat) : Nat → List Bool → List Bool
  | 0, g => g
  | k + 1, g => run n k (step n g)

/-- A board from a list of live cells. -/
def board (n : Nat) (cells : List (Nat × Nat)) : List Bool :=
  (List.range (n * n)).map fun i => cells.contains (i % n, i / n)

def block : List (Nat × Nat) := [(2, 2), (3, 2), (2, 3), (3, 3)]
def blinker : List (Nat × Nat) := [(1, 2), (2, 2), (3, 2)]
def blinkerUp : List (Nat × Nat) := [(2, 1), (2, 2), (2, 3)]
def glider : List (Nat × Nat) := [(1, 0), (2, 1), (0, 2), (1, 2), (2, 2)]

/-- The block is a still life. -/
theorem block_is_still : step 6 (board 6 block) = board 6 block := by decide +kernel

/-- The blinker has period two. -/
theorem blinker_period_two :
    step 5 (board 5 blinker) = board 5 blinkerUp ∧ step 5 (board 5 blinkerUp) = board 5 blinker := by
  decide +kernel

/-- **The glider travels.** After four generations it is the same shape one cell down and
one cell across. -/
theorem glider_moves :
    run 8 4 (board 8 glider) = board 8 (glider.map fun c => (c.1 + 1, c.2 + 1)) := by
  decide +kernel

/-- On a torus of eight by eight the glider is back where it started after 32 generations. -/
theorem glider_returns : run 8 32 (board 8 glider) = board 8 glider := by decide +kernel

/-- Life on a torus as a rulebook of play. -/
def life (n : Nat) : Rules (List Bool) Unit (List Bool) where
  yields g _ g' := g' = step n g
  ok _ := True

/-- **Life need not end.** The blinker alone rules out any count that falls with every
generation. -/
theorem life_not_terminating : ¬ Terminating (life 5) := by
  intro ⟨clock, h⟩
  have a := h (board 5 blinker) () (board 5 blinkerUp) trivial blinker_period_two.1.symm
  have b := h (board 5 blinkerUp) () (board 5 blinker) trivial blinker_period_two.2.symm
  omega

end Life
