# Rulebook: game rules as Lean 4 theorems, replayed against the record

We read an official rulebook clause by clause into Lean 4, prove what the rules guarantee, and then run the model against every play or hole in a public archive. The repository holds American football, golf and chess in depth, twenty-four more games, and one playbook. It needs Lean 4.35.0 and has no dependencies.

## Help finish the list

Twenty-seven rulebooks are in Lean so far. `GAMES.md` lists them beside 143 games that nobody has started, each with the body that publishes its rules and a public record that a replay could use. The target is every game with a written rule text, and Wikipedia's [list of sports](https://en.wikipedia.org/wiki/List_of_sports) shows how far that is. A new game can be one file and two theorems. `CONTRIBUTING.md` gives the four steps, and `Examples/RockPaperScissors.lean` is a worked example of 82 lines that builds with the repository.

## The eight goals

`Rulebook/Goals.lean` states eight properties a rulebook should have. Each one is a Lean definition, so "the rules have no contradictions" becomes a theorem to prove for a given game. The file models rules as a relation between a situation, an input and an outcome. A Lean function is total and single-valued by construction, and that would hide the two defects we most want to find.

Complete means every sensible situation gets a ruling. Consistent means no situation gets two. DecidedBy means a referee's procedure gives exactly the rulings of the clauses. Safe means legal play leads only to legal situations. Terminating means the game ends. Symmetric means swapping the sides changes only the labels. NoProfitableFoul means breaking a rule never beats the best legal play. AgreesOn means an amendment changes only what it meant to change.

## Where each goal stands

The table lists the theorem that settles each goal for each game. An entry in plain words means the goal is open or does not apply yet.

| Goal | Football (`Rulebook/FootballGoals.lean`) | Golf (`Rulebook/GolfGoals.lean`) | Chess (`Rulebook/ChessGoals.lean`) |
|---|---|---|---|
| 1. Complete | `prioritized_sound` for the ruling on a down | `verdict_sound` for the match verdict, `cut_sound` for the cut | `written_sound` for the ruling on a state |
| 2. Consistent | `literal_not_consistent` refutes the literal reading, `prioritized_sound` proves the repaired one | `verdict_sound`, `cut_sound` | `literal_not_consistent` shows the last sentence of Article 9.6.2 is necessary, `written_sound` proves the text as written, and `mate_never_repeats` shows Article 9.6.1 needs no such sentence |
| 3. DecidedBy | `prioritized_decidedBy` | `verdict_decidedBy`, `cut_decidedBy` | `written_decidedBy` for the ruling. Open for the moves, where the generator is the definition |
| 4. Safe | `scrimmage_safe`, `presnap_safe` | `matchPlay_safe` | `play_safe` |
| 5. Terminating | `series_terminating` for a series of downs. Open for a whole game, which needs the clock | `matchPlay_terminating` | `play_terminating` and `game_length`, with `play2009_not_terminating` for the Laws before 1 July 2014 |
| 6. Symmetric | `reachable_symmetric` for scoring | `matchPlay_symmetric`, and `cutLine_perm` for the cut | Tested and not proved. The reflection of each of 416,988 replayed positions has the reflected legal moves |
| 7. NoProfitableFoul | `offense_presnap_foul_never_gains`, for field position only. Open in general and known to fail once the clock or the kicking game counts | Does not apply yet. The model has no breaches of the Rules in it | Does not apply. Article 7.5.1 takes an illegal move back, so a foul leaves no outcome on the board |
| 8. AgreesOn | `prioritized_agreesOn` | `cutLine_mono` and `madeCut_of_smaller`, for the 2019 change from 70 to 65 | `amendment_agreesOn` for the 2014 amendment |

The football column carries the repository's first real finding. Rule 7-3-1(a) awards a new series when the ball is dead at or beyond the line to gain, and the definition of a touchdown fires on the same play. Lean proves that the two clauses, read literally, contradict each other on every touchdown. They become consistent once we add the priority every reader assumes, which is that a score ends the down. We read those articles through summaries, so the full text may state that priority somewhere we did not see.

## What else is proved

`Rulebook/Football.lean` gives every pair of point totals that can occur, in closed form. A team can hold exactly 1 point only against 6, or against 8 or more. `Rulebook/Golf.lean` gives every way a match can end. An 18-hole match has exactly 18 winning results, from 1 up to 10 and 8. `Rulebook/Chess.lean` holds the moves of Article 3 in 312 lines, and `Rulebook/ChessGoals.lean` proves that every game under the present Laws ends within 19,478 half-moves, a weaker number than the 17,697 known on paper. The Lean code holds 298 theorems in about 4,900 lines, replay runners included. It uses no `sorry` and rests only on Lean's three standard axioms.

