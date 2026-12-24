/-!
# NFL rules: a first formal model

Source: 2026 Official Playing Rules of the National Football League.
No dependencies (no Mathlib). Every rule cited below was read from the 2026 text.

What is modeled:
* Rule 11 (scoring): point values and the try, with a full description of which scores are possible.
* Rule 3-8-3 and Rule 7-3 (series of downs): what follows a scrimmage play the offense keeps.
* Rule 14-2-1 (half the distance) and the 5-yard fouls before the snap (Rules 7-4-2 to 7-4-5, 4-6).

What is not modeled: the clock, kicks, turnovers, live-ball fouls, overtime, and every judgment call.
Judgment calls enter as inputs (who scored, how many yards were gained, who fouled).

Distances are whole yards. The rulebook measures exactly, so "half the distance" is rounded down here.
-/

namespace NFL

/-! ## Rule 11: scoring -/

/-- Result of a try (Rule 11-3-2). `A` scored the touchdown, `B` is its opponent. -/
inductive TryResult where
  | noPoints      -- failed, or not attempted
  | kick          -- (a) field goal by A: 1 point
  | two           -- (b) touchdown by A: 2 points
  | safetyOnB     -- (c) would-be safety against B: 1 point to A
  | defTouchdown  -- (b) touchdown by B: 2 points to B
  | safetyOnA     -- (c) would-be safety against A: 1 point to B
  deriving Repr, DecidableEq

/-- Points from a try: (to A, to B). -/
def TryResult.points : TryResult → Nat × Nat
  | .noPoints => (0, 0)
  | .kick => (1, 0)
  | .two => (2, 0)
  | .safetyOnB => (1, 0)
  | .defTouchdown => (0, 2)
  | .safetyOnA => (0, 1)

/-- One score by a team (Rule 11-1-2). A touchdown carries the result of its try. -/
inductive Score where
  | fieldGoal
  | safety
  | touchdown (t : TryResult)
  deriving Repr, DecidableEq

/-- Points from one score: (to the scoring team, to its opponent). -/
def Score.points : Score → Nat × Nat
  | .fieldGoal => (3, 0)
  | .safety => (2, 0)
  | .touchdown t => (6 + t.points.1, t.points.2)

/-- `Reachable a b`: some sequence of scores leaves the home team on `a` and the away team on `b`. -/
inductive Reachable : Nat → Nat → Prop where
  | start : Reachable 0 0
  | home {a b : Nat} (s : Score) : Reachable a b → Reachable (a + s.points.1) (b + s.points.2)
  | away {a b : Nat} (s : Score) : Reachable a b → Reachable (a + s.points.2) (b + s.points.1)

/-- The closed-form answer: nobody has exactly 1 point, unless the other side has 6, or 8 or more. -/
def Possible (a b : Nat) : Prop :=
  (a ≠ 1 ∧ b ≠ 1) ∨ (a = 1 ∧ (b = 6 ∨ 8 ≤ b)) ∨ (b = 1 ∧ (a = 6 ∨ 8 ≤ a))

instance (a b : Nat) : Decidable (Possible a b) := by unfold Possible; infer_instance

theorem possible_of_reachable {a b : Nat} (h : Reachable a b) : Possible a b := by
  induction h with
  | start => unfold Possible; omega
  | home s _ ih =>
    unfold Possible at *
    rcases s with _ | _ | t
    · simp only [Score.points]; omega
    · simp only [Score.points]; omega
    · cases t <;> simp only [Score.points, TryResult.points] <;> omega
  | away s _ ih =>
    unfold Possible at *
    rcases s with _ | _ | t
    · simp only [Score.points]; omega
    · simp only [Score.points]; omega
    · cases t <;> simp only [Score.points, TryResult.points] <;> omega

theorem Reachable.cast {a b a' b' : Nat} (h : Reachable a b) (ha : a = a') (hb : b = b') :
    Reachable a' b' := ha ▸ hb ▸ h

/-- The home team can add any amount except exactly 1 (safeties and field goals suffice). -/
theorem Reachable.addHome {a b : Nat} (h : Reachable a b) : ∀ m, m ≠ 1 → Reachable (a + m) b
  | 0, _ => h
  | 1, hm => absurd rfl hm
  | 2, _ => Reachable.home .safety h
  | 3, _ => Reachable.home .fieldGoal h
  | m + 4, _ =>
    (Reachable.home .safety (Reachable.addHome h (m + 2) (by omega))).cast (by simp only [Score.points]; omega) rfl

