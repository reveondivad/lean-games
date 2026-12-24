"""What a deviation or a rule change alters in the archives.

Usage: impact.py <bin dir> <results dir> <golf data dir> <chess pgn> [<chess pgn> ...]

  golf      the 36-hole cut at "low 65 and ties" against the rule it replaced, "low 70 and ties"
  chess     games in which a draw could be claimed (Articles 9.2 and 9.3) and play went on
  football  what the whole-yard differences change in the ruling
  poker     the size of the chip differences
"""
import collections, csv, glob, os, subprocess, sys
import pandas as pd, pyreadr
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import golf_replay as G
import chess_replay as C

def golf(exe, datadir, out):
    holes = pd.concat([pyreadr.read_r(p)[None] for p in sorted(glob.glob(os.path.join(datadir, "holes_*.rds")))])
    stab = holes.tournament_name == G.STABLEFORD
    reqs, meta = [], []
    for (year, tid, name), g in holes[~stab & (holes.tournament_name != G.TEAM)].groupby(["year", "tournament_id", "tournament_name"]):
        per = g.groupby(["player_id", "round"]).agg(n=("score", "size"), s=("score", "sum")).unstack(fill_value=0)
        if 3 not in per["n"]: continue
        done = (per["n"][1] == 18) & (per["n"][2] == 18)
        score, adv = (per["s"][1] + per["s"][2])[done], (per["n"][3] > 0)[done]
        if not adv.any() or adv.mean() >= 0.9 or G.cut_rule(year, name) != (65, None): continue
        ss = ",".join(map(str, score))
        reqs += [f"C\t{tid}\t65\t{ss}", f"C\t{tid}\t70\t{ss}"]
        meta.append((year, name, score))
    ans = G.ask(exe, reqs)
    extra, fields, made = [], 0, 0
    for i, (year, name, score) in enumerate(meta):
        l65, l70 = int(ans[2 * i]), int(ans[2 * i + 1])
        assert l70 >= l65
        extra.append((int((score <= l70).sum() - (score <= l65).sum()), l70 - l65, year, name))
        fields += len(score); made += int((score <= l65).sum())
    resdir = os.environ.get("IMPACT_OUT")
    if resdir:
        os.makedirs(os.path.join(resdir, "impact"), exist_ok=True)
        with open(os.path.join(resdir, "impact", "golf_cut.tsv"), "w") as fh:
            fh.write("players_between_the_lines\tstrokes_between_the_lines\tyear\ttournament\n")
            for e in extra:
                fh.write("\t".join(map(str, e)) + "\n")
    xs = sorted(e[0] for e in extra)
    out += ["GOLF. The cut at low 65 and ties against low 70 and ties, same 36-hole scores",
            f"events ruled at low 65 and ties: {len(extra)}, players with two full rounds: {fields}, inside the line at 65: {made}",
            f"players inside the line at 70 and outside the line at 65: {sum(xs)}",
            f"per event: mean {sum(xs) / len(xs):.2f}, median {xs[len(xs) // 2]}, highest {xs[-1]} ({max(extra)[3]} {max(extra)[2]})",
            f"events where both rules draw the same line: {sum(1 for e in extra if e[1] == 0)}, one stroke apart: {sum(1 for e in extra if e[1] == 1)}, two or more: {sum(1 for e in extra if e[1] >= 2)}", ""]

