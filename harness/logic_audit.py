"""The rule-logic audit: which test was run on which rulebook, and what it found.

Usage: logic_audit.py <repo dir> <results dir> <figure path>

Every entry names the Lean theorems that carry it. The script refuses to run if a theorem is not
in the source file named, so the table and the figure cannot drift from the proofs.
"""
import collections, csv, os, re, sys

TESTS = ["Conflict", "Gap", "Dead clause", "Impossible duty", "Circular term", "Paying foul",
         "Cliff or reversal", "Judgment"]
CLASSES = {"clean": "proved absent in the text as written",
           "repaired": "present without one clause of the text, absent with it",
           "open": "present in the text, left to the reader or an official",
           "measured": "a property of the scoring, proved and sized"}

# rulebook, test, class, [(file, theorem)], note
A = [
 ("Football, a down", "Conflict", "open", [("FootballGoals", "literal_not_consistent"), ("FootballGoals", "prioritized_sound")],
  "a gain to the goal line is a touchdown and a new series, and no article ranks the two"),
 ("Football, a down", "Gap", "clean", [("FootballGoals", "literal_complete")], "every gain on every down has a ruling"),
 ("Football, a down", "Paying foul", "clean", [("FootballGoals", "offense_presnap_foul_never_gains")],
  "one foul, valued by field position alone"),
 ("Football, a pass", "Conflict", "repaired", [("Eligibility", "articles_alone_conflict"), ("Eligibility", "the_word_legally_matters"), ("Eligibility", "sound")],
  "an end who steps out and returns is eligible under Article 5 and fouls under Article 8, and the word legally separates two items"),
 ("Football, a pass", "Gap", "clean", [("Eligibility", "sound"), ("Eligibility", "first_is_rule")], "all 64 cases of a first touch"),
 ("Football, a pass", "Dead clause", "clean", [("Eligibility", "every_clause_live")], "each of the five clauses decides a case"),
 ("Chess", "Conflict", "repaired", [("ChessGoals", "literal_not_consistent"), ("ChessGoals", "written_sound")],
  "mate on the 75th quiet move is a win and a draw without the last sentence of Article 9.6.2"),
 ("Chess", "Gap", "clean", [("ChessGoals", "written_decidedBy")], "every state has a ruling"),
 ("Chess", "Impossible duty", "clean", [("ChessLogic", "no_deadlock")],
  "no legal move is checkmate or stalemate, Articles 5.1.1 and 5.2.1"),
 ("Chess", "Circular term", "clean", [("ChessLogic", "pinned_piece_gives_check")],
  "attack does not depend on legality, Articles 3.1.3 and 3.9.1"),
 ("Golf", "Conflict", "clean", [("GolfGoals", "verdict_sound"), ("GolfGoals", "cut_sound")], "match verdict and cut line"),
 ("Golf", "Gap", "clean", [("GolfGoals", "verdict_sound"), ("GolfGoals", "cut_sound")], "match verdict and cut line"),
 ("Golf", "Cliff or reversal", "measured", [("GolfGoals", "cutLine_mono"), ("GolfGoals", "madeCut_of_smaller")],
  "one stroke at the cut line decides the weekend"),
 ("Golf", "Judgment", "open", [("Logic", "officials_agree_outside_gaps")], "Rule 20.3 gives uncovered situations to the Committee"),
 ("Cricket", "Conflict", "repaired", [("CricketLogic", "each_law_not_consistent"), ("CricketLogic", "bowled_or_caught_settles"),
  ("CricketLogic", "fourteen_pairs_ordered")],
  "Laws 32.2, 33.5 and 39.1.2 order 14 of the 28 pairs of dismissals, and 14 have no stated order"),
 ("Cricket", "Gap", "clean", [("CricketLogic", "no_gap"), ("CricketLogic", "with_precedence_complete")], "every combination of the eight Laws has a ruling"),
 ("Darts", "Conflict", "clean", [("DartsLogic", "full_sound")], "the full bust rule"),
 ("Darts", "Gap", "repaired", [("DartsLogic", "short_not_complete"), ("DartsLogic", "full_sound")],
  "zero without a double has no ruling in the short bust rule"),
 ("Darts", "Impossible duty", "repaired", [("DartsLogic", "short_strands"), ("DartsLogic", "full_can_end")],
  "a player left on 1 can never finish, and the full rule never leaves 1"),
 ("Baseball", "Conflict", "clean", [("BaseballLogic", "sound")], "the third strike, Rules 5.05(a)(2), 5.09(a)(2) and 5.09(a)(3)"),
 ("Baseball", "Gap", "clean", [("BaseballLogic", "sound")], "the third strike"),
 ("Baseball", "Dead clause", "clean", [("BaseballLogic", "every_clause_live")], "each clause decides a case"),
 ("Baseball", "Judgment", "open", [("Logic", "officials_agree_outside_gaps")], "Rule 8.01(c) gives uncovered points to the umpire"),
 ("Boxing and MMA scoring", "Conflict", "repaired", [("ScorecardLogic", "at_least_two_not_consistent"), ("ScorecardLogic", "exactly_two_decides")],
  "three level cards have two names if two judges means at least two"),
 ("Boxing and MMA scoring", "Gap", "clean", [("ScorecardLogic", "exactly_two_sound")], "all 27 sets of three cards"),
 ("Boxing and MMA scoring", "Dead clause", "clean", [("ScorecardLogic", "every_result_occurs")], "each of the six results occurs"),
 ("Boxing and MMA scoring", "Cliff or reversal", "measured", [("Scorecard", "more_rounds_can_lose")],
  "a fighter can win more rounds on every card and lose"),
 ("Boxing and MMA scoring", "Judgment", "open", [("Scorecard", "decision_symmetric"), ("Scorecard", "decision_ignores_order")],
  "the cards are judgments, and the theorems hold for every card"),
 ("Game of Life", "Conflict", "clean", [("LifeLogic", "sentences_no_conflict")], "the four sentences"),
 ("Game of Life", "Gap", "open", [("LifeLogic", "sentences_gaps"), ("LifeLogic", "sentences_not_complete"), ("LifeLogic", "default_gives_the_rule")],
  "8 of 18 cases have no sentence, and the reader keeps an empty cell empty"),
 ("Othello", "Impossible duty", "clean", [("OthelloLogic", "no_deadlock")], "a player with no move passes, or the game is over"),
 ("Bridge", "Paying foul", "repaired", [("Bridge", "old_sacrifice"), ("Bridge", "new_sacrifice")],
  "a sacrifice over a grand slam paid with two tricks before 1987 and needs five since"),
 ("Bridge", "Cliff or reversal", "measured", [("BridgeLogic", "the_line_is_a_cliff"), ("Bridge", "every_trick_counts")],
  "the trick that makes the contract is worth 120 to 3,380 points, another trick as little as 20"),
 ("Tennis", "Cliff or reversal", "measured", [("Tennis", "fewer_points_can_win")], "the winner can win fewer points"),
 ("Soccer", "Judgment", "open", [("Logic", "one_offense_punished"), ("Logic", "ranking_decides")],
  "Law 5 punishes the more serious of two offenses, and the referee ranks them"),
 ("Formula 1", "Cliff or reversal", "clean", [("FormulaOne", "better_place_scores_more")], "a better place never scores less"),
 ("Mahjong", "Cliff or reversal", "clean", [("Mahjong", "han_monotone")], "more han never scores less"),
]

