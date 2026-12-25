"""Compare the frame-by-frame changes logged by replay.gd."""
import argparse
import json
import subprocess
import sys

from versions import Failed, REPO, Versions

ROUTES = ("prologue funeral homecoming adas_note kit_and_pip inn gull_retry "
          "harbour_ending marsh cannery lad_win lad_loss two_taps").split()


def start(v, which, shot):
    args = [f"--dev-{shot.stem}"] if shot.stem in ("prologue", "funeral") else []
    args.append(f"--dev-shot={shot}")
    # Keep the second run of a route separate from the first.
    base = v.tmp / str(len(v.running))
    args.extend([f"--dev-shot-report={base}.json", f"--replay-log={base}.txt"])
    return v.start(which, "replay.gd", ["--headless", "--fixed-fps", "60"], args), base


def finish(v, run):
    job, base = run
    v.finish(job, 120)
    try:
        report = json.loads(base.with_suffix(".json").read_text())
        lines = base.with_suffix(".txt").read_text().splitlines()
    except (OSError, ValueError) as error:
        raise Failed(f"{job.which} replay incomplete: {error}") from error
    if not lines or report.get("error"):
        raise Failed(f"{job.which} replay: {report.get('error', 'empty log')}")
    return lines


def show_difference(old, new):
    at = next((i for i, pair in enumerate(zip(old, new)) if pair[0] != pair[1]), min(len(old), len(new)))
    frame = min(int(lines[at].split("\t", 1)[0]) for lines in (old, new) if at < len(lines))
    print(f"             first at frame {frame} ({frame / 60:.1f} s)")

    def changes(lines):
        return dict(line.split("\t", 2)[1:] for line in lines if line.startswith(f"{frame}\t"))

    was, now = changes(old), changes(new)
    keys = sorted(k for k in was.keys() | now.keys() if was.get(k) != now.get(k))
    for key in keys[:6]:
        print(f"             {key}\n               was: {was.get(key, 'no change')}\n               now: {now.get(key, 'no change')}")


def main():
    parser = argparse.ArgumentParser(prog="compare.sh")
    parser.add_argument("--against", default="HEAD")
    parser.add_argument("routes", nargs="*", default=ROUTES)
    args = parser.parse_intermixed_args()
    shots = [REPO / "tools/shots" / f"{route}.json" for route in args.routes]
    for shot in shots:
        if not shot.is_file():
            raise Failed(f"no tools/shots/{shot.name}")
    status = 0
    with Versions(args.against) as v:
        print(f"Comparing with {v.name}", flush=True)
        for shot in shots:
            runs = [start(v, which, shot) for which in ("old", "new")]
            try:
                old, new = [finish(v, run) for run in runs]
                if old == new:
                    frames = new[-1].split("\t", 1)[0]
                    print(f"same       {shot.stem} ({frames} frames)")
                    continue
                status = max(status, 1)
                if new != finish(v, start(v, "new", shot)):
                    print(f"UNSTEADY   {shot.stem} plays differently every time, so it can't be compared")
                else:
                    print(f"DIFFERENT  {shot.stem}")
                    show_difference(old, new)
            except Failed as error:
                for job, _ in runs:
                    if job.poll() is None:
                        job.kill()
                        job.wait()
                print(f"FAILED     {shot.stem}: {error}")
                status = 2
    print(["Nothing changed.", "Something changed. Check whether it was meant to.",
           "At least one route couldn't be played."][status])
    return status


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (Failed, subprocess.CalledProcessError) as error:
        print(f"compare.sh: {error}", file=sys.stderr)
        sys.exit(2)
