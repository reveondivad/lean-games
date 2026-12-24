"""Archive checks that follow from rule logic.

Usage: logic_replay.py <games-replay binary> <results dir> <study> <data dir>
  cricket   Cricsheet ball-by-ball records: every dismissal against the methods that Laws 21.18
            and 22.9 allow on the umpire's call, and the number of dismissals on one delivery
  football  nflverse play-by-play: touchdowns from scrimmage that the record also marks as a
            first down, the two rulings of the literal reading of the rulebook
  eligibility  nflverse play-by-play: players who report as eligible, passes caught by players
            with ineligible numbers, and fouls for illegal touching, against the Lean ruling
"""
import collections, glob, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import games_replay as gr

RETIRED = ("retired hurt", "retired not out", "retired out")


def hist(c):
    return ", ".join(f"{k}: {v}" for k, v in sorted(c.items(), key=lambda kv: (-kv[1], str(kv[0]))))


def cricket(datadir):
    reqs, meta = [], {}
    matches = deliveries = 0
    per_ball = collections.Counter()
    calls = collections.Counter()
    for fmt in ("t20s_male_json", "odis_male_json"):
        for path in sorted(glob.glob(os.path.join(datadir, fmt, "*.json"))):
            m = json.load(open(path))
            matches += 1
            mid = fmt[:3] + "-" + os.path.basename(path)[:-5]
            for k, inn in enumerate(m.get("innings", [])):
                for ov in inn.get("overs", []):
                    for j, d in enumerate(ov["deliveries"]):
                        deliveries += 1
                        ex = d.get("extras", {})
                        call = "noball" if "noballs" in ex else "wide" if "wides" in ex else "fair"
                        calls[call] += 1
                        ws = [w.get("kind", "") for w in d.get("wickets", [])]
                        for n, kind in enumerate(ws):
                            rid = f"{mid}|{k}|{ov['over']}|{j}|{n}"
                            reqs.append(f"dismissal\t{rid}\t{call}\t{kind}\n")
                            meta[rid] = (call, kind)
    got = gr.lean(reqs)
    table = collections.Counter(); verdicts = collections.Counter(); mism = []
    on_ball = collections.defaultdict(list)
    for rid, (call, kind) in meta.items():
        a = got.get(rid, "missing")
        verdicts[a] += 1
        table[(call, kind, a)] += 1
        if a == "barred":
            mism.append((rid, "record", f"{kind} on a {call}"))
        if a != "other":
            on_ball[rid.rsplit("|", 1)[0]].append(kind)
    # Law 20.1.1.3: the ball is dead from the incident that causes a dismissal.
    for ball, kinds in on_ball.items():
        per_ball[len(kinds)] += 1
        if len(kinds) > 1:
            mism.append((ball, "record", "two dismissals on one delivery: " + " and ".join(kinds)))
    os.makedirs(os.path.join(gr.OUT, "logic", "cricket"), exist_ok=True)
    with open(os.path.join(gr.OUT, "logic", "cricket", "dismissals.tsv"), "w") as f:
        f.write("call\tkind\tlean\tcount\n")
        for (call, kind, a), n in sorted(table.items()):
            f.write(f"{call}\t{kind}\t{a}\t{n}\n")
    methods = verdicts["stands"] + verdicts["barred"]
    other = collections.Counter()
    for (call, kind, a), n in table.items():
        if a == "other":
            other[kind] += n
    on = lambda c: sum(n for (call, kind, a), n in table.items() if call == c and a != "other")
    lines = [
        "cricket, archive: Cricsheet men's T20 internationals and one-day internationals",
        f"matches read: {matches}, deliveries: {deliveries}",
        f"deliveries by call: {hist(calls)}",
        f"dismissals by one of the eight methods: {methods}",
        f"  allowed on the call by Laws 21.18 and 22.9: {verdicts['stands']}",
        f"  barred on the call: {verdicts['barred']}",
        f"  on a No ball: {on('noball')} ({hist({k: n for (c, k, a), n in table.items() if c == 'noball' and a != 'other'})})",
        f"  on a Wide: {on('wide')} ({hist({k: n for (c, k, a), n in table.items() if c == 'wide' and a != 'other'})})",
        f"entries that are not one of the eight methods: {verdicts['other']} ({hist(other)})",
        f"deliveries with a dismissal by one of the eight methods, by the number of dismissals: {hist(per_ball)}",
        "  Law 20.1.1.3 makes the ball dead at the first dismissal, so two on one delivery is a fault of the record",
    ]
    gr.log("logic/cricket", lines, mism)


