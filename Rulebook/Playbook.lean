import Rulebook.Logic
import Rulebook.Eligibility

/-!
# From rulebook to playbook. A play caller's card

A rulebook says what is legal. A playbook says what to choose. This file takes one play
caller's card through the steps that the rest of the repository applies to rule texts.

The card has two sides. The offense side lists twelve plays from one formation, a shotgun set
with two receivers on each side and one back. The defense side lists twelve calls from a nickel
front, and each call is drawn against the play with the same number. Every play and every call
carries one line of the form "IF cue, go to number". A header gives three numbers for each of
six situations.

The file has six parts.

1. The card as data.
2. The header read as a rule text, with its gaps and its conflicts.
3. Two cards that model each other.
4. What happens when both sides follow their IF lines snap after snap.
5. Legality. The formation and the two screens against the rulebook.
6. The reads inside a play, and the words that tie the card to a public record.

No dependencies (no Mathlib).
-/

namespace Playbook
open Rulebook

/-! ## 1. The card as data -/

/-- The twelve plays of the offense side, in the order of their numbers. -/
inductive Play where
  | insideZone | wideZone | gtCounter | zoneRead | bubble | slipScreen
  | slantFlat | mesh | smash | bootFlood | dagger | fourVerticals
  deriving DecidableEq, Repr

/-- The twelve calls of the defense side, in the order of their numbers. -/
inductive Call where
  | mikeBlitz | setTheEdge | spillScrape | scrapeExchange | cloudForce | screenAlert
  | twoRead | cover3Buzz | twoMan | bootContain | robber | quarters
  deriving DecidableEq, Repr

def plays : List Play :=
  [.insideZone, .wideZone, .gtCounter, .zoneRead, .bubble, .slipScreen,
   .slantFlat, .mesh, .smash, .bootFlood, .dagger, .fourVerticals]

def calls : List Call :=
  [.mikeBlitz, .setTheEdge, .spillScrape, .scrapeExchange, .cloudForce, .screenAlert,
   .twoRead, .cover3Buzz, .twoMan, .bootContain, .robber, .quarters]

/-- "Match the numbers." The call that the defense side draws against each play. -/
def answer : Play → Call
  | .insideZone => .mikeBlitz | .wideZone => .setTheEdge | .gtCounter => .spillScrape
  | .zoneRead => .scrapeExchange | .bubble => .cloudForce | .slipScreen => .screenAlert
  | .slantFlat => .twoRead | .mesh => .cover3Buzz | .smash => .twoMan
  | .bootFlood => .bootContain | .dagger => .robber | .fourVerticals => .quarters

/-- The play that a call is drawn against. -/
def beats : Call → Play
  | .mikeBlitz => .insideZone | .setTheEdge => .wideZone | .spillScrape => .gtCounter
  | .scrapeExchange => .zoneRead | .cloudForce => .bubble | .screenAlert => .slipScreen
  | .twoRead => .slantFlat | .cover3Buzz => .mesh | .twoMan => .smash
  | .bootContain => .bootFlood | .robber => .dagger | .quarters => .fourVerticals

theorem answer_beats (c : Call) : answer (beats c) = c := by cases c <;> rfl
theorem beats_answer (p : Play) : beats (answer p) = p := by cases p <;> rfl

/-- The IF line of each play. When the defense shows the cue, the offense goes to this play. -/
def counter : Play → Play
  | .insideZone => .bubble          -- IF Nickel steps inside
  | .wideZone => .bootFlood         -- IF backside end chases
  | .gtCounter => .wideZone         -- IF end cuts inside the puller
  | .zoneRead => .insideZone        -- IF linebacker loops out for the quarterback
  | .bubble => .smash               -- IF corner jumps the bubble
  | .slipScreen => .dagger          -- IF rushers hang back
  | .slantFlat => .mesh             -- IF corners take away slants
  | .mesh => .smash                 -- IF defense crowds the middle
  | .smash => .insideZone           -- IF both safeties stay deep
  | .bootFlood => .wideZone         -- IF end stays home for the quarterback
  | .dagger => .fourVerticals       -- IF safety jumps the dig
  | .fourVerticals => .slantFlat    -- IF defense drops four deep

