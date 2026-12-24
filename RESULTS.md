# Results log, 23 December 2026

This log covers the fourteen games added today. Football, golf and chess keep their own
summaries under `results/`. Each game below has a Lean model in `Rulebook/`, theorems in the
same file, and a replay through `Replay/Games.lean` driven by `harness/games_replay.py`.

An archive is a public record of real play. A reference is an independent program. We say
which one each model was compared with, because agreement with a reference shows that two
programs agree and agreement with an archive shows that the model fits what happened.

| Game | Compared with | Size | Outcome |
|---|---|---|---|
| Tennis | Archive, Match Charting Project, men's points of the 2020s | 3,671 matches, 603,190 points | 3,655 matches reproduced point for point |
| Baseball | Archive, Retrosheet game logs 1871 to 2026 | 422,387 team lines | 419,399 balance under the scorer's check as written, 422,117 once placed runners are counted |
| Connect Four | Archive, UCI Connect-4 data set | 67,557 positions | Reproduced exactly |
| Othello | Archive, WTHOR tournament base 2021 to 2023 | 4,532 games, 271,244 moves | Every move legal and every final count equal |
| Go | Archive, KGS records of April 2019, with the sgfmill board as reference | 1,255 games, 234,980 stones | Every final board and area score identical |
| Checkers | Archive, Open Checkers Archive 2.0 | 22,621 games, 1,158,096 moves | Every recorded move legal |
| Poker | Archive, PHH hand histories | 10,011 hands | 10,003 finishing stacks identical |
| Shogi | Archive, floodgate server records of 1 January 2024, with python-shogi as reference | 377 games and 150 random games, 83,551 positions | Every position identical, and all 22 repetition draws confirmed |
| Bridge | Reference, the endplay library | 2,940 results | Identical |
| Riichi mahjong | Reference, the mahjong library | 572 table cells | Identical |
| Darts | Reference, brute force | 200 targets | Identical |
| Snooker | Reference, an independent simulation | 20,000 breaks | Identical |
| Hex | Reference, an independent search | 6,000 boards | Identical |
| Xiangqi | Reference, Fairy-Stockfish | 400 random games, 76,341 positions | Identical |

## What the runs found

Lean corrected us on bridge. We wrote down 2,980 as the highest score, the redoubled grand
slam, and the kernel refused the theorem. The highest score is 3,160, for one notrump
redoubled and vulnerable with all thirteen tricks. The endplay library agrees.

The 2020 extra-inning rule breaks the scorer's proof of a box score. That check says a
team's plate appearances equal its runs, its runners left on base and the putouts against
it. A runner placed on second base never batted, so the check comes out short. It fails on
2,720 team lines of the 2020s. With placed runners counted, 30,948 of 30,950 balance. The other two lines belong to one eight-inning game of 16 August 2020 that the log lists as a single game. From
1930 to 2019 one line in 326,688 fails. Before 1930 the logs hold 267 lines that do not
balance. The 2026 edition of the Official Baseball Rules prints Rule 9.03(c) without the placed
runner. The softball scoring rules in the NCAA scorebook already add the tie-breaker runner
to the same check.

A tennis match can be won with fewer points, and it happens. The theorem builds a match
won 48 points to 56. In the archive 200 of 3,596 completed matches went to the player who
won fewer points. Of the 16 matches the model does not reproduce, 13 are NextGen Finals
played under other rules and 3 look like charting slips. Another 16 are listed with the
wrong match length and reproduce once it is corrected.

The Connect Four data set carries a convention its description does not state. The model
reaches 184,275 positions in eight moves. The archive's 67,557 are exactly the positions in
which neither player has an immediate win, with one position kept from each left-right
mirror pair.

The poker record loses a chip. In eight split pots the recorded stacks sum to one chip less
than they started with. The model pays out every chip in all 10,011 hands.

Go showed nothing irregular in this sample. No game has a suicide, an immediate ko
recapture or a repeated position, so the rule sets that differ on those points would all
have accepted every game.

Shogi and xiangqi count their opening move trees correctly. The model finds 30, 900, 25,470
and 719,731 move sequences of one to four moves in shogi, and 44, 1,920, 79,666 and
3,290,240 in xiangqi. Those are the published figures. In shogi the model matches the
python-shogi library on every position of 377 server games, 4,065,520 legal moves in all,
and the forty pieces stay accounted for through every drop and capture. The server ended 22
of those games as repetition draws. The model sees a fourth occurrence of the position at
the end of each one.

## What ends and what need not

Lean proves that Connect Four ends within 42 moves, Othello within 60 placements and Hex
within n squared. It proves the opposite for three games as modeled. A tennis game can
return to deuce forever, a darts leg can be missed forever, and two checkers kings can
shuffle forever. The same shuffle is a theorem for shogi and for xiangqi, whose moves alone
never force an end. Shogi ends by its repetition rule and xiangqi by rules on repetition
that differ between federations. Chess was in this second group until 2014.

## Where a game is thin

Poker has checked instances and a replay and no general theorem yet. The Go scoring theorem
assumes that stones on the board equal stones placed less stones lost, which holds in all
1,255 games and is not proved. Hex has no proof that exactly one player wins a full board,
though all 3,000 full boards tested have exactly one winner. Bridge and mahjong cover the
scoring tables and no play. Baseball covers the accounting and no baserunning rules. Darts
and snooker have no archive behind them. Xiangqi has none either, since no archive answered
from this workspace, and it leaves out the rules on perpetual check and chase. Shogi leaves
out the impasse rule and declared wins, and its test for mate by a dropped pawn looks one
level deep. We cite most rule numbers from memory. This
session checked the bridge amendment of 1987 and the FIDE articles against sources.

## Sources of the records

Tennis points come from the Match Charting Project at
https://github.com/JeffSackmann/tennis_MatchChartingProject. Baseball game logs come from
https://github.com/chadwickbureau/retrosheet. The information used here was obtained free
of charge from and is copyrighted by Retrosheet. Interested parties may contact Retrosheet
at www.retrosheet.org. Connect Four positions come from
https://archive.ics.uci.edu/dataset/26/connect+4. Othello games come from the WTHOR base at
https://www.ffothello.org. Go records come from https://u-go.net/gamerecords/. Checkers
games come from the Open Checkers Archive, compiled by Hans l'Hoest with Jim Loy and hosted
at https://www.fierz.ch/download.php. Poker hands come from
https://github.com/uoftcprg/phh-dataset. Shogi records come from the floodgate server at
http://wdoor.c.u-tokyo.ac.jp/shogi/.

## Raw summaries


```
tennis, archive: Match Charting Project, men's points 2020s
matches 3671, points 603190, skipped for unreadable fields 2
every point reproduced: 3655 matches
record and model part ways: 16 matches
points before the first difference, all matches: 600984 of 603190
deciding-set rule that reproduced the match: tie-break to 7 at 6 all 3609, tie-break to 10 at 6 all 45, match tie-break to 10 1
completed matches 3596, won with fewer points than the loser 200
matches reproduced only with a best-of other than the one the archive lists: 16
```

```
baseball, archive: Retrosheet game logs 1871 to 2026, one line per team per game
team lines with every total present: 422387
balanced under Rule 9.03(c) as written: 419399
balanced once placed runners are counted: 422117
lines with a placed runner: 2718
lines with a total missing: 49749
by decade: complete lines, balanced as written, balanced with placed runners (missing)
  1870s  0  0  0  (4062)
  1880s  0  0  0  (17518)
  1890s  3682  3485  3485  (15254)
  1900s  9775  9729  9729  (12907)
  1910s  26646  26637  26637  (2)
  1920s  24646  24631  24631  (0)
  1930s  24620  24620  24620  (2)
  1940s  24752  24752  24752  (0)
  1950s  24746  24745  24745  (2)
  1960s  31922  31922  31922  (0)
  1970s  39610  39610  39610  (2)
  1980s  40674  40674  40674  (0)
  1990s  43188  43188  43188  (0)
  2000s  48582  48582  48582  (0)
  2010s  48594  48594  48594  (0)
  2020s  30950  28230  30948  (0)
```

