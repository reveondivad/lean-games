import Rulebook.Goals

/-!
# Rule logic. Tests on the clauses of a rulebook

`Rulebook.Goals` says what a rulebook should guarantee. This file holds the tests that find where
a text falls short. They are the fault classes that a formal check of statutes reports: two
clauses that rule differently on one case, a case that no clause rules on, a clause that can
never apply, a duty that no action can meet, and a ruling that the text leaves to an official.

A section of a rulebook is a list of clauses in the order of the text. Each clause has a test on
the facts and a ruling. Read on its own words, every clause that applies gives its ruling, so a
case can have two rulings or none. Read in order, the first clause that applies decides.

No dependencies (no Mathlib).
-/

namespace Rulebook

/-- One clause of a rule text: when it applies and what it rules. -/
structure Clause (F R : Type) where
  name : String
  applies : F → Bool
  ruling : R

/-- A section of a rulebook: its clauses in the order of the text. -/
abbrev Book (F R : Type) := List (Clause F R)

variable {F R : Type}

namespace Book

/-- Every clause on its own words. `ok` marks the cases that can occur. -/
def literal (b : Book F R) (ok : F → Prop) : Rules F Unit R where
  yields f _ r := ∃ c, c ∈ b ∧ c.applies f = true ∧ c.ruling = r
  ok := ok

/-- The clauses in order. The first one that applies decides. -/
def first (b : Book F R) (f : F) : Option R :=
  (b.find? fun c => c.applies f).map (·.ruling)

/-- **Gap.** No clause applies to the case `f`. -/
def gap (b : Book F R) (f : F) : Bool := b.all fun c => !c.applies f

/-- **Conflict.** Two clauses apply to the case `f` and rule differently. -/
def conflict [DecidableEq R] (b : Book F R) (f : F) : Bool :=
  b.any fun c => c.applies f && b.any fun d => d.applies f && decide (c.ruling ≠ d.ruling)

/-- **Dead clause.** The clauses that apply to none of the listed cases. -/
def dead (b : Book F R) (cases : List F) : List String :=
  (b.filter fun c => cases.all fun f => !c.applies f).map (·.name)

/-! ## What each test means for the relation -/

