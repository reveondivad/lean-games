"""Figures for the comparison of rule editions.

Usage: figures_editions.py <results dir> <figure dir>

  fig_editions.png  each season of an archive replayed under every edition of a rule: NFL kickoffs
                    and Formula 1 points. The edition in force explains the season and the others do not.
  fig_kickoff.png   what the kickoff amendments did to returns, touchbacks and field position
  fig_modern.png    the UFC from no time limit to rounds of five minutes
  fig_bounds.png    two proved bounds beside the record: plays in a half, and seconds in a bout
"""
import collections, csv, os, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap

INK, SOFT, GRID = "#191919", "#666666", "#e6e6e6"
BLUE, ORANGE, AQUA, YELLOW, GRAY = "#257de0", "#f47230", "#00b894", "#f2a600", "#9a9a9a"
SEQ = LinearSegmentedColormap.from_list("seq", ["#f1f1f1", "#bcd7f6", BLUE, "#0f4f9e"])


def tsv(path):
    return list(csv.DictReader(open(path), delimiter="\t"))


def style(ax):
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    for s in ("left", "bottom"):
        ax.spines[s].set_color("#bbbbbb")
    ax.tick_params(colors=SOFT, length=2, width=0.5)


def editions(resdir, path):
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7.5})
    k = tsv(os.path.join(resdir, "kickoff", "matrix.tsv"))
    f = tsv(os.path.join(resdir, "f1", "matrix.tsv"))
    ked = ["nfl1994", "nfl2011", "nfl2016", "nfl2023", "nfl2024", "nfl2025"]
    klab = ["1994  kick from the 30", "2011  kick from the 35", "2016  touchback to the 25",
            "2023  fair catch to the 25", "2024  touchback to the 30 or 20", "2025  touchback to the 35 or 20"]
    fed = ["s1950", "s1960", "s1961", "s1991", "s2003", "s2010"]
    flab = ["1950  8 for a win, five places", "1960  sixth place scores", "1961  9 for a win",
            "1991  10 for a win", "2003  eight places score", "2010  25 for a win, ten places"]
    fig = plt.figure(figsize=(6.5, 4.6), dpi=300)
    ax = fig.add_axes([0.30, 0.565, 0.68, 0.33])
    M = [[100 * int(r[e]) / max(1, int(r["dead_kickoffs"])) for r in k] for e in ked]
    ax.imshow(M, cmap=SEQ, vmin=0, vmax=100, aspect="auto")
    for j, r in enumerate(k):
        for i, e in enumerate(ked):
            v = M[i][j]
            ax.text(j, i, f"{v:.0f}", ha="center", va="center", fontsize=5.6, color="white" if v > 55 else SOFT)
        i = ked.index(r["in_force"])
        ax.add_patch(plt.Rectangle((j - 0.5, i - 0.5), 1, 1, fill=False, edgecolor=INK, linewidth=1.0))
    ax.set_xticks(range(len(k))); ax.set_xticklabels([r["season"][2:] for r in k])
    ax.set_yticks(range(6)); ax.set_yticklabels(klab, color=INK)
    ax.set_xticks([x - 0.5 for x in range(len(k) + 1)], minor=True); ax.set_yticks([y - 0.5 for y in range(7)], minor=True)
    ax.grid(which="minor", color="white", linewidth=1.2); ax.tick_params(which="both", length=0)
    ax.set_title("(a) NFL kickoffs that end dead, seasons 2009 to 2026. Share that each edition explains, %", loc="left", fontsize=8, color=INK, x=-0.43)
    bx = fig.add_axes([0.30, 0.10, 0.68, 0.33])
    N = [[100 * int(r[e]) / max(1, int(r["results"])) for r in f] for e in fed]
    bx.imshow(N, cmap=SEQ, vmin=0, vmax=100, aspect="auto")
    years = [int(r["season"]) for r in f]
    ticks = [j for j, y in enumerate(years) if y % 10 == 0]
    bx.set_xticks(ticks); bx.set_xticklabels([years[j] for j in ticks])
    bx.set_yticks(range(6)); bx.set_yticklabels(flab, color=INK)
    bx.set_yticks([y - 0.5 for y in range(7)], minor=True)
    bx.grid(which="minor", axis="y", color="white", linewidth=1.2); bx.tick_params(which="both", length=0)
    force = lambda y: 0 if y < 1960 else 1 if y < 1961 else 2 if y < 1991 else 3 if y < 2003 else 4 if y < 2010 else 5
    xs, ys = [], []
    for j, y in enumerate(years):
        xs += [j - 0.5, j + 0.5]; ys += [force(y) - 0.5, force(y) - 0.5]
    bx.plot(xs, ys, color=INK, linewidth=1.0)
    bx.plot(xs, [v + 1 for v in ys], color=INK, linewidth=1.0)
    bx.set_title("(b) Formula 1 results in places 1 to 6, seasons 1950 to 2026. Share that each points scale explains", loc="left", fontsize=8, color=INK, x=-0.43)
    for a in (ax, bx):
        for s in a.spines.values():
            s.set_visible(False)
    cax = fig.add_axes([0.30, 0.025, 0.22, 0.018])
    cb = fig.colorbar(matplotlib.cm.ScalarMappable(norm=matplotlib.colors.Normalize(0, 100), cmap=SEQ), cax=cax, orientation="horizontal")
    cb.set_ticks([0, 50, 100]); cb.set_ticklabels(["0%", "50%", "100%"]); cb.outline.set_visible(False); cax.tick_params(length=0, colors=SOFT, labelsize=6.5)
    fig.text(0.54, 0.028, "of the season explained, with the edition in force outlined", fontsize=6.8, color=SOFT, va="center")
    fig.savefig(path, dpi=300); plt.close(fig)


