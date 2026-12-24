"""Tables of the paper. Run to write tables.json for build.js."""
import json

T = {}

T["goals"] = {"widths": [2100, 7260], "rows": [
    ["Property", "What it says of a rulebook"],
    ["`Complete`", "Every well-formed situation and input has at least one ruling."],
    ["`Consistent`", "No situation and input has two different rulings."],
    ["`DecidedBy`", "The rulings are exactly the values of a given function."],
    ["`Safe`", "A legal step leads from a well-formed state to a well-formed state."],
    ["`Terminating`", "Some whole-number clock falls with every legal step, so play ends."],
    ["`Symmetric`", "Exchanging the two sides exchanges the outcomes and nothing else."],
    ["`NoProfitableFoul`", "Whatever an illegal input yields, some legal input yields at least as much."],
    ["`AgreesOn`", "An amended rulebook gives the old rulings on every input marked untouched."],
]}

T["models"] = {"widths": [1650, 3400, 800, 1150, 2360], "rows": [
    ["Game", "Rules modeled", "Lines", "Theorems", "Compared with"],
    ["American football", "Scoring, downs and distance, pre-snap fouls, kickoff editions, plays in a half, overtime by code, the first touch of a pass", "987", "64", "Archive"],
    ["Golf", "Hole scores, match play, cut line, Stableford points", "469", "30", "Archive"],
    ["Chess", "All moves, checkmate, stalemate, 75-move draw, the pieces before the reform, check by a pinned piece", "1,172", "66", "Archive and reference"],
    ["Tennis", "Game, set, tie-break and match", "152", "4", "Archive"],
    ["Baseball", "Outs, runs, runners left on base, the scorer's check, extra innings, the third strike", "242", "12", "Archive"],
    ["Basketball", "Scoring values, periods and overtime", "75", "5", "Archive"],
    ["Soccer", "Kicks from the penalty mark, league points", "131", "10", "Archive"],
    ["Cricket", "Deliveries, the over, the innings, the result, the eight dismissals and their precedence", "263", "14", "Archive"],
    ["Bridge", "Duplicate scoring table", "168", "9", "Reference"],
    ["Darts", "Finishes of a 501 leg, two texts of the bust rule", "314", "21", "Reference"],
    ["Snooker", "Order of pots, free ball", "126", "7", "Reference"],
    ["Riichi mahjong", "Points from the two counts of a hand, han and fu", "64", "4", "Reference"],
    ["Connect Four", "Drops and four in a row", "134", "8", "Archive"],
    ["Othello", "Flips and passes", "226", "10", "Archive"],
    ["Hex", "Placement and the winning chain", "84", "3", "Reference"],
    ["Go", "Capture, suicide, area score", "104", "4", "Archive and reference"],
    ["Checkers", "Moves, compulsory capture, crowning", "160", "4", "Archive"],
    ["Poker", "Hand ranking, side pots and antes", "152", "5", "Archive"],
    ["Shogi", "Moves, drops, promotion", "284", "4", "Archive and reference"],
    ["Xiangqi", "Moves and the facing generals", "220", "5", "Reference"],
    ["Boxing", "Rounds under three editions", "79", "7", "Theorems only"],
    ["Mixed martial arts", "Minutes under two editions, time formats", "71", "6", "Archive"],
    ["Scoring by three judges", "The ten point must system, the decision and its six results, shared by boxing and mixed martial arts", "204", "12", "Archive"],
    ["Formula 1", "Lap count, time limit, six scales of points", "163", "12", "Archive"],
    ["Drone racing", "A heat of three laps", "31", "4", "Theorems only"],
    ["Tag", "Tag, elimination tag and freeze tag", "78", "5", "Theorems only"],
    ["Dodgeball", "Hits and the catch rule", "80", "3", "Theorems only"],
    ["Game of Life", "Birth and survival on a torus, the four sentences", "116", "10", "Theorems only"],
]}

T["replay"] = {"widths": [1250, 2150, 1900, 1500, 2560], "small": True, "rows": [
    ["Game", "Source", "Compared", "Agree", "Differences and class"],
    ["Football", "A, play-by-play, seasons 2021 to 2026",
     "1,648 final scores. 186,007 downs. 6,374 pre-snap fouls",
     "1,648. 185,639. 6,011",
     "697 one-yard spot differences and 32 first-down edge cases, model, which measures in whole yards. 2 others, record"],
    ["Golf", "A, PGA Tour hole scores, 2021 to 2026",
     "1,928,053 hole scores. 11,227 totals. 212 cut lines",
     "All. 11,183. 211",
     "22 playoff holes, 22 missing or incomplete cards and 1 cut with incomplete cards, record. 31,270 malformed Stableford rows, record"],
    ["Chess", "A, Lichess and TCEC. R, python-chess",
     "4,100 games, 281,070 positions. 300 random games, 135,918 positions", "All",
     "1 of 1,202 recorded results, a win on time after a mating move, record"],
    ["Tennis", "A, Match Charting Project, men, 2020s", "3,671 matches, 603,190 points", "3,655 matches",
     "13 matches under other rules, model. 3 charting slips and 16 wrong match lengths, record"],
    ["Baseball", "A, Retrosheet game logs, 1871 to 2026", "422,387 team lines",
     "419,399 as written. 422,117 with placed runners",
     "2,718 lines, rule. 268 lines, record, of which 267 before 1930. 2 lines, harness"],
    ["Basketball", "A, NBA play-by-play and schedules, 2021 to 2025", "6,461 games", "6,456 scores. 6,457 endings", "3 games to a target score, rule. 5 incomplete files and 13 games with misvalued plays, record"],
    ["Soccer", "A, StatsBomb open data", "36 shootouts", "35", "1 shootout whose record ends while it is still open, record"],
    ["Cricket", "A, Cricsheet, T20 and one-day internationals", "6,227 matches, 5,815 decided without a rain rule", "5,813 results and margins", "2 records that contradict themselves, record. 103 innings closed short of ten wickets, model. 167 miscounted overs, record"],
    ["Connect Four", "A, UCI data set", "67,557 positions", "All", "None. The reading of the archive was inferred"],
    ["Othello", "A, WTHOR, 2021 to 2023", "4,532 games, 271,244 moves", "All", "None"],
    ["Go", "A, KGS, April 2019. R, sgfmill", "1,255 games, 234,980 stones", "All", "None"],
    ["Checkers", "A, Open Checkers Archive", "22,621 games, 1,158,096 moves", "All", "None"],
    ["Poker", "A, PHH hand histories, chiefly the Pluribus sessions", "10,011 hands", "10,003", "8 hands, an odd chip dropped, record"],
    ["Shogi", "A, floodgate, 1 January 2024. R, python-shogi",
     "377 games, 48,042 positions. 150 random games, 35,509 positions",
     "All, and 22 of 22 repetition rulings", "None"],
    ["Xiangqi", "R, Fairy-Stockfish", "400 random games, 76,341 positions", "All", "None"],
    ["Bridge", "R, endplay", "2,940 results", "All", "None"],
    ["Mahjong", "R, mahjong package", "572 table cells", "All", "None"],
    ["Darts", "R, brute force", "200 targets", "All", "None"],
    ["Snooker", "R, independent simulation", "20,000 random breaks", "All", "None"],
    ["Hex", "R, independent search", "6,000 random boards", "All", "None. A weak test, as the fault injection shows"],
]}

