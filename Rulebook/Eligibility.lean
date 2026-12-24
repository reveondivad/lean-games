import Rulebook.Logic

/-!
# American football. Who may be first to touch a forward pass

One edge case, taken through the whole process. Three things decide whether an offensive
player may be the first to touch a forward pass.

His number and his report. Numbers 0 to 49 and 80 to 89 are eligible, and the others are not
(Rule 5-1-2). A report to the Referee before the play changes the status that the number gives,
in either direction (Rule 5-3-1).

His spot at the snap. He must be on an end of the line or at least a yard behind it
(Rule 8-1-5, items b and c).

What happened during the play. Once a defender or an eligible receiver has touched the pass,
every offensive player is eligible (item d). A receiver who has been out of bounds is not,
even when he is back in, unless an opponent's foul forced him out and he came straight back
(Rule 8-1-6, item c, and Rule 8-1-5, item e). A runner who goes out of bounds ends the play
(Rule 7-2-1, item e).

A first touch by a player who was never eligible costs five yards, and one by a receiver who
went out and came back costs the down (Rule 8-1-8, items a and b).
-/

namespace Eligibility
open Rulebook

/-- Rule 5-1-2. The numbers of eligible receivers. -/
def eligibleNumber (n : Nat) : Bool := n < 50 || (79 < n && n < 90)

/-- Sixty of the hundred numbers are eligible. -/
theorem sixty_eligible_numbers : ((List.range 100).filter eligibleNumber).length = 60 := by decide

/-- A case: one offensive player on one forward pass. -/
structure Facts where
  /-- He wears an eligible number. -/
  eligibleNumber : Bool
  /-- He reported a change of position to the Referee for this play. -/
  reported : Bool
  /-- At the snap he is on an end of the line or at least a yard behind it. -/
  eligibleSpot : Bool
  /-- He has been out of bounds before or during the pass. -/
  wentOut : Bool
  /-- An opponent's foul forced him out, and he came straight back. -/
  fouledOut : Bool
  /-- A defender or an eligible receiver has already touched the pass. -/
  touched : Bool

/-- Rule 5-3-1. A report changes the status that the number gives. -/
def Facts.playsEligible (f : Facts) : Bool := f.eligibleNumber != f.reported

/-- Rule 8-1-5, items b and c. An eligible receiver at the snap. -/
def Facts.original (f : Facts) : Bool := f.playsEligible && f.eligibleSpot

inductive Ruling where
  | legal
  /-- Illegal touching by a player who was never eligible, Rule 8-1-8 item a. -/
  | fiveYards
  /-- Illegal touching by a receiver who went out and came back, Rule 8-1-8 item b. -/
  | lossOfDown
  deriving DecidableEq, Repr

/-- Every article on its own words. Rule 8-1-6 item c makes a receiver who was "legally" forced
out ineligible. `legally` says whether that word is read. -/
def articles (legally : Bool) : Book Facts Ruling :=
  [⟨"8-1-5 (b), (c)", fun f => f.original, .legal⟩,
   ⟨"8-1-5 (d)", fun f => f.touched, .legal⟩,
   ⟨"8-1-5 (e)", fun f => f.original && f.wentOut && f.fouledOut, .legal⟩,
   ⟨"8-1-8 (a)", fun f => !f.touched && !f.original, .fiveYards⟩,
   ⟨"8-1-8 (b)", fun f => !f.touched && f.original && f.wentOut && (!legally || !f.fouledOut),
     .lossOfDown⟩]

/-- The articles with their exceptions applied. Article 6 opens by setting aside the players of
Article 5, so the receiver who went out leaves the general clause. -/
def text (legally : Bool) : Book Facts Ruling :=
  [⟨"8-1-5 (d)", fun f => f.touched, .legal⟩,
   ⟨"8-1-8 (a)", fun f => !f.touched && !f.original, .fiveYards⟩,
   ⟨"8-1-5 (e)", fun f => !f.touched && f.original && f.wentOut && f.fouledOut, .legal⟩,
   ⟨"8-1-8 (b)", fun f => !f.touched && f.original && f.wentOut && (!legally || !f.fouledOut),
     .lossOfDown⟩,
   ⟨"8-1-5 (b), (c)", fun f => !f.touched && f.original && !f.wentOut, .legal⟩]

/-- The official's procedure. -/
def rule (f : Facts) : Ruling :=
  if f.touched then .legal
  else if !f.original then .fiveYards
  else if f.wentOut && !f.fouledOut then .lossOfDown
  else .legal

def bools : List Bool := [false, true]

/-- All 64 cases. -/
def cases : List Facts :=
  bools.flatMap fun a => bools.flatMap fun b => bools.flatMap fun c => bools.flatMap fun d =>
    bools.flatMap fun e => bools.map fun g => ⟨a, b, c, d, e, g⟩

/-! ## The hypotheses -/

/-- An end with an eligible number steps out on his own, comes back and catches a pass that
nobody has touched. -/
def outAndBack : Facts := ⟨true, false, true, true, false, false⟩

/-- **Conflict in the articles read one at a time.** Article 5 calls him eligible and Article 8
calls the catch a foul. -/
theorem articles_alone_conflict : ¬ Consistent ((articles true).literal fun _ => True) :=
  Book.not_consistent_of_conflict _ _ outAndBack trivial (by decide)