def kickoff(resdir, path):
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7.5})
    s = tsv(os.path.join(resdir, "kickoff", "seasons.tsv"))
    x = [int(r["season"]) for r in s]
    ret = [100 * int(r["returns"]) / int(r["kickoffs"]) for r in s]
    tb = [100 * int(r["touchbacks"]) / int(r["kickoffs"]) for r in s]
    st = [float(r["mean_start"]) for r in s]
    fig, (ax, bx) = plt.subplots(2, 1, figsize=(6.5, 4.3), dpi=300, sharex=True,
                                 gridspec_kw={"height_ratios": [1.5, 1], "hspace": 0.16, "left": 0.085, "right": 0.9, "top": 0.8, "bottom": 0.08})
    marks = [(2010.5, "2011\nkick from\nthe 35"), (2015.5, "2016\ntouchback\nto the 25"), (2022.5, "2023\nfair catch\nto the 25"),
             (2023.5, "2024\ndynamic,\nto the 30"), (2024.5, "2025\nto the\n35")]
    for a in (ax, bx):
        for xv, _ in marks:
            a.axvline(xv, color="#bbbbbb", linewidth=0.7, linestyle=(0, (3, 2)), zorder=1)
        style(a); a.grid(True, axis="y", color=GRID, linewidth=0.5); a.set_axisbelow(True)
    place = [(0.0, 104, "center"), (0.0, 104, "center"), (-0.1, 104, "right"), (0.0, 126, "center"), (0.1, 104, "left")]
    for (xv, lab), (dx, yv, ha) in zip(marks, place):
        ax.text(xv + dx, yv, lab, ha=ha, va="bottom", fontsize=6.2, color=SOFT, linespacing=1.05, clip_on=False)
    ax.plot([2023.5, 2023.5], [100, 125], color="#bbbbbb", linewidth=0.7, linestyle=(0, (3, 2)), clip_on=False)
    ax.plot(x, ret, color=BLUE, linewidth=2, marker="o", markersize=4, markeredgecolor="white", markeredgewidth=0.6, zorder=3)
    ax.plot(x, tb, color=ORANGE, linewidth=2, marker="s", markersize=4, markeredgecolor="white", markeredgewidth=0.6, zorder=3)
    ax.text(x[-1] + 0.35, ret[-1], "returned", color=INK, va="center", fontsize=7); ax.text(x[-1] + 0.35, tb[-1], "touchback", color=INK, va="center", fontsize=7)
    for j, dx, dy in ((1, 0, 6), (2, 0.45, 6), (14, 0, -7), (15, 0.5, -5), (16, -0.5, 4)):
        ax.text(x[j] + dx, ret[j] + dy, f"{ret[j]:.0f}", ha="center", va="center", fontsize=6.4, color=INK)
    ax.set_ylim(0, 100); ax.set_ylabel("Share of kickoffs, %", color=INK)
    bx.plot(x, st, color=BLUE, linewidth=2, marker="o", markersize=4, markeredgecolor="white", markeredgewidth=0.6, zorder=3)
    for j in (1, 2, 7, 15, 16):
        bx.text(x[j], st[j] + 1.3, f"{st[j]:.1f}", ha="center", va="bottom", fontsize=6.4, color=INK)
    bx.set_ylim(18, 34); bx.set_ylabel("Mean start of the\nnext series, yard line", color=INK)
    bx.set_xticks(x); bx.set_xticklabels([str(v)[2:] for v in x]); bx.set_xlabel("Regular season", color=INK)
    bx.set_xlim(x[0] - 0.6, x[-1] + 0.6)
    fig.savefig(path, dpi=300); plt.close(fig)


