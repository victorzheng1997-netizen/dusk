import numpy as np
from PIL import Image, ImageEnhance
R = '/Users/victorzheng/.t3/projects/pokemon-dusk/art/reference/wick'
OUTLINE = (32, 32, 48)

def kmeans(px, k, iters=25, seed=1):
    rng = np.random.default_rng(seed)
    c = px[rng.choice(len(px), k, replace=False)].astype(float)
    for _ in range(iters):
        d = ((px[:, None, :] - c[None]) ** 2).sum(2)
        lab = d.argmin(1)
        for j in range(k):
            if (lab == j).any():
                c[j] = px[lab == j].mean(0)
    return c

def convert(v, fill=60, k=9, bottom=62):
    src = Image.open(f'{R}/wick_v{v}.png').convert('RGB')
    src = ImageEnhance.Contrast(src).enhance(1.25)
    src = ImageEnhance.Color(src).enhance(1.3)
    a = np.array(src).astype(int)
    bg = a[5, 5]
    m = (np.abs(a - bg).sum(2) > 40)
    ys, xs = np.where(m)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    rgba = np.dstack([a, m * 255]).astype(np.uint8)[y0:y1, x0:x1]
    w, h = x1 - x0, y1 - y0
    s = fill / max(w, h)
    tw, th = max(1, round(w * s)), max(1, round(h * s))
    small = np.array(Image.fromarray(rgba).resize((tw, th), Image.BOX)).astype(int)
    canvas = np.zeros((64, 64, 4), int)
    ox, oy = (64 - tw) // 2, bottom - th
    canvas[oy:oy + th, ox:ox + tw] = small
    alpha = canvas[:, :, 3] >= 128
    px = canvas[alpha][:, :3].astype(float)
    pal = kmeans(px, k)
    d = ((canvas[:, :, None, :3] - pal[None, None]) ** 2).sum(3)
    q = pal[d.argmin(2)]
    out = np.zeros((64, 64, 4), np.uint8)
    out[alpha, :3] = q[alpha].round()
    out[alpha, 3] = 255
    # outline: opaque pixels touching transparency
    edge = np.zeros_like(alpha)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        sh = np.roll(np.roll(alpha, dy, 0), dx, 1)
        edge |= alpha & ~sh
    out[edge, :3] = OUTLINE
    return out, (ox, oy, s, x0, y0)

def save(out, name):
    out = out.copy()
    out[:, :, :3] = (out[:, :, :3] >> 3) << 3
    Image.fromarray(out).save(f'{name}.png')
    Image.fromarray(out).resize((256, 256), Image.NEAREST).save(f'{name}_x4.png')
    return len({tuple(c) for c in out[out[:, :, 3] > 0][:, :3]})

if __name__ == '__main__':
    import json
    meta = {}
    for v in (3, 2):
        out, info = convert(v)
        np.save(f'base_v{v}.npy', out)
        meta[v] = [float(t) for t in info]
        print(v, 'colours', save(out, f'base_v{v}'), 'map', meta[v])
    json.dump(meta, open('meta.json', 'w'))