/-- The IF line of each call. When the offense shows the cue, the defense goes to this call. -/
def adjust : Call → Call
  | .mikeBlitz => .setTheEdge       -- IF run bounces outside
  | .setTheEdge => .bootContain     -- IF quarterback boots away
  | .spillScrape => .setTheEdge     -- IF back stretches wide
  | .scrapeExchange => .mikeBlitz   -- IF quarterback keeps handing off
  | .cloudForce => .quarters        -- IF slot turns up the sideline
  | .screenAlert => .quarters       -- IF back stays in to block
  | .twoRead => .quarters           -- IF slots release vertically
  | .cover3Buzz => .quarters        -- IF four receivers go deep
  | .twoMan => .mikeBlitz           -- IF they run at the light box
  | .bootContain => .setTheEdge     -- IF back gets the handoff
  | .robber => .quarters            -- IF slots threaten both seams
  | .quarters => .twoRead           -- IF quarterback takes the quick flat

/-- The six situations of the header. -/
inductive Situation where
  | first10 | secondShort | third12 | third36 | third7 | redZone
  deriving DecidableEq, Repr

def situations : List Situation :=
  [.first10, .secondShort, .third12, .third36, .third7, .redZone]

def offMenu : Situation → List Play
  | .first10 => [.insideZone, .wideZone, .slantFlat]
  | .secondShort => [.gtCounter, .bootFlood, .fourVerticals]
  | .third12 => [.insideZone, .gtCounter, .zoneRead]
  | .third36 => [.bubble, .slantFlat, .mesh]
  | .third7 => [.slipScreen, .smash, .dagger]
  | .redZone => [.gtCounter, .mesh, .smash]

def defMenu : Situation → List Call
  | .first10 => [.mikeBlitz, .setTheEdge, .bootContain]
  | .secondShort => [.spillScrape, .bootContain, .quarters]
  | .third12 => [.mikeBlitz, .spillScrape, .scrapeExchange]
  | .third36 => [.cloudForce, .twoRead, .cover3Buzz]
  | .third7 => [.screenAlert, .robber, .quarters]
  | .redZone => [.scrapeExchange, .cover3Buzz, .twoMan]

/-! ## 2. The header read as a rule text -/

/-- A snap as the header sees it. -/
structure Snap where
  down : Nat
  toGo : Nat
  /-- Yards to the opponent's goal line. -/
  toGoal : Nat

/-- When a situation of the header holds. The card does not say what short means on second
down. We read it as three yards or fewer. -/
def Situation.applies : Situation → Snap → Bool
  | .first10, s => s.down == 1 && s.toGo == 10
  | .secondShort, s => s.down == 2 && s.toGo ≤ 3
  | .third12, s => s.down == 3 && s.toGo ≤ 2
  | .third36, s => s.down == 3 && 3 ≤ s.toGo && s.toGo ≤ 6
  | .third7, s => s.down == 3 && 7 ≤ s.toGo
  | .redZone, s => s.toGoal ≤ 20

def Situation.name : Situation → String
  | .first10 => "first10" | .secondShort => "secondShort" | .third12 => "third12"
  | .third36 => "third36" | .third7 => "third7" | .redZone => "redZone"

/-- The header of the offense side as a rule text. One clause for each situation. -/
def header : Book Snap (List Play) :=
  situations.map fun x => ⟨x.name, x.applies, offMenu x⟩

/-- The header of the defense side. -/
def defHeader : Book Snap (List Call) :=
  situations.map fun x => ⟨x.name, x.applies, defMenu x⟩

/-- **Gap.** Second and eight at midfield has no menu, and neither does any fourth down
outside the red zone. -/
theorem header_gaps : header.gap ⟨2, 8, 50⟩ = true ∧ header.gap ⟨4, 1, 50⟩ = true := by decide

/-- **Conflict.** Third and one at the fifteen is on two menus. -/
theorem header_conflict : header.conflict ⟨3, 1, 15⟩ = true := by decide

/-- The plays that two menus share. -/
def shared {α : Type} [BEq α] (a b : List α) : List α := a.filter b.contains