def modern(resdir, path):
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7.5})
    y = tsv(os.path.join(resdir, "mma", "years.tsv"))
    x = [int(r["year"]) for r in y]
    n = [int(r["bouts"]) for r in y]
    fig, (ax, bx) = plt.subplots(2, 1, figsize=(6.5, 4.4), dpi=300, sharex=True,
                                 gridspec_kw={"height_ratios": [1, 1.25], "hspace": 0.2, "left": 0.085, "right": 0.985, "top": 0.93, "bottom": 0.085})
    parts = [("no_time_limit", ORANGE, "no time limit"), ("other_limited", YELLOW, "one long period, or rounds with overtime"),
             ("five_minute_rounds", BLUE, "three or five rounds of five minutes")]
    bottom = [0.0] * len(x)
    for key, col, lab in parts:
        v = [100 * int(r[key]) / m for r, m in zip(y, n)]
        ax.bar(x, v, bottom=bottom, width=0.78, color=col, edgecolor="white", linewidth=0.6, label=lab, zorder=2)
        bottom = [a + b for a, b in zip(bottom, v)]
    ax.set_ylim(0, 100); ax.set_ylabel("Share of bouts, %", color=INK)
    ax.legend(frameon=False, fontsize=6.6, ncol=3, loc="lower left", bbox_to_anchor=(0.0, 1.0), handlelength=1.0, columnspacing=1.2)
    longest = [int(r["longest_seconds"]) / 60 for r in y]
    mean = [float(r["mean_seconds"]) / 60 for r in y]
    dec = [100 * int(r["decisions"]) / m for r, m in zip(y, n)]
    bx.plot([2000.5, x[-1] + 0.5], [25, 25], color=INK, linewidth=0.8, linestyle=(0, (3, 2)), zorder=1)
    bx.text(x[-1] + 0.4, 26, "25 minutes, the most the Unified Rules allow", ha="right", va="bottom", fontsize=6.6, color=INK)
    bx.plot(x, longest, linestyle="none", marker="D", markersize=4.2, color=ORANGE, markeredgecolor="white", markeredgewidth=0.6, zorder=3, label="longest bout of the year")
    bx.plot(x, mean, color=BLUE, linewidth=2, marker="o", markersize=3.6, markeredgecolor="white", markeredgewidth=0.6, zorder=3, label="mean bout")
    i = max(range(len(x)), key=lambda j: longest[j])
    bx.annotate(f"{longest[i]:.0f} minutes, {x[i]}", (x[i], longest[i]), xytext=(x[i] + 1.2, longest[i] - 1), fontsize=6.6, color=INK, va="center")
    bx.set_ylim(0, 40); bx.set_ylabel("Minutes fought", color=INK); bx.set_xlabel("Year", color=INK)
    bx.legend(frameon=False, fontsize=6.6, loc="upper right", bbox_to_anchor=(1.0, 0.56), handlelength=1.4)
    bx.set_xlim(x[0] - 0.7, x[-1] + 0.7)
    for a in (ax, bx):
        style(a); a.grid(True, axis="y", color=GRID, linewidth=0.5); a.set_axisbelow(True)
    fig.savefig(path, dpi=300); plt.close(fig)
    return dec


