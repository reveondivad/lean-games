/-
Poker. The ranking of five-card hands, the best five of seven cards as in Texas hold'em,
and the division of the pot into a main pot and side pots when players are all in for
different amounts.

A card is a rank from 2 to 14, with 14 the ace, and a suit from 0 to 3.
-/

namespace Poker

abbrev Card := Nat × Nat

def insertDesc (x : Nat × Nat) : List (Nat × Nat) → List (Nat × Nat)
  | [] => [x]
  | y :: ys => if y.1 < x.1 ∨ (y.1 = x.1 ∧ y.2 < x.2) then x :: y :: ys else y :: insertDesc x ys

def sortDesc (xs : List (Nat × Nat)) : List (Nat × Nat) := xs.foldr insertDesc []

/-- Each rank in the hand with how often it occurs, most frequent first, then highest first. -/
def groups (ranks : List Nat) : List (Nat × Nat) :=
  sortDesc ((ranks.eraseDups).map fun r => (ranks.count r, r))

/-- The value of a five-card hand. A greater list in dictionary order is a better hand.
The first entry is the category, from 0 for high card to 8 for a straight flush. -/
def value (hand : List Card) : List Nat :=
  let ranks := hand.map (·.1)
  let g := groups ranks
  let shape := g.map (·.1)
  let order := g.map (·.2)
  let flush := hand.all fun c => c.2 == (hand.headD (0, 0)).2
  let top := order.headD 0
  let low := order.getLastD 0
  let wheel := order == [14, 5, 4, 3, 2]
  let straight := shape == [1, 1, 1, 1, 1] && (top == low + 4 || wheel)
  let high := if wheel then [5] else [top]
  if straight && flush then 8 :: high
  else if shape == [4, 1] then 7 :: order
  else if shape == [3, 2] then 6 :: order
  else if flush then 5 :: order
  else if straight then 4 :: high
  else if shape == [3, 1, 1] then 3 :: order
  else if shape == [2, 2, 1] then 2 :: order
  else if shape == [2, 1, 1, 1] then 1 :: order
  else 0 :: order

def lexLt : List Nat → List Nat → Bool
  | [], [] => false
  | [], _ :: _ => true
  | _ :: _, [] => false
  | x :: xs, y :: ys => x < y || (x == y && lexLt xs ys)

/-- Every way to choose `k` cards. -/
def choose : Nat → List Card → List (List Card)
  | 0, _ => [[]]
  | _ + 1, [] => []
  | k + 1, c :: cs => (choose k cs).map (c :: ·) ++ choose (k + 1) cs

/-- The best five-card value among the cards a player can use. -/
def best (cards : List Card) : List Nat :=
  (choose 5 cards).foldl (fun acc h => if lexLt acc (value h) then value h else acc) []

/-! ## Side pots -/

def sumList : List Nat → Nat
  | [] => 0
  | x :: xs => x + sumList xs

/-- The chips between two levels of contribution. -/
def layer (contrib : List Nat) (lo hi : Nat) : Nat :=
  sumList (contrib.map fun c => min c hi - min c lo)

/-- Share `pot` among the winners, seats in order. Odd chips go one each to the earliest seats. -/
def share (pot : Nat) (winner : List Bool) : List Nat :=
  let n := (winner.filter id).length
  (winner.foldl (fun (acc : List Nat × Nat) w =>
    if w then (acc.1 ++ [pot / n + (if acc.2 < pot % n then 1 else 0)], acc.2 + 1)
    else (acc.1 ++ [0], acc.2)) ([], 0)).1

def addLists : List Nat → List Nat → List Nat
  | x :: xs, y :: ys => (x + y) :: addLists xs ys
  | xs, [] => xs
  | [], ys => ys

