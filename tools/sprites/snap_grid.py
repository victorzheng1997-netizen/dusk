"""Snap an upscaled pixel-art image onto an exact NxN sprite grid (default 64).

Usage: snap_grid.py IN.png OUT.png [--size 64] [--colours 15]

- finds the block grid phase (expects ~16 screen px per sprite px on a 1024 image)
- samples each block by its median colour
- removes the flat background (sampled from the corners)
- removes single-pixel noise (a pixel whose 3+ neighbours share another colour)
- cuts the palette to the colour limit (outline included) with k-means if needed
- snaps colours to GBA 15-bit
"""
import argparse
import numpy as np
from PIL import Image

N = 64


def grid_sample(a):
    h, w, _ = a.shape
    cell = w / N
    best = None
    for off in np.linspace(-cell / 2, cell / 2, 9):
        edges = (off + np.arange(1, N) * cell).round().astype(int).clip(1, w - 1)
        # colour jumps should line up with block edges
        score = np.abs(a[:, edges].astype(int) - a[:, edges - 1].astype(int)).sum()
        if best is None or score > best[0]:
            best = (score, off)
    off = best[1]
    out = np.zeros((N, N, 3), int)
    for j in range(N):
        for i in range(N):
            x0 = int(round(off + i * cell + cell * 0.25)); x1 = int(round(off + (i + 1) * cell - cell * 0.25))
            y0 = int(round(off + j * cell + cell * 0.25)); y1 = int(round(off + (j + 1) * cell - cell * 0.25))
            x0, y0 = max(x0, 0), max(y0, 0)
            blk = a[y0:max(y1, y0 + 1), x0:max(x1, x0 + 1)].reshape(-1, 3)
            out[j, i] = np.median(blk, 0)
    return out, off


def kmeans(px, k, iters=30, seed=2):
    rng = np.random.default_rng(seed)
    uniq = np.unique(px, axis=0)
    c = uniq[rng.choice(len(uniq), min(k, len(uniq)), replace=False)].astype(float)
    for _ in range(iters):
        lab = ((px[:, None] - c[None]) ** 2).sum(2).argmin(1)
        for j in range(len(c)):
            if (lab == j).any():
                c[j] = px[lab == j].mean(0)
    return c


def denoise(rgb, alpha, passes=2):
    for _ in range(passes):
        out = rgb.copy()
        for y in range(1, N - 1):
            for x in range(1, N - 1):
                if not alpha[y, x]:
                    continue
                nb = [tuple(rgb[y + dy, x + dx]) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if alpha[y + dy, x + dx]]
                me = tuple(rgb[y, x])
                if len(nb) == 4 and me not in nb:
                    vals, counts = np.unique(np.array(nb), axis=0, return_counts=True)
                    if counts.max() >= 3:
                        out[y, x] = vals[counts.argmax()]
        rgb = out
    return rgb


def snap(path_in, path_out, colours=15, bg_tol=40, clean=True):
    a = np.array(Image.open(path_in).convert('RGB'))
    rgb, off = grid_sample(a)
    corners = np.array([rgb[0, 0], rgb[0, -1], rgb[-1, 0], rgb[-1, -1]])
    bg = np.median(corners, 0)
    alpha = np.abs(rgb - bg).sum(2) > bg_tol
    if clean:
        rgb = denoise(rgb, alpha)
    px = rgb[alpha].astype(float)
    if len(np.unique(px, axis=0)) > colours:
        pal = kmeans(px, colours)
        lab = ((rgb[:, :, None, :] - pal[None, None]) ** 2).sum(3).argmin(2)
        rgb = pal[lab].round().astype(int)
    out = np.zeros((N, N, 4), np.uint8)
    out[alpha, :3] = (rgb[alpha] >> 3) << 3
    out[alpha, 3] = 255
    Image.fromarray(out).save(path_out)
    n = len({tuple(c) for c in out[alpha][:, :3]})
    return n, off


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('inp'); ap.add_argument('out')
    ap.add_argument('--colours', type=int, default=15)
    ap.add_argument('--size', type=int, default=64)
    ap.add_argument('--no-clean', action='store_true')
    a = ap.parse_args()
    N = a.size
    n, off = snap(a.inp, a.out, a.colours, clean=not a.no_clean)
    print(f'{a.out}: {n} colours, grid offset {off:.1f}px')