```
bridge, reference: endplay 0.5.12 (no archive of scored results found)
results compared: 2940, identical: 2940
distinct scores: 219, lowest -7600, highest 3160
distinct scores for made contracts: 179, lowest 70
```

```
mahjong, reference: mahjong library score calculator (no archive replayed)
table cells compared: 572, identical: 572
```

```
darts, reference: brute force over every combination of up to three darts (no archive)
targets compared: 200, identical: 200
finishable targets: 162, highest 170
```

```
snooker, reference: independent simulation on 20,000 random breaks (no archive)
breaks compared: 20000, identical: 20000
legal breaks 14792, highest 145, illegal 5208
```

```
connect four, archive: UCI Connect-4 data set (Tromp), 8-ply positions
archive positions: 67557
positions the model reaches in 8 plies: 184275, of which nobody has four in a row: 182383
archive positions that the model also reaches: 67557 of 67557
reading 'the second player has no immediate win to block': model 155602 positions, 77900 up to left-right reflection, archive holds exactly one of each: False
reading 'neither player has an immediate win': model 134934 positions, 67557 up to left-right reflection, archive holds exactly one of each: True
reading 'the first player has no immediate win': model 155241 positions, 77715 up to left-right reflection, archive holds exactly one of each: False
```

```
othello, archive: WTHOR base, tournament games of 2021 to 2023
games 4532, moves replayed 271244, passes the model inserted 5955
all moves legal and final count equal: 4532
```

```
hex, reference: independent search on 6,000 random boards of size 3 to 11 (no archive)
boards compared: 6000, identical: 6000
full boards: 3000, with exactly one winner: 3000
```

```
go, archive: KGS game records of April 2019 (u-go.net), reference: sgfmill
games 1255, stones played 234980, files unread 0
rules named in the records: Chinese 1105, Japanese 139, AGA 11
final board and area score identical to sgfmill: 1255 of 1255
stones on board equal stones placed less stones lost: 1255 of 1255
area margin less territory margin, by the scoring theorem: 0 in 440 games, +1 in 374, -1 in 9, larger in 432 (handicap stones and passes)
games with a move that only suicide rules allow: 0
games with an immediate ko recapture: 0
games with a repeated position, legal by the ko rule and illegal by superko: 0
```

```
checkers, archive: Open Checkers Archive 2.0, games from 1841 on
games 22621, moves replayed 1158096, games from a set position skipped 0
positions where a capture was compulsory: 304739
every recorded move is legal: 22621
games played until a side cannot move, board result against recorded result: 0-1 recorded as 0-1: 2
```

```
poker, archive: PHH data set, no-limit hold'em hands (Pluribus sessions and others)
hands 10011, files of another game or unreadable 77
finishing stacks identical: 10003
chips paid out equal chips put in: 10011
hands with a showdown: 1675, of which the live players had put in unequal amounts: 2
```

```
shogi, archive: floodgate server records of 1 January 2024, reference: python-shogi
move sequences from the opening position, depth 1 to 4: 30, 900, 25470, 719731 (published 30, 900, 25470, 719731)
archive: 377 of 377 games identical to python-shogi, 48042 positions, 4065520 legal moves compared, forty pieces throughout in 377
random: 150 of 150 games identical to python-shogi, 35509 positions, 1871399 legal moves compared, forty pieces throughout in 150
how the server ended each game, against what the model sees at the last position:
  abnormal: open: 1
  illegal kachi: open: 7
  kachi: open: 2
  max_moves: open: 3
  sennichite: fourfold: 22
  time up: open: 17
  toryo: checkmate: 201
  toryo: open: 124
```

```
xiangqi, reference: Fairy-Stockfish (pyffish) on seeded random games (no archive reached)
move sequences from the opening position, depth 1 to 4: 44, 1920, 79666, 3290240 (Fairy-Stockfish 44, 1920, 79666, 3290240, published 44, 1920, 79666, 3290240)
games 400, identical: 400, positions 76341, legal moves compared 2691979
games that end with the side to move having no legal move: 59
```

## Impact of deviations and rule changes (run of 24 December 2026)

A ninth poker difference turned out to be a harness error. The harness counted a big blind ante as
part of the bet to call. The model now has `payoutsWithAntes`, which treats antes as dead money,
and 10,003 of 10,011 hands agree.

FOOTBALL. What the differences change (check D is down and distance, P is a foul before the snap)
D one yard: same down: 367
P first-down edge: model down 1, record down 2: 8
P first-down edge: model down 1, record down 3: 18
P first-down edge: model down 1, record down 4: 5
P first-down edge: model down 2, record down 1: 1
P one yard: same down: 330

POKER. Hands whose recorded stacks differ from the model
hands: 9, chips missing from the record per hand: [0, 1], seats that differ per hand: [1, 2]
model stacks sum to zero net in every hand; largest win among these hands: 3425000 chips

GOLF. The cut at low 65 and ties against low 70 and ties, same 36-hole scores
events ruled at low 65 and ties: 179, players with two full rounds: 25038, inside the line at 65: 12979
players inside the line at 70 and outside the line at 65: 706
per event: mean 3.94, median 0, highest 25 (Cognizant Classic in The Palm Beaches 2025)
events where both rules draw the same line: 123, one stroke apart: 56, two or more: 0

CHESS. Positions that had occurred three times, or with fifty moves on the clock, from which a move was played
lichess: games: 4000
lichess: a draw could be claimed and play went on: 45
lichess: fifty moves reached and play went on: 1
lichess: threefold reached and play went on: 45
lichess:   of those, ended drawn: 24
lichess:   of those, ended with a winner: 21
lichess:   of those, the loser had been able to claim: 11
tcec: games: 100


TENNIS, from results/tennis/summary.txt
completed matches 3596, won with fewer points than the loser 200
point margin of the winner: lowest -17, median 15, highest 46
winner behind on points by 1 to 2: 65, by 3 to 5: 72, by 6 to 10: 48, by more than 10: 15; level on points: 45
best of three: 144 of 2709 won with fewer points; best of five: 56 of 887
largest deficit of a winner: 17 points in match 20250228-M-Lugano_CH-QF-Murphy_Cassone-Luca_Van_Assche (193 points played)

BASEBALL, from results/baseball/summary.txt
balanced once placed runners are counted: 422117
lines with a placed runner: 2718
placed runners per line: 1 on 1950 lines, 2 on 546 lines, 3 on 160 lines, 4 on 50 lines, 5 on 8 lines, 6 on 2 lines, 7 on 2 lines
games of 2020 to 2026 with a placed runner: 1359 of 15475
by decade: complete lines, balanced as written, balanced with placed runners (missing)

## Basketball, soccer and cricket (run of 24 December 2026)

Three sports were added on 24 December 2026. Every difference below was traced to a class.

Basketball reproduces the final score of 6,456 of 6,461 games from the period scores. Five play-by-play files are incomplete, which is a fault of the record. Three games of 2025 stop after one period with one side at 40 points or more. They are the All-Star tournament of that year, which was played to a target score, so the difference belongs to the rule.

