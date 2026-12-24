#!/usr/bin/env python3
"""Replay archived PGA TOUR hole-by-hole scores (golfastr / ESPN) through the Lean model.

    python3 harness/golf_replay.py <dir with holes_YYYY.rds, leaderboards_YYYY.rds> .lake/build/bin/golf-replay results/golf

Needs pandas and pyreadr. Checks, all computed by the Lean model (this script selects and compares):
  S  score name of every hole from par and strokes                      (convention)
  B  Modified Stableford points of every hole at the Barracuda           (PGA TOUR format)
  T  each player's tournament total and score to par vs the leaderboard  (Rules 3.1c, 3.3)
  C  the 36-hole cut line of every tournament                            (published cut rules)
"""
import csv, glob, os, subprocess, sys
from collections import Counter
import pandas as pd, pyreadr

STABLEFORD = "Barracuda Championship"          # `score` holds points there, not strokes
TEAM = "Zurich Classic of New Orleans"         # two-man teams; its cut is not modeled

def cut_rule(year, name):
    """Published 36-hole cut: (n, w) means low n and ties, plus anyone within w of the lead."""
    if "Masters" in name: return 50, None
    if name == "U.S. Open": return 60, None
    if name in ("The Open", "The Open Championship", "PGA Championship"): return 70, None
    if year >= 2024 and any(k in name for k in ("Genesis Invitational", "Arnold Palmer", "Memorial Tournament")):
        return 50, 10
    return 65, None

def ask(exe, reqs):
    out = subprocess.run([exe], input="\n".join(reqs) + "\n", capture_output=True, text=True, check=True)
    ans = out.stdout.splitlines()
    assert len(ans) == len(reqs), (len(ans), len(reqs))
    return ans

