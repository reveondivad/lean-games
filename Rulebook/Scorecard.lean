/-
The ten point must system, shared by boxing and mixed martial arts. Three judges score each
round. The winner of a round gets 10 points and the loser 9, 8 or 7. Each judge's card names a
winner or is level, and the three cards give the decision.
-/
namespace Scorecard

inductive Side where
  | red | blue
  deriving DecidableEq, Repr

/-- One judge's score of one round. `r109` is 10 to 9 for red. -/
inductive Round where
  | r109 | r108 | r107 | b109 | b108 | b107 | even
  deriving DecidableEq, Repr

/-- Points for red and for blue. -/
def points : Round → Nat × Nat
  | .r109 => (10, 9)
  | .r108 => (10, 8)
  | .r107 => (10, 7)
  | .b109 => (9, 10)
  | .b108 => (8, 10)
  | .b107 => (7, 10)
  | .even => (10, 10)

/-- A judge's card: the totals over the rounds. -/
def card (rs : List Round) : Nat × Nat :=
  rs.foldl (fun t r => (t.1 + (points r).1, t.2 + (points r).2)) (0, 0)

inductive Verdict where
  | red | blue | level
  deriving DecidableEq, Repr

def verdict (c : Nat × Nat) : Verdict :=
  if c.2 < c.1 then .red else if c.1 < c.2 then .blue else .level

inductive Decision where
  /-- All three cards for one side. -/
  | unanimous (w : Side)
  /-- Two cards for one side and one for the other. -/
  | split (w : Side)
  /-- Two cards for one side and one level. -/
  | majority (w : Side)
  | draw
  deriving DecidableEq, Repr

def count (v : Verdict) (a b c : Verdict) : Nat :=
  (if a = v then 1 else 0) + (if b = v then 1 else 0) + (if c = v then 1 else 0)

def decision (a b c : Verdict) : Decision :=
  let r := count .red a b c
  let b' := count .blue a b c
  if r = 3 then .unanimous .red
  else if b' = 3 then .unanimous .blue
  else if r = 2 ∧ b' = 1 then .split .red
  else if b' = 2 ∧ r = 1 then .split .blue
  else if r = 2 then .majority .red
  else if b' = 2 then .majority .blue
  else .draw

inductive DrawKind where
  | unanimous | majority | split
  deriving DecidableEq, Repr

/-- The name of a draw: three level cards, two level cards, or one card each way. -/
def drawKind (a b c : Verdict) : DrawKind :=
  if count .level a b c = 3 then .unanimous else if count .level a b c = 2 then .majority else .split

def swapV : Verdict → Verdict
  | .red => .blue
  | .blue => .red
  | .level => .level

def swapS : Side → Side
  | .red => .blue
  | .blue => .red

def swapD : Decision → Decision
  | .unanimous w => .unanimous (swapS w)
  | .split w => .split (swapS w)
  | .majority w => .majority (swapS w)
  | .draw => .draw

/-- **Fair to the corners.** Swapping red and blue on every card swaps the decision. -/
theorem decision_symmetric (a b c : Verdict) :
    decision (swapV a) (swapV b) (swapV c) = swapD (decision a b c) := by
  cases a <;> cases b <;> cases c <;> rfl

/-- **Fair to the judges.** The order of the three cards does not matter. -/
theorem decision_ignores_order (a b c : Verdict) :
    decision a b c = decision b a c ∧ decision a b c = decision a c b := by
  cases a <;> cases b <;> cases c <;> exact ⟨rfl, rfl⟩

/-- Over three rounds a card gives each side between 21 and 30 points. -/
theorem card_range (x y z : Round) :
    21 ≤ (card [x, y, z]).1 ∧ (card [x, y, z]).1 ≤ 30 ∧
    21 ≤ (card [x, y, z]).2 ∧ (card [x, y, z]).2 ≤ 30 := by
  cases x <;> cases y <;> cases z <;> decide

/-- **Two rounds of three need not win a card.** Red takes two rounds 10 to 9, blue takes one
10 to 8, and the card is level at 28. -/
theorem two_rounds_need_not_win : verdict (card [.r109, .r109, .b108]) = .level := by decide

/-- How many of a judge's rounds went to red. -/
def redRounds (rs : List Round) : Nat :=
  (rs.filter fun r => (points r).2 < (points r).1).length

/-- **More rounds, lost fight.** Red wins five of the nine rounds scored by the three judges
and loses a split decision. -/
theorem more_rounds_can_lose :
    redRounds [.r109, .r109, .r109] + redRounds [.r109, .b109, .b109] +
      redRounds [.r109, .b109, .b109] = 5 ∧
    decision (verdict (card [.r109, .r109, .r109])) (verdict (card [.r109, .b109, .b109]))
      (verdict (card [.r109, .b109, .b109])) = .split .blue := by
  decide

end Scorecard
