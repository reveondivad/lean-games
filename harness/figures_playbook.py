"""Figures for the play caller's card.

Usage: figures_playbook.py <results dir> <logic figure path> <record figure path>
Reads results/playbook/*.tsv, written by playbook_replay.py. The arrows and the table come
from card.tsv, which is the Lean model's own account of the card.
"""
import csv, os, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, Circle, Rectangle

INK, SOFT = "#191919", "#666666"
BLUE, ORANGE, AQUA, YELLOW, GRAY = "#257de0", "#f47230", "#00b894", "#f2a600", "#9a9a9a"
VCOL = {"with the card": AQUA, "against the card": ORANGE, "no clear difference": GRAY}
VMARK = {"with the card": "o", "against the card": "s", "no clear difference": "D"}
SIT = {"first10": "1st & 10", "secondShort": "2nd & short", "third12": "3rd & 1-2",
       "third36": "3rd & 3-6", "third7": "3rd & 7+", "redZone": "Red zone"}


def tsv(path):
    return list(csv.DictReader(open(path), delimiter="\t"))


def graph(ax, pos, edges, names, fill, loop, title):
    ax.set_xlim(0, 11.8); ax.set_ylim(0.1, 5.9); ax.axis("off")
    ax.set_title(title, fontsize=7.6, color=INK, loc="left", pad=2)
    r = 0.36
    for a, b in edges:
        (x0, y0), (x1, y1) = pos[a], pos[b]
        back = (b, a) in edges
        rad = 0.32 if back else 0.0
        ax.add_patch(FancyArrowPatch((x0, y0), (x1, y1), arrowstyle="-|>", mutation_scale=6, lw=0.9,
                                     color=fill if (a in loop and b in loop) else SOFT, shrinkA=7.2, shrinkB=7.2,
                                     connectionstyle=f"arc3,rad={rad}", zorder=2))
    for n, (x, y) in pos.items():
        on = n in loop
        ax.add_patch(Circle((x, y), r, fc=fill if on else "white", ec=fill if on else SOFT, lw=0.9, zorder=3))
        ax.text(x, y, f"{n:02d}", ha="center", va="center", fontsize=6.2, color="white" if on else INK,
                fontweight="bold", zorder=4)
        dx, dy, ha, va = names[n][1]
        ax.text(x + dx, y + dy, names[n][0], ha=ha, va=va, fontsize=5.6, color=INK if on else SOFT, zorder=4,
                linespacing=1.0)


