"""Draw the Dusk harbour props on the native pixel grid and assemble a 4x sheet."""

from pathlib import Path
import re

from PIL import Image, ImageDraw, ImageFont


WORK = Path(__file__).resolve().parent
ROOT = WORK.parents[2]
OUTPUT = ROOT / "game/art/world/props"
PALETTE = ROOT / "art/palette/master_palette.txt"


def material_ramps():
    ramps = []
    for block in PALETTE.read_text().split("\n\n"):
        ramp = [line for line in block.splitlines() if re.fullmatch(r"#[0-9A-Fa-f]{6}", line)]
        ramps.append(dict(enumerate(ramp, start=1)))
    return ramps


INK, STONE, VERGE, WOOD, SEA, LAMP = material_ramps()


def canvas(width, height):
    image = Image.new("RGBA", (width, height))
    return image, ImageDraw.Draw(image)


def poly(draw, color, *points):
    draw.polygon(points, fill=color)


def stroke(draw, color, *points):
    draw.line(points, fill=color)


def rect(draw, color, x1, y1, x2, y2):
    draw.rectangle((x1, y1, x2, y2), fill=color)


def flecks(draw, color, *points):
    draw.point(points, fill=color)


def barrel():
    image, d = canvas(32, 32)
    poly(d, WOOD[1], (4, 4), (8, 2), (22, 2), (27, 4), (29, 11), (29, 24),
         (26, 29), (22, 31), (9, 31), (4, 29), (2, 24), (2, 12))
    poly(d, WOOD[5], (5, 5), (9, 4), (23, 4), (26, 6), (28, 13), (28, 23),
         (25, 28), (21, 30), (10, 30), (5, 28), (3, 23), (3, 13))
    poly(d, WOOD[6], (7, 7), (12, 7), (11, 17), (12, 28), (7, 27), (5, 22), (5, 14))
    poly(d, WOOD[6], (16, 8), (20, 8), (21, 17), (20, 28), (16, 29))
    poly(d, WOOD[4], (25, 7), (27, 9), (28, 13), (28, 23), (25, 28), (22, 29),
         (24, 22), (24, 14))
    for seam in (
        [(8, 8), (6, 16), (6, 23), (8, 28)],
        [(12, 8), (11, 16), (11, 22), (12, 29)],
        [(16, 8), (16, 29)],
        [(20, 8), (21, 16), (21, 23), (20, 29)],
        [(24, 8), (26, 16), (26, 22), (24, 28)],
    ):
        stroke(d, WOOD[3], *seam)
    stroke(d, WOOD[7], (8, 15), (8, 19))
    stroke(d, WOOD[7], (13, 17), (13, 22))
    stroke(d, WOOD[4], (18, 14), (18, 16), (17, 17), (18, 19), (18, 21))
    flecks(d, WOOD[4], (9, 20), (14, 16), (23, 18))

    # Bent iron hoops follow the curve of the staves.
    poly(d, STONE[1], (3, 9), (7, 11), (12, 12), (21, 12), (27, 10), (28, 9),
         (29, 13), (26, 15), (21, 16), (11, 16), (5, 15), (2, 13))
    stroke(d, STONE[5], (3, 10), (7, 12), (12, 13), (21, 13), (26, 11), (28, 11))
    stroke(d, STONE[3], (3, 12), (7, 14), (12, 15), (21, 15), (28, 12))
    flecks(d, STONE[7], (6, 13), (21, 14), (26, 12))
    poly(d, STONE[1], (2, 22), (6, 24), (11, 25), (22, 25), (27, 23), (29, 22),
         (29, 25), (26, 28), (21, 29), (10, 29), (5, 28), (2, 26))
    stroke(d, STONE[5], (3, 23), (7, 25), (11, 26), (22, 26), (28, 23))
    stroke(d, STONE[3], (3, 25), (7, 27), (11, 28), (21, 28), (27, 26))
    flecks(d, STONE[7], (6, 25), (12, 27), (23, 26))

    # The lid is a shallow oval with a raised end-grain rim.
    poly(d, WOOD[3], (4, 4), (8, 2), (13, 1), (20, 1), (26, 3), (28, 5),
         (27, 8), (22, 10), (11, 10), (6, 9), (3, 7))
    poly(d, WOOD[7], (5, 4), (9, 2), (13, 1), (20, 1), (25, 3), (27, 5),
         (25, 7), (20, 9), (11, 9), (6, 7), (4, 6))
    poly(d, WOOD[5], (7, 4), (12, 3), (22, 3), (25, 5), (22, 7), (11, 8), (6, 6))
    stroke(d, WOOD[4], (8, 5), (12, 6), (20, 6), (24, 5))
    stroke(d, WOOD[6], (10, 4), (18, 4))
    stroke(d, WOOD[6], (10, 7), (15, 7))
    stroke(d, WOOD[8], (5, 5), (7, 7), (11, 8))
    rect(d, WOOD[3], 18, 5, 19, 5)
    return image


