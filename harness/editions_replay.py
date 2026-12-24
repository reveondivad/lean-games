"""Replays that compare rule editions of one game.

Usage: editions_replay.py <games-replay binary> <results dir> <study> <data dir>
  football  nflverse play-by-play, one pbp_YYYY.csv.gz per season: every kickoff under every
            NFL kickoff edition, the plays of each half against the proved bound, and overtime
  mma       ufc_fight_results.csv and ufc_event_details.csv scraped from ufcstats.com: every bout
            against its time format, and every decision against the three cards
  f1        the f1db CSV release: race points under every scale, and the lap count rule
"""
import collections, csv, glob, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import games_replay as gr

NFL_EDITIONS = ["nfl1994", "nfl2011", "nfl2016", "nfl2023", "nfl2024", "nfl2025"]


def in_force(season):
    return ("nfl1994" if season <= 2010 else "nfl2011" if season <= 2015 else "nfl2016" if season <= 2022
            else "nfl2023" if season == 2023 else "nfl2024" if season == 2024 else "nfl2025")


def own_line(text, team):
    """'KC 25' as a yard line of `team`'s own side; '50' is midfield."""
    m = re.match(r"^\s*(?:([A-Z]{2,3}) )?(\d+)\s*$", str(text))
    if not m:
        return None
    n = int(m.group(2))
    if m.group(1) is None:
        return n
    return n if m.group(1) == team else 100 - n


def hist(c):
    return ", ".join(f"{k}: {v}" for k, v in sorted(c.items()))


