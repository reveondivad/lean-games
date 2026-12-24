/-
Tag, the shortest rulebook here. One clause: the player who is it tags another player, who
becomes it. Two playground variants add one clause each. In elimination tag a tagged player
is out. In freeze tag a tagged player stands still until a free player thaws them.
-/
import Rulebook.Goals

namespace Tag
open Rulebook

/-- Tag with `n` players. The state is the player who is it. -/
def tag (n : Nat) : Rules Nat Nat Nat where
  yields it p it' := p < n ∧ p ≠ it ∧ it' = p
  ok it := it < n

/-- Someone in the game is always it. -/
theorem tag_safe (n : Nat) : Safe (tag n) := by
  intro it p it' _ h
  obtain ⟨hp, _, rfl⟩ := h
  exact hp

/-- **Tag has no end.** With two players or more the rule names no last tag. -/
theorem tag_not_terminating (n : Nat) (h : 2 ≤ n) : ¬ Terminating (tag n) := by
  intro ⟨clock, hc⟩
  have a := hc 0 1 1 (by show 0 < n; omega) ⟨by omega, by decide, rfl⟩
  have b := hc 1 0 0 (by show 1 < n; omega) ⟨by omega, by decide, rfl⟩
  omega

/-- Elimination tag. The state is the number of runners left, and a tag removes one. -/
def elimination : Rules Nat Unit Nat where
  yields left _ left' := 0 < left ∧ left' = left - 1
  ok _ := True

/-- **Elimination tag ends**, after as many tags as there are runners. -/
theorem elimination_terminating : Terminating elimination := by
  refine ⟨fun left => left, ?_⟩
  intro left _ left' _ h
  obtain ⟨hl, rfl⟩ := h
  show left - 1 < left
  omega

structure Freeze where
  free : Nat
  frozen : Nat
  deriving DecidableEq, Repr

inductive Act where
  | tag | thaw
  deriving DecidableEq, Repr

def freezeStep : Freeze → Act → Freeze → Prop
  | g, .tag, g' => 0 < g.free ∧ g' = ⟨g.free - 1, g.frozen + 1⟩
  | g, .thaw, g' => 0 < g.free ∧ 0 < g.frozen ∧ g' = ⟨g.free + 1, g.frozen - 1⟩

/-- Freeze tag. A tag freezes a runner, and a free runner can thaw a frozen one. -/
def freeze : Rules Freeze Act Freeze where
  yields := freezeStep
  ok _ := True

/-- The runners are conserved. Free and frozen together never change. -/
theorem runners_conserved {g g' : Freeze} {a : Act} (h : freezeStep g a g') :
    g'.free + g'.frozen = g.free + g.frozen := by
  cases a
  · obtain ⟨h1, rfl⟩ := h
    dsimp only
    omega
  · obtain ⟨h1, h2, rfl⟩ := h
    dsimp only
    omega

/-- **Freeze tag need not end.** One clause that undoes a tag is enough. -/
theorem freeze_not_terminating : ¬ Terminating freeze := by
  intro ⟨clock, hc⟩
  have a := hc ⟨2, 0⟩ .tag ⟨1, 1⟩ trivial ⟨by decide, rfl⟩
  have b := hc ⟨1, 1⟩ .thaw ⟨2, 0⟩ trivial ⟨by decide, by decide, rfl⟩
  omega

end Tag