def barrels(single):
    image, d = canvas(64, 40)
    # A reclaimed cask with a greyer lid and longer staves.
    rear = single.resize((31, 34), Image.Resampling.NEAREST)
    recolor = {WOOD[7]: WOOD[6], WOOD[6]: WOOD[5], WOOD[5]: WOOD[4], STONE[5]: SEA[6]}
    pixels = {(*bytes.fromhex(before[1:]), 255): (*bytes.fromhex(after[1:]), 255)
              for before, after in recolor.items()}
    rear.putdata([pixels.get(pixel, pixel) for pixel in rear.getdata()])
    image.alpha_composite(rear, (30, 0))
    image.alpha_composite(single, (3, 8))
    # Rope resting against the second cask and curled on the ground.
    stroke(d, WOOD[2], (31, 33), (35, 34), (40, 34), (43, 36), (42, 38),
           (37, 39), (32, 38), (32, 36), (36, 35), (42, 35), (47, 37), (54, 36))
    stroke(d, VERGE[7], (32, 33), (36, 34), (40, 34), (42, 36), (41, 37),
           (37, 38), (33, 37), (34, 36), (41, 35), (47, 36), (53, 35))
    flecks(d, WOOD[7], (34, 34), (40, 34), (37, 38), (47, 36), (51, 35))
    return image


def crate(draw, x, y, width, height, depth):
    """Draw a slatted crate with mortised corners and a diagonal face brace."""
    def p(color, *points):
        poly(draw, color, *((x + a, y + b) for a, b in points))

    def s(color, *points):
        stroke(draw, color, *((x + a, y + b) for a, b in points))

    top = 6
    face = width - depth - 1
    bottom = height - 1
    p(WOOD[1], (0, top), (depth, 0), (width - 1, 0), (width - 1, bottom - top),
      (face, bottom), (0, bottom))
    p(WOOD[5], (1, top + 1), (face - 1, top + 1), (face - 1, bottom - 1), (1, bottom - 1))
    p(WOOD[4], (face + 1, top + 1), (width - 2, 2), (width - 2, bottom - top - 1),
      (face + 1, bottom - 2))
    p(WOOD[7], (2, top - 1), (depth, 1), (width - 3, 1), (face, top - 1))
    for row in range(top + 4, bottom - 2, 5):
        s(WOOD[3], (2, row), (face - 2, row))
        s(WOOD[2], (face + 2, row - 1), (width - 3, row - top))
        s(WOOD[6], (4, row + 1), (face - 4, row + 1))
    for row in (2, 4):
        s(WOOD[5], (depth + 1 - row, row), (width - 5 - row, row))
    p(WOOD[4], (2, top + 1), (5, top + 1), (face - 2, bottom - 4), (face - 2, bottom - 1))
    p(WOOD[6], (3, top + 1), (6, top + 1), (face - 2, bottom - 5), (face - 2, bottom - 3))
    s(WOOD[7], (4, top + 2), (face - 4, bottom - 6))
    p(WOOD[6], (1, top + 1), (3, top + 1), (3, bottom - 1), (1, bottom - 1))
    p(WOOD[6], (face - 3, top + 1), (face - 1, top + 1), (face - 1, bottom - 1),
      (face - 3, bottom - 1))
    s(WOOD[7], (1, top + 1), (face - 1, top + 1))
    s(WOOD[5], (face + 1, top + 1), (face + 1, bottom - 2))
    s(WOOD[5], (width - 2, 2), (width - 2, bottom - top - 1))
    s(WOOD[4], (2, bottom - 2), (face - 2, bottom - 2))
    flecks(draw, WOOD[2], (x + 2, y + top + 2), (x + 2, y + bottom - 3),
           (x + face - 2, y + top + 2), (x + face - 2, y + bottom - 3),
           (x + width - 2, y + bottom - top - 3))