## Replay against the archive

The football replay covers 1,648 games from 2021 to 23 December 2026. The model reproduces every final score from its scoring events. It gives the recorded next down, distance and spot on 185,639 of 186,007 runs and passes, and on 6,011 of 6,374 five-yard fouls before the snap. Nearly every difference is one yard, because the record keeps whole yards while the ball is spotted between yard lines.

The golf replay covers PGA TOUR hole-by-hole scores from 2021 to 2026. The model names all 1,928,053 hole scores as the record does. It matches the cut line at 211 of 212 tournaments with a cut, using each event's published rule, and the leaderboard total for 11,183 of 11,227 players. The replay also exposes defects in the archive. The Barracuda Championship rows for 2021 to 2024 carry impossible pars, and 22 leaderboard entries count playoff holes in the score to par while leaving them out of the stroke total.

The chess replay compares the model with the python-chess library on every position. The two agree on six standard test positions with 16,046,250 move sequences, on the first 4,000 Lichess games of January 2013, on the 100 games of the TCEC Season 29 Superfinal and on 300 seeded games of random legal play, which is 416,988 positions in all. Where the board alone decides the result, the archive agrees in 1,201 of 1,202 games. The exception records a mating move followed by a loss on time for the player who made it.

`results/` holds every count and every mismatch. `figures/` holds six figures and a table built from those files.

## Fourteen more games

Each of these has one file under `Rulebook/`, a few theorems, and a replay. `RESULTS.md` is the log of those replays and says what each one found.

| Game | Main theorems | Replayed against |
|---|---|---|
| Tennis | `fewer_points_can_win`, `play_not_terminating` | 3,671 charted matches |
| Baseball | `box_score_proves`, `written_rule_iff` | 422,387 team lines of game logs |
| Bridge | `score_bounds`, `every_trick_counts`, `amendment_agrees`, `old_sacrifice`, `new_sacrifice` | A reference library, 2,940 results |
| Darts | `three_dart_finishes`, `no_eight_dart_leg`, `nine_dart_leg`, `leg_not_terminating` | Brute force |
| Snooker | `maximum_break`, `maximum_with_free_ball` | An independent simulation |
| Riichi mahjong | `kiriage_agrees`, `han_monotone`, `tsumo_at_least_ron` | A reference library, 572 cells |
| Connect Four | `game_safe`, `game_terminating` | 67,557 archived positions |
| Othello | `filled_place`, `game_terminating` | 4,532 tournament games |
| Hex | `game_terminating` | An independent search |
| Go | `area_minus_territory`, `suicide_rules_differ` | 1,255 server games |
| Checkers | `capture_is_compulsory`, `game_not_terminating` | 22,621 archived games |
| Poker | Checked instances only, `categories_in_order` and `side_pot_example` | 10,011 hand histories |
| Shogi | `pawn_drop_squares`, `no_mate_by_pawn_drop`, `game_not_terminating` | 377 server games and 150 random games, against a reference library |
| Xiangqi | `horse_leg`, `cannon_needs_a_screen`, `generals_may_not_face`, `game_not_terminating` | 400 random games, against Fairy-Stockfish |

## Three global sports and an atlas

Basketball, soccer and cricket bring the count to twenty rulebooks. Each has one file under `Rulebook/` and a replay in `harness/global_replay.py`.

| Game | Main theorems | Replayed against |
|---|---|---|
| Basketball | `final_not_level`, `nba_not_terminating`, `four_periods_terminating` | 6,461 NBA games, seasons 2021 to 2025 |
| Soccer | `not_decided_before_six`, `sudden_death_not_terminating`, `three_points_handed_out` | 36 penalty shootouts and nine league seasons in the StatsBomb open data |
| Cricket | `fair_only_terminating`, `innings_not_terminating`, `tie_iff` | 6,227 T20 and one-day internationals from Cricsheet |

`Rulebook/Atlas.lean` states two theorems across rulebooks. `play_need_not_end` collects ten rule sets in which play need not end, and `play_must_end` collects eight in which it must. Both use the one definition of `Terminating` in `Rulebook/Goals.lean`.

Three scripts compare the rulebooks and draw the figures of the paper.

