"""Replays for basketball, association football and cricket.

Usage: global_replay.py <games-replay binary> <results dir> <game> <data dir>
  basketball  ESPN play-by-play and schedules of the NBA, as hosted by sportsdataverse
  cricket     Cricsheet ball-by-ball records: a directory with t20s_male_json and odis_male_json
  soccer      StatsBomb open data: matches, lineups, and events of matches that went to kicks
"""
import collections, glob, json, os, re, sys, warnings
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import games_replay as gr

def hist(c):
    return ", ".join(f"{k}: {v}" for k, v in sorted(c.items()))

# --------------------------------------------------------------------------- basketball
def basketball(datadir):
    import pyreadr
    warnings.filterwarnings("ignore")
    reqs, meta = [], {}
    for path in sorted(glob.glob(os.path.join(datadir, "pbp_*.rds"))):
        year = re.search(r"(\d{4})", os.path.basename(path)).group(1)
        d = pyreadr.read_r(path)[None]
        s = pyreadr.read_r(os.path.join(datadir, f"sched_{year}.rds"))[None]
        final = {}
        for r in s.itertuples():
            try:
                if bool(r.status_type_completed):
                    final[int(r.game_id)] = (int(r.home_score), int(r.away_score), int(r.status_period), int(r.season_type))
            except (ValueError, TypeError):
                pass
        d = d.sort_values(["game_id", "game_play_number"])
        for gid, g in d.groupby("game_id"):
            gid = int(gid)
            if gid not in final:
                continue
            last = g.groupby("period_number")[["home_score", "away_score"]].max()
            prev, toks = (0, 0), []
            for p in sorted(last.index):
                h, a = int(last.loc[p, "home_score"]), int(last.loc[p, "away_score"])
                toks.append(f"{h - prev[0]}:{a - prev[1]}")
                prev = (h, a)
            sp = g[g.scoring_play == True]
            home_id = str(int(float(g.home_team_id.iloc[0])))
            tid = sp.team_id.map(lambda x: str(int(float(x))) if str(x) not in ("nan", "None", "") else "")
            hs = int(sp.score_value[tid == home_id].sum())
            vs = int(sp.score_value[tid != home_id].sum())
            key = f"{year}-{gid}"
            meta[key] = (final[gid], hs, vs)
            reqs.append(f"basketball\t{key}\t{' '.join(toks)}\t{' '.join(str(int(v)) for v in sp.score_value)}\n")
    got = gr.lean(reqs)
    t = collections.Counter(); ot = collections.Counter(); mism = []
    for key, (fin, hs, vs) in meta.items():
        h, a, periods, bad, status = got[key].split(" ", 4)
        h, a, periods, bad = int(h), int(a), int(periods), int(bad)
        t["games"] += 1
        ok_score = (h, a) == fin[:2]
        ok_plays = (hs, vs) == fin[:2]
        ok_periods = periods == fin[2] and status == "ok"
        t["final score from the period scores"] += ok_score
        t["final score from the values of the scoring plays"] += ok_plays
        t["periods played as the rule requires"] += ok_periods
        t["scoring plays with a value other than 1, 2 or 3"] += bad
        if status == "ok" and periods >= 4:
            ot[periods - 4] += 1
        if not (ok_score and ok_plays and ok_periods):
            mism.append((key, "score" if not ok_score else "plays" if not ok_plays else "periods",
                         f"model {h}-{a} in {periods} periods ({status}), plays {hs}-{vs}, record {fin[0]}-{fin[1]} in {fin[2]} periods, season type {fin[3]}"))
    lines = ["basketball, archive: ESPN play-by-play and schedules of the NBA, seasons 2021 to 2025",
             f"games {t['games']}",
             f"final score reproduced from the period scores: {t['final score from the period scores']}",
             f"final score reproduced from the values of the scoring plays: {t['final score from the values of the scoring plays']}",
             f"periods played as the rule requires and as the schedule records: {t['periods played as the rule requires']}",
             f"scoring plays with a value other than 1, 2 or 3: {t['scoring plays with a value other than 1, 2 or 3']}",
             f"overtime periods per game: {hist(ot)}",
             f"games level after four periods: {sum(v for k, v in ot.items() if k > 0)} of {sum(ot.values())}"]
    gr.log("basketball", lines, mism)