def crates():
    image, d = canvas(64, 48)
    crate(d, 25, 17, 36, 31, 10)
    crate(d, 26, 2, 32, 25, 9)
    crate(d, 2, 26, 30, 22, 8)
    stroke(d, WOOD[7], (7, 38), (11, 38))
    flecks(d, WOOD[3], (12, 34), (13, 34), (17, 44), (39, 43), (44, 32),
           (42, 13), (46, 19), (53, 32))
    return image


def fishing_net():
    image, d = canvas(48, 40)
    crate(d, 11, 3, 34, 34, 10)

    # The mesh is open. The darker strands tuck under the exposed crossing knots.
    rows = [
        [(10, 8), (15, 6), (21, 5), (27, 5), (33, 6), (39, 8)],
        [(9, 13), (12, 12), (18, 11), (24, 11), (30, 11), (36, 12), (40, 14)],
        [(7, 19), (13, 18), (19, 17), (26, 16), (32, 16), (39, 19)],
        [(6, 25), (9, 24), (16, 23), (22, 22), (29, 21), (35, 22), (38, 24)],
        [(4, 30), (11, 29), (17, 28), (24, 27), (30, 27), (36, 29)],
        [(3, 35), (7, 35), (13, 34), (20, 34), (26, 33), (32, 32), (35, 32)],
        [(2, 37), (8, 39), (15, 39), (21, 38), (28, 37), (34, 35)],
    ]
    for index, (row, following) in enumerate(zip(rows, rows[1:])):
        for column, tip in enumerate(row):
            left = column - index % 2
            for neighbor in (left, left + 1):
                if 0 <= neighbor < len(following):
                    end = following[neighbor]
                    if index < 4 and neighbor == left:
                        stroke(d, WOOD[3], (tip[0], tip[1] + 1), (end[0], end[1] + 1))
                    stroke(d, VERGE[7] if neighbor == left else VERGE[8], tip, end)
    for row in rows:
        flecks(d, WOOD[7], *row)
    stroke(d, WOOD[8], (10, 8), (15, 6), (22, 4), (29, 5), (35, 6), (39, 8))
    stroke(d, WOOD[6], (39, 8), (41, 12), (39, 19), (38, 25), (35, 30), (34, 35))
    stroke(d, WOOD[7], (10, 8), (9, 13), (7, 19), (6, 25), (4, 30), (2, 36), (6, 38),
           (12, 39), (21, 38), (27, 37), (34, 35))
    # Three cork floats and the knot at the loose end.
    for x, y in ((11, 7), (23, 5), (38, 9)):
        rect(d, WOOD[3], x - 1, y - 1, x + 2, y + 1)
        rect(d, LAMP[2], x, y - 1, x + 1, y)
        flecks(d, WOOD[8], (x, y - 1))
    stroke(d, VERGE[8], (34, 35), (38, 36), (41, 35), (42, 37), (40, 38), (37, 38))
    return image


GLYPHS = {
    "T": ("111", "010", "010", "010", "010"),
    "D": ("110", "101", "101", "101", "110"),
    "L": ("100", "100", "100", "100", "111"),
    "a": ("000", "011", "001", "111", "111"),
    "d": ("001", "001", "011", "101", "011"),
    "e": ("000", "111", "111", "100", "111"),
    "h": ("100", "100", "110", "101", "101"),
    "n": ("000", "110", "101", "101", "101"),
    "o": ("000", "010", "101", "101", "010"),
    "r": ("000", "011", "100", "100", "100"),
    "t": ("010", "111", "010", "010", "011"),
    "w": ("000", "101", "101", "111", "010"),
}


def lettering(draw, word, center, y):
    x = center - (len(word) * 4 - 1) // 2
    for letter in word:
        for row, glyph in enumerate(GLYPHS[letter]):
            for column, pixel in enumerate(glyph):
                if pixel == "1":
                    flecks(draw, LAMP[5], (x + column, y + row))
        x += 4


