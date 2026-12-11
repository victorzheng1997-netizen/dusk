"""Draw the harbour at native resolution and make the nearest-neighbour contact sheet."""
from pathlib import Path
from random import Random
import re

from PIL import Image, ImageDraw, ImageFont


WORK = Path(__file__).resolve().parent
ROOT = WORK.parents[2]
FINAL = ROOT / "game/art/world"
PALETTE = [
    line for line in (ROOT / "art/palette/master_palette.txt").read_text().splitlines()
    if re.fullmatch(r"#[0-9A-Fa-f]{6}", line)
]
SLATE, STONE, MOSS, WOOD, SEA, LAMP = (
    PALETTE[index:index + 8] for index in range(0, 48, 8)
)
BLACK = "#000000"
SIZE = 64


def rect(draw, x, y, w, h, color):
    draw.rectangle((x, y, x + w - 1, y + h - 1), fill=color)


def translated(points, x, y):
    return [(x + dx, y + dy) for dx, dy in points]


class Tile:
    def __init__(self, fill, mode="RGB"):
        self.image = Image.new(mode, (SIZE, SIZE), fill)
        self.draw = ImageDraw.Draw(self.image)

    def polygon(self, points, color):
        for y in (-SIZE, 0, SIZE):
            for x in (-SIZE, 0, SIZE):
                self.draw.polygon(translated(points, x, y), fill=color)

    def line(self, points, color):
        for y in (-SIZE, 0, SIZE):
            for x in (-SIZE, 0, SIZE):
                self.draw.line(translated(points, x, y), fill=color)

    def mark(self, x, y, width, color):
        self.line([(x, y), (x + width - 1, y)], color)


def courses(start, heights, widths, offsets):
    """Repeat each staggered row on the 64-pixel torus."""
    assert len(heights) == len(widths) == len(offsets)
    y = start
    for h, row, x_offset in zip(heights, widths, offsets):
        assert sum(row) == SIZE
        x = x_offset
        for w in row:
            yield x, y, w, h
            x += w
        y += h
    assert y == start + SIZE


def paving():
    tile = Tile(STONE[1])
    rng = Random(812)
    rows = [
        (10, 11, 9, 12, 10, 12), (9, 10, 11, 9, 12, 13),
        (11, 10, 10, 11, 12, 10), (12, 10, 11, 10, 10, 11),
        (9, 12, 11, 10, 12, 10), (12, 11, 9, 12, 10, 10),
    ]
    for x, y, w, h in courses(-4, (10, 11, 11, 10, 11, 11), rows, (3, -3, 1, 6, -4, 2)):
        edge = x + w - 2
        foot = y + h - 2
        tilt = rng.choice((-1, 0, 1))
        corners = [
            (x, y + 3), (x + 2, y + 1), (edge - 1, y + 1 + tilt),
            (edge, y + 3), (edge, foot - 1), (edge - 2, foot),
            (x + 2, foot), (x, foot - 2),
        ]
        tone = rng.choices((3, 4, 5), (2, 8, 3))[0]
        tile.polygon(corners, STONE[tone])
        tile.line([(x + 1, foot - 1), (x + 2, foot), (edge - 2, foot)], STONE[tone - 1])
        tile.mark(x + 2, y + 1, rng.randint(2, w - 4), STONE[tone + 1])
        tile.mark(x + 1, y + 3, 1, STONE[tone + 1])
        for _ in range(3):
            tile.mark(rng.randint(x + 2, edge - 2), rng.randint(y + 3, foot - 1),
                      rng.choice((1, 1, 2)), STONE[tone + rng.choice((-1, 1))])
        if rng.random() < 0.52:
            tile.mark(x + rng.randrange(3), foot + 1, rng.randint(1, 3), MOSS[3])
            tile.mark(edge + 1, y + 4, 1, MOSS[4])
    wet = Image.new("RGB", tile.image.size)
    mapped = {
        STONE[1]: SLATE[4], STONE[2]: STONE[1], STONE[3]: STONE[2],
        STONE[4]: STONE[3], STONE[5]: STONE[4], STONE[6]: STONE[5],
        MOSS[3]: MOSS[2], MOSS[4]: MOSS[3],
    }
    lookup = {tuple(bytes.fromhex(src[1:])): tuple(bytes.fromhex(dst[1:]))
              for src, dst in mapped.items()}
    wet.putdata([lookup[pixel] for pixel in tile.image.getdata()])
    wet_draw = ImageDraw.Draw(wet)
    for x, y, length in [(2, 31, 3), (18, 15, 2), (47, 4, 2), (38, 41, 3),
                         (58, 26, 2), (8, 52, 4), (53, 55, 2), (29, 61, 2)]:
        rect(wet_draw, x, y, length, 1, SLATE[7])
        wet_draw.point((x + length - 1, y), fill=SEA[7])
    return tile.image, wet


