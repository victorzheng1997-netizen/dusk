import numpy as np
from PIL import Image
OL = (32, 32, 48)
HI = (232, 236, 248)
F = {'0': (122, 40, 16), '1': (216, 96, 28), '2': (244, 160, 48), '3': (255, 240, 160)}
FLAME = [".1..",
         ".12.",
         "1231",
         "1331",
         ".221",
         "..0."]

def put(a, x, y, c):
    a[y, x, :3] = c
    a[y, x, 3] = 255

def flame(a, left, top):
    pts = []
    for j, row in enumerate(FLAME):
        for i, ch in enumerate(row):
            if ch != '.':
                put(a, left + i, top + j, F[ch]); pts.append((left + i, top + j))
    # dark-ember rim where the flame meets empty space
    for x, y in pts:
        for dx, dy in ((1, 0), (-1, 0), (0, -1)):
            xx, yy = x + dx, y + dy
            if a[yy, xx, 3] == 0:
                put(a, xx, yy, F['0'])

def eyes(a, specs, lid=True):
    for (x, y) in specs:
        for dx in (0, 1):
            for dy in (0, 1):
                put(a, x + dx, y + dy, OL)
        put(a, x, y, HI)
        if lid:
            for dx in (-1, 0, 1, 2):
                put(a, x + dx, y - 1, OL)

def darkest(a):
    op = a[a[:, :, 3] > 0][:, :3].astype(int)
    cols = {tuple(c) for c in op if tuple(c) != OL}
    return min(cols, key=sum)

def finish(a, name):
    a[:, :, :3] = (a[:, :, :3] >> 3) << 3
    n = len({tuple(c) for c in a[a[:, :, 3] > 0][:, :3]})
    Image.fromarray(a).save(f'{name}.png')
    Image.fromarray(a).resize((256, 256), Image.NEAREST).save(f'{name}_x4.png')
    print(name, 'colours', n, 'OK' if n <= 15 else 'OVER')

# v3: young Wick
a = np.load('base_v3.npy')
TEAR = darkest(a)
a[40:55, 59:64] = 0
flame(a, 57, 49)
eyes(a, [(8, 34), (15, 34)])
for p in [(8, 36), (8, 37), (16, 36), (16, 37)]:
    put(a, *p, TEAR)
put(a, 11, 38, OL); put(a, 12, 38, OL)
finish(a, 'wick')

# v2: grown Wick
a = np.load('base_v2.npy')
TEAR = darkest(a)
a[12:24, 55:62] = 0
flame(a, 54, 18)
eyes(a, [(10, 15), (16, 15)])
for p in [(10, 17), (16, 17), (16, 18)]:
    put(a, *p, TEAR)
put(a, 9, 19, OL); put(a, 10, 19, OL)
finish(a, 'wick_evo')
