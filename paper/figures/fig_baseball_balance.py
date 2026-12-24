"""Figure 3. Share of team lines that fail the scorer's check, by decade.
Reads results/baseball/summary.txt. Usage: python3 fig_baseball_balance.py <summary> <out.png>"""
import re
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

rows = []
for line in open(sys.argv[1]):
    m = re.match(r"\s+(\d{4}s)\s+(\d+)\s+(\d+)\s+(\d+)", line)
    if m and int(m.group(2)) > 0:
        d, n, written, counted = m.group(1), *map(int, m.groups()[1:])
        rows.append((d, n, 100 * (n - written) / n, 100 * (n - counted) / n, n - written, n - counted))

INK, SOFT, BLUE, ORANGE = "#191919", "#666666", "#257de0", "#f47230"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9})
fig, ax = plt.subplots(figsize=(6.3, 3.0), dpi=300)
x = range(len(rows))
ax.bar([i - 0.19 for i in x], [r[2] for r in rows], width=0.36, color=BLUE, label="Check as written in Rule 9.03(c)")
ax.bar([i + 0.19 for i in x], [r[3] for r in rows], width=0.36, color=ORANGE, label="Placed runners counted")
for i, r in enumerate(rows):
    if r[4]:
        ax.text(i - 0.19, r[2] + 0.18, f"{r[4]:,}", ha="center", va="bottom", fontsize=7.5, color=INK)
    if r[5] and r[5] != r[4]:
        ax.text(i + 0.19, r[3] + 0.18, f"{r[5]:,}", ha="center", va="bottom", fontsize=7.5, color=INK)
ax.set_xticks(list(x))
ax.set_xticklabels([r[0] for r in rows], color=INK, fontsize=7.5)
ax.set_ylabel("Team lines that fail the check (%)", color=INK)
ax.set_ylim(0, 10.5)
ax.yaxis.grid(True, color="#e6e6e6", linewidth=0.6)
ax.set_axisbelow(True)
for s in ("top", "right", "left"):
    ax.spines[s].set_visible(False)
ax.spines["bottom"].set_color("#bbbbbb")
ax.tick_params(axis="both", length=0, colors=SOFT)
ax.legend(frameon=False, loc="upper center", fontsize=8, ncol=2)
ax.text(0.0, -0.20, "Numbers above the bars count the failing lines.", transform=ax.transAxes, fontsize=7.5, color=SOFT)
fig.tight_layout()
fig.savefig(sys.argv[2])