T["impact"] = {"widths": [780, 1000, 2180, 1700, 1700, 2000], "small": True, "rows": [
    ["Kind", "Game", "Deviation or rule change", "Cases", "Size", "What it changes"],
    ["Record", "Football", "The spot in whole yards", "697 of 192,381 rulings", "One yard", "Nothing. The down is the same in every case"],
    ["Record", "Football", "A first down after a five-yard foul by the defense", "32 of 6,374 fouls", "Under one yard", "The down. The model awards 31 first downs that officials did not, 23 of them on third or fourth down"],
    ["Record", "Baseball", "The printed check without the placed runner", "2,720 lines in 1,360 games", "One to seven runners a line, 3,788 in all", "Every extra-inning box score since 2020 fails the scorer's check"],
    ["Record", "Baseball", "Early box scores", "268 lines, 267 of them before 1930", "Not measured", "The record does not balance"],
    ["Record", "Chess", "A result recorded against the board", "1 of 1,202 games decided on the board", "The whole point", "The winner. Black mates and the record gives White the game on time"],
    ["Record", "Poker", "The odd chip of a split pot", "8 of 10,011 hands", "One chip, with a big blind of 100", "One chip leaves the table in the record"],
    ["Record", "Golf", "Playoff holes inside a recorded total", "22 of 11,227 totals", "The playoff strokes", "The total, and never the regulation score"],
    ["Record", "Tennis", "A match length listed wrongly", "16 of 3,671 matches", "None", "Nothing in the score"],
    ["Rule", "Golf", "The cut at 65 and ties against 70 and ties [@pgacut]", "179 tournaments", "706 players, up to 25 in one. The line moves in 56 tournaments, by one stroke", "Who plays the weekend"],
    ["Rule", "Chess", "A draw by claim against an automatic draw", "4,000 human games", "45 games with an unclaimed draw, 21 of them with a winner", "Half a point for each of the 11 losers who could have claimed"],
    ["Rule", "Tennis", "Sets against points won", "3,596 completed matches", "200 winners with fewer points, by up to 17. 45 level", "The winner, in 5.6% of matches"],
    ["Rule", "Checkers", "Compulsory capture", "1,158,096 moves", "304,739 positions, 26.3%", "The mover may choose only among captures"],
    ["Rule", "Baseball", "A runner placed on second base in extra innings", "2,127 games before 2020, 1,359 since", "The chance of a further inning falls from 0.55 to 0.28", "How long a level game lasts. The mean falls from 2.22 extra innings to 1.39"],
    ["Rule", "Soccer", "Three points for a win against two", "9 full league seasons, 133 teams", "36 final places change. No champion changes", "The bottom three, in 4 of the 9 seasons"],
    ["Rule", "Soccer", "Five substitutes against three", "3,074 team-matches from June 2020", "2,285 used four or more, 74%", "Who plays"],
    ["Rule", "Basketball", "Overtime against a drawn game", "6,457 games", "331 level after four periods, 5.1%", "Those games would stand as draws"],
    ["Record", "Cricket", "An over miscounted", "167 of 356,298 overs", "One ball too few in 83, one too many in 84", "A ball lost or gained"],
    ["Rule", "Bridge", "The undertrick scale of 1987, by theorem", "Every contract", "Five tricks needed, up from two", "When a sacrifice over a grand slam pays"],
    ["Rule", "Mahjong", "The optional rounding of 1,920 to 2,000, by theorem", "Every hand", "Two combinations of han and fu", "The payment for those two hands only"],
]}

T["termination"] = {"widths": [3300, 3000, 3060], "rows": [
    ["Rule set as modeled", "Result", "Theorem"],
    ["Chess, Laws of 2023", "Ends within 19,478 half-moves", "`play_terminating`, `game_length`"],
    ["Chess, Laws of 2009, no claims", "Need not end", "`play2009_not_terminating`"],
    ["Golf, match play", "Ends with the last hole", "`matchPlay_terminating`"],
    ["Football, one series of downs", "Ends within four downs", "`series_terminating`"],
    ["Connect Four", "Ends within 42 moves", "`game_terminating`"],
    ["Othello", "Ends", "`game_terminating`"],
    ["Hex on n by n cells", "Ends within n squared moves", "`game_terminating`"],
    ["Tennis, one game", "Need not end", "`play_not_terminating`"],
    ["Basketball, with overtime", "Need not end", "`nba_not_terminating`"],
    ["Basketball, four periods only", "Ends within four periods", "`four_periods_terminating`"],
    ["Baseball, extra innings", "Need not end", "`extra_innings_not_terminating`"],
    ["Soccer, kicks from the penalty mark", "Need not end", "`sudden_death_not_terminating`"],
    ["Cricket, one innings", "Need not end", "`innings_not_terminating`"],
    ["Cricket, legal balls only", "Ends within six balls an over", "`fair_only_terminating`"],
    ["Darts, one leg", "Need not end", "`leg_not_terminating`"],
    ["Checkers, moves alone", "Need not end", "`game_not_terminating`"],
    ["Shogi, moves alone", "Need not end", "`game_not_terminating`"],
    ["Xiangqi, moves alone", "Need not end", "`game_not_terminating`"],
]}