/-- The offense's red zone menu takes one play from each third down menu, so every conflict
on third down leaves exactly one play that both menus name. First and ten in the red zone
leaves none. -/
theorem red_zone_shares_one_play :
    shared (offMenu .redZone) (offMenu .third12) = [.gtCounter] ∧
    shared (offMenu .redZone) (offMenu .third36) = [.mesh] ∧
    shared (offMenu .redZone) (offMenu .third7) = [.smash] ∧
    shared (offMenu .redZone) (offMenu .secondShort) = [.gtCounter] ∧
    shared (offMenu .redZone) (offMenu .first10) = [] := by decide

/-- The defense's red zone menu shares a call with two of the five other menus. On third and
long in the red zone its two menus name six different calls. -/
theorem defense_red_zone_shares_less :
    shared (defMenu .redZone) (defMenu .third12) = [.scrapeExchange] ∧
    shared (defMenu .redZone) (defMenu .third36) = [.cover3Buzz] ∧
    shared (defMenu .redZone) (defMenu .third7) = [] ∧
    shared (defMenu .redZone) (defMenu .secondShort) = [] ∧
    shared (defMenu .redZone) (defMenu .first10) = [] := by decide

/-- The counters that leave the menu of their situation. The header says to call from the
menu and the IF line says to call the counter, and the card does not say which governs. -/
def leaves (x : Situation) : List Play :=
  (offMenu x).filter fun p => !(offMenu x).contains (counter p)

theorem counters_leave_the_menu :
    (situations.map fun x => (leaves x).length) = [3, 3, 2, 2, 2, 2] := by decide

/-- No play is its own counter and no call is its own adjustment. -/
theorem no_line_points_at_itself :
    (∀ p, counter p ≠ p) ∧ (∀ c, adjust c ≠ c) := by
  constructor
  · intro p; cases p <;> decide
  · intro c; cases c <;> decide

/-- Every play and every call is on some menu. -/
theorem every_number_is_on_a_menu :
    (plays.all fun p => situations.any fun x => (offMenu x).contains p) = true ∧
    (calls.all fun c => situations.any fun x => (defMenu x).contains c) = true := by decide

/-- **Dead ends.** Three plays are never the counter to another play, and seven calls are
never the adjustment to another call. -/
theorem never_a_counter :
    (plays.filter fun p => !plays.any fun q => counter q == p) =
      [.gtCounter, .zoneRead, .slipScreen] ∧
    (calls.filter fun c => !calls.any fun d => adjust d == c) =
      [.spillScrape, .scrapeExchange, .cloudForce, .screenAlert, .cover3Buzz, .twoMan,
       .robber] := by decide

/-- Quarters is the adjustment on five of the twelve calls and Set the Edge on three. -/
theorem quarters_five_times :
    (calls.filter fun c => adjust c == .quarters).length = 5 ∧
    (calls.filter fun c => adjust c == .setTheEdge).length = 3 := by decide

/-! ## 3. Two cards that model each other -/

/-- The play that the defense expects next. Its adjustment answers this play. -/
def expected (p : Play) : Play := beats (adjust (answer p))

/-- The defense's IF line names the answer to the offense's counter on seven plays of twelve. -/
theorem defense_expects_seven_counters :
    (plays.filter fun p => expected p == counter p) =
      [.wideZone, .gtCounter, .zoneRead, .smash, .bootFlood, .dagger, .fourVerticals] := by
  decide

/-- The defense side claims a cell when the call is drawn against the play. -/
def defenseClaims (p : Play) (c : Call) : Bool := c == answer p

/-- The offense side claims a cell when the play is its counter to the play that the call is
drawn against. -/
def offenseClaims (p : Play) (c : Call) : Bool := p == counter (beats c)

def cells : List (Play × Call) := plays.flatMap fun p => calls.map fun c => (p, c)

/-- The two sides claim twenty-four of the one hundred forty-four cells of the table. -/
theorem claimed_cells :
    cells.length = 144 ∧
    (cells.filter fun x => defenseClaims x.1 x.2 || offenseClaims x.1 x.2).length = 24 := by
  decide +kernel

/-- No cell is claimed by both sides, so the two cards never contradict each other. -/
theorem no_cell_claimed_twice (p : Play) (c : Call) :
    (defenseClaims p c && offenseClaims p c) = false := by
  cases p <;> cases c <;> rfl

/-- On the five plays where the defense expects another counter, the cards say nothing about
the matchup that follows. -/
theorem silent_after_five :
    ((plays.filter fun p => expected p != counter p).all fun p =>
      !(defenseClaims (counter p) (adjust (answer p)) ||
        offenseClaims (counter p) (adjust (answer p)))) = true := by decide