def inn_sign():
    image, d = canvas(48, 80)
    poly(d, WOOD[1], (4, 6), (6, 4), (9, 4), (12, 7), (12, 77), (10, 79), (4, 79),
         (3, 77), (3, 9))
    rect(d, WOOD[5], 4, 8, 8, 78)
    rect(d, WOOD[3], 9, 8, 11, 77)
    stroke(d, WOOD[7], (4, 7), (6, 5), (9, 5), (10, 6))
    stroke(d, WOOD[6], (5, 8), (5, 42), (6, 51), (5, 63), (5, 75))
    stroke(d, WOOD[4], (7, 13), (7, 32), (6, 38))
    stroke(d, WOOD[4], (7, 58), (7, 75))
    rect(d, STONE[2], 3, 74, 11, 76)
    stroke(d, STONE[6], (4, 74), (8, 74))

    poly(d, WOOD[1], (1, 10), (5, 8), (42, 8), (46, 10), (45, 15), (1, 15))
    rect(d, WOOD[5], 2, 10, 44, 13)
    stroke(d, WOOD[7], (5, 9), (42, 9), (44, 10))
    stroke(d, WOOD[4], (8, 12), (28, 12), (33, 11), (42, 11))
    poly(d, WOOD[1], (10, 23), (21, 14), (27, 14), (11, 28))
    poly(d, WOOD[5], (11, 23), (22, 14), (24, 14), (11, 26))
    flecks(d, STONE[7], (6, 11), (10, 18), (28, 11), (43, 11))

    for x in (17, 37):
        rect(d, STONE[2], x, 15, x + 1, 32)
        for y in range(16, 31, 3):
            flecks(d, STONE[6], (x, y))

    # The framed board is hung facing the quay.
    poly(d, WOOD[1], (15, 30), (20, 28), (34, 28), (40, 30), (44, 34), (44, 58),
         (41, 61), (13, 61), (10, 58), (10, 35))
    poly(d, WOOD[6], (16, 31), (21, 29), (34, 29), (39, 31), (42, 34), (42, 57),
         (40, 59), (14, 59), (11, 57), (11, 35))
    poly(d, WOOD[3], (17, 32), (22, 30), (33, 30), (39, 32), (41, 35), (41, 56),
         (39, 58), (15, 58), (12, 56), (12, 36))
    stroke(d, WOOD[5], (13, 42), (17, 42), (19, 41), (23, 41))
    stroke(d, WOOD[5], (32, 50), (40, 50))
    stroke(d, WOOD[7], (14, 33), (17, 31), (21, 30))
    flecks(d, LAMP[7], (14, 54), (39, 54), (26, 33))
    lettering(d, "The", 27, 35)
    lettering(d, "Drowned", 27, 43)
    lettering(d, "Lantern", 27, 51)

    # A small copper lamp hangs on the end of the crossarm.
    stroke(d, STONE[2], (44, 13), (44, 18))
    poly(d, STONE[1], (43, 17), (45, 17), (47, 20), (46, 25), (45, 27),
         (41, 27), (39, 25), (39, 20))
    poly(d, WOOD[5], (40, 20), (43, 18), (45, 19), (46, 20))
    rect(d, LAMP[3], 40, 21, 45, 24)
    rect(d, LAMP[5], 41, 21, 42, 24)
    stroke(d, LAMP[2], (44, 21), (44, 25))
    stroke(d, WOOD[6], (40, 25), (45, 25))
    return image


def lamp_post():
    image, d = canvas(24, 112)
    poly(d, STONE[1], (9, 108), (9, 99), (10, 95), (10, 34), (11, 30), (13, 30),
         (14, 34), (14, 95), (15, 99), (15, 107), (18, 109), (18, 111), (6, 111),
         (6, 109))
    rect(d, SEA[6], 11, 35, 12, 98)
    stroke(d, SEA[7], (11, 40), (11, 68))
    stroke(d, STONE[5], (11, 75), (11, 95))
    stroke(d, SEA[5], (13, 38), (13, 97))
    poly(d, SEA[5], (10, 99), (14, 99), (14, 107), (16, 109), (8, 109), (10, 107))
    stroke(d, SEA[7], (11, 99), (11, 106))
    stroke(d, STONE[6], (8, 109), (16, 109))
    for y in (36, 39, 94, 98, 105):
        rect(d, STONE[2], 9, y, 15, y + 1)
        stroke(d, STONE[5], (10, y), (13, y))
    # The mounting foot is a cast receiver for four panes.
    poly(d, STONE[1], (3, 12), (4, 10), (6, 9), (8, 6), (10, 5), (10, 2), (12, 0),
         (14, 2), (14, 5), (18, 7), (19, 10), (21, 12), (21, 15), (19, 16), (18, 28),
         (16, 31), (14, 31), (14, 34), (10, 34), (10, 32), (7, 31), (6, 28),
         (5, 16), (3, 15))
    poly(d, SEA[6], (6, 11), (9, 7), (12, 6), (16, 8), (18, 11), (20, 12),
         (4, 12))
    stroke(d, STONE[7], (6, 11), (9, 8), (12, 7))
    stroke(d, SEA[5], (13, 7), (15, 9), (16, 11))
    stroke(d, STONE[5], (4, 13), (20, 13))
    flecks(d, STONE[7], (11, 3), (12, 1))
    poly(d, LAMP[2], (6, 15), (18, 15), (17, 26), (16, 28), (8, 28), (7, 26))
    poly(d, LAMP[4], (7, 16), (13, 16), (13, 25), (12, 27), (9, 27), (8, 25))
    poly(d, LAMP[3], (14, 16), (17, 16), (16, 26), (14, 27))
    poly(d, LAMP[5], (9, 20), (10, 18), (11, 20), (11, 24), (9, 24))
    stroke(d, LAMP[6], (10, 21), (10, 23))
    stroke(d, WOOD[3], (13, 15), (13, 27))
    stroke(d, WOOD[5], (14, 15), (14, 26))
    stroke(d, WOOD[4], (7, 24), (17, 24))
    flecks(d, LAMP[4], (15, 20), (16, 19))
    stroke(d, SEA[7], (7, 29), (17, 29))
    stroke(d, STONE[5], (10, 31), (14, 31))
    return image


