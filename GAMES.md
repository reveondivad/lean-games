# Every game, and where it stands

This file is the map of the project. It has one row for each game, whether or not any Lean exists for it yet. A finished row names the Lean files and what they were compared with. An open row names where the rules are published and which public record a replay could use, so that whoever takes it up knows where to begin.

The target is every game with a written rule text. Wikipedia keeps a [list of sports](https://en.wikipedia.org/wiki/List_of_sports) that runs to well over a thousand entries, from cricket to stone skipping, and we treat that list as the backlog. We link to it and do not copy it. Any entry on it with a rule text that someone can cite is welcome here as a new row. Board games, card games, puzzles and playground games count as well.

Twenty-seven rulebooks, one playbook and one worked example are in Lean today. The tables below name 143 more starting points. `CONTRIBUTING.md` says how to take one.

## What the marks mean

A game moves through four stages, and a row can stop at any of them. A partial model is welcome as long as it says what it leaves out.

| Stage | What exists | How we know |
|---|---|---|
| Text | The rule text as Lean definitions, clause by clause, with the article of the rulebook named beside each one | The file builds |
| Proofs | At least one of the eight goals of `Rulebook/Goals.lean`, or one clause test of `Rulebook/Logic.lean`, stated and proved | The file builds with no `sorry` |
| Replay | The compiled model run against a public archive of real play, or against an independent program, with every difference traced | `results/<game>/summary.txt` and `mismatches.tsv` |
| Editions | A second edition or a second code of the same rule, with a theorem on what changed | A theorem in the style of `AgreesOn`, or a replay under each edition |

## In Lean today

| Game | Lean files in `Rulebook/` | Proofs | Replay | Editions | Still open |
|---|---|---|---|---|---|
| American football | `Football`, `FootballGoals`, `Kickoff`, `FootballHalf`, `FootballCodes`, `Eligibility` | ✓ | Archive | ✓ | Game clock, kicking game, turnovers, live-ball fouls |
| Golf | `Golf`, `GolfGoals` | ✓ | Archive | | Penalties, relief, concessions, handicaps |
| Chess | `Chess`, `ChessGoals`, `ChessLogic`, `OldChess` | ✓ | Archive and reference | ✓ | Clock, touch-move, draws by claim or agreement |
| Tennis | `Tennis` | ✓ | Archive | | Service, lets, time rules |
| Baseball | `Baseball`, `BaseballLogic` | ✓ | Archive | | Balls and strikes, baserunning |
| Basketball | `Basketball` | ✓ | Archive | | Fouls, clocks, the codes of other bodies |
| Soccer | `Soccer` | ✓ | Archive | | Play itself, from offside to restarts |
| Cricket | `Cricket`, `CricketLogic` | ✓ | Archive | | Rain rule, a side short of batters, other formats |
| Bridge | `Bridge`, `BridgeLogic` | ✓ | Reference | | The auction and the laws of play |
| Darts | `Darts`, `DartsLogic` | ✓ | Reference | ✓ | Games other than 501 |
| Snooker | `Snooker` | ✓ | Reference | | Fouls, misses, the free ball in mid-frame |
| Riichi mahjong | `Mahjong` | ✓ | Reference | | Play, the list of scoring hands, other rule sets |
| Connect Four | `ConnectFour` | ✓ | Archive | | |
| Othello | `Othello`, `OthelloLogic` | ✓ | Archive | | |
| Hex | `Hex` | ✓ | Reference | | The swap rule, and a real archive |
| Go | `Go` | ✓ | Archive and reference | | Life and death, the rule sets of other bodies |
| Checkers | `Checkers` | ✓ | Archive | | Draws by claim, other codes |
| Poker | `Poker` | ✓ | Archive | | Betting rounds in general |
| Shogi | `Shogi` | ✓ | Archive and reference | | Impasse rule, declared wins |
| Xiangqi | `Xiangqi` | ✓ | Reference | | Perpetual check and chase |
| Boxing | `Boxing`, `Scorecard`, `ScorecardLogic` | ✓ | | ✓ | Fouls, knockdown rules, a record of bouts |
| Mixed martial arts | `MMA`, `Scorecard` | ✓ | Archive | ✓ | Fouls and point deductions |
| Formula 1 | `Racing`, `FormulaOne` | ✓ | Archive | ✓ | Safety car, penalties, sprints |
| Drone racing | `DroneRacing` | ✓ | | | A record of heats |
| Tag | `Tag` | ✓ | | | |
| Dodgeball | `Dodgeball` | ✓ | | | A federation rule book |
| Game of Life | `Life`, `LifeLogic` | ✓ | | | Other rules of the same family |
| A play caller's card for football | `Playbook` | ✓ | Archive | | A card that a team uses |
| Rock paper scissors | `Examples/RockPaperScissors`, outside `Rulebook/` | ✓ | | | The worked example of `CONTRIBUTING.md`. A record of real throws |

## Open games

Nobody has started these. The tables group games by how a contest is decided, because that decides the shape of the Lean model. Each row gives the body that publishes the rules, a public record where we know of one, and a first question that a theorem or a replay could answer.

The entries are leads and not verified sources. Federations rename themselves and amend their rules every year, so confirm the edition you read and put its date in your file.

### Board games with nothing hidden

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Chess960 | FIDE Laws of Chess, Chess960 rules | Lichess variant database | Is castling well defined from all 960 starts? |
| Chess variants (Atomic, Antichess, Crazyhouse, Horde, King of the Hill, Racing Kings, Three-check) | Lichess variant pages | Lichess variant database | Which variants must end? |
| International draughts | World Draughts Federation (FMJD) | Lidraughts game exports | What does the majority-capture rule leave to choice? |
| Other draughts codes (Russian, Brazilian, Italian, Turkish) | National federations | None known | Which theorems of `Checkers.lean` survive each code? |
| Go under other rule sets | Chinese, Japanese, AGA and New Zealand rules | Server game records | Where do two rule sets score one position differently? |
| Janggi | Korea Janggi Association | None known | |
| Makruk | Thai chess rules | None known | Do the counting rules force an end? |
| Gomoku and renju | Renju International Federation | Renju game databases | Are Black's forbidden moves decidable from the board? |
| Nine men's morris | Traditional | Exhaustive search | Does play end without a repetition rule? |
| Mancala games (kalah, oware) | Traditional | Exhaustive search on small boards | Does every sowing end? |
| Tic-tac-toe | Traditional | Exhaustive search | It is in Lean elsewhere (`PRIOR_ART.md`, entry 24). Port it to the eight goals |
| Abstract games (Amazons, Lines of Action, Havannah, Arimaa) | Designers' rules | Game servers | Pick one and prove that it ends |

### Cards, dice and tiles

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Contract bridge, auction and play | World Bridge Federation, Laws of Duplicate Bridge | Published hand records | Is every legal auction finite? |
| Mahjong, play and other rule sets | World Riichi Championship rules, Mahjong Competition Rules | Server game logs | Do two rule sets score one hand differently? |
| Poker, betting | Poker Tournament Directors Association | PHH data set | Does every betting round end? |
| Backgammon | National federations' tournament rules | None known | What do the doubling cube and the Crawford rule guarantee? |
| Cribbage | American Cribbage Congress | Exhaustive enumeration | Prove that the highest hand is 29 and that no hand scores 19 |
| Scrabble | NASPA and WESPA rules | Woogles and cross-tables game records | How do the challenge rules of the two bodies differ? |
| Dominoes | Federation rules by variant | None known | Who wins a blocked game? |
| Blackjack | House rules | Simulation | Is the dealer's procedure a function of the cards? |
| Skat | International Skat Order | None known | Does bidding always end with one declarer? |
| Trick-taking games (hearts, spades, euchre, whist) | Published rule books | None known | |
| Trading card games (Magic, Pokémon) | Publishers' comprehensive rules | None known | Magic is known to be Turing complete (`PRIOR_ART.md`, entry 34). Start with the structure of one turn |

### Bat and ball

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Baseball, play | Official Baseball Rules | Retrosheet event files, Statcast pitches | Model the count and the infield fly rule |
| Softball | WBSC and NCAA rule books | None known | What does the tiebreak runner do to the scorer's check? |
| Cricket, rain and formats | MCC Laws, ICC playing conditions | Cricsheet | State the rain rule as a function and test it on shortened matches |
| Rounders | Rounders England | None known | |
| Kickball | World Adult Kickball Association | None known | |
| Pesäpallo, lapta, stoolball | National bodies | None known | |

### Goals and tries

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Soccer, play | IFAB Laws of the Game | StatsBomb open data | Is offside decidable from positions at the moment of the pass? |
| Futsal, beach soccer | FIFA | None known | Which Laws change, and what follows? |
| Rugby union | World Rugby, Laws of the Game | None known | Scoring values by edition |
| Rugby league | International Rugby League | None known | Does the tackle count force a turnover? |
| Rugby sevens | World Rugby | None known | |
| Canadian football | CFL rule book | None known | Add a fourth code to `FootballCodes.lean` |
| College football, play | NCAA rule book | CollegeFootballData | Replay the college overtime rule on college games |
| Australian rules football | AFL, Laws of Australian Football | AFL Tables | The score is six times goals plus behinds. Check every match |
| Gaelic football, hurling | GAA Official Guide | None known | |
| Basketball, play and codes | NBA, FIBA and NCAA rule books | NBA play-by-play | Fouls, the bonus and the shot clock, code by code |
| 3x3 basketball | FIBA 3x3 rules | None known | A game ends in two ways. Can both hold at once? |
| Netball | World Netball | None known | |
| Handball | International Handball Federation | None known | |
| Water polo | World Aquatics | None known | |
| Ice hockey | IIHF and NHL rule books | NHL play-by-play | How many skaters can penalties take off the ice? |
| Field hockey | International Hockey Federation (FIH) | None known | |
| Lacrosse | World Lacrosse, NCAA | None known | |
| Bandy, floorball, roller hockey | Their federations | None known | |
| Ultimate | WFDF and USA Ultimate | None known | The players are the officials. Who decides a disputed call? |
| Kabaddi | International Kabaddi Federation, Pro Kabaddi | None known | |
| Polo, polocrosse | National associations | None known | |
| Quadball | International Quadball Association | None known | A game from fiction with a real rule book |
| Korfball, tchoukball | Their federations | None known | |

### Over a net or off a wall

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Tennis, the rest | ITF Rules of Tennis | Match Charting Project | Service, lets, and the deciding set by event |
| Table tennis | ITTF Handbook | None known | Does the expedite system force a game to end? |
| Badminton | BWF Laws of Badminton | None known | Does the cap on a game force it to end? |
| Squash | World Squash, Singles Rules | None known | |
| Volleyball | FIVB rules | None known | Compare side-out scoring with rally scoring |
| Beach volleyball | FIVB rules | None known | |
| Pickleball | USA Pickleball rule book | None known | Only the serving side scores. Must a game end? |
| Padel | International Padel Federation | None known | |
| Racquetball, real tennis, pelota, sepak takraw, fistball | Their federations | None known | |

### Targets

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Tenpin bowling | USBC and International Bowling Federation | None known | Prove that 300 is the highest score |
| Pool (eight-ball, nine-ball, ten-ball) | World Pool-Billiard Association | None known | |
| Carom billiards | Union Mondiale de Billard | None known | |
| Snooker, the rest | WPBSA rules | Published frame scores | Fouls, misses, and the free ball in mid-frame |
| Curling | World Curling | Published linescores | Who holds the last stone after a blank end? |
| Lawn bowls, bocce, pétanque | Their federations | None known | |
| Archery | World Archery | Published results | Compare the set system with cumulative score |
| Shooting | ISSF | Published results | |
| Disc golf | PDGA rules | PDGA scores | |
| Croquet | World Croquet Federation | None known | |
| Golf, the rest | R&A and USGA, Rules of Golf | PGA Tour hole scores | Penalties, relief, and the handicap system |
| Darts, other games | World Darts Federation | None known | Cricket and the shorter legs |

### Combat

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Judo | International Judo Federation | Published results | Does golden score always end? |
| Wrestling | United World Wrestling | None known | Do the tie criteria always name a winner? |
| Fencing | FIE rules | None known | Is right of way decidable from the phrase? |
| Taekwondo | World Taekwondo | None known | |
| Karate | World Karate Federation | None known | |
| Sumo | Japan Sumo Association | Sumo Reference bout results | Does every bout end with a winner? |
| Kendo | International Kendo Federation | None known | |
| Kickboxing, Muay Thai | Their federations | None known | |
| Brazilian jiu-jitsu | IBJJF rule book | None known | Do points, advantages and penalties give a total order? |
| Boxing and mixed martial arts, the rest | Unified rules and commission codes | UFC bout records | Fouls and point deductions |

### Races

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Athletics, track | World Athletics, Technical Rules | Published results | Compare the editions of the false start rule |
| Road running, race walking | World Athletics | Published results | |
| Swimming | World Aquatics | Published results | |
| Rowing, canoeing | World Rowing, International Canoe Federation | Published results | |
| Cycling | UCI regulations | None known | Points classifications as a function of placings |
| Speed skating, short track | International Skating Union | Published results | When does a referee advance a skater who fell? |
| Alpine and cross-country skiing | FIS | Published results | |
| Biathlon | International Biathlon Union | Published results | Penalty loop or added minute, by event |
| Triathlon | World Triathlon | Published results | |
| Horse racing, greyhound racing | National authorities | None known | |
| Motorsport series (MotoGP, NASCAR, IndyCar, rallying, endurance, Formula E) | The series' rule books | None known | Points scales and playoff formats, as in `FormulaOne.lean` |
| Formula 1, the rest | FIA regulations | F1DB | Safety car, penalties, sprints |
| Sailing | World Sailing, Racing Rules of Sailing | None known | Can the right-of-way rules bind both boats to keep clear? |
| Bobsleigh, skeleton, luge | IBSF, International Luge Federation | Published results | |
| Orienteering | International Orienteering Federation | None known | |
| Air racing, sled dog racing, pigeon racing | Their bodies | None known | |

### Measured marks

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Athletics, jumps and throws | World Athletics, Technical Rules | Results with every attempt | Does the countback always break a tie? |
| Weightlifting | International Weightlifting Federation | Published results | The order of attempts and the tie rule |
| Powerlifting | International Powerlifting Federation | OpenPowerlifting | |
| Ski jumping | FIS | Published results | Wind and gate compensation as a formula |
| Speedcubing | WCA Regulations | WCA results export | What does a failed attempt do to an average? |
| Strongman, highland games | Their bodies | None known | |

### Judged by a panel

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Artistic and rhythmic gymnastics | FIG Code of Points | Published results | |
| Figure skating | ISU judging system | ISU protocols for each event | Recompute every score from the panel's marks |
| Diving | World Aquatics | Published results | Drop the extreme marks, then multiply by the difficulty |
| Artistic swimming, trampoline | World Aquatics, FIG | Published results | |
| Freestyle skiing, snowboard | FIS | Published results | |
| Surfing | World Surf League | Heat scores | The priority rule |
| Skateboarding, breaking | World Skate, World DanceSport Federation | None known | |
| Sport climbing | World Climbing | Published results | Compare the combined formats |
| Dressage, show jumping, eventing | FEI | Published results | |
| Rodeo | Professional Rodeo Cowboys Association | None known | |
| Dog agility, dog shows | FCI and national kennel clubs | None known | |
| Aerobatics, skydiving | FAI Sporting Code | None known | |

### The same game with a classification rule

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Wheelchair basketball | International Wheelchair Basketball Federation | None known | The cap on classification points on court |
| Wheelchair rugby | World Wheelchair Rugby | None known | The same question with its own cap |
| Wheelchair tennis | ITF | None known | What the second bounce changes |
| Goalball | International Blind Sports Federation | None known | |
| Boccia | World Boccia | None known | |
| Para athletics, para swimming | World Para Athletics, World Para Swimming | Published results | Are the classes a partition of the athletes? |

### The contest around the game

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Decathlon, heptathlon | World Athletics scoring tables | Published results | Do the tables rise with the mark? |
| Modern pentathlon | UIPM | Published results | |
| League tables and tiebreakers | Competition regulations | League results | Do the tiebreakers give a total order? |
| NFL playoff seeding | NFL tiebreaking procedures | nflverse standings | How often does the procedure reach the coin toss? |
| Swiss pairing | FIDE Handbook, Dutch system | Tournament report files | Does a legal pairing always exist? |
| Rating systems | FIDE rating regulations | Published rating lists | Recompute the ratings from the results |
| Draft lotteries, seeding | League rules | League records | |
| Salary caps and transactions | Collective bargaining agreements | None known | RuleArena tests language models on these rules for basketball (`PRIOR_ART.md`, entry 69) |

### Playground and folk games

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Musical chairs | As played | None | Prove that it ends with one winner |
| Hide-and-seek, capture the flag, red rover, four square | As played | None | Write the rules down first. That is most of the work |
| Hopscotch, marbles, jacks, conkers | As played | None | |
| Tug of war | Tug of War International Federation | None known | |
| Stone skipping and other one-clause contests | Event rules | None | The shortest rulebooks, as in Section 7 of the paper |

### Video games, puzzles and automata

| Game | Rule text | A record to replay | A first question |
|---|---|---|---|
| Esports titles (League of Legends, Dota 2, Counter-Strike) | Publishers' tournament rules | OpenDota and similar match records | Win conditions and overtime formats |
| Fighting games, speedrunning | Event and category rules | None known | |
| Life-like automata, Wireworld, Langton's ant | Their definitions | Exhaustive on small grids | Extend `Life.lean` to a family of rules |
| Fifteen puzzle | Its definition | Exhaustive on small boards | Prove that half the positions cannot be solved |
| Tower of Hanoi | Its definition | None | Prove that n disks need 2^n − 1 moves |
| Sokoban, peg solitaire, Lights Out | Their definitions | Exhaustive on small boards | |
| Sudoku, Minesweeper | Their definitions | None | A grid as a question of consistency |

## The long tail

The tables above are a start. Wikipedia's list also holds sports with animals, air sports, board sports, orienteering, beach versions of court games and many regional games, and most of them have no row here yet. To add one, find its rule text, name a record if one is public, and send a row for the table it fits. A row with a rule text and no Lean is a contribution.

A game may already be in Lean somewhere else. Say so in the row and link it. `PRIOR_ART.md` lists the earlier work we know of.

## Playbooks

A rulebook says what is legal and a playbook says what to choose. `Playbook.lean` takes one card for football through the same steps, and Section 9 of the paper reports what carried over. Opening books in chess, bidding systems in bridge, basic strategy in blackjack and a cricket captain's field settings are texts of the same kind. A row for one of them belongs here as well.