/-- A menu play that the defense's menu does not answer. -/
def unanswered (x : Situation) : List Play :=
  (offMenu x).filter fun p => !(defMenu x).contains (answer p)

/-- A menu call that answers no play on the offense's menu. -/
def extra (x : Situation) : List Call :=
  (defMenu x).filter fun c => !(offMenu x).contains (beats c)

/-- The menus match in three situations of six. -/
theorem menus_match_in_three :
    (situations.filter fun x => (unanswered x).isEmpty) =
      [.secondShort, .third12, .third36] := by decide

/-- On first and ten and on third and long the defense swaps in the answer to a counter. -/
theorem two_swaps_answer_a_counter :
    unanswered .first10 = [.slantFlat] ∧ extra .first10 = [.bootContain] ∧
    answer (counter .wideZone) = .bootContain ∧
    unanswered .third7 = [.smash] ∧ extra .third7 = [.quarters] ∧
    answer (counter .dagger) = .quarters := by decide

/-- **A slip on the card.** In the red zone the defense lists Scrape Exchange, which answers
no red zone play and no counter to one, and leaves GT Counter without an answer. -/
theorem red_zone_slip :
    unanswered .redZone = [.gtCounter] ∧ extra .redZone = [.scrapeExchange] ∧
    ((offMenu .redZone).all fun p =>
      answer p != .scrapeExchange && answer (counter p) != .scrapeExchange) = true := by
  decide

/-! ## 4. Sequence. Both sides follow their IF lines -/

/-- Apply a line `n` times. -/
def iter {α : Type} (f : α → α) : Nat → α → α
  | 0, x => x
  | n + 1, x => iter f n (f x)

theorem iter_add {α : Type} (f : α → α) (m n : Nat) (x : α) :
    iter f (m + n) x = iter f n (iter f m x) := by
  induction m generalizing x with
  | zero => rw [Nat.zero_add]; rfl
  | succ m ih =>
    rw [Nat.add_right_comm]
    exact ih (f x)

theorem iter_stays {α : Type} (f : α → α) (s : α → Bool)
    (h : ∀ x, s x = true → s (f x) = true) (n : Nat) :
    ∀ x, s x = true → s (iter f n x) = true := by
  induction n with
  | zero => intro x hx; exact hx
  | succ n ih => intro x hx; exact ih (f x) (h x hx)

/-- The plays that the offense's lines return to. -/
def onLoop : Play → Bool
  | .insideZone | .bubble | .smash | .wideZone | .bootFlood => true
  | _ => false

theorem reaches_a_loop (p : Play) : onLoop (iter counter 5 p) = true := by cases p <;> rfl

theorem loop_closed (p : Play) : onLoop p = true → onLoop (counter p) = true := by
  cases p <;> decide

theorem loop_period (p : Play) : onLoop p = true → iter counter 6 p = p := by
  cases p <;> decide

/-- **The offense's lines repeat.** From any play, the sequence of counters repeats with period
six after at most five snaps. It ends on Inside Zone, Bubble and Smash, or on Wide Zone and
Boot Flood. -/
theorem offense_repeats (p : Play) (n : Nat) :
    iter counter (5 + n + 6) p = iter counter (5 + n) p := by
  have h : onLoop (iter counter (5 + n) p) = true := by
    rw [iter_add]
    exact iter_stays counter onLoop loop_closed n _ (reaches_a_loop p)
  rw [iter_add counter (5 + n) 6 p]
  exact loop_period _ h

/-- Seven plays are never called again once the lines have run for five snaps. -/
theorem seven_plays_drop_out :
    (plays.filter fun p => !onLoop p) =
      [.gtCounter, .zoneRead, .slipScreen, .slantFlat, .mesh, .dagger, .fourVerticals] := by
  decide

/-- The calls that the defense's lines return to. -/
def defLoop : Call → Bool
  | .setTheEdge | .bootContain | .twoRead | .quarters => true
  | _ => false

theorem def_reaches_a_loop (c : Call) : defLoop (iter adjust 2 c) = true := by cases c <;> rfl

theorem def_loop_closed (c : Call) : defLoop c = true → defLoop (adjust c) = true := by
  cases c <;> decide