Soccer has 36 shootouts in the archive, and 35 stop at the kick where the model decides them. The record of the 2005 Champions League final lists eight kicks and ends while the model still holds the shootout open, which is a fault of the record.

Cricket reproduces the winner and the margin of 5,813 of 5,815 matches decided without a rain rule. The two exceptions are records whose ball-by-ball data and stated margin disagree. The model closes an innings at ten wickets, and 103 innings stop with eight or nine wickets down, which is a limit of the model. Seven innings that stop with fewer wickets down and 61 balls bowled after the model closes an innings are not traced.

With one damaged input per item the comparison flags all 36 shootouts, 6,458 of 6,461 basketball scores and 2,526 of 5,815 cricket results. A cricket ball that scored nothing can be removed without a change to the result, and the check on how each innings closes catches much of that damage.

BASKETBALL, from results/basketball/summary.txt
basketball, archive: ESPN play-by-play and schedules of the NBA, seasons 2021 to 2025
games 6461
final score reproduced from the period scores: 6456
final score reproduced from the values of the scoring plays: 6443
periods played as the rule requires and as the schedule records: 6457
scoring plays with a value other than 1, 2 or 3: 1
overtime periods per game: 0: 6126, 1: 295, 2: 34, 3: 2
games level after four periods: 331 of 6457

SOCCER, from results/soccer/summary.txt
soccer, archive: StatsBomb open data
matches in the index 3961
shootouts 36, stopping exactly when the model decides them and in alternate order: 35
kicks per shootout: 6: 1, 7: 2, 8: 5, 9: 13, 10: 8, 12: 1, 14: 4, 18: 1, 20: 1
full league seasons, ranked by points, goal difference and goals scored:
  FA Women's Super League 2023/2024: 132 matches, 12 teams, places that change under two points for a win: 4, champion unchanged, bottom three change
  Frauen Bundesliga 2023/2024: 132 matches, 12 teams, places that change under two points for a win: 0, champion unchanged, bottom three unchanged
  Indian Super league 2021/2022: 110 matches, 11 teams, places that change under two points for a win: 2, champion unchanged, bottom three change
  La Liga 2015/2016: 380 matches, 20 teams, places that change under two points for a win: 9, champion unchanged, bottom three change
  Liga F 2023/2024: 240 matches, 16 teams, places that change under two points for a win: 5, champion unchanged, bottom three unchanged
  NWSL 2023: 132 matches, 12 teams, places that change under two points for a win: 3, champion unchanged, bottom three unchanged
  Premier League 2015/2016: 380 matches, 20 teams, places that change under two points for a win: 6, champion unchanged, bottom three unchanged
  Serie A 2015/2016: 380 matches, 20 teams, places that change under two points for a win: 7, champion unchanged, bottom three change
  Serie A Women 2023/2024: 90 matches, 10 teams, places that change under two points for a win: 0, champion unchanged, bottom three unchanged
substitutes used per team and match, before June 2020: 0: 24, 1: 144, 2: 633, 3: 4035, 4: 12 (team-matches 4848, with four or more: 12)
substitutes used per team and match, from June 2020: 0: 6, 1: 41, 2: 185, 3: 557, 4: 878, 5: 1380, 6: 26, 7: 1 (team-matches 3074, with four or more: 2285)

CRICKET, from results/cricket/summary.txt
cricket, archive: Cricsheet ball-by-ball records, men's T20 internationals and one-day internationals
decided under a rain rule or by award: 353
deliveries bowled after the model closed the innings, first innings: 54
deliveries bowled after the model closed the innings, second innings: 7
innings in those matches: 11626
  innings that end while the model holds them open, with 4 wickets down: 2
  innings that end while the model holds them open, with 5 wickets down: 1
  innings that end while the model holds them open, with 6 wickets down: 1
  innings that end while the model holds them open, with 7 wickets down: 3
  innings that end while the model holds them open, with 8 wickets down: 10
  innings that end while the model holds them open, with 9 wickets down: 93
innings that the model closes at the last ball: 11516
matches: 6227
matches with a result and no rain rule: 5815
matches, odi: 2591
matches, t20: 3636
no result, or a result of another kind: 59
  of those, the model gives the same result: 51
result and margin reproduced: 5813
second innings whose recorded target is not the first total plus one: 356
ties: 58
skipped: {'fewer than two innings': 130}
overs with six legal balls: 356131; deliveries needed to bowl them: 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 296457, 7: 49344, 8: 8350, 9: 1551, 10: 332, 11: 69, 12: 16, 13: 5, 14: 6, 15: 1
overs before the last of an innings with other than six legal balls, by legal balls: 5: 83, 7: 84

## Loops and the atlas (run of 24 December 2026)

LOOPS, from results/loops/summary.txt
LOOPS. Units of play that the rules repeat, with the Lean theorem that each need not end
baseball games counted: 24297 in 2010 to 2019, 15475 in 2020 to 2026; with extra innings: 2127 and 1359
Tennis: deuces in a game that reaches deuce. Cases 21461, lengths {1: 11739, 2: 5188, 3: 2448, 4: 1153, 5: 491, 6: 234, 7: 109, 8: 55, 9: 21, 10: 9, 11: 3, 12: 5, 13: 3, 14: 2, 17: 1}, chance of another round 0.458 (standard error 0.003), mean length 1.84, longest 17. Theorem Tennis.play_not_terminating
Cricket: balls bowled again in an over that has one. Cases 59674, lengths {1: 49344, 2: 8350, 3: 1551, 4: 332, 5: 69, 6: 16, 7: 5, 8: 6, 9: 1}, chance of another round 0.178 (standard error 0.001), mean length 1.22, longest 9. Theorem Cricket.innings_not_terminating
Baseball, 2010 to 2019: extra innings in a game that has one. Cases 2127, lengths {1: 952, 2: 537, 3: 274, 4: 169, 5: 99, 6: 37, 7: 29, 8: 7, 9: 11, 10: 10, 11: 2}, chance of another round 0.549 (standard error 0.007), mean length 2.22, longest 11. Theorem Baseball.extra_innings_not_terminating
Baseball, 2020 to 2026: extra innings, with a runner placed on second base. Cases 1359, lengths {1: 975, 2: 273, 3: 80, 4: 25, 5: 4, 6: 1, 7: 1}, chance of another round 0.282 (standard error 0.010), mean length 1.39, longest 7. Theorem Baseball.extra_innings_not_terminating
Basketball: overtime periods in a game that has one. Cases 331, lengths {1: 295, 2: 34, 3: 2}, chance of another round 0.103 (standard error 0.016), mean length 1.11, longest 3. Theorem Basketball.nba_not_terminating
Soccer: sudden-death rounds in a shootout that has one. Cases 7, lengths {1: 1, 2: 4, 4: 1, 5: 1}, chance of another round 0.611 (standard error 0.115), mean length 2.57, longest 5. Theorem Soccer.sudden_death_not_terminating

