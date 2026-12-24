"""The atlas: traits of each rulebook read from its Lean source, clustered, and the logic of
how each contest ends drawn in one grammar.

Usage: atlas.py <Rulebook dir> <results dir> <heatmap.png> <trees.png>
"""
import os, re, subprocess, sys, tempfile
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from scipy.cluster.hierarchy import linkage, dendrogram, fcluster
from scipy.spatial.distance import pdist

BOOKS = [("American football", ["Football", "FootballGoals", "Kickoff", "FootballHalf", "FootballCodes", "Eligibility"]), ("Golf", ["Golf", "GolfGoals"]),
         ("Chess", ["Chess", "ChessGoals", "OldChess", "ChessLogic"]), ("Tennis", ["Tennis"]), ("Baseball", ["Baseball", "BaseballLogic"]),
         ("Basketball", ["Basketball"]), ("Soccer", ["Soccer"]), ("Cricket", ["Cricket", "CricketLogic"]),
         ("Bridge", ["Bridge", "BridgeLogic"]), ("Darts", ["Darts", "DartsLogic"]), ("Snooker", ["Snooker"]), ("Mahjong", ["Mahjong"]),
         ("Poker", ["Poker"]), ("Connect Four", ["ConnectFour"]), ("Othello", ["Othello", "OthelloLogic"]), ("Hex", ["Hex"]),
         ("Go", ["Go"]), ("Checkers", ["Checkers"]), ("Shogi", ["Shogi"]), ("Xiangqi", ["Xiangqi"]),
         ("Boxing", ["Boxing", "Scorecard", "ScorecardLogic"]), ("Mixed martial arts", ["MMA", "Scorecard", "ScorecardLogic"]), ("Tag", ["Tag"]),
         ("Dodgeball", ["Dodgeball"]), ("Game of Life", ["Life", "LifeLogic"]), ("Formula 1", ["Racing", "FormulaOne"]),
         ("Drone racing", ["Racing", "DroneRacing"])]

def theorems(src):
    """(name, statement, proof) for each theorem of a source file."""
    out = []
    for m in re.finditer(r"^theorem\s+(\w+)(.*?):=(.*?)(?=^\S|\Z)", src, flags=re.S | re.M):
        out.append((m.group(1), " ".join(m.group(2).split()), m.group(3)))
    return out

# a rule set of the shared type, or a step function that returns the next table, board or state
STEPS = r": Rules [\w(]|:\s*Option \(?(?:Table|Board|State)\b[^:=]*:="

TRAITS = [
    ("Play proved to end", lambda src, th: any("Terminating" in s and "¬ Terminating" not in s for _, s, _ in th)),
    ("Play proved not to end", lambda src, th: any("¬ Terminating" in s for _, s, _ in th)),
    ("Play stays legal", lambda src, th: any(re.search(r"\bSafe\b", s) for _, s, _ in th)),
    ("Rulings complete or decided", lambda src, th: any(re.search(r"(?<!¬ )\b(Complete|DecidedBy)\b", s) for _, s, _ in th)),
    ("A conflict of clauses proved", lambda src, th: any("¬ Consistent" in s for _, s, _ in th)),
    ("Two editions compared", lambda src, th: any(re.search(r"AgreesOn|Old|2009|kiriage|suicide|fourPeriods|fairOnly|points 2|two_editions|amendment|fifteen_to_twelve|reform", n + " " + s) for n, s, _ in th)),
    ("A numeric bound proved", lambda src, th: any(re.search(r"[≤<] \d{2,}", s) for _, s, _ in th)),
    ("Theorems by evaluation", lambda src, th: any("decide" in p for _, _, p in th)),
    ("Theorems by induction", lambda src, th: any("induction" in p for _, _, p in th)),
    ("Clauses as a relation", lambda src, th: bool(re.search(r"^inductive \w+ :.*→ Prop", src, flags=re.M))),
    ("Rules of play as steps", lambda src, th: bool(re.search(STEPS, src))),
    ("A board and a move generator", lambda src, th: bool(re.search(r"legalMoves|Board|Grid\.", src))),
    ("A scoring function only", lambda src, th: not re.search(STEPS + r"|legalMoves|Grid\.", src)),
]

def matrix(lean_dir):
    rows = []
    for name, files in BOOKS:
        src = "\n".join(open(os.path.join(lean_dir, f + ".lean")).read() for f in files)
        th = theorems(src)
        rows.append([int(bool(f(src, th))) for _, f in TRAITS])
    return np.array(rows)

