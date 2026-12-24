/-
The atlas. Assertions that hold across rulebooks, each stated with the one definition of
`Terminating` in `Rulebook/Goals.lean`. The first theorem collects the rule sets in which play
need not end. The second collects the rule sets in which it must.
-/
import Rulebook.ChessGoals
import Rulebook.FootballGoals
import Rulebook.GolfGoals
import Rulebook.Tennis
import Rulebook.Darts
import Rulebook.Baseball
import Rulebook.Basketball
import Rulebook.Soccer
import Rulebook.Cricket
import Rulebook.Checkers
import Rulebook.Shogi
import Rulebook.Xiangqi
import Rulebook.ConnectFour
import Rulebook.Othello
import Rulebook.Hex
import Rulebook.FootballHalf
import Rulebook.FootballCodes
import Rulebook.Boxing
import Rulebook.MMA
import Rulebook.Tag
import Rulebook.Dodgeball
import Rulebook.Life
import Rulebook.CricketLogic
import Rulebook.DartsLogic
import Rulebook.BaseballLogic
import Rulebook.ScorecardLogic
import Rulebook.LifeLogic

namespace Atlas
open Rulebook

/-- Nine rule sets and one retired edition in which play need not end. Each has a loop that
breaks a tie or replays a unit of play: deuce, a missed double, overtime, sudden death, a wide,
an extra inning, and pieces that shuffle. -/
theorem play_need_not_end :
    ¬ Terminating (Tennis.play Tennis.bestOfThree) ∧ ¬ Terminating Darts.leg ∧
    ¬ Terminating Basketball.nba ∧ ¬ Terminating Soccer.shootout ∧
    ¬ Terminating (Cricket.innings 20 none) ∧ ¬ Terminating Baseball.extraInnings ∧
    ¬ Terminating Checkers.game ∧ ¬ Terminating Shogi.game ∧ ¬ Terminating Xiangqi.game ∧
    ¬ Terminating (Chess.play Chess.result2009) :=
  ⟨Tennis.play_not_terminating, Darts.leg_not_terminating, Basketball.nba_not_terminating,
   Soccer.sudden_death_not_terminating, Cricket.innings_not_terminating 20 (by decide),
   Baseball.extra_innings_not_terminating, Checkers.game_not_terminating,
   Shogi.game_not_terminating, Xiangqi.game_not_terminating, Chess.play2009_not_terminating⟩

/-- Eight rule sets in which play must end. Two of them are the bounded forms of rule sets
above: basketball without overtime, and cricket with legal balls only. -/
theorem play_must_end :
    Terminating (Chess.play Chess.result) ∧ Terminating ConnectFour.game ∧
    Terminating Othello.game ∧ (∀ n, Terminating (Hex.game n)) ∧
    (∀ N, Terminating (Golf.matchPlay N)) ∧ Terminating NFL.series ∧
    Terminating Basketball.fourPeriods ∧ (∀ overs, Terminating (Cricket.fairOnly overs)) :=
  ⟨Chess.play_terminating, ConnectFour.game_terminating, Othello.game_terminating,
   Hex.game_terminating, Golf.matchPlay_terminating, NFL.series_terminating,
   Basketball.four_periods_terminating, Cricket.fair_only_terminating⟩