theorem def_loop_period (c : Call) : defLoop c = true → iter adjust 2 c = c := by
  cases c <;> decide

/-- **The defense's lines repeat.** From any call, the sequence of adjustments repeats with
period two after at most two snaps. It ends on Set the Edge and Boot Contain, or on Two-Read
and Quarters. -/
theorem defense_repeats (c : Call) (n : Nat) :
    iter adjust (2 + n + 2) c = iter adjust (2 + n) c := by
  have h : defLoop (iter adjust (2 + n) c) = true := by
    rw [iter_add]
    exact iter_stays adjust defLoop def_loop_closed n _ (def_reaches_a_loop c)
  rw [iter_add adjust (2 + n) 2 c]
  exact def_loop_period _ h

/-- The plays from which the two cards stay in step. -/
def staysInStep : Play → Bool
  | .wideZone | .gtCounter | .bootFlood => true
  | _ => false

theorem locked (k : Nat) : ∀ p, (p = .wideZone ∨ p = .bootFlood) →
    iter counter k p = beats (iter adjust k (answer p)) := by
  induction k with
  | zero => intro p _; exact (beats_answer p).symm
  | succ k ih =>
    intro p hp
    cases hp with
    | inl h => subst h; exact ih .bootFlood (Or.inr rfl)
    | inr h => subst h; exact ih .wideZone (Or.inl rfl)

/-- **Three plays stay in step.** Start with the defense in the call drawn against the play.
From Wide Zone, GT Counter and Boot Flood the defense's call answers the offense's play on
every later snap. -/
theorem three_stay_in_step (p : Play) (hp : staysInStep p = true) (k : Nat) :
    iter counter k p = beats (iter adjust k (answer p)) := by
  cases p <;> first
    | exact absurd hp (by decide)
    | exact locked k _ (Or.inl rfl)
    | exact locked k _ (Or.inr rfl)
    | (cases k with
       | zero => rfl
       | succ k => exact locked k .wideZone (Or.inl rfl))

def offenseHome : Play → Bool
  | .insideZone | .bubble | .smash => true
  | _ => false

theorem offense_home_closed (p : Play) : offenseHome p = true → offenseHome (counter p) = true := by
  cases p <;> decide

theorem offense_goes_home (p : Play) :
    staysInStep p = false → offenseHome (iter counter 5 p) = true := by
  cases p <;> decide

theorem defense_goes_home (p : Play) :
    staysInStep p = false → defLoop (iter adjust 5 (answer p)) = true := by
  cases p <;> decide

theorem homes_apart (q : Play) (c : Call) :
    offenseHome q = true → defLoop c = true → q ≠ beats c := by
  cases q <;> cases c <;> decide

/-- **Nine plays part ways.** From each of the other nine plays, the defense's call never
again answers the offense's play from the third snap on. The offense settles on Inside Zone,
Bubble and Smash, and the defense settles on calls drawn against other plays. -/
theorem nine_part_ways (p : Play) (hp : staysInStep p = false) (k : Nat) (hk : 3 ≤ k) :
    iter counter k p ≠ beats (iter adjust k (answer p)) := by
  cases Nat.lt_or_ge k 5 with
  | inl h =>
    have h34 : k = 3 ∨ k = 4 := by omega
    cases h34 with
    | inl e => subst e; revert hp; cases p <;> decide
    | inr e => subst e; revert hp; cases p <;> decide
  | inr h =>
    obtain ⟨n, hn⟩ := Nat.exists_eq_add_of_le h
    subst hn
    rw [iter_add counter 5 n p, iter_add adjust 5 n (answer p)]
    exact homes_apart _ _
      (iter_stays counter offenseHome offense_home_closed n _ (offense_goes_home p hp))
      (iter_stays adjust defLoop def_loop_closed n _ (defense_goes_home p hp))

/-! ## 5. Legality. The card against the rulebook -/

/-- The four receivers of the set. Each stands on the line or at least a yard behind it. -/
structure Alignment where
  leftWide : Bool
  leftSlot : Bool
  rightWide : Bool
  rightSlot : Bool

def Alignment.onLine (a : Alignment) : Nat :=
  5 + a.leftWide.toNat + a.leftSlot.toNat + a.rightWide.toNat + a.rightSlot.toNat