`harness/atlas.py` reads thirteen traits from the Lean source of each rulebook, clusters the rulebooks on them, and draws the trait map and six logic trees in one grammar. Its log is `results/atlas/summary.txt`.

`harness/loops.py` measures in the archives the loops that Lean proves need not end. A tennis game at deuce returns to deuce with a chance of 0.46. A baseball game in extra innings needed another inning with a chance of 0.55 before 2020 and 0.28 since the placed runner. Its log is `results/loops/summary.txt`.

`harness/figures.py` draws every comparison on one page, with the share of damaged inputs that each one flags, and four rule changes measured on recorded play.

## Editions, codes and short rulebooks

Seven more games bring the count to twenty-seven. They serve a comparison of rulebooks: one rule over time, one game under several codes, and games whose whole rulebook is one clause.

| File | What it models | Main theorems |
|---|---|---|
| `Kickoff.lean` | Eight codes of the kickoff: six NFL editions from 1994 to 2025, college and high school | `every_amendment_bites`, `amendment_2023_is_narrow`, `nfl_2023_is_the_college_rule` |
| `FootballHalf.lean` | A half as a clock and a count of plays | `half_bound` (at most 3T plays), `bound_attained`, `no_bound_with_fouls` |
| `FootballCodes.lean` | Quarter length and overtime in the NFL, college and high school codes | `nfl_regular_terminating`, `until_decided_not_terminating` |
| `OldChess.lean` | The counsellor and the elephant of chess before the reform | `alfil_reaches_eight`, `elephants_never_meet`, `reform_mobility` |
| `Scorecard.lean` | The ten point must system and the decision of three judges | `decision_symmetric`, `decision_ignores_order`, `more_rounds_can_lose` |
| `Boxing.lean` | London Prize Ring, Queensberry to a finish, a set distance | `two_editions`, `fifteen_to_twelve` |
| `MMA.lean` | No time limit, and the Unified Rules | `two_editions`, `at_most_25_minutes` |
| `Racing.lean`, `FormulaOne.lean`, `DroneRacing.lean` | Distance and time limits, the lap count, six scales of points, a heat of three laps | `laps_exceed`, `two_wins_or_three_seconds`, `two_ways_to_end` |
| `Tag.lean`, `Dodgeball.lean`, `Life.lean` | The shortest rulebooks | `tag_not_terminating`, `catch_not_terminating`, `glider_moves` |

`Rulebook/Atlas.lean` gains `the_edition_decides_the_ending`. For nine games one rulebook lets play run without end and another ends it.

`harness/editions_replay.py` replays three archives. Every NFL kickoff from 2009 to 2026 runs under every edition of the rule, and the edition in force explains the most kickoffs in all 18 seasons. Every Formula 1 result since 1950 runs under every scale of points. Every UFC bout is checked against its time format and every decision against its three cards. `harness/figures_editions.py` draws the four figures of that study. The logs are `results/kickoff`, `results/half`, `results/overtime`, `results/f1` and `results/mma`.

## Rule logic

`Rulebook/Logic.lean` turns the first two goals into tests on the clauses of a rule text. A section of a rulebook is a list of clauses in the order of the text, each with a test on the facts and a ruling. A gap is a case that no clause rules on. A conflict is a case on which two clauses rule differently. The file also defines a dead clause, a stuck situation, a line of play that can end, an official who rules where the text is silent, and the jump in a score for one more unit of play. These are the fault classes that a formal check of statutes reports, asked of a rulebook.

Each text is read twice, once without one of its clauses and once with it. If the first reading has a fault and the second has none, that clause carries the rule.

