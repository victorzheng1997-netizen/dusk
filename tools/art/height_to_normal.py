"""Turns Sol's hand-painted greyscale height maps into tiling normal maps.

tools/.venv/bin/python -I tools/art/height_to_normal.py [--heights game/art/world/heights] \
    [--out game/art/world/normals] [--strength 2.0]

Sobel slopes with wrap-around, so the normals tile like their textures.
OpenGL convention (green up), as Godot expects. Normals are data, not art,
so they are exempt from the palette.
"""
import argparse, math, os

from PIL import Image


def normal_map(im, strength):
    w, h = im.size
    # These tiles cover two metres. Strength was calibrated on 64x64
    # paintings. A finer grid measures a smaller rise per sample, so
    # convert each slope back to the same physical spacing.
    x_strength = strength * w / 64
    y_strength = strength * h / 64
    px = im.convert("L").load()
    hgt = lambda x, y: px[x % w, y % h] / 255.0
    out = Image.new("RGB", (w, h))
    o = out.load()
    for y in range(h):
        for x in range(w):
            dx = (hgt(x + 1, y - 1) + 2 * hgt(x + 1, y) + hgt(x + 1, y + 1)
                  - hgt(x - 1, y - 1) - 2 * hgt(x - 1, y) - hgt(x - 1, y + 1)) / 8.0
            dy = (hgt(x - 1, y + 1) + 2 * hgt(x, y + 1) + hgt(x + 1, y + 1)
                  - hgt(x - 1, y - 1) - 2 * hgt(x, y - 1) - hgt(x + 1, y - 1)) / 8.0
            # Image rows run down; the normal's green points up the texture.
            nx, ny, nz = -dx * x_strength, dy * y_strength, 1.0
            n = math.sqrt(nx * nx + ny * ny + nz * nz)
            o[x, y] = tuple(int(round((c / n * 0.5 + 0.5) * 255)) for c in (nx, ny, nz))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--heights", default="game/art/world/heights")
    ap.add_argument("--out", default="game/art/world/normals")
    ap.add_argument("--strength", type=float, default=2.0)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    names = sorted(f for f in os.listdir(a.heights) if f.endswith(".png"))
    for f in names:
        normal_map(Image.open(os.path.join(a.heights, f)), a.strength).save(os.path.join(a.out, f))
    print(f"{len(names)} normal map(s) in {a.out}")


main()
