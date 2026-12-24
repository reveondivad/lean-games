#!/usr/bin/env python3
"""The play caller's card against the football record.

Usage: playbook_replay.py <games-replay binary> <results dir> <play-by-play dir> <charting dir>

A rule holds on every play. A line of a playbook claims what pays, and that holds on average.
So the tests here report a difference of means with an interval, where the rulebook studies
count mismatches. The facts of the card (menus, counters, answers, and the words that name a
play or a call in the record) come from the Lean model through the replay program. This script
joins them to the record.

  header    every snap of 2009 to 2026 against the six situations of the header
  menus     run share and expected points by situation, against the runs on each menu
  pairings  the five calls that name a charted coverage, against the routes of the play that
            each is drawn against, in two periods of the record
  lines     the IF lines and menu entries that the record can see
  fouls     interference and ineligible-downfield fouls on screens

Records: nflverse play-by-play (2009 to 2026), participation (2016 to 2025) and FTN charting
(2022 to 2026). Intervals are 95 percent, from 2,000 resamples of whole games.
"""
import collections, glob, os, sys
import numpy as np
import pandas as pd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import games_replay as gr

USE = ["game_id", "play_id", "season", "down", "ydstogo", "yardline_100", "play_type", "pass",
       "rush", "qb_kneel", "qb_spike", "sack", "air_yards", "run_location", "run_gap", "epa",
       "success", "penalty", "penalty_type", "penalty_team", "posteam", "receiver_player_id",
       "two_point_attempt", "first_down"]
MAIN = ["COVER_0", "COVER_1", "COVER_2", "COVER_3", "COVER_4", "COVER_6", "2_MAN"]
SITS = ["first10", "secondShort", "third12", "third36", "third7", "redZone"]
SIT_LABEL = {"first10": "1st & 10", "secondShort": "2nd & short", "third12": "3rd & 1-2",
             "third36": "3rd & 3-6", "third7": "3rd & 7+", "redZone": "red zone"}
PLAY = ["", "Inside Zone", "Wide Zone", "GT Counter", "Zone Read", "Bubble Screen",
        "RB Slip Screen", "Slant / Flat", "Mesh", "Smash", "Boot Flood", "Dagger",
        "Four Verticals"]
CALL = ["", "Mike Blitz", "Set the Edge", "Spill & Scrape", "Scrape Exchange", "Cloud Force",
        "Screen Alert", "Two-Read", "Cover 3 Buzz", "2-Man", "Boot Contain", "Cover 1 Robber",
        "Quarters"]


def situations_py(down, togo, togoal):
    """The header again, written here on its own, as a check on the Lean answers."""
    out = []
    if down == 1 and togo == 10: out.append("first10")
    if down == 2 and togo <= 3: out.append("secondShort")
    if down == 3 and togo <= 2: out.append("third12")
    if down == 3 and 3 <= togo <= 6: out.append("third36")
    if down == 3 and togo >= 7: out.append("third7")
    if togoal <= 20: out.append("redZone")
    return ",".join(out) if out else "none"