def bollard():
    image, d = canvas(16, 24)
    poly(d, STONE[1], (4, 19), (5, 15), (5, 10), (2, 9), (1, 6), (2, 4),
         (5, 2), (11, 2), (14, 4), (14, 7), (12, 10), (11, 10), (10, 16),
         (11, 19), (14, 20), (15, 22), (13, 23), (2, 23), (0, 22), (1, 20))
    poly(d, SEA[6], (5, 8), (11, 7), (10, 13), (10, 17), (12, 20), (6, 21),
         (3, 20), (5, 18))
    stroke(d, SEA[8], (6, 10), (6, 16), (5, 18))
    stroke(d, SEA[5], (9, 10), (9, 17), (10, 19))
    poly(d, STONE[5], (2, 5), (5, 3), (11, 3), (13, 4), (12, 6), (9, 7), (4, 7))
    stroke(d, STONE[7], (3, 5), (5, 4), (9, 4))
    stroke(d, SEA[5], (3, 7), (5, 8), (10, 8), (13, 6))
    poly(d, SEA[5], (2, 20), (6, 21), (11, 20), (13, 20), (14, 21), (12, 22),
         (3, 22), (1, 21))
    stroke(d, STONE[6], (2, 21), (5, 22), (10, 22))
    flecks(d, LAMP[1], (3, 6), (9, 5), (7, 11), (9, 17), (6, 19), (12, 21))
    return image