# ------------------------------------------------------------------------------- football
def football(datadir):
    import pandas as pd
    cols = ["game_id", "season", "season_type", "qtr", "game_half", "desc", "play_type", "kickoff_attempt",
            "touchback", "yardline_100", "kickoff_fair_catch", "kickoff_out_of_bounds", "penalty", "posteam",
            "half_seconds_remaining", "quarter_seconds_remaining", "drive_start_yard_line", "two_point_attempt",
            "home_score", "away_score", "order_sequence", "kickoff_returner_player_name"]
    PLAYS = {"kickoff", "run", "pass", "punt", "field_goal", "extra_point", "qb_kneel", "qb_spike"}
    kicks = []                                   # (season, type, id, kick line, ending, y, observed spot)
    season_rows, half_counts, half_lines, ot_lines = [], collections.Counter(), [], []
    longest = (0, "")
    timed = zero_timed = tb_total = tb_zero = try_total = try_zero = 0
    halves = 0
    extended = collections.Counter()
    ot_seen = collections.Counter(); ties = collections.Counter(); ot_len = {}; double_ot = []; reg_past_one = 0
    for path in sorted(glob.glob(os.path.join(datadir, "pbp_*.csv.gz"))):
        d = pd.read_csv(path, usecols=cols, low_memory=False)
        d = d.sort_values(["game_id", "order_sequence"]).reset_index(drop=True)
        season = int(d.season.iloc[0])
        # ---- kickoffs
        k = d[(d.kickoff_attempt == 1) & (d.play_type == "kickoff")]
        skip = collections.Counter()
        n_reg = ret_reg = tb_reg = fc_reg = 0
        starts = []
        for r in k.itertuples():
            desc = str(r.desc)
            if "onside" in desc.lower():
                skip["onside kick"] += 1; continue
            line = int(r.yardline_100) if r.yardline_100 == r.yardline_100 else -1
            if line == 20:
                skip["safety kick"] += 1; continue
            spot = own_line(r.drive_start_yard_line, r.posteam)
            if r.season_type == "REG":
                n_reg += 1
                tb_reg += int(r.touchback == 1)
                fc_reg += int(r.kickoff_fair_catch == 1 and r.touchback != 1)
                ret_reg += int(isinstance(r.kickoff_returner_player_name, str) and r.touchback != 1 and r.kickoff_fair_catch != 1)
                if spot is not None and r.penalty != 1:
                    starts.append(spot)
            if r.penalty == 1:
                skip["penalty on the kick"] += 1; continue
            if line not in (30, 35):
                skip["kick moved by an earlier penalty"] += 1; continue
            if r.touchback == 1:
                ending, y = ("bounce" if "landing zone to end zone" in desc else "fly"), 0
            elif r.kickoff_fair_catch == 1:
                m = re.search(r" to ([A-Z]{2,3}) (\d+)", desc)
                if not m:
                    skip["fair catch with no spot in the record"] += 1; continue
                ending, y = "fc", (int(m.group(2)) if m.group(1) == r.posteam else 100 - int(m.group(2)))
            else:
                ending, y = "live", 0
            kicks.append((season, r.season_type, f"{r.game_id}:{int(r.order_sequence)}", line, ending, y, spot))
        season_rows.append((season, n_reg, tb_reg, fc_reg, ret_reg, sum(starts) / max(1, len(starts)), dict(skip)))
        # ---- halves
        reg = d[d.game_half.isin(["Half1", "Half2"])]
        is_play = reg.play_type.isin(PLAYS)
        for (gid, half), n in reg[is_play].groupby(["game_id", "game_half"]).size().items():
            half_counts[int(n)] += 1; halves += 1
            if n > longest[0]:
                longest = (int(n), f"{gid} {half}")
        nxt = reg.half_seconds_remaining.shift(-1)
        same = (reg.game_id == reg.game_id.shift(-1)) & (reg.game_half == reg.game_half.shift(-1))
        el = reg.half_seconds_remaining - nxt
        scrim = reg.play_type.isin({"run", "pass", "punt", "field_goal", "qb_kneel", "qb_spike"}) & (reg.two_point_attempt != 1)
        t = scrim & same & (reg.half_seconds_remaining > 0)
        timed += int(t.sum()); zero_timed += int((t & (el == 0)).sum())
        tb = (reg.play_type == "kickoff") & (reg.touchback == 1) & same
        tb_total += int(tb.sum()); tb_zero += int((tb & (el == 0)).sum())
        tr = ((reg.play_type == "extra_point") | (reg.two_point_attempt == 1)) & same
        try_total += int(tr.sum()); try_zero += int((tr & (el == 0)).sum())
        unt = reg[scrim & (reg.half_seconds_remaining == 0)]
        for _, n in unt.groupby(["game_id", "game_half"]).size().items():
            extended[int(n)] += 1
        # ---- overtime
        g = d.groupby("game_id").agg(q=("qtr", "max"), st=("season_type", "first"), h=("home_score", "first"), a=("away_score", "first"))
        for gid, r in g.iterrows():
            if r.q >= 5:
                ot_seen[(season, r.st == "REG")] += 1
                if r.st == "REG" and r.h == r.a:
                    ties[season] += 1
                if r.st == "REG" and r.q > 5:
                    reg_past_one += 1
                if r.q >= 6:
                    double_ot.append(f"{gid} ({r.st})")
        o = d[(d.qtr == 5) & (d.season_type == "REG")]
        if len(o):
            ot_len[season] = int(o.quarter_seconds_remaining.max())
    # ---- Lean: every ending under every edition
    combos = sorted({(e, x[4], x[5]) for x in kicks for e in NFL_EDITIONS if x[4] != "live"} | {(e, "fly", 0) for e in NFL_EDITIONS})
    got = gr.lean([f"kickoff\t{e}|{kind}|{y}\t{e}\t{kind}\t{y}\n" for e, kind, y in combos])
    rule = {}
    for e, kind, y in combos:
        a, b = got[f"{e}|{kind}|{y}"].split()
        rule[(e, kind, y)] = (int(a), None if b == "-" else int(b))

    def agrees(e, x):
        _, _, _, line, ending, y, spot = x
        kl, sp = rule[(e, "fly", 0)] if ending == "live" else rule[(e, ending, y)]
        if line != kl:
            return False
        return True if ending == "live" else (sp is not None and sp == spot)

    seasons = sorted({x[0] for x in kicks})
    matrix, mism = [], []
    for s in seasons:
        dead = [x for x in kicks if x[0] == s and x[4] != "live"]
        matrix.append((s, len(dead), [sum(agrees(e, x) for x in dead) for e in NFL_EDITIONS]))
    total = ok = 0
    cls = collections.Counter()
    for x in kicks:
        e = in_force(x[0]); total += 1
        if agrees(e, x):
            ok += 1; continue
        kl, sp = rule[(e, "fly", 0)] if x[4] == "live" else rule[(e, x[4], x[5])]
        if x[3] != kl:
            c = "kick line off the edition, record or penalty carried over"
        elif sp is None:
            c = "fair catch in an edition whose model leaves it out, model"
        elif x[6] is None:
            c = "no drive start in the record, record"
        else:
            c = "next series starts off the spot, penalty after the kick or record"
        cls[c] += 1
        mism.append((x[2], c, f"season {x[0]} kick from {x[3]} ending {x[4]} y {x[5]} observed {x[6]} rule {sp}"))
    dead_all = [x for x in kicks if x[4] != "live"]
    lines = [f"KICKOFF. {len(kicks)} kickoffs from the standard line with no penalty, seasons {seasons[0]} to {seasons[-1]}",
             f"left out before the comparison: {hist(collections.Counter({k: sum(r[6].get(k, 0) for r in season_rows) for k in set().union(*[r[6] for r in season_rows])}))}",
             f"kick line and spot agree with the edition in force: {ok} of {total}",
             f"differences by class: {hist(cls)}",
             f"kickoffs that end dead (touchback or fair catch): {len(dead_all)}; of them fair catches {sum(1 for x in dead_all if x[4] == 'fc')}, touchbacks after a bounce {sum(1 for x in dead_all if x[4] == 'bounce')}",
             "share of dead kickoffs that each edition explains, by season (edition order " + ", ".join(NFL_EDITIONS) + ")"]
    for s, n, a in matrix:
        lines.append(f"  {s}  n {n:5d}  " + "  ".join(f"{100 * v / max(1, n):5.1f}" for v in a) + f"   in force {in_force(s)}")
    best = sum(1 for s, n, a in matrix if a[NFL_EDITIONS.index(in_force(s))] == max(a))
    lines.append(f"seasons in which the edition in force explains the most dead kickoffs: {best} of {len(matrix)}")
    lines.append("regular season by year: kickoffs, touchback share, fair catch share, return share, mean start of the next series")
    for s, n, tb_, fc, ret, st, _ in season_rows:
        lines.append(f"  {s}  {n:5d}  {100 * tb_ / n:5.1f}  {100 * fc / n:5.1f}  {100 * ret / n:5.1f}  {st:5.1f}")
    gr.log("kickoff", lines, mism)
    with open(os.path.join(gr.OUT, "kickoff", "matrix.tsv"), "w") as fh:
        fh.write("season\tdead_kickoffs\t" + "\t".join(NFL_EDITIONS) + "\tin_force\n")
        for s, n, a in matrix:
            fh.write(f"{s}\t{n}\t" + "\t".join(str(v) for v in a) + f"\t{in_force(s)}\n")
    with open(os.path.join(gr.OUT, "kickoff", "seasons.tsv"), "w") as fh:
        fh.write("season\tkickoffs\ttouchbacks\tfair_catches\treturns\tmean_start\n")
        for s, n, tb_, fc, ret, st, _ in season_rows:
            fh.write(f"{s}\t{n}\t{tb_}\t{fc}\t{ret}\t{st:.2f}\n")
    # ---- halves against the bound
    bound = int(gr.lean(["halfmax\tb\t1800\n"])["b"])
    counts = sorted(half_counts.elements())
    med = counts[len(counts) // 2]
    lines = [f"HALF. {halves} halves of regulation, seasons {seasons[0]} to {seasons[-1]}",
             f"plays in a half (kickoffs, scrimmage downs and tries, with plays wiped out by a penalty left out): least {counts[0]}, median {med}, most {longest[0]} in {longest[1]}",
             f"bound proved in Lean for a half of 1,800 seconds without fouls: {bound} plays; the fullest half reaches {100 * longest[0] / bound:.1f}% of it",
             f"timed downs with a later play in the same half: {timed}; of them no time off the clock in the record: {zero_timed}",
             f"kickoffs for a touchback: {tb_total}; of them no time off the clock: {tb_zero}",
             f"tries: {try_total}; of them no time off the clock: {try_zero}",
             f"halves with a scrimmage down snapped at 0:00, by number of such downs: {hist(extended)}"]
    gr.log("half", lines, [])
    with open(os.path.join(gr.OUT, "half", "plays_per_half.tsv"), "w") as fh:
        fh.write("plays\thalves\n")
        for n in sorted(half_counts):
            fh.write(f"{n}\t{half_counts[n]}\n")
    # ---- overtime
    reg_ot = sum(v for (s, reg_), v in ot_seen.items() if reg_)
    post_ot = sum(v for (s, reg_), v in ot_seen.items() if not reg_)
    lines = [f"OVERTIME. seasons {seasons[0]} to {seasons[-1]}",
             f"regular season games that went to overtime: {reg_ot}; of them level at the end: {sum(ties.values())} ({hist(ties)})",
             f"regular season games with a second overtime period: {reg_past_one}",
             f"postseason games that went to overtime: {post_ot}; with a second overtime period: {len(double_ot)} {', '.join(double_ot)}",
             f"longest clock shown in a regular season overtime, by season: {hist(ot_len)}"]
    gr.log("overtime", lines, [])


# ------------------------------------------------------------------------------- mma
def mma(datadir):
    import datetime
    dates = {}
    for r in csv.DictReader(open(os.path.join(datadir, "ufc_event_details.csv"))):
        dates[r["EVENT"].strip()] = datetime.datetime.strptime(r["DATE"].strip(), "%B %d, %Y").date()
    rows = list(csv.DictReader(open(os.path.join(datadir, "ufc_fight_results.csv"))))
    reqs, meta = [], {}
    skipped = collections.Counter()
    for i, r in enumerate(rows):
        fmt = r["TIME FORMAT"].strip()
        ev = r["EVENT"].strip()
        if ev not in dates:
            skipped["event with no date"] += 1; continue
        try:
            rnd = int(r["ROUND"]); mm, ss = r["TIME"].strip().split(":"); secs = 60 * int(mm) + int(ss)
        except ValueError:
            skipped["no round or time in the record"] += 1; continue
        if fmt == "No Time Limit":
            periods = None
        else:
            m = re.search(r"\(([\d-]+)\)", fmt)
            if not m:
                skipped["unreadable time format"] += 1; continue
            periods = [int(x) for x in m.group(1).split("-")]
        meta[str(i)] = (r, dates[ev], periods, rnd, secs)
        if periods is not None:
            reqs.append(f"mma\t{i}\t{' '.join(map(str, periods))}\t{rnd}\t{secs}\n")
        if r["METHOD"].strip().startswith("Decision"):
            cards = re.findall(r"(\d+)\s*-\s*(\d+)\s*\.", r["DETAILS"])
            if len(cards) == 3:
                reqs.append(f"decision\td{i}\t{' '.join(a + '-' + b for a, b in cards)}\n")
    got = gr.lean(reqs)
    mism = []
    n_fmt = ok_fmt = n_dec = ok_dec = dec_full = 0
    cls = collections.Counter()
    by_year = collections.defaultdict(lambda: collections.Counter())
    longest = {}
    kinds = collections.Counter()
    no_limit = []
    bouts = []
    for i, (r, date, periods, rnd, secs) in meta.items():
        y = date.year
        method = r["METHOD"].strip()
        by_year[y]["bouts"] += 1
        by_year[y]["decision"] += int(method.startswith("Decision"))
        if periods is None:
            by_year[y]["no time limit"] += 1
            no_limit.append(secs); elapsed = secs
        else:
            n_fmt += 1
            kind = ("rounds of five minutes" if all(p == 5 for p in periods) and len(periods) in (3, 5) else "other limited format")
            by_year[y][kind] += 1
            a = got[i]
            if a == "past":
                cls["record runs past the time format, record"] += 1
                mism.append((r["URL"], "format", f"{r['TIME FORMAT']} round {rnd} time {r['TIME']}")); elapsed = None
            else:
                ok_fmt += 1; elapsed = int(a)
        if elapsed is not None:
            bouts.append((y, 0 if periods is None else 60 * sum(periods), elapsed, int(method.startswith("Decision"))))
            by_year[y]["seconds"] += elapsed
            by_year[y]["timed"] += 1
            if elapsed > longest.get(y, (0, ""))[0]:
                longest[y] = (elapsed, r["BOUT"].strip())
        if "d" + i in got:
            n_dec += 1
            kind = method.split(" - ")[1].lower() if " - " in method else "?"
            a = got["d" + i]
            kinds[a.split()[0]] += 1
            if a.split()[0] == kind or (a.split()[0] == "draw" and a.split()[1] == kind and r["OUTCOME"].strip() == "D/D"):
                ok_dec += 1
            else:
                cls["decision type differs from the three cards, record"] += 1
                mism.append((r["URL"], "decision", f"{method} cards {r['DETAILS']} model {a}"))
            if periods is not None and elapsed is not None:
                # the horns at which the cards may be read: the end of regulation and of each overtime
                reg = len(periods) - (r["TIME FORMAT"].count("OT") and (2 if "2OT" in r["TIME FORMAT"] else 1))
                horns = {60 * sum(periods[:j]) for j in range(reg, len(periods) + 1)}
                if elapsed in horns:
                    dec_full += 1
                else:
                    cls["decision before the last horn, a technical decision, rule"] += 1
                    mism.append((r["URL"], "early decision", f"{r['TIME FORMAT']} round {rnd} time {r['TIME']}"))
    years = sorted(by_year)
    lines = [f"MMA. {len(meta)} UFC bouts, {min(m[1] for m in meta.values())} to {max(m[1] for m in meta.values())}; left out {hist(skipped)}",
             f"bouts with a time format: {n_fmt}; end inside the format: {ok_fmt}",
             f"bouts with no time limit: {len(no_limit)}, the longest {max(no_limit)} seconds, median {sorted(no_limit)[len(no_limit) // 2]} seconds",
             f"decisions with three cards in the record: {n_dec}; decision type reproduced from the cards: {ok_dec} ({hist(kinds)})",
             f"decisions given at the last horn of regulation or of an overtime round: {dec_full} of {n_dec}",
             f"differences by class: {hist(cls)}",
             "by year: bouts, no time limit, other limited format, rounds of five minutes, share by decision, mean seconds, longest seconds"]
    for y in years:
        c = by_year[y]
        lines.append(f"  {y}  {c['bouts']:4d}  {c['no time limit']:3d}  {c['other limited format']:3d}  {c['rounds of five minutes']:4d}  "
                     f"{100 * c['decision'] / c['bouts']:5.1f}  {c['seconds'] / max(1, c['timed']):6.0f}  {longest.get(y, (0, ''))[0]:5d}")
    gr.log("mma", lines, mism)
    with open(os.path.join(gr.OUT, "mma", "bouts.tsv"), "w") as fh:
        fh.write("year\tscheduled_seconds\tseconds_fought\tdecision\n")
        for b in bouts:
            fh.write("\t".join(map(str, b)) + "\n")
    with open(os.path.join(gr.OUT, "mma", "years.tsv"), "w") as fh:
        fh.write("year\tbouts\tno_time_limit\tother_limited\tfive_minute_rounds\tdecisions\tmean_seconds\tlongest_seconds\n")
        for y in years:
            c = by_year[y]
            fh.write(f"{y}\t{c['bouts']}\t{c['no time limit']}\t{c['other limited format']}\t{c['rounds of five minutes']}\t{c['decision']}\t"
                     f"{c['seconds'] / max(1, c['timed']):.1f}\t{longest.get(y, (0, ''))[0]}\n")


# ------------------------------------------------------------------------------- formula 1
def f1(datadir):
    SCALES = [("s1950", 1955), ("s1960", 1960), ("s1961", 1975), ("s1991", 1995), ("s2003", 2005), ("s2010", 2015)]
    res = list(csv.DictReader(open(os.path.join(datadir, "f1db-races-race-results.csv"))))
    races = {r["id"]: r for r in csv.DictReader(open(os.path.join(datadir, "f1db-races.csv")))}
    years = sorted({int(r["year"]) for r in res})
    reqs = [f"f1points\t{y}|{p}\t{y}\t{p}\n" for y in set(years) | {v for _, v in SCALES} for p in range(1, 13)]
    lap_meta = {}
    for rid, r in races.items():
        y = int(r["year"])
        if y >= 2018 and r["courseLength"] and (r["scheduledLaps"] or r["laps"]):
            sched = int(r["scheduledLaps"] or r["laps"])
            target = 260000 if r["grandPrixId"] == "monaco" else 305000
            lap = round(float(r["courseLength"]) * 1000)
            lap_meta[rid] = (y, r["grandPrixId"], lap, sched, int(r["laps"] or 0))
            reqs.append(f"f1laps\tL{rid}\t{lap}\t{target}\n")
    got = gr.lean(reqs)
    pts = lambda y, p: int(got[f"{y}|{p}"])
    bonus = lambda y: y < 1960 or 2019 <= y <= 2024
    rows, shared = [], 0
    same_place = collections.Counter((r["raceId"], r["positionNumber"]) for r in res if r["positionNumber"])
    for r in res:
        if not r["positionNumber"]:
            continue
        r["points"] = r["points"] or "0"
        p = int(r["positionNumber"])
        if p > 12:
            continue
        if r["sharedCar"] == "true" or same_place[(r["raceId"], r["positionNumber"])] > 1:
            shared += 1; continue
        y = int(r["year"])
        base = float(r["points"]) - (1 if r["fastestLap"] == "true" and bonus(y) and (y < 1960 or p <= 10) else 0)
        rows.append((y, r["raceId"], p, base, float(r["points"]), r["fastestLap"] == "true"))
    matrix = []
    for y in years:
        mine = [x for x in rows if x[0] == y and x[2] <= 6]
        matrix.append((y, len(mine), [sum(1 for x in mine if x[3] == pts(rep, x[2])) for _, rep in SCALES]))
    total = ok = 0
    cls = collections.Counter(); mism = []
    odd_races = collections.defaultdict(set)
    for y, rid, p, base, raw, fl in rows:
        total += 1
        want = pts(y, p)
        if base == want:
            ok += 1; continue
        if want and abs(base * 2 - want) < 1e-9:
            c = "half points for a race stopped early, rule"
        elif want and base == 2 * want and y == 2014:
            c = "double points at the last race of 2014, rule"
        elif y < 1960 and fl:
            c = "fastest lap point shared between drivers, rule"
        elif y >= 2021 and base < want:
            c = "reduced scale for a shortened race, rule"
        else:
            c = "points that follow no scale for the place, not traced"
        cls[c] += 1; odd_races[c].add(rid)
        mism.append((rid, c, f"{y} place {p} points {raw} scale {want}"))
    lap_ok = 0; lap_bad = []
    for rid, (y, gp, lap, sched, run) in lap_meta.items():
        if int(got["L" + rid]) == sched:
            lap_ok += 1
        else:
            lap_bad.append(f"{y} {gp} lap {lap} m scheduled {sched} model {got['L' + rid]}")
            mism.append((rid, "lap count", lap_bad[-1]))
    over = [(int(r["year"]), r["raceId"], int(r["timeMillis"])) for r in res if r["positionNumber"] == "1" and r["timeMillis"] and int(r["timeMillis"]) > 7200000]
    recent = [x for x in over if x[0] >= 2018]
    lines = [f"FORMULA 1. {total} results in places 1 to 12 with a place and points, seasons {years[0]} to {years[-1]}; {shared} results of shared cars left out",
             f"points equal the scale in force, after the fastest lap point: {ok} of {total}",
             f"differences by class: {hist(cls)}",
             f"races behind each class: {hist({k: len(v) for k, v in odd_races.items()})}",
             f"lap count rule, seasons 2018 to {years[-1]}: {lap_ok} of {len(lap_meta)} races have the least number of laps that exceeds the target",
             f"races where it differs: {'; '.join(lap_bad) or 'none'}",
             f"winning times above two hours: {len(over)} in all seasons, {len(recent)} since 2018 (largest excess since 2018: {max([x[2] - 7200000 for x in recent] or [0]) / 1000:.0f} seconds)",
             "share of results in places 1 to 6 that each scale explains, by season (scales " + ", ".join(s for s, _ in SCALES) + ")"]
    for y, n, a in matrix:
        lines.append(f"  {y}  n {n:4d}  " + "  ".join(f"{100 * v / max(1, n):5.1f}" for v in a))
    gr.log("f1", lines, mism)
    with open(os.path.join(gr.OUT, "f1", "matrix.tsv"), "w") as fh:
        fh.write("season\tresults\t" + "\t".join(s for s, _ in SCALES) + "\n")
        for y, n, a in matrix:
            fh.write(f"{y}\t{n}\t" + "\t".join(str(v) for v in a) + "\n")


if __name__ == "__main__":
    gr.BIN, gr.OUT = sys.argv[1], sys.argv[2]
    {"football": football, "mma": mma, "f1": f1}[sys.argv[3]](sys.argv[4])
