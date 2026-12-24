#!/usr/bin/env python3
"""Draw the data figures (vector PDF plus PNG preview) from the replay outputs.

    python3 figures/src/make_figures.py <repo root> <output dir>

Every lattice of possible results is asked of the Lean binaries, never recomputed here.
"""
import csv, glob, os, subprocess, sys
from collections import Counter, defaultdict
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib import font_manager as fm
from matplotlib.colors import LinearSegmentedColormap, LogNorm
from matplotlib.patches import Patch

INK, INK2, GRID, AXIS = "#191919", "#666666", "#e7e7e7", "#c2c2c2"
BLUE, ORANGE, WASH, NONE = "#257de0", "#f47230", "#cce3fd", "#efefef"
RAMP = LinearSegmentedColormap.from_list("blue", ["#cce3fd", "#6aabf1", "#257de0", "#0e3d7e"])

for f in glob.glob("/usr/share/texmf/fonts/opentype/public/lm/lmsans*.otf"): fm.fontManager.addfont(f)
plt.rcParams.update({
    "font.family": "Latin Modern Sans", "font.size": 9, "pdf.fonttype": 42,
    "text.color": INK, "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK2,
    "axes.edgecolor": AXIS, "axes.linewidth": 0.6, "axes.spines.top": False, "axes.spines.right": False,
    "xtick.major.width": 0.6, "ytick.major.width": 0.6, "xtick.major.size": 2.5, "ytick.major.size": 2.5,
    "axes.titlesize": 9, "axes.titleweight": "bold", "axes.titlelocation": "left", "legend.frameon": False,
})

def ask(exe, reqs):
    out = subprocess.run([exe], input="\n".join(reqs) + "\n", capture_output=True, text=True, check=True)
    return out.stdout.splitlines()

def rows(path):
    with open(path, newline="") as f: return list(csv.DictReader(f, delimiter="\t"))

def save(fig, outdir, name):
    fig.savefig(os.path.join(outdir, name + ".pdf"))
    fig.savefig(os.path.join(outdir, name + ".png"), dpi=220)
    plt.close(fig)

def cells(ax, n_x, n_y, x0=0, y0=0):
    """A lattice of unit cells separated by surface-colored gaps."""
    ax.set_xlim(x0 - 0.5, x0 + n_x - 0.5); ax.set_ylim(y0 - 0.5, y0 + n_y - 0.5)
    ax.set_aspect("equal")
    for s in ax.spines.values(): s.set_visible(False)
    ax.tick_params(length=0)

def fig2_scores(nfl, outdir):
    exe = os.path.join(nfl, ".lake/build/bin/football-replay")
    fig, (a, b) = plt.subplots(1, 2, figsize=(7.0, 3.55), gridspec_kw={"width_ratios": [1, 1.25]})
    n = 13
    ok = ask(exe, [f"R\t{x}\t{y}" for x in range(n) for y in range(n)])
    cells(a, n, n)
    for i, (x, y) in enumerate((x, y) for x in range(n) for y in range(n)):
        a.add_patch(plt.Rectangle((x - 0.44, y - 0.44), 0.88, 0.88, color=WASH if ok[i] == "1" else NONE, lw=0))
        if ok[i] == "0": a.plot(x, y, marker="x", ms=3.2, mew=0.7, color="#9c9c9c")
    a.set_xticks(range(0, n, 2)); a.set_yticks(range(0, n, 2))
    a.set_xlabel("points, one team"); a.set_ylabel("points, other team")
    a.set_title("(a) Scores the rules allow")
    a.legend(handles=[Patch(color=WASH, label="possible"), Patch(color=NONE, label="impossible")],
             loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=2, handlelength=1, columnspacing=1.5)
    finals = Counter((int(r["home"]), int(r["away"])) for r in rows(os.path.join(nfl, "results/football/finals.tsv")))
    m = 61
    grid = [[finals.get((x, y), 0) or float("nan") for x in range(m)] for y in range(m)]
    cells(b, m, m)
    im = b.imshow(grid, origin="lower", cmap=RAMP, norm=LogNorm(1, max(finals.values())), interpolation="nearest")
    b.set_xticks(range(0, m, 10)); b.set_yticks(range(0, m, 10))
    b.set_xlabel("home team"); b.set_ylabel("away team")
    b.set_title(f"(b) Final scores of {sum(finals.values()):,} games, 2021 to 2026")
    cb = fig.colorbar(im, ax=b, fraction=0.04, pad=0.03, ticks=[1, 2, 5, 10])
    cb.ax.set_yticklabels(["1", "2", "5", "10"]); cb.outline.set_visible(False); cb.set_label("games", color=INK2)
    fig.tight_layout()
    a.set_anchor("N"); b.set_anchor("N")
    save(fig, outdir, "fig2_nfl_scores")

