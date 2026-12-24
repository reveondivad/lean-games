# Seven ways to write down chess, and what each one can do

Chess joins football and golf in this repository. It is also the game that other people have written down most often, which makes it the right place to ask what Lean adds. We put seven notations for the same rules side by side and ask of each what it can run and what it can prove.

The rules are the FIDE Laws of Chess that take effect on 1 January 2023 [47]. The Lean version is `Rulebook/Chess.lean`, and its theorems are in `Rulebook/ChessGoals.lean`.

## The seven notations

| Notation | Size for chess | Plays a game | Proves a claim about every position | How a quiet game is made to stop | Dead position, Article 5.2.2 |
|---|---|---|---|---|---|
| The Laws in English [47] | Articles 3, 5 and 9 | No | No | Article 9.6 | Stated |
| python-chess 2.0.0, a Python library [50] | 5,000 lines in its core file | Yes | No | Tests for the 75-move and fivefold draws of Article 9.6 | Approximated by a test for too little material |
| Game Description Language, `chess.kif` [15, 51] | 1,342 lines, 160 rules | Yes | No | A counter stops play at step 201 | Absent |
| Ludii, `Chess.lud` [17, 52] | 207 lines | Yes | No | A draw when a counter reads 99 | Absent |
| Isabelle/HOL, king and rook against king [21, 22] | About 12,000 lines | Yes | Yes | Repetition and the fifty-move rule are left out | Outside its scope |
| Chess.lean, an earlier Lean 4 library [23, 53] | 1,711 lines | Yes | Yes, forced wins from given positions | No draw rules | Absent |
| This repository | 312 lines of rules, 727 lines of proof | Yes | Yes | The 75-move rule of Article 9.6.2, with a proof that it is enough | Stated as a proposition and not computed |

We measured the sizes from one file of each project on 23 December 2026. The Game Description Language, or GDL, is the Stanford notation that lets a general game player receive rules it has never seen. Ludii is a newer system with the same aim, and its chess file is short because boards, pieces and sliding moves are built into the language.

## One rule in every notation

Take the rule that says when a game is over. The Laws spread it across three articles. Checkmate wins, stalemate draws, and since 2014 a long quiet stretch draws without anyone asking. The Python library offers one method for each test and leaves the caller to combine them. The GDL file declares the game over when a step counter reads 201 or when the player to move is stuck. The Ludii file tests for checkmate and then draws when the mover has no move or a counter reads 99.

Those three programs stop a quiet game at three different points, and only one of the three numbers is in the Laws. The reason is practical. A general game player needs every game to be finite, so the author of a description adds a limit by hand. The Laws themselves had no such limit until 1 July 2014.

In Lean the ruling is one function of four lines, `result`. What Lean adds comes after the function.

## What only a proof assistant does

A program can test a rule on the positions someone feeds it. A proof assistant can settle the rule for all positions, including the ones nobody thought to try. Four results in `ChessGoals.lean` are of that kind.

Every game ends. The theorem `play_terminating` shows that each legal move lowers a single number built from the pieces on the board and the quiet-move count. The theorem `game_length` turns that into a bound of 19,478 half-moves from the initial position. The sharp answer is 17,697, argued on paper in a preprint of August 2026 [45], and an earlier web calculation gives the same figure as 8,848.5 moves [46]. Our number is weaker. Its merit is that the Lean kernel checks it against the same model that the replay tests.

Before 2014 no bound existed. The theorem `play2009_not_terminating` shows that play under the 2009 Laws [49] can go on forever when neither player claims a draw. Two kings step aside and back while the count that nobody enforces grows. This is an old observation with classical constructions behind it [45]. A discussion among Lean users cites it as the reason chess does not fit a library of terminating games [27, 28]. Here the old fact and the 2014 repair are both theorems about one model, and `amendment_agreesOn` adds that the repair changes no ruling on a state with a count below 150.

The wording of the Laws is exactly as tight as it needs to be. Article 9.6.2 ends with a sentence that gives checkmate precedence over the 75-move draw. The theorem `literal_not_consistent` shows the sentence is necessary. Without it, a mate delivered on the last quiet move is both a win and a draw. Article 9.6.1, the fivefold repetition draw, has no such sentence. The theorem `mate_never_repeats` shows it needs none, because a checkmated position cannot have occurred earlier in the same game. In football we found a conflict that the rulebook leaves to convention. In chess the drafters wrote the fix, and wrote it only where it was needed.

