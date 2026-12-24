"""Two summary figures of the paper.

Usage: figures.py <results dir> <overview png> <rules png>

  overview  every comparison of a model with a record or a reference on one page: the share of
            items that the model does not reproduce, by class of difference, beside the share of
            damaged inputs that the same comparison flags
  rules     four rule changes measured on recorded play: the golf cut, tennis points against
            sets, league points for a win, and the number of substitutes

The counts of the overview are those of results/*/summary.txt and of the fault-injection runs.
The rules figure reads results/impact/golf_cut.tsv, results/tennis/margins.tsv,
results/soccer/ranks.tsv and results/soccer/summary.txt.
"""
import collections, csv, os, re, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

INK, SOFT, GRID = "#191919", "#666666", "#e6e6e6"
BLUE, ORANGE, AQUA, YELLOW, GRAY = "#257de0", "#f47230", "#00b894", "#f2a600", "#9a9a9a"
CLASS = {"model": (BLUE, "o"), "record": (ORANGE, "s"), "rule": (AQUA, "D"), "harness": (YELLOW, "^"), "untraced": (GRAY, "v")}

# label, items compared, differences by class, share of damaged inputs flagged (None where not run)
ARCHIVE = [
    ("Football, final scores", 1648, {}, None),
    ("Football, downs and fouls", 192381, {"model": 729, "record": 2}, None),
    ("Golf, hole scores", 1928053, {}, None),
    ("Golf, totals", 11227, {"record": 44}, None),
    ("Golf, cut lines", 212, {"record": 1}, None),
    ("Chess, positions", 416988, {}, None),
    ("Chess, results on the board", 1202, {"record": 1}, None),
    ("Tennis, matches", 3671, {"model": 13, "record": 3}, 1.0),
    ("Baseball, box-score lines", 422387, {"rule": 2718, "record": 268, "harness": 2}, 422303 / 422387),
    ("Basketball, final scores", 6461, {"record": 5}, 6458 / 6461),
    ("Basketball, endings", 6461, {"rule": 3, "record": 1}, 1.0),
    ("Soccer, shootouts", 36, {"record": 1}, 1.0),
    ("Cricket, results", 5815, {"record": 2}, 2526 / 5815),
    ("Cricket, innings", 11626, {"model": 103, "untraced": 7}, None),
    ("Connect Four, positions", 67557, {}, None),
    ("Othello, moves", 271244, {}, 4531 / 4532),
    ("Go, stones", 234980, {}, 1213 / 1255),
    ("Checkers, moves", 1158096, {}, 1.0),
    ("Poker, hands", 10011, {"record": 8}, 1.0),
    ("Shogi, positions", 83551, {}, 1.0),
]
REFERENCE = [
    ("Xiangqi, positions", 76341, {}, 1.0),
    ("Bridge, scores", 2940, {}, 1.0),
    ("Mahjong, table cells", 572, {}, 1.0),
    ("Darts, targets", 200, {}, None),
    ("Snooker, breaks", 20000, {}, 14332 / 20000),
    ("Hex, boards", 6000, {}, 216 / 6000),
]


def style(ax):
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    for s in ("left", "bottom"):
        ax.spines[s].set_color("#bbbbbb")
    ax.tick_params(colors=SOFT, length=2, width=0.5)