| File | Rule text | What Lean proves |
|---|---|---|
| `Eligibility.lean` | Football, who may be first to touch a forward pass | The articles read alone conflict. With one exception applied, each of 64 cases has one ruling. One word, legally, separates two items. Two amendments change one case each (`articles_alone_conflict`, `sound`, `the_word_legally_matters`, `amendment_2016_is_narrow`) |
| `CricketLogic.lean` | The eight methods of dismissal | Read one Law at a time, a ball can give two dismissals. Laws 32.2, 33.5 and 39.1.2 order 14 of the 28 pairs (`each_law_not_consistent`, `fourteen_pairs_ordered`) |
| `DartsLogic.lean` | Two texts of the bust rule | The short text has a gap and strands a player on a score of 1. The full text has neither fault (`short_strands`, `full_safe`, `full_can_end`) |
| `BaseballLogic.lean` | The third strike | Three clauses give each of eight cases one ruling, and every clause decides a case (`sound`, `every_clause_live`) |
| `ScorecardLogic.lean` | The six results by decision | Complete and consistent if two judges means exactly two. One set of cards is named twice if it means at least two (`exactly_two_decides`, `at_least_two_not_consistent`) |
| `LifeLogic.lean` | The four sentences of Life | Eight of 18 cases have no sentence, and the default that an empty cell stays empty gives the rule (`sentences_gaps`, `default_gives_the_rule`) |
| `ChessLogic.lean` | No legal move, and check | A position with no legal move has a result. A pinned piece gives check, so attack does not depend on legality (`no_deadlock`, `pinned_piece_gives_check`) |
| `OthelloLogic.lean` | No legal move | A player without a move passes, or the game is over (`no_deadlock`) |
| `BridgeLogic.lean` | The scoring table | The trick that makes the contract is worth 120 to 3,380 points, any other trick at least 20 (`the_line_is_a_cliff`) |

`Rulebook/Atlas.lean` gains `the_fine_print_carries_the_rule`, which pairs the two readings for football, chess, cricket and darts, and `what_the_texts_leave_open`.

`harness/logic_replay.py` checks two consequences of rule logic on archives. All 86,083 dismissals in 6,357 international cricket matches use a method that Laws 21.18 and 22.9 allow on the umpire's call. One delivery in the record carries two dismissals, which the dead ball Law excludes. The football record marks 22,739 of 22,741 touchdowns from scrimmage as first downs too. `harness/logic_audit.py` writes the audit of eight tests on fifteen rule texts to `results/logic/audit.tsv` and draws the figure. It stops if a theorem it names is not in the source.

`Eligibility.lean` is the worked example of the whole process, from rule text to archive. `harness/logic_replay.py` with the study `eligibility` runs it on the football record of 2009 to 2026. The record says on 12,723 plays that a player reports as eligible. Of 121 catches by a player with an ineligible number that stood, the model rules 72 legal by a report or a tip, and the record gives no reason for the other 49. From the number of the player alone the model gives the yards of 91 of 95 enforced fouls for illegal touching, and the amendment of 2016 shows as a clean break. `harness/figures_edge.py` draws the figure, and the log is `results/eligibility/summary.txt`.

## From rulebook to playbook

A rulebook says what is legal. A playbook says what to choose. `Rulebook/Playbook.lean` takes one play caller's card for football through the same steps as a rule text. The card has twelve offense plays, twelve defense calls that are each drawn against one play, one IF line for every play and call, and a header with a menu of three for each of six situations.

What carries over from the rulebook work. The header read as a rule text has gaps and conflicts (`header_gaps`, `header_conflict`), and the red zone menu takes one play from each third down menu (`red_zone_shares_one_play`). Fourteen of eighteen counters leave the menu of their situation. Of sixteen ways to align the four receivers, nine are legal and four keep all four eligible, and a slot covered by his wideout costs five yards on the Bubble Screen. A screen block two yards downfield is a foul before the throw and legal after the catch, a condition the card does not state.

What is new. The two sides of the card claim 24 of 144 matchups and never the same one. The defense's IF line answers the offense's counter on seven plays of twelve. One red zone call answers no red zone play. When both sides follow their IF lines on every snap, the offense repeats with period six after at most five snaps and the defense with period two after at most two (`offense_repeats`, `defense_repeats`). From three plays the defense's call answers the offense's play forever, and from the other nine it never does from the third snap on (`three_stay_in_step`, `nine_part_ways`).

`harness/playbook_replay.py` tests the card on 632,882 snaps of 2009 to 2026. The header leaves 27.7% of snaps with no menu and puts 7.9% on two. Advice holds on average, so each test is a difference of means with a 95% interval from resampled games. Of 24 claims that the record can see, it supports nine, contradicts three and shows no clear difference on twelve. The first and ten menu leans to the run, and a dropback earns 0.143 expected points more there. Screens draw offensive pass interference or an ineligible player downfield once in 55 plays, against once in 215 for other pass plays. The findings rest on one example card, read from an image, and on the plays of a whole league.

The 50 files of `Rulebook/` now hold 419 theorems with no `sorry`.

## Build and run

