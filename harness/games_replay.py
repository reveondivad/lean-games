#!/usr/bin/env python3
"""Replay the smaller games through the Lean runner and log the results.

Usage: games_replay.py <games-replay binary> <results dir> <game> [arguments]

Each game writes results/<game>/summary.txt and results/<game>/mismatches.tsv. An archive
is a public record of real play. A reference is an independent program. The summary says
which of the two the model was compared with.
"""
import collections
import csv
import itertools
import os
import random
import re
import subprocess
import sys

BIN = None
OUT = None


def mutate(line):
    """Fault injection. Damage one request so that a working comparison must notice."""
    f = line.rstrip("\n").split("\t")

    def drop_middle(text, sep=" "):
        parts = text.split(sep) if sep else list(text)
        if len(parts) < 2:
            return text
        del parts[len(parts) // 2]
        return sep.join(parts)

    def bump(text, k, change):
        nums = text.split()
        nums[k] = str(change(int(nums[k])))
        return " ".join(nums)

    g = f[0]
    if g == "tennis":
        f[6] = drop_middle(f[6], "")
    elif g == "baseball":
        f[2] = bump(f[2], 0, lambda x: x + 1)
    elif g == "bridge":
        f[2] = bump(f[2], 4, lambda x: (x + 1) % 14)
    elif g == "mahjong":
        f[2] = bump(f[2], 1, lambda x: 1 - x)
    elif g == "snooker":
        f[3] = drop_middle(f[3])
    elif g in ("othello", "checkers", "shogi", "xiangqi"):
        f[2] = drop_middle(f[2])
    elif g == "go":
        f[5] = drop_middle(f[5])
    elif g == "hex":
        f[3] = {"x": "o", "o": "x", ".": "x"}[f[3][0]] + f[3][1:]
    elif g == "poker":
        f[3] = bump(f[3], 0, lambda x: x + 1)
    elif g in ("basketball", "shootout"):
        f[2] = drop_middle(f[2])
    elif g == "card":
        if f[2] == "snap":
            f[4] = str(int(f[4]) + 4)
    elif g == "cricket":
        f[4] = drop_middle(f[4])
    elif g == "dismissal":
        f[2] = "noball"
    return "\t".join(f) + "\n"


def lean(lines):
    """Send request lines to the Lean runner. Returns {id: answer}."""
    if os.environ.get("FAULT"):
        lines = [mutate(x) for x in lines]
    proc = subprocess.run([BIN], input="".join(lines), capture_output=True, text=True, check=True)
    got = {}
    for row in proc.stdout.splitlines():
        k, _, v = row.partition("\t")
        got[k] = v
    return got


def log(game, lines, mismatches, header="id\tclass\tdetail"):
    d = os.path.join(OUT, game)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, "summary.txt"), "w") as fh:
        fh.write("\n".join(lines) + "\n")
    with open(os.path.join(d, "mismatches.tsv"), "w") as fh:
        fh.write(header + "\n")
        for row in mismatches:
            fh.write("\t".join(str(x) for x in row) + "\n")
    print(f"[{game}]")
    print("\n".join(lines))


# --------------------------------------------------------------------------- tennis

DECIDERS = {"tie-break to 7 at 6 all": (6, 7), "advantage set": (6, 0),
            "tie-break to 10 at 6 all": (6, 10), "tie-break to 7 at 12 all": (12, 7),
            "match tie-break to 10": (0, 10)}