theorem Reachable.addAway {a b : Nat} (h : Reachable a b) : ∀ m, m ≠ 1 → Reachable a (b + m)
  | 0, _ => h
  | 1, hm => absurd rfl hm
  | 2, _ => Reachable.away .safety h
  | 3, _ => Reachable.away .fieldGoal h
  | m + 4, _ =>
    (Reachable.away .safety (Reachable.addAway h (m + 2) (by omega))).cast rfl (by simp only [Score.points]; omega)

theorem reachable_of_possible {a b : Nat} (h : Possible a b) : Reachable a b := by
  rcases h with ⟨ha, hb⟩ | ⟨ha, hb⟩ | ⟨hb, ha⟩
  · exact ((Reachable.start.addHome a ha).addAway b hb).cast (by omega) (by omega)
  · -- the away team scores a touchdown, and the home team gets the one-point safety on the try
    have h0 : Reachable 1 6 := Reachable.away (.touchdown .safetyOnA) Reachable.start
    exact (h0.addAway (b - 6) (by omega)).cast (by omega) (by omega)
  · have h0 : Reachable 6 1 := Reachable.home (.touchdown .safetyOnA) Reachable.start
    exact (h0.addHome (a - 6) (by omega)).cast (by omega) (by omega)

/-- **Every possible score.** A pair of totals can occur exactly when it satisfies `Possible`. -/
theorem reachable_iff (a b : Nat) : Reachable a b ↔ Possible a b :=
  ⟨possible_of_reachable, reachable_of_possible⟩

/-- **The one-point theorem.** A team can hold exactly 1 point only against 6, or 8 or more. -/
theorem one_point (n : Nat) : Reachable 1 n ↔ n = 6 ∨ 8 ≤ n := by
  rw [reachable_iff]; unfold Possible; omega

example : Reachable 1 6 := by rw [reachable_iff]; decide
example : ¬ Reachable 1 7 := by rw [reachable_iff]; decide
example : ¬ Reachable 1 0 := by rw [reachable_iff]; decide
example : ¬ Reachable 1 1 := by rw [reachable_iff]; decide

/-! ## Rules 3-8-3 and 7-3: the series of downs -/

/-- A scrimmage situation for the team in possession. -/
structure Situation where
  down : Nat      -- 1 to 4
  toGo : Int      -- yards to the line to gain
  toGoal : Int    -- yards to the opponent's goal line
  deriving Repr, DecidableEq

/-- A situation makes sense: downs 1 to 4, the line to gain ahead of the ball and not past the goal line,
the ball strictly between the goal lines. -/
def Situation.WF (s : Situation) : Prop :=
  1 ≤ s.down ∧ s.down ≤ 4 ∧ 1 ≤ s.toGo ∧ s.toGo ≤ s.toGoal ∧ s.toGoal ≤ 99

/-- First down (Rule 3-8-3): the line to gain is 10 yards ahead, or the goal line if that is closer. -/
def firstDown (toGoal : Int) : Situation := ⟨1, min 10 toGoal, toGoal⟩

inductive Outcome where
  | next (s : Situation)          -- same team, next situation
  | newSeriesOpp (s : Situation)  -- Rule 7-3-2(a): fourth down failed, opponent's first down
  | touchdown                     -- ball dead on or behind the opponent's goal line
  | safety                        -- ball dead on or behind the offense's own goal line
  deriving Repr, DecidableEq

/-- A scrimmage play that ends with the offense still in possession, `gain` yards downfield
(negative for a loss). Rule 7-3-1(a) gives the new series; Rule 7-3-2(a) the failure on fourth down. -/
def afterPlay (s : Situation) (gain : Int) : Outcome :=
  let g := s.toGoal - gain
  if g ≤ 0 then .touchdown
  else if 100 ≤ g then .safety
  else if s.toGo ≤ gain then .next (firstDown g)
  else if 4 ≤ s.down then .newSeriesOpp (firstDown (100 - g))
  else .next ⟨s.down + 1, s.toGo - gain, g⟩

/-- Whatever the gain or loss, a sensible situation leads to a sensible situation (or a score). -/
theorem afterPlay_wf (s : Situation) (gain : Int) (h : s.WF) :
    match afterPlay s gain with
    | .next s' => s'.WF
    | .newSeriesOpp s' => s'.WF
    | _ => True := by
  unfold Situation.WF at h
  unfold afterPlay
  simp only
  by_cases h1 : s.toGoal - gain ≤ 0
  · simp only [h1, ↓reduceIte]
  · by_cases h2 : 100 ≤ s.toGoal - gain
    · simp only [h1, h2, ↓reduceIte]
    · by_cases h3 : s.toGo ≤ gain
      · simp only [h1, h2, h3, ↓reduceIte, Situation.WF, firstDown]; omega
      · by_cases h4 : 4 ≤ s.down
        · simp only [h1, h2, h3, h4, ↓reduceIte, Situation.WF, firstDown]; omega
        · simp only [h1, h2, h3, h4, ↓reduceIte, Situation.WF]; omega