def bounds(resdir, path):
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7.5})
    h = tsv(os.path.join(resdir, "half", "plays_per_half.tsv"))
    b = tsv(os.path.join(resdir, "mma", "bouts.tsv"))
    fig, (ax, bx) = plt.subplots(1, 2, figsize=(6.5, 2.75), dpi=300, gridspec_kw={"wspace": 0.27, "left": 0.085, "right": 0.985, "top": 0.86, "bottom": 0.17})
    xs = [int(r["plays"]) for r in h]; ys = [int(r["halves"]) for r in h]
    ax.bar(xs, ys, width=[0.9 * v / 77 for v in xs], color=BLUE, zorder=2)
    ax.set_xscale("log"); ax.set_xlim(30, 9000)
    ax.axvline(5400, color=INK, linewidth=1.0, linestyle=(0, (3, 2)))
    top = max(ys)
    ax.text(4900, top * 0.97, "proved bound\n5,400 plays", ha="right", va="top", fontsize=6.8, color=INK)
    ax.text(130, top * 0.62, f"{sum(ys):,} halves\nmost plays {max(xs)}", ha="left", va="center", fontsize=6.8, color=INK)
    ax.annotate("", xy=(5400, top * 0.3), xytext=(max(xs) + 6, top * 0.3), arrowprops=dict(arrowstyle="<->", color=SOFT, linewidth=0.7))
    ax.text(770, top * 0.33, f"{5400 / max(xs):.0f} times the fullest half", ha="center", va="bottom", fontsize=6.6, color=SOFT)
    ax.set_xticks([50, 100, 500, 1000, 5000]); ax.set_xticklabels(["50", "100", "500", "1,000", "5,000"]); ax.minorticks_off()
    ax.set_xlabel("Plays in a half, logarithmic scale", color=INK); ax.set_ylabel("Halves", color=INK)
    ax.set_title("(a) Football. Plays in a half of regulation", loc="left", fontsize=8.2, color=INK)
    three = [int(r["seconds_fought"]) for r in b if r["scheduled_seconds"] == "900"]
    c = collections.Counter(min(29, s // 30) for s in three)
    full = sum(1 for s in three if s == 900)
    vals = [100 * c[i] / len(three) for i in range(30)]
    bx.bar([i * 0.5 + 0.25 for i in range(30)], vals, width=0.45, color=BLUE, zorder=2)
    bx.axvline(15, color=INK, linewidth=1.0, linestyle=(0, (3, 2)))
    bx.text(14.1, max(vals) * 0.97, f"proved bound\n15 minutes\n\n{100 * full / len(three):.0f}% of bouts\nend on it", ha="right", va="top", fontsize=6.8, color=INK)
    bx.set_xlim(0, 16.5); bx.set_xticks([0, 5, 10, 15])
    bx.set_xlabel("Minutes fought", color=INK); bx.set_ylabel("Share of bouts, %", color=INK)
    bx.set_title(f"(b) UFC. {len(three):,} bouts of three rounds", loc="left", fontsize=8.2, color=INK)
    for a in (ax, bx):
        style(a); a.grid(True, axis="y", color=GRID, linewidth=0.5); a.set_axisbelow(True)
    fig.savefig(path, dpi=300); plt.close(fig)
    return len(three), full, max(three)


if __name__ == "__main__":
    res, out = sys.argv[1], sys.argv[2]
    editions(res, os.path.join(out, "fig_editions.png"))
    kickoff(res, os.path.join(out, "fig_kickoff.png"))
    modern(res, os.path.join(out, "fig_modern.png"))
    print(bounds(res, os.path.join(out, "fig_bounds.png")))