T["loops"] = {"widths": [3000, 2460, 1200, 1000, 800, 900], "small": True, "rows": [
    ["Loop", "Theorem", "Cases", "Chance of another round", "Mean rounds", "Longest"],
    ["Tennis, deuce in a game", "`play_not_terminating`", "21,461 games", "0.458", "1.84", "17"],
    ["Cricket, a ball bowled again in an over", "`innings_not_terminating`", "59,674 overs", "0.178", "1.22", "9"],
    ["Baseball, extra innings, 2010 to 2019", "`extra_innings_not_terminating`", "2,127 games", "0.549", "2.22", "11"],
    ["Baseball, extra innings with a placed runner, 2020 to 2026", "`extra_innings_not_terminating`", "1,359 games", "0.282", "1.39", "7"],
    ["Basketball, overtime", "`nba_not_terminating`", "331 games", "0.103", "1.11", "3"],
    ["Soccer, sudden death after five kicks each", "`sudden_death_not_terminating`", "7 shootouts", "0.611", "2.57", "5"],
]}

T["math"] = {"widths": [5360, 1300, 2700], "small": True, "rows": [
    ["Claim", "Kind", "Lean theorems"],
    ["A game of chess under the Laws in force since 2014 ends within 19,478 half-moves.", "Bound", "`Chess.game_length`"],
    ["A half of football of T seconds without fouls holds at most 3T plays, and some half holds exactly 3T.", "Bound, reached", "`Half.half_bound`, `Half.bound_attained`"],
    ["With the extension for a foul by the defense, a half of n + 3 plays exists for every n.", "No bound", "`Half.no_bound_with_fouls`"],
    ["No break in snooker exceeds 147, or 155 after a free ball, and both are reached.", "Bound, reached", "`Snooker.maximum_break`, `maximum_break_exists`"],
    ["The score of one deal of duplicate bridge lies between minus 7,600 and 3,160.", "Bound", "`Bridge.score_bounds`"],
    ["No penalty shootout is decided before the sixth kick.", "Lower bound", "`Soccer.not_decided_before_six`"],
    ["A bout under the Unified Rules of mixed martial arts lasts at most 25 minutes.", "Bound", "`MMA.at_most_25_minutes`"],
    ["On a lap of L meters a Grand Prix has ⌊305,000 / L⌋ + 1 laps, the least number that exceeds 305 km.", "Well defined", "`FormulaOne.laps_exceed`"],
    ["A race with a limit of 7,200 seconds and laps of at most m seconds is over before 7,200 + m seconds.", "Bound", "`Racing.timed_safe`, `timed_terminating`"],
    ["The old chess elephant reaches exactly 8 of the 64 squares from any start. The four elephants of the opening position share no square.", "Structure", "`OldChess.alfil_reaches_eight`, `elephants_never_meet`"],
    ["One move takes the old counsellor to at most 4 squares and the queen to 27, the elephant to at most 4 and the bishop to 13.", "Structure", "`OldChess.reform_mobility`"],
    ["The glider of Life is back in shape one cell down and across after four generations.", "Structure", "`Life.glider_moves`"],
    ["In a box score, plate appearances and placed runners equal runs, runners left on base and the other side's putouts.", "Invariant", "`Baseball.box_score_proves`"],
    ["In freeze tag the runners, free and frozen, never change in number. In dodgeball no player joins or leaves a side.", "Invariant", "`Tag.runners_conserved`, `Dodgeball.squads_conserved`"],
    ["A decision by three judges is the same when the cards are shuffled, and it swaps when the corners swap.", "Symmetry", "`Scorecard.decision_ignores_order`, `decision_symmetric`"],
    ["A fighter can win five of the nine rounds scored by three judges and lose the decision.", "Witness", "`Scorecard.more_rounds_can_lose`"],
    ["The NFL kickoff rule of 2023 agrees with the rule of 2016 except on fair catches behind the 25, and it equals the college rule.", "Comparison", "`Kickoff.amendment_2023_is_narrow`, `nfl_2023_is_the_college_rule`"],
    ["Two wins outscore three second places on the Formula 1 scale of 1991 and on neither later scale.", "Comparison", "`FormulaOne.two_wins_or_three_seconds`"],
]}

T["kickoff"] = {"widths": [2100, 1300, 2600, 2000, 1360], "small": True, "rows": [
    ["Code", "Kick from", "Touchback to", "Fair catch behind the 25", "Reach"],
    ["NFL from 1994", "30", "20", "At the catch", "50"],
    ["NFL from 2011", "35", "20", "At the catch", "45"],
    ["NFL from 2016", "35", "25", "At the catch", "40"],
    ["NFL in 2023", "35", "25", "At the 25", "40"],
    ["NFL in 2024", "35", "30, or 20 after a bounce", "Not modeled", "35"],
    ["NFL from 2025", "35", "35, or 20 after a bounce", "Not modeled", "30"],
    ["College", "35", "25", "At the 25", "40"],
    ["High school", "40", "20", "Not checked", "40"],
]}

