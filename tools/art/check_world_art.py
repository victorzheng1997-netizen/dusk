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
        "moorings": (160, 52),
        "inn_front": (320, 192), "inn_front_glow": (320, 192),
        "inn_side": (128, 192), "inn_side_glow": (128, 192),
        "cottage_front": (224, 144), "cottage_front_glow": (224, 144),
        "cottage_side": (112, 144),
    },
    "props": {
        "chapel_door": (80, 112), "chapel_window": (48, 100), "chapel_window_glow": (48, 100),
        "chapel_rose": (96, 96), "chapel_rose_glow": (96, 96), "chapel_bell": (48, 48),
        "chapel_bus": (256, 96), "chapel_stop": (32, 88), "chapel_yew": (88, 168),
        "chapel_stone_a": (32, 40), "chapel_stone_b": (32, 40), "chapel_wreath": (40, 38),
        "chapel_marker": (36, 44), "chapel_candles": (24, 18),
        "marsh_reed_a": (48, 65), "marsh_reed_b": (48, 50), "marsh_sedge": (40, 25),
        "marsh_lilies": (48, 40), "marsh_skiff": (120, 48), "marsh_marker": (24, 76),
        "cannery_window": (96, 64), "cannery_window_glow": (96, 64),
        "cannery_gate": (112, 96), "cannery_pulley": (44, 58), "cannery_tins": (48, 36),
        "cannery_boiler": (84, 100), "cannery_desk": (104, 54), "cannery_ledger": (32, 20),
        "cannery_cabinet": (56, 78),
        "marsh_willow": (154, 170),
        "inn_hearth": (112, 88), "inn_bottles": (112, 60), "inn_bed": (112, 52),
        "inn_ship": (72, 44), "inn_taps": (40, 32), "inn_keys": (40, 32),
        "inn_tankards": (32, 16), "inn_bowl": (24, 14),
        **{f"inn_regular_{who}_{i}": (64, 64) for who in "ab" for i in range(3)},
        "cottage_rug": (112, 72), "cottage_mat": (56, 32), "cottage_boots": (24, 16),
        "cottage_clock": (28, 42), "cottage_basket": (40, 24),
        "cottage_dresser": (80, 72), "cottage_coat": (32, 52),
        "cottage_chair": (48, 44), "cottage_lamp": (16, 24),
        "cottage_kettle": (32, 16), "cottage_books": (32, 16),
        "cottage_photo": (24, 20), "cottage_note": (16, 12),
        "cottage_window": (56, 56), "cottage_bed": (80, 48),
        "gorse": (96, 48), "ivy": (120, 40),
        "barrel": (32, 32), "barrels": (64, 40), "crates": (64, 48), "net": (48, 40),
        "inn_sign": (48, 80), "lamp_post": (24, 112), "bollard": (16, 24), "boat": (112, 48),
        "fence": (64, 32), "rock_small": (32, 24), "bush": (48, 32),
        # Ground kit: small things are sprites, not geometry.
        "tuft_a": (16, 11), "tuft_b": (17, 10), "tuft_c": (13, 14),
        "flowers_a": (15, 12), "flowers_b": (18, 10), "weeds_wall": (64, 14), "pebbles": (16, 8),
        # Look pass 3: set dressing, foreground occluders, puddles.
        "string_lanterns": (192, 48), "washing_line": (160, 64), "lobster_pots": (64, 40),
        "moored_boat": (128, 64), "fg_post_rope": (32, 128), "fg_net_hanging": (64, 96),
        "puddle_a": (64, 24), "puddle_b": (48, 20),
        "chimney_smoke_0": (32, 64), "chimney_smoke_1": (32, 64), "chimney_smoke_2": (32, 64), "chimney_smoke_3": (32, 64),
        "tern_0": (16, 16), "tern_1": (16, 16),
    },
    # Look pass 3: the sky flat behind the hill and the skyline on it.
    "backdrops": {
        "sky_a": (1600, 480), "sky_b": (1600, 480), "clouds": (1024, 160), "moon": (48, 48),
        "lighthouse": (96, 288), "lighthouse_glow": (96, 288), "chapel": (192, 192), "chapel_glow": (192, 192),
        "tree_a": (96, 128), "tree_b": (80, 112), "hill_roofs": (256, 96),
    },
    # Look pass 3: particles and contact shadows.
    "fx": {
        "moth_0": (6, 6), "moth_1": (6, 6), "ember_a": (2, 2), "ember_b": (3, 3), "dust": (2, 2),
        "mist_wisp": (64, 24), "rain_streak": (1, 8), "splash_0": (8, 6), "splash_1": (8, 6), "splash_2": (8, 6),
        "ripple_0": (16, 8), "ripple_1": (16, 8), "ripple_2": (16, 8), "ripple_3": (16, 8),
        "leaf_0": (6, 6), "leaf_1": (6, 6),
        "shadow_person": (24, 8), "shadow_creature": (20, 6), "shadow_small": (12, 4),
    },
    # Look pass 3: hand-painted greyscale height maps, one per block texture,
    # turned into normal maps by tools/art/height_to_normal.py. Greyscale, not palette.
    "heights": {n: TEX for n in ["cobbles", "cobbles_wet", "quay_wall", "planks", "plaster_wall", "stone_wall",
                                 "slate_roof_v2", "terrace_wall", "step_tread", "step_riser", "grass_v2"]},
}
CONTRACT["textures"].update(slate_roof_v2=TEX, decking=TEX, repairs=(64, 48))
CONTRACT["battle/placeholder/tinclaw"] = {pose: (48, 48) for pose in ["idle", "attack", "hurt"]}
BATTLE_POSES = "idle breathe windup attack cast guard hurt faint".split()
for species in ("wick", "tinclaw", "gull", "haarmoth", "drownbell"):
    CONTRACT[f"battle/{species}"] = {n: (64, 64) for n in BATTLE_POSES}