/-! ## Rule 14-2-1 and fouls before the snap -/

/-- Rule 14-2-1: the distance walked off is never more than half the distance from the spot of
enforcement to the offender's goal line. -/
def penaltyDistance (yards toOffenderGoal : Int) : Int := min yards (toOffenderGoal / 2)

/-- A 5-yard foul before the snap (false start 7-4-2, encroachment 7-4-3, neutral zone infraction 7-4-4,
offside 7-4-5, delay of game 4-6): enforced from the line of scrimmage and the down is replayed.
A foul by the defense that carries the ball to the line to gain gives a first down (Rule 7-3-1(b)). -/
def afterPresnapFoul (s : Situation) (yards : Int) (byOffense : Bool) : Situation :=
  if byOffense then
    let d := penaltyDistance yards (100 - s.toGoal)
    { s with toGo := s.toGo + d, toGoal := s.toGoal + d }
  else
    let d := penaltyDistance yards s.toGoal
    if s.toGo ≤ d then firstDown (s.toGoal - d)
    else { s with toGo := s.toGo - d, toGoal := s.toGoal - d }

theorem penaltyDistance_le (yards g : Int) :
    penaltyDistance yards g ≤ yards ∧ 2 * penaltyDistance yards g ≤ g := by
  unfold penaltyDistance; omega

/-- **No penalty reaches a goal line.** After any pre-snap foul, by either team and of any size,
the ball is still strictly between the goal lines and the situation still makes sense. -/
theorem afterPresnapFoul_wf (s : Situation) (yards : Int) (byOffense : Bool) (h : s.WF) (hy : 0 ≤ yards) :
    (afterPresnapFoul s yards byOffense).WF := by
  unfold Situation.WF at h
  unfold afterPresnapFoul penaltyDistance
  cases byOffense
  · simp only [Bool.false_eq_true, ↓reduceIte]
    split
    · simp only [Situation.WF, firstDown]; omega
    · simp only [Situation.WF]; omega
  · simp only [↓reduceIte, Situation.WF]; omega

/-- The spot after a pre-snap foul, in closed form. -/
theorem afterPresnapFoul_toGoal (s : Situation) (yards : Int) (byOffense : Bool) :
    (afterPresnapFoul s yards byOffense).toGoal =
      if byOffense then s.toGoal + penaltyDistance yards (100 - s.toGoal)
      else s.toGoal - penaltyDistance yards s.toGoal := by
  unfold afterPresnapFoul
  cases byOffense
  · simp only [Bool.false_eq_true, ↓reduceIte]
    split <;> rfl
  · simp only [↓reduceIte]

/-- **A one-yard error in the spot stays at most a one-yard error.** Move the starting spot by some
number of yards and the spot after the foul moves the same way, by no more. This is why a record kept
in whole yards can differ from the model by one yard and no more. -/
theorem presnap_spot_stable (s₁ s₂ : Situation) (yards : Int) (byOffense : Bool)
    (h : s₁.toGoal ≤ s₂.toGoal) :
    (afterPresnapFoul s₁ yards byOffense).toGoal ≤ (afterPresnapFoul s₂ yards byOffense).toGoal ∧
    (afterPresnapFoul s₂ yards byOffense).toGoal - (afterPresnapFoul s₁ yards byOffense).toGoal
      ≤ s₂.toGoal - s₁.toGoal := by
  rw [afterPresnapFoul_toGoal, afterPresnapFoul_toGoal]
  unfold penaltyDistance
  cases byOffense
  · simp only [Bool.false_eq_true, ↓reduceIte]; omega
  · simp only [↓reduceIte]; omega

/-- Inside the 10 the full 5 yards is never walked off: at the offense's own 4, a false start costs 2. -/
example : afterPresnapFoul ⟨1, 10, 96⟩ 5 true = ⟨1, 12, 98⟩ := by decide
/-- Offside on fourth and 3 gives a first down. -/
example : afterPresnapFoul ⟨4, 3, 40⟩ 5 false = ⟨1, 10, 35⟩ := by decide

end NFL