def tennis(points_csv, matches_csv):
    """Match Charting Project point files. Every point carries the score before it."""
    best_of = {}
    for row in csv.DictReader(open(matches_csv, encoding="utf-8", errors="replace")):
        best_of[row["match_id"]] = row.get("Best of", "3")
    matches = collections.OrderedDict()
    for row in csv.DictReader(open(points_csv, encoding="utf-8", errors="replace")):
        matches.setdefault(row["match_id"], []).append(row)

    reqs, want, meta = [], {}, {}
    skipped = 0
    for mid, rows in matches.items():
        try:
            rows.sort(key=lambda r: int(r["Pt"]))
            winners = "".join(str(int(r["PtWinner"])) for r in rows)
            states = [f"{int(r['Set1'])},{int(r['Set2'])},{int(r['Gm1'])},{int(r['Gm2'])},{int(r['Svr'])}"
                      for r in rows]
            sets = int(best_of.get(mid, "3") or 3) // 2 + 1
        except (ValueError, KeyError):
            skipped += 1
            continue
        if set(winners) - {"1", "2"} or sets not in (2, 3):
            skipped += 1
            continue
        want[mid] = states
        meta[mid] = (winners, sets)
        for n in (2, 3):
            for name, (level, target) in DECIDERS.items():
                reqs.append(f"tennis\t{mid}|{n}|{name}\t{states[0][-1]}\t{n}\t{level}\t{target}\t{winners}\n")
    got = lean(reqs)

    by_format = collections.Counter()
    classes = collections.Counter()
    mism = []
    points_ok = points_all = 0
    finished = upset = 0
    margins = []
    wrong_best_of = []
    for mid, states in want.items():
        winners, sets = meta[mid]
        points_all += len(states)
        best = None
        for n in (sets, 5 - sets):
            for name in DECIDERS:
                ans = got[f"{mid}|{n}|{name}"].split(";")
                agree = next((i for i in range(len(states)) if ans[i] != states[i]), len(states))
                if best is None or agree > best[1]:
                    best = (name, agree, ans, n)
                if agree == len(states):
                    break
            if best[1] == len(states):
                break
        name, agree, ans, used = best
        if agree == len(states) and used != sets:
            wrong_best_of.append(mid)
        sets = used
        if agree == len(states):
            classes["every point reproduced"] += 1
            by_format[name] += 1
            points_ok += agree
            sa, sb = (int(x) for x in ans[-1].split(",")[:2])
            if max(sa, sb) == sets:
                finished += 1
                a, b = winners.count("1"), winners.count("2")
                margins.append(((a - b) if sa > sb else (b - a), a + b, sets, mid))
                if (sa > sb and a < b) or (sb > sa and b < a):
                    upset += 1
        else:
            points_ok += agree
            # Does the record itself break a rule at the first difference?
            prev = states[agree - 1] if agree else "start"
            classes["record and model part ways"] += 1
            mism.append((mid, "first difference at point", agree + 1,
                         f"after {prev} record says {states[agree]} model says {ans[agree]}"))
    os.makedirs(os.path.join(OUT, "tennis"), exist_ok=True)
    with open(os.path.join(OUT, "tennis", "margins.tsv"), "w") as fh:
        fh.write("point_margin_of_winner\tpoints_played\tsets_to_win\tmatch\n")
        for m in margins:
            fh.write("\t".join(map(str, m)) + "\n")
    lines = [
        "tennis, archive: Match Charting Project, men's points 2020s",
        f"matches {len(want)}, points {points_all}, skipped for unreadable fields {skipped}",
        f"every point reproduced: {classes['every point reproduced']} matches",
        f"record and model part ways: {classes['record and model part ways']} matches",
        f"points before the first difference, all matches: {points_ok} of {points_all}",
        "deciding-set rule that reproduced the match: " +
        ", ".join(f"{k} {v}" for k, v in by_format.most_common()),
        f"completed matches {finished}, won with fewer points than the loser {upset}",
        "point margin of the winner: lowest {}, median {}, highest {}".format(
            min(m[0] for m in margins), sorted(m[0] for m in margins)[len(margins) // 2], max(m[0] for m in margins)),
        "winner behind on points by 1 to 2: {}, by 3 to 5: {}, by 6 to 10: {}, by more than 10: {}; level on points: {}".format(
            sum(1 for m in margins if -2 <= m[0] <= -1), sum(1 for m in margins if -5 <= m[0] <= -3),
            sum(1 for m in margins if -10 <= m[0] <= -6), sum(1 for m in margins if m[0] < -10),
            sum(1 for m in margins if m[0] == 0)),
        "best of three: {} of {} won with fewer points; best of five: {} of {}".format(
            sum(1 for m in margins if m[2] == 2 and m[0] < 0), sum(1 for m in margins if m[2] == 2),
            sum(1 for m in margins if m[2] == 3 and m[0] < 0), sum(1 for m in margins if m[2] == 3)),
        "largest deficit of a winner: {} points in match {} ({} points played)".format(
            -min(margins)[0], min(margins)[3], min(margins)[1]),
        f"matches reproduced only with a best-of other than the one the archive lists: {len(wrong_best_of)}",
    ]
    mism += [(m, "listed best-of is wrong", "", "reproduced with the other length") for m in wrong_best_of]
    log("tennis", lines, mism)


# --------------------------------------------------------------------------- baseball

def innings_batted(line):
    """Count the innings in a Retrosheet line score such as 010(10)0000x."""
    n, i = 0, 0
    while i < len(line):
        if line[i] == "(":
            i = line.index(")", i)
        if line[i] != "x":
            n += 1
        i += 1
    return n


def baseball(repo):
    """Retrosheet game logs. Rule 9.03(c) on each team's line of each game."""
    files = subprocess.run(["git", "-C", repo, "ls-tree", "-r", "--name-only", "HEAD"],
                           capture_output=True, text=True).stdout.split("\n")
    files = sorted(f for f in files if re.fullmatch(r"gl\d{4}\.txt", f.lower().split("/")[-1]))
    reqs, meta = [], {}
    incomplete = collections.Counter()
    for f in files:
        year = int("".join(ch for ch in f.split("/")[-1] if ch.isdigit()))
        text = subprocess.run(["git", "-C", repo, "show", f"HEAD:{f}"], capture_output=True).stdout
        for row in csv.reader(text.decode("latin-1").splitlines()):
            if len(row) < 77:
                continue
            # From 2020 a runner is placed on second base in each extra half-inning. From
            # August 2020 through 2021 the games of a doubleheader were scheduled for seven
            # innings. The doubleheader of 28 July 2020 has nine-inning line scores in the log.
            seven = year in (2020, 2021) and row[1] in ("1", "2") and row[0] >= "20200801"
            regulation = 7 if seven else 9
            for side, off, runs, opp_po, ls in (("visitor", 21, 9, 71, 19), ("home", 49, 10, 43, 20)):
                vals = [row[off], row[off + 9], row[off + 8], row[off + 6], row[off + 7],
                        row[off + 15], row[runs], row[off + 16], row[opp_po]]
                gid = f"{row[0]}-{row[3]}-{row[6]}-{row[1]}-{side}"
                try:
                    nums = [int(v) for v in vals]
                except ValueError:
                    incomplete[year // 10 * 10] += 1
                    continue
                if min(nums) < 0:
                    incomplete[year // 10 * 10] += 1
                    continue
                placed = max(0, innings_batted(row[ls]) - regulation) if year >= 2020 else 0
                meta[gid] = (year, nums, placed)
                reqs.append(f"baseball\t{gid}\t{' '.join(map(str, nums + [placed]))}\n")
    got = lean(reqs)
    by_decade = collections.defaultdict(lambda: [0, 0, 0])
    mism = []
    for gid, (year, nums, placed) in meta.items():
        d = by_decade[year // 10 * 10]
        written, counted = got[gid].split()
        d[0] += 1
        d[1] += written == "1"
        d[2] += counted == "1"
        if counted != "1":
            pa = sum(nums[:6])
            mism.append((gid, "does not balance",
                         f"plate appearances {pa}, placed runners {placed}, runs+left+putouts {sum(nums[6:])}",
                         pa + placed - sum(nums[6:])))
    total = sum(v[0] for v in by_decade.values())
    lines = ["baseball, archive: Retrosheet game logs 1871 to 2026, one line per team per game",
             f"team lines with every total present: {total}",
             f"balanced under Rule 9.03(c) as written: {sum(v[1] for v in by_decade.values())}",
             f"balanced once placed runners are counted: {sum(v[2] for v in by_decade.values())}",
             f"lines with a placed runner: {sum(1 for m in meta.values() if m[2])}",
             "placed runners per line: " + ", ".join(f"{k} on {v} lines" for k, v in sorted(
                 collections.Counter(m[2] for m in meta.values() if m[2]).items())),
             "games of 2020 to 2026 with a placed runner: {} of {}".format(
                 len({g.rsplit("-", 1)[0] for g, m in meta.items() if m[2]}),
                 len({g.rsplit("-", 1)[0] for g, m in meta.items() if m[0] >= 2020})),
             f"lines with a total missing: {sum(incomplete.values())}",
             "by decade: complete lines, balanced as written, balanced with placed runners (missing)"]
    for dec in sorted(set(by_decade) | set(incomplete)):
        v = by_decade.get(dec, [0, 0, 0])
        lines.append(f"  {dec}s  {v[0]}  {v[1]}  {v[2]}  ({incomplete.get(dec, 0)})")
    log("baseball", lines, mism, "id\tclass\ttotals\tdifference")


# --------------------------------------------------------------------------- bridge

def bridge():
    """Reference: the endplay library. Every contract, vulnerability and trick count."""
    from endplay.types import Contract, Vul
    letters = "CDHSN"
    reqs, want = [], {}
    for l, s, r, v, t in itertools.product(range(1, 8), range(5), range(3), range(2), range(14)):
        strain = "NT" if s == 4 else letters[s]
        c = Contract(f"{l}{strain}{'x' * r}")
        c.declarer = 0  # north
        c.result = t - (l + 6)
        k = f"{l}{strain}{'x' * r} {'vul' if v else 'nv'} {t} tricks"
        want[k] = str(c.score(Vul.both if v else Vul.none))
        reqs.append(f"bridge\t{k}\t{l} {s} {r} {v} {t}\n")
    got = lean(reqs)
    mism = [(k, "score differs", f"lean {got[k]} endplay {w}") for k, w in want.items() if got[k] != w]
    scores = sorted({int(x) for x in got.values()})
    made = [x for x in scores if x > 0]
    lines = ["bridge, reference: endplay " + "0.5.12" + " (no archive of scored results found)",
             f"results compared: {len(want)}, identical: {len(want) - len(mism)}",
             f"distinct scores: {len(scores)}, lowest {scores[0]}, highest {scores[-1]}",
             f"distinct scores for made contracts: {len(made)}, lowest {made[0]}"]
    log("bridge", lines, mism)


# --------------------------------------------------------------------------- mahjong

def mahjong():
    """Reference: the mahjong library's score calculator."""
    from mahjong.hand_calculating.scores import ScoresCalculator
    from mahjong.hand_calculating.hand_config import HandConfig, OptionalRules
    from mahjong.constants import EAST, SOUTH
    calc = ScoresCalculator()
    reqs, want = [], {}
    fus = [20, 25, 30, 40, 50, 60, 70, 80, 90, 100, 110]
    for k, d, h, f in itertools.product(range(2), range(2), range(1, 14), fus):
        opts = OptionalRules(kiriage=bool(k))
        wind = EAST if d else SOUTH
        ron = calc.calculate_scores(h, f, HandConfig(is_tsumo=False, player_wind=wind, options=opts))
        tsu = calc.calculate_scores(h, f, HandConfig(is_tsumo=True, player_wind=wind, options=opts))
        key = f"kiriage={k} dealer={d} han={h} fu={f}"
        # Lean prints: ron, what the dealer pays on a tsumo, what each other player pays.
        dealer_pays = tsu["main"]
        other_pays = tsu["main"] if d else tsu["additional"]
        want[key] = (ron["main"], dealer_pays, other_pays, d)
        reqs.append(f"mahjong\t{key}\t{k} {d} {h} {f}\n")
    got = lean(reqs)
    mism = []
    for key, (ron, dp, op, d) in want.items():
        g = [int(x) for x in got[key].split()]
        mine = (g[0], g[1], g[1] if d else g[2])
        if mine != (ron, dp, op):
            mism.append((key, "payment differs", f"lean {mine} library {(ron, dp, op)}"))
    lines = ["mahjong, reference: mahjong library score calculator (no archive replayed)",
             f"table cells compared: {len(want)}, identical: {len(want) - len(mism)}"]
    log("mahjong", lines, mism)


# --------------------------------------------------------------------------- darts

def darts():
    """Reference: a brute-force count over every one, two and three dart combination."""
    nums = range(1, 21)
    any_dart = [n for n in nums] + [2 * n for n in nums] + [3 * n for n in nums] + [25, 50]
    doubles = [2 * n for n in nums] + [50]
    finish = set()
    for d in doubles:
        finish.add(d)
        for a in any_dart:
            finish.add(a + d)
            for b in any_dart:
                finish.add(a + b + d)
    got = lean([f"darts\t{t}\t{t}\n" for t in range(0, 200)])
    mism = [(t, "differs", f"lean {got[str(t)]} brute force {int(t in finish)}")
            for t in range(200) if got[str(t)] != str(int(t in finish))]
    lines = ["darts, reference: brute force over every combination of up to three darts (no archive)",
             f"targets compared: 200, identical: {200 - len(mism)}",
             f"finishable targets: {len(finish)}, highest {max(finish)}"]
    log("darts", lines, mism)


# --------------------------------------------------------------------------- snooker

def snooker():
    """Reference: an independent simulation of the order of play, on random breaks."""
    def ref(free, vs):
        reds, phase, score, colours = 15, ("free" if free else "red"), 0, [2, 3, 4, 5, 6, 7]
        for v in vs:
            if phase in ("free", "red"):
                if v != 1 or reds == 0:
                    return "illegal"
                if phase == "red":
                    reds -= 1
                phase = "colour"
            elif phase == "colour":
                if not 2 <= v <= 7:
                    return "illegal"
                phase = "red" if reds else "clear"
            else:
                if not colours or v != colours[0]:
                    return "illegal"
                colours.pop(0)
            score += v
        return str(score)
    rng = random.Random(147)
    reqs, want = [], {}
    for i in range(20000):
        free = rng.random() < 0.2
        vs, reds, phase, colours = [], 15, ("free" if free else "red"), [2, 3, 4, 5, 6, 7]
        for _ in range(rng.randint(0, 40)):
            if rng.random() < 0.03:
                vs.append(rng.randint(0, 8))
                break
            if phase in ("free", "red"):
                if reds == 0:
                    break
                vs.append(1)
                reds -= phase == "red"
                phase = "colour"
            elif phase == "colour":
                vs.append(rng.choice([7, 7, 7, 6, 5, 4, 3, 2]))
                phase = "red" if reds else "clear"
            else:
                if not colours:
                    break
                vs.append(colours.pop(0))
        want[str(i)] = ref(free, vs)
        reqs.append(f"snooker\t{i}\t{int(free)}\t{' '.join(map(str, vs))}\n")
    got = lean(reqs)
    mism = [(k, "differs", f"lean {got[k]} reference {w}") for k, w in want.items() if got[k] != w]
    legal = [int(w) for w in want.values() if w != "illegal"]
    lines = ["snooker, reference: independent simulation on 20,000 random breaks (no archive)",
             f"breaks compared: {len(want)}, identical: {len(want) - len(mism)}",
             f"legal breaks {len(legal)}, highest {max(legal)}, illegal {len(want) - len(legal)}"]
    log("snooker", lines, mism)

# --------------------------------------------------------------------------- connect four

def connect4(zip_path):
    """UCI Connect-4 data set: every legal 8-ply position in which neither player has won
    and the next move is not forced, 67,557 of them, with the game-theoretic result."""
    import zipfile
    raw = zipfile.ZipFile(zip_path).read("connect-4.data.Z")
    text = subprocess.run(["gzip", "-dc"], input=raw, capture_output=True).stdout.decode()
    archive = {}
    for line in text.splitlines():
        parts = line.strip().split(",")
        if len(parts) == 43:
            archive["".join(parts[:42])] = parts[42]
    out = subprocess.run([BIN], input="connect4\tx\t8\n", capture_output=True, text=True).stdout
    layer, model = 0, {}
    for line in out.splitlines():
        f = line.split("\t")
        if f[0] == "c4layer":
            layer = int(f[1])
        elif f[0] == "c4":
            model[f[1]] = (int(f[2]), int(f[3]))
    inside = [k for k in archive if k in model]
    # Which reading of "not forced" gives the archive exactly?
    readings = {
        "the second player has no immediate win to block": lambda m, o: o == 0,
        "neither player has an immediate win": lambda m, o: m == 0 and o == 0,
        "the first player has no immediate win": lambda m, o: m == 0,
    }
    lines = ["connect four, archive: UCI Connect-4 data set (Tromp), 8-ply positions",
             f"archive positions: {len(archive)}",
             f"positions the model reaches in 8 plies: {layer}, of which nobody has four in a row: {len(model)}",
             f"archive positions that the model also reaches: {len(inside)} of {len(archive)}"]
    mism = [(k, "archive position the model does not reach", "") for k in archive if k not in model]
    def mirror(k):
        return "".join(k[6 * c: 6 * c + 6] for c in range(6, -1, -1))
    for name, test in readings.items():
        chosen = {k for k, (m, o) in model.items() if test(m, o)}
        classes = {min(k, mirror(k)) for k in chosen}
        hit = collections.Counter(min(k, mirror(k)) for k in archive)
        exact = set(hit) == classes and max(hit.values()) == 1 and set(archive) <= chosen
        lines.append(f"reading '{name}': model {len(chosen)} positions, {len(classes)} up to "
                     f"left-right reflection, archive holds exactly one of each: {exact}")
    log("connect4", lines, mism)


# --------------------------------------------------------------------------- othello

def othello(*zips):
    """WTHOR tournament base of the French Othello federation. Moves and the final count."""
    import zipfile
    reqs, meta = [], {}
    for zp in zips:
        z = zipfile.ZipFile(zp)
        d = z.read(z.namelist()[0])
        year = d[10] + 256 * d[11]
        for g in range((len(d) - 16) // 68):
            rec = d[16 + 68 * g: 16 + 68 * (g + 1)]
            moves = [(m // 10 - 1) * 8 + (m % 10 - 1) for m in rec[8:] if m]
            gid = f"{year}-{g}"
            meta[gid] = (rec[6], len(moves))
            reqs.append(f"othello\t{gid}\t{' '.join(map(str, moves))}\n")
    got = lean(reqs)
    cls = collections.Counter()
    mism = []
    moves_total = passes = 0
    for gid, (black_recorded, n) in meta.items():
        verdict, played, counts, npass, over = got[gid].split("\t")
        b, w = (int(x) for x in counts.split())
        moves_total += int(played)
        passes += int(npass)
        if verdict != "ok":
            cls["a recorded move is illegal in the model"] += 1
            mism.append((gid, verdict, f"recorded black score {black_recorded}"))
            continue
        # WTHOR gives the empty squares to the winner.
        empties = 64 - b - w
        final = b + empties if b > w else (b if b < w else b + empties // 2)
        if over != "1":
            cls["record stops before the game is over"] += 1
            if black_recorded != final:
                mism.append((gid, "unfinished", f"board {b}-{w}, recorded black score {black_recorded}"))
        elif black_recorded == final:
            cls["all moves legal and final count equal"] += 1
        else:
            cls["final count differs"] += 1
            mism.append((gid, "count differs", f"board {b}-{w}, with empties {final}, recorded {black_recorded}"))
    lines = ["othello, archive: WTHOR base, tournament games of 2021 to 2023",
             f"games {len(meta)}, moves replayed {moves_total}, passes the model inserted {passes}"]
    lines += [f"{k}: {v}" for k, v in cls.most_common()]
    log("othello", lines, mism)


# --------------------------------------------------------------------------- hex

def hex():
    """Reference: an independent search on random boards. Also counts winners on full boards."""
    def ref(n, cells, p):
        ch = "x" if p else "o"
        start = [k if p else k * n for k in range(n)]
        seen, todo = set(), [i for i in start if cells[i] == ch]
        while todo:
            i = todo.pop()
            if i in seen:
                continue
            seen.add(i)
            r, c = divmod(i, n)
            for dr, dc in ((-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0)):
                rr, cc = r + dr, c + dc
                if 0 <= rr < n and 0 <= cc < n and cells[rr * n + cc] == ch:
                    todo.append(rr * n + cc)
        return any((i // n == n - 1) if p else (i % n == n - 1) for i in seen)
    rng = random.Random(11)
    reqs, want, full = [], {}, []
    for k in range(6000):
        n = rng.choice([3, 5, 7, 11])
        if k % 2:
            cells = [rng.choice("xo") for _ in range(n * n)]
            half = n * n // 2
            cells = list("x" * (n * n - half) + "o" * half)
            rng.shuffle(cells)
            full.append(str(k))
        else:
            cells = [rng.choice("xo..") for _ in range(n * n)]
        cells = "".join(cells)
        want[str(k)] = f"{int(ref(n, cells, True))} {int(ref(n, cells, False))}"
        reqs.append(f"hex\t{k}\t{n}\t{cells}\n")
    got = lean(reqs)
    mism = [(k, "differs", f"lean {got[k]} reference {w}") for k, w in want.items() if got[k] != w]
    one = sum(1 for k in full if got[k] in ("1 0", "0 1"))
    lines = ["hex, reference: independent search on 6,000 random boards of size 3 to 11 (no archive)",
             f"boards compared: {len(want)}, identical: {len(want) - len(mism)}",
             f"full boards: {len(full)}, with exactly one winner: {one}"]
    log("hex", lines, mism)


# --------------------------------------------------------------------------- go

def go(tar_path):
    """KGS game records. Reference: the sgfmill board. Counts what each rule set would object to."""
    import tarfile
    from sgfmill import sgf, sgf_moves, boards
    t = tarfile.open(tar_path)
    reqs, want, meta = [], {}, {}
    unread = 0
    for m in t.getmembers():
        if not m.name.endswith(".sgf"):
            continue
        try:
            game = sgf.Sgf_game.from_bytes(t.extractfile(m).read())
            board, plays = sgf_moves.get_setup_and_moves(game)
        except Exception:
            unread += 1
            continue
        n = game.get_size()
        setup = {"b": [], "w": []}
        for colour, (r, c) in board.list_occupied_points():
            setup[colour].append(r * n + c)
        toks, verdict = [], "ok"
        for k, (colour, mv) in enumerate(plays, 1):
            if mv is None:
                toks.append(colour + "p")
                continue
            toks.append(f"{colour}{mv[0] * n + mv[1]}")
            if verdict == "ok":
                try:
                    board.play(mv[0], mv[1], colour)
                except ValueError:
                    verdict = f"occupied:{k}"
        gid = m.name.split("/")[-1]
        key = "".join({"b": "x", "w": "o", None: "."}[board.get(r, c)] for r in range(n) for c in range(n))
        want[gid] = (verdict, key, board.area_score())
        meta[gid] = (len(setup["b"]), len(setup["w"]), game.get_root().get("RU") if game.get_root().has_property("RU") else "?")
        reqs.append(f"go\t{gid}\t{n}\t{' '.join(map(str, setup['b']))}\t{' '.join(map(str, setup['w']))}\t{' '.join(toks)}\n")
    got = lean(reqs)
    same = books = 0
    mism = []
    superko, ko, suicide = [], [], []
    gap = collections.Counter()
    moves_total = 0
    for gid, (verdict, key, area) in want.items():
        f = got[gid].split("\t")
        cb, cw = (int(x) for x in f[3].split())
        sfb, sfw = (int(x) for x in f[4].split())
        sb, sw = (int(x) for x in f[5].split())
        tb, tw = (int(x) for x in f[6].split())
        pb, pw = (int(x) for x in f[10].split())
        moves_total += int(f[1])
        if f[0] == "ok" and verdict == "ok":
            if f[2] == key and (sb + tb) - (sw + tw) == area:
                same += 1
            else:
                mism.append((gid, "final board or area score differs from sgfmill", ""))
            hb, hw, _ = meta[gid]
            # The bookkeeping the scoring theorem assumes: stones on the board are stones
            # placed less stones lost.
            if sb == hb + pb - cw - sfb and sw == hw + pw - cb - sfw:
                books += 1
                gap[(hb + pb) - (hw + pw)] += 1
            else:
                mism.append((gid, "stone count does not match placed less lost", ""))
        else:
            mism.append((gid, "a move lands on an occupied point", f"lean {f[0]} sgfmill {verdict}"))
        if f[7] != "0":
            superko.append((gid, "a position repeats, which positional superko forbids", f"move {f[7]}"))
        if f[8] != "0":
            ko.append((gid, "immediate recapture of a ko", f"move {f[8]}"))
        if f[9] != "0":
            suicide.append((gid, "suicide", f"move {f[9]}"))
    rules = collections.Counter(v[2] for v in meta.values())
    lines = ["go, archive: KGS game records of April 2019 (u-go.net), reference: sgfmill",
             f"games {len(want)}, stones played {moves_total}, files unread {unread}",
             "rules named in the records: " + ", ".join(f"{k} {v}" for k, v in rules.most_common()),
             f"final board and area score identical to sgfmill: {same} of {len(want)}",
             f"stones on board equal stones placed less stones lost: {books} of {len(want)}",
             "area margin less territory margin, by the scoring theorem: " +
             f"0 in {gap[0]} games, +1 in {gap[1]}, -1 in {gap[-1]}, " +
             f"larger in {sum(v for k, v in gap.items() if abs(k) > 1)} (handicap stones and passes)",
             f"games with a move that only suicide rules allow: {len(suicide)}",
             f"games with an immediate ko recapture: {len(ko)}",
             f"games with a repeated position, legal by the ko rule and illegal by superko: {len(superko)}"]
    log("go", lines, mism + superko + ko + suicide)

# --------------------------------------------------------------------------- checkers

def checkers(zip_path):
    """Open Checkers Archive 2.0 (Fierz). Every recorded move must be legal in the model."""
    import zipfile
    text = zipfile.ZipFile(zip_path).read("OCA_2.0.pdn").decode("latin-1")
    reqs, meta = [], {}
    setup = 0
    for k, g in enumerate(re.split(r"(?=\[Event )", text)):
        heads = dict(re.findall(r'\[(\w+) "([^"]*)"\]', g))
        if not heads:
            continue
        if "FEN" in heads or "SetUp" in heads:
            setup += 1
            continue
        body = re.sub(r"\{[^}]*\}", " ", re.sub(r'\[\w+ "[^"]*"\]', " ", g)).replace("1/2-1/2", " ")
        toks = [t for t in re.findall(r"\b\d{1,2}(?:[-x]\d{1,2})+\b", body)
                if 0 not in [int(x) for x in re.split("[-x]", t)]]
        if not toks:
            continue
        gid = f"{k}:{heads.get('Event', '?')}"[:60]
        meta[gid] = heads.get("Result", "?")
        reqs.append(f"checkers\t{gid}\t{' '.join(toks)}\n")
    got = lean(reqs)
    cls = collections.Counter()
    ends = collections.Counter()
    mism = []
    plies = forced = 0
    for gid, result in meta.items():
        verdict, n, counts, over, side, f = got[gid].split("\t")
        plies += int(n)
        forced += int(f)
        if verdict == "ok":
            cls["every recorded move is legal"] += 1
            if over == "1":
                board_says = "0-1" if side == "b" else "1-0"
                ends[(board_says, result)] += 1
                if result != board_says:
                    mism.append((gid, "result", f"side to move has no move, board says {board_says}, record says {result}"))
        else:
            cls["a recorded move is not legal in the model"] += 1
            mism.append((gid, verdict, f"record result {result}"))
    lines = ["checkers, archive: Open Checkers Archive 2.0, games from 1841 on",
             f"games {len(meta)}, moves replayed {plies}, games from a set position skipped {setup}",
             f"positions where a capture was compulsory: {forced}"]
    lines += [f"{k}: {v}" for k, v in cls.most_common()]
    lines.append("games played until a side cannot move, board result against recorded result: " +
                 ", ".join(f"{a} recorded as {b}: {v}" for (a, b), v in sorted(ends.items())))
    log("checkers", lines, mism)


# --------------------------------------------------------------------------- poker

def poker(repo):
    """Poker hand histories in PHH format, no-limit hold'em. The model divides the pot and the
    result is compared with the finishing stacks the record gives."""
    import glob
    import tomllib
    rank = {r: i + 2 for i, r in enumerate("23456789TJQKA")}
    suit = {x: i for i, x in enumerate("cdhs")}

    def cards(text):
        if "?" in text:
            return []
        return [rank[text[i]] * 4 + suit[text[i + 1]] for i in range(0, len(text), 2)]

    reqs, meta = [], {}
    other = 0
    for f in sorted(glob.glob(os.path.join(repo, "data", "**", "*.phh"), recursive=True)):
        try:
            h = tomllib.load(open(f, "rb"))
        except Exception:
            other += 1
            continue
        if h.get("variant") != "NT" or "finishing_stacks" not in h:
            other += 1
            continue
        n = len(h["starting_stacks"])
        start = [int(x) for x in h["starting_stacks"]]
        total, bets = [0] * n, [0] * n
        folded, hole, board = [False] * n, [[] for _ in range(n)], []
        antes = [0] * n          # dead money: it joins the pot and is not part of the bet to call
        for i, a in enumerate(h.get("antes", [])):
            antes[i] = int(a)
        for i, b in enumerate(h.get("blinds_or_straddles", [])):
            bets[i] = int(b)
            total[i] += int(b)
        try:
            for act in h["actions"]:
                p = act.split()
                if p[0] == "d":
                    if p[1] == "dh":
                        hole[int(p[2][1:]) - 1] = cards(p[3])
                    else:
                        board += cards(p[2])
                        bets = [0] * n
                    continue
                i = int(p[0][1:]) - 1
                if p[1] == "f":
                    folded[i] = True
                elif p[1] == "cc":
                    add = min(max(bets) - bets[i], start[i] - antes[i] - total[i])
                    bets[i] += add
                    total[i] += add
                elif p[1] == "cbr":
                    add = int(float(p[2])) - bets[i]
                    bets[i] += add
                    total[i] += add
                elif p[1] == "sm" and len(p) > 2 and cards(p[2]):
                    hole[i] = cards(p[2])
        except (ValueError, KeyError, IndexError):
            other += 1
            continue
        gid = os.path.relpath(f, repo)
        change = [int(a) - b for a, b in zip(h["finishing_stacks"], start)]
        live = "".join("0" if x else "1" for x in folded)
        meta[gid] = ([t + a for t, a in zip(total, antes)], change, live.count("1"), len(set(t for t, x in zip(total, folded) if not x)))
        holes = "|".join(" ".join(map(str, c)) if c else "-" for c in hole)
        reqs.append(f"poker\t{gid}\t{' '.join(map(str, antes))}\t{' '.join(map(str, total))}\t{live}\t{' '.join(map(str, board))}\t{holes}\n")
    got = lean(reqs)
    same = conserved = showdown = uneven = 0
    mism = []
    for gid, (total, change, nlive, levels) in meta.items():
        pay = [int(x) for x in got[gid].split()]
        conserved += sum(pay) == sum(total)
        showdown += nlive > 1
        uneven += nlive > 1 and levels > 1
        if [p - t for p, t in zip(pay, total)] == change:
            same += 1
        else:
            mism.append((gid, "stacks differ", f"model {[p - t for p, t in zip(pay, total)]} record {change}"))
    lines = ["poker, archive: PHH data set, no-limit hold'em hands (Pluribus sessions and others)",
             f"hands {len(meta)}, files of another game or unreadable {other}",
             f"finishing stacks identical: {same}",
             f"chips paid out equal chips put in: {conserved}",
             f"hands with a showdown: {showdown}, of which the live players had put in unequal amounts: {uneven}"]
    log("poker", lines, mism)

# --------------------------------------------------------------------------- shogi

MASK = (1 << 64) - 1
FNV0, FNVP = 14695981039346656037, 1099511628211


def fnv_str(text):
    h = FNV0
    for ch in text.encode():
        h = ((h ^ ch) * FNVP) & MASK
    return h


def shogi(csa_dir):
    """Floodgate server records for one day. Reference: python-shogi, on every position.
    The server's own ruling of a repetition draw is checked against the model."""
    import glob
    import shogi as sh
    import shogi.CSA
    letters = {1: "P", 2: "L", 3: "N", 4: "S", 5: "G", 6: "B", 7: "R", 8: "K",
               9: "T", 10: "U", 11: "M", 12: "A", 13: "H", 14: "D"}
    cache = {}

    def ref(moves):
        board = sh.Board()
        total, hm, verdict, k = 0, FNV0, "ok", 0
        for u in moves:
            legal = [m.usi() for m in board.legal_moves]
            total += len(legal)
            hm = (hm * FNVP + sum(cache.setdefault(x, fnv_str(x)) for x in legal)) & MASK
            if u not in legal:
                verdict = f"illegal:{k + 1}:{u}"
                break
            board.push_usi(u)
            k += 1
        legal = [m.usi() for m in board.legal_moves]
        total += len(legal)
        hm = (hm * FNVP + sum(cache.setdefault(x, fnv_str(x)) for x in legal)) & MASK
        cells = ""
        for i in range(81):
            pc = board.piece_at(i)
            cells += "." if pc is None else (letters[pc.piece_type] if pc.color == sh.BLACK
                                             else letters[pc.piece_type].lower())
        hands = [" ".join(str(board.pieces_in_hand[c][t]) for t in range(1, 8)) for c in (sh.BLACK, sh.WHITE)]
        key = cells + (" b " if board.turn == sh.BLACK else " w ") + hands[0] + " / " + hands[1]
        status = ("checkmate" if board.is_checkmate() else "nomoves" if not legal
                  else "repetition" if board.is_fourfold_repetition() else "open")
        return [verdict, str(k), str(total), str(hm), key, status]

    games = {}
    for f in sorted(glob.glob(os.path.join(csa_dir, "*.csa"))):
        text = open(f, encoding="utf-8", errors="replace").read()
        try:
            rec = sh.CSA.Parser.parse_str(text)[0]
        except Exception:
            continue
        if rec["sfen"] != sh.STARTING_SFEN:
            continue
        end = re.findall(r"^'summary:([a-z_ ]+):", text, re.M)
        games["archive:" + os.path.basename(f)[-18:]] = (rec["moves"], end[-1] if end else "?")
    rng = random.Random(81)
    for g in range(150):
        board, moves = sh.Board(), []
        while len(moves) < 250:
            legal = list(board.legal_moves)
            if not legal:
                break
            # Captures and drops more often than chance, so that hands fill and empty.
            pick = [m for m in legal if m.drop_piece_type or board.piece_at(m.to_square)]
            m = rng.choice(pick) if pick and rng.random() < 0.5 else rng.choice(legal)
            board.push(m)
            moves.append(m.usi())
        games[f"random:{g}"] = (moves, "random")
    got = lean([f"shogi\t{gid}\t{' '.join(m)}\n" for gid, (m, _) in games.items()] +
               [f"shogiperft\tperft{d}\t{d}\n" for d in (1, 2, 3, 4)])
    stats = {"archive": collections.Counter(), "random": collections.Counter()}
    ends = collections.Counter()
    mism = []
    for gid, (moves, end) in games.items():
        kind = gid.split(":")[0]
        w, g = ref(moves), got[gid].split("\t")
        st = stats[kind]
        st["games"] += 1
        st["positions"] += int(w[1]) + 1
        st["legal"] += int(w[2])
        mine = "repetition" if g[5].startswith(("fourfold", "perpetual")) else g[5]
        if g[:5] == w[:5] and mine == w[5]:
            st["identical"] += 1
        else:
            first = next(i for i in range(6) if (g[i] if i < 5 else mine) != w[i])
            mism.append((gid, "differs from python-shogi",
                         ["verdict", "plies", "legal moves", "legal move sets", "final position", "status"][first]))
        if g[6] != "1":
            mism.append((gid, "pieces not all accounted for", ""))
        st["forty pieces throughout"] += g[6] == "1"
        if kind == "archive":
            ends[(end, g[5])] += 1
    known = {1: 30, 2: 900, 3: 25470, 4: 719731}
    lines = ["shogi, archive: floodgate server records of 1 January 2024, reference: python-shogi",
             "move sequences from the opening position, depth 1 to 4: " +
             ", ".join(f"{got[f'perft{d}']}" for d in known) +
             f" (published {', '.join(map(str, known.values()))})"]
    for kind, st in stats.items():
        lines.append(f"{kind}: {st['identical']} of {st['games']} games identical to python-shogi, "
                     f"{st['positions']} positions, {st['legal']} legal moves compared, "
                     f"forty pieces throughout in {st['forty pieces throughout']}")
    lines.append("how the server ended each game, against what the model sees at the last position:")
    for (end, mine), v in sorted(ends.items()):
        lines.append(f"  {end}: {mine}: {v}")
    log("shogi", lines, mism)


# --------------------------------------------------------------------------- xiangqi

def xiangqi():
    """Reference: Fairy-Stockfish through pyffish, on every position of seeded random games."""
    import pyffish as sf
    start = sf.start_fen("xiangqi")
    cache = {}

    def perft(moves, d):
        legal = sf.legal_moves("xiangqi", start, moves)
        return len(legal) if d == 1 else sum(perft(moves + [m], d - 1) for m in legal)

    rng = random.Random(90)
    games, want = {}, {}
    for g in range(400):
        moves, total, hm = [], 0, FNV0
        while True:
            legal = sf.legal_moves("xiangqi", start, moves)
            total += len(legal)
            hm = (hm * FNVP + sum(cache.setdefault(x, fnv_str(x)) for x in legal)) & MASK
            if not legal or len(moves) >= 200:
                break
            moves.append(rng.choice(legal))
        key = " ".join(sf.get_fen("xiangqi", start, moves).split()[:2])
        games[str(g)] = moves
        want[str(g)] = ["ok", str(len(moves)), str(total), str(hm), key, "lost" if not legal else "open"]
    got = lean([f"xiangqi\t{g}\t{' '.join(m)}\n" for g, m in games.items()] +
               [f"xqperft\tperft{d}\t{d}\n" for d in (1, 2, 3, 4)])
    mism = [(g, "differs from Fairy-Stockfish", f"lean {got[g][:80]}") for g, w in want.items()
            if got[g].split("\t") != w]
    known = {1: 44, 2: 1920, 3: 79666, 4: 3290240}
    ref = {d: perft([], d) for d in known}
    lines = ["xiangqi, reference: Fairy-Stockfish (pyffish) on seeded random games (no archive reached)",
             "move sequences from the opening position, depth 1 to 4: " +
             ", ".join(got[f"perft{d}"] for d in known) +
             f" (Fairy-Stockfish {', '.join(str(ref[d]) for d in known)}, "
             f"published {', '.join(map(str, known.values()))})",
             f"games {len(want)}, identical: {len(want) - len(mism)}, "
             f"positions {sum(int(w[1]) + 1 for w in want.values())}, "
             f"legal moves compared {sum(int(w[2]) for w in want.values())}",
             f"games that end with the side to move having no legal move: "
             f"{sum(1 for w in want.values() if w[5] == 'lost')}"]
    log("xiangqi", lines, mism)


if __name__ == "__main__":
    BIN, OUT, game = sys.argv[1], sys.argv[2], sys.argv[3]
    globals()[game](*sys.argv[4:])
