/-
Baseball. Official Baseball Rules, Rule 9.03(c), proving a box score, with the definition
of runners left on base in Rule 9.02(g) and the uncounted run of Rule 5.08(a).

The model follows one team at bat through a game. Every batter and every runner ends each
play out, on a base or home. The theorem is the scorer's check. A team's plate appearances
equal its runs, its runners left on base and the putouts made against it.

Since 2020 a runner is placed on second base to open each extra half-inning. He never
batted, so the check as written comes out short by one for every such runner.
-/

import Rulebook.Goals

namespace Baseball
open Rulebook

/-- Where a batter or a runner ends a play. -/
inductive Fate where
  | out
  | base (n : Nat)
  | home
  deriving DecidableEq

def outsIn : List Fate → Nat
  | [] => 0
  | .out :: fs => outsIn fs + 1
  | .base _ :: fs => outsIn fs
  | .home :: fs => outsIn fs

def homeIn : List Fate → Nat
  | [] => 0
  | .out :: fs => homeIn fs
  | .base _ :: fs => homeIn fs
  | .home :: fs => homeIn fs + 1

def basesIn : List Fate → List Nat
  | [] => []
  | .out :: fs => basesIn fs
  | .base n :: fs => n :: basesIn fs
  | .home :: fs => basesIn fs

/-- Nobody vanishes on a play. -/
theorem everyone_somewhere (fs : List Fate) :
    outsIn fs + homeIn fs + (basesIn fs).length = fs.length := by
  induction fs with
  | nil => rfl
  | cons f fs ih =>
    cases f <;> simp only [outsIn, homeIn, basesIn, List.length_cons] <;> omega

/-- One team's side of the scorebook. -/
structure Team where
  /-- Bases now held by runners. -/
  on : List Nat
  /-- Outs in the current half-inning. -/
  outs : Nat
  runs : Nat
  /-- Batters who have completed a turn at bat. -/
  pa : Nat
  /-- Runners left on base in completed half-innings. -/
  lob : Nat
  /-- Outs made in the whole game, which are the other side's putouts. -/
  po : Nat
  /-- Runners placed on base without batting, the automatic runner of extra innings. -/
  placed : Nat

structure Play where
  /-- A batter completes a turn at bat on this play. A steal or a pickoff has none. -/
  batter : Bool
  /-- One fate for each runner on base, then one for the batter if there is one. -/
  fates : List Fate
  /-- Runs on this play count. False when the third out is a force out, when the
  batter-runner is out before first base, or when a preceding runner is out for missing a
  base (Rule 5.08(a)). -/
  counts : Bool

def Play.fits (t : Team) (p : Play) : Prop :=
  p.fates.length = t.on.length + (if p.batter then 1 else 0)

/-- The book after a play. On the third out the half-inning closes, and everyone who
neither scored nor was put out is left on base (Rule 9.02(g)). -/
def step (t : Team) (p : Play) : Team :=
  if 3 ≤ t.outs + outsIn p.fates then
    { on := []
      outs := 0
      runs := t.runs + (if p.counts then homeIn p.fates else 0)
      pa := t.pa + (if p.batter then 1 else 0)
      lob := t.lob + (basesIn p.fates).length + (if p.counts then 0 else homeIn p.fates)
      po := t.po + outsIn p.fates
      placed := t.placed }
  else
    { on := basesIn p.fates
      outs := t.outs + outsIn p.fates
      runs := t.runs + homeIn p.fates
      pa := t.pa + (if p.batter then 1 else 0)
      lob := t.lob
      po := t.po + outsIn p.fates
      placed := t.placed }

/-- The game ends with a half-inning still open, as on a winning run in the last inning. -/
def finish (t : Team) : Team := { t with on := [], lob := t.lob + t.on.length }

/-- An extra half-inning opens with a runner on second base who did not bat. -/
def place (t : Team) : Team := { t with on := 2 :: t.on, placed := t.placed + 1 }

def Balanced (t : Team) : Prop := t.pa + t.placed = t.runs + t.lob + t.po + t.on.length

theorem step_balanced (t : Team) (p : Play) (hf : p.fits t) (hb : Balanced t) :
    Balanced (step t p) := by
  have e := everyone_somewhere p.fates
  unfold Play.fits at hf
  unfold Balanced at hb ⊢
  unfold step
  by_cases h3 : 3 ≤ t.outs + outsIn p.fates
  · rw [ite_eq_left h3]
    cases hbat : p.batter <;> cases hc : p.counts <;> simp [hbat] at hf ⊢ <;> omega
  · rw [ite_eq_right h3]
    cases hbat : p.batter <;> simp [hbat] at hf ⊢ <;> omega

theorem place_balanced (t : Team) (hb : Balanced t) : Balanced (place t) := by
  unfold Balanced at hb ⊢
  simp only [place, List.length_cons]
  omega

def opening : Team := ⟨[], 0, 0, 0, 0, 0, 0⟩

/-- The books a team can reach by plays that account for everyone on the bases. -/
inductive Reaches : Team → Prop
  | start : Reaches opening
  | play (t : Team) (p : Play) : Reaches t → p.fits t → Reaches (step t p)
  | place (t : Team) : Reaches t → Reaches (place t)

theorem reaches_balanced {t : Team} (h : Reaches t) : Balanced t := by
  induction h with
  | start => rfl
  | play t p _ hf ih => exact step_balanced t p hf ih
  | place t _ ih => exact place_balanced t ih

/-- Rule 9.03(c), with placed runners counted. When the game is over, plate appearances
and placed runners equal runs plus runners left on base plus the other side's putouts. -/
theorem box_score_proves {t : Team} (h : Reaches t) :
    (finish t).pa + (finish t).placed = (finish t).runs + (finish t).lob + (finish t).po := by
  have hb := reaches_balanced h
  unfold Balanced at hb
  simp only [finish]
  omega

/-- The rule as written holds exactly when no runner was placed. -/
theorem written_rule_iff {t : Team} (h : Reaches t) :
    (finish t).pa = (finish t).runs + (finish t).lob + (finish t).po ↔ t.placed = 0 := by
  have hb := box_score_proves h
  simp only [finish] at hb ⊢
  omega

/-- The check on the totals a box score prints. Plate appearances are at bats, walks, hit
batters, sacrifice bunts, sacrifice flies and awards of first base for interference. -/
def proves (placed ab bb hbp sh sf ci runs lob putouts : Nat) : Bool :=
  ab + bb + hbp + sh + sf + ci + placed == runs + lob + putouts

/-! ## Extra innings (Rule 7.01(b)) -/

/-- Innings completed and the two scores. -/
structure Line where
  innings : Nat
  visitor : Nat
  home : Nat

/-- Another inning is played while fewer than nine are complete or the score is level. -/
def extraInnings : Rules Line (Nat × Nat) Line where
  yields g r g' :=
    (g.innings < 9 ∨ g.visitor = g.home) ∧ g' = ⟨g.innings + 1, g.visitor + r.1, g.home + r.2⟩
  ok _ := True

/-- Extra innings need not end. Scoreless innings keep the game level for ever. -/
theorem extra_innings_not_terminating : ¬ Terminating extraInnings := by
  intro ⟨clock, h⟩
  have key : ∀ n, clock ⟨9 + n, 0, 0⟩ + n ≤ clock ⟨9, 0, 0⟩ := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ n ih =>
      have step := h ⟨9 + n, 0, 0⟩ (0, 0) ⟨9 + (n + 1), 0, 0⟩ trivial ⟨Or.inr rfl, rfl⟩
      omega
  have := key (clock ⟨9, 0, 0⟩ + 1)
  omega

end Baseball