def boat():
    image, d = canvas(112, 48)

    # The raised keel runs from the hooked stem to a blunt transom.
    poly(d, WOOD[1], (1, 33), (6, 26), (14, 23), (24, 17), (36, 11), (48, 7),
         (60, 4), (73, 3), (76, 1), (89, 2), (91, 5), (101, 7), (105, 11),
         (108, 25), (110, 32), (106, 36), (96, 38), (81, 42), (62, 46), (51, 47),
         (31, 47), (20, 45), (10, 42), (2, 38))
    poly(d, WOOD[6], (5, 32), (16, 25), (29, 17), (44, 11), (61, 6), (76, 5),
         (91, 7), (101, 10), (104, 15), (99, 21), (82, 24), (62, 28), (38, 33),
         (13, 36))
    poly(d, WOOD[7], (13, 27), (26, 19), (45, 11), (62, 6), (78, 5), (91, 7),
         (100, 10), (90, 11), (76, 9), (63, 10), (46, 14), (29, 20), (16, 28))
    poly(d, WOOD[5], (6, 32), (19, 28), (38, 22), (56, 17), (73, 13), (89, 13),
         (100, 14), (103, 17), (103, 28), (95, 34), (80, 39), (63, 43), (50, 45),
         (29, 45), (16, 43), (7, 40))
    poly(d, SEA[5], (5, 36), (15, 38), (31, 39), (51, 38), (72, 35), (90, 30),
         (103, 25), (104, 30), (96, 35), (79, 39), (60, 43), (46, 45), (29, 45),
         (16, 43), (8, 40))
    poly(d, WOOD[3], (99, 10), (103, 11), (106, 23), (109, 32), (105, 34),
         (99, 32), (100, 25))
    poly(d, WOOD[5], (100, 11), (102, 12), (105, 25), (107, 31), (104, 32),
         (102, 27))
    stroke(d, WOOD[7], (100, 12), (102, 20), (104, 28))
    stroke(d, WOOD[4], (101, 21), (105, 23))
    stroke(d, WOOD[4], (102, 29), (107, 30))
    flecks(d, STONE[7], (103, 24), (104, 30))

    # Three overlapping clinker strakes catch light on their upper edges.
    strakes = [
        (WOOD[4], WOOD[7], [(7, 32), (20, 27), (38, 21), (54, 17), (70, 13),
                            (84, 12), (98, 13)]),
        (WOOD[3], WOOD[6], [(5, 35), (18, 33), (34, 30), (53, 25), (71, 21),
                            (87, 19), (100, 16)]),
        (SEA[3], WOOD[6], [(6, 38), (18, 38), (34, 36), (53, 32), (73, 28),
                           (88, 24), (101, 20)]),
        (SEA[3], SEA[7], [(8, 40), (19, 42), (36, 41), (55, 38), (74, 34),
                          (91, 29), (102, 25)]),
    ]
    for shadow, rim, edge in strakes:
        stroke(d, shadow, *edge)
        stroke(d, rim, *((x, y - 1) for x, y in edge))

    stroke(d, WOOD[4], (23, 25), (30, 23), (34, 23), (41, 21))
    stroke(d, WOOD[6], (41, 24), (47, 22), (57, 20))
    stroke(d, WOOD[4], (64, 18), (69, 17), (74, 17), (80, 15))
    stroke(d, WOOD[3], (77, 22), (81, 21), (84, 18), (87, 17))
    stroke(d, WOOD[6], (23, 35), (27, 34), (30, 34))
    stroke(d, WOOD[3], (44, 37), (48, 37), (50, 35), (54, 34))
    stroke(d, SEA[8], (59, 39), (67, 37), (70, 37))
    stroke(d, STONE[4], (21, 43), (25, 43), (29, 44), (43, 43))
    flecks(d, WOOD[3], (17, 29), (20, 28), (31, 30), (48, 19), (63, 23),
           (80, 28), (92, 23), (91, 14), (53, 14), (37, 17))
    flecks(d, STONE[7], (9, 36), (15, 39), (17, 40), (22, 41), (58, 38),
           (87, 31), (93, 30))
    flecks(d, VERGE[7], (12, 39), (16, 40), (21, 41), (24, 42), (60, 38), (88, 31))

    poly(d, WOOD[4], (3, 33), (12, 26), (25, 19), (35, 14), (46, 10),
         (62, 5), (73, 4), (76, 2), (88, 3), (91, 6), (80, 5), (62, 8),
         (47, 12), (36, 16), (25, 21), (14, 27), (7, 33), (5, 37), (3, 36))
    stroke(d, WOOD[8], (6, 31), (13, 26), (25, 19), (36, 13), (47, 9),
           (63, 5), (75, 4), (77, 2), (86, 3))
    stroke(d, WOOD[2], (74, 5), (76, 4), (81, 4))
    return image


def fence():
    image, d = canvas(64, 32)
    poly(d, WOOD[2], (2, 11), (37, 9), (51, 10), (60, 13), (56, 14), (60, 17),
         (47, 16), (38, 15), (2, 17))
    poly(d, WOOD[5], (2, 12), (37, 10), (48, 11), (56, 13), (53, 14),
         (48, 14), (38, 13), (2, 15))
    stroke(d, WOOD[6], (3, 12), (35, 10), (48, 11), (54, 13))
    poly(d, WOOD[2], (1, 23), (29, 22), (44, 23), (51, 27), (42, 26),
         (39, 28), (27, 27), (1, 29))
    poly(d, WOOD[4], (2, 24), (30, 23), (43, 24), (46, 26), (34, 25), (2, 27))
    stroke(d, WOOD[6], (2, 24), (28, 23), (41, 24))

    # Each picket has a front plane, cut edge, grain, and dark nail heads.
    pickets = [
        ((4, 31), (2, 8), (4, 3), (8, 1), (11, 5), (12, 30), (10, 31)),
        ((15, 30), (15, 10), (17, 5), (20, 4), (24, 7), (23, 29), (21, 30)),
        ((25, 31), (27, 13), (31, 15), (32, 12), (35, 16), (33, 30), (31, 31)),
        ((37, 30), (37, 6), (41, 2), (44, 3), (46, 7), (44, 30), (41, 31)),
        ((48, 30), (53, 9), (56, 7), (57, 9), (62, 9), (56, 30), (54, 31)),
    ]
    for index, points in enumerate(pickets):
        a, b, c, tip, e, f, g = points
        poly(d, WOOD[1], *points)
        poly(d, WOOD[5], (a[0] + 1, a[1] - 1), (b[0] + 1, b[1]),
             (c[0], c[1] + 1), (tip[0], tip[1] + 1), (e[0] - 1, e[1]),
             (f[0] - 1, f[1] - 1), (g[0], g[1] - 1))
        stroke(d, WOOD[3], (e[0] - 1, e[1] + 1), (f[0] - 1, f[1] - 1))
        stroke(d, WOOD[7], (b[0] + 1, b[1]), (c[0], c[1] + 1), (tip[0], tip[1] + 1))
        stroke(d, WOOD[6], (b[0] + 2, b[1] + 2), (a[0] + 2, a[1] - 3))
        if index != 2:
            flecks(d, STONE[1], (b[0] + 3, 13), (a[0] + 3, 25))
        flecks(d, WOOD[4], (a[0] + 3, 28), (b[0] + 3, 21))
    flecks(d, WOOD[8], (28, 14), (31, 15), (32, 13), (57, 10), (58, 10))
    return image


