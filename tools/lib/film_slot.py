"""Waits for a turn to film, then becomes the command it was given.

At most three recordings run at once on this Mac, whichever agent started
them. The turn is a lock on a small file, which macOS lets go of by itself
when the recording ends, even after a crash.
"""
import fcntl
import os
import sys
import time

AT_ONCE = 3


def main() -> None:
    waiting = False
    while True:
        for i in range(AT_ONCE):
            path = f"/tmp/dusk-film-{os.getuid()}-{i}.lock"
            lock = os.open(path, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                os.close(lock)
                continue
            os.set_inheritable(lock, True)  # Held until the recording ends.
            os.environ["DUSK_FILM_SLOT"] = str(i)
            os.execv(sys.argv[1], sys.argv[1:])
        if not waiting:
            waiting = True
            print(f"shoot.sh: {AT_ONCE} recordings are running, waiting for a turn", file=sys.stderr, flush=True)
        time.sleep(0.5)


if __name__ == "__main__":
    main()