ATLAS, from results/atlas/summary.txt, rerun with the rule-logic files
ATLAS. Traits read from the Lean source of each rulebook (1 present, 0 absent)
traits: Play proved to end; Play proved not to end; Play stays legal; Rulings complete or decided; A conflict of clauses proved; Two editions compared; A numeric bound proved; Theorems by evaluation; Theorems by induction; Clauses as a relation; Rules of play as steps; A board and a move generator; A scoring function only
family A  Shogi              0100000100110
family A  Checkers           0100000100110
family A  Xiangqi            0100000100110
family A  Game of Life       0100000100100
family A  Tennis             0100000100100
family A  Go                 0000010100110
family B  Hex                1010000100110
family B  Othello            1010000100110
family B  Drone racing       1010000100100
family B  Connect Four       1010000100100
family B  Formula 1          1010010100100
family B  Dodgeball          1100000100100
family B  Tag                1110000100100
family C  Snooker            0000001100100
family D  Chess              1111111111110
family D  American football  1111110111100
family D  Boxing             1111111110100
family D  Cricket            1111111110100
family D  Mixed martial arts 1111111110100
family D  Golf               1011000110100
family D  Soccer             0110010110100
family D  Basketball         1110010010100
family D  Darts              0111001111100
family D  Baseball           0101000111100
family E  Mahjong            0000011100001
family E  Bridge             0000011100001
family F  Poker              0000000100001
family A: 6 rulebooks; traits that all members have: Theorems by evaluation; Rules of play as steps
family A: traits that no member has: Play proved to end; Play stays legal; Rulings complete or decided; A conflict of clauses proved; A numeric bound proved; Theorems by induction; Clauses as a relation; A scoring function only
family B: 7 rulebooks; traits that all members have: Play proved to end; Theorems by evaluation; Rules of play as steps
family B: traits that no member has: Rulings complete or decided; A conflict of clauses proved; A numeric bound proved; Theorems by induction; Clauses as a relation; A scoring function only
family C: 1 rulebooks; traits that all members have: A numeric bound proved; Theorems by evaluation; Rules of play as steps
family C: traits that no member has: Play proved to end; Play proved not to end; Play stays legal; Rulings complete or decided; A conflict of clauses proved; Two editions compared; Theorems by induction; Clauses as a relation; A board and a move generator; A scoring function only
family D: 10 rulebooks; traits that all members have: Theorems by induction; Rules of play as steps
family D: traits that no member has: A scoring function only
family E: 2 rulebooks; traits that all members have: Two editions compared; A numeric bound proved; Theorems by evaluation; A scoring function only
family E: traits that no member has: Play proved to end; Play proved not to end; Play stays legal; Rulings complete or decided; A conflict of clauses proved; Theorems by induction; Clauses as a relation; Rules of play as steps; A board and a move generator
family F: 1 rulebooks; traits that all members have: Theorems by evaluation; A scoring function only
family F: traits that no member has: Play proved to end; Play proved not to end; Play stays legal; Rulings complete or decided; A conflict of clauses proved; Two editions compared; A numeric bound proved; Theorems by induction; Clauses as a relation; Rules of play as steps; A board and a move generator
trait counts over the 27 rulebooks: Play proved to end 14; Play proved not to end 16; Play stays legal 15; Rulings complete or decided 8; A conflict of clauses proved 5; Two editions compared 11; A numeric bound proved 8; Theorems by evaluation 26; Theorems by induction 10; Clauses as a relation 4; Rules of play as steps 24; A board and a move generator 7; A scoring function only 3

## Editions, codes and short rulebooks (run of 24 December 2026)

Seven games were added on 24 December 2026 for a comparison of rulebooks. Three archives were replayed under every edition of a rule.

Every NFL kickoff from 2009 to 2026 that was kicked from the standard line with no penalty was run under six editions of the kickoff rule. The edition in force gives the kick line and the next spot of 44,935 of 45,088 kickoffs. Of the 153 others, 134 have a kick line off the edition, 17 start the next series off the spot, and 2 have no spot in the record. The first two classes fit a penalty carried over or a fault of the record, and they were not traced play by play.

A half of regulation holds between 55 and 110 plays in the record, against a proved bound of 5,400. The bound assumes a second for each timed down. The record shows no time off the clock for 3,003 of 671,489 timed downs, which is not traced.

Every UFC bout with a time format ends inside it. The decision named from the three cards matches the record in 4,131 of 4,136 decisions. The 5 others are records whose label contradicts their cards. Ten decisions were read before the last horn, which is a technical decision that the model does not have.

The Formula 1 scale in force gives the points of 13,049 of 13,124 results. Half points, a shared point for the fastest lap and the double points of 2014 account for 63 of the 75 others, and 12 are not traced. All 196 races from 2018 to 2026 have the least number of laps that exceeds the target distance.

The new replays were not rerun with damaged inputs. The replay under a wrong edition is the nearest test of that kind.

KICKOFF, from results/kickoff/summary.txt
KICKOFF. 45088 kickoffs from the standard line with no penalty, seasons 2009 to 2026
left out before the comparison: kick moved by an earlier penalty: 548, onside kick: 1072, penalty on the kick: 2285, safety kick: 485
kick line and spot agree with the edition in force: 44935 of 45088
differences by class: kick line off the edition, record or penalty carried over: 134, next series starts off the spot, penalty after the kick or record: 17, no drive start in the record, record: 2
kickoffs that end dead (touchback or fair catch): 23520; of them fair catches 125, touchbacks after a bounce 197
share of dead kickoffs that each edition explains, by season (edition order nfl1994, nfl2011, nfl2016, nfl2023, nfl2024, nfl2025)
  2009  n   412   97.6    2.4    0.0    0.0    0.0    0.0   in force nfl1994
  2010  n   416   97.6    2.4    0.0    0.0    0.0    0.0   in force nfl1994
  2011  n  1145    0.3   99.6    0.1    0.1    0.0    0.0   in force nfl2011
  2012  n  1170    0.3   99.5    0.2    0.0    0.0    0.0   in force nfl2011
  2013  n  1323    0.0   99.9    0.2    0.1    0.0    0.0   in force nfl2011
  2014  n  1327    0.2   99.8    0.2    0.2    0.0    0.0   in force nfl2011
  2015  n  1499    0.0  100.0    0.2    0.0    0.0    0.0   in force nfl2011
  2016  n  1531    0.0    0.0   99.7   99.7    0.0    0.0   in force nfl2016
  2017  n  1467    0.0    0.1   99.7   99.7    0.0    0.0   in force nfl2016
  2018  n  1608    0.0    0.2   99.6   99.6    0.0    0.0   in force nfl2016
  2019  n  1617    0.0    0.1   99.7   99.6    0.0    0.0   in force nfl2016
  2020  n  1746    0.0    0.0   99.8   99.8    0.0    0.0   in force nfl2016
  2021  n  1649    0.0    0.1   99.9   99.9    0.0    0.0   in force nfl2016
  2022  n  1664    0.0    0.0   99.9   99.9    0.0    0.0   in force nfl2016
  2023  n  2131    0.0    0.0   95.9  100.0    0.0    0.0   in force nfl2023
  2024  n  1852    0.0    2.3    0.0    0.0   99.9    2.3   in force nfl2024
  2025  n   599    0.0   14.2    0.0    0.0   14.2  100.0   in force nfl2025
  2026  n   364    0.0   19.2    0.0    0.0   19.2  100.0   in force nfl2025
seasons in which the edition in force explains the most dead kickoffs: 18 of 18
regular season by year: kickoffs, touchback share, fair catch share, return share, mean start of the next series
  2009   2424   16.5    0.5   81.8   26.2
  2010   2469   16.8    0.2   81.6   26.4
  2011   2466   45.2    0.0   53.8   22.1
  2012   2538   45.5    0.1   53.9   22.0
  2013   2590   50.5    0.2   48.4   22.0
  2014   2501   52.3    0.2   47.1   21.8
  2015   2523   58.2    0.1   41.2   21.4
  2016   2519   60.1    0.0   39.2   24.8
  2017   2460   58.7    0.1   40.7   24.7
  2018   2558   62.6    0.1   36.9   25.4
  2019   2518   62.9    0.1   36.3   25.2
  2020   2660   63.4    0.0   36.1   25.3
  2021   2704   59.1    0.0   40.0   25.1
  2022   2624   61.4    0.0   37.8   25.3
  2023   2630   74.9    3.3   21.4   25.1
  2024   2739   65.8    0.0   33.0   29.7
  2025   2724   21.1    0.0   75.9   30.8
  2026   2269   16.4    0.0   80.9   30.5

