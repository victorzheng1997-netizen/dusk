"""Native-pixel drawings and contact sheet for Dusk harbour batch C.

Run with Python 3 and Pillow. Coordinates are authored in sprite pixels.
The three directional rigs keep their fixed ground line as limbs move.
"""

from pathlib import Path
import re

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
WORK = Path(__file__).resolve().parent
FINAL = ROOT / "game/art/world/chars"
DIRECTIONS = ("down", "up", "right")
POSES = (None, 0, 1, 2, 3)

with (ROOT / "art/palette/master_palette.txt").open() as palette_file:
    colors = [line.strip() for line in palette_file if re.fullmatch(r"#[0-9a-fA-F]{6}", line.strip())]

ink, blue_black, blue_deep, blue_dark, blue_shade, blue_mid, blue, blue_light = colors[:8]
slate_dark, slate_seam, slate, slate_light, slate_top, _, _, _ = colors[8:16]
timber_ink, leather_dark, leather_shade, leather, coat_base, coat_light, sand, skin_light = colors[24:32]
_, ochre, flame, _, cream_shadow, cream, hatband, _ = colors[40:48]


class Drawing:
    def __init__(self, size):
        self.image = Image.new("RGBA", (size, size))
        self.pen = ImageDraw.Draw(self.image)
        self.offset = (0, 0)

    def shifted(self, points):
        dx, dy = self.offset
        return [(x + dx, y + dy) for x, y in points]

    def shape(self, fill, points, outline=None):
        self.pen.polygon(self.shifted(points), fill=fill, outline=outline)

    def line(self, fill, points):
        self.pen.line(self.shifted(points), fill=fill)

    def dot(self, fill, x, y):
        self.pen.point(self.shifted([(x, y)])[0], fill=fill)


def rook_leg(s, hip, knee, heel, toe, near):
    shoe = blue_shade if near else blue_dark
    cloth = leather_shade if near else leather_dark
    edge = timber_ink
    hx, hy = hip
    kx, ky = knee
    fx, fy = heel
    s.shape(cloth, [
        (hx - 3, hy), (hx + 3, hy), (kx + 3, ky), (fx + 2, fy - 3),
        (fx - 2, fy - 2), (kx - 2, ky + 1), (hx - 3, hy + 5),
    ], edge)
    s.line(leather if near else leather_shade, [(hx - 1, hy + 3), (kx, ky), (fx, fy - 4)])
    left, right = min(fx - 2, toe), max(fx + 2, toe)
    s.shape(shoe, [
        (fx - 2, fy - 5), (fx + 2, fy - 5), (fx + 2, fy - 2),
        (right, fy - 2), (right, fy - 1), (right - 1, fy),
        (left + 1, fy), (left, fy - 1), (fx - 2, fy - 3),
    ], ink)
    s.line(slate if near else blue_mid, [(fx - 1, fy - 4), (fx + 1, fy - 4)])
    if toe > fx + 2:
        s.line(blue_mid, [(fx + 2, fy - 2), (toe - 1, fy - 2)])


def rook_bent_sleeve(s, shoulder, elbow, wrist, near):
    x, y = shoulder
    ex, ey = elbow
    wx, wy = wrist
    s.shape(coat_base if near else leather, [
        (x - 3, y), (x + 3, y), (ex + 3, ey), (wx + 2, wy + 1),
        (wx - 2, wy + 2), (ex - 3, ey + 1), (x - 3, y + 4),
    ], leather_dark)
    s.line(coat_light if near else coat_base, [(x - 1, y + 2), (ex - 1, ey), (wx - 1, wy)])
    s.line(leather_shade, [(wx - 1, wy), (wx + 2, wy - 1)])
    s.shape(sand if near else coat_light, [
        (wx - 1, wy + 1), (wx + 1, wy), (wx + 2, wy + 1),
        (wx + 2, wy + 3), (wx, wy + 4), (wx - 2, wy + 3),
    ], leather_dark)
    s.dot(skin_light if near else sand, wx, wy + 2)


