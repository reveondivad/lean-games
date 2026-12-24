#!/usr/bin/env python3
"""Replay chess positions and games through the Lean model and compare with python-chess.

Three sets are replayed.
  perft    six standard test positions, counted to a fixed depth
  archive  games people and engines actually played (PGN files given on the command line)
  random   seeded games of random legal moves, played until python-chess reports
           checkmate, stalemate, the 75-move draw or the fivefold repetition draw

For every position of every game the script compares the set of legal moves, the position
after the move with its move counter, and at the end the ruling. For archive games that
python-chess and the model both call checkmate or stalemate, it also checks the result the
archive recorded.

Usage: chess_replay.py <chess-replay binary> <output dir> [--random N] [--limit N] file.pgn ...
"""
import io
import random
import subprocess
import sys
import time

import chess
import chess.pgn

MASK = (1 << 64) - 1
FNV_INIT = 14695981039346656037
FNV_PRIME = 1099511628211
START = chess.STARTING_FEN

# Published counts (chessprogramming.org, "Perft Results"). The script also recounts each
# one with python-chess, so a wrong entry here would show up as a three-way disagreement.
PERFT = [
    ("start", START, 5, 4865609),
    ("kiwipete", "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 4, 4085603),
    ("position3", "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", 5, 674624),
    ("position4", "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", 4, 422333),
    ("position5", "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", 4, 2103487),
    ("position6", "r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10", 4, 3894594),
]

_cache = {}


def fnv(h, s):
    for ch in s.encode():
        h = ((h ^ ch) * FNV_PRIME) & MASK
    return h


def move_hash(u):
    v = _cache.get(u)
    if v is None:
        v = _cache[u] = fnv(FNV_INIT, u)
    return v


def set_hash(legal):
    return sum(move_hash(m.uci()) for m in legal) & MASK


def key(board):
    return " ".join(board.fen().split()[:4])


def status(board):
    if board.is_checkmate():
        return "checkmate"
    if board.is_stalemate():
        return "stalemate"
    if board.is_seventyfive_moves():
        return "seventyfive"
    if board.is_fivefold_repetition():
        return "fivefold"
    return "open"


def py_perft(board, d):
    if d == 1:
        return board.legal_moves.count()
    n = 0
    for m in board.legal_moves:
        board.push(m)
        n += py_perft(board, d - 1)
        board.pop()
    return n


def expected(fen, moves):
    """What python-chess says about a game. Returns the fields the Lean runner prints."""
    board = chess.Board(fen)
    total, hm, hf = 0, FNV_INIT, FNV_INIT
    for u in moves:
        legal = list(board.legal_moves)
        total += len(legal)
        hm = (hm * FNV_PRIME + set_hash(legal)) & MASK
        board.push(chess.Move.from_uci(u))
        hf = fnv(hf, key(board) + " " + str(board.halfmove_clock))
    legal = list(board.legal_moves)
    total += len(legal)
    hm = (hm * FNV_PRIME + set_hash(legal)) & MASK
    return ["ok", str(len(moves)), str(total), str(hm), str(hf),
            key(board) + " " + str(board.halfmove_clock), status(board), "0"]


def archive_games(path, limit):
    n = 0
    with open(path, encoding="utf-8", errors="replace") as fh:
        while n < limit:
            game = chess.pgn.read_game(fh)
            if game is None:
                break
            if game.headers.get("Variant", "Standard") not in ("Standard", "standard"):
                continue
            if game.errors:
                continue
            moves = [m.uci() for m in game.mainline_moves()]
            if not moves:
                continue
            fen = game.headers.get("FEN", START)
            n += 1
            yield fen, moves, game.headers.get("Result", "*")


def random_games(count, seed):
    rng = random.Random(seed)
    for _ in range(count):
        board = chess.Board()
        moves = []
        while status(board) == "open" and len(moves) < 1200:
            m = rng.choice(list(board.legal_moves))
            board.push(m)
            moves.append(m.uci())
        yield START, moves, "*"


def main():
    args = sys.argv[1:]
    binary, outdir = args[0], args[1]
    rest = args[2:]
    n_random, limit, files = 0, 10 ** 9, []
    while rest:
        a = rest.pop(0)
        if a == "--random":
            n_random = int(rest.pop(0))
        elif a == "--limit":
            limit = int(rest.pop(0))
        else:
            files.append(a)

    t0 = time.time()
    # Two copies of the Lean runner share the work. Requests alternate between them.
    out_paths = [f"{outdir}/lean_output_{i}.tsv" for i in range(2)]
    procs = [subprocess.Popen([binary], stdin=subprocess.PIPE, stdout=open(p, "w"), text=True)
             for p in out_paths]
    sent = [0]

    def send(line):
        w = procs[sent[0] % 2].stdin
        w.write(line)
        w.flush()
        sent[0] += 1

    want = {}
    meta = {}

    for name, fen, depth, published in PERFT:
        send(f"P\tperft:{name}\t{fen}\t{depth}\n")
        want[f"perft:{name}"] = [str(py_perft(chess.Board(fen), depth))]
        meta[f"perft:{name}"] = ("perft", str(published), depth)

    sets = [(f.split("/")[-1], archive_games(f, limit)) for f in files]
    if n_random:
        sets.append(("random", random_games(n_random, 2026)))
    for label, games in sets:
        for k, (fen, moves, res) in enumerate(games):
            gid = f"{label}:{k}"
            send(f"G\t{gid}\t{fen}\t{' '.join(moves)}\n")
            want[gid] = expected(fen, moves)
            meta[gid] = (label, res, len(moves))
    for pr in procs:
        pr.stdin.close()
    for pr in procs:
        pr.wait()

    got = {}
    for path in out_paths:
        for line in open(path):
            parts = line.rstrip("\n").split("\t")
            got[parts[0]] = parts[1:]

    fields = ["verdict", "plies", "legal moves", "legal move sets", "positions", "final position",
              "ruling", "mirror"]
    per_set = {}
    mism = []
    for gid, w in want.items():
        label, res, n = meta[gid]
        g = got.get(gid)
        d = per_set.setdefault(label, {"games": 0, "exact": 0, "positions": 0, "legal": 0,
                                       "rulings": {}, "archive_checked": 0, "archive_agree": 0,
                                       "mirror_bad": 0})
        d["games"] += 1
        if label == "perft":
            ok = g == w and w[0] == res
            d["exact"] += ok
            d["legal"] += int(w[0])
            if not ok:
                mism.append((gid, "perft", f"lean={g} python={w} published={res}"))
            continue
        d["positions"] += n + 1
        d["legal"] += int(w[2])
        d["rulings"][w[6]] = d["rulings"].get(w[6], 0) + 1
        if g == w:
            d["exact"] += 1
        else:
            first = next((fields[i] for i in range(len(w)) if g is None or i >= len(g) or g[i] != w[i]),
                         "missing")
            mism.append((gid, first, f"lean={g} python={w}"))
        if g is not None and len(g) == len(w):
            d["mirror_bad"] += int(g[7])
        # The archive's own record of the result, where the board decides it.
        if label != "random" and w[6] in ("checkmate", "stalemate"):
            d["archive_checked"] += 1
            black_to_move = w[5].split()[1] == "b"
            should = "1/2-1/2" if w[6] == "stalemate" else ("1-0" if black_to_move else "0-1")
            if res == should:
                d["archive_agree"] += 1
            else:
                mism.append((gid, "archive result", f"recorded={res} board says {should}"))

    with open(f"{outdir}/summary.txt", "w") as fh:
        for label, d in per_set.items():
            if label == "perft":
                fh.write(f"perft: {d['exact']}/{d['games']} positions agree three ways "
                         f"(Lean, python-chess, published), {d['legal']} move sequences counted\n")
                continue
            fh.write(f"{label}: {d['exact']}/{d['games']} games identical, "
                     f"{d['positions']} positions, {d['legal']} legal moves compared, "
                     f"mirror test failures {d['mirror_bad']}\n")
            fh.write("  rulings at the last position: " +
                     ", ".join(f"{k} {v}" for k, v in sorted(d["rulings"].items())) + "\n")
            if label != "random":
                fh.write(f"  archive result where the board decides: "
                         f"{d['archive_agree']}/{d['archive_checked']}\n")
        fh.write(f"mismatches: {len(mism)}\n")
        fh.write(f"seconds: {time.time() - t0:.0f}\n")
    with open(f"{outdir}/mismatches.tsv", "w") as fh:
        fh.write("id\tfirst difference\tdetail\n")
        for row in mism:
            fh.write("\t".join(row) + "\n")
    print(open(f"{outdir}/summary.txt").read(), end="")


if __name__ == "__main__":
    main()