def heatmap(M, path):
    Z = linkage(pdist(M, metric="jaccard"), method="average")
    groups = fcluster(Z, t=int(os.environ.get("FAMILIES", "6")), criterion="maxclust")
    INK, SOFT, BLUE = "#191919", "#666666", "#257de0"
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 8})
    rows_in = 0.139 * len(BOOKS)
    height = rows_in + 2.07
    fig = plt.figure(figsize=(6.5, height), dpi=300)
    ax0 = fig.add_axes([0.01, 0.02, 0.11, rows_in / height])
    d = dendrogram(Z, orientation="left", ax=ax0, color_threshold=0, above_threshold_color="#888888", no_labels=True)
    ax0.axis("off")
    order = d["leaves"][::-1]
    ax = fig.add_axes([0.30, 0.02, 0.52, rows_in / height])
    ax.imshow(M[order], cmap=matplotlib.colors.ListedColormap(["#f1f1f1", BLUE]), aspect="auto", vmin=0, vmax=1)
    ax.set_xticks(range(len(TRAITS))); ax.set_xticklabels([t for t, _ in TRAITS], rotation=55, ha="left", color=INK)
    ax.xaxis.tick_top()
    ax.set_yticks(range(len(order))); ax.set_yticklabels([BOOKS[i][0] for i in order], color=INK)
    ax.set_xticks(np.arange(-0.5, len(TRAITS)), minor=True); ax.set_yticks(np.arange(-0.5, len(order)), minor=True)
    ax.grid(which="minor", color="white", linewidth=1.5); ax.tick_params(which="both", length=0)
    for s in ax.spines.values():
        s.set_visible(False)
    # families: runs of rows in one cluster, lettered from the top
    runs, start = [], 0
    for r in range(1, len(order) + 1):
        if r == len(order) or groups[order[r]] != groups[order[start]]:
            runs.append((start, r - 1)); start = r
    family = {}
    x = len(TRAITS) - 0.5 + 0.45
    for k, (y0, y1) in enumerate(runs):
        letter = "ABCDEFGH"[k]
        for r in range(y0, y1 + 1):
            family[order[r]] = letter
        if y0 > 0:
            ax.plot([-0.5, len(TRAITS) - 0.5], [y0 - 0.5, y0 - 0.5], color=INK, linewidth=0.7, clip_on=False, zorder=5)
        ax.plot([x, x], [y0 - 0.32, y1 + 0.32], color=SOFT, linewidth=1.0, clip_on=False, solid_capstyle="butt")
        ax.text(x + 0.35, (y0 + y1) / 2, f"{letter}", ha="left", va="center", fontsize=9, color=INK, fontweight="bold", clip_on=False)
        ax.text(x + 1.0, (y0 + y1) / 2, f"{y1 - y0 + 1} rulebook{'s' if y1 > y0 else ''}", ha="left", va="center", fontsize=7, color=SOFT, clip_on=False)
    ax.set_xlim(-0.5, len(TRAITS) - 0.5); ax.set_ylim(len(order) - 0.5, -0.5)
    fig.savefig(path)
    return order, family

FONT = "Helvetica"
TREES = {
 "Basketball": (["p:Play a period:oval", "q1:Four periods\\ndone?:diamond", "q2:Scores level?:diamond", "f:Final. The higher\\nscore wins:box"],
                ["p q1", "q1 p no", "q1 q2 yes", "q2 p yes:overtime LOOP", "q2 f no"]),
 "Baseball": (["p:Play an inning:oval", "q1:Nine innings\\ndone?:diamond", "q2:Scores level?:diamond", "f:Final. More\\nruns wins:box"],
              ["p q1", "q1 p no", "q1 q2 yes", "q2 p yes:extra inning LOOP", "q2 f no"]),
 "Tennis, one game": (["p:Play a point:oval", "q1:Four points and\\na lead of two?:diamond", "f:Game:box"],
                      ["p q1", "q1 p no:deuce LOOP", "q1 f yes"]),
 "Cricket, one innings": (["p:Bowl a ball:oval", "q0:Wide or\\nno-ball?:diamond", "q1:Ten wickets, overs\\nbowled or target met?:diamond", "f:Innings closed:box"],
                          ["p q0", "q0 p yes:bowled again LOOP", "q0 q1 no", "q1 p no", "q1 f yes"]),
 "Soccer, knockout": (["m:Play 90 minutes,\\nthen extra time:oval", "q1:Scores level?:diamond", "k:Five kicks each, or\\nuntil one side is out of reach:oval",
                       "q2:Kicks level?:diamond", "s:One more\\nkick each:oval", "f:Winner:box"],
                      ["m q1", "q1 f no", "q1 k yes", "k q2", "q2 f no", "q2 s yes", "s q2 :sudden death LOOP"]),
 "Chess": (["p:Make a legal move:oval", "q1:Checkmate or\\nstalemate?:diamond", "q2:75 moves, no capture\\nor pawn move?:diamond", "f:Win or draw:box"],
           ["p q1", "q1 f yes", "q1 q2 no", "q2 f yes", "q2 p no:the measure falls"]),
}

