/-
Dodgeball. A player who is hit is out. A caught ball puts the thrower out and brings one
teammate of the catcher back. The first clause alone gives a game that ends. The second
clause makes a game that need not end, which is why the written rules add a time limit.
-/
import Rulebook.Goals

namespace Dodgeball
open Rulebook

structure Court where
  inA : Nat
  outA : Nat
  inB : Nat
  outB : Nat
  deriving DecidableEq, Repr

inductive Event where
  /-- A player of side A is hit. -/
  | hitA
  | hitB
  /-- Side A catches a throw. The thrower of side B is out and a player of side A returns. -/
  | catchA
  | catchB
  deriving DecidableEq, Repr

def play : Court → Event → Court → Prop
  | c, .hitA, c' => 0 < c.inA ∧ 0 < c.inB ∧ c' = ⟨c.inA - 1, c.outA + 1, c.inB, c.outB⟩
  | c, .hitB, c' => 0 < c.inA ∧ 0 < c.inB ∧ c' = ⟨c.inA, c.outA, c.inB - 1, c.outB + 1⟩
  | c, .catchA, c' => 0 < c.inA ∧ 0 < c.inB ∧
      ((0 < c.outA ∧ c' = ⟨c.inA + 1, c.outA - 1, c.inB - 1, c.outB + 1⟩) ∨
       (c.outA = 0 ∧ c' = ⟨c.inA, c.outA, c.inB - 1, c.outB + 1⟩))
  | c, .catchB, c' => 0 < c.inA ∧ 0 < c.inB ∧
      ((0 < c.outB ∧ c' = ⟨c.inA - 1, c.outA + 1, c.inB + 1, c.outB - 1⟩) ∨
       (c.outB = 0 ∧ c' = ⟨c.inA - 1, c.outA + 1, c.inB, c.outB⟩))

/-- The game with the catch rule. -/
def withCatch : Rules Court Event Court where
  yields := play
  ok _ := True

/-- The game with hits only. -/
def hitsOnly : Rules Court Event Court where
  yields c e c' := (e = .hitA ∨ e = .hitB) ∧ play c e c'
  ok _ := True

/-- The squads are conserved. Nobody joins or leaves a side. -/
theorem squads_conserved {c c' : Court} {e : Event} (h : play c e c') :
    c'.inA + c'.outA = c.inA + c.outA ∧ c'.inB + c'.outB = c.inB + c.outB := by
  cases e
  · obtain ⟨ha, hb, rfl⟩ := h
    refine ⟨?_, ?_⟩ <;> dsimp only <;> omega
  · obtain ⟨ha, hb, rfl⟩ := h
    refine ⟨?_, ?_⟩ <;> dsimp only <;> omega
  · obtain ⟨ha, hb, ⟨ho, rfl⟩ | ⟨ho, rfl⟩⟩ := h <;> refine ⟨?_, ?_⟩ <;> dsimp only <;> omega
  · obtain ⟨ha, hb, ⟨ho, rfl⟩ | ⟨ho, rfl⟩⟩ := h <;> refine ⟨?_, ?_⟩ <;> dsimp only <;> omega

/-- **Hits alone end the game**, within as many hits as there are players on court. -/
theorem hits_terminating : Terminating hitsOnly := by
  refine ⟨fun c => c.inA + c.inB, ?_⟩
  intro c e c' _ h
  obtain ⟨he, hp⟩ := h
  rcases he with rfl | rfl
  · obtain ⟨ha, hb, rfl⟩ := hp
    dsimp only
    omega
  · obtain ⟨ha, hb, rfl⟩ := hp
    dsimp only
    omega

/-- **The catch rule removes the end.** Two catches return the court to where it was. -/
theorem catch_not_terminating : ¬ Terminating withCatch := by
  intro ⟨clock, hc⟩
  have a := hc ⟨2, 0, 1, 1⟩ .catchB ⟨1, 1, 2, 0⟩ trivial
    ⟨by decide, by decide, Or.inl ⟨by decide, rfl⟩⟩
  have b := hc ⟨1, 1, 2, 0⟩ .catchA ⟨2, 0, 1, 1⟩ trivial
    ⟨by decide, by decide, Or.inl ⟨by decide, rfl⟩⟩
  omega

end Dodgeball