/-- **The edition decides the ending.** Nine games, each under two rulebooks. Under the first
rulebook of each pair play need not end, and under the second it must. The pairs are two
editions in time (chess, boxing, mixed martial arts), two codes of one game (football
overtime), and one rulebook with and without a single clause. -/
theorem the_edition_decides_the_ending :
    (¬ Terminating (Chess.play Chess.result2009) ∧ Terminating (Chess.play Chess.result)) ∧
    (¬ Terminating Boxing.prizeRing ∧ ∀ n, Terminating (Boxing.distance n)) ∧
    (¬ Terminating MMA.noTimeLimit ∧ ∀ n, Terminating (MMA.unified n)) ∧
    (¬ Terminating Codes.untilDecided ∧ Terminating Codes.nflRegular) ∧
    (¬ Terminating Half.fouls ∧ Terminating Half.clean) ∧
    (¬ Terminating Basketball.nba ∧ Terminating Basketball.fourPeriods) ∧
    (¬ Terminating (Cricket.innings 20 none) ∧ ∀ overs, Terminating (Cricket.fairOnly overs)) ∧
    (¬ Terminating Dodgeball.withCatch ∧ Terminating Dodgeball.hitsOnly) ∧
    (¬ Terminating (Tag.tag 2) ∧ Terminating Tag.elimination) :=
  ⟨⟨Chess.play2009_not_terminating, Chess.play_terminating⟩,
   ⟨Boxing.prize_ring_not_terminating, Boxing.distance_terminating⟩,
   ⟨MMA.no_time_limit_not_terminating, MMA.unified_terminating⟩,
   ⟨Codes.until_decided_not_terminating, Codes.nfl_regular_terminating⟩,
   ⟨Half.fouls_not_terminating, Half.clean_terminating⟩,
   ⟨Basketball.nba_not_terminating, Basketball.four_periods_terminating⟩,
   ⟨Cricket.innings_not_terminating 20 (by decide), Cricket.fair_only_terminating⟩,
   ⟨Dodgeball.catch_not_terminating, Dodgeball.hits_terminating⟩,
   ⟨Tag.tag_not_terminating 2 (by decide), Tag.elimination_terminating⟩⟩

/-- The shortest rulebooks here already hold play without an end: one clause of tag, and the
one line of Life. -/
theorem short_rules_long_play :
    (∀ n, 2 ≤ n → ¬ Terminating (Tag.tag n)) ∧ ¬ Terminating Tag.freeze ∧
    ¬ Terminating (Life.life 5) :=
  ⟨Tag.tag_not_terminating, Tag.freeze_not_terminating, Life.life_not_terminating⟩

/-- **The fine print carries the rule.** In each pair a rule text is read twice. The first
reading leaves out one clause of the text and has a conflict, a gap or a stranded player. The
second reading has the clause and has none. The clauses are the priority of a score over a new
series in football, the last sentence of Article 9.6.2 in chess, Laws 32.2 and 33.5 in cricket,
and the last two cases of the bust rule in darts. -/
theorem the_fine_print_carries_the_rule :
    (¬ Consistent NFL.literal ∧ Consistent NFL.prioritized) ∧
    (¬ Consistent Chess.literalRules ∧ Consistent Chess.writtenRules) ∧
    (¬ Consistent (Cricket.eachLaw.literal fun _ => True) ∧
      ∀ f : Cricket.Facts, (f.bowled || f.caught) = true →
        Cricket.withPrecedence.conflict f = false) ∧
    (¬ Complete Darts.short ∧ Complete Darts.full) ∧
    (¬ Safe Darts.short ∧ Safe Darts.full) ∧
    (¬ CanEnd (Darts.playable Darts.short) (fun s => s = 0) 1 ∧
      ∀ s, 2 ≤ s → CanEnd (Darts.playable Darts.full) (fun s => s = 0) s) :=
  ⟨⟨NFL.literal_not_consistent, NFL.prioritized_sound.2⟩,
   ⟨Chess.literal_not_consistent, Chess.written_sound.2⟩,
   ⟨Cricket.each_law_not_consistent, Cricket.bowled_or_caught_settles⟩,
   ⟨Darts.short_not_complete, Darts.full_sound.1⟩,
   ⟨Darts.short_not_safe, Darts.full_safe⟩,
   ⟨Darts.short_strands, Darts.full_can_end⟩⟩

/-- **Every text here is silent or loose somewhere, and each says who decides.** The four
sentences of Life leave eight cases to the reader. The three precedence clauses of cricket leave
fourteen pairs of dismissals in no stated order. The six results by decision name one set of
cards twice when "two judges" is read as at least two. Baseball's third strike is the text with
no fault: three clauses, eight cases, one ruling each. -/
theorem what_the_texts_leave_open :
    (Life.cells.filter Life.sentences.gap).length = 8 ∧
    (Cricket.openPairs Cricket.withPrecedence).length = 14 ∧
    (Scorecard.allCards.filter (Scorecard.text Scorecard.atLeastTwo).conflict).length = 1 ∧
    (∀ f, Baseball.ThirdStrike.text.gap f = false ∧ Baseball.ThirdStrike.text.conflict f = false) :=
  ⟨by decide, Cricket.fourteen_pairs_ordered.2.2, by decide, Baseball.ThirdStrike.sound⟩

end Atlas