HALF, from results/half/summary.txt
HALF. 9708 halves of regulation, seasons 2009 to 2026
plays in a half (kickoffs, scrimmage downs and tries, with plays wiped out by a penalty left out): least 55, median 77, most 110 in 2012_15_SF_NE Half2
bound proved in Lean for a half of 1,800 seconds without fouls: 5400 plays; the fullest half reaches 2.0% of it
timed downs with a later play in the same half: 671489; of them no time off the clock in the record: 3003
kickoffs for a touchback: 23763; of them no time off the clock: 23382
tries: 24760; of them no time off the clock: 24753
halves with a scrimmage down snapped at 0:00, by number of such downs: 1: 90, 2: 1, 3: 1

OVERTIME, from results/overtime/summary.txt
OVERTIME. seasons 2009 to 2026
regular season games that went to overtime: 275; of them level at the end: 15 (2012: 1, 2013: 1, 2014: 1, 2016: 2, 2018: 2, 2019: 1, 2020: 1, 2021: 1, 2022: 2, 2025: 1, 2026: 2)
regular season games with a second overtime period: 0
postseason games that went to overtime: 17; with a second overtime period: 1 2012_19_BAL_DEN (POST)
longest clock shown in a regular season overtime, by season: 2009: 900, 2010: 900, 2011: 900, 2012: 900, 2013: 900, 2014: 900, 2015: 900, 2016: 900, 2017: 600, 2018: 600, 2019: 600, 2020: 600, 2021: 600, 2022: 600, 2023: 600, 2024: 600, 2025: 600, 2026: 600

MMA, from results/mma/summary.txt
MMA. 9048 UFC bouts, 1993-11-12 to 2026-12-12; left out event with no date: 27
bouts with a time format: 9009; end inside the format: 9009
bouts with no time limit: 39, the longest 949 seconds, median 119 seconds
decisions with three cards in the record: 4136; decision type reproduced from the cards: 4131 (draw: 63, majority: 63, split: 817, unanimous: 3193)
decisions given at the last horn of regulation or of an overtime round: 4126 of 4136
differences by class: decision before the last horn, a technical decision, rule: 10, decision type differs from the three cards, record: 5
by year: bouts, no time limit, other limited format, rounds of five minutes, share by decision, mean seconds, longest seconds
  1993     8    8    0     0    0.0     101    260
  1994    31   31    0     0    0.0     221    949
  1995    40    0   40     0    7.5     367   2160
  1996    43    0   43     0   11.6     341   1800
  1997    41    0   41     0   19.5     308   1260
  1998    25    0   25     0   32.0     567   1260
  1999    44    0   24    20   25.0     538   1500
  2000    43    0    8    35   39.5     544   1500
  2001    40    0    3    37   30.0     592   1500
  2002    53    0    0    53   28.3     553   1500
  2003    41    0    0    41   34.1     561   1500
  2004    39    0    0    39   25.6     455    900
  2005    80    0    0    80   23.8     467   1105
  2006   158    0    0   158   32.9     518   1500
  2007   171    0    0   171   36.3     546   1500
  2008   201    0    0   201   31.8     520   1500
  2009   215    0    0   215   42.8     594   1500
  2010   253    0    0   253   49.0     652   1500
  2011   300    0    0   300   49.0     630   1500
  2012   341    0    5   336   46.3     618   1500
  2013   386    0    0   386   46.4     624   1500
  2014   503    0    3   500   49.1     646   1500
  2015   473    0    6   467   46.7     639   1500
  2016   493    0    3   490   50.3     668   1500
  2017   457    0    1   456   49.0     659   1500
  2018   474    0    4   470   48.3     664   1500
  2019   516    0    0   516   53.7     678   1500
  2020   456    0    0   456   49.6     660   1500
  2021   509    0    2   507   50.3     681   1500
  2022   511    0    2   509   46.8     652   1500
  2023   520    0    6   514   47.7     651   1500
  2024   517    0    6   511   54.4     707   1500
  2025   520    0    2   518   49.2     649   1500
  2026   546    0    6   540   44.0     627   1500