def dressed_stone():
    tile = Tile(STONE[2])
    rng = Random(52)
    rows = [(20, 21, 23), (25, 18, 21), (14, 26, 24), (23, 22, 19)]
    for x, y, w, h in courses(0, (17, 14, 17, 16), rows, (-5, 4, -3, 4)):
        right, bottom = x + w - 2, y + h - 2
        tone = rng.choice((4, 4, 5, 5, 6))
        tile.polygon([(x, y + 2), (x + 3, y), (right - 2, y), (right, y + 2),
                      (right, bottom - 1), (right - 2, bottom), (x + 2, bottom),
                      (x, bottom - 2)], STONE[tone])
        tile.line([(x + 1, y + 2), (x + 3, y + 1), (right - 3, y + 1)], STONE[tone + 1])
        tile.line([(x + 1, bottom - 2), (x + 3, bottom), (right - 2, bottom)], STONE[tone - 1])
        for _ in range(9):
            left, top = rng.randint(x + 2, right - 5), rng.randint(y + 3, bottom - 1)
            tile.mark(left, top, rng.randint(1, 4), STONE[tone + rng.choice((-1, 1))])
        if rng.random() < 0.65:
            salt = x + rng.randint(4, w - 8)
            tile.polygon(translated([(0, 0), (7, 0), (6, 2), (4, 2), (3, 5),
                                     (2, 5), (2, 2), (0, 2)], salt, y + 1), STONE[tone + 1])
            tile.mark(salt + 2, y + 8, 1, STONE[tone + 1])
    for x, length in [(6, 9), (35, 6), (59, 8)]:
        for n in range(length):
            dx = rng.randint(-2, 3)
            tile.mark(x + dx, 48 + n, rng.randint(1, 3), rng.choice(MOSS[3:6]))
    return tile.image


def stair_risers():
    tile = Tile(STONE[4])
    rng = Random(371)
    for y in range(-2, 62, 16):
        tile.mark(0, y, 64, STONE[6])
        tile.mark(0, y + 1, 64, STONE[5])
        tile.mark(0, y + 13, 64, STONE[5])
        tile.mark(0, y + 14, 64, STONE[3])
        tile.mark(0, y + 15, 64, STONE[2])
        joints = rng.sample(range(2, 63, 5), 3)
        for x in joints:
            tile.line([(x, y + 2), (x, y + 6), (x - 1, y + 7),
                       (x - 1, y + 14)], STONE[3])
            tile.line([(x + 1, y + 5), (x + 1, y + 9)], STONE[5])
        for _ in range(24):
            x, dy = rng.randrange(64), rng.randrange(1, 13)
            tile.mark(x, y + dy, rng.randint(1, 5), rng.choice(STONE[3:7]))
        for x in rng.sample(range(64), 3):
            tile.mark(x, y + 14, 4, MOSS[5])
            tile.mark(x + 1, y + 15, 2, MOSS[4])
    return tile.image