T["replay2"] = {"widths": [1700, 2200, 1700, 1100, 2660], "small": True, "rows": [
    ["Comparison", "Archive", "Compared", "Agree", "Differences and class"],
    ["Kickoff editions", "NFL play-by-play, 2009 to 2026", "45,088 kickoffs", "44,935", "134 kick lines off the edition, a penalty carried over or the record. 17 series that start off the spot, a penalty or the record. 2 with no spot, record"],
    ["Plays in a half", "The same", "9,708 halves", "All within the bound", "3,003 of 671,489 timed downs show no time off the clock, against an assumption of the model, not traced"],
    ["Football overtime", "The same", "275 regular season games and 17 postseason games", "All", "None"],
    ["UFC time formats", "UFC results, 1993 to 2026", "9,009 bouts with a format", "All", "None"],
    ["UFC decisions", "The same", "4,136 decisions with three cards", "4,131", "5 names that the cards contradict, record. 10 technical decisions, rule"],
    ["Formula 1 points", "F1DB, 1950 to 2026", "13,124 results", "13,049", "42 half points, 11 shared fastest laps and 10 double points, rule. 12 not traced"],
    ["Formula 1 lap count", "The same, 2018 to 2026", "196 races", "All", "None"],
]}

T["endings"] = {"widths": [1900, 3730, 3730], "small": True, "rows": [
    ["Game", "Play need not end", "Play must end"],
    ["Chess", "Laws of 2009, with no claim of a draw", "Laws since 2014, within 19,478 half-moves"],
    ["Boxing", "London Prize Ring Rules", "A set distance of n rounds"],
    ["Mixed martial arts", "No time limit, as in 1993", "Unified Rules, within 25 minutes"],
    ["Football overtime", "NFL postseason and college, until a side leads", "NFL regular season, one period"],
    ["Football, one half", "With the extension for a foul by the defense", "Without fouls, within 3T plays"],
    ["Basketball", "Overtime while the score is level", "Four periods"],
    ["Cricket, one innings", "With wides and no-balls", "Legal balls only"],
    ["Dodgeball", "With the catch rule", "Hits only"],
    ["Tag", "Tag", "Elimination tag"],
]}

T["deep"] = {"widths": [1900, 2500, 2300, 2660], "small": True, "rows": [
    ["Property", "Football", "Golf", "Chess"],
    ["`Complete`", "Proved", "Proved", "Proved for the ruling on a state"],
    ["`Consistent`", "Fails for the literal clauses, proved. Holds with a priority, proved",
     "Proved", "Holds as written, proved. Fails without the last sentence of 9.6.2, proved"],
    ["`DecidedBy`", "Proved", "Proved for the match verdict and the cut", "Proved for rulings. Open for moves"],
    ["`Safe`", "Proved", "Proved", "Proved"],
    ["`Terminating`", "Proved for a series of downs only", "Proved for match play",
     "Proved, with a bound. Disproved for the 2009 Laws"],
    ["`Symmetric`", "Proved for reachable scores", "Proved for match play", "Tested on 416,988 positions"],
    ["`NoProfitableFoul`", "Proved for one pre-snap foul", "Not applicable", "Not applicable"],
    ["`AgreesOn`", "Proved", "Proved for the cut change from 70 to 65", "Proved for the 2014 amendment"],
]}

T["notations"] = {"widths": [2500, 1900, 900, 1560, 2500], "small": True, "rows": [
    ["Notation", "Size for chess", "Plays a game", "Proves a claim about every position", "How a quiet game stops"],
    ["The Laws in English [@fide2023]", "Articles 3, 5 and 9", "No", "No", "Article 9.6"],
    ["python-chess 2.0.0 [@pythonchess]", "5,000 lines in its core file", "Yes", "No",
     "Tests for the draws of Article 9.6"],
    ["Game Description Language file [@ggprepo]", "1,342 lines, 160 rules", "Yes", "No", "A counter stops play at step 201"],
    ["Ludii file [@ludiirepo]", "207 lines", "Yes", "No", "A draw when a counter reads 99"],
    ["Isabelle/HOL, king and rook endgame [@maric]", "About 12,000 lines", "Yes", "Yes",
     "Repetition and the fifty-move rule are left out"],
    ["Earlier Lean 4 library [@chesslean]", "1,711 lines", "Yes", "Yes, forced wins from set positions", "No draw rules"],
    ["This study", "312 lines of rules, 727 of proof", "Yes", "Yes", "The 75-move rule, with a proof that it suffices"],
]}