class Boot:
    """Resample whole games."""

    def __init__(self, games, B=2000, seed=20261224):
        self.codes, uniq = pd.factorize(games)
        self.G = len(uniq)
        rng = np.random.default_rng(seed)
        self.W = rng.multinomial(self.G, np.full(self.G, 1.0 / self.G), size=B).astype(np.float32)

    def _agg(self, v, m):
        s = np.bincount(self.codes[m], weights=v[m], minlength=self.G)
        n = np.bincount(self.codes[m], minlength=self.G).astype(float)
        return s, n

    def diff(self, v, a, b):
        """Mean of v on a, mean on b, the difference and its interval."""
        sa, na = self._agg(v, a)
        sb, nb = self._agg(v, b)
        with np.errstate(invalid="ignore", divide="ignore"):
            d = (self.W @ sa) / (self.W @ na) - (self.W @ sb) / (self.W @ nb)
        lo, hi = np.nanpercentile(d, [2.5, 97.5])
        ma, mb = sa.sum() / max(na.sum(), 1), sb.sum() / max(nb.sum(), 1)
        return dict(a=ma, b=mb, d=ma - mb, lo=lo, hi=hi, na=int(na.sum()), nb=int(nb.sum()))


    def did(self, v, a1, b1, a2, b2):
        """(a1 - b1) minus (a2 - b2), with its interval."""
        parts = [self._agg(v, m) for m in (a1, b1, a2, b2)]
        with np.errstate(invalid="ignore", divide="ignore"):
            m = [(self.W @ sx) / (self.W @ nx) for sx, nx in parts]
        pt = [sx.sum() / max(nx.sum(), 1) for sx, nx in parts]
        dd = (m[0] - m[1]) - (m[2] - m[3])
        lo, hi = np.nanpercentile(dd, [2.5, 97.5])
        return dict(d=(pt[0] - pt[1]) - (pt[2] - pt[3]), lo=lo, hi=hi)


def verdict(r, want_positive=True):
    lo, hi = (r["lo"], r["hi"]) if want_positive else (-r["hi"], -r["lo"])
    if lo > 0: return "with the card"
    if hi < 0: return "against the card"
    return "no clear difference"


def fmt(r, unit=""):
    return (f"{r['a']:+.3f} (n {r['na']}) against {r['b']:+.3f} (n {r['nb']}), "
            f"difference {r['d']:+.3f}{unit} [{r['lo']:+.3f}, {r['hi']:+.3f}]")