# --------------------------------------------------------------------------- cricket
NOT_OUT = ("retired hurt", "retired not out")

def cricket(datadir):
    reqs, meta = [], {}
    per_over = collections.Counter(); odd_overs = collections.Counter(); skipped = collections.Counter()
    for fmt in ("t20s_male_json", "odis_male_json"):
        for path in sorted(glob.glob(os.path.join(datadir, fmt, "*.json"))):
            m = json.load(open(path))
            info = m["info"]
            inns = [i for i in m.get("innings", []) if not i.get("super_over")]
            mid = fmt[:3] + "-" + os.path.basename(path)[:-5]
            overs = int(info.get("overs", 20 if fmt.startswith("t20") else 50))
            # A match shortened before the start records its limit with the target.
            lim = (inns[1].get("target") or {}).get("overs") if len(inns) > 1 else None
            if isinstance(lim, int) and "method" not in info.get("outcome", {}):
                overs = lim
            if len(inns) < 2 or "overs" not in inns[0] or "overs" not in inns[1]:
                skipped["fewer than two innings"] += 1
                continue
            totals = []
            for k, inn in enumerate(inns[:2]):
                toks, runs = [], 0
                n_overs = len(inn["overs"])
                for j, ov in enumerate(inn["overs"]):
                    legal = 0
                    for d in ov["deliveries"]:
                        ex = d.get("extras", {})
                        fair = "wides" not in ex and "noballs" not in ex
                        legal += fair
                        w = any(x.get("kind") not in NOT_OUT for x in d.get("wickets", []))
                        toks.append(("f" if fair else "x") + str(d["runs"]["total"]) + ("w" if w else ""))
                        runs += d["runs"]["total"]
                    per_over[len(ov["deliveries"])] += 1 if legal == 6 else 0
                    if legal != 6 and j < n_overs - 1:
                        odd_overs[legal] += 1
                pen = sum(inn.get("penalty_runs", {}).values())
                target = "-" if k == 0 else str(totals[0] + 1 - pen)   # penalty runs count toward the chase
                rec_target = inn.get("target", {}).get("runs")
                reqs.append(f"cricket\t{mid}|{k}\t{overs}\t{target}\t{' '.join(toks)}\n")
                totals.append(runs + pen)
                if k == 1:
                    pens = (sum(inns[0].get("penalty_runs", {}).values()), pen)
                    meta[mid] = (info, inns[0]["team"], inns[1]["team"], pens, rec_target, totals[0] + 1, fmt[:3], overs)
    got = gr.lean(reqs)
    res_reqs, state = [], {}
    for mid in meta:
        a = [int(x) for x in got[f"{mid}|0"].split()]
        b = [int(x) for x in got[f"{mid}|1"].split()]
        state[mid] = (a, b)
        pens = meta[mid][3]
        res_reqs.append(f"cricketresult\t{mid}\t{a[1] + pens[0]}\t{b[1] + pens[1]}\t{b[2]}\n")
    res = gr.lean(res_reqs)
    t = collections.Counter(); mism = []
    for mid, (info, first, second, pen, rec_target, model_target, fmt, overs) in meta.items():
        a, b = state[mid]
        o = info.get("outcome", {})
        t["matches"] += 1
        t[f"matches, {fmt}"] += 1
        rain = "method" in o
        if rec_target is not None and rec_target != model_target:
            t["second innings whose recorded target is not the first total plus one"] += 1
        if "winner" in o and "by" in o:
            side = "first" if o["winner"] == first else "second"
            kind = "runs" if "runs" in o["by"] else "wickets" if "wickets" in o["by"] else "other"
            rec = f"{side} {kind} {o['by'].get(kind, '')}"
        elif o.get("result") == "tie":
            rec = "tie"
        else:
            t["no result, or a result of another kind"] += 1
            continue
        if rain:
            t["decided under a rain rule or by award"] += 1
            t["  of those, the model gives the same result"] += res[mid] == rec
            continue
        t["matches with a result and no rain rule"] += 1
        if rec == "tie":
            t["ties"] += 1
        if res[mid] == rec:
            t["result and margin reproduced"] += 1
            t["innings that the model closes at the last ball"] += a[3] + b[3]
            t["innings in those matches"] += 2
            t["deliveries bowled after the model closed the innings, first innings"] += a[4]
            t["deliveries bowled after the model closed the innings, second innings"] += b[4]
            for x in (a, b):
                if not x[3]:
                    t[f"  innings that end while the model holds them open, with {x[2]} wickets down"] += 1
        else:
            mism.append((mid, "result", f"model {res[mid]} ({a[1]}/{a[2]} and {b[1]}/{b[2]}), record {rec}, penalty runs {pen}"))
    whole = sum(per_over.values())
    lines = ["cricket, archive: Cricsheet ball-by-ball records, men's T20 internationals and one-day internationals",
             *[f"{k}: {v}" for k, v in sorted(t.items(), key=lambda kv: kv[0].strip())],
             f"skipped: {dict(skipped)}",
             f"overs with six legal balls: {whole}; deliveries needed to bowl them: {hist(per_over)}",
             f"overs before the last of an innings with other than six legal balls, by legal balls: {hist(odd_overs)}"]
    gr.log("cricket", lines, mism)