T["theorems"] = {"widths": [1500, 2700, 5160], "small": True, "rows": [
    ["Game", "Theorem", "Statement in words"],
    ["Football", "`reachable_iff`, `one_point`", "The scores a game can reach. A score of 1 occurs only against 6 or against 8 and more."],
    ["Football", "`literal_not_consistent`, `prioritized_decidedBy`", "Two clauses overlap at the goal line. With a priority the ruling is a function."],
    ["Football", "`presnap_spot_stable`", "A one-yard error in the spot stays within one yard after a half-the-distance penalty."],
    ["Golf", "`winsBy_iff`", "The margins by which a match over N holes can end."],
    ["Golf", "`cutLine_spec`, `cutLine_unique`, `cutLine_mono`", "The cut line exists and is unique, and a smaller cut number never raises it."],
    ["Chess", "`play_terminating`, `game_length`", "Every game under the present Laws ends, within 19,478 half-moves from the initial position."],
    ["Chess", "`play2009_not_terminating`", "Under the 2009 Laws play without claims can continue forever."],
    ["Chess", "`literal_not_consistent`, `mate_never_repeats`", "The last sentence of Article 9.6.2 is necessary. Article 9.6.1 needs no such sentence."],
    ["Chess", "`amendment_agreesOn`", "The 2014 amendment changes no ruling below a count of 150 half-moves."],
    ["Tennis", "`fewer_points_can_win`, `play_not_terminating`", "A match is won 48 points to 56. A game can return to deuce forever."],
    ["Baseball", "`box_score_proves`, `written_rule_iff`", "Plate appearances and placed runners equal runs, runners left and putouts. The printed check holds exactly when no runner was placed."],
    ["Bridge", "`score_bounds`, `every_trick_counts`", "Scores lie between minus 7,600 and 3,160. One more trick always scores more."],
    ["Bridge", "`old_sacrifice`, `new_sacrifice`", "A seven-spade sacrifice over a vulnerable grand slam profited with two tricks before 1987 and needs five since."],
    ["Darts", "`three_dart_finishes`, `no_eight_dart_leg`", "Three darts finish 2 to 170 except seven scores. Eight darts cannot score 501."],
    ["Snooker", "`maximum_break`, `maximum_with_free_ball`", "No break exceeds 147, or 155 after a free ball."],
    ["Mahjong", "`kiriage_agrees`, `tsumo_at_least_ron`", "The rounding option changes two cells. A self-drawn win collects at least what a win by discard collects, and at most 200 more."],
    ["Connect Four", "`game_safe`, `game_terminating`", "Columns never exceed six discs. A game ends within 42 moves."],
    ["Othello", "`filled_place`, `game_terminating`", "Every move adds exactly one disc. A game ends."],
    ["Hex", "`game_terminating`", "A game on n by n cells ends within n squared moves."],
    ["Go", "`area_minus_territory`, `suicide_rules_differ`", "Area and territory margins differ by the stones played. Two families of rules rule differently on one suicide."],
    ["Checkers", "`capture_is_compulsory`, `game_not_terminating`", "When a capture exists the legal moves are the captures. Two kings can shuffle forever."],
    ["Poker", "`categories_in_order`, `side_pot_example`", "Checked instances of the hand ranking, of a side pot and of an ante."],
    ["Basketball", "`final_not_level`, `nba_not_terminating`", "A finished game has a winner. Overtime need not end."],
    ["Soccer", "`not_decided_before_six`, `sudden_death_not_terminating`", "No shootout is decided before the sixth kick. Sudden death need not end."],
    ["Soccer", "`three_points_handed_out`", "A match hands out three league points, or two when it is drawn."],
    ["Cricket", "`fair_only_terminating`, `innings_not_terminating`", "With legal balls only an innings ends. With wides it need not."],
    ["American football", "`half_bound`, `bound_attained`, `no_bound_with_fouls`", "A half of T seconds without fouls holds at most 3T plays and can hold exactly 3T. With the foul extension no bound holds."],
    ["American football", "`every_amendment_bites`, `amendment_2023_is_narrow`", "Each kickoff amendment changed a ruling. The amendment of 2023 touched only fair catches behind the 25."],
    ["American football", "`nfl_regular_terminating`, `until_decided_not_terminating`", "One overtime period ends a regular season game. Overtime until a side leads need not end."],
    ["Chess", "`alfil_reaches_eight`, `elephants_never_meet`, `reform_mobility`", "The old elephant reaches 8 squares and the four elephants never meet. The reform raised the most squares in one move from 4 to 27 and from 4 to 13."],
    ["Boxing", "`two_editions`, `fifteen_to_twelve`", "The prize ring names no last round and a set distance does. The cut from 15 rounds to 12 removed 540 seconds."],
    ["Mixed martial arts", "`two_editions`, `at_most_25_minutes`", "A bout with no time limit need not end. Under the Unified Rules no bout passes 25 minutes."],
    ["Judges", "`decision_symmetric`, `decision_ignores_order`, `more_rounds_can_lose`", "The decision is fair to the corners and to the order of the judges. A fighter can win five of nine scored rounds and lose."],
    ["Formula 1", "`laps_exceed`, `race_totals`, `two_wins_or_three_seconds`", "The lap count is the least that exceeds the target. A race hands out 101 points on the scale of 2010. Two wins beat three second places only on the scale of 1991."],
    ["Drone racing", "`two_ways_to_end`", "Three laps bound the distance and a time limit bounds the time."],
    ["Tag", "`tag_not_terminating`, `elimination_terminating`, `runners_conserved`", "Tag has no last tag. Elimination tag ends. Freeze tag conserves the runners and need not end."],
    ["Dodgeball", "`hits_terminating`, `catch_not_terminating`, `squads_conserved`", "Hits alone end the game. The catch rule removes the end. No player changes sides."],
    ["Life", "`rule_table`, `glider_moves`, `life_not_terminating`", "A cell is born on three neighbors and survives on two or three. The glider moves one cell in four generations. Life need not end."],
    ["All", "`the_edition_decides_the_ending`", "For nine games one rulebook lets play run without end and another ends it."],
    ["All", "`play_need_not_end`, `play_must_end`", "Ten rule sets need not end and eight must, under one definition."],
    ["Shogi", "`pawn_drop_squares`, `no_mate_by_pawn_drop`", "Checked instances of the two-pawn rule and of the ban on mate by a dropped pawn."],
    ["Xiangqi", "`cannon_needs_a_screen`, `generals_may_not_face`", "Checked instances of the cannon capture and of the facing generals."],
]}

T["sources"] = {"widths": [1400, 5460, 2500], "small": True, "rows": [
    ["Game", "Archive or reference", "Snapshot"],
    ["Football", "nflverse play-by-play releases, seasons 2021 to 2026 [@nflverse]", "Read 23 December 2026. The 2026 season runs through the games played by that date"],
    ["Golf", "Hole scores and leaderboards of the PGA Tour, 2021 to 2026, as hosted by the golfastr package. The scores originate from ESPN [@golfastr]", "Read 23 December 2026"],
    ["Chess", "Lichess open database, standard rated games of January 2013, first 4,000 games [@lichess]. Season 29 Superfinal of the Top Chess Engine Championship, 100 games [@tcec]", "TCEC repository at commit 3dd69a4"],
    ["Tennis", "Match Charting Project, men's points of the 2020s [@mcp]", "Commit 4d704ce of 9 December 2026"],
    ["Baseball", "Retrosheet game logs, 1871 to 2026, in the copy of the Chadwick Baseball Bureau [@retrosheet]", "Commit 9613071 of 16 December 2026"],
    ["Connect Four", "Connect-4 data set of the UCI Machine Learning Repository, donated by Tromp [@c4data]", "Read 23 December 2026"],
    ["Othello", "WTHOR base of the French Othello federation, files for 2021, 2022 and 2023 [@wthor]", "Read 23 December 2026"],
    ["Go", "KGS game records of April 2019, 1,255 games between strong players, as collected at u-go.net [@kgs]", "Read 23 December 2026"],
    ["Checkers", "Open Checkers Archive 2.0, compiled by l'Hoest with Loy [@oca]", "Read 23 December 2026"],
    ["Poker", "PHH data set of hand histories, no-limit hold'em hands [@phh]", "Commit 2834429"],
    ["Shogi", "Floodgate computer shogi server at the University of Tokyo, the 377 games of 1 January 2024 [@floodgate]", "Read 23 December 2026"],
    ["Basketball", "ESPN play-by-play and schedules of the NBA, seasons 2021 to 2025, as released by the sportsdataverse project [@hoopr]", "Read 24 December 2026"],
    ["Soccer", "StatsBomb open data, 3,961 matches in the index, with lineups for all and events for the matches that went to kicks [@statsbomb]", "Read 24 December 2026"],
    ["Cricket", "Cricsheet, men's T20 internationals and one-day internationals [@cricsheet]. The replay of Section 4 reads the 6,227 matches with two innings and compares the 5,815 that have a result and no rain rule. The check of dismissals in Section 5 reads all 6,357", "Read 24 December 2026"],
    ["Football editions", "nflverse play-by-play of the NFL, seasons 2009 to 2026 [@nflverse]", "Read 24 December 2026"],
    ["Mixed martial arts", "UFC fight results and event dates scraped from ufcstats.com [@ufcstats]", "Read 24 December 2026"],
    ["Formula 1", "F1DB race results and races, CSV release [@f1db]", "Read 24 December 2026"],
    ["References", "python-chess, python-shogi, Fairy-Stockfish, sgfmill, endplay and the mahjong package", "Versions in Section 3.6"],
]}


