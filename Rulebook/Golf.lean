/-!
# Golf: a first formal model

Sources: the Rules of Golf (R&A and USGA, 2023 edition, in force until the 2028 edition) for match
play (Rule 3.2) and stroke play (Rules 3.1c, 3.3); PGA TOUR practice for the 36-hole cut ("low 65 and
ties" at full-field events) and for Modified Stableford points at the Barracuda Championship, which used the format from 2012 to 2025.
No dependencies (no Mathlib).

What is modeled:
* Stroke play: hole score names, totals, score to par, Modified Stableford points.
* The cut: "low n and ties", with a proof that the line exists, is unique and admits at least n;
  and the variant that also admits anyone within a set number of strokes of the lead.
* Match play: when a match is decided, and a closed form for every result a match can end on.

What is not modeled: how a stroke or a penalty comes about (Rules 5 to 19), handicaps, concessions,
disqualification, playoffs. Strokes per hole and who won each hole are inputs.
-/

namespace Golf

/-! ## Stroke play (Rules 3.1c and 3.3) -/

/-- Names for a hole score relative to par. Convention, not part of the Rules of Golf. -/
inductive ScoreName where
  | doubleEagle | eagle | birdie | par | bogey | doubleBogey | tripleBogey | other
  deriving Repr, DecidableEq

def scoreName (par strokes : Int) : ScoreName :=
  let d := strokes - par
  if d = -3 then .doubleEagle else if d = -2 then .eagle else if d = -1 then .birdie
  else if d = 0 then .par else if d = 1 then .bogey else if d = 2 then .doubleBogey
  else if d = 3 then .tripleBogey else .other

/-- A hole record makes sense: par is 3, 4 or 5 (every PGA TOUR hole) and at least one stroke was made. -/
def wellFormed (par strokes : Int) : Bool := 3 ≤ par && par ≤ 5 && 1 ≤ strokes

/-- Modified Stableford points as played on the PGA TOUR: double eagle 8, eagle 5, birdie 2, par 0,
bogey -1, double bogey or worse -3. -/
def modifiedStableford : ScoreName → Int
  | .doubleEagle => 8
  | .eagle => 5
  | .birdie => 2
  | .par => 0
  | .bogey => -1
  | _ => -3

/-- Rule 3.1c: the score for a round is the total of the hole scores (strokes made plus penalty
strokes). Rule 3.3a: fewest total strokes over all rounds wins. -/
def total : List Nat → Nat
  | [] => 0
  | s :: rest => s + total rest

/-- Score relative to par for a list of (par, strokes) holes. -/
def toPar : List (Nat × Nat) → Int
  | [] => 0
  | (p, s) :: rest => ((s : Int) - p) + toPar rest

theorem total_append (a b : List Nat) : total (a ++ b) = total a + total b := by
  induction a with
  | nil => simp [total]
  | cons s rest ih => simp [total, ih]; omega

/-- Score to par adds across holes, so it adds across rounds. -/
theorem toPar_append (a b : List (Nat × Nat)) : toPar (a ++ b) = toPar a + toPar b := by
  induction a with
  | nil => simp [toPar]
  | cons h rest ih => obtain ⟨p, s⟩ := h; simp [toPar, ih]; omega

/-- Score to par is total strokes minus total par. -/
theorem toPar_eq (holes : List (Nat × Nat)) :
    toPar holes = (total (holes.map (·.2)) : Int) - total (holes.map (·.1)) := by
  induction holes with
  | nil => simp [toPar, total]
  | cons h rest ih => obtain ⟨p, s⟩ := h; simp [toPar, total, ih]; omega

/-! ## The 36-hole cut: "low n and ties" -/

/-- How many scores are at or below `line`. -/
def countAtOrBelow : List Nat → Nat → Nat
  | [], _ => 0
  | s :: rest, line => (if s ≤ line then 1 else 0) + countAtOrBelow rest line

/-- `line` is the cut line for "low n and ties": at least `n` players are at or below it, and no
lower score has that property. -/
def IsCutLine (n : Nat) (scores : List Nat) (line : Nat) : Prop :=
  n ≤ countAtOrBelow scores line ∧ ∀ l, l < line → countAtOrBelow scores l < n

def maxScore : List Nat → Nat
  | [] => 0
  | s :: rest => max s (maxScore rest)

/-- Search upward from `l` for the first score with at least `n` players at or below it. -/
def cutLineFrom (n : Nat) (scores : List Nat) : Nat → Nat → Nat
  | 0, l => l
  | fuel + 1, l => if n ≤ countAtOrBelow scores l then l else cutLineFrom n scores fuel (l + 1)

def cutLine (n : Nat) (scores : List Nat) : Nat := cutLineFrom n scores (maxScore scores) 0

/-- A player makes the cut when at or below the line. -/
def madeCut (n : Nat) (scores : List Nat) (s : Nat) : Bool := s ≤ cutLine n scores

def minScore : List Nat → Nat
  | [] => 0
  | [s] => s
  | s :: rest => min s (minScore rest)

/-- "Low n and ties, plus anyone within `w` strokes of the lead": the cut at the three player-hosted
Signature Events (n = 50, w = 10). -/
def cutLineWithin (n w : Nat) (scores : List Nat) : Nat := max (cutLine n scores) (minScore scores + w)

/-- The extra clause only ever lets more players through. -/
theorem cutLine_le_cutLineWithin (n w : Nat) (scores : List Nat) :
    cutLine n scores ≤ cutLineWithin n w scores := by
  unfold cutLineWithin; omega

theorem le_maxScore {scores : List Nat} {s : Nat} (h : s ∈ scores) : s ≤ maxScore scores := by
  induction scores with
  | nil => cases h
  | cons a rest ih =>
    simp only [maxScore]
    rcases List.mem_cons.mp h with h | h
    · omega
    · have := ih h; omega

theorem countAtOrBelow_all (scores : List Nat) (line : Nat) (h : ∀ s ∈ scores, s ≤ line) :
    countAtOrBelow scores line = scores.length := by
  induction scores with
  | nil => rfl
  | cons a rest ih =>
    have ha : a ≤ line := h a (List.mem_cons_self ..)
    have hr := ih (fun s hs => h s (List.mem_cons_of_mem _ hs))
    simp only [countAtOrBelow, List.length_cons, ha, ↓reduceIte, hr]; omega

theorem cutLineFrom_spec (n : Nat) (scores : List Nat) :
    ∀ fuel l, (∀ l', l' < l → countAtOrBelow scores l' < n) → n ≤ countAtOrBelow scores (l + fuel) →
      IsCutLine n scores (cutLineFrom n scores fuel l) := by
  intro fuel
  induction fuel with
  | zero => intro l hlow hfuel; simp only [cutLineFrom]; exact ⟨by simpa using hfuel, hlow⟩
  | succ fuel ih =>
    intro l hlow hfuel
    simp only [cutLineFrom]
    split
    · exact ⟨by assumption, hlow⟩
    · apply ih
      · intro l' hl'
        rcases Nat.lt_succ_iff_lt_or_eq.mp hl' with h | h
        · exact hlow l' h
        · subst h; omega
      · have : l + 1 + fuel = l + (fuel + 1) := by omega
        rw [this]; exact hfuel

/-- **The cut line exists.** With at least `n` players in the field, `cutLine` is the cut line. -/
theorem cutLine_spec (n : Nat) (scores : List Nat) (h : n ≤ scores.length) :
    IsCutLine n scores (cutLine n scores) := by
  apply cutLineFrom_spec
  · intro l' hl'; omega
  · rw [Nat.zero_add, countAtOrBelow_all scores _ (fun s hs => le_maxScore hs)]; exact h

/-- **The cut line is unique.** "Low n and ties" never leaves a choice. -/
theorem cutLine_unique (n : Nat) (scores : List Nat) (a b : Nat)
    (ha : IsCutLine n scores a) (hb : IsCutLine n scores b) : a = b := by
  rcases Nat.lt_trichotomy a b with h | h | h
  · have := hb.2 a h; have := ha.1; omega
  · exact h
  · have := ha.2 b h; have := hb.1; omega

/-- **At least n players make the cut.** -/
theorem at_least_n_make_cut (n : Nat) (scores : List Nat) (h : n ≤ scores.length) :
    n ≤ countAtOrBelow scores (cutLine n scores) := (cutLine_spec n scores h).1

/-- **Ties stay together.** Anyone at or below a player who made the cut also made it. -/
theorem madeCut_of_le (n : Nat) (scores : List Nat) (a b : Nat)
    (ha : madeCut n scores a = true) (hb : b ≤ a) : madeCut n scores b = true := by
  simp only [madeCut, decide_eq_true_eq] at *; omega

example : cutLine 2 [70, 68, 71, 70, 69] = 69 := by decide
example : cutLine 3 [70, 68, 71, 70, 69] = 70 := by decide   -- both players on 70 get through

/-! ## Match play (Rule 3.2) -/

/-- Result of a hole from player A's side (Rule 3.2a(1) and (2)). -/
inductive HoleResult where
  | win | loss | tie
  deriving Repr, DecidableEq

structure MatchState where
  played : Nat
  lead : Int      -- holes up for A; negative when B leads
  deriving Repr, DecidableEq

def step (s : MatchState) : HoleResult → MatchState
  | .win => ⟨s.played + 1, s.lead + 1⟩
  | .loss => ⟨s.played + 1, s.lead - 1⟩
  | .tie => ⟨s.played + 1, s.lead⟩

/-- Rule 3.2a(3): a match of `N` holes is won when one side leads by more holes than remain. -/
def Decided (N : Nat) (s : MatchState) : Prop :=
  (N : Int) - s.played < s.lead ∨ (N : Int) - s.played < -s.lead

/-- The states a match can pass through: it starts tied, and another hole is played only while the
match is undecided and holes remain. -/
inductive InPlay (N : Nat) : MatchState → Prop where
  | start : InPlay N ⟨0, 0⟩
  | hole {s : MatchState} (r : HoleResult) :
      InPlay N s → ¬ Decided N s → s.played < N → InPlay N (step s r)

/-- A wins an `N`-hole match on hole `k`, `m` up. Golf writes this "m and (N - k)", or "m up" on the
last hole. -/
def WinsBy (N k m : Nat) : Prop :=
  InPlay N ⟨k, m⟩ ∧ Decided N ⟨k, m⟩ ∧ 0 < m

theorem InPlay.bounds {N : Nat} {s : MatchState} (h : InPlay N s) :
    s.played ≤ N ∧ s.lead ≤ s.played ∧ -s.lead ≤ s.played := by
  induction h with
  | start => simp
  | hole r _ _ hlt ih => cases r <;> simp only [step] <;> omega

theorem InPlay.cast {N : Nat} {s t : MatchState} (h : InPlay N s) (e : s = t) : InPlay N t := e ▸ h

/-- Any number of tied holes keeps the match in play. -/
theorem inPlay_ties (N : Nat) : ∀ j, j ≤ N → InPlay N ⟨j, 0⟩
  | 0, _ => InPlay.start
  | j + 1, h =>
    InPlay.hole .tie (inPlay_ties N j (by omega)) (by simp only [Decided]; omega) (by simp only; omega)

/-- After `a` tied holes, A can win the next `j` in a row as long as the match stays undecided. -/
theorem inPlay_wins (N a : Nat) : ∀ j : Nat, a + j ≤ N → 2 * j + a ≤ N + 2 → InPlay N ⟨a + j, (j : Int)⟩
  | 0, h, _ => (inPlay_ties N a (by omega)).cast (by simp)
  | j + 1, h, h2 =>
    (InPlay.hole .win (inPlay_wins N a j (by omega) (by omega))
      (by simp only [Decided]; omega) (by simp only; omega)).cast
      (by simp only [step, MatchState.mk.injEq]; omega)

theorem winsBy_only (N : Nat) (t : MatchState) (h : InPlay N t) (hd : Decided N t) (hpos : 0 < t.lead) :
    t.lead = N - t.played + 1 ∨ t.lead = N - t.played + 2 := by
  cases h with
  | start => simp at hpos
  | hole r hs hnd hlt =>
    have hb := hs.bounds
    cases r <;> simp only [step, Decided] at * <;> omega

/-- **Every way a match can end.** An `N`-hole match can be won on hole `k`, `m` up, exactly when
`m` is one or two more than the holes remaining and no more than the holes played. -/
theorem winsBy_iff (N k m : Nat) :
    WinsBy N k m ↔ k ≤ N ∧ m ≤ k ∧ (m = N - k + 1 ∨ m = N - k + 2) := by
  constructor
  · rintro ⟨hin, hd, hpos⟩
    have hb := hin.bounds
    have := winsBy_only N ⟨k, m⟩ hin hd (by simp only; omega)
    simp only at hb this
    omega
  · rintro ⟨hk, hm, hform⟩
    refine ⟨?_, ?_, ?_⟩
    · exact (inPlay_wins N (k - m) m (by omega) (by omega)).cast (by rw [Nat.sub_add_cancel hm])
    · simp only [Decided]; omega
    · omega

instance (N k m : Nat) : Decidable (WinsBy N k m) := decidable_of_iff _ (winsBy_iff N k m).symm

/-- "10 and 8" is the biggest win an 18-hole match allows. -/
example : WinsBy 18 10 10 := by decide
/-- "5 and 2" cannot happen: 4 up with 2 to play already ends the match. -/
example : ¬ WinsBy 18 16 5 := by decide
/-- Nobody wins "3 up" on the last hole. -/
example : ¬ WinsBy 18 18 3 := by decide
/-- An 18-hole match has exactly 18 winning results. -/
example : ((List.range 19).flatMap fun k => (List.range 19).filter fun m => decide (WinsBy 18 k m)).length = 18 := by
  decide

end Golf
