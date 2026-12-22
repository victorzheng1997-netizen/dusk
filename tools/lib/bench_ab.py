"""tools/bench_ab.sh: is this version faster than an older one?"""
import argparse
import statistics
import subprocess
import sys

from versions import Failed, Versions

WINDOW = ["--always-on-top", "--resolution", "960x540", "--disable-vsync", "--rendering-driver", "vulkan"]
CHUNK = 8       # views per turn, so the turns stay short
COUNTS = 5.0    # a smaller change than this many % is called the same


def main() -> int:
    ap = argparse.ArgumentParser(prog="bench_ab.sh")
    ap.add_argument("--against", default="HEAD")
    ap.add_argument("--suite", default="", choices=["quick", "world", "stress", "all"])
    ap.add_argument("--only", default="")
    ap.add_argument("--graphics", default="high", choices=["low", "balanced", "high", "max"])
    ap.add_argument("--rounds", type=int, default=2)
    a = ap.parse_args()
    if a.rounds < 2:
        ap.error("--rounds must be 2 or more: one round can't tell a change from the Mac slowing down")
    if subprocess.run(["pgrep", "-ix", "godot|dusk"], capture_output=True).returncode == 0:
        print("Warning: the game is already running, which will spoil the times.")
    pick = [f"--suite={a.suite or ('all' if a.only else 'quick')}", f"--only={a.only}", f"--graphics={a.graphics}"]
    with Versions(a.against) as v:
        print(f"Timing this version against {v.name}", flush=True)
        names = {}
        for which in ("old", "new"):
            log = v.finish(v.start(which, "time_views.gd", ["--headless"], [*pick, "--list"]), 60)
            names[which] = next(l for l in log.splitlines() if l.startswith("VIEWS "))[6:].split(",")
        views = [n for n in names["new"] if n in names["old"] and n]
        if not views:
            raise Failed("no view matches in both versions")

        def turn(which, some):
            log = v.finish(v.start(which, "time_views.gd", WINDOW, [*pick, "--views=" + ",".join(some)]), 30 + 10 * len(some))
            got = {}
            for line in log.splitlines():
                if line.startswith("VIEW "):
                    _, name, gpu, cpu = line.split()
                    got[name] = (float(gpu), float(cpu))
            if set(got) != set(some) or min(g for g, _ in got.values()) <= 0:
                raise Failed(f"the {which} version gave no GPU times")
            return got

        chunks = [views[i::-(-len(views) // CHUNK)] for i in range(-(-len(views) // CHUNK))]
        # The Mac starts out fast and slows as it warms, so the first turn isn't counted.
        turn("old", (views * CHUNK)[:CHUNK] if len(views) >= CHUNK else views)
        times = {n: {"old": [], "new": []} for n in views}
        for r in range(a.rounds):
            for i, some in enumerate(chunks):
                for which in (("old", "new") if (r + i) % 2 == 0 else ("new", "old")):
                    for name, t in turn(which, some).items():
                        times[name][which].append(t)

    slower = 0
    print(f"{'view':12s} {'GPU ms':>14s} {'change':>7s}   {'CPU ms':>14s}   each round")
    total = {"old": 0.0, "new": 0.0}
    for name in views:
        gpu = {w: statistics.median(t[0] for t in times[name][w]) for w in total}
        cpu = {w: statistics.median(t[1] for t in times[name][w]) for w in total}
        for w in total:
            total[w] += gpu[w]
        rounds = [100 * (n[0] / o[0] - 1) for o, n in zip(times[name]["old"], times[name]["new"])]
        change = 100 * (gpu["new"] / gpu["old"] - 1)
        if min(rounds) > COUNTS:
            says = "SLOWER"
            slower += 1
        elif max(rounds) < -COUNTS:
            says = "faster"
        elif max(abs(r) for r in rounds) > COUNTS:
            says = "unsure, the rounds disagree"
        else:
            says = "same"
        print(f"{name:12s} {gpu['old']:5.2f} -> {gpu['new']:5.2f} {change:+6.1f}%   {cpu['old']:5.2f} -> {cpu['new']:5.2f}   "
              + " ".join(f"{r:+4.0f}%" for r in rounds) + f"  {says}")
    print(f"All {len(views)} views: GPU {100 * (total['new'] / total['old'] - 1):+.1f}%")
    return 1 if slower else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (Failed, subprocess.CalledProcessError) as e:
        print(f"bench_ab.sh: {e}", file=sys.stderr)
        sys.exit(2)
    except KeyboardInterrupt:
        sys.exit(130)
