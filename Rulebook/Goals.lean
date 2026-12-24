/-!
# What a rulebook should guarantee, as Lean statements

A rulebook is read here clause by clause, as a relation. That choice matters. A Lean function is
total and single-valued by construction, so writing rules as a function hides the two defects we
want to look for. A relation can have gaps (no clause fires) and conflicts (two clauses disagree),
and then "no gaps" and "no contradictions" become theorems to prove.

The first two goals are the completeness and consistency of normative systems (Alchourrón and
Bulygin 1971) and the coverage and disjointness checks of tabular requirements (Heitmeyer, Jeffords
and Labaw 1996). See `PRIOR_ART.md`.

No dependencies (no Mathlib).
-/

namespace Rulebook

/-- `yields s i o`: some clause, in situation `s` with input `i` (a move, or an official's finding of
fact), gives outcome `o`. `ok s` picks out the situations that make sense. -/
structure Rules (State Input Outcome : Type) where
  yields : State → Input → Outcome → Prop
  ok : State → Prop

variable {S I O : Type}

/-! ## Goals for any rulebook -/

/-- **1. No gaps.** Every sensible situation gets at least one ruling. -/
def Complete (r : Rules S I O) : Prop :=
  ∀ s i, r.ok s → ∃ o, r.yields s i o

/-- **2. No contradictions.** No situation gets two different rulings. -/
def Consistent (r : Rules S I O) : Prop :=
  ∀ s i o₁ o₂, r.ok s → r.yields s i o₁ → r.yields s i o₂ → o₁ = o₂

/-- **3. A referee can decide.** A computable procedure `f` gives exactly the rulings of the clauses. -/
def DecidedBy (r : Rules S I O) (f : S → I → O) : Prop :=
  ∀ s i o, r.ok s → (r.yields s i o ↔ o = f s i)

/-- A rulebook with a faithful procedure has no gaps and no contradictions. -/
theorem complete_and_consistent_of_decidedBy {r : Rules S I O} {f : S → I → O} (h : DecidedBy r f) :
    Complete r ∧ Consistent r := by
  constructor
  · intro s i hs; exact ⟨f s i, (h s i _ hs).mpr rfl⟩
  · intro s i o₁ o₂ hs h₁ h₂; rw [(h s i o₁ hs).mp h₁, (h s i o₂ hs).mp h₂]

/-! ## Goals for rules of play, where the outcome is the next situation -/

/-- **4. Play stays legal.** A sensible situation leads only to sensible situations. -/
def Safe (r : Rules S I S) : Prop :=
  ∀ s i s', r.ok s → r.yields s i s' → r.ok s'

/-- **5. The game ends.** Some count drops with every step, so play cannot go on forever. -/
def Terminating (r : Rules S I S) : Prop :=
  ∃ clock : S → Nat, ∀ s i s', r.ok s → r.yields s i s' → clock s' < clock s

/-! ## Goals about fairness, incentives and change -/

/-- **6. Fair.** Swapping the sides changes nothing but the labels. -/
def Symmetric (r : Rules S I O) (swapS : S → S) (swapI : I → I) (swapO : O → O) : Prop :=
  ∀ s i o, r.yields s i o → r.yields (swapS s) (swapI i) (swapO o)

/-- **7. No profitable foul.** Whatever an illegal input earns the side to move, some legal input
earns at least as much. `value` scores an outcome for that side. -/
def NoProfitableFoul (r : Rules S I O) (legal : S → I → Prop) (value : O → Int) : Prop :=
  ∀ s foul o, r.ok s → ¬ legal s foul → r.yields s foul o →
    ∃ i o', legal s i ∧ r.yields s i o' ∧ value o ≤ value o'

/-- **8. Stable under amendment.** A new edition agrees with the old one wherever `untouched` holds. -/
def AgreesOn (old new : Rules S I O) (untouched : S → I → Prop) : Prop :=
  ∀ s i o, untouched s i → (old.yields s i o ↔ new.yields s i o)

end Rulebook