INK, SOFT = "#191919", "#666666"
BLUE, ORANGE, AQUA, YELLOW, GRAY, VIOLET = "#257de0", "#f47230", "#00b894", "#f2a600", "#9a9a9a", "#8e6bd8"
COL = {"clean": BLUE, "repaired": AQUA, "open": ORANGE, "measured": GRAY}
MARK = {"clean": "C", "repaired": "R", "open": "O", "measured": "M"}


def check(repo):
    missing = []
    for _, _, _, thms, _ in A:
        for f, t in thms:
            src = open(os.path.join(repo, "Rulebook", f + ".lean")).read()
            if not re.search(r"^theorem " + re.escape(t) + r"\b", src, re.M):
                missing.append((f, t))
    if missing:
        sys.exit(f"theorems not found: {missing}")


def write(resdir):
    d = os.path.join(resdir, "logic")
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, "audit.tsv"), "w") as f:
        f.write("rulebook\ttest\tclass\ttheorems\tnote\n")
        for rb, test, cls, thms, note in A:
            f.write(f"{rb}\t{test}\t{cls}\t{', '.join(x + '.' + t for x, t in thms)}\t{note}\n")
    by_cls = collections.Counter(c for _, _, c, _, _ in A)
    by_test = collections.defaultdict(collections.Counter)
    for rb, test, cls, _, _ in A:
        by_test[test][cls] += 1
    books = list(dict.fromkeys(rb for rb, *_ in A))
    thms = {(f, t) for _, _, _, ts, _ in A for f, t in ts}
    lines = ["rule logic, audit of the Lean source",
             f"rulebook sections audited: {len(books)} ({', '.join(books)})",
             f"tests: {len(TESTS)} ({', '.join(TESTS)})",
             f"entries: {len(A)}, carried by {len(thms)} theorems, each found in the source",
             "entries by class: " + ", ".join(f"{c}: {by_cls[c]}" for c in CLASSES)]
    for t in TESTS:
        lines.append(f"  {t}: " + (", ".join(f"{c}: {by_test[t][c]}" for c in CLASSES if by_test[t][c]) or "none"))
    open(os.path.join(d, "summary.txt"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))