theorem two_rulings_of_conflict [DecidableEq R] (b : Book F R) (ok : F → Prop) (f : F)
    (h : b.conflict f = true) :
    ∃ r₁ r₂, r₁ ≠ r₂ ∧ (b.literal ok).yields f () r₁ ∧ (b.literal ok).yields f () r₂ := by
  simp only [conflict, List.any_eq_true, Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨c, hc, hca, d, hd, hda, hne⟩ := h
  exact ⟨c.ruling, d.ruling, hne, ⟨c, hc, hca, rfl⟩, ⟨d, hd, hda, rfl⟩⟩

/-- A case with a conflict refutes consistency. -/
theorem not_consistent_of_conflict [DecidableEq R] (b : Book F R) (ok : F → Prop) (f : F)
    (hok : ok f) (h : b.conflict f = true) : ¬ Consistent (b.literal ok) := by
  intro hc
  obtain ⟨r₁, r₂, hne, h₁, h₂⟩ := two_rulings_of_conflict b ok f h
  exact hne (hc f () r₁ r₂ hok h₁ h₂)

/-- No conflict on any case that can occur is consistency. -/
theorem consistent_of_no_conflict [DecidableEq R] (b : Book F R) (ok : F → Prop)
    (h : ∀ f, ok f → b.conflict f = false) : Consistent (b.literal ok) := by
  intro f _ r₁ r₂ hf h₁ h₂
  obtain ⟨c, hc, hca, e₁⟩ : ∃ c, c ∈ b ∧ c.applies f = true ∧ c.ruling = r₁ := h₁
  obtain ⟨d, hd, hda, e₂⟩ : ∃ c, c ∈ b ∧ c.applies f = true ∧ c.ruling = r₂ := h₂
  apply Classical.byContradiction
  intro hne
  have hcon : b.conflict f = true := by
    simp only [conflict, List.any_eq_true, Bool.and_eq_true, decide_eq_true_eq]
    exact ⟨c, hc, hca, d, hd, hda, by rw [e₁, e₂]; exact hne⟩
  rw [h f hf] at hcon
  cases hcon

theorem no_ruling_of_gap (b : Book F R) (ok : F → Prop) (f : F) (h : b.gap f = true) (r : R) :
    ¬ (b.literal ok).yields f () r := by
  intro hy
  obtain ⟨c, hc, hca, _⟩ : ∃ c, c ∈ b ∧ c.applies f = true ∧ c.ruling = r := hy
  simp only [gap, List.all_eq_true, Bool.not_eq_true'] at h
  rw [h c hc] at hca
  cases hca

/-- A case with a gap refutes completeness. -/
theorem not_complete_of_gap (b : Book F R) (ok : F → Prop) (f : F) (hok : ok f)
    (h : b.gap f = true) : ¬ Complete (b.literal ok) := by
  intro hc
  obtain ⟨r, hr⟩ := hc f () hok
  exact no_ruling_of_gap b ok f h r hr

theorem applies_of_no_gap (b : Book F R) (f : F) (h : b.gap f = false) :
    ∃ c, c ∈ b ∧ c.applies f = true := by
  apply Classical.byContradiction
  intro hno
  have hg : b.gap f = true := by
    simp only [gap, List.all_eq_true, Bool.not_eq_true']
    intro c hc
    cases hca : c.applies f
    · rfl
    · exact absurd ⟨c, hc, hca⟩ hno
  rw [h] at hg
  cases hg

/-- No gap on any case that can occur is completeness. -/
theorem complete_of_no_gap (b : Book F R) (ok : F → Prop) (h : ∀ f, ok f → b.gap f = false) :
    Complete (b.literal ok) := by
  intro f _ hf
  obtain ⟨c, hc, hca⟩ := applies_of_no_gap b f (h f hf)
  exact ⟨c.ruling, c, hc, hca, rfl⟩

/-- Where the clauses do not conflict, reading them in order changes nothing. -/
theorem first_of_yields [DecidableEq R] (b : Book F R) (ok : F → Prop) (f : F) (r : R)
    (hc : b.conflict f = false) (h : (b.literal ok).yields f () r) : b.first f = some r := by
  obtain ⟨c, hcb, hca, e⟩ : ∃ c, c ∈ b ∧ c.applies f = true ∧ c.ruling = r := h
  cases hfind : b.find? (fun c => c.applies f) with
  | none =>
    have hall := List.find?_eq_none.mp hfind c hcb
    exact absurd hca hall
  | some d =>
    have hd0 := List.find?_some hfind
    have hd : d.applies f = true := hd0
    have hdb : d ∈ b := List.mem_of_find?_eq_some hfind
    have hr : d.ruling = c.ruling := by
      apply Classical.byContradiction
      intro hne
      have hcon : b.conflict f = true := by
        simp only [conflict, List.any_eq_true, Bool.and_eq_true, decide_eq_true_eq]
        exact ⟨d, hdb, hd, c, hcb, hca, hne⟩
      rw [hc] at hcon
      cases hcon
    simp [first, hfind, hr, e]

theorem first_of_no_gap (b : Book F R) (f : F) (h : b.gap f = false) :
    ∃ r, b.first f = some r := by
  cases hfind : b.find? (fun c => c.applies f) with
  | none =>
    obtain ⟨c, hc, hca⟩ := applies_of_no_gap b f h
    exact absurd hca (List.find?_eq_none.mp hfind c hc)
  | some d => exact ⟨d.ruling, by simp [first, hfind]⟩

/-- **A referee can decide.** A text with no gap and no conflict is decided by its first
applicable clause. -/
theorem decidedBy [DecidableEq R] (b : Book F R) (ok : F → Prop) (d : R)
    (hg : ∀ f, ok f → b.gap f = false) (hc : ∀ f, ok f → b.conflict f = false) :
    DecidedBy (b.literal ok) (fun f _ => (b.first f).getD d) := by
  intro f _ r hf
  constructor
  · intro h
    show r = (b.first f).getD d
    rw [first_of_yields b ok f r (hc f hf) h]
    rfl
  · intro h
    have h' : r = (b.first f).getD d := h
    obtain ⟨r', hr'⟩ := complete_of_no_gap b ok hg f () hf
    have e := first_of_yields b ok f r' (hc f hf) hr'
    rw [e] at h'
    have : r = r' := h'
    rw [this]
    exact hr'

/-! ## Judgment. A last clause that hands the open cases to an official

Rulebooks close their gaps with a clause of this kind. An umpire rules on any point the rules do
not cover, a committee decides a situation the rules do not cover, a referee decides within the
spirit of the game. The official is a parameter here, so a theorem holds for every official. -/

/-- The text, and where it is silent the official `judge`. -/
def withJudge (b : Book F R) (judge : F → R) (f : F) : R := (b.first f).getD (judge f)

/-- Where the text rules, the official has no say. -/
theorem judge_bound_by_text (b : Book F R) (judge : F → R) (f : F) (r : R)
    (h : b.first f = some r) : b.withJudge judge f = r := by
  simp [withJudge, h]

/-- Two officials can differ only on a case where the text has a gap. -/
theorem officials_agree_outside_gaps (b : Book F R) (j₁ j₂ : F → R) (f : F)
    (h : b.gap f = false) : b.withJudge j₁ f = b.withJudge j₂ f := by
  obtain ⟨r, hr⟩ := first_of_no_gap b f h
  rw [judge_bound_by_text b j₁ f r hr, judge_bound_by_text b j₂ f r hr]

end Book

/-- The more serious of two offenses under a ranking that the text leaves to the official. -/
def moreSerious {α : Type} (rank : α → Nat) (a b : α) : α := if rank b ≤ rank a then a else b

/-- Whatever the ranking, exactly one of the two is punished. -/
theorem one_offense_punished {α : Type} (rank : α → Nat) (a b : α) :
    moreSerious rank a b = a ∨ moreSerious rank a b = b := by
  unfold moreSerious
  split
  · exact Or.inl rfl
  · exact Or.inr rfl

/-- Which one is punished depends on the ranking. Two officials who rank two different offenses
in opposite orders both follow the text and rule differently. -/
theorem ranking_decides {α : Type} [DecidableEq α] (a b : α) (h : a ≠ b) :
    ∃ rank₁ rank₂ : α → Nat, moreSerious rank₁ a b ≠ moreSerious rank₂ a b := by
  refine ⟨fun _ => 0, fun x => if x = b then 1 else 0, ?_⟩
  simp [moreSerious, h]

/-! ## Impossible mandates -/

variable {S I : Type}

/-- **Deadlock.** A situation that is not over and in which the rules accept no input. -/
def Stuck (r : Rules S I S) (over : S → Prop) (s : S) : Prop :=
  r.ok s ∧ ¬ over s ∧ ∀ i s', ¬ r.yields s i s'

/-- Some line of play from `s` reaches the end. -/
inductive CanEnd (r : Rules S I S) (over : S → Prop) : S → Prop
  | now {s : S} : over s → CanEnd r over s
  | later {s : S} {i : I} {s' : S} : r.yields s i s' → CanEnd r over s' → CanEnd r over s

/-! ## Cliffs -/

/-- What one more unit of the input changes in a score. -/
def jump (f : Nat → Int) (x : Nat) : Int := f (x + 1) - f x

end Rulebook