CONTRACT["battle/effects"] = {
    "fire": (34, 20), "brine": (36, 24), "wind": (36, 22), "hit": (26, 24),
    "cut": (32, 26), "shards": (30, 28), "cry": (24, 28), "ward": (40, 24), "feather": (16, 12),
}
CHAR_CANVAS = {"rook": (64, 64), "wick": (48, 48), "tobias": (64, 64), "lad": (64, 64), "gull": (32, 32)}


# Kit stays at the cottage door. Only the three turns and key handover are used.
CONTRACT["chars/kit"] = {n: (64, 64) for n in
                         ("idle_down_0", "idle_up_0", "idle_right_0", "pose_hesitate", "pose_key")}
for who, gestures in [("harrow", ["notes", "open"]), ("grace", ["fold", "look"]),
                      ("bryony", ["polish", "key"]), ("lettie", ["brooch", "lower"]),
                      ("pike", ["report", "lower"]), ("ferris", ["stop", "downcast"])]:
    CONTRACT["chars/" + who] = {n: (64, 64) for n in
                               ["idle_down_0", "idle_up_0", "idle_right_0"] + ["pose_" + g for g in gestures]}
POSES = {
    "rook": "ready bend lower crouch kneel lift tap offer reach pet sit beckon lock key insert turn handle bow",
    "wick": "alert listen lower chin paw_lift paw_one paws sniff search happy uneasy growl sit sit_breathe sit_blink",
    "gull": "perch crouch wings_up wings_out wings_down land search peck",
    "tobias": "dip regret",
    "lad": "mock startled",
}


def char_names():
    names = []
    for d in ["down", "up", "right"]:
        names.append(f"idle_{d}_0")
        names += [f"walk_{d}_{i}" for i in range(4)]
    return names


for who, size in CHAR_CANVAS.items():
    names = char_names() + [f"pose_{pose}" for pose in POSES[who].split()]
    CONTRACT[f"chars/{who}"] = {n: size for n in names}


CONTRACT["chars/wick"].update({f"pose_{n}": (80, 48) for n in
                               ("sleep", "sleep_breathe", "peek", "sprawl")})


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
    if rel.startswith(("battle/effects/", "props/cottage_", "props/marsh_", "props/cannery_")):
        alpha = im.getchannel("A")
        if any(alpha.histogram()[1:255]) or not alpha.getbbox():
            kind = "effects" if rel.startswith("battle/") else "props"
            problems.append(f"{rel}: {kind} must be visible with binary alpha")
    if (rel.startswith("chars/") and "/pose_" in rel) or rel.startswith(("chars/kit/", "chars/ferris/", "chars/pike/", "battle/drownbell/", "battle/haarmoth/", "battle/wick/", "battle/tinclaw/", "battle/gull/")):
        alpha = im.getchannel("A")
        if any(alpha.histogram()[1:255]):
            problems.append(f"{rel}: acting poses require binary alpha")
        bounds = alpha.getbbox()
        airborne = rel.startswith("chars/gull/pose_wings_")
        if not bounds or bounds[3] > want[1] - 4 or (not airborne and bounds[3] != want[1] - 4):
            problems.append(f"{rel}: empty or off the character's ground line")
    pixels = im.get_flattened_data() if hasattr(im, "get_flattened_data") else im.getdata()
    if rel.startswith("heights/"):
        bad = {p[:3] for p in pixels if not (p[0] == p[1] == p[2])}
        if bad:
            problems.append(f"{rel}: height maps must be greyscale ({len(bad)} coloured values)")
        return problems
    allowed = palette | ({(0, 0, 0)} if rel.endswith("_glow.png") else set())
    bad = {p[:3] for p in pixels if p[3] > 0 and p[:3] not in allowed}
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
