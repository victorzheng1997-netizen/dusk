"""tools/compare_shots.sh: does this version look the same as an older one?"""
import argparse
import shutil
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from versions import REPO, Failed, Versions

SPOTS = ["40,80", "560,80", "40,420", "560,420"]  # one window each
FAINT = 2       # levels out of 255: the game differs from itself by this much,
WIDE = 1000     # but only in a hundred pixels or so, never this many
OUT = REPO / "build/compare_shots"


def load(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(int)


def judge(job):
    """The closest any new photo comes to any old one."""
    olds, news = ([load(p) for p in paths] for paths in job)
    best = None
    for o, old in enumerate(olds):
        for n, new in enumerate(news):
            gap = np.abs(old - new).max(2)
            found = (int((gap > FAINT).sum()), int((gap > 0).sum()), int(gap.max()), o, n)
            best = min(best, found) if best else found
    return best


def main() -> int:
    ap = argparse.ArgumentParser(prog="compare_shots.sh")
    ap.add_argument("--against", default="HEAD")
    ap.add_argument("--suite", default="all", choices=["quick", "world", "stress", "all"])
    ap.add_argument("--only", default="")
    ap.add_argument("--graphics", default="high", choices=["low", "balanced", "high", "max"])
    a = ap.parse_args()
    shutil.rmtree(OUT, ignore_errors=True)
    with Versions(a.against) as v:
        print(f"Comparing pictures with {v.name}", flush=True)
        folders = {"old": [], "new": []}
        # Twice each: a few pixels flicker between runs of the same version.
        for which in ("old", "new", "old", "new"):
            at = v.tmp / f"{which}{len(folders[which])}"
            at.mkdir()
            folders[which].append(at)
            jobs = [v.start(which, "shoot_views.gd",
                            ["--always-on-top", "--resolution", "480x270", "--position", spot, "--disable-vsync",
                             "--fixed-fps", "60", "--rendering-driver", "metal"],
                            [f"--suite={a.suite}", f"--only={a.only}", f"--graphics={a.graphics}",
                             f"--out={at}", f"--part={i}", f"--parts={len(SPOTS)}"])
                    for i, spot in enumerate(SPOTS)]
            for job in jobs:
                v.finish(job, 120)
        have = {w: {p.stem for p in f[0].glob("*.png")} for w, f in folders.items()}
        views = sorted(have["old"] & have["new"])
        if not views:
            raise Failed("no view matches in both versions")
        for name in sorted(have["old"] ^ have["new"]):
            print(f"skipped    {name} is only in one version")
        with ProcessPoolExecutor(8) as pool:
            found = list(pool.map(judge, [tuple([f / f"{n}.png" for f in folders[w]] for w in ("old", "new")) for n in views]))
        different = 0
        for name, (clear, pixels, most, o, n) in zip(views, found):
            if clear == 0 and pixels < WIDE:
                continue
            different += 1
            OUT.mkdir(parents=True, exist_ok=True)
            old, new = load(folders["old"][o] / f"{name}.png"), load(folders["new"][n] / f"{name}.png")
            where = np.abs(old - new).max(2) > 0
            mark = (new // 4).astype(np.uint8)
            mark[where] = (255, 0, 80)
            for label, img in (("old", old), ("new", new), ("where", mark)):
                Image.fromarray(img.astype(np.uint8)).save(OUT / f"{name}_{label}.png")
            print(f"DIFFERENT  {name}: {pixels} pixels ({100 * pixels / where.size:.3f}%), by up to {most} of 255")
    print(f"{len(views) - different} of {len(views)} views look the same.")
    if different:
        print(f"Old, new and where they differ: {OUT.relative_to(REPO)}. Delete it when you're done.")
    return 1 if different else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (Failed, subprocess.CalledProcessError) as e:
        print(f"compare_shots.sh: {e}", file=sys.stderr)
        sys.exit(2)
    except KeyboardInterrupt:
        sys.exit(130)