/-- **No gap and no conflict** once the exceptions are applied, in all 64 cases. -/
theorem sound (f : Facts) : (text true).gap f = false ∧ (text true).conflict f = false := by
  obtain ⟨a, b, c, d, e, g⟩ := f
  cases a <;> cases b <;> cases c <;> cases d <;> cases e <;> cases g <;> decide

theorem complete : Complete ((text true).literal fun _ => True) :=
  Book.complete_of_no_gap _ _ fun f _ => (sound f).1

theorem consistent : Consistent ((text true).literal fun _ => True) :=
  Book.consistent_of_no_conflict _ _ fun f _ => (sound f).2

/-- **An official can decide.** The text gives exactly the ruling of the procedure. -/
theorem first_is_rule (f : Facts) : (text true).first f = some (rule f) := by
  obtain ⟨a, b, c, d, e, g⟩ := f
  cases a <;> cases b <;> cases c <;> cases d <;> cases e <;> cases g <;> decide

/-- **No dead clause.** Each of the five clauses decides some case. -/
theorem every_clause_live : (text true).dead cases = [] := by decide

/-- A receiver whom a foul forced out comes straight back and catches the pass. -/
def fouledOutAndBack : Facts := ⟨true, false, true, true, true, false⟩

/-- **One word carries the rule.** Without the word "legally" in Rule 8-1-6 item c, the
receiver whom a foul forced out is eligible under one item and ineligible under another. -/
theorem the_word_legally_matters :
    ¬ Consistent ((text false).literal fun _ => True) ∧ rule fouledOutAndBack = .legal :=
  ⟨Book.not_consistent_of_conflict _ _ fouledOutAndBack trivial (by decide), by decide⟩

/-- **A report changes eligibility in both directions.** For a player at an eligible spot who
stays in bounds, on a pass nobody has touched, the catch is legal exactly when his number and
his report differ. -/
theorem report_changes_eligibility (number reported : Bool) :
    rule ⟨number, reported, true, false, false, false⟩ = .legal ↔ number ≠ reported := by
  cases number <;> cases reported <;> decide

/-- A tackle who reports may catch the pass. A tackle beside him who did not report may not. -/
theorem the_unreported_tackle :
    rule ⟨false, true, true, false, false, false⟩ = .legal ∧
    rule ⟨false, false, true, false, false, false⟩ = .fiveYards := by decide

/-- **A tip frees everyone.** After a defender or an eligible receiver touches the pass, any
offensive player may catch it. -/
theorem a_tip_frees_everyone (f : Facts) (h : f.touched = true) : rule f = .legal := by
  simp [rule, h]

/-- **Out and back.** An eligible receiver who went out of bounds loses the down if he is first
to touch the pass, unless a foul forced him out. -/
theorem out_and_back : rule outAndBack = .lossOfDown ∧ rule fouledOutAndBack = .legal := by decide

/-! ## The amendment of 2016 -/

/-- The yards that a foul costs. Until 2015 both kinds of illegal touching cost five yards.
Since 2016 the receiver who went out and came back costs the down and no yards. -/
def yards (since2016 : Bool) : Ruling → Nat
  | .legal => 0
  | .fiveYards => 5
  | .lossOfDown => if since2016 then 0 else 5

/-- The amendment changes the penalty of one item and no ruling. -/
theorem amendment_2016_is_narrow (r : Ruling) (h : r ≠ .lossOfDown) : yards false r = yards true r := by
  cases r <;> simp_all [yards]

theorem amendment_2016_bites : yards false .lossOfDown = 5 ∧ yards true .lossOfDown = 0 := by decide

/-! ## With the ball and without it -/

/-- What going out of bounds does to a player. -/
inductive Out where
  /-- Rule 7-2-1 item e. A runner out of bounds ends the play. -/
  | ballDead
  /-- A player without the ball may come back. The ruling is the one on his first touch. -/
  | mayReturn (firstTouch : Ruling)
  deriving DecidableEq, Repr

def out (hasBall : Bool) (f : Facts) : Out :=
  if hasBall then .ballDead else .mayReturn (rule { f with wentOut := true })

/-- A player with the ball cannot leave the field and play on. A player without it can come
back, and what he may then do depends on why he left. -/
theorem with_the_ball_and_without :
    (∀ f, out true f = .ballDead) ∧
    out false ⟨true, false, true, false, false, false⟩ = .mayReturn .lossOfDown ∧
    out false ⟨true, false, true, false, true, false⟩ = .mayReturn .legal := by
  refine ⟨fun f => rfl, by decide, by decide⟩

/-! ## The amendment of 2015 -/

/-- Rule 5-3-1 item b. Whether a player may line up where he does. Since 2015 a player with an
eligible number who reports as ineligible must stay in the core of the line. -/
def lineUpLegal (since2015 eligibleNumber reported inCore : Bool) : Bool :=
  !(since2015 && eligibleNumber && reported && !inCore)

/-- The formation that the amendment removed: an eligible number, reported as ineligible,
lined up outside the core. -/
theorem amendment_2015_bites :
    lineUpLegal false true true false = true ∧ lineUpLegal true true true false = false := by decide

/-- The amendment changes that one case and no other. -/
theorem amendment_2015_is_narrow (number reported inCore : Bool)
    (h : ¬ (number = true ∧ reported = true ∧ inCore = false)) :
    lineUpLegal false number reported inCore = lineUpLegal true number reported inCore := by
  cases number <;> cases reported <;> cases inCore <;> simp_all [lineUpLegal]

end Eligibility