def main(datadir, exe, outdir):
    os.makedirs(outdir, exist_ok=True)
    holes = pd.concat([pyreadr.read_r(p)[None] for p in sorted(glob.glob(os.path.join(datadir, "holes_*.rds")))])
    holes = holes[["year", "tournament_id", "tournament_name", "player_id", "round", "hole", "par", "score", "score_type"]]
    stab = holes.tournament_name == STABLEFORD
    counts, bad = Counter(), []

    # S: score names. One request per distinct input, applied to every row with that input.
    s_in = holes[~stab].groupby(["year", "par", "score", "score_type"]).size().reset_index(name="n")
    for r, got in zip(s_in.itertuples(), ask(exe, [f"S\t{r.par}\t{r.score}" for r in s_in.itertuples()])):
        cls = "exact" if got == r.score_type else ("malformed record" if got == "MALFORMED" else "other")
        counts["S", r.year, cls] += r.n
        if cls != "exact": bad.append(("S", r.year, "", "", f"par {r.par} strokes {r.score} x{r.n}", got, r.score_type))

    # B: Stableford points. A season whose rows carry a par outside 3 to 5 is a malformed record.
    for year, g in holes[stab].groupby("year"):
        if not g.par.between(3, 5).all():
            counts["B", year, "malformed record"] += len(g)
            bad.append(("B", year, STABLEFORD, "", f"{len(g)} rows, pars {sorted(g.par.unique())}", "MALFORMED", "")); continue
        b_in = g.groupby(["score", "score_type"]).size().reset_index(name="n")
        for r, got in zip(b_in.itertuples(), ask(exe, [f"B\t{r.score_type}" for r in b_in.itertuples()])):
            counts["B", year, "exact" if got == str(r.score) else "other"] += r.n

    # T: totals against the leaderboard. Regulation rounds only; a fifth "round" is a playoff.
    board = pd.concat([pyreadr.read_r(p)[None] for p in sorted(glob.glob(os.path.join(datadir, "leaderboards_*.rds")))])
    board = board[board.total_score.notna()]
    ordered = holes.sort_values(["round", "hole"])
    cards = {k: g for k, g in ordered.groupby(["tournament_id", "player_id"])}
    line = lambda g: f"{','.join(map(str, g.par))}\t{','.join(map(str, g.score))}"
    reqs, meta = [], []
    for r in board.itertuples():
        g = cards.get((r.tournament_id, r.player_id))
        if g is None: counts["T", r.year, "no card"] += 1; continue
        reg = g[g["round"] <= 4]
        if r.tournament_name == STABLEFORD:
            reqs += [f"P\t{r.player_id}\t{','.join(reg.score_type)}"] * 2
            expected = str(r.total_score)
        else:
            reqs += [f"T\t{r.player_id}\t{line(reg)}", f"T\t{r.player_id}\t{line(g)}"]   # without and with playoff holes
            expected = f"{r.total_score} {0 if r.score_to_par == 'E' else int(r.score_to_par)}"
        meta.append((r, expected, len(reg), len(g) > len(reg)))
    ans = ask(exe, reqs)
    for i, (r, expected, nholes, playoff) in enumerate(meta):
        got, with_playoff = ans[2 * i], ans[2 * i + 1]
        if got == expected: cls = "exact"
        elif nholes % 18: cls = "incomplete card"
        elif playoff and got.split()[0] == expected.split()[0] and with_playoff.split()[1] == expected.split()[1]:
            cls = "playoff holes in to-par"
        else: cls = "other"
        counts["T", r.year, cls] += 1
        if cls != "exact": bad.append(("T", r.year, r.tournament_name, r.player_id, f"{nholes} holes", got, expected))

    # C: the cut. 36-hole score for everyone who completed two rounds; advanced = played in round 3.
    events, reqs, meta = [], [], []
    for (year, tid, name), g in holes[~stab & (holes.tournament_name != TEAM)].groupby(["year", "tournament_id", "tournament_name"]):
        per = g.groupby(["player_id", "round"]).agg(n=("score", "size"), s=("score", "sum")).unstack(fill_value=0)
        if 3 not in per["n"]: continue
        done = (per["n"][1] == 18) & (per["n"][2] == 18)
        score, adv = (per["s"][1] + per["s"][2])[done], (per["n"][3] > 0)[done]
        if not adv.any(): continue
        if adv.mean() >= 0.9:
            counts["C", year, "no 36-hole cut"] += 1; continue
        n, w = cut_rule(year, name)
        ss = ",".join(map(str, score))
        reqs.append(f"W\t{tid}\t{n}\t{w}\t{ss}" if w else f"C\t{tid}\t{n}\t{ss}")
        gaps = int(((per["n"][3] > 0) & ~done).sum())     # played round 3 but the card for rounds 1-2 has holes missing
        meta.append((year, name, f"low {n} and ties" + (f", or within {w}" if w else ""), score, adv, gaps))
    for (year, name, rule, score, adv, gaps), got in zip(meta, ask(exe, reqs)):
        model, observed = int(got), int(score[adv].max())
        cls = "exact" if model == observed else ("incomplete cards" if gaps else "other")
        counts["C", year, cls] += 1
        events.append((year, name, rule, len(score), int(adv.sum()), model, observed, cls))
        if cls == "exact":   # player level: model says in or out, record says played round 3 or not
            pred = score <= model
            counts["C-players", year, "exact"] += int((pred == adv).sum())
            counts["C-players", year, "made cut, no round 3"] += int((pred & ~adv).sum())
        else:
            bad.append(("C", year, name, "", rule, model, observed))

    def table(path, header, rows):
        with open(os.path.join(outdir, path), "w", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n"); w.writerow(header); w.writerows(rows)
    table("classes.tsv", ["check", "season", "class", "count"], [(k, s, c, n) for (k, s, c), n in sorted(counts.items())])
    table("cut_events.tsv", ["season", "tournament", "rule", "two_round_scores", "advanced", "lean_line", "observed_line", "class"], events)
    table("mismatches.tsv", ["check", "season", "tournament", "player", "input", "lean_model", "record"], bad)
    lines = []
    for kind, label in (("S", "hole score names"), ("B", "Stableford points"), ("T", "tournament totals"),
                        ("C", "cut line by event"), ("C-players", "cut, player level")):
        tot = Counter()
        for (k, _, c), n in counts.items():
            if k == kind: tot[c] += n
        lines.append(f"{label:20} {sum(tot.values()):8} checked: " + ", ".join(f"{n} {c}" for c, n in tot.most_common()))
    open(os.path.join(outdir, "summary.txt"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))

if __name__ == "__main__":
    main(*sys.argv[1:4])