def rock():
    image, d = canvas(32, 24)
    poly(d, STONE[1], (0, 17), (3, 11), (6, 10), (9, 4), (15, 1), (21, 2),
         (25, 5), (27, 9), (30, 13), (31, 18), (28, 22), (20, 23), (8, 23),
         (3, 22))
    poly(d, STONE[5], (3, 15), (7, 11), (11, 5), (16, 2), (21, 3), (24, 6),
         (26, 10), (21, 13), (13, 14), (9, 20), (4, 20))
    poly(d, STONE[7], (7, 12), (11, 5), (16, 2), (21, 3), (23, 6), (19, 9),
         (13, 8), (10, 12))
    poly(d, STONE[6], (4, 15), (9, 12), (12, 9), (19, 10), (21, 12), (15, 13),
         (12, 16), (8, 18), (5, 18))
    poly(d, STONE[3], (14, 14), (20, 13), (25, 9), (29, 13), (30, 17),
         (27, 21), (20, 22), (11, 22), (10, 20))
    poly(d, STONE[4], (14, 16), (21, 14), (26, 11), (28, 13), (29, 17),
         (26, 19), (23, 18), (17, 20), (12, 19))
    stroke(d, STONE[8], (11, 6), (16, 3), (19, 3))
    stroke(d, STONE[8], (5, 15), (8, 13), (10, 13))
    stroke(d, STONE[2], (23, 7), (22, 10), (18, 12), (16, 14), (16, 16))
    stroke(d, STONE[2], (25, 15), (26, 17), (25, 19), (25, 21))
    stroke(d, STONE[6], (16, 17), (19, 16), (22, 16))
    poly(d, VERGE[5], (2, 18), (4, 16), (7, 17), (9, 17), (8, 20), (5, 21), (3, 20))
    flecks(d, VERGE[7], (3, 18), (4, 17), (7, 18), (6, 19), (15, 9), (16, 9),
           (17, 8), (26, 13))
    flecks(d, STONE[4], (14, 7), (17, 5), (20, 6), (10, 14), (7, 16))
    return image


