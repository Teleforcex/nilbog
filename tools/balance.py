#!/usr/bin/env python3
"""Three bots (good, average, clumsy) play whole games; this says what the numbers of the game do to them.

python3 tools/balance.py run [--games 3] [--jobs 3] [--set '{"tough": 1.7}'] [--out FILE]     plays, and then reports
python3 tools/balance.py report [FILE]                                                       reads what was played

One game takes about five minutes. Every night is written down at once, so a report can be read while they play.
Harm is counted in heroes: 1.0 is one whole bar, health or nerve, emptied. No AI: the bots are plain script (scripts/murphy.gd).
"""

import argparse
import json
import os
import subprocess
import sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILE = ROOT / "logs" / "balance.jsonl"
WHO = ("good", "average", "clumsy")
# What a healthy game looks like: nights lost on the way, by kind of player; share of the harm that traps do.
WANTED = {"good": (0, 2), "average": (1, 5), "clumsy": (3, 12)}
TRAPS_DO = 0.45


def play(who, seed, tuning, out):
    cmd = ["nice", "-n", "15", "godot", "--headless", "--path", str(ROOT), "--fixed-fps", "60", "-s", "tests/balance.gd", "--", who, str(seed)]
    if tuning:
        cmd.append(tuning)
    n = 0
    with subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as p:
        for line in p.stdout:
            if line.startswith("NIGHT "):
                n += 1
                with open(out, "a") as f:
                    f.write(line[6:])
            elif "SCRIPT ERROR" in line:
                p.kill()
                return f"{who} {seed}: {line.strip()}"
    return "" if n else f"{who} {seed}: no night played"


def run(args):
    out = Path(args.out)
    out.parent.mkdir(exist_ok=True)
    out.write_text("")
    jobs = min(args.jobs, max(1, (os.cpu_count() or 2) - 2))
    with ThreadPoolExecutor(jobs) as pool:
        bad = [b for b in pool.map(lambda g: play(*g, args.set, out), [(w, s) for s in range(1, args.games + 1) for w in WHO]) if b]
    for b in bad:
        print("FAIL", b)
    return report(out) or bool(bad)


def report(path):
    rows = [json.loads(line) for line in Path(path).read_text().splitlines()]
    if not rows:
        print("FAIL nothing was played")
        return 1
    traps = json.loads((ROOT / "data/traps.json").read_text())
    wrong = []

    print("LOSSES BY NIGHT (x = a night lost; the number is how much of the hoard of 6 was left, on average)")
    games = defaultdict(list)
    for r in rows:
        games[r["who"], r["seed"]].append(r)
    last = max(r["night"] for r in rows)
    print("           " + "".join(f"{n:>7}" for n in range(1, last + 1)) + "   lost a game")
    for who in WHO:
        mine = [g for (w, _), g in games.items() if w == who]
        if not mine:
            continue
        cells = []
        for n in range(1, last + 1):
            at = [r for g in mine for r in g if r["night"] == n]
            cells.append(f"{'x' * sum(not r['won'] for r in at)}{sum(r['hoard'] for r in at) / len(at):.1f}".rjust(7) if at else "      -")
        lost = sum(not r["won"] for g in mine for r in g) / len(mine)
        print(f"  {who:<8} " + "".join(cells) + f"   {lost:.1f} in {len(mine)}")
        low, high = WANTED[who]
        if not low <= lost <= high:
            wrong.append(f"{who}: loses {lost:.1f} nights a game, wanted {low} to {high}")

    print("\nWHO DOES THE WORK (share of all harm)")
    for who in WHO:
        harm = defaultdict(float)
        for r in rows:
            if r["who"] == who:
                for k, v in r["ledger"].items():
                    harm[k] += v[0]
        total = sum(harm.values())
        if not total:
            continue
        by_trap = sum(v for k, v in harm.items() if k in traps) / total
        rest = sorted(((v / total, k) for k, v in harm.items() if k not in traps), reverse=True)
        print(f"  {who:<8} traps {by_trap:4.0%}   " + "   ".join(f"{k or '?'} {v:.0%}" for v, k in rest if v >= 0.01))
        if by_trap < TRAPS_DO:
            wrong.append(f"{who}: traps do {by_trap:.0%} of the harm, wanted at least {TRAPS_DO:.0%}")

    print("\nTRAPS (for each one standing for one night)")
    stood, hits, harm, done = (defaultdict(float) for _ in range(4))
    for r in rows:
        for k, n in r["standing"].items():
            stood[k] += n
        for k, v in r["ledger"].items():
            if k in traps:
                harm[k] += v[0]
                hits[k] += v[1]
                done[k] += v[2]
    print(f"  {'':<14}{'price':>8}{'stood':>7}{'hits':>7}{'harm':>7}{'per 100':>9}")

    def worth(k):
        price = traps[k]["cost"] or 7 * traps[k].get("bones", 0)
        return 100 * harm[k] / stood[k] / price if stood[k] else -1

    for k in sorted(traps, key=worth, reverse=True):
        d = traps[k]
        price = f"{d['bones']} bones" if "bones" in d else str(d["cost"])
        if not stood[k]:
            print(f"  {k:<14}{price:>8}   nobody laid it")
            continue
        print(f"  {k:<14}{price:>8}{stood[k]:>7.0f}{hits[k] / stood[k]:>7.1f}{harm[k] / stood[k]:>7.2f}{worth(k):>9.2f}")
        if hits[k] / stood[k] < 0.5:
            wrong.append(f"{k}: catches {hits[k] / stood[k]:.1f} heroes a night")

    print("\nLEFT OVER IN THE MORNING (average)")
    things = ("scrap", "iron", "steel", "moonsilver", "bones", "mushrooms", "eggs")
    print("  night " + "".join(f"{t:>11}" for t in things) + "   level   pan  rocks")
    for n in range(1, last + 1):
        at = [r for r in rows if r["night"] == n and r["won"]]
        if at:
            mean = lambda f, at=at: sum(map(f, at)) / len(at)  # noqa: E731
            print(f"  {n:>5} " + "".join(f"{mean(lambda r, t=t: r['purse'].get(t, 0)):>11.0f}" for t in things) + f"{mean(lambda r: r['level']):>8.1f}{mean(lambda r: r['pan']):>6.1f}{mean(lambda r: r['rocks']):>7.1f}")

    print(f"\n{len(games)} games, {len(rows)} nights. " + ("All as wanted." if not wrong else "NOT AS WANTED:"))
    for w in wrong:
        print("  - " + w)
    return 0


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="what", required=True)
    r = sub.add_parser("run")
    r.add_argument("--games", type=int, default=3)
    r.add_argument("--jobs", type=int, default=3)
    r.add_argument("--set", default="")
    r.add_argument("--out", default=str(FILE))
    q = sub.add_parser("report")
    q.add_argument("file", nargs="?", default=str(FILE))
    a = p.parse_args()
    return run(a) if a.what == "run" else report(a.file)


if __name__ == "__main__":
    sys.exit(main())