T["faults"] = {"widths": [1450, 1750, 3000, 3160], "small": True, "rows": [
    ["Test", "Class in the check of statutes", "Lean statement", "Where it appears"],
    ["Conflict", "Conflicting rules", "`Book.conflict b f = true`, which refutes `Consistent`", "Cricket, chess, football and the decision of the judges, each closed by a clause or by practice"],
    ["Gap", "Gap", "`Book.gap b f = true`, which refutes `Complete`", "The short bust rule of darts and the four sentences of Life"],
    ["Dead clause", "Impossible rules", "`Book.dead b cases` is not empty", "None in the three texts tested"],
    ["Impossible duty", "Impossible rules", "`¬ CanEnd r over s`, or `Stuck r over s`", "A darts player left on 1 under the short bust rule"],
    ["Circular term", "Circular definition", "Lean does not accept the definition", "None. Chess avoids one by Articles 3.1.3 and 3.9.1"],
    ["Paying foul", "Inverted rules", "`NoProfitableFoul` fails", "The bridge sacrifice before 1987"],
    ["Cliff or reversal", "No class", "`jump f x`, the change for one more unit", "Bridge, the golf cut, tennis and the cards of the judges"],
    ["Judgment", "No class", "`Book.withJudge b judge`, for every `judge`", "Golf, baseball, soccer and the cards of the judges"],
]}

T["audit"] = {"widths": [1750, 2700, 2350, 2560], "small": True, "rows": [
    ["Rule text", "Fault in the reading without the clause", "What closes it", "Lean theorems"],
    ["Cricket, the eight dismissals", "One ball gives two dismissals in all 28 pairs of methods", "Laws 32.2, 33.5 and 39.1.2 order 14 pairs, and the order of events decides the rest", "`each_law_not_consistent`, `bowled_or_caught_settles`, `fourteen_pairs_ordered`"],
    ["Chess, the end of the game", "A mate on the 75th quiet move is a win and a draw", "The last sentence of Article 9.6.2", "`literal_not_consistent`, `written_sound`"],
    ["Football, the first touch of a pass", "An end who steps out and returns is eligible and commits a foul. Without one word, so does a receiver whom a foul forced out", "Article 6 as an exception to Article 5, and the word legally", "`articles_alone_conflict`, `the_word_legally_matters`, `sound`"],
    ["Football, the ruling on a down", "A gain to the goal line is a touchdown and a new series", "No article. The articles that end the down on a score", "`literal_not_consistent`, `prioritized_sound`"],
    ["Judges, the six results by decision", "Three level cards are a unanimous draw and a majority draw", "Reading two judges as exactly two, or the order of the clauses", "`at_least_two_not_consistent`, `exactly_two_decides`"],
    ["Darts, the bust rule", "Zero without a double has no ruling, and a player left on 1 can never finish", "The two further cases of the full rule", "`short_not_complete`, `short_strands`, `full_sound`, `full_safe`, `full_can_end`"],
    ["Life, the four sentences", "Eight of 18 cases have no sentence", "The reader, who keeps an empty cell empty", "`sentences_gaps`, `sentences_not_complete`, `default_gives_the_rule`"],
    ["Bridge, the penalties before 1987", "A sacrifice over a grand slam pays with two tricks", "The amendment of 1987", "`old_sacrifice`, `new_sacrifice`"],
    ["Soccer, two offenses at once", "The ruling depends on how the referee ranks them", "The referee", "`one_offense_punished`, `ranking_decides`"],
    ["Baseball, the third strike", "None. Three clauses give eight cases one ruling each", "Nothing is needed", "`sound`, `every_clause_live`, `song_conflicts`"],
    ["Chess, check and the legal move", "None. Attack does not depend on legality", "Articles 3.1.3 and 3.9.1", "`pinned_piece_gives_check`"],
    ["Chess and Othello, no legal move", "None. Every such position has a ruling", "Articles 5.1.1 and 5.2.1 in chess, the pass in Othello", "`no_deadlock`"],
]}