/-- Rule 7-5-1. At least seven players on the line and an eligible receiver on each end of it.
With five linemen inside, each side needs a receiver on the line. -/
def Alignment.legal (a : Alignment) : Bool :=
  7 ≤ a.onLine && (a.leftWide || a.leftSlot) && (a.rightWide || a.rightSlot)

/-- Rule 8-1-5, items b and c. The wideout is always at an eligible spot. The slot is at one
unless he is on the line with the wideout outside him on the line. -/
def Alignment.slotsEligible (a : Alignment) : Bool :=
  !(a.leftWide && a.leftSlot) && !(a.rightWide && a.rightSlot)

def alignments : List Alignment :=
  Eligibility.bools.flatMap fun a => Eligibility.bools.flatMap fun b =>
    Eligibility.bools.flatMap fun c => Eligibility.bools.map fun d => ⟨a, b, c, d⟩

/-- Of the sixteen ways to set four receivers on or off the line, nine are legal formations and
four keep all four receivers eligible. -/
theorem four_alignments_of_sixteen :
    alignments.length = 16 ∧ (alignments.filter (·.legal)).length = 9 ∧
    (alignments.filter fun a => a.legal && a.slotsEligible).length = 4 := by decide

/-- A first touch of a forward pass by the right slot, on the model of `Eligibility`. -/
def slotTouch (a : Alignment) : Eligibility.Facts :=
  ⟨true, false, !(a.rightWide && a.rightSlot), false, false, false⟩

/-- A slot who lines up on the line inside his wideout turns the Bubble Screen into a foul of
five yards, in a formation that is itself legal. -/
theorem covered_slot_costs_five :
    (⟨true, false, true, true⟩ : Alignment).legal = true ∧
    Eligibility.rule (slotTouch ⟨true, false, true, true⟩) = .fiveYards ∧
    Eligibility.rule (slotTouch ⟨true, false, true, false⟩) = .legal := by decide

/-- The lead block of a screen. -/
structure LeadBlock where
  /-- The blocker is an eligible receiver, as the wideout is. A guard is not. -/
  eligible : Bool
  /-- He is more than one yard beyond the line. -/
  beyondOne : Bool
  /-- An ineligible blocker who made his first contact within one yard of the line and stayed
  on that block (Rule 8-3-1, Item 1). -/
  engagedAtLine : Bool
  /-- He is there before the pass is thrown. -/
  beforeThrow : Bool
  /-- He blocks while the pass is in the air, near the player it is thrown to. -/
  inAirNearTarget : Bool
  /-- The pass is caught behind the line. -/
  caughtBehind : Bool

/-- Rules 8-3-1 and 8-5. A blocker may not be more than one yard beyond the line before the
pass is thrown, and may not block there near the target while the pass is in the air. -/
def LeadBlock.legal (b : LeadBlock) : Bool :=
  !b.beyondOne || (!b.eligible && b.engagedAtLine) || (!b.beforeThrow && !b.inAirNearTarget)

/-- Where the pass is caught does not enter the ruling (Rule 8-5-1). -/
theorem caught_behind_is_no_defense (b : LeadBlock) :
    ({ b with caughtBehind := true } : LeadBlock).legal =
      ({ b with caughtBehind := false } : LeadBlock).legal := rfl

/-- **The screens carry an unstated condition.** The card says to follow the wideout's block
and to throw as the guards lead. The same block two yards downfield is a foul before the pass
is thrown and legal after the catch. -/
theorem the_screens_need_a_clock :
    (⟨true, true, false, true, false, true⟩ : LeadBlock).legal = false ∧
    (⟨false, true, false, true, false, true⟩ : LeadBlock).legal = false ∧
    (⟨true, true, false, false, false, true⟩ : LeadBlock).legal = true ∧
    (⟨false, false, false, true, false, true⟩ : LeadBlock).legal = true := by decide

/-! ## 6. Reads, and the words that tie the card to a record -/

/-- A read as the card words it. Two cues, and a choice for each. -/
def twoWay {D : Type} (a b : D) : Book (Bool × Bool) D :=
  [⟨"first cue", fun f => f.1, a⟩, ⟨"second cue", fun f => f.2, b⟩]

/-- Read on its own words, a two-way read leaves the case where neither cue shows. -/
theorem two_way_gap {D : Type} (a b : D) : (twoWay a b).gap (false, false) = true := rfl

