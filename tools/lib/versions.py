"""Puts an older version of the game beside this one, and plays either.

Shared by compare.py, bench_ab.py and compare_shots.py. The old copy starts from this
version's import cache, so only art that changed imports again. Every run gets
a throwaway home folder and never touches the player's saves.
"""
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
LIB = REPO / "tools/lib"
ERRORS = ("SCRIPT ERROR", "Parse Error")


class Failed(Exception):
    pass


def git(*args) -> str:
    got = subprocess.run(["git", "-C", str(REPO), *args], capture_output=True, text=True)
    if got.returncode:
        raise Failed(got.stderr.strip() or "git " + " ".join(args) + " failed")
    return got.stdout.strip()


class Versions:
    """with Versions("HEAD") as v: v.play("old" or "new", script, args)"""

    def __init__(self, ref: str):
        self.ref = ref
        self.running = []

    def __enter__(self):
        signal.signal(signal.SIGTERM, lambda *_: sys.exit(2))
        commit = git("rev-parse", "--verify", self.ref + "^{commit}")
        self.name = git("log", "-1", "--format=%h %s", commit)
        self.tmp = Path(tempfile.mkdtemp(prefix="dusk-versions."))
        try:
            self.game = {"old": self.tmp / "old/game", "new": REPO / "game"}
            (self.tmp / "old").mkdir()
            tar = self.tmp / "old.tar"
            git("archive", "-o", str(tar), commit, "game")
            subprocess.run(["tar", "-xf", tar, "-C", self.tmp / "old"], check=True)
            tar.unlink()
            self._import("new")
            subprocess.run(["cp", "-Rc", REPO / "game/.godot", self.game["old"] / ".godot"], check=True)
            self._import("old")
        except BaseException:
            self.__exit__()
            raise
        return self

    def __exit__(self, *_):
        for job in self.running:
            if job.poll() is None:
                job.kill()
                job.wait()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def _import(self, which: str):
        subprocess.run(["godot", "--headless", "--path", self.game[which], "--import"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)

    def start(self, which: str, script: str, engine: list, args: list):
        home = Path(tempfile.mkdtemp(prefix="home.", dir=self.tmp))
        (home / "Library/Application Support/Godot/app_userdata/Dusk").mkdir(parents=True)
        (home / "Library/Caches").mkdir(parents=True)
        job = subprocess.Popen(
            ["godot", "--path", self.game[which], "--audio-driver", "Dummy", *engine,
             "--script", LIB / script, "--", *args],
            env={**os.environ, "HOME": str(home)}, text=True,
            stdout=open(home / "log", "w"), stderr=subprocess.STDOUT)
        job.log, job.which = home / "log", which
        self.running.append(job)
        return job

    def finish(self, job, seconds: int) -> str:
        """The log, once the run has ended well. A stuck run is stopped."""
        end = time.monotonic() + seconds
        stuck = broken = False
        # A script error can leave Godot running with nothing to do.
        while job.poll() is None and not stuck and not broken:
            time.sleep(0.2)
            stuck = time.monotonic() > end
            broken = any(e in job.log.read_text(errors="replace") for e in ERRORS)
        if stuck or broken:
            time.sleep(0.5)  # Let it finish writing what went wrong.
            job.kill()
            job.wait()
        if stuck:
            raise Failed(f"the {job.which} version was stopped after {seconds} s")
        log = job.log.read_text(errors="replace")
        if job.returncode or any(e in log for e in ERRORS):
            lines = log.splitlines()
            bad = next((i for i, l in enumerate(lines) if any(e in l for e in ERRORS)), len(lines) - 6)
            raise Failed(f"the {job.which} version stopped with an error:\n  " + "\n  ".join(lines[max(bad, 0):bad + 6]))
        return log