def gorse():
    image, d = canvas(48, 32)

    # Narrow stems support the spread of wind-pruned shoots.
    for bough in (
        [(24, 31), (20, 23), (12, 15), (7, 9)],
        [(27, 31), (28, 22), (34, 15), (39, 6)],
        [(21, 31), (15, 26), (10, 24), (4, 20)],
        [(30, 31), (35, 27), (42, 23), (45, 19)],
    ):
        stroke(d, WOOD[3], *bough)
    poly(d, VERGE[2], (1, 24), (4, 20), (3, 15), (7, 16), (6, 11), (5, 7),
         (11, 10), (12, 7), (17, 12), (18, 4), (20, 5), (23, 1), (24, 5),
         (27, 4), (29, 10), (33, 6), (36, 7), (40, 3), (39, 10), (43, 8),
         (42, 14), (45, 13), (44, 18), (47, 19), (46, 24), (42, 27), (36, 29),
         (29, 30), (24, 29), (16, 30), (9, 29), (4, 29))
    shoots = [
        ((24, 24), (18, 19), (13, 14), (11, 10), (7, 8)),
        ((25, 26), (24, 18), (20, 12), (20, 7), (23, 3)),
        ((26, 24), (29, 19), (31, 12), (37, 9), (39, 5)),
        ((28, 27), (34, 23), (40, 19), (42, 15), (42, 10)),
        ((20, 26), (14, 24), (8, 20), (5, 16)),
        ((32, 27), (38, 25), (43, 23), (46, 20)),
        ((14, 28), (9, 26), (5, 25), (3, 24)),
        ((22, 22), (21, 17), (25, 10), (27, 6)),
        ((34, 20), (36, 16), (40, 13)),
    ]
    for branch in shoots:
        stroke(d, VERGE[5], *branch)
        for x, y in branch[1:]:
            stroke(d, VERGE[4], (x - 2, y + 1), (x - 1, y), (x + 1, y))
            flecks(d, VERGE[6], (x, y), (x + 1, y - 1))
    for cluster in (
        [(9, 15), (7, 12), (7, 10)],
        [(16, 18), (14, 16), (14, 13)],
        [(18, 20), (17, 16), (18, 13)],
        [(22, 15), (20, 10), (21, 8)],
        [(26, 18), (26, 14), (27, 11)],
        [(32, 15), (31, 11), (33, 8)],
        [(35, 15), (37, 12), (39, 10)],
        [(39, 20), (43, 17), (44, 14)],
        [(34, 24), (39, 24), (42, 22)],
        [(13, 24), (10, 20), (7, 19)],
        [(18, 27), (17, 24), (15, 22)],
        [(28, 25), (31, 23), (33, 18)],
    ):
        stroke(d, VERGE[4], *cluster)
        stroke(d, VERGE[7], *cluster[-2:])
    # Individual gold flowers are clustered at the tips of the thorny shoots.
    for x, y in ((8, 10), (12, 10), (13, 14), (18, 11), (22, 6), (25, 8), (28, 10),
                 (32, 10), (37, 9), (40, 8), (41, 13), (44, 17), (34, 17),
                 (8, 19), (13, 22), (27, 16), (38, 21)):
        flecks(d, LAMP[7], (x, y + 1), (x - 1, y))
        flecks(d, LAMP[8], (x, y))
    flecks(d, LAMP[4], (8, 9), (22, 5), (28, 10), (37, 8), (41, 13), (13, 22), (38, 21))
    stroke(d, WOOD[4], (24, 31), (23, 28), (21, 26))
    stroke(d, WOOD[4], (27, 31), (29, 28), (31, 26))
    return image


def contact_sheet(sprites):
    sheet = Image.new("RGB", (1104, 872), "#252630")
    d = ImageDraw.Draw(sheet)
    title = ImageFont.load_default(size=27)
    subtitle = ImageFont.load_default(size=14)
    label = ImageFont.load_default(size=18)
    size = ImageFont.load_default(size=13)
    d.text((38, 23), "DUSK / HARBOUR PROPS", font=title, fill="#F3E5CC")
    d.text((39, 57), "BATCH B   /   4x SIZE   /   32 TEXELS PER METRE",
           font=subtitle, fill="#DBB795")

    def panel(name, left, top, width, height):
        sprite = sprites[name]
        d.rounded_rectangle((left, top, left + width, top + height), radius=8,
                            fill="#353643", outline="#54566F")
        d.text((left + 14, top + 8), name, font=label, fill="#F3E5CC")
        d.text((left + width - 12, top + 11), f"{sprite.width} x {sprite.height}",
               font=size, fill="#D0C2C5", anchor="ra")
        view = sprite.resize((sprite.width * 4, sprite.height * 4), Image.Resampling.NEAREST)
        sheet.paste(view, (left + (width - view.width) // 2, top + height - view.height - 12), view)

    panel("lamp_post", 38, 88, 172, 504)
    panel("inn_sign", 222, 88, 220, 372)
    panel("barrel", 222, 472, 220, 180)
    panel("barrels", 454, 88, 284, 214)
    panel("crates", 750, 88, 316, 244)
    panel("net", 454, 314, 284, 212)
    panel("fence", 750, 344, 316, 180)
    panel("rock_small", 38, 604, 172, 148)
    panel("boat", 454, 538, 462, 244)
    panel("bollard", 928, 538, 138, 148)
    panel("bush", 222, 664, 220, 184)
    sheet.save(WORK / "props_contact_4x.png", optimize=True)


def main():
    single = barrel()
    sprites = {
        "barrel": single,
        "barrels": barrels(single),
        "crates": crates(),
        "net": fishing_net(),
        "inn_sign": inn_sign(),
        "lamp_post": lamp_post(),
        "bollard": bollard(),
        "boat": boat(),
        "fence": fence(),
        "rock_small": rock(),
        "bush": gorse(),
    }
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, sprite in sprites.items():
        sprite.save(OUTPUT / f"{name}.png", optimize=True)
    contact_sheet(sprites)


if __name__ == "__main__":
    main()