FORMULA 1, from results/f1/summary.txt
FORMULA 1. 13124 results in places 1 to 12 with a place and points, seasons 1950 to 2026; 141 results of shared cars left out
points equal the scale in force, after the fastest lap point: 13049 of 13124
differences by class: double points at the last race of 2014, rule: 10, fastest lap point shared between drivers, rule: 11, half points for a race stopped early, rule: 42, points that follow no scale for the place, not traced: 12
races behind each class: double points at the last race of 2014, rule: 1, fastest lap point shared between drivers, rule: 5, half points for a race stopped early, rule: 6, points that follow no scale for the place, not traced: 6
lap count rule, seasons 2018 to 2026: 196 of 196 races have the least number of laps that exceeds the target
races where it differs: none
winning times above two hours: 212 in all seasons, 17 since 2018 (largest excess since 2018: 3704 seconds)
share of results in places 1 to 6 that each scale explains, by season (scales s1950, s1960, s1961, s1991, s2003, s2010)
  1950  n   38  100.0   84.2   65.8   65.8    0.0    0.0
  1951  n   44  100.0   81.8   65.9   65.9    0.0    0.0
  1952  n   48   95.8   79.2   64.6   64.6    0.0    0.0
  1953  n   50   94.0   76.0   60.0   60.0    0.0    0.0
  1954  n   50   92.0   74.0   58.0   58.0    0.0    0.0
  1955  n   33  100.0   84.8   63.6   63.6    0.0    0.0
  1956  n   37  100.0   86.5   67.6   67.6    0.0    0.0
  1957  n   43  100.0   83.7   67.4   67.4    0.0    0.0
  1958  n   65   98.5   81.5   64.6   64.6    0.0    0.0
  1959  n   54   96.3   79.6   63.0   63.0    0.0    0.0
  1960  n   59   83.1  100.0   83.1   83.1    0.0    0.0
  1961  n   48   66.7   83.3  100.0   83.3    0.0    0.0
  1962  n   54   66.7   83.3  100.0   83.3    0.0    0.0
  1963  n   60   65.0   81.7   98.3   81.7    0.0    0.0
  1964  n   60   66.7   83.3  100.0   83.3    0.0    0.0
  1965  n   60   66.7   83.3  100.0   83.3    0.0    0.0
  1966  n   51   68.6   82.4  100.0   82.4    0.0    0.0
  1967  n   66   65.2   80.3   97.0   80.3    0.0    0.0
  1968  n   70   68.6   82.9  100.0   82.9    0.0    0.0
  1969  n   66   66.7   80.3   97.0   80.3    0.0    0.0
  1970  n   77   67.5   83.1  100.0   83.1    0.0    0.0
  1971  n   66   66.7   83.3  100.0   83.3    0.0    0.0
  1972  n   72   66.7   83.3  100.0   83.3    0.0    0.0
  1973  n   90   66.7   83.3  100.0   83.3    0.0    0.0
  1974  n   90   66.7   83.3  100.0   83.3    0.0    0.0
  1975  n   84   57.1   71.4   85.7   71.4    0.0    0.0
  1976  n   96   66.7   83.3  100.0   83.3    0.0    0.0
  1977  n  102   66.7   83.3  100.0   83.3    0.0    0.0
  1978  n   96   66.7   83.3  100.0   83.3    0.0    0.0
  1979  n   90   66.7   83.3  100.0   83.3    0.0    0.0
  1980  n   84   66.7   83.3  100.0   83.3    0.0    0.0
  1981  n   90   66.7   83.3  100.0   83.3    0.0    0.0
  1982  n   95   67.4   83.2  100.0   83.2    0.0    0.0
  1983  n   89   66.3   83.1  100.0   83.1    0.0    0.0
  1984  n   95   63.2   75.8   91.6   75.8    0.0    0.0
  1985  n   96   66.7   83.3  100.0   83.3    0.0    0.0
  1986  n   96   66.7   83.3  100.0   83.3    0.0    0.0
  1987  n   96   65.6   82.3   99.0   82.3    0.0    0.0
  1988  n   96   66.7   83.3  100.0   83.3    0.0    0.0
  1989  n   96   66.7   83.3  100.0   83.3    0.0    0.0
  1990  n   96   66.7   83.3  100.0   83.3    0.0    0.0
  1991  n   96   62.5   78.1   78.1   93.8   15.6    0.0
  1992  n   96   66.7   83.3   83.3  100.0   16.7    0.0
  1993  n   96   66.7   83.3   83.3  100.0   16.7    0.0
  1994  n   96   66.7   83.3   83.3  100.0   16.7    0.0
  1995  n  102   66.7   83.3   83.3  100.0   16.7    0.0
  1996  n   96   66.7   83.3   83.3  100.0   16.7    0.0
  1997  n  102   66.7   83.3   83.3  100.0   16.7    0.0
  1998  n   96   66.7   83.3   83.3  100.0   16.7    0.0
  1999  n   96   66.7   83.3   83.3  100.0   16.7    0.0
  2000  n  102   66.7   83.3   83.3  100.0   16.7    0.0
  2001  n  102   66.7   83.3   83.3  100.0   16.7    0.0
  2002  n  102   66.7   83.3   83.3  100.0   16.7    0.0
  2003  n   96    0.0    0.0    0.0   16.7  100.0    0.0
  2004  n  108    0.0    0.0    0.0   16.7  100.0    0.0
  2005  n  114    0.0    0.0    0.0   16.7  100.0    0.0
  2006  n  108    0.0    0.0    0.0   16.7  100.0    0.0
  2007  n  102    0.0    0.0    0.0   16.7  100.0    0.0
  2008  n  108    0.0    0.0    0.0   16.7  100.0    0.0
  2009  n  102    1.0    1.0    1.0   16.7   94.1    0.0
  2010  n  114    0.0    0.0    0.0    0.0    0.0  100.0
  2011  n  114    0.0    0.0    0.0    0.0    0.0  100.0
  2012  n  120    0.0    0.0    0.0    0.0    0.0  100.0
  2013  n  114    0.0    0.0    0.0    0.0    0.0  100.0
  2014  n  114    0.0    0.0    0.0    0.0    0.0   94.7
  2015  n  114    0.0    0.0    0.0    0.0    0.0  100.0
  2016  n  126    0.0    0.0    0.0    0.0    0.0  100.0
  2017  n  120    0.0    0.0    0.0    0.0    0.0  100.0
  2018  n  126    0.0    0.0    0.0    0.0    0.0  100.0
  2019  n  126    0.0    0.0    0.0    0.0    0.0  100.0
  2020  n  102    0.0    0.0    0.0    0.0    0.0  100.0
  2021  n  132    0.0    0.0    0.0    0.0    0.0   95.5
  2022  n  132    0.0    0.0    0.0    0.0    0.0  100.0
  2023  n  132    0.0    0.0    0.0    0.0    0.0  100.0
  2024  n  144    0.0    0.0    0.0    0.0    0.0  100.0
  2025  n  144    0.0    0.0    0.0    0.0    0.0  100.0
  2026  n  138    0.0    0.0    0.0    0.0    0.0  100.0

## Rule logic (run of 24 December 2026)

Eight tests were run on fifteen rule texts. Each test is a Lean theorem, and the audit names the theorems that carry each entry. Twenty entries prove a fault absent in the text as written. Seven show a fault that appears without one clause of the text and is absent with it. Six show a case that the text leaves to the reader or to an official. Four size a cliff or a reversal in a scoring rule.

The faults found without a clause are these. Cricket gives two dismissals on one ball, and Laws 32.2, 33.5 and 39.1.2 order 14 of the 28 pairs of methods. Chess gives a win and a draw on a mate at the 75th quiet move, and the last sentence of Article 9.6.2 removes it. Football gives a touchdown and a new series on one gain, and no article ranks them. The short text of the darts bust rule has no ruling for zero without a double and leaves a player on 1 who can never finish, and the full text has neither fault. The four sentences of Life leave 8 of 18 cases open. Three level cards have two names if two judges means at least two.

Two consequences were checked on archives. Every one of 86,083 dismissals in 6,357 international cricket matches uses a method that the Laws allow on the umpire's call. With every call changed to No ball the check flags 79,522 of them. One delivery of a match on 24 May 2026 carries two dismissals, which Law 20.1.1.3 excludes, and it is classed as a fault of the record. The football record marks 22,739 of 22,741 touchdowns from scrimmage as first downs too.

Two items are open for the owner. The 14 pairs of dismissals that the three clauses do not order should be confirmed by someone who knows the Laws. The short bust rule was read from a retailer's undated copy of the British Darts Organisation rules.

AUDIT, from results/logic/summary.txt
rule logic, audit of the Lean source
rulebook sections audited: 15 (Football, a down, Football, a pass, Chess, Golf, Cricket, Darts, Baseball, Boxing and MMA scoring, Game of Life, Othello, Bridge, Tennis, Soccer, Formula 1, Mahjong)
tests: 8 (Conflict, Gap, Dead clause, Impossible duty, Circular term, Paying foul, Cliff or reversal, Judgment)
entries: 37, carried by 51 theorems, each found in the source
entries by class: clean: 20, repaired: 7, open: 6, measured: 4
  Conflict: clean: 4, repaired: 4, open: 1
  Gap: clean: 7, repaired: 1, open: 1
  Dead clause: clean: 3
  Impossible duty: clean: 2, repaired: 1
  Circular term: clean: 1
  Paying foul: clean: 1, repaired: 1
  Cliff or reversal: clean: 2, measured: 4
  Judgment: open: 4

CRICKET DISMISSALS, from results/logic/cricket/summary.txt
cricket, archive: Cricsheet men's T20 internationals and one-day internationals
matches read: 6357, deliveries: 2242492
deliveries by call: fair: 2168472, wide: 64922, noball: 9098
dismissals by one of the eight methods: 86083
  allowed on the call by Laws 21.18 and 22.9: 86083
  barred on the call: 0
  on a No ball: 34 (run out: 34)
  on a Wide: 218 (stumped: 158, run out: 57, hit wicket: 3)
entries that are not one of the eight methods: 153 (retired hurt: 124, retired out: 23, retired not out: 5, timed out: 1)
deliveries with a dismissal by one of the eight methods, by the number of dismissals: 1: 86081, 2: 1
  Law 20.1.1.3 makes the ball dead at the first dismissal, so two on one delivery is a fault of the record

FOOTBALL TOUCHDOWNS, from results/logic/football/summary.txt
football, archive: nflverse play-by-play, seasons 2009 to 2026, runs and passes on a numbered down with no penalty
touchdowns from scrimmage by the offense, no penalty: 22741
  also marked as a first down: 22739
  with a gain at or beyond the line to gain: 22713
other runs and passes that reach the line to gain: 150546
  marked as a first down: 149730
