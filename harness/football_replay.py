#!/usr/bin/env python3
"""Replay archived NFL play-by-play (nflverse) through the Lean model and compare with the record.

    python3 harness/football_replay.py <dir with pbp_YYYY.csv.gz> .lake/build/bin/football-replay results/football

Three checks, all computed by the Lean model (this script only selects plays and compares):
  G  final score of every game from its scoring events            (Rule 11)
  D  next down, distance and spot after a clean run or pass       (Rules 3-8-3, 7-3)
  P  next down, distance and spot after a 5-yard pre-snap foul    (Rules 14-2-1, 7-4, 4-6)

Who scored is an input taken from the record (`td_team`, the kicking team, and for a safety the team
whose running score rose). How many points each score is worth comes from the model.
"""
import csv, gzip, glob, os, subprocess, sys
from collections import Counter

PRESNAP = {"False Start", "Delay of Game", "Encroachment", "Neutral Zone Infraction",
           "Defensive Offside", "Defensive Delay of Game"}
CLASSES = ["exact", "one yard", "first-down edge", "other"]

def na(v): return v in ("", "NA")

def load(path):
    with gzip.open(path, "rt", newline="") as f:
        r = csv.reader(f)
        h = {name: i for i, name in enumerate(next(r))}
        games = {}
        for row in r:
            games.setdefault(row[h["game_id"]], []).append(row)
    return h, games

def score_events(h, rows):
    """Scoring events of one game, in order, as tokens for the Lean runner."""
    g = lambda row, c: row[h[c]]
    home = g(rows[0], "home_team")
    side = lambda team: "H" if team == home else "A"
    out, pending = [], None
    def flush():
        nonlocal pending
        if pending: out.append(f"{pending}:TD.none"); pending = None
    for row in rows:
        xp, tp = g(row, "extra_point_result"), g(row, "two_point_conv_result")
        if g(row, "touchdown") == "1" and not na(g(row, "td_team")):
            flush(); pending = side(g(row, "td_team"))
        elif not na(xp) or not na(tp):
            if pending is None: out.append("?:try-without-touchdown"); continue
            if g(row, "defensive_two_point_conv") == "1" or g(row, "defensive_extra_point_conv") == "1": t = "defTD"
            elif xp == "good": t = "kick"
            elif tp == "success": t = "two"
            else: t = "none"
            out.append(f"{pending}:TD.{t}"); pending = None
        elif g(row, "field_goal_result") == "made":
            flush(); out.append(f"{side(g(row, 'posteam'))}:FG")
        elif g(row, "safety") == "1":
            rose = g(row, "posteam_score_post") != g(row, "posteam_score")
            flush(); out.append(f"{side(g(row, 'posteam' if rose else 'defteam'))}:SAF")
    flush()
    return out

def classify(got, expected):
    """How a model answer differs from the record."""
    if got == expected: return "exact"
    a, b = got.split(), expected.split()
    if len(a) == 4 and len(b) == 4 and a[0] == b[0] and abs(int(a[3]) - int(b[3])) <= 1:
        return "one yard" if a[1] == b[1] else "first-down edge"
    return "other"

def main(datadir, exe, outdir):
    os.makedirs(outdir, exist_ok=True)
    reqs, meta = [], []   # meta: (kind, season, game, play, expected, description)
    for path in sorted(glob.glob(os.path.join(datadir, "pbp_*.csv.gz"))):
        season = os.path.basename(path)[4:8]
        h, games = load(path)
        g = lambda row, c: row[h[c]]
        for gid, rows in games.items():
            if na(g(rows[0], "home_score")): continue
            reqs.append(f"G\t{gid}\t{' '.join(score_events(h, rows))}")
            meta.append(("G", season, gid, "", f"{g(rows[0], 'home_score')} {g(rows[0], 'away_score')}", ""))
            downs = [r for r in rows if not na(g(r, "down")) and not na(g(r, "yardline_100"))]
            for cur, nxt in zip(downs, downs[1:]):
                if g(cur, "game_half") != g(nxt, "game_half"): continue
                same = g(nxt, "posteam") == g(cur, "posteam")
                expected = f"{'next' if same else 'opp'} {g(nxt, 'down')} {g(nxt, 'ydstogo')} {g(nxt, 'yardline_100')}"
                d, togo, goal = g(cur, "down"), g(cur, "ydstogo"), g(cur, "yardline_100")
                desc = g(cur, "desc")
                if (g(cur, "play_type") in ("run", "pass") and g(cur, "penalty") == "0"
                        and g(cur, "touchdown") == "0" and g(cur, "safety") == "0"
                        and g(cur, "interception") == "0" and g(cur, "fumble") == "0"
                        and not na(g(cur, "yards_gained"))):
                    reqs.append(f"D\t{gid}\t{d}\t{togo}\t{goal}\t{g(cur, 'yards_gained')}")
                    meta.append(("D", season, gid, g(cur, "play_id"), expected, desc))
                elif (g(cur, "play_type") == "no_play" and g(cur, "penalty") == "1"
                        and g(cur, "penalty_type") in PRESNAP and desc.count("PENALTY") == 1
                        and "declined" not in desc.lower() and "offsetting" not in desc.lower()):
                    side = "O" if g(cur, "penalty_team") == g(cur, "posteam") else "D"
                    reqs.append(f"P\t{gid}\t{d}\t{togo}\t{goal}\t5\t{side}")
                    meta.append(("P", season, gid, g(cur, "play_id"), expected, desc))
    res = subprocess.run([exe], input="\n".join(reqs) + "\n", capture_output=True, text=True, check=True)
    answers = res.stdout.splitlines()
    assert len(answers) == len(reqs), (len(answers), len(reqs))

    counts, bad, finals = Counter(), [], []
    for req, (kind, season, gid, play, expected, desc), got in zip(reqs, meta, answers):
        cls = classify(got, expected)
        counts[kind, season, cls] += 1
        if kind == "G": finals.append((season, gid, *got.split()))
        if cls != "exact":
            bad.append((kind, season, gid, play, cls, req.split("\t", 2)[2].replace("\t", " "), got, expected, desc))

    def table(path, header, rows):
        with open(os.path.join(outdir, path), "w", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n"); w.writerow(header); w.writerows(rows)
    seasons = sorted({s for _, s, _ in counts})
    table("classes.tsv", ["check", "season", "class", "count"],
          [(k, s, c, counts[k, s, c]) for k in "GDP" for s in seasons for c in CLASSES])
    table("finals.tsv", ["season", "game", "home", "away"], finals)
    table("mismatches.tsv", ["check", "season", "game", "play", "class", "input", "lean_model", "record", "description"], bad)

    lines = []
    for kind, label in (("G", "final scores"), ("D", "down and distance"), ("P", "pre-snap fouls")):
        tot = {c: sum(counts[kind, s, c] for s in seasons) for c in CLASSES}
        n = sum(tot.values())
        lines.append(f"{label:18} {n:7} checked: " + ", ".join(f"{tot[c]} {c}" for c in CLASSES)
                     + f"  ({100 * tot['exact'] / n:.2f}% exact)")
    open(os.path.join(outdir, "summary.txt"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))

if __name__ == "__main__":
    main(*sys.argv[1:4])