def figure(resdir, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import FancyBboxPatch, Circle, FancyArrowPatch
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7})
    fig = plt.figure(figsize=(6.5, 4.75), dpi=300)
    gs = fig.add_gridspec(2, 2, width_ratios=[1.12, 1], height_ratios=[0.86, 1],
                          left=0.005, right=0.995, top=0.955, bottom=0.03, wspace=0.06, hspace=0.3)

    # (a) the audit
    ax = fig.add_subplot(gs[:, 0])
    books = list(dict.fromkeys(rb for rb, *_ in A))
    cell = {(rb, t): c for rb, t, c, _, _ in A}
    x0 = 4.0
    short = {"Boxing and MMA scoring": "Scoring by judges"}
    for j, t in enumerate(TESTS):
        ax.text(x0 + j + 0.12, len(books) + 0.1, t, rotation=52, ha="left", va="bottom", fontsize=6.6, color=INK)
    for i, rb in enumerate(books):
        y = len(books) - 1 - i
        ax.text(x0 - 0.25, y + 0.5, short.get(rb, rb), ha="right", va="center", fontsize=6.8, color=INK)
        for j, t in enumerate(TESTS):
            c = cell.get((rb, t))
            if c is None:
                ax.add_patch(FancyBboxPatch((x0 + j + 0.1, y + 0.1), 0.8, 0.8, boxstyle="round,pad=0,rounding_size=0.08",
                                            fc="#f3f3f3", ec="none"))
            else:
                ax.add_patch(FancyBboxPatch((x0 + j + 0.08, y + 0.08), 0.84, 0.84, boxstyle="round,pad=0,rounding_size=0.1",
                                            fc=COL[c], ec="none"))
                ax.text(x0 + j + 0.5, y + 0.47, MARK[c], ha="center", va="center", fontsize=6.4, color="white", fontweight="bold")
    ly = -1.0
    for k, (c, lab) in enumerate([("clean", "C  proved absent in the text"), ("repaired", "R  a fault without one clause, none with it"),
                                  ("open", "O  left to the reader or an official"), ("measured", "M  proved and sized")]):
        yy = ly - 0.78 * k
        ax.add_patch(FancyBboxPatch((0.15, yy - 0.28), 0.56, 0.56, boxstyle="round,pad=0,rounding_size=0.08", fc=COL[c], ec="none"))
        ax.text(0.43, yy - 0.02, MARK[c], ha="center", va="center", fontsize=5.6, color="white", fontweight="bold")
        ax.text(0.95, yy, lab[3:], ha="left", va="center", fontsize=6.5, color=SOFT)
    ax.set_xlim(0, x0 + len(TESTS) + 0.3)
    ax.set_ylim(ly - 0.78 * 3 - 0.5, len(books) + 3.3)
    ax.axis("off")
    ax.set_title("(a) Eight tests on fifteen rule texts", fontsize=7.6, color=INK, loc="left", pad=3)

    # (b) cricket dismissals by the umpire's call
    ax = fig.add_subplot(gs[0, 1])
    rows = list(csv.DictReader(open(os.path.join(resdir, "logic", "cricket", "dismissals.tsv")), delimiter="\t"))
    group = {"caught": "caught", "caught and bowled": "caught", "bowled": "bowled", "lbw": "lbw", "run out": "run out",
             "stumped": "stumped"}
    order = ["caught", "bowled", "lbw", "run out", "stumped", "other"]
    colors = {"caught": BLUE, "bowled": AQUA, "lbw": YELLOW, "run out": VIOLET, "stumped": ORANGE, "other": GRAY}
    tot = {c: collections.Counter() for c in ("fair", "wide", "noball")}
    for r in rows:
        if r["lean"] != "other":
            tot[r["call"]][group.get(r["kind"], "other")] += int(r["count"])
    names = {"fair": "Fair delivery", "wide": "Wide", "noball": "No ball"}
    for i, c in enumerate(["fair", "wide", "noball"]):
        n = sum(tot[c].values()); left = 0.0
        for k in order:
            w = 100 * tot[c][k] / n
            if w == 0:
                continue
            ax.barh(2 - i, w - 0.5, left=left + 0.25, height=0.5, color=colors[k], edgecolor="none")
            if w >= 9:
                ax.text(left + w / 2, 2 - i, f"{k}\n{tot[c][k]:,}", ha="center", va="center", fontsize=5.7,
                        color="white", fontweight="bold", linespacing=1.0)
            left += w
        ax.text(0, 2 - i + 0.33, f"{names[c]}, {n:,} dismissals", ha="left", va="bottom", fontsize=6.6, color=INK)
    small = [("fair", ["lbw", "run out", "stumped", "other"]), ("wide", ["other"])]
    for c, ks in small:
        i = ["fair", "wide", "noball"].index(c)
        n = sum(tot[c].values())
        txt = ", ".join(f"{k} {tot[c][k]:,}" for k in ks if 0 < 100 * tot[c][k] / n < 9)
        if txt:
            ax.text(100, 2 - i - 0.31, txt, ha="right", va="top", fontsize=5.6, color=SOFT)
    ax.set_xlim(0, 100); ax.set_ylim(-0.35, 2.75)
    ax.axis("off")
    ax.set_title("(b) Cricket: the method of dismissal on each call", fontsize=7.6, color=INK, loc="left", pad=3)

    # (c) the darts bust rule
    ax = fig.add_subplot(gs[1, 1])
    ax.set_xlim(0, 10); ax.set_ylim(0, 7.6); ax.axis("off")
    ax.set_title("(c) Darts: a player on 2 under two texts of the bust rule", fontsize=7.6, color=INK, loc="left", pad=3)

    def node(x, y, label, fc):
        ax.add_patch(Circle((x, y), 0.5, fc=fc, ec="none", zorder=3))
        ax.text(x, y - 0.02, label, ha="center", va="center", fontsize=7.2, color="white", fontweight="bold", zorder=4)

    def arrow(p, q, color=SOFT):
        ax.add_patch(FancyArrowPatch(p, q, arrowstyle="-|>", mutation_scale=7, lw=0.9, color=color,
                                     shrinkA=10.5, shrinkB=10.5, zorder=2))

    def loop(x, y, color):
        ax.add_patch(FancyArrowPatch((x - 0.3, y - 0.42), (x + 0.3, y - 0.42), arrowstyle="-|>", mutation_scale=7, lw=0.9,
                                     color=color, connectionstyle="arc3,rad=2.4", shrinkA=0, shrinkB=0, zorder=2))

    for y, name, is_short in [(5.75, "Short text. A visit that scores more than is required does not count.", True),
                              (2.05, "Full text. A visit that leaves 1 does not count either.", False)]:
        ax.text(0, y + 1.1, name, ha="left", va="center", fontsize=6.2, color=INK)
        node(4.6, y, "2", BLUE); node(8.9, y, "won", AQUA)
        arrow((4.6, y), (8.9, y)); ax.text(6.75, y + 0.16, "double 1", ha="center", va="bottom", fontsize=6.2, color=SOFT)
        if is_short:
            node(1.3, y, "1", ORANGE)
            arrow((4.6, y), (1.3, y)); ax.text(2.95, y + 0.16, "single 1", ha="center", va="bottom", fontsize=6.2, color=SOFT)
            loop(1.3, y, ORANGE)
            ax.text(2.15, y - 1.05, "every visit leaves 1", ha="left", va="center", fontsize=6.2, color=ORANGE)
        else:
            loop(4.6, y, SOFT)
            ax.text(5.45, y - 1.05, "a single 1 is a bust", ha="left", va="center", fontsize=6.2, color=SOFT)
    fig.savefig(path, dpi=300, facecolor="white")
    print("wrote", path)


if __name__ == "__main__":
    repo, resdir, path = sys.argv[1:4]
    check(repo)
    write(resdir)
    figure(resdir, path)