def overview(path):
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7.5})
    rows = ARCHIVE + [None] + REFERENCE
    n = len(rows)
    fig, (ax, bx) = plt.subplots(1, 2, figsize=(6.5, 5.5), dpi=300, sharey=True,
                                 gridspec_kw={"width_ratios": [2.3, 1], "wspace": 0.06, "left": 0.235, "right": 0.965, "top": 0.895, "bottom": 0.092})
    ZERO = 4e-7
    ys, labels = [], []
    for i, row in enumerate(rows):
        y = n - 1 - i
        if row is None:
            continue
        name, items, diff, flagged = row
        ys.append(y); labels.append(name)
        ax.plot([2e-7, 2e-1], [y, y], color=GRID, linewidth=0.5, zorder=0)
        if not diff:
            ax.plot([ZERO], [y], marker="o", markersize=4.2, markerfacecolor="white", markeredgecolor=SOFT, markeredgewidth=0.8, zorder=3)
        xs = []
        for k, v in diff.items():
            c, m = CLASS[k]
            ax.plot([v / items], [y], marker=m, markersize=5, color=c, markeredgecolor="white", markeredgewidth=0.6, zorder=3, linestyle="none")
            xs.append(v / items)
        if len(xs) > 1:
            ax.plot([min(xs), max(xs)], [y, y], color="#bbbbbb", linewidth=0.8, zorder=1)
        ax.text(1.5e-1, y, f"{items:,}", ha="right", va="center", fontsize=6.3, color=SOFT)
        if flagged is None:
            bx.text(0.02, y, "not run", ha="left", va="center", fontsize=6.3, color=GRAY)
        else:
            bx.barh([y], [flagged], height=0.62, color=BLUE, zorder=2)
            txt = "all" if flagged == 1.0 else f"{100 * flagged:.2f}%" if flagged > 0.999 else f"{100 * flagged:.1f}%"
            if flagged > 0.75:
                bx.text(flagged - 0.03, y, txt, ha="right", va="center", fontsize=6.3, color="white")
            else:
                bx.text(flagged + 0.03, y, txt, ha="left", va="center", fontsize=6.3, color=INK)
    ax.set_xscale("log"); ax.set_xlim(2e-7, 2e-1)
    ax.set_xticks([ZERO, 1e-5, 1e-4, 1e-3, 1e-2])
    ax.set_xticklabels(["none", "1 in\n100,000", "1 in\n10,000", "1 in\n1,000", "1 in\n100"])
    ax.minorticks_off()
    ax.set_yticks(ys); ax.set_yticklabels(labels, color=INK)
    ax.set_ylim(-0.8, n - 0.2)
    ax.set_xlabel("Share of items that the model does not reproduce", color=INK)
    ax.set_title("Where model and record part", loc="left", fontsize=8.5, color=INK, pad=20)
    ax.text(1.5e-1, n - 0.25, "items", ha="right", va="bottom", fontsize=6.3, color=SOFT)
    sep = n - 1 - len(ARCHIVE)
    ax.text(2.4e-7, sep, "against a reference program only", ha="left", va="center", fontsize=6.3, color=SOFT, style="italic")
    handles = [plt.Line2D([], [], marker=m, color=c, linestyle="none", markersize=5, markeredgecolor="white", markeredgewidth=0.6, label=k)
               for k, (c, m) in CLASS.items()]
    handles.append(plt.Line2D([], [], marker="o", linestyle="none", markersize=4.2, markerfacecolor="white", markeredgecolor=SOFT, markeredgewidth=0.8, label="no difference"))
    ax.legend(handles=handles, loc="lower left", bbox_to_anchor=(-0.02, 1.0), ncol=6, frameon=False, fontsize=6.6, handletextpad=0.2, columnspacing=1.0)
    bx.set_xlim(0, 1.0); bx.set_xticks([0, 0.5, 1.0]); bx.set_xticklabels(["0", "50%", "100%"])
    bx.set_xlabel("Damaged inputs flagged", color=INK)
    bx.set_title("Does it notice damage?", loc="left", fontsize=8.5, color=INK, pad=20)
    bx.grid(True, axis="x", color=GRID, linewidth=0.5); bx.set_axisbelow(True)
    for a in (ax, bx):
        style(a)
    bx.tick_params(axis="y", length=0)
    ax.tick_params(axis="y", length=0)
    fig.savefig(path, dpi=300)
    plt.close(fig)


