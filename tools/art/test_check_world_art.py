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
        solid(f"{root}/textures/cobbles.png", (128, 128), (0x2C, 0x2C, 0x3E))
        solid(f"{root}/textures/grass.png", (128, 128), (1, 2, 3))          # off palette
        solid(f"{root}/textures/rock.png", (64, 64), (0x2C, 0x2C, 0x3E))  # wrong size
        solid(f"{root}/facades/inn_front_glow.png", (640, 384), (0, 0, 0))  # black allowed in glow
        solid(f"{root}/placeholder/x.png", (7, 7), (1, 2, 3))             # skipped
        solid(f"{root}/battle/wick/attack.png", (128, 128), (0x2C, 0x2C, 0x3E))
        os.makedirs(f"{root}/battle/effects")
        Image.new("RGBA", (68, 40), (0x2C, 0x2C, 0x3E, 128)).save(f"{root}/battle/effects/fire.png")
        os.makedirs(f"{root}/chars/rook")
        for name, inset in (("idle_down_0", 8), ("idle_up_0", 4)):
            frame = Image.new("RGBA", (128, 128))
            frame.paste((44, 44, 62, 255), (32, 8, 96, 128 - inset))
            frame.save(f"{root}/chars/rook/{name}.png")
        code, out = run(root, "--require", "none")
        checks = [
            ("idle_down_0" not in out and "idle_up_0.png: empty or off" in out, "eight transparent rows below the feet"),
            (code == 1, "exit 1"),
            ("textures/grass.png" in out and "palette" in out, "names off-palette file"),
            ("textures/rock.png" in out and "size" in out, "names wrong size"),
            ("cobbles" not in out, "good file not named"),
            ("inn_front_glow" not in out, "black glow allowed"),
            ("placeholder" not in out, "placeholder skipped"),
            ("battle/wick/attack.png: empty or off" in out, "checks battle feet"),
            ("battle/effects/fire.png: art must" in out, "rejects translucent battle effects"),
        ]
        code2, out2 = run(root, "--require", "textures")
        checks.append(("missing textures/steps.png" in out2, "reports missing contract file"))
        solid(f"{root}/textures/cobles.png", (128, 128), (0x2C, 0x2C, 0x3E))
        code3, out3 = run(root, "--require", "none")
        checks.append(("unexpected textures/cobles.png" in out3, "reports unexpected name"))
    for ok, name in checks:
        print(("PASS " if ok else "FAIL ") + name)
        fails += not ok
    if fails:
        print(out, out2, out3, sep="\n---\n")
    sys.exit(1 if fails else 0)


main()