touchdowns and those also marked first down, by season: 2009: 1182/1181, 2010: 1192/1192, 2011: 1175/1175, 2012: 1211/1211, 2013: 1250/1250, 2014: 1226/1226, 2015: 1230/1230, 2016: 1254/1254, 2017: 1164/1164, 2018: 1322/1322, 2019: 1291/1291, 2020: 1457/1457, 2021: 1394/1394, 2022: 1291/1291, 2023: 1278/1278, 2024: 1368/1368, 2025: 1361/1360, 2026: 1095/1095

## One edge case, the first touch of a forward pass (run of 24 December 2026)

One edge case was taken through the whole process. The text is NFL Rules 5-1-2, 5-3-1, 7-2-1, 8-1-5, 8-1-6 and 8-1-8. The model is `Rulebook/Eligibility.lean`, with six facts, 64 cases and five clauses.

Lean proves that the articles read one at a time conflict. An end who steps out of bounds, returns and catches the pass is eligible under Article 5 and commits a foul under Article 8. With Article 6 read as an exception, every one of the 64 cases has exactly one ruling and every clause decides a case. Without the word legally in Article 6, a receiver whom a foul forced out is eligible under one item and ineligible under another. The amendments of 2015 and 2016 each change one case.

The compiled function ruled on the play-by-play record of 2009 to 2026. The record says on 12,723 plays that a player is eligible by report. A player with an ineligible number catches a pass that stands 121 times. The model rules 72 of those catches legal on the facts in the record, 53 by a report and 19 by a tip. The record gives no report and no tip for the other 49, and they are classed with the record. Of 140 fouls for illegal touching, 95 were enforced with yards, and the model gives the yards of 91 from the number of the player alone. A foul on an eligible number costs five yards in 42 of 45 cases through 2015 and no yards in all 41 cases from 2016. Four fouls carry other yards and are not traced. Of 926 fouls for an ineligible player downfield, none falls on a player who reported as eligible.

The record of 2026 runs through week 15. Reports and tips are read from the free text of each play, so a missing note counts as a missing fact.

ELIGIBILITY, from results/eligibility/summary.txt
eligibility, archive: nflverse play-by-play, seasons 2009 to 2026
plays whose record says that a player is or reports as eligible: 12723
  numbers named in those sentences: ineligible number: 13195, eligible number: 305
  by season: 2009: 303, 2010: 308, 2011: 437, 2012: 473, 2013: 484, 2014: 546, 2015: 628, 2016: 946, 2017: 610, 2018: 667, 2019: 919, 2020: 622, 2021: 842, 2022: 789, 2023: 678, 2024: 928, 2025: 1688, 2026: 855
plays whose record says that a player reports as ineligible: 2
completed passes to a player with an ineligible number, no foul called: 121
  the model rules the catch legal, the player reported as eligible: 53
  the model rules the catch legal, the pass was tipped first: 19
  the model rules a foul, the record shows no report and no tip: 49
  touchdown catches by a player who reported: 40
fouls for illegal touching of a forward pass: 140 (on an ineligible number: 30, on an eligible number: 110)
  fouls on an eligible number where the record says the receiver had been out of bounds: 2
  declined or offset: 44, no yards given: 1
  enforced with yards: 95, of which the yards are those the model rules: 91
    from 2016, eligible number: 0 yards: 41
    from 2016, ineligible number: 5 yards: 6, 4 yards, model five 5: 1
    to 2015, eligible number: 5 yards: 42, 6 yards, model down 5: 2, 0 yards, model down 5: 1
    to 2015, ineligible number: 5 yards: 2
fouls for an ineligible player downfield on a pass: 926 (ineligible number, no report: 917, eligible number: 9)

## From rulebook to playbook (run of 24 December 2026)

`Rulebook/Playbook.lean` holds a play caller's card for football with 45 theorems. The replay program answers three requests about it, `card snap`, `card play` and `card call`, and `harness/playbook_replay.py` joins the answers to the football record.

The header of the card was read by the Lean model on 7,353 distinct cases of down, distance and field position, and a second reading written in the harness agrees on all of them. With damaged requests (`FAULT=1`) the harness reports 911 differences. No situation covers 27.7% of 632,882 snaps, and 7.9% fall in two situations.

A line of a playbook claims what pays, so the tests give a difference of means in expected points added with a 95% interval from 2,000 resamples of whole games. Of six menus, four lean the way that pays, the first and ten menu leans against it, and third and one or two shows no difference in expected points. Of ten tests of a call's coverage against the route of its play, two are with the card and eight show no clear difference. Of eight IF lines and menu entries, three are with the card, two against it and three unclear. Two cues add nothing that the record can measure. The dig earns more than the screen to a back against any number of rushers, and go routes earn more than slant and flat routes against any coverage.

Screens carry a legal condition that the card does not state. Officials called offensive pass interference or an ineligible player downfield on 168 of 9,238 screens in 2022 to 2026, and on 452 of 97,092 other pass plays.

Limits. One example card, read from an image. Each play is tested through the route it throws and each call through the coverage it names. The plays are those of the whole league, and the set on the card appears on 1.2% of charted snaps. Twenty-four tests at the 95% level carry no correction.