def rook_hat(s, direction):
    if direction == "right":
        s.shape(coat_base, [
            (19, 14), (20, 12), (24, 11), (26, 7), (28, 6), (32, 6),
            (35, 5), (38, 7), (39, 11), (43, 12), (45, 13), (45, 15),
            (40, 17), (28, 18), (22, 17), (19, 16),
        ], timber_ink)
        s.shape(coat_light, [(26, 11), (28, 7), (31, 7), (35, 6), (37, 7),
                             (37, 8), (33, 8), (30, 9), (28, 11)])
        s.shape(blue_deep, [(25, 11), (31, 10), (38, 10), (39, 12), (32, 12), (24, 14)])
        s.line(coat_light, [(21, 14), (26, 14), (33, 12), (41, 12), (43, 13)])
        s.line(leather_shade, [(23, 16), (28, 17), (36, 16), (42, 15)])
    else:
        s.shape(coat_base, [
            (19, 14), (21, 12), (24, 11), (25, 8), (27, 6), (32, 6),
            (36, 5), (39, 7), (40, 11), (43, 12), (45, 14), (44, 16),
            (40, 17), (33, 18), (24, 17), (20, 16),
        ], timber_ink)
        s.shape(coat_light, [(25, 11), (27, 7), (32, 7), (36, 6), (38, 7),
                             (36, 8), (32, 8), (28, 9), (27, 11)])
        s.shape(blue_deep, [(25, 11), (31, 10), (38, 10), (40, 12), (33, 13), (26, 13), (24, 12)])
        if direction == "down":
            s.line(coat_light, [(21, 14), (25, 13), (31, 14), (40, 13), (43, 14)])
            s.line(leather_shade, [(22, 16), (31, 17), (41, 16)])
        else:
            s.line(coat_light, [(22, 13), (27, 14), (34, 14), (41, 13)])
            s.line(leather_shade, [(21, 15), (26, 16), (34, 17), (42, 15)])