```
lake build
python3 harness/football_replay.py <dir with pbp_YYYY.csv.gz> .lake/build/bin/football-replay results/football
python3 harness/golf_replay.py <dir with holes_YYYY.rds and leaderboards_YYYY.rds> .lake/build/bin/golf-replay results/golf
python3 harness/chess_replay.py .lake/build/bin/chess-replay results/chess --random 300 <lichess.pgn> <tcec.pgn>
python3 harness/games_replay.py .lake/build/bin/games-replay results <game> [data files]
python3 harness/global_replay.py .lake/build/bin/games-replay results <basketball|cricket|soccer> <data dir>
python3 harness/loops.py results <tennis points csv> <retrosheet clone> paper/figures/fig_loops.png
python3 harness/atlas.py Rulebook results paper/figures/fig_atlas.png paper/figures/fig_trees.png
python3 harness/figures.py results paper/figures/fig_overview.png paper/figures/fig_rules.png
python3 harness/editions_replay.py .lake/build/bin/games-replay results <football|mma|f1> <data dir>
python3 harness/figures_editions.py results paper/figures
python3 harness/logic_replay.py .lake/build/bin/games-replay results <cricket|football|eligibility> <data dir>
python3 harness/figures_edge.py results paper/figures/fig_edge.png
python3 harness/logic_audit.py . results paper/figures/fig_logic.png
python3 harness/playbook_replay.py .lake/build/bin/games-replay results <dir with pbp_YYYY.csv.gz> <dir with part_YYYY.csv.gz, ftn_YYYY.csv, players.csv>
python3 harness/figures_playbook.py results paper/figures/fig_playbook_logic.png paper/figures/fig_playbook_record.png
python3 figures/src/make_figures.py . figures
```

Football play-by-play comes from the nflverse releases at https://github.com/nflverse/nflverse-data/releases/tag/pbp, saved as `pbp_YYYY.csv.gz`. The playbook study also reads the releases `pbp_participation`, `ftn_charting` and `players` from the same repository. The participation files are cut to twelve columns and saved as `part_YYYY.csv.gz`, and the charting files are saved as `ftn_YYYY.csv`. That harness needs pandas and numpy. Golf scores come from the golfastr releases at https://github.com/array-carpenter/golfastr/releases. The football harness uses only the Python standard library. The golf harness needs pandas and pyreadr. The figure script needs matplotlib. Chess games come from the Lichess open database at https://database.lichess.org/ and the TCEC archive at https://github.com/TCEC-Chess/tcecgames, and the chess harness needs the `chess` package.

## What is not here yet

Football has no clock, kicks, turnovers, live-ball fouls or overtime, and it works in whole yards. Golf takes strokes per hole as inputs, so nothing here says how a stroke or a penalty arises, and match play has theorems with no archive behind them. Chess has no clock, no draws by claim or agreement, and no second statement of Article 3 proved equal to the move generator. The fourteen later games are thinner than the first three, and `RESULTS.md` says where. `COMPARISON.md` sets the Lean chess model beside six other notations for the same rules.

## Prior art

`PRIOR_ART.md` surveys earlier work. Every piece of this repository has a precedent, from the goals to the replay method.

## License

The repository is released under CC0 1.0, a dedication to the public domain. The text is in `LICENSE`. The archives that the harness reads are not part of the repository, and each keeps its own license.

## Paper

The folder `paper/` holds the manuscript "Rulebooks as Theorems, Archives as Tests" as a Word file and a PDF preview, with its sources. The text is in `paper/paper.md`, the tables in `paper/tables.py`, the reference list in `paper/refs.py` and the figures in `paper/figures/`. Running `python3 tables.py`, `python3 refs.py` and `node build.js rulebook-lean-paper.docx` inside the folder rebuilds the Word file. The builder numbers citations in order of first use and reports any citation without a reference and any reference without a citation.

The paper adds one check that the earlier log did not have. Each replay is rerun with one damaged input per item, by setting `FAULT=1` before `harness/games_replay.py`, to see whether the comparison notices. Twelve of fifteen replays flag between 96.7% and 100% of the damaged items. Snooker flags 71.7% and Hex 3.6%, so agreement on the random Hex boards is a weak test.

## What a deviation changes

`harness/impact.py` weighs the differences that the replays found and replays three archives under an older or an alternative rule. Its output is `results/impact/summary.txt`. A whole-yard football model is a yard off on 697 rulings and changes the down on 32. The golf cut at 65 and ties sends home 706 players whom the old cut at 70 kept, across 179 tournaments. In 45 of 4,000 human chess games a player could have claimed a draw by repetition and played on, and 11 of those players lost. The tennis and baseball replays in `harness/games_replay.py` report the size of their own deviations.
