/-
The goals of `Rulebook/Goals.lean` asked of chess.

  Complete, Consistent, DecidedBy   the rulings of Articles 5.1.1, 5.2.1 and 9.6.2
  Safe                              no legal move leaves the mover's king to be captured
  Terminating                       every game ends, with a bound on its length
  AgreesOn                          what the 2014 amendment changed and what it left alone

Two results are about the wording of the Laws. The last sentence of Article 9.6.2 is
necessary, because without it two clauses rule differently on one position. Article 9.6.1
carries no such sentence and needs none, because a checkmate cannot be a repetition.
-/
import Rulebook.Goals
import Rulebook.Chess

namespace Chess
open Rulebook

/-! ## Reading and writing squares -/

theorem size_put (b : Board) (i : Nat) (v : Option Piece) : (put b i v).size = b.size := by
  simp [put]

theorem pieceAt_put (b : Board) (i j : Nat) (v : Option Piece) :
    pieceAt (put b i v) j = if j = i ∧ i < b.size then v else pieceAt b j := by
  unfold pieceAt put
  rw [Array.getElem?_setIfInBounds]
  by_cases h : i = j
  · subst h
    by_cases hi : i < b.size <;> simp [hi]
  · have h' : ¬ j = i := fun e => h e.symm
    simp [h, h']

theorem pieceAt_some_lt {b : Board} {i : Nat} {pc : Piece} (h : pieceAt b i = some pc) :
    i < b.size := by
  unfold pieceAt at h
  by_cases hi : i < b.size
  · exact hi
  · have e : b[i]? = none := Array.getElem?_eq_none (Nat.le_of_not_lt hi)
    rw [e] at h
    simp at h

/-! ## A quantity that every pawn move and every capture makes smaller

A pawn weighs one more than the number of ranks between it and promotion. Every other
piece weighs one. A capture removes weight, a pawn advance removes weight, and a promotion
trades a pawn of weight two for a piece of weight one. -/

def weight (i : Nat) : Option Piece → Nat
  | none => 0
  | some pc =>
    if pc.kind = .pawn then (if pc.color = .white then 8 - i / 8 else i / 8 + 1) else 1

def sumTo (f : Nat → Nat) : Nat → Nat
  | 0 => 0
  | n + 1 => sumTo f n + f n

def material (b : Board) : Nat := sumTo (fun i => weight i (pieceAt b i)) 64

theorem sumTo_congr {f g : Nat → Nat} : ∀ n, (∀ j, j < n → g j = f j) → sumTo g n = sumTo f n
  | 0, _ => rfl
  | n + 1, h => by
    simp only [sumTo]
    rw [sumTo_congr n (fun j hj => h j (Nat.lt_succ_of_lt hj)), h n (Nat.lt_succ_self n)]

theorem sumTo_update {f g : Nat → Nat} {i : Nat} :
    ∀ n, i < n → (∀ j, j ≠ i → g j = f j) → sumTo g n + f i = sumTo f n + g i
  | 0, hi, _ => absurd hi (Nat.not_lt_zero i)
  | n + 1, hi, h => by
    simp only [sumTo]
    by_cases e : i = n
    · have hc := sumTo_congr (f := f) (g := g) n (fun j hj => h j (by omega))
      have e1 : f i = f n := by rw [e]
      have e2 : g i = g n := by rw [e]
      omega
    · have h1 := sumTo_update n (by omega) h
      have h2 := h n (fun e' => e e'.symm)
      omega

theorem weight_none (i : Nat) : weight i none = 0 := rfl

theorem weight_pos {i : Nat} (hi : i < 64) (pc : Piece) : 1 ≤ weight i (some pc) := by
  simp only [weight]
  split
  · split <;> omega
  · exact Nat.le_refl 1

theorem weight_nonpawn {i : Nat} {pc : Piece} (h : pc.kind ≠ .pawn) : weight i (some pc) = 1 := by
  simp [weight, h]

theorem weight_row {i j : Nat} (h : i / 8 = j / 8) (x : Option Piece) : weight i x = weight j x := by
  cases x with
  | none => rfl
  | some pc => simp only [weight, h]

theorem material_put (b : Board) (hb : b.size = 64) (i : Nat) (hi : i < 64) (v : Option Piece) :
    material (put b i v) + weight i (pieceAt b i) = material b + weight i v := by
  have hv : pieceAt (put b i v) i = v := by
    rw [pieceAt_put, ite_eq_left ⟨rfl, by omega⟩]
  have h := sumTo_update (f := fun j => weight j (pieceAt b j))
    (g := fun j => weight j (pieceAt (put b i v) j)) (i := i) 64 hi
    (fun j hj => by
      show weight j (pieceAt (put b i v) j) = weight j (pieceAt b j)
      rw [pieceAt_put, ite_eq_right (fun hc => hj hc.1)])
  unfold material
  rw [show weight i v = weight i (pieceAt (put b i v) i) by rw [hv]]
  exact h

theorem material_put_far (b : Board) (hb : b.size = 64) (i : Nat) (hi : 64 ≤ i)
    (v : Option Piece) : material (put b i v) = material b := by
  unfold material
  apply sumTo_congr
  intro j _
  show weight j (pieceAt (put b i v) j) = weight j (pieceAt b j)
  rw [pieceAt_put, ite_eq_right (fun hc => by have h1 := hc.2; have h2 := hb; omega)]

theorem material_put_none_le (b : Board) (hb : b.size = 64) (i : Nat) :
    material (put b i none) ≤ material b := by
  by_cases hi : i < 64
  · have h := material_put b hb i hi none
    have e := weight_none i
    omega
  · rw [material_put_far b hb i (by omega)]
    exact Nat.le_refl _

theorem size_afterEp (b : Board) (flag : Bool) (v : Nat) : (afterEp b flag v).size = b.size := by
  unfold afterEp
  split
  · exact size_put ..
  · rfl

theorem material_afterEp_le (b : Board) (hb : b.size = 64) (flag : Bool) (v : Nat) :
    material (afterEp b flag v) ≤ material b := by
  unfold afterEp
  split
  · exact material_put_none_le b hb v
  · exact Nat.le_refl _

theorem size_relocate (b : Board) (a c : Nat) : (relocate b a c).size = b.size := by
  unfold relocate
  rw [size_put, size_put]

theorem material_relocate_le (b : Board) (hb : b.size = 64) (a c : Nat) (h : a / 8 = c / 8) :
    material (relocate b a c) ≤ material b := by
  unfold relocate
  have hs : (put b a none).size = 64 := by rw [size_put]; exact hb
  by_cases ha : a < 64
  · have hc : c < 64 := by omega
    have h1 := material_put b hb a ha none
    have h2 := material_put (put b a none) hs c hc (pieceAt b a)
    have e0 := weight_none a
    have e : weight c (pieceAt b a) = weight a (pieceAt b a) := weight_row h.symm _
    omega
  · have hc : 64 ≤ c := by omega
    rw [material_put_far _ hs c hc, material_put_far b hb a (by omega)]
    exact Nat.le_refl _

theorem size_afterCastle (b : Board) (k : Bool) (s d : Nat) :
    (afterCastle b k s d).size = b.size := by
  unfold afterCastle
  split
  · exact size_relocate ..
  · split
    · exact size_relocate ..
    · rfl

theorem material_afterCastle_le (b : Board) (hb : b.size = 64) (k : Bool) (s d : Nat) :
    material (afterCastle b k s d) ≤ material b := by
  unfold afterCastle
  split
  · exact material_relocate_le b hb _ _ (by omega)
  · split
    · exact material_relocate_le b hb _ _ (by omega)
    · exact Nat.le_refl _

theorem size_boardAfter (b : Board) (ep : Option Nat) (m : Move) (pc : Piece) :
    (boardAfter b ep m pc).size = b.size := by
  unfold boardAfter
  rw [size_afterCastle, size_put, size_afterEp, size_put]

theorem size_step (p : Position) (m : Move) : (step p m).board.size = p.board.size := by
  unfold step
  split
  · rfl
  · exact size_boardAfter ..

/-- A pawn moves toward its promotion rank (Article 3.7.1). -/
def forward (c : Color) (src dst : Nat) : Prop :=
  if c = .white then src / 8 < dst / 8 else dst / 8 < src / 8

theorem weight_forward {c : Color} {src dst : Nat} (hd : dst < 64) (h : forward c src dst)
    (k : Kind) : weight dst (some ⟨c, k⟩) < weight src (some ⟨c, .pawn⟩) := by
  cases c
  · have h' : src / 8 < dst / 8 := by simpa [forward] using h
    have e1 : weight src (some ⟨.white, .pawn⟩) = 8 - src / 8 := by simp [weight]
    by_cases hk : k = .pawn
    · have e2 : weight dst (some ⟨.white, k⟩) = 8 - dst / 8 := by simp [weight, hk]
      omega
    · have e2 : weight dst (some ⟨.white, k⟩) = 1 := by simp [weight, hk]
      omega
  · have h' : dst / 8 < src / 8 := by simpa [forward] using h
    have e1 : weight src (some ⟨.black, .pawn⟩) = src / 8 + 1 := by simp [weight]
    by_cases hk : k = .pawn
    · have e2 : weight dst (some ⟨.black, k⟩) = dst / 8 + 1 := by simp [weight, hk]
      omega
    · have e2 : weight dst (some ⟨.black, k⟩) = 1 := by simp [weight, hk]
      omega

theorem weight_placed {pc : Piece} {src dst : Nat} (hk : pc.kind = .pawn) (hd : dst < 64)
    (h : forward pc.color src dst) (promo : Option Kind) :
    weight dst (some (placedPiece pc promo)) < weight src (some pc) := by
  cases pc with
  | mk c k0 =>
    have e : k0 = .pawn := hk
    subst e
    cases promo with
    | none => exact weight_forward hd h .pawn
    | some k =>
      have e : placedPiece ⟨c, .pawn⟩ (some k) = ⟨c, k⟩ := by simp [placedPiece]
      rw [e]
      exact weight_forward hd h k

theorem placedPiece_other (pc : Piece) (promo : Option Kind) (h : pc.kind ≠ .pawn) :
    placedPiece pc promo = pc := by
  cases promo <;> simp [placedPiece, h]

/-- The accounting for one move. Either weight leaves the board, or nothing changes and
the move is neither a pawn move nor a capture. -/
theorem material_boardAfter (b : Board) (hb : b.size = 64) (ep : Option Nat) (m : Move)
    (pc : Piece) (hsrc : pieceAt b m.src = some pc)
    (hpawn : pc.kind = .pawn → m.dst < 64 ∧ forward pc.color m.src m.dst) :
    material (boardAfter b ep m pc) < material b ∨
      (material (boardAfter b ep m pc) = material b ∧ pc.kind ≠ .pawn ∧
        pieceAt (put b m.src none) m.dst = none) := by
  have hs : m.src < 64 := by have := pieceAt_some_lt hsrc; omega
  have hb0 : (put b m.src none).size = 64 := by rw [size_put]; exact hb
  have h0 := material_put b hb m.src hs none
  rw [hsrc] at h0
  have w0 := weight_none m.src
  by_cases hk : pc.kind = .pawn
  · obtain ⟨hd, hf⟩ := hpawn hk
    generalize hfl : epFlag b ep m pc = fl
    have hb1 : (afterEp (put b m.src none) fl (m.src / 8 * 8 + m.dst % 8)).size = 64 := by
      rw [size_afterEp]; exact hb0
    have h1 := material_afterEp_le (put b m.src none) hb0 fl (m.src / 8 * 8 + m.dst % 8)
    have h2 := material_put _ hb1 m.dst hd (some (placedPiece pc m.promo))
    have hb2 : (put (afterEp (put b m.src none) fl (m.src / 8 * 8 + m.dst % 8)) m.dst
        (some (placedPiece pc m.promo))).size = 64 := by rw [size_put]; exact hb1
    have h3 := material_afterCastle_le _ hb2 (pc.kind == .king) m.src m.dst
    have hw := weight_placed (src := m.src) hk hd hf m.promo
    left
    unfold boardAfter
    rw [hfl]
    omega
  · have hfl : epFlag b ep m pc = false := by simp [epFlag, hk]
    have hpl : placedPiece pc m.promo = pc := placedPiece_other pc m.promo hk
    have hba : boardAfter b ep m pc =
        afterCastle (put (put b m.src none) m.dst (some pc)) (pc.kind == .king) m.src m.dst := by
      unfold boardAfter
      rw [hfl, hpl]
      simp [afterEp]
    rw [hba]
    have hb2 : (put (put b m.src none) m.dst (some pc)).size = 64 := by rw [size_put]; exact hb0
    have h3 := material_afterCastle_le _ hb2 (pc.kind == .king) m.src m.dst
    have w1 : weight m.src (some pc) = 1 := weight_nonpawn hk
    by_cases hd : m.dst < 64
    · have h2 := material_put _ hb0 m.dst hd (some pc)
      have w2 : weight m.dst (some pc) = 1 := weight_nonpawn hk
      cases hc : pieceAt (put b m.src none) m.dst with
      | none =>
        rw [hc] at h2
        have w3 := weight_none m.dst
        have hle := Nat.le_trans h3
          (show material (put (put b m.src none) m.dst (some pc)) ≤ material b by omega)
        rcases Nat.lt_or_eq_of_le hle with h | h
        · exact Or.inl h
        · exact Or.inr ⟨h, hk, rfl⟩
      | some q =>
        rw [hc] at h2
        have w3 := weight_pos hd q
        left
        omega
    · have e := material_put_far _ hb0 m.dst (by omega) (some pc)
      left
      omega

/-! ## What the move generator guarantees about pawns -/

theorem pawnCands_white :
    ∀ i, i < 64 → ∀ x ∈ pawnCands .white i, x.1 < 64 ∧ i / 8 < x.1 / 8 := by decide +kernel

theorem pawnCands_black :
    ∀ i, i < 64 → ∀ x ∈ pawnCands .black i, x.1 < 64 ∧ x.1 / 8 < i / 8 := by decide +kernel

theorem pawnTargets_forward {b : Board} {c : Color} {ep : Option Nat} {i t : Nat} (hi : i < 64)
    (h : t ∈ pawnTargets b c ep i) : t < 64 ∧ forward c i t := by
  unfold pawnTargets at h
  rw [List.mem_map] at h
  obtain ⟨x, hx, rfl⟩ := h
  have hx' := (List.mem_filter.mp hx).1
  cases c
  · have h := pawnCands_white i hi x hx'
    exact ⟨h.1, by simpa [forward] using h.2⟩
  · have h := pawnCands_black i hi x hx'
    exact ⟨h.1, by simpa [forward] using h.2⟩

theorem mem_pawnMoves {b : Board} {c : Color} {ep : Option Nat} {i : Nat} {m : Move}
    (h : m ∈ pawnMoves b c ep i) : m.src = i ∧ m.dst ∈ pawnTargets b c ep i := by
  unfold pawnMoves at h
  simp only [List.mem_flatMap] at h
  obtain ⟨t, ht, hm⟩ := h
  split at hm
  · rw [List.mem_map] at hm
    obtain ⟨k, _, rfl⟩ := hm
    exact ⟨rfl, ht⟩
  · rw [List.mem_singleton] at hm
    subst hm
    exact ⟨rfl, ht⟩

theorem pieceMoves_pawn {b : Board} {ep : Option Nat} {i : Nat} {pc : Piece}
    (h : pc.kind = .pawn) : pieceMoves b ep i pc = pawnMoves b pc.color ep i := by
  simp [pieceMoves, h]

theorem mem_pieceMoves_src {b : Board} {ep : Option Nat} {i : Nat} {pc : Piece} {m : Move}
    (h : m ∈ pieceMoves b ep i pc) : m.src = i := by
  unfold pieceMoves at h
  split at h
  · exact (mem_pawnMoves h).1
  · rw [List.mem_map] at h
    obtain ⟨t, _, rfl⟩ := h
    rfl

theorem basic_pawn_forward {b : Board} {c : Color} {ep : Option Nat} {m : Move} {pc : Piece}
    (hm : m ∈ basicMoves b c ep) (hsrc : pieceAt b m.src = some pc) (hk : pc.kind = .pawn) :
    m.dst < 64 ∧ forward pc.color m.src m.dst := by
  unfold basicMoves at hm
  simp only [List.mem_flatMap, List.mem_range] at hm
  obtain ⟨i, hi, hmi⟩ := hm
  unfold movesAt at hmi
  split at hmi
  · next pc' hat =>
    split at hmi
    · have hs := mem_pieceMoves_src hmi
      subst hs
      rw [hat] at hsrc
      have e : pc' = pc := Option.some.inj hsrc
      subst e
      rw [pieceMoves_pawn hk] at hmi
      exact pawnTargets_forward hi (mem_pawnMoves hmi).2
    · simp at hmi
  · simp at hmi

theorem castle_src_king {p : Position} {m : Move} (h : m ∈ castleMoves p) :
    ∃ c, pieceAt p.board m.src = some ⟨c, .king⟩ := by
  unfold castleMoves at h
  split at h
  · rcases List.mem_append.mp h with h | h
    · split at h
      · next hc =>
        rw [List.mem_singleton] at h
        subst h
        exact ⟨.white, hc.2.1⟩
      · simp at h
    · split at h
      · next hc =>
        rw [List.mem_singleton] at h
        subst h
        exact ⟨.white, hc.2.1⟩
      · simp at h
  · rcases List.mem_append.mp h with h | h
    · split at h
      · next hc =>
        rw [List.mem_singleton] at h
        subst h
        exact ⟨.black, hc.2.1⟩
      · simp at h
    · split at h
      · next hc =>
        rw [List.mem_singleton] at h
        subst h
        exact ⟨.black, hc.2.1⟩
      · simp at h

theorem legal_pawn_forward {p : Position} {m : Move} {pc : Piece} (hm : m ∈ legalMoves p)
    (hsrc : pieceAt p.board m.src = some pc) (hk : pc.kind = .pawn) :
    m.dst < 64 ∧ forward pc.color m.src m.dst := by
  have hm' := (List.mem_filter.mp hm).1
  rcases List.mem_append.mp hm' with h | h
  · exact basic_pawn_forward h hsrc hk
  · obtain ⟨c, hc⟩ := castle_src_king h
    rw [hsrc] at hc
    have e : pc = ⟨c, .king⟩ := Option.some.inj hc
    rw [e] at hk
    exact absurd hk (by simp)

/-! ## Safe and Terminating -/

/-- Play under a ruling. A move is made only while the ruling says the game is open. -/
def play (ruling : State → Result) : Rules State Move State where
  yields s m s' := ruling s = .open ∧ m ∈ legalMoves s.pos ∧ s' = s.step m
  ok s := s.pos.board.size = 64 ∧ exposed s.pos = false

/-- Article 3.9.2. After a legal move the mover's king cannot be captured. -/
theorem play_safe (ruling : State → Result) : Safe (play ruling) := by
  intro s m s' hok h
  have h' : ruling s = .open ∧ m ∈ legalMoves s.pos ∧ s' = s.step m := h
  have hok' : s.pos.board.size = 64 ∧ exposed s.pos = false := hok
  obtain ⟨_, hm, hs⟩ := h'
  subst hs
  show (step s.pos m).board.size = 64 ∧ exposed (step s.pos m) = false
  refine ⟨by rw [size_step]; exact hok'.1, ?_⟩
  have hf := (List.mem_filter.mp hm).2
  simpa using hf

/-- The quantity that falls with every move of an open game. -/
def measure (s : State) : Nat := 151 * material s.pos.board + (150 - s.clock)

theorem step_measure (s : State) (hsize : s.pos.board.size = 64) (hopen : result s = .open)
    (m : Move) (hm : m ∈ legalMoves s.pos) : measure (s.step m) < measure s := by
  have hclock : s.clock < 150 := by
    unfold result at hopen
    split at hopen
    · cases hopen
    · split at hopen
      · cases hopen
      · split at hopen
        · cases hopen
        · omega
  show 151 * material (step s.pos m).board + (150 - (if zeroing s.pos m then 0 else s.clock + 1))
    < 151 * material s.pos.board + (150 - s.clock)
  cases hsrc : pieceAt s.pos.board m.src with
  | none =>
    have e1 : (step s.pos m).board = s.pos.board := by unfold step; rw [hsrc]
    have e2 : zeroing s.pos m = false := by unfold zeroing; rw [hsrc]
    rw [e1, e2, ite_eq_right Bool.false_ne_true]
    omega
  | some pc =>
    have e1 : (step s.pos m).board = boardAfter s.pos.board s.pos.ep m pc := by
      unfold step; rw [hsrc]
    have hz : zeroing s.pos m =
        (pc.kind == .pawn || (pieceAt (put s.pos.board m.src none) m.dst).isSome) := by
      unfold zeroing; rw [hsrc]
    rw [e1]
    rcases material_boardAfter s.pos.board hsize s.pos.ep m pc hsrc
        (legal_pawn_forward hm hsrc) with h | ⟨h, hk, hc⟩
    · split <;> omega
    · have e2 : zeroing s.pos m = false := by rw [hz, hc]; simp [hk]
      rw [e2, ite_eq_right Bool.false_ne_true, h]
      omega

/-- Every game played under the present Laws ends. -/
theorem play_terminating : Terminating (play result) := by
  refine ⟨measure, ?_⟩
  intro s m s' hok h
  have h' : result s = .open ∧ m ∈ legalMoves s.pos ∧ s' = s.step m := h
  have hok' : s.pos.board.size = 64 ∧ exposed s.pos = false := hok
  obtain ⟨hopen, hm, hs⟩ := h'
  subst hs
  exact step_measure s hok'.1 hopen m hm

/-- `n` moves lead from `s` to `t`, each made while the game was open. -/
inductive Plays (s : State) : Nat → State → Prop
  | refl : Plays s 0 s
  | next {t : State} {n : Nat} (m : Move) :
      Plays s n t → result t = .open → m ∈ legalMoves t.pos → Plays s (n + 1) (t.step m)

theorem plays_bound {s t : State} {n : Nat} (h : Plays s n t) (hs : s.pos.board.size = 64) :
    t.pos.board.size = 64 ∧ n + measure t ≤ measure s := by
  induction h with
  | refl => exact ⟨hs, by omega⟩
  | next m _ hopen hm ih =>
    obtain ⟨h1, h2⟩ := ih
    have h3 := step_measure _ h1 hopen m hm
    refine ⟨?_, by omega⟩
    show (step _ m).board.size = 64
    rw [size_step]
    exact h1

/-- No game from the initial position lasts more than 19,478 half-moves. The true maximum
is lower. The point is that a bound exists and follows from the Laws alone. -/
theorem game_length {t : State} {n : Nat} (h : Plays start n t) : n ≤ 19478 := by
  have h1 := (plays_bound h (by decide +kernel)).2
  have e : measure start = 19478 := by decide +kernel
  omega

/-! ## Complete, Consistent, DecidedBy. The rulings -/

/-- The clauses with Article 9.6.2 cut off after its first sentence. -/
inductive Literal : State → Result → Prop
  | checkmate (s : State) : mated s.pos = true → Literal s (.win s.pos.turn.other)
  | stalemate (s : State) : stalemated s.pos = true → Literal s .draw
  | seventyFive (s : State) : 150 ≤ s.clock → Literal s .draw
  | open (s : State) :
      mated s.pos = false → stalemated s.pos = false → s.clock < 150 → Literal s .open

/-- The clauses as written. The last sentence of 9.6.2 gives checkmate precedence. -/
inductive Written : State → Result → Prop
  | checkmate (s : State) : mated s.pos = true → Written s (.win s.pos.turn.other)
  | stalemate (s : State) : stalemated s.pos = true → Written s .draw
  | seventyFive (s : State) : 150 ≤ s.clock → mated s.pos = false → Written s .draw
  | open (s : State) :
      mated s.pos = false → stalemated s.pos = false → s.clock < 150 → Written s .open

def literalRules : Rules State Unit Result := ⟨fun s _ o => Literal s o, fun _ => True⟩
def writtenRules : Rules State Unit Result := ⟨fun s _ o => Written s o, fun _ => True⟩

def boardOf (l : List (Nat × Piece)) : Board :=
  l.foldl (fun b x => put b x.1 (some x.2)) (List.replicate 64 none).toArray

/-- Black king a8, white king b6, white queen b7, Black to move. -/
def matePos : Position :=
  ⟨boardOf [(56, ⟨.black, .king⟩), (41, ⟨.white, .king⟩), (49, ⟨.white, .queen⟩)],
    .black, false, false, false, false, none⟩

theorem matePos_mated : mated matePos = true := by decide +kernel

/-- Without the last sentence of 9.6.2, a mate on the 75th quiet move is both won and drawn. -/
theorem literal_not_consistent : ¬ Consistent literalRules := by
  intro h
  have h1 : Literal ⟨matePos, 150⟩ (.win .white) := Literal.checkmate ⟨matePos, 150⟩ matePos_mated
  have h2 : Literal ⟨matePos, 150⟩ .draw := Literal.seventyFive ⟨matePos, 150⟩ (Nat.le_refl 150)
  have e : Result.win .white = Result.draw := h ⟨matePos, 150⟩ () _ _ trivial h1 h2
  cases e

theorem mated_stalemated (p : Position) (h : stalemated p = true) : mated p = false := by
  unfold mated
  unfold stalemated at h
  cases hc : inCheck p
  · simp
  · simp [hc] at h

/-- With the sentence, the clauses give exactly one ruling on every state. -/
theorem written_decidedBy : DecidedBy writtenRules (fun s _ => result s) := by
  intro s _ o _
  show Written s o ↔ o = result s
  unfold result
  constructor
  · intro h
    cases h with
    | checkmate hm => rw [ite_eq_left hm]
    | stalemate hs =>
      rw [ite_eq_right (by rw [mated_stalemated _ hs]; exact Bool.false_ne_true), ite_eq_left hs]
    | seventyFive hc hm =>
      rw [ite_eq_right (by rw [hm]; exact Bool.false_ne_true)]
      simp [hc]
    | «open» hm hs hc =>
      rw [ite_eq_right (by rw [hm]; exact Bool.false_ne_true),
        ite_eq_right (by rw [hs]; exact Bool.false_ne_true), ite_eq_right (by omega)]
  · intro h
    subst h
    by_cases hm : mated s.pos = true
    · rw [ite_eq_left hm]
      exact .checkmate s hm
    · rw [ite_eq_right hm]
      have hm' : mated s.pos = false := by simpa using hm
      by_cases hs : stalemated s.pos = true
      · rw [ite_eq_left hs]
        exact .stalemate s hs
      · rw [ite_eq_right hs]
        have hs' : stalemated s.pos = false := by simpa using hs
        by_cases hc : 150 ≤ s.clock
        · rw [ite_eq_left hc]
          exact .seventyFive s hc hm'
        · rw [ite_eq_right hc]
          exact .open s hm' hs' (by omega)

theorem written_sound : Complete writtenRules ∧ Consistent writtenRules :=
  complete_and_consistent_of_decidedBy written_decidedBy

/-! ## Article 9.6.1 needs no precedence sentence -/

/-- Article 9.2.3. The same player has the move, the same pieces stand on the same squares
and the possible moves are the same, castling rights included. -/
def Same (p q : Position) : Prop :=
  p.turn = q.turn ∧ p.board = q.board ∧ p.wk = q.wk ∧ p.wq = q.wq ∧ p.bk = q.bk ∧
    p.bq = q.bq ∧ legalMoves p = legalMoves q

theorem mated_of_same {p q : Position} (h : Same p q) : mated p = mated q := by
  obtain ⟨ht, hb, _, _, _, _, hl⟩ := h
  unfold mated inCheck
  rw [ht, hb, hl]

/-- A game record, latest state first. Every state that was played from was still open. -/
inductive Record : List State → Prop
  | start (s : State) : Record [s]
  | move (s : State) (m : Move) (rest : List State) :
      Record (s :: rest) → result s = .open → m ∈ legalMoves s.pos →
      Record (s.step m :: s :: rest)

theorem record_earlier_open {l : List State} (h : Record l) :
    ∀ t ∈ l.tail, result t = .open := by
  induction h with
  | start s =>
    intro t ht
    simp at ht
  | move s m rest _ hopen _ ih =>
    intro t ht
    have ht' : t = s ∨ t ∈ rest := by simpa using ht
    rcases ht' with rfl | ht'
    · exact hopen
    · exact ih t (by simpa using ht')

/-- A checkmated position has not occurred earlier in the game, so it is never the fifth
occurrence of anything. Checkmate and the fivefold draw cannot fall on the same move. -/
theorem mate_never_repeats {s : State} {rest : List State} (h : Record (s :: rest))
    (hm : mated s.pos = true) : ∀ t ∈ rest, ¬ Same t.pos s.pos := by
  intro t ht hsame
  have hopen := record_earlier_open h t (by simpa using ht)
  have hmt : mated t.pos = true := by rw [mated_of_same hsame]; exact hm
  unfold result at hopen
  rw [ite_eq_left hmt] at hopen
  cases hopen

/-! ## AgreesOn. The amendment of 1 July 2014 -/

/-- The ruling before 1 July 2014, when a quiet series of any length drew only on a claim. -/
def result2009 (s : State) : Result :=
  if mated s.pos then .win s.pos.turn.other
  else if stalemated s.pos then .draw
  else .open

def rules2009 : Rules State Unit Result := ⟨fun s _ o => o = result2009 s, fun _ => True⟩
def rules2014 : Rules State Unit Result := ⟨fun s _ o => o = result s, fun _ => True⟩

/-- The amendment changes no ruling on a state whose count is below 150 half-moves. -/
theorem amendment_agreesOn : AgreesOn rules2009 rules2014 (fun s _ => s.clock < 150) := by
  intro s _ o h
  show o = result2009 s ↔ o = result s
  have e : result s = result2009 s := by
    by_cases hm : mated s.pos = true
    · simp [result, result2009, hm]
    · by_cases hs : stalemated s.pos = true
      · simp [result, result2009, hm, hs]
      · have hc : ¬ 150 ≤ s.clock := by omega
        simp [result, result2009, hm, hs, hc]
  rw [e]

/-! ## What the amendment bought. Before it, a game without claims need not end -/

/-- White king g1 and rook b1, Black king g8 and rook c8, White to move. -/
def loopPos : Position :=
  ⟨boardOf [(6, ⟨.white, .king⟩), (1, ⟨.white, .rook⟩), (62, ⟨.black, .king⟩),
      (58, ⟨.black, .rook⟩)], .white, false, false, false, false, none⟩

/-- A legal move that neither ends the game nor is a pawn move or a capture. -/
def OpenStep (p : Position) (m : Move) : Prop :=
  p.board.size = 64 ∧ exposed p = false ∧ mated p = false ∧ stalemated p = false ∧
    m ∈ legalMoves p ∧ zeroing p m = false

instance (p : Position) (m : Move) : Decidable (OpenStep p m) := by
  unfold OpenStep
  infer_instance

theorem loop1 : OpenStep loopPos ⟨6, 7, none⟩ := by decide +kernel

theorem loop2 : OpenStep (step loopPos ⟨6, 7, none⟩) ⟨62, 63, none⟩ := by decide +kernel

theorem loop3 : OpenStep (step (step loopPos ⟨6, 7, none⟩) ⟨62, 63, none⟩) ⟨7, 6, none⟩ := by
  decide +kernel

theorem loop4 :
    OpenStep (step (step (step loopPos ⟨6, 7, none⟩) ⟨62, 63, none⟩) ⟨7, 6, none⟩)
      ⟨63, 62, none⟩ := by decide +kernel

theorem loop_closes :
    step (step (step (step loopPos ⟨6, 7, none⟩) ⟨62, 63, none⟩) ⟨7, 6, none⟩) ⟨63, 62, none⟩
      = loopPos := by decide +kernel

theorem old_step {clock : State → Nat}
    (h : ∀ s i s', (play result2009).ok s → (play result2009).yields s i s' → clock s' < clock s)
    {p : Position} {m : Move} (hp : OpenStep p m) (c d : Nat) (hd : d = c + 1) :
    clock ⟨step p m, d⟩ < clock ⟨p, c⟩ := by
  obtain ⟨hsz, hex, hmate, hstale, hm, hz⟩ := hp
  subst hd
  apply h ⟨p, c⟩ m ⟨step p m, c + 1⟩
  · show p.board.size = 64 ∧ exposed p = false
    exact ⟨hsz, hex⟩
  · show result2009 ⟨p, c⟩ = .open ∧ m ∈ legalMoves p ∧
      (⟨step p m, c + 1⟩ : State) = State.step ⟨p, c⟩ m
    refine ⟨by simp [result2009, hmate, hstale], hm, by simp [State.step, hz]⟩

/-- Under the Laws in force before 1 July 2014, play without claims can go on forever.
The two kings step aside and back, and the count that nobody enforces grows without limit. -/
theorem play2009_not_terminating : ¬ Terminating (play result2009) := by
  intro ⟨clock, h⟩
  have cyc : ∀ c, clock ⟨loopPos, c + 4⟩ < clock ⟨loopPos, c⟩ := by
    intro c
    have a1 := old_step h loop1 c (c + 1) rfl
    have a2 := old_step h loop2 (c + 1) (c + 2) rfl
    have a3 := old_step h loop3 (c + 2) (c + 3) rfl
    have a4 := old_step h loop4 (c + 3) (c + 4) rfl
    rw [loop_closes] at a4
    omega
  have down : ∀ n, clock ⟨loopPos, 4 * n⟩ + n ≤ clock ⟨loopPos, 0⟩ := by
    intro n
    induction n with
    | zero => exact Nat.le_refl _
    | succ k ih =>
      have h1 := cyc (4 * k)
      have e : 4 * (k + 1) = 4 * k + 4 := by omega
      rw [e]
      omega
  have h2 := down (clock ⟨loopPos, 0⟩ + 1)
  omega

/-! ## Article 5.2.2. The dead position, stated and not computed -/

inductive Reach (p : Position) : Position → Prop
  | refl : Reach p p
  | next {q : Position} (m : Move) : Reach p q → m ∈ legalMoves q → Reach p (step q m)

/-- Neither player can checkmate by any series of legal moves. This quantifies over every
continuation, so it is a proposition here and not a function. -/
def Dead (p : Position) : Prop := ∀ q, Reach p q → mated q = false

theorem reach_after {p q : Position} {m : Move} (hm : m ∈ legalMoves p)
    (h : Reach (step p m) q) : Reach p q := by
  induction h with
  | refl => exact .next m .refl hm
  | next m' _ hm' ih => exact .next m' ih hm'

/-- A dead position stays dead whatever is played. -/
theorem dead_step {p : Position} {m : Move} (h : Dead p) (hm : m ∈ legalMoves p) :
    Dead (step p m) :=
  fun q hq => h q (reach_after hm hq)

end Chess