def rook_front_back(s, direction, frame):
    front = direction == "down"
    # Each contact exchanges the planted boot. Passing poses lift the trailing heel.
    left, right, body_y, arms, hem = {
        None: ((27, 60), (36, 60), 0, (0, 0), 0),
        0: ((26, 60), (37, 55), 0, (-2, 2), -1),
        1: ((28, 60), (34, 56), -1, (-1, 1), 0),
        2: ((26, 55), (38, 60), 0, (2, -2), 1),
        3: ((30, 56), (36, 60), -1, (1, -1), 0),
    }[frame]
    if not front:
        # The lifted boot travelling away is higher in the picture.
        lx, ly = left
        rx, ry = right
        left, right = (lx, 60 if ly < ry else ry), (rx, 60 if ry < ly else ly)
        arms = -arms[0], -arms[1]
    for is_right, (fx, fy) in sorted(enumerate((left, right)), key=lambda leg: leg[1][1]):
        x = 36 if is_right else 28
        rook_leg(s, (x, 43), ((x + fx) // 2, 51), (fx, fy), fx + (3 if is_right else -3), fy == 60)

    s.offset = (0, body_y)
    s.shape(coat_base, [
        (27, 21), (37, 21), (41, 24), (43, 31), (41, 38), (42 + hem, 45),
        (43 + hem, 49), (41 + hem, 51), (35, 52), (32, 50), (29, 52),
        (23 + hem, 51), (21 + hem, 49), (23, 42), (23, 35), (21, 31),
        (22, 26),
    ], timber_ink)
    s.shape(leather, [(39, 24), (41, 26), (42, 31), (40, 37), (40, 43),
                     (42 + hem, 49), (39 + hem, 50), (35, 51), (35, 46), (37, 39)])
    s.shape(coat_light, [(24, 27), (28, 24), (30, 25), (27, 31), (26, 39), (24, 45), (24, 35)])
    s.line(leather_shade, [(24 + hem, 49), (27, 50), (30, 50)])
    s.line(leather_shade, [(36, 50), (40 + hem, 49)])
    for side, swing in zip((-1, 1), arms):
        shoulder = (32 + side * 8, 28)
        elbow = (32 + side * (10 + abs(swing)), 35 + swing)
        wrist = (32 + side * (10 + abs(swing) // 2), 41 + swing)
        rook_bent_sleeve(s, shoulder, elbow, wrist, swing >= 0)

    if front:
        s.shape(blue_dark, [(26, 21), (29, 21), (37, 22), (38, 26), (36, 31),
                           (35, 41), (33, 43), (31, 41), (31, 32), (27, 29), (25, 25)], blue_deep)
        s.shape(blue_light, [(26, 23), (28, 22), (36, 24), (36, 26), (33, 27), (27, 25)])
        s.line(blue_mid, [(31, 27), (34, 29), (33, 34), (33, 39)])
        s.shape(coat_light, [(24, 24), (26, 22), (28, 26), (30, 29), (27, 31), (29, 34), (25, 32)], leather)
        s.shape(coat_light, [(37, 22), (40, 25), (39, 30), (36, 34), (35, 31), (37, 28), (36, 26)], leather)
        s.line(leather_shade, [(30, 37), (31, 43), (31, 48)])
        s.line(leather_shade, [(27, 39), (26, 42)])
        s.line(leather_dark, [(37, 39), (38, 41)])
        s.dot(hatband, 33, 45)
        s.dot(hatband, 33, 48)
        s.shape(sand, [(25, 15), (29, 14), (37, 15), (39, 17), (38, 21),
                       (35, 23), (30, 23), (27, 22), (25, 19)], leather_dark)
        s.shape(skin_light, [(28, 17), (32, 16), (36, 17), (37, 20), (34, 22), (30, 21)])
        s.line(leather_dark, [(26, 17), (28, 18), (28, 19)])
        s.line(leather_dark, [(38, 17), (37, 18), (37, 19)])
        s.line(leather, [(29, 18), (31, 18)])
        s.line(leather, [(34, 18), (36, 18)])
        s.dot(timber_ink, 30, 19)
        s.dot(timber_ink, 35, 19)
        s.dot(sand, 33, 20)
        s.line(coat_light, [(32, 22), (34, 22)])
    else:
        s.shape(blue_deep, [(25, 15), (37, 15), (39, 18), (38, 21), (36, 23),
                           (30, 23), (26, 21)], timber_ink)
        s.line(blue_shade, [(28, 18), (29, 20), (34, 21), (36, 19)])
        s.dot(sand, 25, 18)
        s.dot(sand, 39, 18)
        s.shape(blue_dark, [(26, 21), (30, 22), (36, 22), (38, 20), (39, 24),
                           (35, 27), (29, 27), (25, 24)], blue_deep)
        s.line(blue_light, [(26, 23), (30, 25), (35, 24), (37, 23)])
        s.shape(coat_light, [(25, 24), (30, 27), (35, 27), (40, 24), (40, 27),
                            (36, 29), (33, 28), (29, 29), (24, 27)], leather)
        s.line(leather, [(32, 30), (32, 38), (33, 46), (32, 49)])
        s.line(leather_shade, [(25, 36), (29, 37), (36, 37), (39, 36)])
        s.line(coat_light, [(27, 35), (36, 35)])
        s.dot(hatband, 35, 36)
    rook_hat(s, direction)


def rook_profile(s, frame):
    far, near, body_y, swing, hem = {
        None: (((33, 52), (33, 57), 36), ((29, 53), (30, 60), 34), 0, 0, 0),
        0: (((27, 51), (22, 56), 25), ((35, 51), (41, 60), 45), 0, -5, -2),
        1: (((32, 51), (34, 55), 37), ((32, 52), (30, 60), 34), -1, -2, -1),
        2: (((36, 51), (41, 57), 45), ((24, 51), (21, 60), 24), 0, 5, -2),
        3: (((30, 51), (29, 57), 33), ((35, 52), (36, 60), 40), -1, 2, 1),
    }[frame]
    for is_near, (knee, heel, toe) in enumerate((far, near)):
        rook_leg(s, (32 if is_near else 34, 43), knee, heel, toe, is_near)

    s.offset = (0, body_y)
    rook_bent_sleeve(s, (33, 27), (34 - swing, 34), (34 - swing, 38), False)
    s.shape(coat_base, [
        (28, 22), (34, 22), (37, 24), (38, 30), (37, 37), (39, 46),
        (37, 49), (32, 50), (28 + hem, 51), (23 + hem, 50), (21 + hem, 48),
        (24, 41), (25, 35), (25, 30), (26, 26),
    ], timber_ink)
    s.shape(leather, [(32, 31), (35, 29), (37, 33), (36, 38), (38, 46), (37, 48),
                     (32, 49), (30, 46), (31, 41)])
    s.shape(coat_light, [(27, 28), (30, 27), (32, 29), (29, 34), (28, 40),
                         (25 + hem, 47), (23 + hem, 48), (25, 41)])
    s.line(leather_shade, [(24 + hem, 49), (28 + hem, 50), (33, 48)])
    s.line(leather_shade, [(33, 37), (35, 38), (37, 38)])
    s.line(leather_shade, [(33, 41), (32, 45), (33, 47)])
    s.shape(blue_dark, [(29, 21), (35, 21), (38, 24), (37, 28), (36, 33),
                       (33, 32), (33, 28), (29, 25)], blue_deep)
    s.line(blue_light, [(30, 23), (33, 24), (36, 25)])
    s.line(blue_mid, [(35, 27), (35, 30)])
    s.shape(coat_light, [(26, 24), (28, 22), (31, 26), (34, 28), (31, 30), (30, 33), (27, 29)], leather)
    rook_bent_sleeve(s, (29, 29), (28 + swing // 2, 35), (29 + swing, 41 - abs(swing) // 2), True)
    s.shape(sand, [(25, 15), (36, 14), (39, 16), (39, 18), (41, 19), (41, 20),
                   (39, 20), (38, 23), (34, 23), (30, 21), (27, 21), (25, 19)], timber_ink)
    s.shape(skin_light, [(35, 17), (38, 17), (38, 19), (39, 20), (38, 21), (36, 22),
                         (33, 21), (32, 19)])
    s.shape(blue_deep, [(24, 16), (30, 15), (34, 16), (32, 18), (33, 20), (31, 20),
                       (30, 22), (27, 21), (26, 19), (24, 19)])
    s.dot(coat_light, 31, 19)
    s.dot(blue_black, 37, 18)
    s.dot(coat_light, 38, 21)
    rook_hat(s, "right")


def draw_rook(direction, pose):
    s = Drawing(64)
    if direction == "right":
        rook_profile(s, pose)
    else:
        rook_front_back(s, direction, pose)
    return s.image


def wick_leg(s, root, joint, heel, toe, near):
    x, y = root
    jx, jy = joint
    hx, hy = heel
    left, right = min(hx - 2, toe), max(hx + 2, toe)
    s.shape(slate_light if near else blue, [
        (x - 2, y), (x + 2, y), (jx + 1, jy - 1), (jx + 1, jy + 1),
        (hx + 1, hy - 2), (right, hy - 2), (right, hy - 1),
        (right - 1, hy), (left + 1, hy), (left, hy - 1),
        (hx - 1, hy - 3), (jx - 1, jy + 1), (x - 2, y + 3),
    ], blue_black)
    s.line(slate_top if near else slate, [(x, y + 2), (jx, jy), (hx, hy - 2)])
    s.dot(slate_light if near else blue_mid, right - 1, hy - 1)


def wick_flame(s, x, y, lean):
    s.shape(ochre, [(x + lean, y - 4), (x + lean, y - 3), (x + 1, y - 2),
                    (x + 1, y), (x, y + 1), (x - 1, y), (x - 2, y - 1),
                    (x - 1, y - 2)])
    s.shape(flame, [(x, y - 3), (x + 1, y - 1), (x, y), (x - 1, y)])
    s.dot(cream, x, y - 1)


def wick_tail_profile(s, sway, lean):
    tip = 4 + sway
    lift = abs(sway)
    s.shape(blue, [
        (18, 28), (18, 31), (15, 34), (10, 35 - lift), (7 + sway, 33 - lift),
        (4 + sway, 30 - lift), (tip - 2, 27 - lift), (tip - 2, 24 - lift),
        (tip, 21 - lift), (tip, 23 - lift), (tip + 2, 26 - lift),
        (tip + 4, 27 - lift), (tip + 5, 27 - lift), (tip + 5, 28 - lift),
        (11, 29 - lift), (11, 28 - lift), (14, 29), (16, 28),
    ], blue_black)
    s.shape(slate_light, [(tip - 1, 25 - lift), (tip + 1, 27 - lift),
                          (tip + 4, 28 - lift), (12, 30 - lift), (16, 29),
                          (15, 31), (11, 32), (tip + 3, 31 - lift), (tip, 28 - lift)])
    s.line(blue_shade, [(7 + sway, 32 - lift), (10, 34 - lift), (13, 33), (16, 31)])
    s.line(slate_top, [(tip, 26 - lift), (tip + 2, 28 - lift), (tip + 4, 29 - lift)])
    s.line(timber_ink, [(tip - 1, 23 - lift), (tip, 21 - lift), (tip, 20 - lift)])
    wick_flame(s, tip, 19 - lift, lean)


def wick_tail_end_view(s, sway, lean, rump):
    tip = 35 + sway
    s.shape(blue, [
        (24, rump + 1), (28, rump + 1), (32, rump - 1), (35, rump - 4),
        (tip + 1, rump - 9), (tip + 1, 21), (tip, 18), (tip, 16),
        (tip - 1, 18), (tip - 1, 21), (tip - 2, 24), (tip - 3, 26),
        (31, rump - 7), (31, rump - 6), (28, rump - 4), (24, rump - 3),
    ], blue_black)
    s.shape(slate_light, [(26, rump - 2), (29, rump - 3), (33, rump - 6),
                          (tip - 1, rump - 10), (tip - 1, rump - 7),
                          (tip - 2, rump - 5), (31, rump - 2), (27, rump)])
    s.line(slate_top, [(28, rump - 3), (31, rump - 5), (tip - 2, rump - 8)])
    s.line(timber_ink, [(tip, 19), (tip, 16), (tip, 15)])
    wick_flame(s, tip, 14, lean)


def wick_profile(s, frame):
    # Profile legs are listed in paint order. Diagonal pairs share a phase.
    legs, body_y, sway, lean = {
        None: ([(20, 37, 20, 41, 22), (32, 36, 32, 41, 34),
                (17, 37, 16, 44, 18), (29, 37, 29, 44, 31)], 0, 0, 0),
        0: ([(22, 36, 24, 41, 27), (28, 36, 25, 39, 28),
             (16, 38, 12, 44, 15), (32, 36, 35, 44, 38)], 0, -1, -1),
        1: ([(20, 36, 18, 39, 21), (33, 35, 35, 40, 38),
             (18, 37, 20, 44, 23), (28, 37, 27, 44, 30)], -1, 0, -1),
        2: ([(17, 37, 14, 41, 17), (34, 36, 37, 41, 40),
             (20, 35, 21, 44, 23), (27, 37, 25, 44, 28)], 0, 1, 1),
        3: ([(19, 36, 20, 41, 23), (31, 36, 31, 41, 34),
             (17, 35, 15, 44, 18), (34, 35, 36, 40, 39)], -1, 0, 1),
    }[frame]
    s.offset = (0, body_y)
    wick_tail_profile(s, sway, lean)
    s.offset = (0, 0)
    for index, (kx, ky, fx, fy, toe) in enumerate(legs[:2]):
        x = (19, 32)[index]
        wick_leg(s, (x, 31 + body_y), (kx, ky), (fx, fy), toe, False)
    s.offset = (0, body_y)
    # Lean torso with a raised neck, deep breast and tucked flank.
    s.shape(slate_light, [
        (16, 25), (20, 24), (25, 25), (27, 23), (28, 19), (30, 17),
        (34, 18), (37, 22), (36, 27), (34, 30), (33, 33), (29, 35),
        (25, 33), (21, 33), (19, 35), (15, 33), (14, 30), (14, 27),
    ], blue_black)
    s.shape(blue, [(15, 29), (18, 28), (22, 29), (24, 31), (29, 32), (33, 31),
                   (32, 33), (29, 34), (25, 32), (21, 32), (18, 34), (16, 32)])
    s.line(slate_top, [(16, 26), (19, 25), (23, 25), (25, 26), (27, 25)])
    s.shape(cream, [(34, 21), (36, 23), (35, 27), (33, 30), (33, 32), (31, 32),
                    (30, 34), (29, 32), (29, 29), (31, 27), (30, 27), (32, 24)])
    s.shape(cream_shadow, [(34, 21), (35, 22), (33, 26), (33, 28),
                           (31, 30), (31, 32), (30, 33), (30, 30), (32, 27)])
    s.line(cream_shadow, [(21, 31), (23, 31), (25, 32)])
    s.offset = (0, 0)
    for index, (kx, ky, fx, fy, toe) in enumerate(legs[2:]):
        x = (17, 29)[index]
        wick_leg(s, (x, 32 + body_y), (kx, ky), (fx, fy), toe, True)
    s.offset = (0, body_y)
    s.shape(slate_light, [(17, 28), (20, 29), (21, 31), (20, 34), (18, 36),
                          (17, 34), (15, 33), (15, 30)])
    s.line(blue_mid, [(20, 31), (20, 33), (18, 36)])
    s.line(slate_top, [(16, 30), (16, 32), (17, 33)])
    s.line(slate, [(28, 32), (29, 35)])
    s.dot(slate_top, 29, 33)

    # The far ear peeks out below the jaw. The near ear overlaps the neck.
    s.shape(blue_shade, [(35, 12), (38, 13), (39, 16), (38, 21), (38, 24),
                         (37, 27), (35, 25), (35, 21)], blue_black)
    s.line(blue, [(38, 16), (37, 21), (37, 24)])
    s.shape(slate_light, [(27, 16), (28, 13), (30, 11), (33, 10), (35, 9),
                          (35, 10), (38, 11), (40, 13), (41, 16), (41, 18),
                          (44, 19), (45, 20), (44, 22), (42, 23), (39, 23),
                          (36, 22), (32, 22), (29, 20)], blue_black)
    s.line(slate_top, [(29, 14), (31, 12), (34, 11), (36, 11), (38, 12)])
    s.shape(cream, [(37, 17), (39, 17), (40, 18), (41, 19), (43, 19),
                    (44, 20), (43, 22), (40, 22), (39, 21), (37, 21)])
    s.line(cream_shadow, [(39, 22), (42, 22), (43, 21)])
    s.line(blue_black, [(36, 16), (37, 17), (39, 16)])
    s.dot(skin_light, 38, 17)
    s.dot(blue_black, 37, 18)
    s.line(timber_ink, [(44, 20), (43, 20)])
    s.dot(coat_light, 44, 21)
    s.shape(slate_light, [(30, 13), (32, 14), (34, 17), (34, 21), (33, 25),
                          (32, 27), (30, 28), (29, 26), (28, 23), (28, 18)], blue_black)
    s.shape(blue, [(32, 16), (33, 18), (33, 22), (32, 25), (30, 27),
                   (30, 23), (31, 20), (31, 17)])
    s.line(slate_top, [(30, 15), (29, 18), (29, 22)])


def wick_front_back(s, direction, frame):
    front = direction == "down"
    feet, body_y, sway, lean = {
        None: ((18, 42, 30, 42, 21, 44, 27, 44), 0, 0, 0),
        0: ((18, 42, 29, 39, 20, 40, 28, 44), 0, -1, -1),
        1: ((19, 40, 30, 42, 22, 43, 27, 44), -1, 0, -1),
        2: ((19, 39, 30, 42, 20, 44, 28, 40), 0, 1, 1),
        3: ((18, 42, 29, 40, 21, 44, 26, 43), -1, 0, 1),
    }[frame]
    if not front:
        feet = {
            None: (20, 41, 28, 41, 19, 44, 29, 44),
            0: (20, 39, 28, 41, 18, 44, 28, 40),
            1: (21, 41, 27, 40, 20, 44, 29, 42),
            2: (20, 41, 28, 39, 20, 40, 30, 44),
            3: (21, 40, 27, 41, 19, 42, 28, 44),
        }[frame]

    if front:
        s.offset = (0, body_y)
        wick_tail_end_view(s, sway, lean, 31)
    s.offset = (0, 0)
    for index, (fx, fy) in enumerate(zip(feet[:4:2], feet[1:4:2])):
        x = (19, 29)[index]
        wick_leg(s, (x, 31 + body_y), (x, 36), (fx, fy), fx, False)
    s.offset = (0, body_y)
    s.shape(slate_light, [(20, 21), (28, 21), (30, 25), (32, 31), (32, 34),
                          (30, 38), (27, 39), (23, 37), (20, 39), (17, 37),
                          (16, 34), (17, 29)], blue_black)
    s.shape(blue, [(18, 28), (20, 31), (21, 35), (21, 37), (19, 38), (17, 35), (17, 32)])
    s.shape(blue, [(29, 25), (31, 31), (31, 34), (29, 37), (27, 38), (27, 35), (29, 32)])
    s.offset = (0, 0)
    for index, (fx, fy) in enumerate(zip(feet[4::2], feet[5::2])):
        x = (21, 27)[index]
        wick_leg(s, (x, 33 + body_y), ((x + fx) // 2, 37), (fx, fy), fx, True)

    s.offset = (0, body_y)
    if front:
        s.shape(cream, [(19, 22), (22, 21), (28, 21), (29, 24), (28, 28),
                        (27, 31), (25, 32), (24, 36), (22, 33), (21, 30), (20, 31), (19, 27)])
        s.shape(cream_shadow, [(19, 23), (21, 23), (22, 25), (25, 25), (27, 23),
                               (28, 24), (26, 27), (23, 28), (22, 31), (21, 30), (20, 30)])
        s.line(cream_shadow, [(24, 32), (24, 34)])
    else:
        s.shape(blue, [(18, 32), (20, 34), (23, 35), (27, 35), (30, 33), (31, 35),
                       (29, 38), (26, 38), (24, 37), (21, 38), (18, 36)])
        s.line(slate_top, [(22, 24), (23, 29), (23, 32)])
        s.line(slate, [(19, 33), (20, 35), (21, 37)])
        s.line(slate, [(28, 32), (27, 34), (27, 36)])
        wick_tail_end_view(s, sway, lean, 34)

    # Long ears narrow to a point in both directions.
    for side in (-1, 1):
        def ear(points):
            return [(24 + side * x, y) for x, y in points]

        s.shape(slate_light, ear([(5, 13), (8, 15), (10, 19), (11, 23), (10, 26),
                                  (8, 29), (7, 28), (6, 25), (5, 21), (4, 17)]), blue_black)
        s.shape(blue, ear([(7, 16), (8, 18), (10, 22), (10, 24), (8, 27), (7, 24), (7, 20)]))
        s.line(slate_top if side == -1 else slate, ear([(8, 16), (9, 19), (10, 22)]))

    s.shape(slate_light, [(16, 16), (17, 13), (20, 11), (23, 10), (25, 9),
                          (25, 10), (29, 11), (31, 13), (32, 16), (31, 20),
                          (29, 22), (27, 23), (21, 23), (18, 21), (16, 19)], blue_black)
    s.shape(slate_top, [(17, 16), (18, 14), (20, 12), (24, 11), (27, 11),
                        (25, 12), (22, 12), (20, 14), (19, 16)])
    if front:
        s.shape(cream, [(18, 18), (21, 19), (23, 18), (26, 18), (28, 19), (30, 18),
                        (30, 20), (27, 21), (26, 23), (22, 23), (21, 21), (18, 20)])
        s.line(blue_black, [(18, 17), (19, 17), (21, 16)])
        s.line(blue_black, [(27, 16), (29, 17), (30, 17)])
        s.dot(skin_light, 20, 17)
        s.dot(skin_light, 28, 17)
        s.dot(blue_deep, 21, 18)
        s.dot(blue_deep, 27, 18)
        s.line(timber_ink, [(23, 20), (25, 20)])
        s.line(cream_shadow, [(24, 21), (24, 22), (26, 22)])
    else:
        s.shape(blue, [(17, 17), (20, 19), (23, 20), (26, 20), (29, 19), (31, 17),
                       (30, 20), (27, 23), (21, 23), (18, 21)])
        s.line(slate_top, [(20, 15), (23, 14), (27, 14)])
        s.line(slate, [(22, 18), (24, 19), (28, 18)])
        s.line(blue_shade, [(20, 21), (23, 22), (27, 22), (29, 21)])


def draw_wick(direction, pose):
    s = Drawing(48)
    if direction == "right":
        wick_profile(s, pose)
    else:
        wick_front_back(s, direction, pose)
    return s.image


def contact_sheet(frames):
    scale = 4
    panel = 103 * scale
    header = 98
    row = 296
    margin = 32
    sheet = Image.new("RGB", (2 * margin + panel * len(POSES), header + row * len(DIRECTIONS) + 28), blue_black)
    pen = ImageDraw.Draw(sheet)
    font = ImageFont.load_default
    pen.text((margin, 21), "Harbour characters", font=font(27), fill=cream)
    pen.text((margin, 56), "Rook and mature Wick at 4x native scale", font=font(16), fill=coat_light)
    titles = ("Idle", "Contact 1", "Passing 1", "Contact 2", "Passing 2")
    for index, direction in enumerate(DIRECTIONS):
        y = header + index * row
        pen.text((margin, y - 8), direction.title(), font=font(19), fill=cream)
        for column, pose in enumerate(POSES):
            x = margin + column * panel
            pen.rectangle((x, y + 21, x + panel - 8, y + row - 13), fill=slate_dark)
            ground = y + 267
            pen.line((x + 24, ground + 1, x + panel - 32, ground + 1), fill=slate_seam)
            for name, left, foot in (("rook", 3, 60), ("wick", 194, 44)):
                sprite = frames[name, direction, pose]
                large = sprite.resize((sprite.width * scale, sprite.height * scale), Image.Resampling.NEAREST)
                sheet.paste(large, (x + left, ground - (foot + 1) * scale + 1), large)
            pen.text((x + 10, y + 30), titles[column], font=font(15), fill=cream_shadow)
    sheet.save(WORK / "contact_sheet_4x.png", optimize=True)


def main():
    frames = {}
    for name, draw in (("rook", draw_rook), ("wick", draw_wick)):
        target = FINAL / name
        target.mkdir(parents=True, exist_ok=True)
        for direction in DIRECTIONS:
            for pose in POSES:
                sprite = draw(direction, pose)
                filename = f"idle_{direction}_0" if pose is None else f"walk_{direction}_{pose}"
                sprite.save(target / f"{filename}.png", optimize=True)
                frames[name, direction, pose] = sprite
    contact_sheet(frames)


if __name__ == "__main__":
    main()
