#!/usr/bin/env python3
"""Export a Sol draft to a game-ready sprite.

Downscales an exact-grid upscale (block size N) by sampling block centres,
turns the flat background key transparent, and writes a PNG.

  export_game.py SRC DST --block 8 --key e0e0e0
  export_game.py SRC DST --grid 32        (canvas is a 32x32 grid)
"""
import argparse
from PIL import Image


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--block", type=int, help="screen px per sprite px")
    ap.add_argument("--grid", type=int, help="sprite px across the canvas")
    ap.add_argument("--key", default="e0e0e0", help="background hex, or 'none'")
    a = ap.parse_args()
    im = Image.open(a.src).convert("RGBA")
    w, h = im.size
    block = a.block or (w // a.grid)
    out = Image.new("RGBA", (w // block, h // block))
    key = None if a.key == "none" else tuple(int(a.key[i:i + 2], 16) for i in (0, 2, 4))
    for y in range(out.height):
        for x in range(out.width):
            p = im.getpixel((x * block + block // 2, y * block + block // 2))
            if key and p[:3] == key or p[3] == 0:
                p = (0, 0, 0, 0)
            out.putpixel((x, y), p)
    out.save(a.dst)
    print(a.dst, out.size)


if __name__ == "__main__":
    main()