def logic(resdir, path):
    d = os.path.join(resdir, "playbook")
    card = tsv(os.path.join(d, "card.tsv"))
    off = {int(r["number"]): r for r in card if r["side"] == "offense"}
    dfn = {int(r["number"]): r for r in card if r["side"] == "defense"}
    counter = {n: int(r["if_line_goes_to"]) for n, r in off.items()}
    adjust = {n: int(r["if_line_goes_to"]) for n, r in dfn.items()}
    answer = {n: int(r["matched_number"]) for n, r in off.items()}
    beats = {n: int(r["matched_number"]) for n, r in dfn.items()}
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7})
    fig = plt.figure(figsize=(6.5, 4.95), dpi=300)
    gs = fig.add_gridspec(3, 2, width_ratios=[1.0, 1.2], height_ratios=[1.0, 1.0, 0.36],
                          left=0.135, right=0.995, top=0.955, bottom=0.02, wspace=0.05, hspace=0.22)

    # (a) the two cards as one table
    ax = fig.add_subplot(gs[0:2, 0])
    ax.set_title("(a) Two cards as one table", fontsize=7.6, color=INK, loc="left", pad=3)
    for k in range(13):
        ax.plot([0.5, 12.5], [k + 0.5, k + 0.5], color="#e3e3e3", lw=0.5, zorder=1)
        ax.plot([k + 0.5, k + 0.5], [0.5, 12.5], color="#e3e3e3", lw=0.5, zorder=1)
    for p in range(1, 13):
        ax.add_patch(Rectangle((answer[p] - 0.38, p - 0.38), 0.76, 0.76, fc=BLUE, ec="white", lw=0.6, zorder=3))
    for c in range(1, 13):
        p = counter[beats[c]]
        ax.add_patch(Rectangle((c - 0.38, p - 0.38), 0.76, 0.76, fc=ORANGE, ec="white", lw=0.6, zorder=3))
    silent = 0
    for p in range(1, 13):
        if beats[adjust[answer[p]]] != counter[p]:
            ax.plot(adjust[answer[p]], counter[p], marker="o", ms=6.2, mfc="white", mec=INK, mew=1.0, zorder=4)
            silent += 1
    ax.set_xlim(0.5, 12.5); ax.set_ylim(12.5, 0.5); ax.set_aspect("equal")
    ax.set_xticks(range(1, 13)); ax.set_yticks(range(1, 13))
    ax.set_xticklabels([f"{n:02d} {dfn[n]['name']}" for n in range(1, 13)], rotation=90, fontsize=5.7)
    ax.set_yticklabels([f"{n:02d} {off[n]['name']}" for n in range(1, 13)], fontsize=5.7)
    ax.tick_params(length=0, pad=2)
    for s in ax.spines.values(): s.set_visible(False)
    ax.set_ylabel("Offense play", fontsize=6.6, color=INK, labelpad=3)
    ax.set_anchor("N")
    lg = fig.add_subplot(gs[2, 0]); lg.axis("off"); lg.set_xlim(0, 1); lg.set_ylim(0, 1)
    lg.text(0.5, 1.0, "Defense call", fontsize=6.6, color=INK, ha="center", va="center")
    lg.add_patch(Rectangle((-0.02, 0.60), 0.045, 0.14, fc=BLUE, ec="none", clip_on=False))
    lg.text(0.05, 0.67, "Call drawn against the play (12 cells)", fontsize=5.9, color=INK, va="center")
    lg.add_patch(Rectangle((-0.02, 0.32), 0.045, 0.14, fc=ORANGE, ec="none", clip_on=False))
    lg.text(0.05, 0.39, "Offense's counter against that call (12 cells)", fontsize=5.9, color=INK, va="center")
    lg.plot([0.003], [0.11], marker="o", ms=5, mfc="white", mec=INK, mew=0.9, clip_on=False)
    lg.text(0.05, 0.11, f"Next matchup on which both cards are silent ({silent} cells)", fontsize=5.9, color=INK, va="center")

    # (b) offense lines
    ax = fig.add_subplot(gs[0, 1])
    pos = {6: (0.8, 4.5), 11: (2.4, 4.5), 12: (4.0, 4.5), 7: (5.6, 4.5), 8: (5.6, 2.8), 9: (5.6, 1.1),
           1: (6.95, 2.8), 5: (8.3, 1.1), 4: (6.95, 4.5), 2: (9.7, 2.8), 10: (9.7, 1.1), 3: (9.7, 4.5)}
    names = {6: ("RB Slip\nScreen", (0, -0.52, "center", "top")), 11: ("Dagger", (0, -0.52, "center", "top")),
             12: ("Four\nVerticals", (0, -0.52, "center", "top")), 7: ("Slant / Flat", (0, 0.5, "center", "bottom")),
             8: ("Mesh", (-0.5, 0, "right", "center")), 9: ("Smash", (-0.5, 0, "right", "center")),
             1: ("Inside Zone", (0.5, 0.12, "left", "center")), 5: ("Bubble Screen", (0, -0.52, "center", "top")),
             4: ("Zone Read", (0.5, 0, "left", "center")), 2: ("Wide\nZone", (0.5, 0, "left", "center")),
             10: ("Boot\nFlood", (0.5, 0, "left", "center")), 3: ("GT\nCounter", (0.5, 0, "left", "center"))}
    graph(ax, pos, [(a, b) for a, b in counter.items()], names, ORANGE, {1, 5, 9, 2, 10},
          "(b) The offense's IF lines end in two loops")

    # (c) defense lines
    ax = fig.add_subplot(gs[1, 1])
    pos = {4: (0.7, 4.5), 9: (0.7, 2.7), 1: (2.3, 3.6), 2: (4.0, 2.7), 10: (4.0, 1.0), 3: (4.0, 4.5),
           12: (8.2, 2.7), 7: (8.2, 1.0), 5: (6.5, 3.6), 6: (7.3, 4.6), 8: (9.1, 4.6), 11: (9.9, 3.6)}
    names = {4: ("Scrape\nExchange", (0.5, 0.05, "left", "center")), 9: ("2-Man", (0, -0.52, "center", "top")),
             1: ("Mike Blitz", (0.05, -0.52, "center", "top")), 2: ("Set the Edge", (0.5, -0.05, "left", "center")),
             10: ("Boot Contain", (0.5, 0, "left", "center")), 3: ("Spill &\nScrape", (0.5, 0, "left", "center")),
             12: ("Quarters", (0.5, -0.14, "left", "center")), 7: ("Two-Read", (0.5, 0, "left", "center")),
             5: ("Cloud\nForce", (-0.5, 0, "right", "center")), 6: ("Screen Alert", (-0.45, 0.5, "center", "bottom")),
             8: ("Cover 3 Buzz", (0.45, 0.5, "center", "bottom")), 11: ("Cover 1\nRobber", (0.5, 0, "left", "center"))}
    graph(ax, pos, [(a, b) for a, b in adjust.items()], names, BLUE, {2, 10, 7, 12},
          "(c) The defense's IF lines end in two other loops")

    # (d) the header on the record
    ax = fig.add_subplot(gs[2, 1])
    hd = tsv(os.path.join(d, "header.tsv"))
    tot = sum(int(r["snaps"]) for r in hd)
    one = sum(int(r["snaps"]) for r in hd if "," not in r["situations"] and r["situations"] != "none")
    gap = sum(int(r["snaps"]) for r in hd if r["situations"] == "none")
    two1 = sum(int(r["snaps"]) for r in hd if "," in r["situations"] and r["plays_both_menus_name"] != "-")
    two0 = sum(int(r["snaps"]) for r in hd if "," in r["situations"] and r["plays_both_menus_name"] == "-")
    segs = [(one, AQUA, "One menu", "white"), (gap, GRAY, "No menu", "white"),
            (two1, YELLOW, "Two menus,\none shared play", INK), (two0, ORANGE, "Two menus,\nno shared play", INK)]
    x = 0
    for j, (k, col, label, tc) in enumerate(segs):
        ax.barh(0, k / tot, left=x, height=0.5, color=col, edgecolor="white", lw=1.0)
        if k / tot > 0.12:
            ax.text(x + k / tot / 2, 0, f"{label}  {k / tot:.1%}", ha="center", va="center", fontsize=6.1, color=tc, fontweight="bold")
        else:
            xm = x + k / tot / 2
            xt, ha = (xm - 0.02, "right") if j == 2 else (1.0, "right")
            yt = -0.78 if j == 2 else 0.62
            ax.annotate(f"{label.replace(chr(10), ' ')}  {k / tot:.1%}", xy=(xm, -0.25 if j == 2 else 0.25), xytext=(xt, yt),
                        fontsize=5.7, color=INK, ha=ha, va="center",
                        arrowprops=dict(arrowstyle="-", color=SOFT, lw=0.6, shrinkA=1, shrinkB=0))
        x += k / tot
    ax.set_xlim(0, 1); ax.set_ylim(-1.05, 0.95); ax.axis("off")
    ax.set_title(f"(d) The header as a rule text, on {tot:,} snaps", fontsize=7.6, color=INK, loc="left", pad=1)
    fig.savefig(path, dpi=300, facecolor="white")
    plt.close(fig)


