"""Validate the new ground kit and assemble its 3x review image."""

from collections import Counter
from pathlib import Path
import re

from PIL import Image, ImageDraw, ImageFont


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
ZOOM = 3


def inspect():
    source = (ROOT / "art/palette/master_palette.txt").read_text().splitlines()
    palette = {
        tuple(bytes.fromhex(line[1:]))
        for line in source
        if re.fullmatch(r"#[\dA-Fa-f]{6}", line)
    }
    images = {}
    for name, size in [(name, (128, 128)) for name in TEXTURES] + list(SPRITES.items()):
        folder = "textures" if name in TEXTURES else "props"
        asset = Image.open(WORLD / folder / f"{name}.png").convert("RGBA")
        pixels = Counter(asset.getdata())
        alphas = {p[3] for p in pixels}
        colors = {p[:3] for p in pixels if p[3]}
        assert asset.size == size, f"{name}: {asset.size=}, expected {size}"
        assert not colors - palette, f"{name}: off-palette colors {colors - palette}"
        if folder == "textures":
            assert alphas == {255}, f"{name}: texture has transparency"
            assert asset.crop((0, 0, 1, 128)).tobytes() == asset.crop((127, 0, 128, 128)).tobytes(), (
                f"{name}: horizontal wrap has mismatching edge pixels"
            )
            assert asset.crop((0, 0, 128, 1)).tobytes() == asset.crop((0, 127, 128, 128)).tobytes(), (
                f"{name}: vertical wrap has mismatching edge pixels"
            )
            if name == "step_tread":
                middle = list(asset.crop((0, 16, 128, 112)).getdata())
                bottom = asset.crop((0, 127, 128, 128)).getdata()
                assert sum(sum(p[:3]) for p in bottom) / 128 > sum(sum(p[:3]) for p in middle) / len(middle), (
                    f"{name}: front edge is not brighter than the slab faces"
                )
        else:
            assert alphas == {0, 255}, f"{name}: expected binary alpha and transparent padding"
            bounds = asset.getchannel("A").getbbox()
            if name == "weeds_wall":
                assert (bounds[0], bounds[1], bounds[2]) == (0, 0, size[0]), f"{name}: fringe does not reach top and sides"
            else:
                assert bounds[3] == size[1], f"{name}: feet do not touch the baseline"
        print(f"PASS {folder}/{name}.png {size[0]}x{size[1]} {len(colors)} colors")
        images[name] = asset
    print(f"OK ({len(images)} ground kit assets)")
    return images


def tiled_crop(tile, bounds):
    x0, y0, x1, y1 = bounds
    result = Image.new("RGBA", (x1 - x0, y1 - y0))
    for y in range(y0 // tile.height * tile.height, y1, tile.height):
        for x in range(x0 // tile.width * tile.width, x1, tile.width):
            result.paste(tile, (x - x0, y - y0))
    return result


def assemble_mock(assets):
    mock = tiled_crop(assets["grass_v2"], (0, 0, 536, 242))
    wall = tiled_crop(assets["terrace_wall"], (0, 0, 384, 128))
    mock.paste(wall, (0, 54))
    for x in (0, 128, 256):
        mock.alpha_composite(assets["weeds_wall"], (x, 54))

    tread, riser = assets["step_tread"], assets["step_riser"]
    for y, u in ((56, 24), (98, 50), (140, 16)):
        mock.paste(tiled_crop(tread, (u, 102, u + 152, 128)), (384, y))
        mock.paste(tiled_crop(riser, (u, 28, u + 152, 44)), (384, y + 26))

    for name, point in (
        ("tuft_a", (88, 26)), ("tuft_b", (230, 12)), ("flowers_a", (322, 24)),
        ("tuft_c", (22, 172)), ("flowers_b", (104, 192)), ("pebbles", (168, 208)),
        ("tuft_b", (274, 182)), ("flowers_a", (344, 196)), ("tuft_a", (464, 206)),
    ):
        mock.alpha_composite(assets[name], point)
    return mock


def enlarge(asset):
    return asset.resize((asset.width * ZOOM, asset.height * ZOOM), Image.Resampling.NEAREST)


def contact_sheet(assets):
    sheet = Image.new("RGBA", (1704, 1459), "#1B1E2F")
    ink = "#F3E5CC"
    secondary = "#9C9297"
    draw = ImageDraw.Draw(sheet)
    draw.fontmode = "1"
    font_path = "/System/Library/Fonts/Menlo.ttc"
    title = ImageFont.truetype(font_path, 32)
    label = ImageFont.truetype(font_path, 17)
    draw.text((48, 24), "Dusk ground kit", font=title, fill=ink)
    draw.text((1656, 39), "3x   64 texels per metre", font=label, fill=secondary, anchor="ra")
    for i, name in enumerate(TEXTURES):
        x = 48 + i * 408
        sheet.alpha_composite(enlarge(assets[name]), (x, 86))
        draw.text((x, 482), f"{name}   128x128", font=label, fill=ink)

    x = 48
    for name in SPRITES:
        thumb = enlarge(assets[name])
        width = max(164, thumb.width + 22)
        draw.rectangle((x, 521, x + width - 14, 624), fill="#2C2C3E")
        sheet.alpha_composite(thumb, (x + (width - 14 - thumb.width) // 2, 615 - thumb.height))
        draw.text((x, 634), name, font=label, fill=ink)
        x += width + 8

    draw.text((48, 677), "Terrace and steps", font=label, fill=secondary)
    sheet.alpha_composite(enlarge(assemble_mock(assets)), (48, 709))
    sheet.convert("RGB").save(FOLDER / "contact_sheet.png", optimize=True)


if __name__ == "__main__":
    contact_sheet(inspect())