def football(datadir):
    import pandas as pd
    cols = ["season", "season_type", "play_type", "touchdown", "td_team", "posteam", "first_down",
            "penalty", "yards_gained", "ydstogo", "yardline_100", "down"]
    tot = collections.Counter(); by_season = {}
    for path in sorted(glob.glob(os.path.join(datadir, "pbp_*.csv.gz"))):
        d = pd.read_csv(path, usecols=cols, low_memory=False)
        d = d[d.play_type.isin(["run", "pass"]) & (d.penalty != 1) & d.down.notna()]
        td = d[(d.touchdown == 1) & (d.td_team == d.posteam)]
        season = int(d.season.iloc[0])
        both = int((td.first_down == 1).sum())
        by_season[season] = (len(td), both)
        tot["touchdowns from scrimmage by the offense, no penalty"] += len(td)
        tot["  also marked as a first down"] += both
        # the literal clause for a new series: the gain reaches the line to gain
        tot["  with a gain at or beyond the line to gain"] += int((td.yards_gained >= td.ydstogo).sum())
        nt = d[(d.touchdown != 1) & (d.yards_gained >= d.ydstogo)]
        tot["other runs and passes that reach the line to gain"] += len(nt)
        tot["  marked as a first down"] += int((nt.first_down == 1).sum())
    lines = ["football, archive: nflverse play-by-play, seasons "
             f"{min(by_season)} to {max(by_season)}, runs and passes on a numbered down with no penalty"]
    lines += [f"{k}: {v}" for k, v in tot.items()]
    lines.append("touchdowns and those also marked first down, by season: " +
                 ", ".join(f"{s}: {a}/{b}" for s, (a, b) in sorted(by_season.items())))
    gr.log("logic/football", lines, [])