T["theorems"]["rows"] += [
    ["Rule logic", "`not_consistent_of_conflict`, `decidedBy`", "A case with a conflict refutes consistency. A text with no gap and no conflict is decided by its first applicable clause."],
    ["Rule logic", "`officials_agree_outside_gaps`, `ranking_decides`", "Two officials can differ only where the text has a gap. Where the text asks for the more serious of two offenses, the ruling depends on the ranking."],
    ["Cricket", "`each_law_not_consistent`, `bowled_or_caught_settles`, `fourteen_pairs_ordered`", "The Laws of dismissal read one at a time give two dismissals. Three precedence clauses order 14 of the 28 pairs."],
    ["Darts", "`short_not_complete`, `short_strands`", "Under the short bust rule zero without a double has no ruling, and no line of play ends a leg from a score of 1."],
    ["Darts", "`full_sound`, `full_safe`, `full_can_end`", "The full bust rule has one ruling for every visit, never leaves a score of 1, and can end the leg from every score of 2 or more."],
    ["Baseball", "`sound`, `every_clause_live`, `song_conflicts`", "The three clauses on the third strike give each of eight cases one ruling. Three strikes and out contradicts them in three cases."],
    ["Judges", "`exactly_two_decides`, `at_least_two_not_consistent`", "The six results by decision cover the 27 sets of cards once each if two judges means exactly two, and name one set twice if it means at least two."],
    ["Life", "`sentences_gaps`, `default_gives_the_rule`", "The four sentences leave 8 of 18 cases open. With the default that an empty cell stays empty they equal the rule."],
    ["Chess", "`no_deadlock`, `pinned_piece_gives_check`", "A position with no legal move has a result. A pinned piece gives check."],
    ["Othello", "`no_deadlock`", "A player with no move passes, or the game is over."],
    ["Bridge", "`the_line_is_a_cliff`", "The trick that makes the contract is worth 120 to 3,380 points, and any other trick at least 20."],
    ["All", "`the_fine_print_carries_the_rule`, `what_the_texts_leave_open`", "Four rule texts have a fault without one clause and none with it. Three texts leave named cases open."],
]
T["process"] = {"widths": [1900, 3300, 4160], "small": True, "rows": [
    ["Step", "What it does", "In this case"],
    ["1. Write the text as clauses", "A relation from the facts of a case to a ruling, with one clause for each clause of the text", "Six facts, 64 cases and five clauses of Rules 8-1-5 and 8-1-8"],
    ["2. State hypotheses and settle them", "Lean proves each hypothesis, or proves a case that breaks it", "The articles read alone conflict. With one exception applied there is no gap, no conflict and no dead clause. One word carries a rule. Two amendments are narrow"],
    ["3. Replay the record", "The same definitions, compiled, rule on every recorded case", "12,723 reports of eligibility, 121 catches by ineligible numbers, 140 fouls for illegal touching and 926 for a player downfield"],
    ["4. Classify each difference", "Model, harness, record or rule", "49 catches with no report or tip in the record, classed with the record. 4 fouls with other yards, not traced"],
]}

T["theorems"]["rows"] += [
    ["Football", "`articles_alone_conflict`, `sound`, `first_is_rule`", "The articles on the first touch of a pass conflict when read alone. With the exception applied, each of 64 cases has one ruling, and the procedure gives it."],
    ["Football", "`the_word_legally_matters`, `report_changes_eligibility`, `a_tip_frees_everyone`", "One word separates two items. A report changes eligibility in both directions. After a tip every player may catch the pass."],
    ["Football", "`amendment_2015_is_narrow`, `amendment_2016_is_narrow`, `with_the_ball_and_without`", "Each amendment changes one case. A runner out of bounds ends the play, and a player without the ball may return."],
]

T["analogy"] = {"keep": True, "widths": [1500, 2450, 2650, 2760], "small": True, "rows": [
    ["Part", "Knowledge graph", "Rulebook in Lean", "In this study"],
    ["Content", "Facts, as entities and typed relations", "Rules, as relations from a case to a ruling", "27 rulebooks and one playbook in 7,481 lines"],
    ["Schema", "An ontology or shapes that say which facts are well formed", "Types that say which cases and which rulings exist", "A structure of facts and a list of rulings for each rule text"],
    ["Query", "A graph query returns stored facts", "Evaluation returns the ruling on any case, listed or not", "A replay program compiled from the same definitions"],
    ["Integrity", "Constraints flag facts that break the schema", "Theorems hold for every case, and the kernel checks each one", "419 theorems, none left unfinished"],
    ["Missing content", "A fact that the graph lacks", "A gap, which is a case with no ruling", "The gap test of Section 5"],
    ["Conflicting content", "Two facts that cannot both hold", "A conflict, which is a case with two rulings", "The conflict test of Section 5"],
    ["Check against the world", "Curation against sources", "Replay against a public record of play", "16 archives, and reference programs where no archive exists"],
    ["Use with a language model", "Retrieval grounds what the model asserts", "Proof checking constrains what the model infers", "Not tested here"],
]}

T["card"] = {"keep": True, "widths": [520, 1480, 2280, 600, 1500, 2380, 600], "small": True, "rows": [
    ["No.", "Play", "IF cue", "Go to", "Call", "IF cue", "Go to"],
    ["01", "Inside Zone", "Nickel steps inside", "05", "Mike Blitz", "Run bounces outside", "02"],
    ["02", "Wide Zone", "Backside end chases", "10", "Set the Edge", "Quarterback boots away", "10"],
    ["03", "GT Counter", "End cuts inside the puller", "02", "Spill & Scrape", "Back stretches wide", "02"],
    ["04", "Zone Read", "Linebacker loops out for the quarterback", "01", "Scrape Exchange", "Quarterback keeps handing off", "01"],
    ["05", "Bubble Screen", "Corner jumps the bubble", "09", "Cloud Force", "Slot turns up the sideline", "12"],
    ["06", "RB Slip Screen", "Rushers hang back", "11", "Screen Alert", "Back stays in to block", "12"],
    ["07", "Slant / Flat", "Corners take away slants", "08", "Two-Read", "Slots release vertically", "12"],
    ["08", "Mesh", "Defense crowds the middle", "09", "Cover 3 Buzz", "Four receivers go deep", "12"],
    ["09", "Smash", "Both safeties stay deep", "01", "2-Man", "They run at the light box", "01"],
    ["10", "Boot Flood", "End stays home for the quarterback", "02", "Boot Contain", "Back gets the handoff", "02"],
    ["11", "Dagger", "Safety jumps the dig", "12", "Cover 1 Robber", "Slots threaten both seams", "12"],
    ["12", "Four Verticals", "Defense drops four deep", "07", "Quarters", "Quarterback takes the quick flat", "07"],
]}