def trees(path):
    from PIL import Image
    tmp = tempfile.mkdtemp()
    panels = []
    for title, (nodes, edges) in TREES.items():
        lines = [f'digraph g {{ rankdir=TB; dpi=300; nodesep=0.25; ranksep=0.32; labelloc=t; label="{title}"; fontname="{FONT}"; fontsize=13;',
                 f'node [fontname="{FONT}", fontsize=10, color="#191919", penwidth=0.8, margin="0.08,0.04"]; edge [fontname="{FONT}", fontsize=9, color="#257DE0", arrowsize=0.7];']
        for n in nodes:
            i, label, shape = n.split(":")
            fill = ', style=filled, fillcolor="#EDEDED"' if shape == "box" else ', style=filled, fillcolor="#FFFFFF"'
            lines.append(f'{i} [label="{label}", shape={shape}{fill}];')
        for e in edges:
            a, b, *rest = e.split(" ", 2)
            label = rest[0] if rest else ""
            loop = label.endswith("LOOP")
            label = label.replace(" LOOP", "").lstrip(":")
            if ":" in label:
                label = label.replace(":", ", ")
            style = ', color="#F47230", penwidth=2.2' if loop else ""
            lines.append(f'{a} -> {b} [label=" {label} "{style}];')
        lines.append("}")
        dot = os.path.join(tmp, f"{len(panels)}.dot"); png = dot[:-4] + ".png"
        open(dot, "w").write("\n".join(lines))
        subprocess.run(["dot", "-Tpng", dot, "-o", png], check=True)
        panels.append(Image.open(png))
    cols, cw = 3, 1950 // 3
    rows = [panels[i:i + cols] for i in range(0, len(panels), cols)]
    s = min(1.0, min((cw - 20) / p.width for p in panels))       # one scale, so type is the same size in every panel
    scaled = [[p.resize((int(p.width * s), int(p.height * s))) for p in row] for row in rows]
    heights = [max(p.height for p in row) + 30 for row in scaled]
    sheet = Image.new("RGB", (1950, sum(heights)), "white")
    y = 0
    for row, h in zip(scaled, heights):
        for j, p in enumerate(row):
            sheet.paste(p, (j * cw + (cw - p.width) // 2, y + 10))
        y += h
    sheet.save(path, dpi=(300, 300))

if __name__ == "__main__":
    lean_dir, resdir, heat_png, trees_png = sys.argv[1:5]
    M = matrix(lean_dir)
    order, groups = heatmap(M, heat_png)
    out = ["ATLAS. Traits read from the Lean source of each rulebook (1 present, 0 absent)",
           "traits: " + "; ".join(t for t, _ in TRAITS)]
    for i in order:
        out.append(f"family {groups[i]}  {BOOKS[i][0]:18s} {''.join(map(str, M[i]))}")
    for letter in sorted(set(groups.values())):
        members = [i for i in order if groups[i] == letter]
        shared = [t for k, (t, _) in enumerate(TRAITS) if all(M[i][k] for i in members)]
        absent = [t for k, (t, _) in enumerate(TRAITS) if not any(M[i][k] for i in members)]
        out.append(f"family {letter}: {len(members)} rulebooks; traits that all members have: {'; '.join(shared) or 'none'}")
        out.append(f"family {letter}: traits that no member has: {'; '.join(absent) or 'none'}")
    out.append(f"trait counts over the {len(BOOKS)} rulebooks: " + "; ".join(f"{t} {int(M[:, k].sum())}" for k, (t, _) in enumerate(TRAITS)))
    os.makedirs(os.path.join(resdir, "atlas"), exist_ok=True)
    open(os.path.join(resdir, "atlas", "summary.txt"), "w").write("\n".join(out) + "\n")
    print("\n".join(out))
    trees(trees_png)