/-- The forms that the reads on the offense side take. -/
inductive Read where
  /-- No IF in the text of the play. -/
  | none
  /-- An aim point and one IF that departs from it. -/
  | withDefault
  /-- Two IFs and no default. -/
  | twoCues
  /-- One IF and no default. -/
  | oneCue
  /-- A list of targets in order. -/
  | inOrder
  deriving DecidableEq, Repr

def read : Play → Read
  | .insideZone | .wideZone => .withDefault
  | .zoneRead | .slantFlat | .smash => .twoCues
  | .fourVerticals => .oneCue
  | .bootFlood => .inOrder
  | _ => .none

/-- Four of the seven reads on the card leave a case open when read on their own words. -/
theorem four_reads_leave_a_case :
    (plays.filter fun p => read p != .none).length = 7 ∧
    (plays.filter fun p => read p == .twoCues || read p == .oneCue) =
      [.zoneRead, .slantFlat, .smash, .fourVerticals] := by decide

/-- What the left end does on the Zone Read. -/
inductive EndPlay where
  | crashes | staysWide | sits
  deriving DecidableEq, Repr

inductive Carrier where
  | quarterback | back
  deriving DecidableEq, Repr

/-- "If the left end crashes, QB keeps left. If he stays wide, hand off to the back." -/
def zoneRead : Book EndPlay Carrier :=
  [⟨"end crashes", fun e => e == .crashes, .quarterback⟩,
   ⟨"end stays wide", fun e => e == .staysWide, .back⟩]

inductive Defender where
  | leftEnd | will
  deriving DecidableEq, Repr

/-- Scrape Exchange. "Left end crashes on the back. Will loops outside to take the keeper." -/
def scrapeExchange : Carrier → Defender
  | .back => .leftEnd
  | .quarterback => .will

/-- The read has no clause for an end who sits. Against Scrape Exchange the end crashes, the
read says keep, and Will is the defender assigned to the keeper. -/
theorem scrape_exchange_answers_the_read :
    zoneRead.gap .sits = true ∧
    (zoneRead.first .crashes).map scrapeExchange = some .will := by decide

/-- A play is a run or a dropback. Boot Flood fakes a run and is a dropback. -/
def isRun : Play → Bool
  | .insideZone | .wideZone | .gtCounter | .zoneRead => true
  | _ => false

/-- The runs on each menu, out of three. -/
theorem runs_on_each_menu :
    (situations.map fun x => ((offMenu x).filter isRun).length) = [2, 1, 3, 0, 0, 1] := by
  decide

/-- The route of the targeted receiver, in the words of the record for the seasons 2018 to
2022. An empty list means that this record cannot see the play. -/
def routesEarly : Play → List String
  | .slantFlat => ["SLANT", "FLAT"]
  | .mesh => ["CROSS"]
  | .smash => ["HITCH", "CORNER"]
  | .dagger => ["IN"]
  | .fourVerticals => ["GO"]
  | .bubble | .slipScreen => ["SCREEN"]
  | _ => []

/-- The same for the seasons 2023 to 2025, when the record changes its words. -/
def routesLate : Play → List String
  | .slantFlat => ["SLANT", "QUICK OUT"]
  | .mesh => ["SHALLOW CROSS/DRAG"]
  | .smash => ["HITCH/CURL", "CORNER"]
  | .dagger => ["IN/DIG"]
  | .fourVerticals => ["GO"]
  | .bubble | .slipScreen => ["SCREEN"]
  | _ => []

/-- The coverage that a call names, in the words of the record. Seven calls name a run fit, a
rush or a rule that the record does not chart. -/
def coverage : Call → Option String
  | .cloudForce => some "COVER_2"
  | .cover3Buzz => some "COVER_3"
  | .twoMan => some "2_MAN"
  | .robber => some "COVER_1"
  | .quarters => some "COVER_4"
  | _ => none

/-- Five of the twelve calls name a coverage that the record charts. -/
theorem five_calls_visible : (calls.filter fun c => (coverage c).isSome).length = 5 := by decide

def Play.number (p : Play) : Nat := (plays.findIdx? (· == p)).getD 0 + 1
def Call.number (c : Call) : Nat := (calls.findIdx? (· == c)).getD 0 + 1

end Playbook