def pier_boards():
    tile = Tile(WOOD[3])
    rng = Random(918)
    x = -4
    for w, tone, end in [(9, 4, 18), (10, 4, 47), (8, 5, 6), (9, 3, 34),
                         (10, 4, 10), (8, 4, 51), (10, 5, 26)]:
        tile.polygon([(x, 0), (x + w - 2, 0), (x + w - 2, 63), (x, 63)], WOOD[tone])
        tile.line([(x + w - 1, 0), (x + w - 1, 63)], WOOD[1])
        tile.line([(x, 0), (x, 63)], WOOD[tone + 1])
        for _ in range(20):
            grain_x, grain_y = x + rng.randint(1, w - 3), rng.randrange(64)
            length = rng.randint(2, 14)
            tile.line([(grain_x, grain_y), (grain_x, grain_y + length)],
                      WOOD[tone + rng.choice((-1, 1))])
        tile.mark(x + 1, end, w - 2, WOOD[2])
        tile.mark(x + 2, end + 1, w - 4, WOOD[tone + 1])
        for nail_x in (x + 2, x + w - 4):
            for nail_y in (end - 3, end + 4):
                tile.mark(nail_x, nail_y, 2, STONE[1])
                tile.mark(nail_x, nail_y - 1, 1, STONE[6])
        if tone == 4:
            knot = (x + w // 2, (end + 23) % 64)
            tile.line(translated([(-1, -4), (0, -1), (1, 1), (0, 3), (0, 5)], *knot), WOOD[3])
            tile.line(translated([(-1, 0), (-1, 2)], *knot), WOOD[5])
        x += w
    return tile.image


def material_field(width, height, seed, colors):
    """Small coarsely interpolated fields, with periodic horizontal and vertical sampling."""
    rng = Random(seed)
    field = Image.new("RGB", (width, height))
    cells = (max(4, width // 16), max(4, height // 16))
    anchors = [[rng.random() for _ in range(cells[0])] for _ in range(cells[1])]
    flecks = [[rng.random() for _ in range(cells[0] * 4)] for _ in range(cells[1] * 4)]

    def sample(grid, x, y):
        rows, cols = len(grid), len(grid[0])
        cx, tx = divmod(x * cols, width)
        cy, ty = divmod(y * rows, height)
        fx, fy = tx / width, ty / height
        upper, lower = grid[cy], grid[(cy + 1) % rows]
        nx = (cx + 1) % cols
        return (upper[cx] * (1 - fx) + upper[nx] * fx) * (1 - fy) + (
            lower[cx] * (1 - fx) + lower[nx] * fx) * fy

    for y in range(height):
        for x in range(width):
            value = (sample(anchors, x, y) * 0.64 + sample(flecks, x, y) * 0.33
                     + rng.random() * 0.03)
            field.putpixel((x, y), tuple(bytes.fromhex(colors[int(value * len(colors))][1:])))
    return field


def coastal_grass():
    tile = Tile(MOSS[4])
    tile.image.paste(material_field(64, 64, 17, [MOSS[i] for i in (2, 3, 4, 5, 6)]))
    rng = Random(929)
    for _ in range(81):
        x, y = rng.randrange(64), rng.randrange(64)
        tone = rng.choice((3, 4, 4, 5, 5, 6))
        h = rng.choice((2, 3, 3, 4, 5))
        tilt = rng.choice((-1, 1))
        tile.line([(x - 2, y - 1), (x, y + 1), (x + 2, y), (x + 4, y)], MOSS[tone - 1])
        tile.line([(x, y), (x, y - 2), (x + tilt, y - h)], MOSS[tone + 1])
        if h > 2:
            tile.line([(x + 1, y), (x + 2, y - 2), (x + 3, y - 2)], MOSS[tone])
    for x, y in [(2, 63), (17, 25), (29, 37), (50, 6), (58, 47), (29, 12)]:
        tile.polygon(translated([(0, 0), (2, -1), (4, 0), (3, 2), (0, 2), (-2, 1)], x, y), MOSS[6])
        tile.mark(x, y, 2, MOSS[7])
    return tile.image


def outcrop():
    tile = Tile(STONE[4])
    faces = [
        ([(0, 3), (9, -3), (26, 0), (35, 10), (23, 19), (6, 16), (-4, 11)], 5),
        ([(26, 0), (45, -4), (55, 3), (62, 12), (45, 19), (35, 10)], 4),
        ([(6, 16), (23, 19), (35, 10), (45, 19), (44, 28), (28, 36), (12, 30)], 6),
        ([(45, 19), (62, 12), (70, 16), (76, 30), (62, 36), (44, 28)], 5),
        ([(12, 30), (28, 36), (20, 48), (7, 51), (-2, 46), (-2, 36)], 4),
        ([(28, 36), (44, 28), (62, 36), (61, 46), (43, 55), (32, 51), (20, 48)], 5),
        ([(7, 51), (20, 48), (32, 51), (43, 55), (45, 60), (26, 64), (9, 61)], 5),
        ([(43, 55), (61, 46), (71, 51), (73, 61), (64, 67), (55, 67), (45, 60)], 6),
    ]
    for points, tone in faces:
        tile.polygon(points, STONE[tone])
    facets = [
        ([(1, 5), (10, 0), (23, 2), (17, 6), (8, 9), (4, 12)], 6),
        ([(36, 5), (41, 1), (48, 0), (55, 5), (50, 8), (43, 8)], 5),
        ([(19, 21), (30, 17), (36, 14), (40, 18), (35, 24), (26, 27), (19, 29)], 7),
        ([(43, 25), (44, 27), (35, 33), (28, 35), (23, 33), (28, 31), (36, 29)], 5),
        ([(49, 21), (58, 17), (61, 14), (66, 17), (64, 21), (58, 24)], 6),
        ([(3, 37), (11, 32), (16, 34), (11, 38), (7, 40), (7, 44), (2, 43)], 5),
        ([(22, 45), (30, 40), (37, 39), (42, 41), (38, 46), (29, 49)], 4),
        ([(37, 35), (44, 31), (55, 36), (51, 39), (44, 38)], 6),
        ([(46, 49), (51, 46), (58, 44), (58, 47), (50, 52)], 6),
        ([(15, 54), (19, 51), (28, 54), (36, 55), (32, 59), (26, 61), (22, 58)], 6),
        ([(45, 55), (53, 51), (59, 52), (56, 56), (49, 60)], 7),
    ]
    for points, tone in facets:
        tile.polygon(points, STONE[tone])
    fissures = [
        [(-4, 11), (6, 16), (12, 30), (28, 36), (20, 48), (7, 51)],
        [(23, 19), (35, 10), (45, 19), (44, 28), (62, 36), (61, 46)],
        [(45, 60), (43, 55), (32, 51), (27, 49), (20, 48)],
        [(20, -8), (26, 0), (35, 10)], [(23, 19), (25, 24), (23, 27), (24, 31)],
        [(52, 34), (50, 38), (51, 41), (48, 44)], [(7, 51), (9, 61), (7, 66)],
    ]
    for points in fissures:
        tile.line(translated(points, 0, 1), STONE[6])
        tile.line(points, STONE[3])
    rng = Random(87)
    for _ in range(130):
        x, y = rng.randrange(64), rng.randrange(64)
        tone = tile.image.getpixel((x, y))
        if tone != tuple(bytes.fromhex(STONE[3][1:])):
            tile.mark(x, y, rng.choice((1, 1, 2, 3)), rng.choice(STONE[4:7]))
    for x, y in [(5, 22), (20, 47), (45, 19), (60, 9)]:
        tile.line(translated([(0, 0), (3, 1), (5, 1), (6, 2)], x, y), MOSS[5])
        tile.mark(x + 1, y - 1, 2, MOSS[6])
    return tile.image


def roofing_slates():
    tile = Tile(SLATE[4])
    rng = Random(13)
    rows = [(15, 17, 16, 16), (16, 14, 19, 15), (16, 16, 17, 15),
            (15, 14, 16, 19), (15, 17, 17, 15), (16, 15, 16, 17)]
    for x, y, w, h in courses(-3, (10, 11, 11, 10, 11, 11), rows, (0, -7, -1, 7, 0, 6)):
        right, bottom = x + w - 2, y + h - 2
        tone = rng.choice((5, 6, 6, 7))
        tile.polygon([(x, y), (right - 1, y), (right, y + 2), (right, bottom - 1),
                      (right - 2, bottom), (x + 1, bottom), (x, bottom - 1)], SLATE[tone])
        tile.line([(x, y + 2), (x, bottom - 2)], STONE[2])
        tile.mark(x + 2, bottom, w - 6, STONE[4 if tone < 7 else 5])
        tile.mark(x + 3, bottom + 1, w - 5, SLATE[3])
        for _ in range(6):
            tile.mark(rng.randint(x + 2, right - 3), rng.randint(y + 2, bottom - 1),
                      rng.randint(1, 3), rng.choice((SLATE[tone - 1], STONE[4])))
        if rng.random() < 0.35:
            start = rng.randint(x + 1, right - 6)
            tile.line([(start, bottom - 1), (start + 2, bottom), (start + 4, bottom),
                       (start + 6, bottom + 1)], MOSS[5])
            tile.mark(start + 2, bottom - 1, 2, MOSS[6])
    return tile.image


def rough_stone():
    tile = Tile(STONE[2])
    rng = Random(614)
    rows = [(12, 15, 8, 15, 14), (10, 11, 14, 12, 17), (16, 11, 13, 10, 14),
            (13, 9, 14, 13, 15), (8, 12, 16, 12, 16)]
    for x, y, w, h in courses(-5, (12, 14, 12, 12, 14), rows, (-5, 1, -3, 3, -5)):
        right, bottom = x + w - 2, y + h - 2
        tone = rng.choice((4, 4, 5, 5, 6))
        shoulder = rng.randint(2, 3)
        tile.polygon([(x, y + 4), (x + shoulder, y + 1), (right - 3, y),
                      (right, y + 3), (right, bottom - 2), (right - 2, bottom),
                      (x + 2, bottom - rng.randrange(2)), (x, bottom - 3)], STONE[tone])
        tile.line([(x + 1, y + 4), (x + shoulder, y + 2),
                   (right - 3, y + 1)], STONE[tone + 1])
        tile.mark(x + 2, bottom - 1, w - 5, STONE[tone - 1])
        for _ in range(5):
            tile.mark(rng.randint(x + 2, right - 2), rng.randint(y + 3, bottom - 2),
                      rng.choice((1, 1, 2)), STONE[tone + rng.choice((-1, 1))])
        if rng.random() < 0.2:
            tile.mark(x + 2, bottom + 1, w // 3, MOSS[5])
    return tile.image


WORN_PATCH = [(0, 4), (3, 4), (3, 1), (8, 1), (10, 0), (14, 2), (15, 5),
              (20, 5), (20, 7), (17, 8), (17, 11), (11, 11), (9, 14), (5, 13), (5, 9), (0, 8)]
RENDER_LOSS = [
    WORN_PATCH,
    [(0, 9), (3, 7), (3, 4), (7, 4), (9, 1), (12, 0), (11, 4), (17, 4),
     (18, 7), (20, 8), (17, 10), (13, 10), (14, 13), (9, 14), (7, 12), (3, 13)],
    [(0, 2), (4, 0), (8, 3), (11, 1), (15, 1), (16, 5), (19, 5), (20, 9),
     (17, 9), (16, 13), (13, 14), (9, 11), (8, 8), (4, 9), (3, 6), (0, 6)],
]


def plaster_tile(masonry):
    tile = Tile(STONE[7])
    tile.image.paste(material_field(64, 64, 613, [STONE[5], STONE[6], STONE[7],
                                                   STONE[7], WOOD[5], WOOD[6]]))
    mask = Tile(0, mode="L")
    for index, (x, y) in enumerate([(-6, 8), (32, 28), (48, 56), (9, 49)]):
        corners = translated(RENDER_LOSS[index % len(RENDER_LOSS)], x, y)
        tile.polygon(translated(corners, 0, 1), WOOD[5])
        mask.polygon(corners, 255)
        tile.line(translated([(3, 2), (8, 2), (10, 1), (13, 2)], x, y), WOOD[6])
    tile.image.paste(masonry, mask=mask.image)
    return tile.image


class Facade:
    def __init__(self, size, seed, colors):
        self.image = material_field(*size, seed, colors)
        self.draw = ImageDraw.Draw(self.image)
        self.glow = Image.new("RGB", size, BLACK)
        self.mask = ImageDraw.Draw(self.glow)
        self.seed = seed

    def beam(self, x, y, w, h, horizontal=False, aged=False):
        d = self.draw
        rng = Random(self.seed + x * 17 + y * 23)
        tones = WOOD[2:6] if aged else [WOOD[2], WOOD[3], WOOD[4], WOOD[5]]
        rect(d, x, y, w, h, tones[0])
        rect(d, x + 1, y + 1, w - 2, h - 2, tones[2])
        if horizontal:
            rect(d, x + 1, y + 1, w - 2, 1, tones[3])
            rect(d, x + 1, y + h - 2, w - 2, 1, tones[1])
        else:
            rect(d, x + 1, y + 1, 1, h - 2, tones[3])
            rect(d, x + w - 2, y + 1, 1, h - 2, tones[1])
        if min(w, h) < 5:
            return
        along, across = (w, h) if horizontal else (h, w)
        for _ in range(max(3, along * across // 42)):
            a = rng.randrange(2, along - 2)
            b = rng.randrange(2, across - 2)
            c = min(along - 2, a + rng.randint(1, 9))
            points = [(x + a, y + b), (x + c, y + b)] if horizontal else [
                (x + b, y + a), (x + b, y + c)]
            d.line(points, fill=rng.choice((tones[1], tones[3])))

    def diagonal(self, points, aged=False, width=9):
        base, mid, light = (WOOD[2], WOOD[3], WOOD[4]) if aged else (WOOD[2], WOOD[4], WOOD[5])
        self.draw.line(points, fill=base, width=width)
        self.draw.line(points, fill=mid, width=width - 3)
        self.draw.line(translated(points, 0, -1), fill=light, width=1)

    def bleed(self, points, color):
        self.draw.polygon(points, fill=color)
        self.mask.polygon(points, fill=color)

    def expose(self, x, y, w, h, stone, warm=False):
        outline = RENDER_LOSS[(x + y) % len(RENDER_LOSS)]
        shape = [(x + sx * w // 20, y + sy * h // 14) for sx, sy in outline]
        self.draw.polygon(translated(shape, 0, 1), fill=WOOD[5] if warm else STONE[5])
        mask = Image.new("L", self.image.size, 0)
        ImageDraw.Draw(mask).polygon(shape, fill=255)
        self.image.paste(stone, mask=mask)

    def window(self, x, y, w, h, columns, rows, lit=True):
        d = self.draw
        rect(d, x, y, w, h, WOOD[1])
        rect(d, x + 2, y + 2, w - 4, h - 4, WOOD[4])
        rect(d, x + 3, y + 3, w - 6, h - 6, WOOD[2])
        rect(d, x + 5, y + 5, w - 10, h - 10, WOOD[1])
        rng = Random(self.seed + x * 31 + y * 11)
        glass_w, glass_h = w - 12, h - 12
        for row in range(rows):
            for col in range(columns):
                gx = x + 6 + glass_w * col // columns
                gy = y + 6 + glass_h * row // rows
                pw = x + 6 + glass_w * (col + 1) // columns - gx - 2
                ph = y + 6 + glass_h * (row + 1) // rows - gy - 2
                if not lit:
                    rect(d, gx, gy, pw, ph, SLATE[2])
                    rect(d, gx + 1, gy + 1, pw - 1, ph - 2, SLATE[3])
                    continue
                dim = rng.random() < 0.25
                base, middle, bright = (
                    (LAMP[1], LAMP[2], LAMP[3]) if dim else (LAMP[2], LAMP[3], LAMP[4])
                )
                outer = [(gx, gy), (gx + pw - 1, gy), (gx + pw - 1, gy + ph - 1),
                         (gx, gy + ph - 1)]
                self.bleed(outer, base)
                offset = rng.choice((1, 2, 3, 4))
                nudge = rng.choice((-1, 0, 1))
                self.bleed(translated([(0, ph - 1), (0, offset + 2), (pw // 2, offset),
                                       (pw - 2, offset + nudge), (pw - 2, ph - 1)], gx, gy), middle)
                if pw >= 6:
                    lift = rng.choice((2, 3, 4))
                    self.bleed(translated([(1, ph - 2), (1, ph - 3), (pw // 2, ph - lift),
                                           (pw - 3, ph - lift), (pw - 3, ph - 2)], gx, gy), bright)
        self.beam(x - 4, y - 4, w + 8, 5, horizontal=True)
        self.beam(x - 4, y + h - 1, w + 8, 6, horizontal=True)

    def door(self, x, y, w, h, cottage=False):
        d = self.draw
        self.beam(x - 4, y, 6, h - 2)
        self.beam(x + w - 2, y, 6, h - 2)
        rect(d, x + 1, y + 2, w - 2, h - 4, WOOD[1])
        span = w - 8
        boards = 5 if cottage else 6
        for board in range(boards):
            left = x + 4 + span * board // boards
            right = x + 4 + span * (board + 1) // boards
            self.beam(left, y + 4, right - left + 1, h - 8)
        if cottage:
            self.beam(x + 5, y + 9, w - 10, 5, horizontal=True)
            self.beam(x + 5, y + h - 15, w - 10, 5, horizontal=True)
        else:
            self.beam(x + 4, y + 23, w - 8, 5, horizontal=True)
            self.beam(x + 4, y + h - 14, w - 8, 5, horizontal=True)
            for lx in (x + 6, x + w - 12):
                rect(d, lx, y + 25, 6, 2, STONE[2])
                rect(d, lx, y + h - 12, 6, 2, STONE[2])
        rect(d, x + w - 12, y + h // 2, 4, 7, WOOD[1])
        rect(d, x + w - 11, y + h // 2 + 2, 3, 2, LAMP[6])
        self.beam(x - 6, y - 4, w + 12, 6, horizontal=True)
        rect(d, x - 6, y + h - 3, w + 12, 3, STONE[6])
        rect(d, x - 5, y + h - 4, w + 10, 1, STONE[7])

    def lantern(self, x, y):
        d = self.draw
        d.line([(x, y - 6), (x, y - 3), (x - 3, y - 2)], fill=WOOD[1], width=2)
        d.polygon(translated([(-7, 1), (-3, -3), (3, -3), (7, 1), (5, 2),
                              (5, 13), (3, 15), (-3, 15), (-5, 13), (-5, 2)], x, y), fill=WOOD[1])
        rect(d, x - 4, y + 2, 9, 10, WOOD[4])
        self.bleed(translated([(-3, 2), (3, 2), (3, 11), (2, 12), (-2, 12), (-3, 11)], x, y), LAMP[2])
        self.bleed(translated([(-2, 3), (2, 3), (2, 10), (-2, 10)], x, y), LAMP[3])
        self.bleed(translated([(0, 4), (1, 7), (1, 10), (-1, 10), (-1, 7)], x, y), LAMP[5])
        rect(d, x - 2, y + 13, 5, 1, WOOD[5])


def tiling_fill(size, texture):
    fill = Image.new("RGB", size)
    for y in range(0, size[1], 64):
        for x in range(0, size[0], 64):
            fill.paste(texture, (x, y))
    return fill


def inn(size, masonry, side=False):
    face = Facade(size, 258 if side else 37,
                  [STONE[6], STONE[6], STONE[7], STONE[7], WOOD[5], STONE[7], WOOD[6]])
    w, h = size
    stone = tiling_fill(size, masonry)
    patches = (
        [(4, 18, 26, 18), (87, 52, 27, 25), (9, 96, 28, 25), (74, 152, 52, 28)]
        if side else
        [(12, 18, 28, 19), (86, 42, 25, 17), (129, 13, 32, 22), (191, 43, 26, 14),
         (276, 30, 40, 33), (12, 100, 23, 58), (88, 128, 22, 14), (112, 158, 25, 25),
         (194, 166, 22, 19), (282, 121, 32, 56), (200, 103, 25, 14)]
    )
    for x, y, pw, ph in patches:
        face.expose(x, y, pw, ph, stone, warm=True)
    face.image.paste(stone.crop((0, h - 12, w, h)), (0, h - 12))
    face.beam(0, 0, w, 9, horizontal=True)
    face.beam(0, 84, w, 11, horizontal=True)
    for x in ([3, 116] if side else [3, 107, 205, 308]):
        face.beam(x, 5, 9, 177)
    face.beam(0, 177, w, 5, horizontal=True)
    if side:
        face.diagonal([(10, 32), (34, 8)])
        face.diagonal([(117, 125), (88, 95)])
        face.window(49, 24, 31, 42, 2, 3)
        face.window(37, 112, 47, 48, 3, 3)
    else:
        face.beam(156, 8, 8, 77)
        for start, end in [((11, 32), (35, 8)), ((113, 84), (157, 40)),
                           ((207, 84), (163, 40)), ((308, 32), (285, 8)),
                           ((11, 119), (34, 95)), ((308, 119), (285, 95))]:
            face.diagonal([start, end])
        face.window(47, 22, 40, 47, 2, 3)
        face.window(232, 22, 40, 47, 2, 3)
        face.window(37, 112, 55, 52, 3, 3)
        face.window(228, 112, 55, 52, 3, 3)
        face.door(138, 124, 44, 68)
        face.lantern(160, 102)
    return face


def boarded_window(face, x, y, width, *, light=False, splintered=False):
    face.window(x, y, width, 44, 2, 2, lit=False)
    if splintered:
        face.diagonal([(x - 2, y + 8), (x + width, y + 15)], aged=True)
        face.diagonal([(x, y + 22), (x + width, y + 25)], width=11)
        face.draw.polygon(translated([(1, 32), (22, 32), (20, 34), (26, 35), (20, 36),
                                      (22, 39), (0, 38)], x, y), fill=WOOD[2])
        face.draw.line(translated([(2, 33), (17, 33), (19, 34)], x, y), fill=WOOD[5])
        face.diagonal([(x + width - 15, y + 36), (x + width - 1, y + 38)], aged=True, width=7)
        fasteners = [(3, 9), (width - 5, 14), (2, 22), (width - 3, 24), (3, 36), (width - 4, 37)]
    else:
        face.diagonal([(x + 1, y + 10), (x + width - 2, y + 6)], aged=True)
        face.diagonal([(x - 2, y + 24), (x + width, y + 20)], width=11)
        face.diagonal([(x + 1, y + 37), (x + width - 2, y + 34)], aged=True)
        fasteners = [(3, 10), (width - 5, 6), (2, 25), (width - 3, 20), (3, 37), (width - 4, 34)]
    for dx, dy in fasteners:
        rect(face.draw, x + dx, y + dy, 2, 2, WOOD[1])
        face.draw.point((x + dx, y + dy), fill=STONE[6])
    if light:
        for start, end, offset, color in [(12, 18, 29, LAMP[1]), (18, 23, 28, LAMP[1]),
                                          (23, 28, 27, LAMP[1]), (28, 34, 27, LAMP[0]),
                                          (19, 22, 28, LAMP[2])]:
            rect(face.draw, x + start, y + offset, end - start, 1, color)
            rect(face.mask, x + start, y + offset, end - start, 1, color)


def police_tape(face, x, y):
    d = face.draw
    d.polygon(translated([(-3, 0), (4, 0), (49, 24), (49, 29), (44, 28),
                          (-3, 5)], x, y), fill=LAMP[6])
    d.polygon(translated([(-3, 0), (3, 0), (49, 24), (49, 27),
                          (44, 26), (-3, 4)], x, y), fill=LAMP[7])
    for dx in (2, 11, 20, 29, 38):
        dy = (dx + 3) // 2 + 2
        d.line(translated([(dx, dy), (dx + 2, dy - 2)], x, y), fill=WOOD[2])
        d.line(translated([(dx + 2, dy + 1), (dx + 4, dy - 1)], x, y), fill=WOOD[2])


def cottage(size, masonry, side=False):
    face = Facade(size, 819 if side else 117,
                  [STONE[4], STONE[5], STONE[6], STONE[7], STONE[7], WOOD[5], STONE[7]])
    w, h = size
    stone = tiling_fill(size, masonry)
    breaks = (
        [(-7, 28, 30, 58), (72, 16, 38, 32), (15, 91, 47, 48), (82, 86, 30, 52)]
        if side else
        [(0, 13, 35, 38), (3, 82, 30, 49), (53, 19, 34, 23), (63, 91, 36, 50),
         (128, 20, 41, 25), (137, 98, 44, 36), (188, 17, 35, 63), (192, 92, 36, 36)]
    )
    for x, y, pw, ph in breaks:
        face.expose(x, y, pw, ph, stone)
    face.image.paste(stone.crop((0, h - 12, w, h)), (0, h - 12))
    for x in (0, w - 8):
        for index, y in enumerate(range(12, h - 9, 15)):
            rw = 10 if index % 2 else 8
            left = x if x == 0 else w - rw
            rect(face.draw, left, y, rw, 14, STONE[2])
            rect(face.draw, left, y, rw - 1, 12, STONE[5 + index % 2])
            rect(face.draw, left + 1, y, rw - 1, 1, STONE[7])
    cracks = (
        [[(30, 17), (27, 27), (29, 34), (24, 46), (25, 58), (18, 65)],
         [(25, 58), (32, 63), (34, 74)], [(78, 80), (84, 87), (79, 96), (82, 106), (77, 114)]]
        if side else
        [[(47, 11), (49, 19), (46, 25), (49, 33), (46, 39), (49, 44)],
         [(47, 32), (38, 35), (35, 43)], [(174, 18), (171, 23), (175, 30), (170, 40), (171, 50)],
         [(169, 107), (160, 109), (156, 117), (147, 121), (145, 129)],
         [(66, 93), (69, 101), (64, 111), (69, 114), (67, 123)],
         [(34, 102), (31, 109), (33, 115), (29, 120), (30, 130)]]
    )
    for points in cracks:
        face.draw.line(translated(points, 1, 0), fill=STONE[7])
        face.draw.line(points, fill=STONE[3])
    face.beam(0, 0, w, 9, horizontal=True)
    if side:
        boarded_window(face, 37, 46, 40, splintered=True)
    else:
        boarded_window(face, 26, 48, 42, splintered=True)
        boarded_window(face, 156, 47, 43, light=True)
        face.door(90, 76, 44, 68, cottage=True)
        police_tape(face, 88, 95)
    return face


def contact_sheet(textures, facades):
    """All art is shown at 4x native. Texture samples are repeated twice in both axes."""
    sheet = Image.new("RGB", (2264, 4920), SLATE[1])
    d = ImageDraw.Draw(sheet)
    title = ImageFont.load_default(size=40)
    section = ImageFont.load_default(size=26)
    label = ImageFont.load_default(size=22)
    d.text((48, 30), "Dusk   /   Harbour materials and facades", fill=LAMP[5], font=title)
    d.text((48, 96), "World textures    2 x 2 repeats at 4x native", fill=STONE[7], font=section)
    for index, (name, art) in enumerate(textures.items()):
        x = 48 + (index % 4) * 552
        y = 152 + (index // 4) * 573
        d.text((x, y), name, fill=LAMP[4], font=label)
        repeated = tiling_fill((128, 128), art)
        sheet.paste(repeated.resize((512, 512), Image.Resampling.NEAREST), (x, y + 36))
    d.text((48, 1887), "Facades and light masks    4x native", fill=STONE[7], font=section)
    positions = {
        "inn_front": (48, 1944), "inn_side": (1360, 1944),
        "inn_front_glow": (48, 2784), "inn_side_glow": (1360, 2784),
        "cottage_front": (48, 3624), "cottage_front_glow": (976, 3624),
        "cottage_side": (48, 4272),
    }
    for name, art in facades.items():
        x, y = positions[name]
        d.text((x, y), name, fill=LAMP[4], font=label)
        sheet.paste(art.resize((art.width * 4, art.height * 4), Image.Resampling.NEAREST),
                    (x, y + 36))
    sheet.save(WORK / "contact-sheet.png")


def main():
    regular, wet = paving()
    masonry = rough_stone()
    textures = {
        "cobbles": regular, "cobbles_wet": wet, "quay_wall": dressed_stone(),
        "steps": stair_risers(), "planks": pier_boards(), "grass": coastal_grass(),
        "rock": outcrop(), "slate_roof": roofing_slates(), "plaster_wall": plaster_tile(masonry),
        "stone_wall": masonry,
    }
    house = inn((320, 192), masonry)
    house_side = inn((128, 192), masonry, side=True)
    abandoned = cottage((224, 144), masonry)
    abandoned_side = cottage((112, 144), masonry, side=True)
    facades = {
        "inn_front": house.image, "inn_front_glow": house.glow,
        "inn_side": house_side.image, "inn_side_glow": house_side.glow,
        "cottage_front": abandoned.image, "cottage_front_glow": abandoned.glow,
        "cottage_side": abandoned_side.image,
    }
    for folder, assets in (("textures", textures), ("facades", facades)):
        (FINAL / folder).mkdir(parents=True, exist_ok=True)
        for name, art in assets.items():
            art.save(FINAL / folder / f"{name}.png", optimize=True)
    contact_sheet(textures, facades)


if __name__ == "__main__":
    main()
