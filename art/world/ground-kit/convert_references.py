"""Downsample the paintings and exchange editable palette indices with PNGs.

Run `extract SCRATCH_DIR` to prepare the grids and `export SCRATCH_DIR` after
editing them. Grid characters come from the palettes below in listed order.
The dot is transparent. Export refuses to replace any existing game asset.
"""

import argparse
from pathlib import Path

from PIL import Image

FOLDER = Path(__file__).resolve().parent
ROOT = FOLDER.parents[2]
WORLD = ROOT / "game/art/world"
TEXTURES = ("grass_v2", "step_tread", "step_riser", "terrace_wall")
SPRITES = {
    "tuft_a": (32, 22),
    "tuft_b": (34, 20),
    "tuft_c": (26, 28),
    "flowers_a": (30, 24),
    "flowers_b": (36, 20),
    "weeds_wall": (128, 28),
    "pebbles": (32, 16),
}


INDICES = "0123456789abcdef"
GRASS = "303A3E 3A4544 4A5148 555746 68634C 7B755A"
SLATE = "303347 414355 51526A 5E5F79 6B6880 7A6C7A 90808A 9C9297"
LEAVES = "252D35 303A3E 3A4544 4A5148 555746 68634C 7B755A 9A8968"
PALETTES = {
    "grass_v2": GRASS,
    "step_tread": SLATE,
    "step_riser": "303347 414355 51526A 5E5F79 6B6880 7A6C7A",
    "terrace_wall": f"{SLATE} 4A5148 555746 68634C 7B755A",
    "tuft_a": LEAVES,
    "tuft_b": LEAVES,
    "tuft_c": LEAVES,
    "flowers_a": f"{LEAVES} 9C9297 F5D4AC F3E5CC",
    "flowers_b": f"{LEAVES} 7A6C7A 90808A 9C9297 F3E5CC",
    "weeds_wall": LEAVES,
    "pebbles": f"252D35 {SLATE}",
}


def palette_for(name):
    return [tuple(bytes.fromhex(color)) for color in PALETTES[name].split()]


def palette_index(pixel, palette):
    if pixel[3] < 128:
        return "."
    return min(
        zip(INDICES, palette),
        key=lambda entry: sum((a - b) ** 2 * w for a, b, w in zip(pixel, entry[1], (2, 4, 1))),
    )[0]


def wrap_sample(tile, x, y, width, height):
    """Sample paired margins before palette mapping so their repeats meet."""
    wx = (0.5, 0.27, 0.10, 0)[min(x, width - 1 - x, 3)]
    wy = (0.5, 0.27, 0.10, 0)[min(y, height - 1 - y, 3)]
    left, right = sorted((x, width - 1 - x))
    top, bottom = sorted((y, height - 1 - y))
    near_x, far_x = (left, right) if x <= width / 2 else (right, left)
    near_y, far_y = (top, bottom) if y <= height / 2 else (bottom, top)
    own = tile.getpixel((near_x, near_y))
    across_x = tile.getpixel((far_x, near_y))
    across_y = tile.getpixel((near_x, far_y))
    diagonal = tile.getpixel((far_x, far_y))
    return tuple(
        round((a * (1 - wx) + b * wx) * (1 - wy) + (c * (1 - wx) + d * wx) * wy)
        for a, b, c, d in zip(own, across_x, across_y, diagonal)
    )


def write_grid(scratch, name, image, periodic=False):
    colors = palette_for(name)
    width, height = image.size
    rows = []
    for y in range(height):
        row = []
        for x in range(width):
            pixel = wrap_sample(image, x, y, width, height) if periodic else image.getpixel((x, y))
            row.append(palette_index(pixel, colors))
        rows.append("".join(row))
    (scratch / f"{name}.txt").write_text("\n".join(rows) + "\n")


def extract(scratch):
    scratch.mkdir(parents=True, exist_ok=True)
    source = Image.open(FOLDER / "textures_reference.png").convert("RGBA")
    half = source.width // 2
    for index, name in enumerate(TEXTURES):
        x = index % 2 * half
        y = index // 2 * half
        bottom = y + half - (9 if name == "step_tread" else 0)
        tile = source.crop((x, y, x + half, bottom)).resize((128, 128), Image.Resampling.BOX)
        write_grid(scratch, name, tile, periodic=True)

    source = Image.open(FOLDER / "props_reference.png").convert("RGBA")
    for index, (name, size) in enumerate(SPRITES.items()):
        col, row = index % 4, index // 4
        cell = source.crop((
            col * source.width // 4, row * source.height // 2,
            (col + 1) * source.width // 4, (row + 1) * source.height // 2,
        ))
        bounds = cell.getchannel("A").point(lambda a: 255 if a >= 128 else 0).getbbox()
        art = cell.crop(bounds)
        if name == "pebbles":
            canvas = Image.new("RGBA", size)
            canvas.paste(art.resize((size[0], 12), Image.Resampling.BOX), (0, 4))
        else:
            canvas = art.resize(size, Image.Resampling.BOX)
        write_grid(scratch, name, canvas)


def export(scratch, root):
    for name, size in [(name, (128, 128)) for name in TEXTURES] + list(SPRITES.items()):
        folder = "textures" if name in TEXTURES else "props"
        colors = {key: (*color, 255) for key, color in zip(INDICES, palette_for(name))}
        colors["."] = (0, 0, 0, 0)
        rows = (scratch / f"{name}.txt").read_text().splitlines()
        if len(rows) != size[1] or any(len(row) != size[0] for row in rows):
            raise ValueError(f"{name} grid is not {size[0]}x{size[1]}")
        output = Image.new("RGBA", size)
        output.putdata([colors[p] for row in rows for p in row])
        path = root / folder / f"{name}.png"
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("xb") as png:
            output.save(png, format="PNG", optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("extract", "export"))
    parser.add_argument("scratch", type=Path)
    parser.add_argument("--root", type=Path, default=WORLD)
    args = parser.parse_args()
    if args.action == "extract":
        extract(args.scratch)
    else:
        export(args.scratch, args.root)