/-- What each seat collects. `live` marks the players who have not folded and `vals` holds
their hand values. Each layer of the pot goes to the best live hand among those who paid
into it. A layer that no live player paid into goes back to those who paid it. -/
def payouts (contrib : List Nat) (live : List Bool) (vals : List (List Nat)) : List Nat :=
  let levels := (sortDesc ((contrib.eraseDups.filter (0 < ·)).map fun c => (c, 0))).reverse.map (·.1)
  (levels.foldl (fun (acc : List Nat × Nat) hi =>
    let seats := List.range contrib.length
    let inLayer := seats.map fun i => decide (hi ≤ contrib.getD i 0)
    let eligible := seats.map fun i => inLayer.getD i false && live.getD i false
    let top := seats.foldl (fun b i =>
      if eligible.getD i false && lexLt b (vals.getD i []) then vals.getD i [] else b) []
    let winner := seats.map fun i => eligible.getD i false && vals.getD i [] == top
    let who := if eligible.any id then winner else inLayer
    (addLists acc.1 (share (layer contrib acc.2 hi) who), hi)) (contrib.map fun _ => 0, 0)).1

/-- Antes are dead money. They do not count toward the amount a player must call. They join the
main pot, which every live player contests. -/
def payoutsWithAntes (antes contrib : List Nat) (live : List Bool) (vals : List (List Nat)) :
    List Nat :=
  let seats := List.range contrib.length
  let top := seats.foldl (fun b i =>
    if live.getD i false && lexLt b (vals.getD i []) then vals.getD i [] else b) []
  let winner := seats.map fun i => live.getD i false && vals.getD i [] == top
  addLists (payouts contrib live vals) (share (sumList antes) winner)

/-! ## Checked instances -/

def royal : List Card := [(14, 0), (13, 0), (12, 0), (11, 0), (10, 0)]
def quads : List Card := [(9, 0), (9, 1), (9, 2), (9, 3), (14, 0)]
def boat : List Card := [(9, 0), (9, 1), (9, 2), (4, 3), (4, 0)]
def flush : List Card := [(14, 1), (9, 1), (7, 1), (4, 1), (2, 1)]
def wheel : List Card := [(14, 0), (2, 1), (3, 2), (4, 3), (5, 0)]
def sixHigh : List Card := [(2, 1), (3, 2), (4, 3), (5, 0), (6, 0)]
def trips : List Card := [(9, 0), (9, 1), (9, 2), (4, 3), (2, 0)]
def twoPair : List Card := [(9, 0), (9, 1), (4, 2), (4, 3), (2, 0)]
def pair : List Card := [(9, 0), (9, 1), (5, 2), (4, 3), (2, 0)]
def aceHigh : List Card := [(14, 0), (9, 1), (5, 2), (4, 3), (2, 0)]

/-- One hand of each category, each beating the next. The ace-low straight is the lowest
straight. -/
theorem categories_in_order :
    lexLt (value aceHigh) (value pair) ∧ lexLt (value pair) (value twoPair) ∧
    lexLt (value twoPair) (value trips) ∧ lexLt (value trips) (value wheel) ∧
    lexLt (value wheel) (value sixHigh) ∧ lexLt (value sixHigh) (value flush) ∧
    lexLt (value flush) (value boat) ∧ lexLt (value boat) (value quads) ∧
    lexLt (value quads) (value royal) := by decide +kernel

/-- Seat 0 is all in for 100 with the best hand. Seats 1 and 2 put in 300 each and seat 1
has the better hand. Seat 0 takes the main pot of 300 and seat 1 the side pot of 400. -/
theorem side_pot_example :
    payouts [100, 300, 300] [true, true, true] [value quads, value boat, value pair] =
      [300, 400, 0] := by decide +kernel

/-- An uncalled bet comes back. Seat 1 bets 500, seat 0 has only 200 and wins the hand. -/
theorem uncalled_bet_returns :
    payouts [200, 500] [true, true] [value quads, value pair] = [400, 300] := by decide +kernel

/-- A big blind ante. Seat 1 posts an ante of 225 and is all in for 3,350 more. Seat 2 calls and
wins. The ante goes with the pot and is not returned as an uncalled bet. -/
theorem antes_join_the_main_pot :
    payoutsWithAntes [0, 225, 0] [75, 3350, 3350] [false, true, true]
      [[], value pair, value quads] = [0, 0, 7000] := by decide +kernel

/-- With no antes the two definitions agree on the example above. -/
theorem no_antes_same_payouts :
    payoutsWithAntes [0, 0, 0] [100, 300, 300] [true, true, true]
      [value quads, value boat, value pair] = [300, 400, 0] := by decide +kernel

end Poker