def rules(resdir, path):
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7.5})
    fig, axes = plt.subplots(2, 2, figsize=(6.5, 5.3), dpi=300,
                             gridspec_kw={"wspace": 0.26, "hspace": 0.5, "left": 0.08, "right": 0.985, "top": 0.94, "bottom": 0.085})
    # (a) golf: players between the two cut lines, per tournament
    ax = axes[0][0]
    extra = [int(r["players_between_the_lines"]) for r in csv.DictReader(open(os.path.join(resdir, "impact", "golf_cut.tsv")), delimiter="\t")]
    bins = [(0, 0, "0"), (1, 5, "1-5"), (6, 10, "6-10"), (11, 15, "11-15"), (16, 20, "16-20"), (21, 25, "21-25")]
    counts = [sum(1 for e in extra if lo <= e <= hi) for lo, hi, _ in bins]
    assert sum(counts) == len(extra)
    ax.bar(range(len(bins)), counts, color=[GRAY] + [BLUE] * 5, width=0.72, zorder=2)
    for i, c in enumerate(counts):
        ax.text(i, c + 2, str(c), ha="center", va="bottom", fontsize=6.8, color=INK)
    ax.set_xticks(range(len(bins))); ax.set_xticklabels([b[2] for b in bins])
    ax.set_xlabel("Players cut at 65 and kept at 70, per tournament", color=INK)
    ax.set_ylabel("Tournaments", color=INK); ax.set_ylim(0, max(counts) * 1.14)
    ax.set_title(f"(a) Golf. {sum(extra)} players in {len(extra)} tournaments", loc="left", fontsize=8.2, color=INK)
    # (b) tennis: point margin of the winner
    ax = axes[0][1]
    marg = [int(r["point_margin_of_winner"]) for r in csv.DictReader(open(os.path.join(resdir, "tennis", "margins.tsv")), delimiter="\t")]
    c = collections.Counter(marg)
    xs = sorted(c)
    ax.bar(xs, [c[x] for x in xs], width=0.9, color=[ORANGE if x < 0 else GRAY if x == 0 else BLUE for x in xs], zorder=2)
    behind, level = sum(v for k, v in c.items() if k < 0), c[0]
    ax.axvline(0, color=INK, linewidth=0.6, zorder=3)
    top = max(c.values())
    ax.text(-1.5, top * 0.74, f"{behind} winners\nwith fewer\npoints", ha="right", va="center", fontsize=6.8, color=INK)
    ax.text(max(xs) + 1, top * 0.93, f"{len(marg) - behind - level:,} winners\nwith more points", ha="right", va="center", fontsize=6.8, color=INK)
    ax.set_xlabel("Points of the winner less points of the loser", color=INK)
    ax.set_ylabel("Matches", color=INK); ax.set_xlim(min(xs) - 2, max(xs) + 2)
    ax.set_title(f"(b) Tennis. {len(marg):,} completed matches", loc="left", fontsize=8.2, color=INK)
    # (c) soccer: places under three points for a win and under two
    ax = axes[1][0]
    season = "La Liga 2015/2016"
    rk = [(r["team"], int(r["place_with_three_points"]), int(r["place_with_two_points"]))
          for r in csv.DictReader(open(os.path.join(resdir, "soccer", "ranks.tsv")), delimiter="\t") if r["season"] == season]
    n = len(rk)
    for team, a, b in rk:
        moved = a != b
        ax.plot([0, 1], [a, b], color=ORANGE if moved else "#c9c9c9", linewidth=1.3 if moved else 0.8, zorder=3 if moved else 2,
                marker="o", markersize=2.6, markerfacecolor=ORANGE if moved else "#c9c9c9", markeredgewidth=0)
        ax.text(-0.04, a, f"{team}  {a}", ha="right", va="center", fontsize=5.4, color=INK if moved else SOFT)
        ax.text(1.04, b, str(b), ha="left", va="center", fontsize=5.4, color=INK if moved else SOFT)
    ax.axhline(n - 2.5, color=INK, linewidth=0.5, linestyle=(0, (2, 2)), zorder=1)
    ax.set_xlim(-0.95, 1.2); ax.set_ylim(n + 0.7, 0.3)
    ax.set_xticks([0, 1]); ax.set_xticklabels(["three points\nfor a win", "two points\nfor a win"])
    ax.set_yticks([])
    for s in ("left", "top", "right"):
        ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_visible(False); ax.tick_params(length=0, colors=INK)
    moved_n = sum(1 for _, a, b in rk if a != b)
    ax.set_title(f"(c) Soccer. {moved_n} of {n} places move, {season.replace('/2016', '/16')}", loc="left", fontsize=8.2, color=INK)
    # (d) soccer: substitutes used per team and match
    ax = axes[1][1]
    text = open(os.path.join(resdir, "soccer", "summary.txt")).read()
    eras = {}
    for era in ("before June 2020", "from June 2020"):
        m = re.search(rf"substitutes used per team and match, {era}: ([0-9:, ]+) \(", text)
        eras[era] = {int(a): int(b) for a, b in (p.split(": ") for p in m.group(1).split(", "))}
    ks = list(range(0, 8))
    for j, (era, col) in enumerate((("before June 2020", GRAY), ("from June 2020", BLUE))):
        tot = sum(eras[era].values())
        ax.bar([k + (j - 0.5) * 0.4 for k in ks], [100 * eras[era].get(k, 0) / tot for k in ks], width=0.38, color=col, zorder=2,
               label=f"{era}, {tot:,} team-matches")
    ax.set_xticks(ks); ax.set_xlabel("Substitutes used by one side in one match", color=INK)
    ax.set_ylabel("Share of team-matches, %", color=INK); ax.set_ylim(0, 104)
    ax.legend(frameon=False, fontsize=6.4, loc="upper right", handlelength=1.0, borderaxespad=0.1)
    after = eras["from June 2020"]; four = sum(v for k, v in after.items() if k >= 4)
    ax.set_title("(d) Soccer. Substitutes used per side", loc="left", fontsize=8.2, color=INK)
    ax.text(4.5, 100 * after[5] / sum(after.values()) + 4, f"{four:,} of {sum(after.values()):,}\nuse four or more", ha="center", va="bottom", fontsize=6.6, color=INK)
    for a in (axes[0][0], axes[0][1], axes[1][1]):
        style(a); a.grid(True, axis="y", color=GRID, linewidth=0.5); a.set_axisbelow(True)
    fig.savefig(path, dpi=300)
    plt.close(fig)


if __name__ == "__main__":
    overview(sys.argv[2])
    rules(sys.argv[1], sys.argv[3])
