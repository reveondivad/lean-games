"""The loops that the atlas proves need not end, measured in the archives.

Usage: loops.py <results dir> <tennis points csv> <retrosheet dir> <figure.png>

Each loop is a unit of play that the rules repeat until something breaks a tie or a ball is legal.
For each we count how many times it actually repeated, and fit one number: the chance that a loop
which has run k times runs again.
"""
import collections, csv, math, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import games_replay as gr
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

def from_summary(path, prefix):
    for line in open(path):
        if line.startswith(prefix):
            return {int(k): int(v) for k, v in re.findall(r"(\d+): (\d+)", line.split(":", 1)[1])}
    raise KeyError(prefix)

def tennis(points_csv):
    games = collections.Counter()
    for r in csv.DictReader(open(points_csv, encoding="utf-8", errors="replace")):
        if r.get("Pts") == "40-40":
            games[(r["match_id"], r["Set1"], r["Set2"], r["Gm1"], r["Gm2"])] += 1
    return collections.Counter(games.values())

def baseball(repo):
    import subprocess
    eras = {"before": collections.Counter(), "since": collections.Counter()}
    played = collections.Counter()
    files = subprocess.run(["git", "-C", repo, "ls-tree", "-r", "--name-only", "HEAD"],
                           capture_output=True, text=True).stdout.split("\n")
    for f in files:
        m = re.fullmatch(r"gl(\d{4})\.txt", f.lower().split("/")[-1])
        if not m or not 2010 <= int(m.group(1)) <= 2026:
            continue
        year = int(m.group(1))
        text = subprocess.run(["git", "-C", repo, "show", f"HEAD:{f}"], capture_output=True).stdout.decode("latin-1")
        for row in csv.reader(text.splitlines()):
            try:
                n = max(gr.innings_batted(row[19]), gr.innings_batted(row[20]))
            except Exception:
                continue
            seven = year in (2020, 2021) and row[1] in ("1", "2") and row[0] >= "20200801"
            era = "since" if year >= 2020 else "before"
            played[era] += 1
            extra = n - (7 if seven else 9)
            if extra > 0:
                eras[era][extra] += 1
    return eras, played

def fit(c):
    n = sum(c.values()); total = sum(k * v for k, v in c.items())
    go = 1 - n / total                      # maximum likelihood for a geometric length
    se = math.sqrt(go * (1 - go) / total) if total else 0
    return n, go, se, total / n

if __name__ == "__main__":
    resdir, points_csv, retro, fig = sys.argv[1:5]
    loops = []
    loops.append(("Tennis", "deuces in a game that reaches deuce", tennis(points_csv), "Tennis.play_not_terminating"))
    over = from_summary(os.path.join(resdir, "cricket", "summary.txt"), "overs with six legal balls")
    loops.append(("Cricket", "balls bowled again in an over that has one", collections.Counter({k - 6: v for k, v in over.items() if k > 6 and v}), "Cricket.innings_not_terminating"))
    eras, played = baseball(retro)
    loops.append(("Baseball, 2010 to 2019", "extra innings in a game that has one", eras["before"], "Baseball.extra_innings_not_terminating"))
    loops.append(("Baseball, 2020 to 2026", "extra innings, with a runner placed on second base", eras["since"], "Baseball.extra_innings_not_terminating"))
    ot = from_summary(os.path.join(resdir, "basketball", "summary.txt"), "overtime periods per game")
    loops.append(("Basketball", "overtime periods in a game that has one", collections.Counter({k: v for k, v in ot.items() if k > 0}), "Basketball.nba_not_terminating"))
    kicks = from_summary(os.path.join(resdir, "soccer", "summary.txt"), "kicks per shootout")
    loops.append(("Soccer", "sudden-death rounds in a shootout that has one", collections.Counter({(k - 10) // 2: v for k, v in kicks.items() if k > 10}), "Soccer.sudden_death_not_terminating"))
    out = ["LOOPS. Units of play that the rules repeat, with the Lean theorem that each need not end",
           f"baseball games counted: {played['before']} in 2010 to 2019, {played['since']} in 2020 to 2026; with extra innings: {sum(eras['before'].values())} and {sum(eras['since'].values())}"]
    stats = []
    for name, what, c, thm in loops:
        n, go, se, mean = fit(c)
        stats.append((name, what, c, n, go, se, mean))
        out.append(f"{name}: {what}. Cases {n}, lengths {dict(sorted(c.items()))}, chance of another round {go:.3f} (standard error {se:.3f}), mean length {mean:.2f}, longest {max(c)}. Theorem {thm}")
    os.makedirs(os.path.join(resdir, "loops"), exist_ok=True)
    open(os.path.join(resdir, "loops", "summary.txt"), "w").write("\n".join(out) + "\n")
    print("\n".join(out))

    INK, SOFT, BLUE = "#191919", "#666666", "#257de0"
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 8})
    fig_, axes = plt.subplots(2, 3, figsize=(6.5, 4.3), dpi=300, sharey=True)
    for ax, (name, what, c, n, go, se, mean) in zip(axes.flat, stats):
        ks = list(range(1, max(c) + 1))
        tail = [sum(v for k, v in c.items() if k >= j) / n for j in ks]
        ax.plot(ks, [go ** (j - 1) for j in ks], color="#aaaaaa", linewidth=1.2, zorder=1)
        ax.plot(ks, tail, "o", color=BLUE, markersize=4, zorder=2)
        ax.set_yscale("log"); ax.set_ylim(5e-5, 1.6); ax.set_xlim(0.5, 10.5)
        ax.set_xticks(range(1, 11, 3))
        ax.set_title(name, fontsize=8.5, color=INK, loc="left", pad=3)
        ax.text(0.97, 0.93, f"again {go:.2f}\ncases {n:,}", transform=ax.transAxes, ha="right", va="top", fontsize=7.5, color=INK)
        ax.grid(True, which="major", color="#e6e6e6", linewidth=0.5); ax.set_axisbelow(True)
        for s in ("top", "right"):
            ax.spines[s].set_visible(False)
        for s in ("left", "bottom"):
            ax.spines[s].set_color("#bbbbbb")
        ax.tick_params(length=0, colors=SOFT)
    for ax in axes[:, 0]:
        ax.set_ylabel("Share lasting k rounds or more", color=INK)
    for ax in axes[1]:
        ax.set_xlabel("Rounds of the loop, k", color=INK)
    fig_.tight_layout()
    fig_.savefig(fig)
