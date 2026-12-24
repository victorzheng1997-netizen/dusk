"""Tries several changes to a fight at once, for tools/balance.sh.

Every --try= gets its own copy of the simulation, with the other options
passed on as they are. The reports print in the order they were asked for,
and match what one --set= at a time would say.
"""
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from run_tests import REPO, THREADS, light_project

AT_ONCE = min(6, max(1, (os.cpu_count() or 2) // 2))


def main() -> int:
    tries = [a[len("--try="):] for a in sys.argv[1:] if a.startswith("--try=")]
    rest = [a for a in sys.argv[1:] if not a.startswith("--try=")]
    if "" in tries:
        print("balance.sh: --try= needs a change, like battles.pike.enemies.0.level=12", file=sys.stderr)
        return 2
    with tempfile.TemporaryDirectory(prefix="dusk-balance.") as tmp:
        project = light_project(Path(tmp) / "game", THREADS)

        def run(change: str) -> subprocess.CompletedProcess:
            return subprocess.run(
                ["godot", "--headless", "--no-header", "--path", str(project),
                 "--script", "res://tools/balance_sim.gd", "--",
                 f"--routes={REPO / 'tools/balance'}", *rest, f"--set={change}"],
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")

        worst = 0
        with ThreadPoolExecutor(AT_ONCE) as pool:
            for change, done in zip(tries, pool.map(run, tries)):
                print(f"=== {change}\n{done.stdout.rstrip()}\n", flush=True)
                worst = max(worst, abs(done.returncode))
    return worst


if __name__ == "__main__":
    sys.exit(main())