def rangeplot(ax, rows, title, xlabel, lim, tx=0.0):
    """rows: (label, d, lo, hi, verdict)"""
    n = len(rows)
    ax.axvline(0, color=SOFT, lw=0.7, zorder=1)
    for i, (label, dval, lo, hi, v) in enumerate(rows):
        y = n - 1 - i
        ax.plot([lo, hi], [y, y], color=VCOL[v], lw=1.6, solid_capstyle="round", zorder=2)
        ax.plot(dval, y, marker=VMARK[v], ms=4.2, mfc=VCOL[v], mec="white", mew=0.6, zorder=3)
    ax.set_yticks(range(n)); ax.set_yticklabels([r[0] for r in rows][::-1], fontsize=5.9)
    ax.set_ylim(-0.7, n - 0.3); ax.set_xlim(*lim)
    ax.tick_params(axis="y", length=0, pad=3); ax.tick_params(axis="x", labelsize=5.9, length=2, color=SOFT)
    for s in ("top", "right", "left"): ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_color(SOFT)
    ax.set_xlabel(xlabel, fontsize=6.2, color=INK, labelpad=2)
    ax.set_title(title, fontsize=7.6, color=INK, loc="left", pad=3, x=tx)


def record(resdir, path):
    d = os.path.join(resdir, "playbook")
    menus, pairs, lines, fouls = (tsv(os.path.join(d, f)) for f in ("menus.tsv", "pairings.tsv", "lines.tsv", "fouls.tsv"))
    card = tsv(os.path.join(d, "card.tsv"))
    pname = {int(r["number"]): r["name"] for r in card if r["side"] == "offense"}
    cname = {int(r["number"]): r["name"] for r in card if r["side"] == "defense"}
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 7})
    fig = plt.figure(figsize=(6.5, 5.5), dpi=300)

    # (a) run share: the menu and the league
    ax = fig.add_axes([0.125, 0.665, 0.17, 0.275])
    n = len(menus)
    for i, r in enumerate(menus):
        y = n - 1 - i
        m, lg = int(r["runs_on_menu"]) / 3, float(r["league_run_share"])
        ax.plot([m, lg], [y, y], color="#cfcfcf", lw=1.2, zorder=1)
        ax.plot(lg, y, marker="o", ms=4.4, mfc=GRAY, mec="white", mew=0.6, zorder=3)
        ax.plot(m, y, marker="D", ms=4.2, mfc=INK, mec="white", mew=0.6, zorder=3)
    ax.set_yticks(range(n)); ax.set_yticklabels([SIT[r["situation"]] for r in menus][::-1], fontsize=6.1)
    ax.set_xlim(-0.08, 1.08); ax.set_ylim(-0.7, n - 0.3)
    ax.set_xticks([0, 1 / 3, 2 / 3, 1]); ax.set_xticklabels(["0", "1/3", "2/3", "1"], fontsize=5.9)
    ax.tick_params(axis="y", length=0, pad=3); ax.tick_params(axis="x", length=2, color=SOFT)
    for sp in ("top", "right", "left"): ax.spines[sp].set_visible(False)
    ax.spines["bottom"].set_color(SOFT)
    ax.set_xlabel("Share of runs", fontsize=6.2, color=INK, labelpad=2)
    ax.set_title("(a) Runs on the menu", fontsize=7.6, color=INK, loc="left", pad=3, x=-0.62)
    ax.plot([], [], marker="D", ms=4, mfc=INK, mec="white", ls="none", label="Menu")
    ax.plot([], [], marker="o", ms=4, mfc=GRAY, mec="white", ls="none", label="League")
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.24), ncol=2, frameon=False, fontsize=5.9, handletextpad=0.2, columnspacing=1.0)

    # (b) what pays
    ax = fig.add_axes([0.345, 0.665, 0.27, 0.275])
    rows = [("", float(r["diff"]), float(r["lo"]), float(r["hi"]), r["verdict"]) for r in menus]
    rangeplot(ax, rows, "(b) What the record pays", "EPA per play, run minus dropback", (-0.25, 0.08))
    ax.set_xticks([-0.2, -0.1, 0.0])

    # (c) fouls on screens
    ax = fig.add_axes([0.715, 0.665, 0.275, 0.275])
    fl = [r for r in fouls if r["foul"] != "either"]
    lab = {"offensive pass interference": "Offensive pass\ninterference", "ineligible player downfield": "Ineligible player\ndownfield"}
    for i, r in enumerate(fl):
        a, b = float(r["per_1000_screens"]), float(r["per_1000_other"])
        ax.bar(i - 0.19, a, width=0.34, color=ORANGE, edgecolor="white", lw=0.8)
        ax.bar(i + 0.19, b, width=0.34, color=GRAY, edgecolor="white", lw=0.8)
        ax.text(i - 0.19, a + 0.25, f"{a:.1f}", ha="center", va="bottom", fontsize=6.2, color=INK)
        ax.text(i + 0.19, b + 0.25, f"{b:.1f}", ha="center", va="bottom", fontsize=6.2, color=INK)
    ax.set_xticks(range(len(fl))); ax.set_xticklabels([lab[r["foul"]] for r in fl], fontsize=6.1)
    ax.set_xlim(-0.6, len(fl) - 0.4)
    ax.set_ylim(0, 14.5); ax.set_yticks([0, 5, 10]); ax.tick_params(axis="y", labelsize=5.9, length=2, color=SOFT)
    ax.tick_params(axis="x", length=0, pad=3)
    for sp in ("top", "right"): ax.spines[sp].set_visible(False)
    ax.spines["left"].set_color(SOFT); ax.spines["bottom"].set_color(SOFT)
    ax.set_ylabel("Fouls per 1,000 pass plays", fontsize=6.2, color=INK, labelpad=2)
    ax.set_title("(c) The unstated condition of a screen", fontsize=7.6, color=INK, loc="left", pad=3, x=-0.16)
    ax.bar([0], [0], color=ORANGE, label="Screens"); ax.bar([0], [0], color=GRAY, label="Other pass plays")
    ax.legend(loc="upper left", frameon=False, fontsize=5.9, handlelength=1.0, handletextpad=0.4, borderaxespad=0.1)

    # (d) pairings: two periods under each pair
    ax = fig.add_axes([0.245, 0.115, 0.235, 0.385])
    rows = [(r["seasons"], float(r["epa_diff"]), float(r["epa_lo"]), float(r["epa_hi"]), r["verdict"]) for r in pairs]
    rangeplot(ax, rows, "(d) The call's coverage against the play's route",
              "EPA per throw, the call's coverage\nminus the other six", (-0.5, 0.35), tx=-0.94)
    ax.tick_params(axis="y", labelsize=5.5)
    ax.set_xticks([-0.4, -0.2, 0.0, 0.2])
    nr = len(rows)
    for k in range(0, nr, 2):
        r = pairs[k]
        ax.text(-0.375, (nr - 1 - k) - 0.5, f"{cname[int(r['call'])]}\nagainst {pname[int(r['play'])]}", transform=ax.get_yaxis_transform(),
                ha="right", va="center", fontsize=5.6, color=INK, linespacing=1.05)
        if k:
            ax.axhline(nr - k - 0.5, color="#e3e3e3", lw=0.5, zorder=0)

    # (e) lines
    ax = fig.add_axes([0.775, 0.115, 0.205, 0.385])
    short = ["06 Screen to a back: five or more\nrushers against four or fewer",
             "06 Four or fewer rushers:\ndig against screen to a back",
             "12 Cover 4: slant and flat\nagainst go routes",
             "09 Inside run on 1st & 10: six or fewer\nin the box against seven or more",
             "2nd & short: play action\nagainst other dropbacks",
             "2nd & short: go routes\nagainst other dropbacks",
             "3rd & 7+: screen to a back\nagainst other dropbacks",
             "3rd & 3-6: screen to a receiver\nagainst other dropbacks"]
    rows = [(short[i], float(r["diff"]), float(r["lo"]), float(r["hi"]), r["verdict"]) for i, r in enumerate(lines)]
    rangeplot(ax, rows, "(e) Lines the record can see", "EPA per play, first group\nminus second", (-0.36, 0.42), tx=-1.11)
    ax.tick_params(axis="y", labelsize=5.4)
    ax.set_xticks([-0.2, 0.0, 0.2, 0.4])
    handles = [plt.Line2D([], [], marker=VMARK[v], ms=4.2, mfc=VCOL[v], mec="white", color=VCOL[v], lw=1.6, label=v.capitalize())
               for v in ("with the card", "no clear difference", "against the card")]
    fig.legend(handles=handles, loc="lower center", ncol=3, frameon=False, fontsize=6.2, bbox_to_anchor=(0.5, -0.005), columnspacing=2.2)
    fig.savefig(path, dpi=300, facecolor="white")
    plt.close(fig)


if __name__ == "__main__":
    logic(sys.argv[1], sys.argv[2])
    record(sys.argv[1], sys.argv[3])