A rule can be stated without being computed. Article 5.2.2 ends the game when neither side can ever give checkmate. That sentence ranges over every possible continuation. The Python library replaces it with a test for too little material, and the two game description files leave it out. Lean states it as written, as the proposition `Dead`, and proves that a dead position stays dead after any move. We do not compute it.

None of the other executable notations can state these four results. They can run samples.

## What a proof assistant does worse

Lean is slower. Counting the 4,865,609 five-move sequences from the initial position takes our model 31.0 seconds and python-chess 7.0 seconds on the same machine. We wrote the model so that the kernel can evaluate it, with lists and plain recursion, and it pays for that.

Lean costs more per rule. We spend 727 lines of proof on 312 lines of rules, and the Isabelle endgame work runs to about 12,000 lines [21]. The Ludii file is 207 lines.

Lean serves fewer readers and fewer programs. An arbiter reads the Laws and a programmer reads Python. A GDL or Ludii description is an input that any general player can load. Our model serves only itself.

A proof also holds for the model and for nothing else. A proof about a wrong model is worthless, so the model has to be tested like any other program. That reverses the usual roles. The unverified library referees the verified one.

## What the replay found

The harness replays every position through Lean and through python-chess and compares the set of legal moves, the next position with its counters, and the final ruling. It also reflects each position top to bottom with the colors swapped and checks that the legal moves reflect with it.

On six standard test positions the model counts 16,046,250 move sequences. python-chess counts the same, and so do the published tables. The games follow.

| Set | Games | Positions | Identical to python-chess |
|---|---|---|---|
| Lichess, first 4,000 rated games of January 2013 [54] | 4,000 | 262,516 | 4,000 of 4,000 |
| TCEC Season 29 Superfinal, engine games from 2026 [55] | 100 | 18,554 | 100 of 100 |
| Random legal play, seeded | 300 | 135,918 | 300 of 300 |

The reflection test fails on none of the 416,988 positions. The random games matter because real games almost never reach the automatic draws. They end in 217 draws by the 75-move rule, 2 by fivefold repetition, 26 stalemates and 55 checkmates.

The archives also record a result, and for 1,202 games the board alone decides it. The record agrees in 1,201. The exception is Lichess game `fn42iwjc`. Its last recorded move is Black giving checkmate, and its recorded result is a win for White on time. Under Article 5.1.1 a checkmate ends the game at once. The record does not say how both can hold. One reading is that the server ruled the clock had run out and still kept the move. Our model has no clock, so we class this as a clock ruling after a mating move and leave it there.

## Earlier comparisons

We are not the first to set notations for chess side by side. Janičić, Marić and Maliković take one conjecture about the king and rook endgame through a C program, a constraint solver and Isabelle/HOL, and report that the proof assistant alone could express the central theorem [22]. They say that they leave out repetition and the fifty-move rule. Others have treated the same endgame in Coq [43] and verified chess endgame databases in HOL [20]. A Coq project verifies a generator of such tables for two-player games [44]. A dissertation from around 1979 axiomatizes the rules of chess in first-order logic to solve a puzzle about how a position arose [56]. The earlier Lean library proves forced wins from set positions. Its position type carries no castling rights and its own description calls it incomplete [23, 53].

Those projects study a strategy or an endgame. Ours studies the rulebook, which is why the results above concern endings, amendments and wording. We searched for an earlier machine-checked proof that chess ends under the 75-move rule and for one that the 2009 Laws allow endless play. We found neither, and we may have missed one.

## Limits

The move generator is the definition of a legal move. We have not written Article 3 a second time as a declarative relation and proved the two equal, which is what the DecidedBy goal asks for at the level of moves. Agreement with python-chess on every replayed position stands in for that proof.

The model has no clock, no touch-move rule, no draw by agreement and none of the draws that need a claim. Fivefold repetition is in the replay runner and in `mate_never_repeats`, and it is not part of `result`. Because the real Laws end some games earlier than the model does, the bound of 19,478 still holds for real play. Symmetry between the colors is tested on every replayed position and not proved. Our account of each other system rests on the single file we read.

Reference numbers point to `PRIOR_ART.md`.