def fig3_residuals(nfl, outdir):
    c = defaultdict(Counter)
    for r in rows(os.path.join(nfl, "results/football/classes.tsv")): c[r["check"], r["season"]][r["class"]] += int(r["count"])
    seasons = sorted({s for _, s in c})
    fig, (a, b) = plt.subplots(1, 2, figsize=(7.0, 2.6))
    def bars(ax, kind, classes, per, title, ylabel):
        bottom = [0.0] * len(seasons)
        for cls, color in classes:
            h = [per * c[kind, s][cls] / sum(c[kind, s].values()) for s in seasons]
            ax.bar(seasons, h, bottom=bottom, width=0.42, color=color, label=cls, edgecolor="white", linewidth=1.2)
            bottom = [x + y for x, y in zip(bottom, h)]
        for s, t in zip(seasons, bottom): ax.text(s, t + max(bottom) * 0.03, f"{t:.1f}", ha="center", va="bottom", fontsize=8)
        ax.set_ylim(0, max(bottom) * 1.22); ax.set_title(title); ax.set_ylabel(ylabel)
        ax.yaxis.grid(True, color=GRID, lw=0.6); ax.set_axisbelow(True); ax.tick_params(axis="x", length=0)
    bars(a, "D", [("one yard", BLUE)], 1000, "(a) Runs and passes", "plays one yard off, per 1,000")
    bars(b, "P", [("one yard", BLUE), ("first-down edge", ORANGE)], 100, "(b) Fouls before the snap", "differences per 100 fouls")
    b.legend(loc="upper center", bbox_to_anchor=(0.5, -0.16), ncol=2, handlelength=1, columnspacing=1.5)
    fig.tight_layout()
    save(fig, outdir, "fig3_nfl_differences_by_season")

def fig5_match(golf, outdir):
    exe = os.path.join(golf, ".lake/build/bin/golf-replay")
    N, ks, ms = 18, range(1, 19), range(1, 11)
    ok = dict(zip(((k, m) for k in ks for m in ms), ask(exe, [f"M\t{N}\t{k}\t{m}" for k in ks for m in ms])))
    fig, ax = plt.subplots(figsize=(7.0, 3.9))
    cells(ax, 18, 10, 1, 1)
    for (k, m), v in ok.items():
        ax.add_patch(plt.Rectangle((k - 0.46, m - 0.44), 0.92, 0.88, color=WASH if v == "1" else NONE, lw=0))
        if v == "1": ax.text(k, m, f"{m} up" if k == N else f"{m}&{N - k}", ha="center", va="center", fontsize=7.2)
    ax.set_xticks(list(ks)); ax.set_yticks(list(ms))
    ax.set_xlabel("hole on which the match ends"); ax.set_ylabel("winner's lead, holes")
    ax.legend(handles=[Patch(color=WASH, label="a result the rules allow"), Patch(color=NONE, label="impossible")],
              loc="upper center", bbox_to_anchor=(0.5, -0.13), ncol=2, handlelength=1, columnspacing=1.5)
    fig.tight_layout()
    save(fig, outdir, "fig5_golf_match_results")

def fig6_cut(golf, outdir):
    ev = rows(os.path.join(golf, "results/golf/cut_events.tsv"))
    pts = Counter((int(r["observed_line"]), int(r["lean_line"])) for r in ev)
    lo, hi = min(min(p) for p in pts) - 1, max(max(p) for p in pts) + 1
    fig, ax = plt.subplots(figsize=(3.6, 3.5))
    ax.plot([lo, hi], [lo, hi], color=INK2, lw=1.0, dashes=(5, 3), zorder=1)
    ax.text(hi - 0.3, hi - 6.2, "model = record", color=INK2, fontsize=8, ha="right")
    for (x, y), n in pts.items():
        off = x != y
        ax.scatter(x, y, s=14 + 9 * n, color=ORANGE if off else BLUE, edgecolor="white", linewidth=1.0, zorder=3)
    off = [r for r in ev if r["observed_line"] != r["lean_line"]]
    for r in off:
        ax.annotate(f"{r['tournament'].title().replace('The Cj Cup', 'CJ Cup')} {r['season']},\ntwo cards incomplete in the archive",
                    (int(r["observed_line"]), int(r["lean_line"])), xytext=(lo + 0.4, hi - 4.6),
                    fontsize=7.5, color=INK, va="bottom", arrowprops=dict(arrowstyle="-", color=INK2, lw=0.6, shrinkB=3,
                                                                     relpos=(0.17, 0)))
    ax.set_xlim(lo, hi); ax.set_ylim(lo, hi); ax.set_aspect("equal")
    ax.set_xticks(range(lo + 1, hi, 3)); ax.set_yticks(range(lo + 1, hi, 3))
    ax.set_xlabel("cut line in the record, strokes after 36 holes"); ax.set_ylabel("cut line from the Lean model")
    ax.grid(True, color=GRID, lw=0.6); ax.set_axisbelow(True)
    fig.tight_layout()
    save(fig, outdir, "fig6_golf_cut_lines")

if __name__ == "__main__":
    nfl = golf = sys.argv[1]; outdir = sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    fig2_scores(nfl, outdir); fig3_residuals(nfl, outdir); fig5_match(golf, outdir); fig6_cut(golf, outdir)