def main():
    gr.BIN, gr.OUT = sys.argv[1], sys.argv[2]
    pbp_dir, part_dir = sys.argv[3], sys.argv[4]
    out = os.path.join(gr.OUT, "playbook")
    os.makedirs(out, exist_ok=True)
    L = []          # summary lines
    mism = []

    # ---------------------------------------------------------------- the card, from Lean
    reqs = [f"card\tp{n}\tplay\t{n}\n" for n in range(1, 13)] + \
           [f"card\tc{n}\tcall\t{n}\n" for n in range(1, 13)]
    got = gr.lean(reqs)
    plays, calls = {}, {}
    with open(os.path.join(out, "card.tsv"), "w") as fh:
        fh.write("side\tnumber\tname\tif_line_goes_to\tmatched_number\texpected_next\trun\twords_2018_2022\twords_2023_2025\n")
        for n in range(1, 13):
            c, a, run, early, late = got[f"p{n}"].split(";")
            plays[n] = dict(counter=int(c), answer=int(a), run=run == "1",
                            early=[x for x in early.split("|") if x], late=[x for x in late.split("|") if x])
            fh.write(f"offense\t{n}\t{PLAY[n]}\t{c}\t{a}\t\t{run}\t{early}\t{late}\n")
        for n in range(1, 13):
            adj, beats, exp, cov = got[f"c{n}"].split(";")
            calls[n] = dict(adjust=int(adj), beats=int(beats), expected=int(exp), coverage=None if cov == "-" else cov)
            fh.write(f"defense\t{n}\t{CALL[n]}\t{adj}\t{beats}\t{exp}\t\t{cov}\t{cov}\n")

    # ---------------------------------------------------------------- the record
    frames = [pd.read_csv(p, usecols=USE, low_memory=False)
              for p in sorted(glob.glob(os.path.join(pbp_dir, "pbp_*.csv.gz")))]
    d = pd.concat(frames, ignore_index=True)
    del frames
    seasons = sorted(d.season.unique())
    part = pd.concat([pd.read_csv(p, low_memory=False) for p in sorted(glob.glob(os.path.join(part_dir, "part_*.csv.gz")))],
                     ignore_index=True).rename(columns={"nflverse_game_id": "game_id"})
    part = part.drop_duplicates(["game_id", "play_id"])
    ftn = pd.concat([pd.read_csv(p, low_memory=False, usecols=["nflverse_game_id", "nflverse_play_id", "is_screen_pass",
                     "is_play_action", "n_pass_rushers"]) for p in sorted(glob.glob(os.path.join(part_dir, "ftn_*.csv")))],
                    ignore_index=True).rename(columns={"nflverse_game_id": "game_id", "nflverse_play_id": "play_id"})
    ftn = ftn.drop_duplicates(["game_id", "play_id"])
    ftn["ftn"] = True
    d = d.merge(part, on=["game_id", "play_id"], how="left").merge(ftn, on=["game_id", "play_id"], how="left")
    pos = pd.read_csv(os.path.join(part_dir, "players.csv"), usecols=["gsis_id", "position"], low_memory=False)
    pos = pos.drop_duplicates("gsis_id").set_index("gsis_id").position
    d["rpos"] = d.receiver_player_id.map(pos)
    d["rpos"] = d.rpos.replace({"FB": "RB", "HB": "RB"})

    scrim = d[d.down.isin([1, 2, 3, 4]) & ((d["pass"] == 1) | (d["rush"] == 1)) & (d.qb_kneel == 0)
              & (d.qb_spike == 0) & d.epa.notna() & (d.two_point_attempt != 1) & d.yardline_100.notna()].copy()
    scrim["down"] = scrim.down.astype(int); scrim["ydstogo"] = scrim.ydstogo.astype(int)
    scrim["yardline_100"] = scrim.yardline_100.astype(int)
    L.append(f"playbook, archive: nflverse play-by-play, seasons {seasons[0]} to {seasons[-1]}; participation 2016 to 2025; FTN charting 2022 to 2026")
    L.append(f"snaps from scrimmage with a run or a dropback: {len(scrim)} in {scrim.game_id.nunique()} games")

    # ---------------------------------------------------------------- header
    tri = scrim[["down", "ydstogo", "yardline_100"]].drop_duplicates().reset_index(drop=True)
    reqs = [f"card\ts{i}\tsnap\t{r.down}\t{r.ydstogo}\t{r.yardline_100}\n" for i, r in tri.iterrows()]
    got = gr.lean(reqs)
    names, union, inter, runs = [], [], [], []
    for i, r in tri.iterrows():
        nm, un, it, rn = got[f"s{i}"].split(" ")
        names.append(nm); union.append(un); inter.append(it); runs.append(rn)
        mine = situations_py(r.down, r.ydstogo, r.yardline_100)
        if mine != nm:
            mism.append((f"{r.down}-{r.ydstogo}-{r.yardline_100}", "harness", f"lean {nm}, harness {mine}"))
    tri["sit"], tri["inter"] = names, inter
    scrim = scrim.merge(tri, on=["down", "ydstogo", "yardline_100"], how="left")
    nsit = scrim.sit.map(lambda s: 0 if s == "none" else s.count(",") + 1)
    n = len(scrim)
    L.append(f"header: distinct down, distance and field position cases sent to the Lean model: {len(tri)}; "
             f"cases where the harness's own reading of the header differs: {len(mism)}")
    L.append(f"  snaps that no situation covers (gap): {(nsit == 0).sum()} ({(nsit == 0).mean():.1%})")
    L.append(f"  snaps in one situation: {(nsit == 1).sum()} ({(nsit == 1).mean():.1%})")
    L.append(f"  snaps in two situations (conflict): {(nsit == 2).sum()} ({(nsit == 2).mean():.1%})")
    two = scrim[nsit == 2]
    pair = two.groupby(["sit", "inter"]).size().sort_values(ascending=False)
    with open(os.path.join(out, "header.tsv"), "w") as fh:
        fh.write("situations\tsnaps\tshare\tplays_both_menus_name\n")
        for s, k in scrim.sit.value_counts().items():
            it = tri[tri.sit == s].inter.iloc[0]
            fh.write(f"{s}\t{k}\t{k / n:.4f}\t{it}\n")
    for (s, it), k in pair.items():
        L.append(f"    {s}: {k} snaps, plays that both menus name: {it}")
    gap = scrim[nsit == 0]
    gd = gap.groupby("down").size()
    L.append("  gap snaps by down: " + ", ".join(f"{int(k)}: {v}" for k, v in gd.items()))

    boot = Boot(scrim.game_id.values)
    epa = scrim.epa.values.astype(float)
    succ = scrim.success.fillna(0).values.astype(float)
    isrun = (scrim["rush"] == 1).values
    ispass = (scrim["pass"] == 1).values & ~isrun
    season = scrim.season.values

    # ---------------------------------------------------------------- menus
    rep = {"first10": (1, 10, 75), "secondShort": (2, 2, 50), "third12": (3, 1, 50), "third36": (3, 4, 50),
           "third7": (3, 9, 50), "redZone": (2, 8, 15)}
    got = gr.lean([f"card\tm{s}\tsnap\t{a}\t{b}\t{c}\n" for s, (a, b, c) in rep.items()])
    L.append("menus: runs on the menu, the league's run share, and expected points added per play (run against dropback)")
    rows = []
    for s in SITS:
        nm, un, it, rn = got[f"m{s}"].split(" ")
        if nm != s:
            mism.append((s, "harness", f"lean names {nm} for a snap that the harness reads as {s}"))
            continue
        k = int(rn.split("/")[0])
        m = scrim.sit.str.split(",").map(lambda xs: s in xs).values
        r = boot.diff(epa, m & isrun, m & ispass)
        rs = boot.diff(succ, m & isrun, m & ispass)
        share = isrun[m].mean()
        lean = "run" if k >= 2 else "pass"
        pays = "run" if r["lo"] > 0 else "pass" if r["hi"] < 0 else "neither"
        v = "with the card" if pays == lean else "no clear difference" if pays == "neither" else "against the card"
        rows.append((s, un, k, m.sum(), share, r, rs, lean, pays, v))
        L.append(f"  {SIT_LABEL[s]}: menu {un}, runs on the menu {k} of 3; snaps {m.sum()}; league run share {share:.1%}; "
                 f"EPA run {fmt(r)}; success rate run {rs['a']:.1%} against dropback {rs['b']:.1%} "
                 f"[difference {rs['d']:+.3f}, {rs['lo']:+.3f} to {rs['hi']:+.3f}]; the menu leans {lean}, the record pays {pays}: {v}")
    with open(os.path.join(out, "menus.tsv"), "w") as fh:
        fh.write("situation\tmenu\truns_on_menu\tsnaps\tleague_run_share\tepa_run\tn_run\tepa_dropback\tn_dropback\tdiff\tlo\thi\tsuccess_run\tsuccess_dropback\tsuccess_diff\tsuccess_lo\tsuccess_hi\tmenu_leans\trecord_pays\tverdict\n")
        for s, un, k, ms, share, r, rs, lean, pays, v in rows:
            fh.write(f"{s}\t{un}\t{k}\t{ms}\t{share:.4f}\t{r['a']:.4f}\t{r['na']}\t{r['b']:.4f}\t{r['nb']}\t{r['d']:.4f}\t{r['lo']:.4f}\t{r['hi']:.4f}\t"
                     f"{rs['a']:.4f}\t{rs['b']:.4f}\t{rs['d']:.4f}\t{rs['lo']:.4f}\t{rs['hi']:.4f}\t{lean}\t{pays}\t{v}\n")

    # ---------------------------------------------------------------- pairings
    thrown = ((scrim.play_type == "pass") & (scrim.sack != 1) & scrim.route.notna()).values
    cov = scrim.defense_coverage_type.fillna("").values
    route = scrim.route.fillna("").values
    rpos = scrim.rpos.fillna("").values
    ERAS = {"2018 to 2022": ((season >= 2018) & (season <= 2022), "early"),
            "2023 to 2025": ((season >= 2023) & (season <= 2025), "late")}
    incov = np.isin(cov, MAIN)

    def concept(nplay, key):
        m = np.isin(route, plays[nplay][key])
        if nplay == 5: m &= rpos == "WR"
        if nplay == 6: m &= rpos == "RB"
        return m

    L.append("pairings: the route of the play that a call is drawn against, under the coverage the call names and under the other six charted coverages")
    prow, heat = [], []
    for nc in range(1, 13):
        C = calls[nc]["coverage"]
        if C is None: continue
        npl = calls[nc]["beats"]
        for era, (em, key) in ERAS.items():
            base = thrown & incov & em
            cm = concept(npl, key)
            a, b = base & (cov == C), base & (cov != C)
            sh = boot.diff(cm.astype(float), a, b)
            ep = boot.diff(epa, a & cm, b & cm)
            v = verdict(ep, want_positive=False)
            prow.append((nc, npl, C, era, sh, ep, v))
            for c2 in MAIN:
                mm = base & cm & (cov == c2)
                heat.append((nc, npl, era, c2, int(mm.sum()), float(epa[mm].mean()) if mm.sum() else float("nan"),
                             float(cm[base & (cov == c2)].mean()) if (base & (cov == c2)).sum() else float("nan")))
            L.append(f"  {CALL[nc]} ({C}) against {PLAY[npl]} ({', '.join(plays[npl][key])}), {era}: "
                     f"share of throws {sh['a']:.1%} under the call's coverage against {sh['b']:.1%} under the others "
                     f"[difference {sh['d']:+.3f}, {sh['lo']:+.3f} to {sh['hi']:+.3f}]; EPA per throw {fmt(ep)}: {v}")
    with open(os.path.join(out, "pairings.tsv"), "w") as fh:
        fh.write("call\tplay\tcoverage\tseasons\tshare_under_call\tshare_under_others\tshare_diff\tshare_lo\tshare_hi\tepa_under_call\tn_call\tepa_under_others\tn_others\tepa_diff\tepa_lo\tepa_hi\tverdict\n")
        for nc, npl, C, era, sh, ep, v in prow:
            fh.write(f"{nc}\t{npl}\t{C}\t{era}\t{sh['a']:.4f}\t{sh['b']:.4f}\t{sh['d']:.4f}\t{sh['lo']:.4f}\t{sh['hi']:.4f}\t"
                     f"{ep['a']:.4f}\t{ep['na']}\t{ep['b']:.4f}\t{ep['nb']}\t{ep['d']:.4f}\t{ep['lo']:.4f}\t{ep['hi']:.4f}\t{v}\n")
    with open(os.path.join(out, "coverage_by_route.tsv"), "w") as fh:
        fh.write("call\tplay\tseasons\tcoverage\tthrows\tepa_per_throw\tshare_of_throws\n")
        for row in heat:
            fh.write("\t".join(str(x) if not isinstance(x, float) else f"{x:.4f}" for x in row) + "\n")

    # ---------------------------------------------------------------- lines
    rush_n = scrim.number_of_pass_rushers.fillna(0).values
    box = scrim.defenders_in_box.fillna(0).values
    both = (season >= 2018) & (season <= 2025)

    def conc_any(nplay):
        return (concept(nplay, "early") & ERAS["2018 to 2022"][0]) | (concept(nplay, "late") & ERAS["2023 to 2025"][0])

    slip, bub, dig, go, quick = conc_any(6), conc_any(5), conc_any(11), conc_any(12), conc_any(7)
    sit = scrim.sit.str.split(",")
    in2s = sit.map(lambda xs: "secondShort" in xs).values
    in37 = sit.map(lambda xs: "third7" in xs).values
    in36 = sit.map(lambda xs: "third36" in xs).values
    in1 = (scrim.sit == "first10").values
    inside = isrun & ((scrim.run_location == "middle") | (scrim.run_gap == "guard")).values
    pa = (scrim.is_play_action == True).values
    hasftn = (scrim.ftn == True).values
    few, many = (rush_n >= 1) & (rush_n <= 4), rush_n >= 5
    c4, cother = cov == "COVER_4", incov & (cov != "COVER_4")
    drop18 = ispass & both
    tests = [
        ("06", "RB Slip Screen, 'Invite the rush'", "screens to a back against five or more rushers", "screens to a back against four or fewer",
         thrown & slip & many, thrown & slip & few, "2018 to 2025", None),
        ("06", "RB Slip Screen, IF rushers hang back, go to Dagger", "the dig against four or fewer rushers", "screens to a back against four or fewer",
         thrown & dig & few, thrown & slip & few, "2018 to 2025", (thrown & dig & many, thrown & slip & many, "against five or more rushers")),
        ("12", "Four Verticals, IF defense drops four deep, go to Slant / Flat", "slant and flat routes against Cover 4", "go routes against Cover 4",
         thrown & quick & c4, thrown & go & c4, "2018 to 2025", (thrown & quick & cother, thrown & go & cother, "against the other six coverages")),
        ("09", "Smash, IF both safeties stay deep, go to Inside Zone; 2-Man, IF they run at the light box", "inside runs on first and ten against six or fewer in the box", "inside runs on first and ten against seven or more",
         inside & in1 & (box >= 1) & (box <= 6), inside & in1 & (box >= 7), "2016 to 2025", None),
        ("menu", "2nd & short lists Boot Flood", "play action dropbacks on second and short", "other dropbacks on second and short",
         ispass & in2s & hasftn & pa, ispass & in2s & hasftn & ~pa, "2022 to 2026", None),
        ("menu", "2nd & short lists Four Verticals", "go routes on second and short", "other dropbacks on second and short",
         thrown & both & in2s & go, drop18 & in2s & ~go, "2018 to 2025", None),
        ("menu", "3rd & 7+ lists RB Slip Screen", "screens to a back on third and seven or more", "other dropbacks on third and seven or more",
         thrown & both & in37 & slip, drop18 & in37 & ~slip, "2018 to 2025", None),
        ("menu", "3rd & 3-6 lists Bubble Screen", "screens to a wide receiver on third and three to six", "other dropbacks on third and three to six",
         thrown & both & in36 & bub, drop18 & in36 & ~bub, "2018 to 2025", None),
    ]
    L.append("lines: IF lines and menu entries that the record can see, EPA per play")
    with open(os.path.join(out, "lines.tsv"), "w") as fh:
        fh.write("number\tline\tgroup_a\tgroup_b\tseasons\tepa_a\tn_a\tepa_b\tn_b\tdiff\tlo\thi\tverdict\twithout_the_cue\tcue_effect\tcue_lo\tcue_hi\n")
        for num, line, ga, gb, a, b, era, contrast in tests:
            r = boot.diff(epa, a, b)
            v = verdict(r)
            L.append(f"  {num} {line}, {era}: {ga} {r['a']:+.3f} (n {r['na']}), {gb} {r['b']:+.3f} (n {r['nb']}), "
                     f"difference {r['d']:+.3f} [{r['lo']:+.3f}, {r['hi']:+.3f}]: {v}")
            extra = "\t\t\t"
            if contrast:
                a2, b2, label = contrast
                r2 = boot.diff(epa, a2, b2)
                dd = boot.did(epa, a, b, a2, b2)
                L.append(f"      the same difference {label}: {r2['d']:+.3f} [{r2['lo']:+.3f}, {r2['hi']:+.3f}]; "
                         f"what the cue adds: {dd['d']:+.3f} [{dd['lo']:+.3f}, {dd['hi']:+.3f}]")
                extra = f"{r2['d']:.4f}\t{dd['d']:.4f}\t{dd['lo']:.4f}\t{dd['hi']:.4f}"
            fh.write(f"{num}\t{line}\t{ga}\t{gb}\t{era}\t{r['a']:.4f}\t{r['na']}\t{r['b']:.4f}\t{r['nb']}\t{r['d']:.4f}\t{r['lo']:.4f}\t{r['hi']:.4f}\t{v}\t{extra}\n")
    fd = scrim.first_down.fillna(0).values.astype(float)
    conv = boot.diff(fd, thrown & both & in37 & slip, drop18 & in37 & ~slip)
    L.append(f"  first downs on third and seven or more: screens to a back {conv['a']:.1%} (n {conv['na']}), other dropbacks {conv['b']:.1%} (n {conv['nb']})")

    # ---------------------------------------------------------------- fouls on screens
    f = d[(d.ftn == True) & (d.n_pass_rushers.fillna(0) > 0) & d.down.isin([1, 2, 3, 4])].copy()
    own = f.penalty_team == f.posteam
    f["opi"] = (f.penalty_type == "Offensive Pass Interference") & own
    f["idp"] = (f.penalty_type == "Ineligible Downfield Pass") & own
    f["scr"] = f.is_screen_pass == True
    L.append(f"fouls: pass plays with a charted rush, FTN 2022 to 2026, nullified plays included: {len(f)}; screens among them: {int(f.scr.sum())}")
    with open(os.path.join(out, "fouls.tsv"), "w") as fh:
        fh.write("foul\ton_screens\tscreens\tper_1000_screens\ton_other_passes\tother_passes\tper_1000_other\tratio\n")
        for key, label in (("opi", "offensive pass interference"), ("idp", "ineligible player downfield")):
            a, na = int(f[f.scr][key].sum()), int(f.scr.sum())
            b, nb = int(f[~f.scr][key].sum()), int((~f.scr).sum())
            ra, rb = 1000 * a / na, 1000 * b / nb
            L.append(f"  {label}: {a} on {na} screens ({ra:.1f} per 1,000), {b} on {nb} other pass plays ({rb:.1f} per 1,000), ratio {ra / rb:.1f}")
            fh.write(f"{label}\t{a}\t{na}\t{ra:.2f}\t{b}\t{nb}\t{rb:.2f}\t{ra / rb:.2f}\n")
        a, b = int((f.opi | f.idp)[f.scr].sum()), int((f.opi | f.idp)[~f.scr].sum())
        na, nb = int(f.scr.sum()), int((~f.scr).sum())
        L.append(f"  either foul: {a} on {na} screens ({1000 * a / na:.1f} per 1,000, one screen in {na / a:.0f}), {b} on {nb} other pass plays "
                 f"({1000 * b / nb:.1f} per 1,000, one in {nb / b:.0f}), ratio {(a / na) / (b / nb):.1f}")
        fh.write(f"either\t{a}\t{na}\t{1000 * a / na:.2f}\t{b}\t{nb}\t{1000 * b / nb:.2f}\t{(a / na) / (b / nb):.2f}\n")

    # ---------------------------------------------------------------- how common is the card's set
    pp = part[part.offense_personnel.notna() & part.defense_personnel.notna()]

    def count(text, keys):
        tot = 0
        for item in str(text).split(","):
            item = item.strip().split(" ")
            if len(item) == 2 and item[1] in keys and item[0].isdigit(): tot += int(item[0])
        return tot

    off = pp.offense_personnel.drop_duplicates()
    offmap = {t: (count(t, {"RB", "FB", "HB"}), count(t, {"TE"}), count(t, {"WR"})) for t in off}
    dfn = pp.defense_personnel.drop_duplicates()
    dbmap = {t: count(t, {"DB", "CB", "FS", "SS", "S"}) for t in dfn}
    four = pp.offense_personnel.map(lambda t: offmap[t] == (1, 0, 4))
    eleven = pp.offense_personnel.map(lambda t: offmap[t] == (1, 1, 3))
    five = pp.defense_personnel.map(lambda t: dbmap[t] == 5)
    L.append(f"context: charted snaps with personnel, 2016 to 2025: {len(pp)}; one back and four wide receivers, as on the card: {four.mean():.1%}; "
             f"one back, one tight end and three wide receivers: {eleven.mean():.1%}; five defensive backs, as on the card: {five.mean():.1%}")
    L.append("intervals are 95 percent from 2,000 resamples of whole games; no correction for the number of tests")
    gr.log("playbook", L, mism, header="case\tclass\tdetail")


if __name__ == "__main__":
    main()
