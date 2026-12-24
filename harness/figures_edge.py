"""Figure for the worked edge case: who may be first to touch a forward pass.

Usage: figures_edge.py <results dir> <figure path>
Reads results/eligibility/summary.txt, seasons.tsv and fouls.tsv, written by logic_replay.py.
"""
import csv, os, re, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

INK, SOFT = "#191919", "#666666"
BLUE, ORANGE, AQUA, YELLOW, GRAY = "#257de0", "#f47230", "#00b894", "#f2a600", "#9a9a9a"


def tsv(path):
    return list(csv.DictReader(open(path), delimiter="\t"))


def main(resdir, path):
    d = os.path.join(resdir, "eligibility")
    seasons = tsv(os.path.join(d, "seasons.tsv")); fouls = tsv(os.path.join(d, "fouls.tsv"))
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7})
    fig = plt.figure(figsize=(6.5, 4.5), dpi=300)
    gs = fig.add_gridspec(3, 2, width_ratios=[1.0, 1.0], height_ratios=[1.0, 0.62, 1.0],
                          left=0.01, right=0.985, top=0.95, bottom=0.1, wspace=0.12, hspace=0.75)

    # (a) the ruling as a tree
    ax = fig.add_subplot(gs[:, 0]); ax.set_xlim(0, 10); ax.set_ylim(0, 13.2); ax.axis("off")
    ax.set_title("(a) The ruling on a first touch of a forward pass", fontsize=7.6, color=INK, loc="left", pad=3)

    def box(x, y, w, h, text, fc, tc=INK, bold=False):
        ax.add_patch(FancyBboxPatch((x - w / 2, y - h / 2), w, h, boxstyle="round,pad=0,rounding_size=0.18", fc=fc, ec="none", zorder=3))
        ax.text(x, y, text, ha="center", va="center", fontsize=6.3, color=tc, zorder=4, linespacing=1.15,
                fontweight="bold" if bold else "normal")

    def arrow(p, q, label, lx, ly, ha="center"):
        ax.add_patch(FancyArrowPatch(p, q, arrowstyle="-|>", mutation_scale=6, lw=0.8, color=SOFT, shrinkA=0, shrinkB=0, zorder=2))
        ax.text(lx, ly, label, ha=ha, va="center", fontsize=6.0, color=SOFT)

    qx, lx_, qw, qh = 3.1, 8.2, 5.6, 1.5
    ys = [11.6, 8.6, 5.6, 2.6]
    qs = ["Has a defender or an eligible\nreceiver touched the pass?",
          "Was he eligible at the snap?\nBy his number or his report, and\non an end or a yard behind",
          "Has he been out of bounds\nbefore or during the pass?",
          "Did an opponent's foul force\nhim out, and did he come\nstraight back?"]
    for y, q in zip(ys, qs):
        box(qx, y, qw, qh, q, "#eef3fa")
    leaves = [(ys[0], "Legal", AQUA, "yes"), (ys[1], "Foul, five yards\nRule 8-1-8 (a)", ORANGE, "no"),
              (ys[2], "Legal", AQUA, "no"), (ys[3], "Legal", AQUA, "yes")]
    for y, text, col, lab in leaves:
        box(lx_, y, 2.9, 1.1, text, col, "white", True)
        arrow((qx + qw / 2, y), (lx_ - 1.45, y), lab, (qx + qw / 2 + lx_ - 1.45) / 2, y + 0.3)
    for (y0, y1, lab) in [(ys[0], ys[1], "no"), (ys[1], ys[2], "yes"), (ys[2], ys[3], "yes")]:
        arrow((qx, y0 - qh / 2), (qx, y1 + qh / 2), lab, qx + 0.25, (y0 + y1) / 2, ha="left")
    box(qx, 0.55, 3.6, 0.95, "Foul, loss of down\nRule 8-1-8 (b)", YELLOW, INK, True)
    arrow((qx, ys[3] - qh / 2), (qx, 1.03), "no", qx + 0.25, (ys[3] - qh / 2 + 1.03) / 2, ha="left")

    # (b) reports per season
    ax = fig.add_subplot(gs[0, 1])
    xs = [int(r["season"]) for r in seasons]; v = [int(r["plays with a report"]) for r in seasons]
    ax.bar(xs, v, width=0.72, color=BLUE)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_color("#bbbbbb")
    ax.tick_params(colors=SOFT, length=2, width=0.5); ax.set_yticks([])
    ax.set_xticks(xs[::3] + [xs[-1]] if (xs[-1] - xs[0]) % 3 else xs[::3]); ax.set_xticklabels([str(x)[2:] for x in (xs[::3] + [xs[-1]] if (xs[-1] - xs[0]) % 3 else xs[::3])])
    for x, y in zip(xs, v):
        if x in (xs[0], xs[-1]) or y == max(v):
            ax.text(x, y + 30, f"{y:,}", ha="center", va="bottom", fontsize=6.0, color=INK)
    ax.set_ylim(0, max(v) * 1.18)
    ax.set_xlabel("Season", fontsize=6.5, color=SOFT, labelpad=1)
    ax.set_title("(b) Plays on which a player reports as eligible", fontsize=7.6, color=INK, loc="left", pad=3)

    # (c) catches by ineligible numbers
    ax = fig.add_subplot(gs[1, 1]); ax.axis("off")
    txt = open(os.path.join(d, "summary.txt")).read()
    get = lambda pat: int(re.search(pat + r": (\d+)", txt).group(1))
    parts = [("reported as eligible", get("the player reported as eligible"), AQUA),
             ("pass tipped first", get("the pass was tipped first"), BLUE),
             ("no report or tip\nin the record", get("the record shows no report and no tip"), GRAY)]
    tot = sum(p[1] for p in parts); left = 0
    for lab, n, col in parts:
        ax.barh(0, n - 0.8, left=left + 0.4, height=0.5, color=col)
        ax.text(left + n / 2, 0, str(n), ha="center", va="center", fontsize=6.6, color="white", fontweight="bold")
        ax.text(left + n / 2, -0.38, lab, ha="center", va="top", fontsize=6.0, color=SOFT, linespacing=1.05)
        left += n
    ax.set_xlim(0, tot); ax.set_ylim(-1.0, 0.45)
    ax.set_title(f"(c) {tot} catches by an ineligible number that stood", fontsize=7.6, color=INK, loc="left", pad=3)

    # (d) yards of the illegal touching fouls, by era and number
    ax = fig.add_subplot(gs[2, 1])
    groups = [("eligible number", "to 2015"), ("eligible number", "from 2016"), ("ineligible number", "to 2015"), ("ineligible number", "from 2016")]
    pos = [0, 1, 2.6, 3.6]
    for (who, era), x in zip(groups, pos):
        rows = [r for r in fouls if r["number"] == who and r["era"] == era]
        five = sum(int(r["count"]) for r in rows if r["outcome"] == "5 yards")
        zero = sum(int(r["count"]) for r in rows if r["outcome"] == "0 yards")
        other = sum(int(r["count"]) for r in rows) - five - zero
        b = 0
        small = five + zero + other < 12
        for n, col, lab in [(five, BLUE, "5 yd"), (zero, YELLOW, "0 yd"), (other, GRAY, "")]:
            if n:
                ax.bar(x, n - 0.5, bottom=b + 0.25, width=0.7, color=col)
                if not small and n >= 5:
                    ax.text(x, b + n / 2, f"{n}\n{lab}", ha="center", va="center", fontsize=6.0,
                            color="white" if col != YELLOW else INK, fontweight="bold", linespacing=1.0)
                elif not small:
                    ax.text(x + 0.42, b + n / 2, f"{n} other", ha="left", va="center", fontsize=5.6, color=SOFT)
                b += n
        if small:
            note = f"{five} at 5 yd" + (f"\n{other} other" if other else "")
            ax.text(x, b + 1.5, note, ha="center", va="bottom", fontsize=5.8, color=SOFT, linespacing=1.05)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_color("#bbbbbb")
    ax.set_yticks([]); ax.tick_params(colors=SOFT, length=0)
    ax.set_xticks(pos); ax.set_xticklabels(["to 2015", "from 2016", "to 2015", "from 2016"], fontsize=6.3)
    ax.set_xlim(-0.6, 4.6)
    ax.text(0.5, -0.2, "eligible number", transform=ax.get_xaxis_transform(), ha="center", va="top", fontsize=6.3, color=INK)
    ax.text(3.1, -0.2, "ineligible number", transform=ax.get_xaxis_transform(), ha="center", va="top", fontsize=6.3, color=INK)
    ax.set_title("(d) Yards enforced for illegal touching", fontsize=7.6, color=INK, loc="left", pad=3)
    fig.savefig(path, dpi=300, facecolor="white")
    print("wrote", path)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
