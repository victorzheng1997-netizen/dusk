"""Checks Dusk's 2.5D world art against the art contract.

python -I tools/art/check_world_art.py --root game/art/world \
    --palette art/palette/master_palette.txt [--require all|none|textures,facades,props,chars]

Every PNG must have its contract size and use only master-palette colours
(alpha 0 ignored; *_glow layers may also use black). Files in a contract
folder that the contract doesn't name are reported, and so are contract files
missing from the required folders. Prints one line per problem, exits 1 on any.
"""
import argparse, os, re, sys

try:
    from PIL import Image
except ImportError:
    _venv_py = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".venv", "bin", "python"))
    if os.path.isfile(_venv_py) and os.path.realpath(sys.executable) != os.path.realpath(_venv_py):
        os.execv(_venv_py, [_venv_py, "-I", os.path.abspath(__file__), *sys.argv[1:]])
    sys.stderr.write("check_world_art.py: Pillow not found (run tools/setup.sh)\n")
    sys.exit(1)

TEX = (64, 64)
CONTRACT = {
    "textures": {n: TEX for n in ["cobbles", "cobbles_wet", "quay_wall", "steps", "planks",
                                  "grass", "rock", "slate_roof", "plaster_wall", "stone_wall",
                                  "grass_v2", "step_tread", "step_riser", "terrace_wall"]},
    "facades": {
        "inn_front": (320, 192), "inn_front_glow": (320, 192),
        "inn_side": (128, 192), "inn_side_glow": (128, 192),
        "cottage_front": (224, 144), "cottage_front_glow": (224, 144),
        "cottage_side": (112, 144),
    },
    "props": {
        "barrel": (32, 32), "barrels": (64, 40), "crates": (64, 48), "net": (48, 40),
        "inn_sign": (48, 80), "lamp_post": (24, 112), "bollard": (16, 24), "boat": (112, 48),
        "fence": (64, 32), "rock_small": (32, 24), "bush": (48, 32),
        # Ground kit: small things are sprites, not geometry.
        "tuft_a": (16, 11), "tuft_b": (17, 10), "tuft_c": (13, 14),
        "flowers_a": (15, 12), "flowers_b": (18, 10), "weeds_wall": (64, 14), "pebbles": (16, 8),
    },
}
CHAR_CANVAS = {"rook": (64, 64), "wick": (48, 48), "tobias": (64, 64), "lad": (64, 64), "gull": (32, 32)}


def char_names():
    names = []
    for d in ["down", "up", "right"]:
        names.append(f"idle_{d}_0")
        names += [f"walk_{d}_{i}" for i in range(4)]
    return names


for who, size in CHAR_CANVAS.items():
    CONTRACT[f"chars/{who}"] = {n: size for n in char_names()}


def load_palette(path):
    cols = set()
    for line in open(path):
        line = line.strip()
        if re.fullmatch(r"#[0-9A-Fa-f]{6}", line):
            cols.add(tuple(int(line[i:i + 2], 16) for i in (1, 3, 5)))
    return cols


def check_file(path, rel, want, palette):
    problems = []
    im = Image.open(path).convert("RGBA")
    if im.size != want:
        problems.append(f"{rel}: size {im.size[0]}x{im.size[1]}, want {want[0]}x{want[1]}")
    allowed = palette | ({(0, 0, 0)} if rel.endswith("_glow.png") else set())
    bad = {p[:3] for p in im.getdata() if p[3] > 0 and p[:3] not in allowed}
    if bad:
        sample = ", ".join("#%02X%02X%02X" % c for c in sorted(bad)[:3])
        problems.append(f"{rel}: {len(bad)} colours off palette ({sample})")
    return problems


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--palette", required=True)
    ap.add_argument("--require", default="all")
    a = ap.parse_args()
    palette = load_palette(a.palette)
    if a.require == "all":
        required = set(CONTRACT)
    elif a.require == "none":
        required = set()
    else:
        parts = a.require.split(",")
        required = {k for k in CONTRACT if k in parts or k.split("/")[0] in parts}

    problems = []
    for folder, files in CONTRACT.items():
        d = os.path.join(a.root, folder)
        present = {f[:-4] for f in os.listdir(d) if f.endswith(".png")} if os.path.isdir(d) else set()
        for name in sorted(present):
            rel = f"{folder}/{name}.png"
            if name not in files:
                problems.append(f"unexpected {rel}")
                continue
            problems += check_file(os.path.join(d, name + ".png"), rel, files[name], palette)
        if folder in required:
            problems += [f"missing {folder}/{n}.png" for n in files if n not in present]
    for p in problems:
        print(p)
    print("OK" if not problems else f"{len(problems)} problem(s)")
    sys.exit(1 if problems else 0)


main()