def eligibility(datadir):
    """Who may be first to touch a forward pass: reports, catches by ineligible numbers, fouls."""
    import pandas as pd, re
    FOUL = lambda name: re.compile(r"enalty on [A-Z]{2,3}-(\d+)-[^,]+, " + name + r"(?:, (\d+) yards?)?(, declined|, offsetting)?", re.I)
    ITP, IDP = FOUL("Illegal Touch Pass"), FOUL("Ineligible Downfield Pass")
    TIP = re.compile(r"tipped|deflect|defelect|batted", re.I)
    OUT = re.compile(r"out[- ]of[- ]bounds|stepped out|went out", re.I)
    CLOCK = re.compile(r"\(\d*:\d+\)")
    inel = lambda n: 50 <= n <= 79 or 90 <= n <= 99

    def reports(desc):
        """Numbers and names in the sentences that say a player is or reports as eligible."""
        nums, text = set(), ""
        for sent in re.split(r"\.\s+", CLOCK.sub("", desc)):
            low = sent.lower()
            if "eligible" in low and "ineligible" not in low:
                nums |= {int(n) for n in re.findall(r"(?<![\d.])#?(\d{1,2})(?![\d:])", sent)}
                text += " " + low
        return nums, text

    cols = ["game_id", "season", "desc", "complete_pass", "receiver_jersey_number", "receiver_player_name", "pass_touchdown"]
    reqs, meta = [], {}
    seasons = collections.defaultdict(collections.Counter)
    t = collections.Counter(); reported_numbers = collections.Counter(); down = collections.Counter()
    for path in sorted(glob.glob(os.path.join(datadir, "pbp_*.csv.gz"))):
        d = pd.read_csv(path, usecols=cols, low_memory=False)
        d = d[d.desc.notna()]
        for r in d.itertuples():
            y = int(r.season); desc = r.desc
            nums, text = reports(desc) if "ligible" in desc else (set(), "")
            if text:
                seasons[y]["plays with a report"] += 1
                for n in nums:
                    reported_numbers["ineligible number" if inel(n) else "eligible number"] += 1
            def reported(n, name=""):
                last = str(name).split(".")[-1].lower() if isinstance(name, str) else ""
                return n in nums or (last != "" and last in text) or (text != "" and not nums and "tackle eligible" in text)
            if "Ineligible" not in desc and re.search(r"as ineligible|as an ineligible", desc, re.I):
                seasons[y]["plays with a report as ineligible"] += 1
            fouls = ITP.findall(desc) if "Illegal Touch Pass" in desc else []
            fouled = [int(n) for n, _, _ in fouls]
            tipped = bool(TIP.search(desc))
            for n, yd, dec in fouls:
                n = int(n)
                rid = f"F|{r.game_id}|{r.Index}|{n}"
                # A foul on an eligible number is taken as the foul of the receiver who went out.
                went = not inel(n)
                reqs.append(f"touch\t{rid}\t{n}\t{int(reported(n))}\t0\t{int(went)}\t0\t{y}\n")
                rec = "declined or offset" if dec else (int(yd) if yd else "no yards given")
                meta[rid] = (y, "foul", n, reported(n), bool(OUT.search(desc)), rec, desc)
            if r.complete_pass == 1 and r.receiver_jersey_number == r.receiver_jersey_number:
                n = int(r.receiver_jersey_number)
                if inel(n) and n not in fouled:
                    rep = reported(n, r.receiver_player_name)
                    rid = f"S|{r.game_id}|{r.Index}|{n}"
                    reqs.append(f"touch\t{rid}\t{n}\t{int(rep)}\t{int(tipped)}\t0\t0\t{y}\n")
                    meta[rid] = (y, "stood", n, rep, tipped, None, desc)
                    if rep and r.pass_touchdown == 1:
                        t["touchdown catches by a player who reported"] += 1
            if "Ineligible Downfield Pass" in desc:
                for n, _, _ in IDP.findall(desc):
                    n = int(n)
                    key = ("eligible number" if not inel(n) else "ineligible number that reported as eligible" if reported(n)
                           else "ineligible number, no report")
                    down[key] += 1
    got = gr.lean(reqs)
    mism = []
    by_era = collections.defaultdict(collections.Counter)
    for rid, (y, kind, n, rep, flag, rec, desc) in meta.items():
        ruling, _, yd = got.get(rid, "missing 0").partition(" ")
        if kind == "stood":
            cls = ("stood, reported as eligible" if ruling == "legal" and rep else "stood, pass tipped first" if ruling == "legal"
                   else "stood, no report or tip in the record")
            if cls.endswith("in the record"):
                mism.append((rid, "record", cls + ": " + desc[:170].replace("\t", " ")))
        else:
            era = "to 2015" if y <= 2015 else "from 2016"
            who = "ineligible number" if inel(n) else "eligible number"
            t["fouls"] += 1
            t[f"fouls on an {who}"] += 1
            if flag and not inel(n):
                t["fouls on an eligible number where the record says out of bounds"] += 1
            if not isinstance(rec, int):
                cls = "foul, " + rec
            elif ruling != "legal" and int(yd) == rec:
                cls = "foul, yards as the model rules"
                by_era[(era, who)][f"{rec} yards"] += 1
            else:
                cls = "foul, other yards"
                by_era[(era, who)][f"{rec} yards, model {ruling} {yd}"] += 1
                mism.append((rid, "not traced", f"model {ruling} {yd} yards, record {rec}: " + desc[:170].replace("\t", " ")))
        t[cls] += 1; seasons[y][cls] += 1
    ys = sorted(seasons)
    stood = sum(v for k, v in t.items() if k.startswith("stood"))
    acc = t["foul, yards as the model rules"] + t["foul, other yards"]
    lines = [
        f"eligibility, archive: nflverse play-by-play, seasons {ys[0]} to {ys[-1]}",
        f"plays whose record says that a player is or reports as eligible: {sum(seasons[y]['plays with a report'] for y in ys)}",
        f"  numbers named in those sentences: {hist(reported_numbers)}",
        f"  by season: " + ", ".join(f"{y}: {seasons[y]['plays with a report']}" for y in ys),
        f"plays whose record says that a player reports as ineligible: {sum(seasons[y]['plays with a report as ineligible'] for y in ys)}",
        f"completed passes to a player with an ineligible number, no foul called: {stood}",
        f"  the model rules the catch legal, the player reported as eligible: {t['stood, reported as eligible']}",
        f"  the model rules the catch legal, the pass was tipped first: {t['stood, pass tipped first']}",
        f"  the model rules a foul, the record shows no report and no tip: {t['stood, no report or tip in the record']}",
        f"  touchdown catches by a player who reported: {t['touchdown catches by a player who reported']}",
        f"fouls for illegal touching of a forward pass: {t['fouls']} (on an ineligible number: {t['fouls on an ineligible number']}, on an eligible number: {t['fouls on an eligible number']})",
        f"  fouls on an eligible number where the record says the receiver had been out of bounds: {t['fouls on an eligible number where the record says out of bounds']}",
        f"  declined or offset: {t['foul, declined or offset']}, no yards given: {t['foul, no yards given']}",
        f"  enforced with yards: {acc}, of which the yards are those the model rules: {t['foul, yards as the model rules']}",
    ]
    for k in sorted(by_era):
        lines.append(f"    {k[0]}, {k[1]}: {hist(by_era[k])}")
    lines.append(f"fouls for an ineligible player downfield on a pass: {sum(down.values())} ({hist(down)})")
    os.makedirs(os.path.join(gr.OUT, "eligibility"), exist_ok=True)
    keys = ["plays with a report", "stood, reported as eligible", "stood, pass tipped first", "stood, no report or tip in the record",
            "foul, yards as the model rules", "foul, other yards", "foul, declined or offset"]
    with open(os.path.join(gr.OUT, "eligibility", "seasons.tsv"), "w") as f:
        f.write("season\t" + "\t".join(keys) + "\n")
        for y in ys:
            f.write(f"{y}\t" + "\t".join(str(seasons[y][k]) for k in keys) + "\n")
    with open(os.path.join(gr.OUT, "eligibility", "fouls.tsv"), "w") as f:
        f.write("era\tnumber\toutcome\tcount\n")
        for k in sorted(by_era):
            for o, c in sorted(by_era[k].items()):
                f.write(f"{k[0]}\t{k[1]}\t{o}\t{c}\n")
    gr.log("eligibility", lines, mism)


if __name__ == "__main__":
    gr.BIN, gr.OUT = sys.argv[1], sys.argv[2]
    os.makedirs(os.path.join(gr.OUT, "logic"), exist_ok=True)
    {"cricket": cricket, "football": football, "eligibility": eligibility}[sys.argv[3]](sys.argv[4])
