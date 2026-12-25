"""Checks Dusk's 2.5D world art against the art contract.

python -I tools/art/check_world_art.py --root game/art/world \
    --palette art/palette/master_palette.txt [--require all|none|textures,facades,props,chars]

World PNGs must have their contract size and binary alpha. Check visible
colours against the palette except for height and normal data. Glow layers
may also use black. Files in a contract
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

FOOT_INSET = 8
TEX = (128, 128)
CONTRACT = {
    "textures": {n: TEX for n in ["cobbles", "cobbles_wet", "quay_wall", "steps", "planks",
                                  "grass", "rock", "slate_roof", "plaster_wall", "stone_wall",
                                  "grass_v2", "step_tread", "step_riser", "terrace_wall"]},
    "facades": {
        "moorings": (320, 104),
        "inn_front": (640, 384), "inn_front_glow": (640, 384),
        "inn_side": (256, 384), "inn_side_glow": (256, 384),
        "cottage_front": (448, 288), "cottage_front_glow": (448, 288),
        **{f"harbour_cottage_{letter}{suffix}": (448, 288)
           for letter in "abc" for suffix in ("", "_glow")},
        "cottage_side": (224, 288),
    },
    "props": {
        "chapel_door": (160, 224), "chapel_window": (96, 200), "chapel_window_glow": (96, 200),
        "chapel_rose": (192, 192), "chapel_rose_glow": (192, 192), "chapel_bell": (96, 96),
        "chapel_bus": (512, 192), "chapel_stop": (64, 176), "chapel_yew": (176, 336),
        "chapel_stone_a": (64, 80), "chapel_stone_b": (64, 80), "chapel_wreath": (80, 76),
        "chapel_marker": (72, 88), "chapel_candles": (48, 36),
        "marsh_reed_a": (96, 130), "marsh_reed_b": (96, 100), "marsh_sedge": (80, 50),
        "marsh_lilies": (96, 80), "marsh_skiff": (240, 96), "marsh_marker": (48, 152),
        "cannery_window": (192, 128), "cannery_window_glow": (192, 128),
        "cannery_gate": (224, 192), "cannery_pulley": (88, 116), "cannery_tins": (96, 72),
        "cannery_boiler": (168, 200), "cannery_desk": (208, 108), "cannery_ledger": (64, 40),
        "cannery_cabinet": (112, 156),
        "marsh_willow": (308, 340),
        "inn_hearth": (224, 176), "inn_bottles": (224, 120), "inn_bed": (224, 104),
        "inn_ship": (144, 88), "inn_taps": (80, 64), "inn_keys": (80, 64),
        "inn_tankards": (64, 32), "inn_bowl": (48, 28),
        **{f"inn_regular_{who}_{i}": (128, 128) for who in "ab" for i in range(3)},
        "cottage_rug": (224, 144), "cottage_mat": (112, 64), "cottage_boots": (48, 32),
        "cottage_clock": (56, 84), "cottage_basket": (80, 48),
        "cottage_dresser": (160, 144), "cottage_coat": (64, 104),
        "cottage_chair": (96, 88), "cottage_lamp": (32, 48),
        "cottage_kettle": (64, 32), "cottage_books": (64, 32),
        "cottage_photo": (48, 40), "cottage_note": (32, 24),
        "cottage_window": (112, 112), "cottage_bed": (160, 96),
        "gorse": (192, 96), "ivy": (240, 80),
        "barrel": (64, 64), "barrels": (128, 80), "crates": (128, 96), "net": (96, 80),
        "bench": (128, 64), "shed": (160, 160), "veg_patch": (160, 64),
        "sign_alder": (96, 80), "sign_cafe": (96, 80), "sign_news": (96, 80),
        "inn_sign": (96, 160), "lamp_post": (48, 224), "bollard": (32, 48), "boat": (224, 96),
        "fence": (128, 64), "rock_small": (64, 48), "bush": (96, 64),
        # Ground kit: small things are sprites, not geometry.
        "tuft_a": (32, 22), "tuft_b": (34, 20), "tuft_c": (26, 28),
        "flowers_a": (30, 24), "flowers_b": (36, 20), "weeds_wall": (128, 28), "pebbles": (32, 16),
        # Look pass 3: set dressing, foreground occluders, puddles.
        "string_lanterns": (384, 96), "washing_line": (320, 128), "lobster_pots": (128, 80),
        "ada_sealed": (22, 14), "ada_open": (22, 21), "ada_letter": (20, 21),
        "k72_photo": (18, 16), "k72_reverse": (18, 14), "grace_glasses": (14, 7),
        "repair_claim": (25, 24), "ward_rota": (23, 28), "green_blankets": (45, 36),
        "ward_latch": (24, 14), "ward_latch_tied": (24, 15), "ward_bell": (23, 25),
        "lead_hooks": (52, 48), "wash_pail": (26, 27), "first_aid": (37, 46),
        "ward_bed": (72, 46), "ward_bowl": (22, 14), "repair_tools": (34, 33),
        "van_manifest": (22, 24), "foster_claim": (21, 21), "transport_tag": (13, 5),
        "gingham": (24, 23), "ward_keys": (15, 15), "council_finding": (22, 21),
        "dock_gloves": (22, 20), "pier_splinter": (57, 33), "storm_lantern": (19, 33),
        "sea_thrift": (35, 30), "cow_parsley": (56, 53), "heather_rock": (52, 43),
        "fern_stones": (48, 45), "marram": (58, 48), "foxgloves": (67, 74),
        "driftwood": (81, 47), "mussel_rock": (39, 28), "bladderwrack": (50, 32),
        "tug_skiff": (208, 88), "fish_barrow": (124, 64), "towline": (69, 32),
        "moored_boat": (256, 128), "fg_post_rope": (64, 256), "fg_net_hanging": (128, 192),
        "puddle_a": (128, 48), "puddle_b": (96, 40),
        "chimney_smoke_0": (64, 128), "chimney_smoke_1": (64, 128), "chimney_smoke_2": (64, 128), "chimney_smoke_3": (64, 128),
        "tern_0": (32, 32), "tern_1": (32, 32),
    },
    # Look pass 3: the sky flat behind the hill and the skyline on it.
    "backdrops": {
        "sky_a": (3200, 960), "sky_b": (3200, 960), "clouds": (2048, 320), "moon": (96, 96), "moon_small": (32, 32),
        "lighthouse": (192, 576), "lighthouse_glow": (192, 576), "chapel": (384, 384), "chapel_glow": (384, 384),
        "tree_a": (192, 256), "tree_b": (160, 224), "hill_roofs": (512, 192),
    },
    # Look pass 3: particles and contact shadows.
    "fx": {
        "moth_0": (12, 12), "moth_1": (12, 12), "ember_a": (4, 4), "ember_b": (6, 6), "dust": (4, 4),
        "mist_wisp": (128, 48), "rain_streak": (2, 16), "splash_0": (16, 12), "splash_1": (16, 12), "splash_2": (16, 12),
        "ripple_0": (32, 16), "ripple_1": (32, 16), "ripple_2": (32, 16), "ripple_3": (32, 16),
        "leaf_0": (12, 12), "leaf_1": (12, 12),
        "shadow_person": (48, 16), "shadow_creature": (40, 12), "shadow_small": (24, 8),
    },
    # Look pass 3: hand-painted greyscale height maps, one per block texture,
    # turned into normal maps by tools/art/height_to_normal.py. Greyscale, not palette.
    "heights": {n: TEX for n in ["cobbles", "cobbles_wet", "quay_wall", "planks", "plaster_wall", "stone_wall",
                                 "slate_roof_v2", "terrace_wall", "step_tread", "step_riser", "grass_v2"]},
}
for finish in ("planks_quiet", "whitewash", "inn_panelling", "office_boards"):
    CONTRACT["textures"][finish] = CONTRACT["heights"][finish] = TEX
CONTRACT["props"].update({
    "room_barrel": (108, 84),
    "room_sack": (48, 50),
    "room_crates": (116, 104),
    "room_pans": (96, 70),
    "room_herbs": (46, 56),
    "room_plant": (54, 54),
    "room_stool": (40, 40),
    "room_jars": (112, 61),
    "rug_rag": (208, 128),
    "settle": (140, 74),
    "chair_ladder": (47, 84),
    "sconce": (32, 54),
    "lantern_hanging": (40, 90),
    "clock_mantel": (52, 37),
    "bank_lip": (96, 40),
    "bank_shelf": (96, 40),
    "bank_roots": (96, 40),
    "bank_slump": (96, 40),
    "bank_corner_a": (64, 48),
    "bank_corner_b": (64, 48),
})
CONTRACT["textures"].update({
    "pew_end": (72, 66),
    "pew_back": (128, 34),
    "marsh_bank_side": (128, 14),
})
CONTRACT["heights"]["marsh_bank_side"] = (128, 14)
CONTRACT["normals"] = CONTRACT["heights"].copy()
CONTRACT["textures"].update(slate_roof_v2=TEX, decking=TEX, repairs=(128, 96))
CONTRACT["inspection"] = {
    "ada_sealed": (152, 99), "ada_open": (152, 145), "ada_letter": (142, 148),
    "k72_photo": (180, 158), "k72_reverse": (180, 141), "grace_glasses": (106, 52),
    "repair_claim": (142, 139), "ward_rota": (132, 158),

    "ward_latch": (152, 91), "ward_latch_tied": (152, 93), "ward_bell": (114, 126),

    "van_manifest": (144, 156), "foster_claim": (132, 133), "transport_tag": (160, 66),
    "gingham": (124, 116), "ward_keys": (112, 112), "council_finding": (146, 136),
    "dock_gloves": (122, 113), "pier_splinter": (184, 107), "storm_lantern": (90, 155),
}
CONTRACT["battle/placeholder/tinclaw"] = {pose: (96, 96) for pose in ["idle", "attack", "hurt"]}
BATTLE_POSES = "idle breathe windup attack cast guard hurt faint".split()
for species in ("wick", "tinclaw", "gull", "haarmoth", "drownbell", "kilnback", "fenlure", "cairnram"):
    CONTRACT[f"battle/{species}"] = {n: (128, 128) for n in BATTLE_POSES}
for species in ("reedveil", "roseshore", "maplebur"):
    CONTRACT[f"battle/{species}"] = dict.fromkeys(BATTLE_POSES + ["forage"], (128, 128))
for species, gesture in {
    "thistlehop": "nibble", "bellfry": "roost", "briarhound": "rest", "rivetusk": "sniff",
    "sootmouse": "warm", "cindermoor": "sniff", "steamussel": "vent",
}.items():
    CONTRACT[f"battle/{species}"] = dict.fromkeys(BATTLE_POSES, (128, 128))
    size = (128, 128) if species in ("briarhound", "rivetusk") else (96, 96)
    CONTRACT[f"chars/{species}"] = dict.fromkeys(("idle_right_0", "idle_right_1", f"pose_{gesture}"), size)
CONTRACT["battle/effects"] = {
    "fire": (68, 40), "brine": (72, 48), "wind": (72, 44), "hit": (52, 48),
    "cut": (64, 52), "shards": (60, 56), "cry": (48, 56), "ward": (80, 48), "feather": (32, 24),
    "black_flame_0": (88, 44), "black_flame_1": (88, 44), "black_ember": (8, 8),
    "black_pyre_0": (60, 88), "black_pyre_1": (60, 88), "black_pyre_2": (60, 88),
    "squall_0": (80, 120), "squall_1": (80, 120),
    "dive_streak": (56, 72), "dive_ring_0": (112, 36), "dive_ring_1": (112, 36), "dive_ring_2": (112, 36),
    "toll_0": (64, 24), "toll_1": (112, 38), "toll_2": (160, 52),
    "slab_0": (44, 64), "slab_1": (36, 52), "fog_bank_0": (128, 44), "fog_bank_1": (96, 36),
    "strong_0": (112, 104), "strong_1": (112, 104), "strong_2": (112, 104), "glance_0": (56, 52), "glance_1": (56, 52),
}
CHAR_CANVAS = {"rook": (128, 128), "wick": (96, 96), "tobias": (128, 128), "lad": (128, 128), "gull": (64, 64)}


for who, gestures in [("kit", ["hesitate", "fidget", "key", "stride_0", "stride_1"]),
                      ("harrow", ["notes", "adjust", "open"]), ("grace", ["fold", "look"]),
                      ("bryony", ["polish", "key"]), ("lettie", ["brooch", "lower"]),
                      ("pike", ["report", "clutch", "lower"]), ("ferris", ["stop", "downcast"])]:
    CONTRACT["chars/" + who] = {n: (128, 128) for n in
                               ["idle_down_0", "idle_up_0", "idle_right_0"] + ["pose_" + g for g in gestures]}
CONTRACT["chars/sootmouse"]["pose_curl"] = (96, 96)
CONTRACT["chars/kit"].update({f"walk_right_{i}": (128, 128) for i in range(4)})
CONTRACT["chars/croft"] = dict.fromkeys(
    ("idle_right_0", "pose_read", "pose_point", "pose_bow", "pose_stride_0", "pose_stride_1"), (128, 128))
POSES = {
    "rook": "ready bend lower crouch kneel kneel_book kneel_book_pass lift tap offer reach pet sit beckon lock key insert turn handle bow phone phone_sit unbutton "
            "fight_0 fight_1 study_0 study_1 encourage_0 encourage_1 cover_0 cover_1 patch_0 patch_1 "
            "confront_0 confront_1 worry_0 win_0 win_1 whistle_0 whistle_1",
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


CONTRACT["chars/cat"] = dict.fromkeys(
    ["idle_right_0", "idle_right_1", "pose_sleep"] + [f"walk_right_{i}" for i in range(4)], (64, 64))
CONTRACT["chars/gull_bird"] = dict.fromkeys(
    ["idle_right_0", "idle_right_1", "peck_0", "peck_1"] + [f"fly_{i}" for i in range(4)], (64, 64))
CONTRACT["chars/pip"] = dict.fromkeys(("idle_right_0", "pose_show", "pose_hide"), (96, 96))
CONTRACT["chars/kilnback"] = dict.fromkeys(("idle_right_0", "pose_brace", "pose_rest"), (128, 128))
CONTRACT["chars/fenlure"] = dict.fromkeys(("idle_right_0", "pose_lure", "pose_coil"), (128, 128))
CONTRACT["battle/breakwater"] = dict.fromkeys(BATTLE_POSES, (128, 128))
CONTRACT["chars/breakwater"] = dict.fromkeys(("idle_right_0", "pose_low", "pose_rise"), (144, 144))
CONTRACT["chars/lurcher"] = dict.fromkeys(("idle_right_0", "walk_right_0", "walk_right_1", "pose_turn"), (96, 96))
CONTRACT["chars/foster"] = dict.fromkeys(("idle_right_0", "pose_lead"), (128, 128))
CONTRACT["props"]["foster_car"] = (320, 160)
CONTRACT["chars/cairnram"] = dict.fromkeys(("idle_right_0", "pose_watch", "pose_graze"), (128, 128))
CONTRACT["chars/wick"].update({f"pose_{n}": (160, 96) for n in
                               ("sleep", "sleep_breathe", "peek", "sprawl")})

# Wick at three shares the adult canvas sizes. Follower has separate flame anchors.
CONTRACT["chars/wick_city"] = {
    name: CONTRACT["chars/wick"][name] for name in char_names() +
    ["pose_" + n for n in "chin happy paws sit sit_blink sit_breathe sniff sprawl".split()]
}

CONTRACT["chars/child_rook"] = dict.fromkeys(char_names() + ["pose_tap", "pose_sleep", "pose_reach"], (128, 128))
CONTRACT["chars/young_kit"] = dict.fromkeys(["idle_right_0", "idle_down_0", "pose_coach"], (128, 128))

# Nine years earlier. These actors have their own costumes and gestures.
CONTRACT["chars/young_rook"] = dict.fromkeys(
    char_names() + ["pose_" + n for n in "ticket reach table lift hold tap offer phone phone_sit sleep".split()], (128, 128))
CONTRACT["chars/young_rook_sock"] = dict.fromkeys(char_names() + ["pose_tap"], (128, 128))
CONTRACT["chars/ada"] = dict.fromkeys(
    "idle_down_0 idle_up_0 idle_right_0 walk_up_0 walk_up_1 walk_up_2 walk_up_3 pose_bend pose_tie pose_camera pose_wave".split(), (128, 128))
CONTRACT["chars/ada"].update(dict.fromkeys(
    ["pose_carry"] + [f"{motion}_{i}" for motion in ("walk_right", "pose_carry") for i in range(4)],
    (128, 128)))
CONTRACT["chars/puppy_wick"] = dict.fromkeys(
    "idle_down_0 idle_right_0 pose_sleep pose_peek pose_held pose_paw".split(), (64, 64))
for sibling in range(5):
    CONTRACT[f"chars/litter_{sibling}"] = CONTRACT["chars/puppy_wick"].copy()
# Alder's Bread and the walk home. These sets use profiles on the street.
profile = ["idle_right_0"] + [f"walk_right_{i}" for i in range(4)]
CONTRACT["chars/baker"] = dict.fromkeys(["idle_right_0", "pose_give", "pose_lower"], (128, 128))
CONTRACT["chars/jean"] = dict.fromkeys(
    profile + ["pose_kneel", "pose_help"] + [f"walk_link_{i}" for i in range(4)], (128, 128))
CONTRACT["chars/dunmore"] = dict.fromkeys(
    profile + ["pose_" + n for n in "sleep awake shoes wave coat coat_shoes rise wave_stand".split()],
    (128, 128))
CONTRACT["chars/rook_shirt"] = dict.fromkeys(
    profile + ["idle_down_0", "pose_coat", "pose_drape", "pose_sit"], (128, 128))
CONTRACT["props"].update(city_shoe=(32, 32), city_slipper=(32, 32), city_loaf=(32, 32), city_heel=(32, 32))
CONTRACT["props"].update(
    case_upright=(80, 72), case_open=(80, 72), case_half=(80, 72), case_shut=(80, 72),
    city_driver=(32, 32), city_wave=(32, 32),
    house_key=(32, 32), city_poster=(112, 104), city_bread=(80, 64), city_daffodils=(48, 48),
    laundry_folded=(80, 48), laundry_heap=(80, 48), laundry_cape=(80, 48),
    laundry_pile=(80, 48), mouse_jumper=(64, 24), laundry_cover=(144, 48),
    laundry_phone=(48, 48), laundry_handset=(32, 24), flat_phone=(48, 48), flat_handset=(32, 24))
CONTRACT["props"].update(day_window=(112, 112), wicker_basket=(80, 48), wicker_front=(80, 48))


for who in ("vet", "carer", "sam", "driver", "worker", "deckhand", "lane", "mrs_vale"):
    CONTRACT["chars/" + who] = {"idle_right_0": (128, 128)}
CONTRACT["chars/barney"] = dict.fromkeys(
    ["idle_right_0", "pose_lower", "pose_passing", "pose_reach", "pose_rest", "pose_stride"], (128, 128))
CONTRACT["chars/worker"]["pose_carbon"] = (128, 128)
for who in ("dispatch_clerk", "handler", "crew_member", "foreman", "coyle"):
    CONTRACT["chars/" + who] = {"idle_right_0": (128, 128)}
CONTRACT["chars/crew_member"]["pose_kneel"] = (128, 128)
CONTRACT["chars/worker"]["pose_chalk"] = (128, 128)
CONTRACT["chars/worker"]["pose_ticket"] = (128, 128)
CONTRACT["chars/kit_mum"] = {"pose_seated": (128, 128)}
CONTRACT["chars/rook"]["pose_hearing"] = (128, 128)
CONTRACT["chars/kit"].update(dict.fromkeys(("pose_take", "pose_wave", "pose_unlock", "pose_dial"), (128, 128)))
CONTRACT["chars/w42"] = dict.fromkeys(("pose_rest", "pose_step", "pose_tug"), (96, 96))
for who in ("croft", "driver", "coyle", "handler", "foster", "grace"):
    CONTRACT["chars/" + who].update({f"walk_right_{i}": (128, 128) for i in range(4)})
for who in ("pike", "ferris"):  # Only ever seen walking away.
    CONTRACT["chars/" + who].update({f"walk_up_{i}": (128, 128) for i in range(4)})
for who in ("kit", "pike"):
    CONTRACT["chars/" + who]["pose_phone"] = (128, 128)
CONTRACT["props"].update(quay_phone=(64, 128), quay_phone_off=(64, 128))
CONTRACT["props"].update(travel_carrier=(80, 72), tea_pair=(56, 24))


CONTRACT["props"].update({
    "civic_board": (128, 144),
    "tide_board": (128, 144),
    "archive_shelf": (144, 168),
    "county_clock": (64, 72),
    "kennel_hut": (112, 120),
    "straw_bales": (96, 88),
    "enamel_bowl": (56, 44),
    "barney_photo": (240, 160),
    "barney_paw": (46, 24),
    "pear_magnet": (12, 16),
    "kit_pencil": (32, 10),
    "wick_dish": (32, 23),
    "fingerpost": (96, 112),
    "wild_iris": (64, 64),
    "fern_wall": (144, 112),
})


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
    alpha = im.getchannel("A")
    if any(alpha.histogram()[1:255]) or not alpha.getbbox():
        problems.append(f"{rel}: art must be visible with binary alpha")
    if rel.startswith(("normals/", "heights/")) and alpha.getextrema()[0] != 255:
        problems.append(f"{rel}: surface maps must be opaque")
    if rel.startswith(("chars/", "battle/", "props/city_", "props/laundry_", "props/flat_", "props/case_", "props/house_key")) and not rel.startswith(("battle/effects/", "battle/placeholder/")):
        bounds = alpha.getbbox()
        airborne = rel.startswith(("chars/gull/pose_wings_", "chars/gull/walk_"))
        if not bounds or bounds[3] > want[1] - FOOT_INSET or (not airborne and bounds[3] != want[1] - FOOT_INSET):
            problems.append(f"{rel}: empty or off the character's ground line")
    pixels = im.get_flattened_data() if hasattr(im, "get_flattened_data") else im.getdata()
    if rel.startswith("heights/"):
        bad = {p[:3] for p in pixels if not (p[0] == p[1] == p[2])}
        if bad:
            problems.append(f"{rel}: height maps must be greyscale ({len(bad)} coloured values)")
        return problems
    if rel.startswith("normals/"):
        return problems  # Generated data, checked for dimensions and opacity.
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
    for directory, _, names in os.walk(a.root):
        folder = os.path.relpath(directory, a.root).replace(os.sep, "/")
        if folder not in CONTRACT:
            problems.extend(f"unexpected {folder}/{name}" for name in sorted(names) if name.endswith(".png"))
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
