#!/usr/bin/env python3
"""Runs the headless test suite in several copies of Godot at once.

Each copy gets its own throwaway home folder, so tests never share a save and
never touch the player's. Tests are dealt out by how long they took last time
(game/.godot/test_times.json). Prints the failures, then one PASS / FAIL line.
Usage: run_tests.py [--only=substring] [--jobs=N] [--times] [--playthrough]
--playthrough runs only the long bot playthroughs in game/tests/playthrough.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
TIMES = REPO / "game/.godot/test_times.json"
THREADS = 2
# The whole suite takes about 30 seconds and the longest bot about four minutes.
LIMIT, PLAYTHROUGH_LIMIT = 300, 1500
DEFAULT_JOBS = min(8, max(1, (os.cpu_count() or 2) // 2))


def light_project(at: Path, threads: int) -> Path:
    """The game with a small thread pool, as links beside its own settings.

    By default every copy starts a thread per core, and they spend more time
    waking each other than working. The game itself keeps the default.
    """
    at.mkdir()
    for item in (REPO / "game").iterdir():
        if item.name != "override.cfg":
            (at / item.name).symlink_to(item)
    (at / "override.cfg").write_text(f"[threading]\n\nworker_pool/max_threads={threads}\n")
    return at


def main() -> int:
    only, jobs, show_times, extra = "", 0, False, []
    for arg in sys.argv[1:]:
        if arg.startswith("--only="):
            only = arg[7:]
        elif arg.startswith("--jobs="):
            jobs = int(arg[7:])
        elif arg == "--times":
            show_times = True
        elif arg == "--playthrough":
            extra.append(arg)
        else:
            print(f"run_tests: unknown option {arg}", file=sys.stderr)
            return 2
    # A handful of tests is quicker in one copy.
    jobs = jobs or (1 if only else DEFAULT_JOBS)

    tmp = Path(tempfile.mkdtemp(prefix="dusk-tests."))
    runs = []
    try:
        project = light_project(tmp / "game", THREADS)
        (tmp / "tools").symlink_to(REPO / "tools")  # Some tests play its shot lists.
        # Every copy has to deal from the same numbers.
        dealt = tmp / "times.json"
        if TIMES.exists():
            shutil.copy(TIMES, dealt)
        for i in range(jobs):
            home = tmp / f"home{i}"
            (home / "Library/Application Support").mkdir(parents=True)
            log = open(tmp / f"log{i}", "w+", encoding="utf-8", errors="replace")
            args = ["godot", "--headless", "--fixed-fps", "60", "--path", str(project),
                    "--script", "res://tests/run_tests.gd", "--",
                    f"--only={only}", f"--shard={i}/{jobs}", f"--dealt={dealt}", *extra]
            runs.append((subprocess.Popen(args, stdout=log, stderr=subprocess.STDOUT,
                                          env={**os.environ, "HOME": str(home)}), log))
        passed = failed = 0
        planned, times, broken = set(), {}, False
        until = time.monotonic() + (PLAYTHROUGH_LIMIT if extra else LIMIT)
        for i, (process, log) in enumerate(runs):
            stuck = False
            try:
                code = process.wait(max(1, until - time.monotonic()))
            except subprocess.TimeoutExpired:
                stuck = True
                process.kill()
                code = process.wait()
            log.seek(0)
            text = log.read()
            log.close()
            for line in text.splitlines():
                if line.startswith("FAIL ") or (extra and line.startswith(("SECTION ", "STUCK ", "ROUTE "))):
                    print(line)
                elif line.startswith("TIME "):
                    _, ms, name = line.split(" ", 2)
                    times[name] = int(ms)
            if stuck:
                broken = True
                last = re.findall(r"^START (.+)$", text, re.M)
                print(f"FAIL {last[-1] if last else f'copy {i + 1} of {jobs}'} never finished")
                continue
            total = re.search(r"^PASS (\d+) / FAIL (\d+)$", text, re.M)
            found = re.search(r"^FOUND (\d+)$", text, re.M)
            if not total or not found or (code != 0 and total[2] == "0"):
                broken = True
                print(f"FAIL copy {i + 1} of {jobs} stopped early (exit {code}). Its last lines:")
                print("\n".join(text.splitlines()[-20:]))
                continue
            passed += int(total[1])
            failed += int(total[2])
            planned.add(int(found[1]))
        # Nothing may fall between two copies.
        if not broken and planned != {passed + failed}:
            broken = True
            print(f"FAIL {passed + failed} tests ran, but there are {sorted(planned)}")
        if only and not broken and passed + failed == 0:
            print(f"FAIL no test matches {only}")
            broken = True
        if times and TIMES.parent.is_dir():
            known = {}
            if only and TIMES.exists():
                known = json.loads(TIMES.read_text())
            new = tmp / "new.json"
            new.write_text(json.dumps({**known, **times}))
            shutil.move(new, TIMES)
        if show_times:
            for name, ms in sorted(times.items(), key=lambda t: -t[1])[:25]:
                print(f"{ms:6d} ms  {name}")
        print(f"PASS {passed} / FAIL {failed + broken}")
        return 1 if failed or broken else 0
    except KeyboardInterrupt:
        for process, _ in runs:
            process.kill()
        return 130
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