```
PLAYBOOK, from results/playbook/summary.txt
playbook, archive: nflverse play-by-play, seasons 2009 to 2026; participation 2016 to 2025; FTN charting 2022 to 2026
snaps from scrimmage with a run or a dropback: 632882 in 4854 games
header: distinct down, distance and field position cases sent to the Lean model: 7353; cases where the harness's own reading of the header differs: 0
  snaps that no situation covers (gap): 175333 (27.7%)
  snaps in one situation: 407631 (64.4%)
  snaps in two situations (conflict): 49918 (7.9%)
    first10,redZone: 20291 snaps, plays that both menus name: -
    secondShort,redZone: 8457 snaps, plays that both menus name: 3
    third36,redZone: 8174 snaps, plays that both menus name: 8
    third7,redZone: 7096 snaps, plays that both menus name: 9
    third12,redZone: 5900 snaps, plays that both menus name: 3
  gap snaps by down: 1: 11498, 2: 155120, 4: 8715
menus: runs on the menu, the league's run share, and expected points added per play (run against dropback)
  1st & 10: menu 1,2,7, runs on the menu 2 of 3; snaps 250535; league run share 48.5%; EPA run -0.067 (n 121574) against +0.076 (n 128961), difference -0.143 [-0.150, -0.135]; success rate run 36.2% against dropback 50.0% [difference -0.138, -0.142 to -0.134]; the menu leans run, the record pays pass: against the card
  2nd & short: menu 3,10,12, runs on the menu 1 of 3; snaps 32583; league run share 62.0%; EPA run +0.010 (n 20210) against +0.050 (n 12373), difference -0.040 [-0.063, -0.019]; success rate run 55.5% against dropback 55.2% [difference +0.003, -0.008 to +0.013]; the menu leans pass, the record pays pass: with the card
  3rd & 1-2: menu 1,3,4, runs on the menu 3 of 3; snaps 25865; league run share 55.7%; EPA run -0.014 (n 14410) against -0.015 (n 11455), difference +0.002 [-0.032, +0.035]; success rate run 66.5% against dropback 56.7% [difference +0.098, +0.087 to +0.111]; the menu leans run, the record pays neither: no clear difference
  3rd & 3-6: menu 5,7,8, runs on the menu 0 of 3; snaps 43279; league run share 10.3%; EPA run -0.022 (n 4470) against +0.043 (n 38809), difference -0.065 [-0.107, -0.021]; success rate run 42.1% against dropback 48.0% [difference -0.058, -0.073 to -0.042]; the menu leans pass, the record pays pass: with the card
  3rd & 7+: menu 6,9,11, runs on the menu 0 of 3; snaps 63330; league run share 7.2%; EPA run -0.192 (n 4569) against +0.006 (n 58761), difference -0.198 [-0.228, -0.167]; success rate run 22.8% against dropback 34.2% [difference -0.114, -0.127 to -0.100]; the menu leans pass, the record pays pass: with the card
  red zone: menu 3,8,9, runs on the menu 1 of 3; snaps 91875; league run share 44.1%; EPA run +0.006 (n 40473) against +0.065 (n 51402), difference -0.060 [-0.077, -0.042]; success rate run 44.7% against dropback 43.1% [difference +0.016, +0.009 to +0.023]; the menu leans pass, the record pays pass: with the card
pairings: the route of the play that a call is drawn against, under the coverage the call names and under the other six charted coverages
  Cloud Force (COVER_2) against Bubble Screen (SCREEN), 2018 to 2022: share of throws 4.4% under the call's coverage against 4.3% under the others [difference +0.002, -0.003 to +0.006]; EPA per throw -0.050 (n 541) against -0.033 (n 3335), difference -0.017 [-0.097, +0.059]: no clear difference
  Cloud Force (COVER_2) against Bubble Screen (SCREEN), 2023 to 2025: share of throws 5.7% under the call's coverage against 4.4% under the others [difference +0.013, +0.008 to +0.018]; EPA per throw -0.053 (n 620) against -0.043 (n 1801), difference -0.011 [-0.088, +0.066]: no clear difference
  Cover 3 Buzz (COVER_3) against Mesh (CROSS), 2018 to 2022: share of throws 12.1% under the call's coverage against 12.3% under the others [difference -0.001, -0.006 to +0.003]; EPA per throw +0.258 (n 3544) against +0.206 (n 7531), difference +0.052 [-0.002, +0.105]: no clear difference
  Cover 3 Buzz (COVER_3) against Mesh (SHALLOW CROSS/DRAG), 2023 to 2025: share of throws 5.7% under the call's coverage against 6.9% under the others [difference -0.012, -0.017 to -0.007]; EPA per throw +0.122 (n 655) against +0.079 (n 2788), difference +0.043 [-0.049, +0.133]: no clear difference
  2-Man (2_MAN) against Smash (HITCH, CORNER), 2018 to 2022: share of throws 14.4% under the call's coverage against 19.1% under the others [difference -0.047, -0.063 to -0.030]; EPA per throw -0.119 (n 275) against +0.177 (n 16947), difference -0.296 [-0.456, -0.140]: with the card
  2-Man (2_MAN) against Smash (HITCH/CURL, CORNER), 2023 to 2025: share of throws 16.6% under the call's coverage against 22.0% under the others [difference -0.054, -0.068 to -0.040]; EPA per throw +0.074 (n 536) against +0.164 (n 10680), difference -0.090 [-0.197, +0.012]: no clear difference
  Cover 1 Robber (COVER_1) against Dagger (IN), 2018 to 2022: share of throws 7.0% under the call's coverage against 6.0% under the others [difference +0.010, +0.006 to +0.013]; EPA per throw +0.141 (n 1683) against +0.245 (n 4011), difference -0.104 [-0.184, -0.021]: with the card
  Cover 1 Robber (COVER_1) against Dagger (IN/DIG), 2023 to 2025: share of throws 10.1% under the call's coverage against 8.5% under the others [difference +0.016, +0.010 to +0.022]; EPA per throw +0.258 (n 1660) against +0.291 (n 3001), difference -0.033 [-0.116, +0.048]: no clear difference
  Quarters (COVER_4) against Four Verticals (GO), 2018 to 2022: share of throws 7.7% under the call's coverage against 10.1% under the others [difference -0.024, -0.030 to -0.019]; EPA per throw +0.231 (n 946) against +0.255 (n 7919), difference -0.024 [-0.140, +0.090]: no clear difference
  Quarters (COVER_4) against Four Verticals (GO), 2023 to 2025: share of throws 6.3% under the call's coverage against 8.3% under the others [difference -0.020, -0.027 to -0.013]; EPA per throw +0.346 (n 325) against +0.248 (n 3851), difference +0.098 [-0.102, +0.303]: no clear difference
lines: IF lines and menu entries that the record can see, EPA per play
  06 RB Slip Screen, 'Invite the rush', 2018 to 2025: screens to a back against five or more rushers +0.022 (n 1190), screens to a back against four or fewer -0.016 (n 4099), difference +0.038 [-0.044, +0.120]: no clear difference
  06 RB Slip Screen, IF rushers hang back, go to Dagger, 2018 to 2025: the dig against four or fewer rushers +0.230 (n 7792), screens to a back against four or fewer -0.016 (n 4099), difference +0.246 [+0.204, +0.290]: with the card
      the same difference against five or more rushers: +0.232 [+0.140, +0.321]; what the cue adds: +0.014 [-0.085, +0.118]
  12 Four Verticals, IF defense drops four deep, go to Slant / Flat, 2018 to 2025: slant and flat routes against Cover 4 +0.071 (n 3617), go routes against Cover 4 +0.260 (n 1271), difference -0.190 [-0.296, -0.086]: against the card
      the same difference against the other six coverages: -0.163 [-0.196, -0.128]; what the cue adds: -0.027 [-0.140, +0.082]
  09 Smash, IF both safeties stay deep, go to Inside Zone; 2-Man, IF they run at the light box, 2016 to 2025: inside runs on first and ten against six or fewer in the box -0.044 (n 12270), inside runs on first and ten against seven or more -0.089 (n 17374), difference +0.045 [+0.031, +0.057]: with the card
  menu 2nd & short lists Boot Flood, 2022 to 2026: play action dropbacks on second and short +0.088 (n 1085), other dropbacks on second and short +0.022 (n 2400), difference +0.065 [-0.010, +0.140]: no clear difference
  menu 2nd & short lists Four Verticals, 2018 to 2025: go routes on second and short +0.303 (n 470), other dropbacks on second and short +0.053 (n 5364), difference +0.249 [+0.131, +0.371]: with the card
  menu 3rd & 7+ lists RB Slip Screen, 2018 to 2025: screens to a back on third and seven or more -0.142 (n 857), other dropbacks on third and seven or more -0.007 (n 25062), difference -0.135 [-0.221, -0.043]: against the card
  menu 3rd & 3-6 lists Bubble Screen, 2018 to 2025: screens to a wide receiver on third and three to six +0.057 (n 218), other dropbacks on third and three to six +0.037 (n 17253), difference +0.019 [-0.174, +0.216]: no clear difference
  first downs on third and seven or more: screens to a back 16.1% (n 857), other dropbacks 29.6% (n 25062)
fouls: pass plays with a charted rush, FTN 2022 to 2026, nullified plays included: 106330; screens among them: 9238
  offensive pass interference: 61 on 9238 screens (6.6 per 1,000), 273 on 97092 other pass plays (2.8 per 1,000), ratio 2.3
  ineligible player downfield: 107 on 9238 screens (11.6 per 1,000), 179 on 97092 other pass plays (1.8 per 1,000), ratio 6.3
  either foul: 168 on 9238 screens (18.2 per 1,000, one screen in 55), 452 on 97092 other pass plays (4.7 per 1,000, one in 215), ratio 3.9
context: charted snaps with personnel, 2016 to 2025: 396534; one back and four wide receivers, as on the card: 1.2%; one back, one tight end and three wide receivers: 56.1%; five defensive backs, as on the card: 57.0%
intervals are 95 percent from 2,000 resamples of whole games; no correction for the number of tests
```