T["menus"] = {"keep": True, "widths": [1500, 1500, 1500, 1900, 1500, 1460], "small": True, "rows": [
    ["Situation", "Offense menu", "Defense menu", "Menu play with no answer", "Snaps, 2009 to 2026", "League run share"],
    ["1st & 10", "01, 02, 07", "01, 02, 10", "07 Slant / Flat", "250,535", "48.5%"],
    ["2nd & short", "03, 10, 12", "03, 10, 12", "None", "32,583", "62.0%"],
    ["3rd & 1-2", "01, 03, 04", "01, 03, 04", "None", "25,865", "55.7%"],
    ["3rd & 3-6", "05, 07, 08", "05, 07, 08", "None", "43,279", "10.3%"],
    ["3rd & 7+", "06, 09, 11", "06, 11, 12", "09 Smash", "63,330", "7.2%"],
    ["Red zone", "03, 08, 09", "04, 08, 09", "03 GT Counter", "91,875", "44.1%"],
]}

T["verdicts"] = {"keep": True, "widths": [1900, 3860, 800, 900, 1000, 900], "small": True, "rows": [
    ["Part of the card", "What the record tests", "Tests", "With the card", "No clear difference", "Against the card"],
    ["Menus", "A run against a dropback in each of the six situations", "6", "4", "1", "1"],
    ["Pairings", "The route of the play under the coverage that the call names and under the other six, in two periods", "10", "2", "8", "0"],
    ["IF lines and play text", "The counter against the play when the cue shows, and the play with and without its cue", "4", "2", "1", "1"],
    ["Single menu entries", "One play of a menu against the other dropbacks in that situation", "4", "1", "2", "1"],
    ["All", "", "24", "9", "12", "3"],
]}

T["theorems"]["rows"] += [
    ["Playbook", "`header_gaps`, `header_conflict`, `red_zone_shares_one_play`", "The header of the card has gaps and conflicts. Every conflict on third down leaves one play that both menus name."],
    ["Playbook", "`claimed_cells`, `defense_expects_seven_counters`, `red_zone_slip`", "The two sides claim 24 of 144 matchups and never the same one. The defense expects seven of the twelve counters. One red zone call answers nothing."],
    ["Playbook", "`offense_repeats`, `defense_repeats`, `three_stay_in_step`, `nine_part_ways`", "The IF lines of each side repeat. From three plays the defense's call always answers the offense's play, and from nine it never does after the third snap."],
    ["Playbook", "`four_alignments_of_sixteen`, `covered_slot_costs_five`, `the_screens_need_a_clock`", "Four of sixteen alignments keep four receivers eligible. A covered slot costs five yards. The timing of a screen block decides whether it is a foul."],
]

T["sources"]["rows"] += [
    ["Football playbook", "nflverse play-by-play 2009 to 2026, joined to the participation files 2016 to 2025, the FTN charting files 2022 to 2026 and the players file [@nflverse; @nflcharting]", "Read 24 December 2026. No participation file for 2026 was published by that date"],
]

def _open_rows():
    """Open rows of ../GAMES.md by group, in the order of the file."""
    text = open("../GAMES.md").read()
    part = text[text.index("## Open games"):text.index("## The long tail")]
    out, name = [], None
    for line in part.split("\n"):
        if line.startswith("### "):
            name = line[4:].strip(); out.append([name, 0])
        elif line.startswith("| ") and not line.startswith("| Game |") and name:
            out[-1][1] += 1
    return out

_CAT = {
    "Board games with nothing hidden": ("Chess960, international draughts, renju", "What does the majority-capture rule of draughts leave to choice?"),
    "Cards, dice and tiles": ("Cribbage, backgammon, Scrabble", "Is 29 the highest hand in cribbage?"),
    "Bat and ball": ("Softball, rounders, the rest of baseball", "What does the tiebreak runner do to the scorer's check?"),
    "Goals and tries": ("Rugby, ice hockey, Australian rules football", "Is offside decidable from positions at the moment of the pass?"),
    "Over a net or off a wall": ("Table tennis, badminton, volleyball", "Does a cap on the score force a game to end?"),
    "Targets": ("Tenpin bowling, curling, archery", "Is 300 the highest score in tenpin bowling?"),
    "Combat": ("Judo, fencing, sumo", "Is right of way in fencing decidable from the phrase?"),
    "Races": ("Athletics, swimming, sailing", "Can the right-of-way rules of sailing bind both boats to keep clear?"),
    "Measured marks": ("Jumps and throws, weightlifting, speedcubing", "Does the countback always break a tie?"),
    "Judged by a panel": ("Gymnastics, figure skating, diving", "Can every published score be recomputed from the panel's marks?"),
    "The same game with a classification rule": ("Wheelchair basketball, goalball, boccia", "Are the classes a partition of the athletes?"),
    "The contest around the game": ("League tiebreakers, Swiss pairing, playoff seeding", "Do the tiebreakers give a total order?"),
    "Playground and folk games": ("Musical chairs, hide-and-seek, tug of war", "Does musical chairs end with one winner?"),
    "Video games, puzzles and automata": ("The fifteen puzzle, Tower of Hanoi, esports titles", "Which positions of the fifteen puzzle can be solved?"),
}
_rows = _open_rows()
assert [n for n, _ in _rows] == list(_CAT), [n for n, _ in _rows]
T["catalog"] = {"keep": True, "widths": [2300, 800, 2760, 3500], "small": True, "rows":
    [["How the contest is decided", "Open rows", "Examples", "A first question"]] +
    [[n, str(k), _CAT[n][0], _CAT[n][1]] for n, k in _rows] +
    [["All", str(sum(k for _, k in _rows)), "", ""]]}
print("open rows", sum(k for _, k in _rows))

json.dump(T, open("tables.json", "w"), indent=1, ensure_ascii=False)
print("tables", len(T))
