"""Tests for check_world_art.py. Run: python -I tools/art/test_check_world_art.py"""
import os, subprocess, sys, tempfile
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, "check_world_art.py")
PALETTE = os.path.join(HERE, "..", "..", "art", "palette", "master_palette.txt")


def run(root, *extra):
    p = subprocess.run([sys.executable, "-I", CHECK, "--root", root, "--palette", PALETTE, *extra],
                       capture_output=True, text=True)
    return p.returncode, p.stdout


def solid(path, size, rgb):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.new("RGBA", size, rgb + (255,)).save(path)


def main():
    fails = 0
    with tempfile.TemporaryDirectory() as root:
        solid(f"{root}/textures/cobbles.png", (64, 64), (0x2C, 0x2C, 0x3E))
        solid(f"{root}/textures/grass.png", (64, 64), (1, 2, 3))          # off palette
        solid(f"{root}/textures/rock.png", (48, 64), (0x2C, 0x2C, 0x3E))  # wrong size
        solid(f"{root}/facades/inn_front_glow.png", (320, 192), (0, 0, 0))  # black allowed in glow
        solid(f"{root}/placeholder/x.png", (7, 7), (1, 2, 3))             # skipped
        solid(f"{root}/battle/wick/attack.png", (64, 64), (0x2C, 0x2C, 0x3E))
        os.makedirs(f"{root}/battle/effects")
        Image.new("RGBA", (34, 20), (0x2C, 0x2C, 0x3E, 128)).save(f"{root}/battle/effects/fire.png")
        code, out = run(root, "--require", "none")
        checks = [
            (code == 1, "exit 1"),
            ("textures/grass.png" in out and "palette" in out, "names off-palette file"),
            ("textures/rock.png" in out and "size" in out, "names wrong size"),
            ("cobbles" not in out, "good file not named"),
            ("inn_front_glow" not in out, "black glow allowed"),
            ("placeholder" not in out, "placeholder skipped"),
            ("battle/wick/attack.png: empty or off" in out, "checks battle feet"),
            ("battle/effects/fire.png: effects must" in out, "rejects translucent battle effects"),
        ]
        code2, out2 = run(root, "--require", "textures")
        checks.append(("missing textures/steps.png" in out2, "reports missing contract file"))
        solid(f"{root}/textures/cobles.png", (64, 64), (0x2C, 0x2C, 0x3E))
        code3, out3 = run(root, "--require", "none")
        checks.append(("unexpected textures/cobles.png" in out3, "reports unexpected name"))
    for ok, name in checks:
        print(("PASS " if ok else "FAIL ") + name)
        fails += not ok
    if fails:
        print(out, out2, out3, sep="\n---\n")
    sys.exit(1 if fails else 0)


main()