# --------------------------------------------------------------------------- soccer
def soccer(datadir):
    matches = {}
    for f in glob.glob(os.path.join(datadir, "matches", "*.json")):
        try:
            for m in json.load(open(f)):
                matches[m["match_id"]] = m
        except Exception:
            pass
    # kicks from the penalty mark
    reqs, meta = [], {}
    for f in sorted(glob.glob(os.path.join(datadir, "events", "*.json"))):
        ev = json.load(open(f))
        shots = [e for e in ev if e.get("period") == 5 and e.get("type", {}).get("name") == "Shot"]
        if not shots:
            continue
        first = shots[0]["team"]["name"]
        toks = [("a" if e["team"]["name"] == first else "b") + ("1" if e["shot"]["outcome"]["name"] == "Goal" else "0") for e in shots]
        mid = os.path.basename(f)[:-5]
        meta[mid] = toks
        reqs.append(f"shootout\t{mid}\t{' '.join(toks)}\n")
    got = gr.lean(reqs)
    t = collections.Counter(); kicks = collections.Counter(); mism = []
    for mid, toks in meta.items():
        ka, kb, ga, gb, status = got[mid].split(" ", 4)
        t["shootouts"] += 1
        t["shootouts that stop exactly when the model decides them, in alternate order"] += status == "ok"
        kicks[len(toks)] += 1
        if status != "ok":
            mism.append((mid, "shootout", f"{status}: {' '.join(toks)}"))
    # league points under three and two points for a win
    seasons = collections.defaultdict(list)
    for m in matches.values():
        if (m.get("competition_stage") or {}).get("name") == "Regular Season" and m.get("home_score") is not None:
            seasons[(m["competition"]["competition_name"], m["season"]["season_name"])].append(m)
    preqs, tabs = [], []
    for key, ms in sorted(seasons.items()):
        teams = collections.Counter()
        for m in ms:
            teams[m["home_team"]["home_team_name"]] += 1; teams[m["away_team"]["away_team_name"]] += 1
        n = len(teams)
        if n < 10 or len(ms) != n * (n - 1) or len(set(teams.values())) != 1:
            continue                                   # keep full double round-robin seasons only
        tabs.append((key, ms))
        for m in ms:
            for w in (3, 2):
                preqs.append(f"points\t{m['match_id']}|{w}|h\t{w}\t{m['home_score']}\t{m['away_score']}\n")
                preqs.append(f"points\t{m['match_id']}|{w}|a\t{w}\t{m['away_score']}\t{m['home_score']}\n")
    pts = gr.lean(preqs) if preqs else {}
    league_lines = []
    os.makedirs(os.path.join(gr.OUT, "soccer"), exist_ok=True)
    with open(os.path.join(gr.OUT, "soccer", "ranks.tsv"), "w") as fh:
        fh.write("season\tteam\tplace_with_three_points\tplace_with_two_points\n")
    for key, ms in tabs:
        rank = {}
        for w in (3, 2):
            tab = collections.defaultdict(lambda: [0, 0, 0])
            for m in ms:
                h, a = m["home_team"]["home_team_name"], m["away_team"]["away_team_name"]
                tab[h][0] += int(pts[f"{m['match_id']}|{w}|h"]); tab[a][0] += int(pts[f"{m['match_id']}|{w}|a"])
                tab[h][1] += m["home_score"] - m["away_score"]; tab[a][1] += m["away_score"] - m["home_score"]
                tab[h][2] += m["home_score"]; tab[a][2] += m["away_score"]
            order = sorted(tab, key=lambda x: (-tab[x][0], -tab[x][1], -tab[x][2], x))
            rank[w] = {team: i + 1 for i, team in enumerate(order)}
        with open(os.path.join(gr.OUT, "soccer", "ranks.tsv"), "a") as fh:
            for team in sorted(rank[3], key=rank[3].get):
                fh.write(f"{key[0]} {key[1]}\t{team}\t{rank[3][team]}\t{rank[2][team]}\n")
        moved = sum(1 for team in rank[3] if rank[3][team] != rank[2][team])
        champ = [x for x, r in rank[3].items() if r == 1][0], [x for x, r in rank[2].items() if r == 1][0]
        n = len(rank[3])
        last3 = {x for x, r in rank[3].items() if r > n - 3}, {x for x, r in rank[2].items() if r > n - 3}
        league_lines.append(f"{key[0]} {key[1]}: {len(ms)} matches, {n} teams, places that change under two points for a win: {moved}, "
                            f"champion {'unchanged' if champ[0] == champ[1] else 'changes from ' + champ[0] + ' to ' + champ[1]}, "
                            f"bottom three {'unchanged' if last3[0] == last3[1] else 'change'}")
    # substitutions
    subs = collections.defaultdict(collections.Counter)
    for f in glob.glob(os.path.join(datadir, "lineups", "*.json")):
        mid = int(os.path.basename(f)[:-5])
        if mid not in matches:
            continue
        date = matches[mid].get("match_date", "")
        era = "from June 2020" if date >= "2020-06-01" else "before June 2020"
        try:
            for team in json.load(open(f)):
                n = sum(1 for p in team["lineup"] if any("Substitution" in (pos.get("start_reason") or "") for pos in p.get("positions", [])))
                subs[era][n] += 1
        except Exception:
            pass
    lines = ["soccer, archive: StatsBomb open data",
             f"matches in the index {len(matches)}",
             f"shootouts {t['shootouts']}, stopping exactly when the model decides them and in alternate order: {t['shootouts that stop exactly when the model decides them, in alternate order']}",
             f"kicks per shootout: {hist(kicks)}",
             "full league seasons, ranked by points, goal difference and goals scored:",
             *["  " + x for x in league_lines],
             *[f"substitutes used per team and match, {era}: {hist(c)} (team-matches {sum(c.values())}, with four or more: {sum(v for k, v in c.items() if k >= 4)})" for era, c in sorted(subs.items())]]
    gr.log("soccer", lines, mism)

if __name__ == "__main__":
    gr.BIN, gr.OUT = sys.argv[1], sys.argv[2]
    {"basketball": basketball, "cricket": cricket, "soccer": soccer}[sys.argv[3]](sys.argv[4])