def chess(exe, pgns, out):
    games = []
    for path in pgns:
        limit = 4000 if "lichess" in path else 10**9
        games += [(os.path.basename(path), fen, moves, res) for fen, moves, res in C.archive_games(path, limit)]
    reqs = [f"D\t{i}\t{fen}\t{' '.join(moves)}" for i, (_, fen, moves, _) in enumerate(games)]
    half = (len(reqs) + 1) // 2
    procs = [subprocess.Popen([exe], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True) for _ in range(2)]
    import threading
    outs = [None, None]
    def run(k, chunk): outs[k] = procs[k].communicate("\n".join(chunk) + "\n")[0]
    ts = [threading.Thread(target=run, args=(k, c)) for k, c in enumerate((reqs[:half], reqs[half:]))]
    [t.start() for t in ts]; [t.join() for t in ts]
    per, cur = {}, []
    for line in (outs[0] + outs[1]).splitlines():
        f = line.split("\t")
        if len(f) == 5 and f[0].isdigit() and " " in f[1]:
            key, clock = f[1].rsplit(" ", 1)
            cur.append((key, int(clock)))
        else:
            per[int(f[0])] = cur; cur = []
    assert len(per) == len(games), (len(per), len(games))
    tally = collections.Counter()
    for i, (src, fen, moves, res) in enumerate(games):
        seen, rep_side, fifty_side = collections.Counter(), set(), set()
        white_first = fen.split()[1] == "w"
        for ply, (key, clock) in enumerate(per[i]):      # a position from which a move was then played
            seen[key] += 1
            side = "w" if (ply % 2 == 0) == white_first else "b"
            if seen[key] >= 3: rep_side.add(side)
            if clock >= 100: fifty_side.add(side)
        s = "lichess" if "lichess" in src else "tcec"
        tally[s, "games"] += 1
        if rep_side: tally[s, "threefold reached and play went on"] += 1
        if fifty_side: tally[s, "fifty moves reached and play went on"] += 1
        could = rep_side | fifty_side
        if could:
            tally[s, "a draw could be claimed and play went on"] += 1
            if res in ("1-0", "0-1"):
                tally[s, "  of those, ended with a winner"] += 1
                loser = "b" if res == "1-0" else "w"
                if loser in could: tally[s, "  of those, the loser had been able to claim"] += 1
            elif res == "1/2-1/2":
                tally[s, "  of those, ended drawn"] += 1
    out.append("CHESS. Positions that had occurred three times, or with fifty moves on the clock, from which a move was played")
    for (s, k), v in sorted(tally.items(), key=lambda kv: (kv[0][0], kv[0][1] != "games", kv[0][1].startswith("  "), kv[0][1])):
        out.append(f"{s}: {k}: {v}")
    out.append("")

def football(resdir, out):
    rows = list(csv.DictReader(open(os.path.join(resdir, "football", "mismatches.tsv")), delimiter="\t"))
    t = collections.Counter()
    for r in rows:
        m, a = r["lean_model"].split(), r["record"].split()
        if r["class"] == "one yard":
            t[r["check"], "one yard", "same down" if m[1] == a[1] else "different down"] += 1
        elif r["class"] == "first-down edge":
            t[r["check"], "first-down edge", f"model down {m[1]}, record down {a[1]}"] += 1
    out.append("FOOTBALL. What the differences change (check D is down and distance, P is a foul before the snap)")
    out += [f"{k[0]} {k[1]}: {k[2]}: {v}" for k, v in sorted(t.items())] + [""]

def poker(resdir, out):
    rows = list(csv.DictReader(open(os.path.join(resdir, "poker", "mismatches.tsv")), delimiter="\t"))
    diffs = []
    for r in rows:
        if "model [" not in r["detail"]: continue
        m, a = (eval(x.split("]")[0] + "]") for x in r["detail"].replace("model ", "").split(" record "))
        diffs.append((sum(m) - sum(a), sum(1 for x, y in zip(m, a) if x != y), max(m)))
    out += ["POKER. Hands whose recorded stacks differ from the model",
            f"hands: {len(diffs)}, chips missing from the record per hand: {sorted(set(d[0] for d in diffs))}, seats that differ per hand: {sorted(set(d[1] for d in diffs))}",
            f"model stacks sum to zero net in every hand; largest win among these hands: {max(d[2] for d in diffs)} chips", ""]

if __name__ == "__main__":
    bindir, resdir, golfdir, pgns = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
    out = []
    football(resdir, out); poker(resdir, out)
    golf(os.path.join(bindir, "golf-replay"), golfdir, out)
    chess(os.path.join(bindir, "chess-replay"), pgns, out)
    os.makedirs(os.path.join(resdir, "impact"), exist_ok=True)
    open(os.path.join(resdir, "impact", "summary.txt"), "w").write("\n".join(out) + "\n")
    print("\n".join(out))
