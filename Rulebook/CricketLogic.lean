import Rulebook.Logic
import Rulebook.Cricket

/-!
# Cricket. Which Law gives the dismissal

Each method of dismissal has a Law of its own, and one ball can meet the conditions of several.
Read one Law at a time, the striker is then out twice. The Laws repair this in three places.
Law 32.2 gives Bowled precedence over every other method. Law 33.5 gives Caught precedence over
every method except Bowled. Law 39.1.2 gives Stumped precedence over Run out. The same test
shows which pairs of methods these three clauses leave in no stated order.

Laws 21.18 and 22.9 name the methods that stand when the umpire has called No ball or Wide.
-/

namespace Cricket
open Rulebook

/-- The umpire's call on a delivery. -/
inductive Call where
  | fair | noBall | wide
  deriving DecidableEq, Repr

/-- The methods of dismissal that a delivery can bring about. -/
inductive Method where
  | bowled | caught | hitTwice | hitWicket | lbw | obstructing | runOut | stumped
  deriving DecidableEq, Repr

def methods : List Method :=
  [.bowled, .caught, .hitTwice, .hitWicket, .lbw, .obstructing, .runOut, .stumped]

/-- Laws 21.18 and 22.9. The methods that stand on each call. -/
def allowed : Call → Method → Bool
  | .fair, _ => true
  | .noBall, m => m == .hitTwice || m == .obstructing || m == .runOut
  | .wide, m => m == .hitWicket || m == .obstructing || m == .runOut || m == .stumped

/-- Three methods stand on a No ball and four on a Wide. -/
theorem methods_by_call :
    (methods.filter (allowed .noBall)).length = 3 ∧ (methods.filter (allowed .wide)).length = 4 ∧
    (methods.filter (allowed .fair)).length = 8 := by decide

/-- A case: for each method, whether the conditions of its own Law are met. -/
structure Facts where
  bowled : Bool
  caught : Bool
  hitTwice : Bool
  hitWicket : Bool
  lbw : Bool
  obstructing : Bool
  runOut : Bool
  stumped : Bool

def Facts.met (f : Facts) : Method → Bool
  | .bowled => f.bowled
  | .caught => f.caught
  | .hitTwice => f.hitTwice
  | .hitWicket => f.hitWicket
  | .lbw => f.lbw
  | .obstructing => f.obstructing
  | .runOut => f.runOut
  | .stumped => f.stumped

/-- The eight Laws as clauses under a test of when a Law gives its dismissal, and the case of
a batter who is not out. -/
def laws (test : Facts → Method → Bool) : Book Facts (Option Method) :=
  [⟨"32 Bowled", fun f => test f .bowled, some .bowled⟩,
   ⟨"33 Caught", fun f => test f .caught, some .caught⟩,
   ⟨"34 Hit the ball twice", fun f => test f .hitTwice, some .hitTwice⟩,
   ⟨"35 Hit wicket", fun f => test f .hitWicket, some .hitWicket⟩,
   ⟨"36 Leg before wicket", fun f => test f .lbw, some .lbw⟩,
   ⟨"37 Obstructing the field", fun f => test f .obstructing, some .obstructing⟩,
   ⟨"38 Run out", fun f => test f .runOut, some .runOut⟩,
   ⟨"39 Stumped", fun f => test f .stumped, some .stumped⟩,
   ⟨"not out", fun f => methods.all fun m => !f.met m, none⟩]

/-- Each Law on its own first clause. -/
def eachLaw : Book Facts (Option Method) := laws Facts.met

/-- A Law gives its dismissal unless Law 32.2, 33.5 or 39.1.2 hands the case to another. -/
def stands (f : Facts) (m : Method) : Bool :=
  f.met m && (m == .bowled || !f.bowled) && (m == .bowled || m == .caught || !f.caught) &&
    (m != .runOut || !f.stumped)

/-- The Laws with their three precedence clauses. -/
def withPrecedence : Book Facts (Option Method) := laws stands

/-- The ball goes from the pad onto the stumps. Bowled and Leg before wicket are both met. -/
def padThenStumps : Facts := ⟨true, false, false, false, true, false, false, false⟩

theorem each_law_conflicts : eachLaw.conflict padThenStumps = true := by decide

/-- **Conflict.** Without the precedence clauses the Laws give two dismissals on one ball. -/
theorem each_law_not_consistent : ¬ Consistent (eachLaw.literal fun _ => True) :=
  Book.not_consistent_of_conflict _ _ padThenStumps trivial each_law_conflicts

/-- Law 32.2 at work. The same ball is Bowled and nothing else. -/
theorem bowled_takes_precedence :
    withPrecedence.conflict padThenStumps = false ∧
    withPrecedence.first padThenStumps = some (some .bowled) := by decide

/-- **No gap.** Every case has a ruling, with the precedence clauses or without. -/
theorem no_gap (f : Facts) : eachLaw.gap f = false ∧ withPrecedence.gap f = false := by
  obtain ⟨a, b, c, d, e, g, h, i⟩ := f
  cases a <;> cases b <;> cases c <;> cases d <;> cases e <;> cases g <;> cases h <;> cases i <;>
    decide

theorem with_precedence_complete : Complete (withPrecedence.literal fun _ => True) :=
  Book.complete_of_no_gap _ _ fun f _ => (no_gap f).2

/-- Whenever Bowled or Caught is met, the three clauses leave exactly one dismissal. -/
theorem bowled_or_caught_settles (f : Facts) :
    (f.bowled || f.caught) = true → withPrecedence.conflict f = false := by
  obtain ⟨a, b, c, d, e, g, h, i⟩ := f
  cases a <;> cases b <;> cases c <;> cases d <;> cases e <;> cases g <;> cases h <;> cases i <;>
    decide

/-- The case in which exactly the Laws for `m` and `n` are met. -/
def only (m n : Method) : Facts :=
  ⟨m == .bowled || n == .bowled, m == .caught || n == .caught, m == .hitTwice || n == .hitTwice,
   m == .hitWicket || n == .hitWicket, m == .lbw || n == .lbw,
   m == .obstructing || n == .obstructing, m == .runOut || n == .runOut,
   m == .stumped || n == .stumped⟩

/-- The 28 pairs of different methods. -/
def pairs : List (Method × Method) :=
  methods.flatMap fun m => (methods.dropWhile (· != m)).tail.map fun n => (m, n)

/-- The pairs that still give two dismissals under a text. -/
def openPairs (b : Book Facts (Option Method)) : List (Method × Method) :=
  pairs.filter fun p => b.conflict (only p.1 p.2)

/-- **The three clauses order 14 of the 28 pairs.** Bowled against the seven others, Caught
against the six that remain, and Stumped against Run out. -/
theorem fourteen_pairs_ordered :
    pairs.length = 28 ∧ (openPairs eachLaw).length = 28 ∧ (openPairs withPrecedence).length = 14 := by
  decide

/-- The fourteen that the three clauses do not order are the pairs among Hit the ball twice,
Hit wicket, Leg before wicket, Obstructing the field, Run out and Stumped, without the pair of
Run out and Stumped. -/
theorem the_open_pairs :
    openPairs withPrecedence =
      [(.hitTwice, .hitWicket), (.hitTwice, .lbw), (.hitTwice, .obstructing), (.hitTwice, .runOut),
       (.hitTwice, .stumped), (.hitWicket, .lbw), (.hitWicket, .obstructing), (.hitWicket, .runOut),
       (.hitWicket, .stumped), (.lbw, .obstructing), (.lbw, .runOut), (.lbw, .stumped),
       (.obstructing, .runOut), (.obstructing, .stumped)] := by decide

end Cricket
