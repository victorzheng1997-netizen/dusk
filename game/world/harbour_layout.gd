class_name HarbourLayout
extends RefCounted
## The harbour as data: blocks, facades, props, lights and walls. Metres;
## x east, z toward the camera, y up; quay top at y 0. build_harbour.gd turns
## this into maps/harbour.tscn. Composition follows art/target/style_a_16bit.png.

const QUAY_TOP_Y := 0.0
const QUAY_EDGE_Z := 2.6
const PIER_X := Vector2(3.0, 5.0)
const PIER_END_Z := 14.0
const GULL_PERCH := Vector3(20.5, 0, 1.6)
const LANDING := Vector3(22.5, 0, 2.0)
## The quay telephone, between the inn and Ada's. Pike rings from it in Chapter 7.
const QUAY_PHONE := Vector3(3.1, 0, -3.5)
const SPAWN := Vector3(0, 0, 1)
## Fights in the world. `owner` moves whoever is behind one out of the way.
const ARENAS := {
	"pike": {"centre": Vector3(-4.95,0,1.13), "spread": 2.23, "rook_back": 1.7, "owner": Vector3(4.72, 0, -0.25)},
	"trust_lad": {"centre": Vector3(4.8, 0, 1.45), "spread": 2.15, "rook_back": 1.65, "owner": Vector3(3.91, 0, -0.22)},
	"ring": {"centre": Vector3(4.72,0,1.25), "spread": 2.39, "rook_back": 1.7},
	"wild_tinclaw": {"centre": Vector3(-13.5, 0, 2.35), "spread": 2.20, "rook_back": 1.7},
	"wild_haarmoth": {"centre": Vector3(0, 0, -3.35), "spread": 2.20, "rook_back": 1.7},
	"marsh_gate": {"centre": Vector3(13.5, 0, 2.0), "spread": 2.20, "rook_back": 1.7, "owner": Vector3(4.8, 0, 0)},
	# Past Tobias and in front of the barrels.
	"spar": {"centre": Vector3(13.25, 0, 1.2), "spread": 2.15, "rook_back": 1.7},
	# Keep the slate matches by the stall, clear of Tug and the deckhand.
	"quay_match": {"centre": Vector3(-13.5, 0, 1.4), "spread": 2.15, "rook_back": 1.7},
	"lad_quay": {"centre": Vector3(14.0, 0, 1.4), "spread": 2.15, "rook_back": 1.75, "owner": Vector3(3.9, 0, -0.1)},
	# Marsh Road (maps/marsh_road.tscn): the driver's fight and the wildlife.
	"paper_road": {"centre": Vector3(2.0, 0, 0.3), "spread": 1.9, "rook_back": 2.0, "owner": Vector3(3.48, 0, -0.15)},
	"wild_reedveil": {"centre": Vector3(-9.0, 0, 0.2), "spread": 2.20, "rook_back": 1.7},
	"wild_roseshore": {"centre": Vector3(-4.0, 0, 0.2), "spread": 2.20, "rook_back": 1.7},
	"wild_maplebur": {"centre": Vector3(1.0, 0, 0.2), "spread": 2.20, "rook_back": 1.7},
	# The kennels (maps/kennels.tscn): the open yard before the washhouse.
	"fire_mouse": {"centre": Vector3(-0.9, 0, 0.45), "spread": 2.1, "rook_back": 1.6},
	# West Road (maps/west_road.tscn): the dry-stone wall skirmish.
	"west_road": {"centre": Vector3(0.65, 0, 0.95), "spread": 2.0, "rook_back": 1.9},
}

## {name, min, max, tex, rough, solid}. tex is relative to res://art/world/textures.
const BLOCKS := [
	{"name": "QuaySlab", "min": Vector3(-40, -0.2, -4), "max": Vector3(40, 0, 0), "tex": "cobbles"},
	# Wet only in look: glossy stone threw window lights into floating blobs.
	{"name": "QuayWet", "min": Vector3(-40, -0.2, 0), "max": Vector3(40, 0, 2.6), "tex": "cobbles_wet", "rough": 0.75},
	{"name": "QuayWall", "min": Vector3(-40, -2.4, 2.2), "max": Vector3(40, -0.2, 2.6), "tex": "quay_wall"},
	{"name": "PierDeck", "min": Vector3(3, -0.25, 2.6), "max": Vector3(5, -0.05, 14), "tex": "planks"},
	{"name": "Inn", "min": Vector3(-14, 0, -8), "max": Vector3(-4, 6, -4), "tex": "plaster_wall"},
	{"name": "Cottage", "min": Vector3(5, 0, -8), "max": Vector3(12, 4.5, -4.5), "tex": "stone_wall"},
	# Ground behind the quay, split round the cobbled path.
	{"name": "LawnWest", "min": Vector3(-40, -0.2, -9), "max": Vector3(-1.5, 0, -4), "tex": "grass_v2"},
	{"name": "LawnEast", "min": Vector3(1.5, -0.2, -9), "max": Vector3(40, 0, -4), "tex": "grass_v2"},
	{"name": "PathFoot", "min": Vector3(-1.5, -0.2, -9), "max": Vector3(1.5, 0, -4), "tex": "cobbles"},
	# Backed against the crest, clear of the hill road and the chapel view.
	{"name": "WestHouse", "min": Vector3(-20.1, 4, -21), "max": Vector3(-13.1, 8.5, -18.6), "tex": "stone_wall"},
	{"name": "EastHouse", "min": Vector3(2.3, 4, -21), "max": Vector3(9.3, 8.5, -18.6), "tex": "stone_wall"},
	{"name": "EndHouse", "min": Vector3(9.3, 4, -21), "max": Vector3(16.3, 8.5, -18.6), "tex": "stone_wall"},
]

## The hill as stone-walled terraces (Octopath reads: big things are blocks,
## the drop between levels is a wall). {name, z_front, z_back, y_from, y_to}.
## Each is a retaining wall whose top is a grass cap split round the path.
const TERRACES := [
	{"name": "1", "z_front": -9.0, "z_back": -15.0, "y_from": 0.0, "y_to": 2.0},
	{"name": "2", "z_front": -15.0, "z_back": -21.0, "y_from": 2.0, "y_to": 4.0},
	# Not walkable (BoundNorth stops you first): closes the view at the top.
	# A narrow crest, so the sky shows behind the skyline from terrace 2.
	{"name": "3", "z_front": -21.0, "z_back": -26.0, "y_from": 4.0, "y_to": 7.0, "path": false},
]
const PATH_X := Vector2(-1.5, 1.5)
const TERRACE_X := Vector2(-40, 40)

## Pier posts: 0.25 m square, visual only.
const POST_XS := [3.0, 5.0]
const POST_ZS := [3.5, 6.0, 8.5, 11.0, 13.5]
const POST_Y := Vector2(-3.0, 0.6)

## Stair flights up the path, one in front of each terrace wall:
## {x, z_from, z_to, y_from, y_to, count}.
const STEPS := [
	{"x": Vector2(-1.5, 1.5), "z_from": -5.6, "z_to": -9.0, "y_from": 0.0, "y_to": 2.0, "count": 10},
	{"x": Vector2(-1.5, 1.5), "z_from": -11.6, "z_to": -15.0, "y_from": 2.0, "y_to": 4.0, "count": 10},
]

## Roofs as prisms: {name, min, max} of the roof volume; the ridge runs along x.
const ROOFS := [
	{"name": "InnRoof", "min": Vector3(-14.4, 6, -8.4), "max": Vector3(-3.6, 9, -3.6)},
	{"name": "CottageRoof", "min": Vector3(4.6, 4.5, -8.4), "max": Vector3(12.4, 7, -4.1)},
	{"name": "WestHouseRoof", "min": Vector3(-20.35, 8.5, -21.25), "max": Vector3(-12.85, 9.85, -18.35)},
	# One slate ridge over the two adjoining cottages.
	{"name": "EastRowRoof", "min": Vector3(2.05, 8.5, -21.25), "max": Vector3(16.55, 9.85, -18.35)},
]

## Wall faces: {name, tex, glow, size_px, centre_x, centre_z, facing}. facing is
## the outward normal. Bottom edge sits at base_y (default 0).
const FACADES := [
	{"name": "InnFront", "tex": "inn_front", "glow": "inn_front_glow", "size_px": Vector2(640, 384), "centre": Vector2(-9, -3.99), "facing": Vector3.BACK},
	{"name": "InnSide", "tex": "inn_side", "glow": "inn_side_glow", "size_px": Vector2(256, 384), "centre": Vector2(-3.99, -6), "facing": Vector3.RIGHT},
	{"name": "CottageFront", "tex": "cottage_front", "glow": "cottage_front_glow", "size_px": Vector2(448, 288), "centre": Vector2(8.5, -4.49), "facing": Vector3.BACK},
	{"name": "CottageSide", "tex": "cottage_side", "glow": "", "size_px": Vector2(224, 288), "centre": Vector2(4.99, -6.25), "facing": Vector3.LEFT},
	{"name": "WestHouseFront", "tex": "harbour_cottage_a", "glow": "harbour_cottage_a_glow", "size_px": Vector2(448, 288), "centre": Vector2(-16.6, -18.59), "base_y": 4.0, "facing": Vector3.BACK},
	{"name": "EastHouseFront", "tex": "harbour_cottage_b", "glow": "harbour_cottage_b_glow", "size_px": Vector2(448, 288), "centre": Vector2(5.8, -18.59), "base_y": 4.0, "facing": Vector3.BACK},
	{"name": "EndHouseFront", "tex": "harbour_cottage_c", "glow": "harbour_cottage_c_glow", "size_px": Vector2(448, 288), "centre": Vector2(12.8, -18.59), "base_y": 4.0, "facing": Vector3.BACK},
]

# Keep the post clear of Rook when facing Tobias from the west.
const EAST_LAMP_X := 5.625

## Upright sprites, feet at pos: {name, tex, pos, flip, solid}. tex under
## res://art/world/props. solid: a collider's width and depth in metres.
const PROPS := [
	{"name": "Crates", "tex": "crates", "pos": Vector3(-15.0, 0, -3.3)},
	{"name": "Net", "tex": "net", "pos": Vector3(-13.6, 0, -3.2)},
	{"name": "BarrelsInn", "tex": "barrels", "pos": Vector3(-11.6, 0, -3.4)},
	{"name": "BarrelDoor", "tex": "barrel", "pos": Vector3(-6.4, 0, -3.5)},
	{"name": "InnSign", "tex": "inn_sign", "pos": Vector3(-3.65, 0, -3.2)},
	{"name": "LampWest", "tex": "lamp_post", "pos": Vector3(-2.2, 0, 2.0)},
	{"name": "LampEast", "tex": "lamp_post", "pos": Vector3(EAST_LAMP_X, 0, 2.0)},
	{"name": "BollardA", "tex": "bollard", "pos": Vector3(-12.0, 0, 2.3)},
	{"name": "BollardB", "tex": "bollard", "pos": Vector3(-6.0, 0, 2.3)},
	{"name": "BollardC", "tex": "bollard", "pos": Vector3(9.5, 0, 2.3)},
	{"name": "BollardD", "tex": "bollard", "pos": Vector3(17.75, 0, 2.3)},
	{"name": "Boat", "tex": "boat", "pos": Vector3(13.8, 0, -2.6)},
	{"name": "GullBoat", "tex": "boat", "pos": GULL_PERCH + Vector3(0.68, 0, -1.02)},
	{"name": "LandingLamp", "tex": "lamp_post", "pos": LANDING + Vector3(1.55, 0, 0.14)},
	{"name": "LandingPots", "tex": "lobster_pots", "pos": Vector3(23.4, 0, -2.6)},
	{"name": "LandingNet", "tex": "net", "pos": Vector3(24.4, 0, -2.7)},
	{"name": "QuayPhone", "tex": "quay_phone", "pos": QUAY_PHONE, "solid": Vector2(0.5, 0.3)},
	{"name": "AdaBowl", "tex": "inn_bowl", "pos": Vector3(7.1, 0, -3.75)},
	# Ada's vegetable patch, where Harrow hauled the seaweed. Clover eats from it in Chapter 6.
	{"name": "AdaVegetables", "tex": "veg_patch", "pos": Vector3(3.0, 0, -7.0), "solid": Vector2(2.4, 0.7)},
	{"name": "Fence", "tex": "fence", "pos": Vector3(13.4, 0, -4.7)},
	{"name": "BushPath", "tex": "bush", "pos": Vector3(2.4, 0, -5.2)},
	{"name": "BushHill", "tex": "bush", "pos": Vector3(-3.4, 2.0, -11.0)},
	{"name": "RockPath", "tex": "rock_small", "pos": Vector3(-2.2, 0, -5.0)},
	{"name": "RockWall", "tex": "rock_small", "pos": Vector3(-3.6, 0, -8.6)},
	{"name": "RockHill", "tex": "rock_small", "pos": Vector3(3.0, 2.0, -12.5), "solid": Vector2(0.8, 0.6)},
	{"name": "LampPath", "tex": "lamp_post", "pos": Vector3(2.1, 2.0, -9.6)},
	# The terraces are the back gardens of the houses on the hill: a fence at
	# the drop, crates by the stairs, pots and baskets left out.
	{"name": "GardenBench", "tex": "bench", "pos": Vector3(-3.2, 4, -19.5), "solid": Vector2(1.85, 0.5)},
	{"name": "GardenShed", "tex": "shed", "pos": Vector3(13.65, 2, -14.4), "solid": Vector2(2.18, 1.2)},
	{"name": "Vegetables", "tex": "veg_patch", "pos": Vector3(-12.9, 4, -18.0), "solid": Vector2(2.4, 0.7)},
	{"name": "FenceT1a", "tex": "fence", "pos": Vector3(-12.5, 2.0, -9.5), "solid": Vector2(1.9, 0.3)},
	{"name": "FenceT1b", "tex": "fence", "pos": Vector3(-10.5, 2.0, -9.5), "solid": Vector2(1.9, 0.3), "flip": true},
	{"name": "CratesLineT1", "tex": "crates", "pos": Vector3(-12.6, 2.0, -14.2), "solid": Vector2(1.7, 0.9)},
	{"name": "BasketT1", "tex": "wicker_basket", "pos": Vector3(-16.8, 2.0, -13.4), "solid": Vector2(1.0, 0.6)},
	{"name": "RockT1West", "tex": "rock_small", "pos": Vector3(-21.2, 2.0, -12.8), "solid": Vector2(0.8, 0.6)},
	{"name": "BarrelStairT1", "tex": "barrel", "pos": Vector3(-4.8, 2.0, -14.3), "solid": Vector2(0.8, 0.7)},
	{"name": "CratesStairT1", "tex": "crates", "pos": Vector3(3.7, 2.0, -14.3), "solid": Vector2(1.7, 0.9)},
	{"name": "PotsT1", "tex": "lobster_pots", "pos": Vector3(10.4, 2.0, -10.1), "solid": Vector2(1.7, 0.8)},
	{"name": "BarrelT1", "tex": "barrel", "pos": Vector3(11.9, 2.0, -10.3), "solid": Vector2(0.8, 0.7)},
	{"name": "RockT1East", "tex": "rock_small", "pos": Vector3(15.0, 2.0, -12.0), "solid": Vector2(0.8, 0.6)},
	{"name": "FenceT2a", "tex": "fence", "pos": Vector3(-21.6, 4.0, -15.5), "solid": Vector2(1.9, 0.3)},
	{"name": "FenceT2b", "tex": "fence", "pos": Vector3(-19.6, 4.0, -15.5), "solid": Vector2(1.9, 0.3), "flip": true},
	{"name": "CratesLineT2", "tex": "crates", "pos": Vector3(-5.7, 4.0, -19.9), "solid": Vector2(1.7, 0.9)},
	{"name": "BasketT2", "tex": "wicker_basket", "pos": Vector3(-9.6, 4.0, -19.2), "solid": Vector2(1.0, 0.6)},
	{"name": "RockT2Stair", "tex": "rock_small", "pos": Vector3(-3.9, 4.0, -15.9), "solid": Vector2(0.8, 0.6)},
	{"name": "RockT2East", "tex": "rock_small", "pos": Vector3(10.2, 4.0, -15.7), "solid": Vector2(0.8, 0.6)},
	{"name": "RockT2West", "tex": "rock_small", "pos": Vector3(-22.6, 4.0, -18.2), "solid": Vector2(0.8, 0.6)},
	{"name": "BarrelsT2", "tex": "barrels", "pos": Vector3(14.4, 4.0, -18.1), "solid": Vector2(1.8, 0.8)},
	{"name": "LampGate", "tex": "lamp_post", "pos": Vector3(18.6, 0, 0.3)},
	# The east barricade, front to back.
	{"name": "BarricadeBarrels", "tex": "barrels", "pos": Vector3(17.0, 0, 0.3)},
	{"name": "BarricadeCrates", "tex": "crates", "pos": Vector3(17.0, 0, -1.2)},
	{"name": "BarricadeNet", "tex": "net", "pos": Vector3(17.1, 0, -2.6)},
	{"name": "BarricadeCratesBack", "tex": "crates", "pos": Vector3(17.0, 0, -4.2)},
	{"name": "BarricadeBarrel", "tex": "barrel", "pos": Vector3(16.9, 0, -6.0)},
	{"name": "BarricadeCratesLawn", "tex": "crates", "pos": Vector3(17.0, 0, -7.8)},
	{"name": "BarricadeCratesT1", "tex": "crates", "pos": Vector3(17.0, 2.0, -10.2)},
	{"name": "BarricadeBarrelsT1", "tex": "barrels", "pos": Vector3(17.0, 2.0, -12.6)},
	{"name": "BarricadeCratesT1b", "tex": "crates", "pos": Vector3(17.0, 2.0, -14.4)},
	{"name": "BarricadeCratesT2", "tex": "crates", "pos": Vector3(17.0, 4.0, -16.2)},
	{"name": "BarricadeNetT2", "tex": "net", "pos": Vector3(17.1, 4.0, -18.2)},
	{"name": "BarricadeCratesT2b", "tex": "crates", "pos": Vector3(17.0, 4.0, -19.8)},
]

## People and creatures: {name, label, frames, pos, facing, hidden_if,
## block_size, scale}. frames is under res://art/world/chars. scale is for
## the 2D stand-ins only (placeholder/), 1.0 once Sol's sprites land.
const NPCS := [
	{"name": "Kit", "label": "kit", "frames": "kit", "pos": Vector3(10.8, 0, -3.1), "facing": "left"},
	{"name": "Tobias", "label": "keeper", "frames": "tobias", "pos": Vector3(7.2, 0, 1.0), "facing": "left",
		"lantern": {"color": Color("#EEA964"), "energy": 1.2, "radius": 4.0}},
	{"name": "Lad", "label": "lad", "frames": "lad", "pos": Vector3(17.0, 0, 1.7), "facing": "left", "hidden_if": "lad_gone",
		"block_size": Vector3(1.2, 2.0, 1.8)},
	{"name": "Gull", "label": "gull", "frames": "gull", "pos": GULL_PERCH, "facing": "left", "hidden_if": "gull_befriended",
		"shadow": "small"},
]

## Story hotspots, boxes standing on the ground at pos: {name, id, label, kind,
## pos, size, requires, hidden_if, required}.
const TRIGGERS := [
	{"name": "MarshPath", "id": "marsh_path", "label": "marsh_path", "kind": "examine", "pos": Vector3(24, 0, -0.5), "size": Vector3(0.55, 2, 2.3)},
	{"name": "HillRoad", "id": "hill_road", "label": "hill_road", "kind": "examine", "pos": Vector3(0, 4, -19.91), "size": Vector3(3, 1.5, 0.92)},
	{"name": "PierEnd", "id": "pier_end", "label": "pier_end", "kind": "examine", "pos": Vector3(4.0, 0, 13.5), "size": Vector3(2, 1.5, 1), "required": true},
	{"name": "AdaDoor", "id": "ada_door", "label": "ada_door", "kind": "examine", "pos": Vector3(8.5, 0, -4.4), "size": Vector3(1.4, 2, 0.6), "required": true},
	{"name": "AdaBowl", "id": "ada_bowl", "label": "ada_bowl", "kind": "examine", "pos": Vector3(7.1, 0, -3.75), "size": Vector3(0.6, 1, 0.5)},
	{"name": "InnDoor", "id": "inn_door", "label": "inn_door", "kind": "examine", "pos": Vector3(-9.0, 0, -3.9), "size": Vector3(1.4, 2, 0.6)},
	{"name": "QuaySteps", "id": "quay_steps", "label": "quay_steps", "kind": "step", "pos": LANDING, "size": Vector3(2, 1, 1.2), "requires": "gull_befriended", "hidden_if": "quay_steps_searched", "required": true},
]

## {name, pos, color, energy, radius, shadow, flicker, source, reflect}.
## source is the prop or wall node the light comes from; a light with no
## visible source makes no sense on screen. reflect: the water draws its
## reflection (only lamps on the edge are close enough to be seen in it).
const LAMP_HEAD := 2.85
const LIGHTS := [
	{"name": "InnWindowsWest", "pos": Vector3(-12, 2.6, -3.6), "color": Color("#F8C786"), "energy": 2.2, "radius": 5.0, "shadow": false, "flicker": 0.04, "source": "InnFront"},
	{"name": "InnDoorLantern", "pos": Vector3(-9, 2.8, -3.6), "color": Color("#EEA964"), "energy": 2.6, "radius": 5.0, "shadow": false, "flicker": 0.1, "source": "InnFront"},
	{"name": "InnWindowsEast", "pos": Vector3(-6, 2.6, -3.6), "color": Color("#F8C786"), "energy": 2.2, "radius": 5.0, "shadow": false, "flicker": 0.04, "source": "InnFront"},
	{"name": "InnSideWindow", "pos": Vector3(-3.5, 2.6, -6), "color": Color("#F8C786"), "energy": 1.0, "radius": 4.0, "shadow": false, "flicker": 0.04, "source": "InnSide"},
	{"name": "CottageCrack", "pos": Vector3(8.5, 1.6, -4.2), "color": Color("#EEA964"), "energy": 0.25, "radius": 2.0, "shadow": false, "flicker": 0.15, "source": "CottageFront"},
	{"name": "PathLantern", "pos": Vector3(2.1, 2.0 + LAMP_HEAD, -9.5), "color": Color("#EEA964"), "energy": 2.2, "radius": 7.0, "shadow": false, "flicker": 0.06, "source": "LampPath"},
	{"name": "LampWestLight", "pos": Vector3(-2.2, LAMP_HEAD, 2.1), "color": Color("#EEA964"), "energy": 4.6, "radius": 10.0, "shadow": true, "flicker": 0.06, "source": "LampWest", "reflect": true},
	{"name": "LampEastLight", "pos": Vector3(EAST_LAMP_X, LAMP_HEAD, 2.1), "color": Color("#EEA964"), "energy": 4.6, "radius": 10.0, "shadow": true, "flicker": 0.06, "source": "LampEast", "reflect": true},
	# Lights the lad's gate and Gull (and the fight there). No shadow: the
	# budget is spent on the two main lamps.
	{"name": "LandingLight", "pos": LANDING + Vector3(1.55, LAMP_HEAD, 0.24), "color": Color("#EEA964"), "energy": 3.3, "radius": 7.0, "shadow": false, "flicker": 0.05, "source": "LandingLamp", "reflect": true},
	{"name": "LampGateLight", "pos": Vector3(18.6, LAMP_HEAD, 0.4), "color": Color("#EEA964"), "energy": 2.6, "radius": 9.0, "shadow": false, "flicker": 0.06, "source": "LampGate", "reflect": true},
	{"name": "WestHouseLeft", "pos": Vector3(-18.65, 6.45, -18.05), "color": Color("#F8C786"), "energy": 1.45, "radius": 4.4, "shadow": false, "flicker": 0.04, "source": "WestHouseFront"},
	{"name": "WestHouseRight", "pos": Vector3(-14.55, 6.45, -18.05), "color": Color("#F8C786"), "energy": 1.45, "radius": 4.4, "shadow": false, "flicker": 0.04, "source": "WestHouseFront"},
	{"name": "EastHouseLeft", "pos": Vector3(3.75, 6.45, -18.05), "color": Color("#F8C786"), "energy": 1.45, "radius": 4.4, "shadow": false, "flicker": 0.04, "source": "EastHouseFront"},
	{"name": "EastHouseRight", "pos": Vector3(7.85, 6.45, -18.05), "color": Color("#F8C786"), "energy": 1.45, "radius": 4.4, "shadow": false, "flicker": 0.04, "source": "EastHouseFront"},
]

## The lights on each outdoor map that hang from a street lamp, not a
## window, a grave candle or an actor's fill. LightAir hangs its shafts on
## them and the builder gives each a pool on the ground.
static func street_lamp(id: String, fixture: String) -> bool:
	match id:
		"harbour": return fixture in ["LampWestLight", "LampEastLight", "LandingLight", "LampGateLight", "PathLantern"]
		"city_walk": return fixture.begins_with("Lamp")
		"marsh", "cannery": return true # All stationary omni lights here are posts.
		_: return fixture.begins_with("Post") or fixture == "Stop"

## Moonlight: dim, cool, from the upper left and a little in front, so the
## camera-facing walls and steps get form. {rotation_degrees, color, energy}.
const MOON := {"rotation": Vector3(-50, -35, 0), "color": Color("#9DB4D8"), "energy": 0.5,
	# The moon hangs upper left in the sky; being at infinity it keeps this
	# x offset from the camera, and so does its glade on the water.
	"sky_offset_x": -5.0, "glade_width": 3.4, "glade_color": Color("#C9D6EA"), "glade_strength": 1.8, "sheen": 0.08}

## Invisible collision walls: {name, min, max}.
const WALLS := [
	{"name": "EdgeWest", "min": Vector3(-24, -1, 2.6), "max": Vector3(3, 3, 3.0)},
	{"name": "EdgeEast", "min": Vector3(5, -1, 2.6), "max": Vector3(24, 3, 3.0)},
	{"name": "PierWest", "min": Vector3(2.6, -1, 2.6), "max": Vector3(3, 3, 14.4)},
	{"name": "PierEast", "min": Vector3(5, -1, 2.6), "max": Vector3(5.4, 3, 14.4)},
	{"name": "PierEnd", "min": Vector3(2.6, -1, 14), "max": Vector3(5.4, 3, 14.4)},
	{"name": "BoundWest", "min": Vector3(-24.4, -1, -24), "max": Vector3(-24, 6, 3)},
	{"name": "BoundEast", "min": Vector3(24, -1, -24), "max": Vector3(24.4, 6, 3)},
	{"name": "BoundNorth", "min": Vector3(-24.4, -1, -20.4), "max": Vector3(24.4, 8, -20.0)},
	{"name": "LampPathPost", "min": Vector3(1.95, 2.0, -9.75), "max": Vector3(2.25, 4.5, -9.45)},
	# Crates and barrels shut the east quay from the terrace wall down to the
	# lad, who fills the last gap to the water (his block_size, NPCS).
	{"name": "EastBarricade", "min": Vector3(16.4, -1, -9.2), "max": Vector3(17.6, 3, 0.8)},
	# It carries on up both terraces, or Rook walks round it on the hill and
	# drops down behind the lad.
	{"name": "EastBarricadeT1", "min": Vector3(16.4, 1, -15.2), "max": Vector3(17.6, 5, -9.0)},
	{"name": "EastBarricadeT2", "min": Vector3(16.4, 3, -20.4), "max": Vector3(17.6, 7, -15.0)},
]

## Lamp glass drawn over-bright on top of its prop: {prop tex: region in px}.
const PROP_GLOWS := {
	"lamp_post": Rect2(12, 30, 26, 28),
}

## Fog banks: {name, pos, size, density}.
const FOG_BANKS := [
	{"name": "BankWest", "pos": Vector3(-37, 1, -4), "size": Vector3(10, 6, 30), "density": 0.2},
	{"name": "BankEast", "pos": Vector3(37, 1, -4), "size": Vector3(10, 6, 30), "density": 0.2},
	{"name": "BankSea", "pos": Vector3(0, -1, 18), "size": Vector3(86, 3, 24), "density": 0.12},
]

## Ground dressing, scattered with a fixed seed: {name, y, x, z}. Areas where
## tufts, flowers and pebbles stand. Paths and buildings are kept clear by
## SCATTER_KEEP_OUT ({min, max} on x and z).
const SCATTER_SEED := 7
const SCATTER_DENSITY := 0.5  # items per square metre
## Items come in clumps of 1 to CLUMP_MAX within CLUMP_RADIUS metres.
const CLUMP_MAX := 3
const CLUMP_RADIUS := 0.35
const SCATTER_AREAS := [
	{"name": "Lawn", "y": 0.0, "x": Vector2(-26, 26), "z": Vector2(-8.8, -4.3)},
	{"name": "Terrace1", "y": 2.0, "x": Vector2(-26, 26), "z": Vector2(-14.8, -9.3)},
	{"name": "Terrace2", "y": 4.0, "x": Vector2(-26, 26), "z": Vector2(-20.7, -15.3)},
	{"name": "Terrace3", "y": 7.0, "x": Vector2(-26, 26), "z": Vector2(-26.0, -21.3)},
]
const SCATTER_KEEP_OUT := [
	{"min": Vector2(-1.9, -21.0), "max": Vector2(1.9, 0)},
	{"min": Vector2(-14.3, -8.3), "max": Vector2(-3.7, -3.7)},
	{"min": Vector2(4.7, -8.3), "max": Vector2(12.3, -4.2)},
	{"min": Vector2(1.6, -10.0), "max": Vector2(2.6, -9.2)},
]
## {tex, weight, sway}: sway is the wind lean of the top edge in texels.
const SCATTER_KINDS := [
	{"tex": "tuft_a", "weight": 3, "sway": 3.0}, {"tex": "tuft_b", "weight": 3, "sway": 3.0},
	{"tex": "tuft_c", "weight": 2, "sway": 3.0}, {"tex": "flowers_a", "weight": 1, "sway": 2.0},
	{"tex": "flowers_b", "weight": 1, "sway": 2.0}, {"tex": "pebbles", "weight": 1},
]
## Ivy hanging over each terrace wall's top edge, one 2 m sprite per step.
const FRINGE_TEX := "weeds_wall"
const FRINGE_SWAY := 2.0
## Sol's night sky on cards hung off the camera (as if at infinity). Card
## units are metres at `distance`, measured from the view axis; texel_m
## keeps sky pixels the size of world pixels on the crest, ~34 m out.
## Vic picked sky_b (cloud banks, 12-11) over sky_a (clear).
const SKY := {
	"tex": "sky_b", "distance": 100.0, "texel_m": 0.046, "bottom_y": 11.0,
	"parallax": 0.25, "moon": Vector2(-12.0, 21.0), "moon_energy": 2.2,
	"clouds_y": 18.5, "clouds_speed": 0.004,
	# Far out on a headland, so only its top shows over the hill.
	"lighthouse": {"x": 24.0, "top_y": 25.5, "glow": 3.0, "pulse": 0.9},
}
## Skyline flats on the crest of terrace 3 (backdrops/), billboard off.
## sway in texels; glow = backdrops/<tex>_glow at glow energy.
const SKYLINE := [
	{"name": "TreeWest", "tex": "tree_a", "pos": Vector3(-17.0, 7, -23.5), "sway": 4.0},
	{"name": "Chapel", "tex": "chapel", "pos": Vector3(-9.0, 7, -24.5), "glow": 2.0},
	{"name": "HillRoofs", "tex": "hill_roofs", "pos": Vector3(2.5, 7, -25.0)},
	{"name": "TreeMid", "tex": "tree_b", "pos": Vector3(8.5, 7, -23.0), "sway": 4.0},
	{"name": "TreeEast", "tex": "tree_a", "pos": Vector3(25.0, 7, -23.5), "sway": 4.0},
]

## Look pass 3 set dressing, upright sprites with feet at pos (props/):
## {name, tex, pos, sway (texels), hang (swings from the top), bob (texels),
## glow (bright pixels glow)}. The boat's canvas has 24 rows under its
## waterline; the foreground posts and net stand in the water near the
## camera, where the tilt-shift blurs them.
const WATER_Y := -1.6
const DRESSING := [
	{"name": "TreeByInn", "dir": "backdrops", "tex": "tree_b", "pos": Vector3(-3.45, 0, -8.6), "sway": 4.0},
	{"name": "TreeByCottage", "dir": "backdrops", "tex": "tree_a", "pos": Vector3(3.45, 0, -8.65), "sway": 4.0},
	{"name": "TreeByBoat", "dir": "backdrops", "tex": "tree_b", "pos": Vector3(13.6, 0, -8.6), "sway": 4.0, "flip": true},
	{"name": "TreeWestHill", "dir": "backdrops", "tex": "tree_a", "pos": Vector3(-6.6, 2, -14.6), "sway": 4.0},
	{"name": "IvyInn", "tex": "ivy", "pos": Vector3(-12.45, 4.78, -3.53), "sway": 2.0, "hang": true},
	{"name": "IvyCottage", "tex": "ivy", "pos": Vector3(10.45, 3.28, -4.03), "sway": 2.0, "hang": true, "flip": true},
	{"name": "IvyPath", "tex": "ivy", "pos": Vector3(3.55, 0.76, -8.86), "sway": 2.0, "hang": true},
	{"name": "IvyTerrace", "tex": "ivy", "pos": Vector3(-3.6, 2.76, -14.86), "sway": 2.0, "hang": true, "flip": true},
	{"name": "IvyBoat", "tex": "ivy", "pos": Vector3(14.25, 0.76, -8.86), "sway": 2.0, "hang": true, "flip": true},
	{"name": "GorseFoot", "tex": "gorse", "pos": Vector3(3.2, 0, -4.7), "sway": 2.0},
	{"name": "GorseWest", "tex": "gorse", "pos": Vector3(-3.35, 0, -7.9), "sway": 2.0, "flip": true},
	{"name": "GorseCottage", "tex": "gorse", "pos": Vector3(12.5, 0, -5.2), "sway": 2.0},
	{"name": "GorseEast", "tex": "gorse", "pos": Vector3(20.0, 0, -4.1), "sway": 2.0, "flip": true},
	{"name": "GorseInn", "tex": "gorse", "pos": Vector3(-15.4, 0, -4.5), "sway": 2.0, "flip": true},
	{"name": "GorseTerrace", "tex": "gorse", "pos": Vector3(-4.1, 2, -10.0), "sway": 2.0},
	{"name": "GorseHigh", "tex": "gorse", "pos": Vector3(4.6, 4, -15.6), "sway": 2.0},
	# Back gardens on the terraces. Lines hang between a tree and the crates.
	{"name": "TreeT1West", "dir": "backdrops", "tex": "tree_b", "pos": Vector3(-18.5, 2, -14.6), "sway": 4.0},
	{"name": "LineT1", "tex": "washing_line", "pos": Vector3(-15.8, 2.0, -14.0), "sway": 4.0, "hang": true, "flip": true},
	{"name": "GorseT1West", "tex": "gorse", "pos": Vector3(-22.4, 2, -10.2), "sway": 2.0, "flip": true},
	{"name": "GorseT1Wall", "tex": "gorse", "pos": Vector3(-9.4, 2, -14.4), "sway": 2.0},
	{"name": "BushT1a", "tex": "bush", "pos": Vector3(-16.4, 2, -10.0), "sway": 1.0},
	{"name": "BushT1b", "tex": "bush", "pos": Vector3(-10.8, 2, -11.7), "sway": 1.0},
	{"name": "FlowersT1a", "tex": "flowers_a", "pos": Vector3(-14.2, 2, -10.4), "sway": 2.0},
	{"name": "FlowersT1b", "tex": "flowers_b", "pos": Vector3(-13.7, 2, -10.65), "sway": 2.0},
	{"name": "FlowersT1c", "tex": "flowers_a", "pos": Vector3(-20.7, 2, -12.2), "sway": 2.0},
	{"name": "FlowersT1d", "tex": "flowers_b", "pos": Vector3(-7.9, 2, -12.9), "sway": 2.0},
	{"name": "TreeT1East", "dir": "backdrops", "tex": "tree_a", "pos": Vector3(8.0, 2, -14.6), "sway": 4.0, "flip": true},
	{"name": "GorseT1East", "tex": "gorse", "pos": Vector3(11.8, 2, -14.4), "sway": 2.0},
	{"name": "GorseT1Lamp", "tex": "gorse", "pos": Vector3(5.0, 2, -10.3), "sway": 2.0, "flip": true},
	{"name": "BushT1c", "tex": "bush", "pos": Vector3(6.1, 2, -13.6), "sway": 1.0},
	{"name": "BushT1d", "tex": "bush", "pos": Vector3(13.4, 2, -12.6), "sway": 1.0},
	{"name": "FlowersT1e", "tex": "flowers_a", "pos": Vector3(5.6, 2, -11.6), "sway": 2.0},
	{"name": "FlowersT1f", "tex": "flowers_b", "pos": Vector3(6.05, 2, -11.85), "sway": 2.0},
	{"name": "FlowersT1g", "tex": "flowers_a", "pos": Vector3(9.8, 2, -12.6), "sway": 2.0},
	{"name": "FlowersT1h", "tex": "flowers_b", "pos": Vector3(14.85, 2, -13.55), "sway": 2.0},
	{"name": "TreeT2West", "dir": "backdrops", "tex": "tree_a", "pos": Vector3(-10.9, 4, -20.3), "sway": 4.0},
	{"name": "LineT2", "tex": "washing_line", "pos": Vector3(-8.7, 4.0, -19.8), "sway": 4.0, "hang": true},
	{"name": "TreeT2East", "dir": "backdrops", "tex": "tree_b", "pos": Vector3(1.95, 4, -18.5), "sway": 4.0, "flip": true},
	{"name": "GorseT2West", "tex": "gorse", "pos": Vector3(-20.6, 4, -20.0), "sway": 2.0},
	{"name": "GorseT2East", "tex": "gorse", "pos": Vector3(8.8, 4, -15.7), "sway": 2.0, "flip": true},
	{"name": "BushT2a", "tex": "bush", "pos": Vector3(-17.0, 4, -16.0), "sway": 1.0},
	{"name": "BushT2b", "tex": "bush", "pos": Vector3(-11.2, 4, -17.6), "sway": 1.0},
	{"name": "BushT2c", "tex": "bush", "pos": Vector3(15.6, 4, -16.6), "sway": 1.0},
	{"name": "FlowersT2a", "tex": "flowers_a", "pos": Vector3(-15.2, 4, -18.1), "sway": 2.0},
	{"name": "FlowersT2b", "tex": "flowers_b", "pos": Vector3(-14.75, 4, -18.35), "sway": 2.0},
	{"name": "FlowersT2c", "tex": "flowers_a", "pos": Vector3(-7.8, 4, -16.0), "sway": 2.0},
	{"name": "FlowersT2d", "tex": "flowers_b", "pos": Vector3(7.5, 4, -18.2), "sway": 2.0},
	{"name": "FlowersT2e", "tex": "flowers_a", "pos": Vector3(7.95, 4, -17.95), "sway": 2.0},
	{"name": "FlowersT2f", "tex": "flowers_b", "pos": Vector3(13.4, 4, -15.8), "sway": 2.0},
	{"name": "MooredBoat", "tex": "moored_boat", "pos": Vector3(-2.0, WATER_Y - 24.0 / WorldScale.TEXELS_PER_METRE, 6.0), "bob": 2.0},
	{"name": "StringLanterns", "tex": "string_lanterns", "pos": Vector3(-9.0, 4.4, -3.85), "glow": 10.0},
	{"name": "WashingLine", "tex": "washing_line", "pos": Vector3(14.5, 2.0, -9.6), "sway": 4.0, "hang": true},
	{"name": "LobsterPotsInn", "tex": "lobster_pots", "pos": Vector3(-4.9, 0, -3.4)},
	{"name": "LobsterPotsCottage", "tex": "lobster_pots", "pos": Vector3(11.4, 0, -3.9)},
	{"name": "FgPostWest", "tex": "fg_post_rope", "pos": Vector3(-8.0, -2.4, 8.6)},
	{"name": "FgPostEast", "tex": "fg_post_rope", "pos": Vector3(12.5, -2.4, 8.8)},
	{"name": "FgNet", "tex": "fg_net_hanging", "pos": Vector3(5.3, -2.4, 8.5), "sway": 2.0, "hang": true},
]
## Rain puddles lying flat on the quay: {tex, pos}.
const PUDDLES := [
	{"tex": "puddle_a", "pos": Vector3(-7.5, 0.012, 1.0)}, {"tex": "puddle_b", "pos": Vector3(1.2, 0.012, 1.6)},
	{"tex": "puddle_a", "pos": Vector3(10.5, 0.012, 0.8)}, {"tex": "puddle_b", "pos": Vector3(-1.0, 0.012, -2.2)},
]
## Pixel particles (fx/ frames, shaders/fx.gdshader): {name, frames, pos,
## box (half extents), amount, life, dir, spread, speed (min, max), gravity,
## fps, energy, billboard (1 face camera, 2 turn about Y), turb, fade,
## by_age}. Moths and dust are added at every lamp head by the builder.
const INN_SMOKE := {
	"frames": ["chimney_smoke_0", "chimney_smoke_1", "chimney_smoke_2", "chimney_smoke_3"],
	"box": Vector3(0.05, 0, 0.05), "amount": 3, "life": 3.5, "dir": Vector3(0.45, 1, 0),
	"spread": 3.0, "speed": Vector2(0.46, 0.55), "energy": 0.38, "billboard": 2, "fade": true, "by_age": true,
}
const FX := [
	{"name": "Mist", "frames": ["mist_wisp"], "pos": Vector3(0, WATER_Y + 0.25, 7.5), "box": Vector3(26, 0.1, 4.5),
		"amount": 10, "life": 40.0, "dir": Vector3.RIGHT, "spread": 4.0, "speed": Vector2(0.15, 0.3),
		"energy": 0.5, "billboard": 2, "fade": true},
	{"name": "QuayMist", "frames": ["mist_wisp"], "pos": Vector3(2, 0.06, 0.4), "box": Vector3(24, 0.03, 1.8),
		"amount": 12, "life": 34.0, "dir": Vector3.LEFT, "spread": 4.0, "speed": Vector2(0.08, 0.16),
		"energy": 1.4, "billboard": 2, "fade": true},
	{"name": "Leaves", "frames": ["leaf_0", "leaf_1"], "pos": Vector3(4, 6.5, -19.5), "box": Vector3(20, 1, 1.5),
		"amount": 5, "life": 9.0, "dir": Vector3(1, -0.2, 0.4), "spread": 20.0, "speed": Vector2(0.6, 1.0),
		"gravity": Vector3(0, -0.15, 0), "fps": 6.0, "energy": 0.8, "turb": 1.0, "fade": true},
	{"name": "Terns", "frames": ["tern_0", "tern_1"], "pos": Vector3(-34, 10, 2), "box": Vector3(1, 1.5, 4),
		"amount": 2, "life": 30.0, "dir": Vector3.RIGHT, "spread": 4.0, "speed": Vector2(2.0, 2.6),
		"fps": 4.0, "energy": 0.8},
]
const LAMP_FX := {
	"moths": {"frames": ["moth_0", "moth_1"], "box": Vector3(0.29, 0.25, 0.25), "amount": 3, "life": 2.0,
		"spread": 180.0, "speed": Vector2(0.12, 0.26), "fps": 10.0, "energy": 1.1, "turb": 0.55, "fade": true},
	"dust": {"frames": ["dust"], "box": Vector3(0.65, 0.8, 0.65), "amount": 5, "life": 5.0, "dir": Vector3.UP,
		"spread": 180.0, "speed": Vector2(0.02, 0.06), "gravity": Vector3(0, 0.01, 0), "energy": 0.9, "fade": true},
}
const EMBERS := {"frames": ["ember_a", "ember_b"], "box": Vector3(0.025, 0.02, 0.01),
	"amount": 2, "life": 0.65, "dir": Vector3.UP, "spread": 12.0, "speed": Vector2(0.18, 0.32),
	"gravity": Vector3(0, 0.15, 0), "fps": 5.0, "energy": 1.1, "fade": true}
## Rain, round the camera rig (positions relative to it): --dev-weather=rain.
const RAIN := [
	{"name": "Rain", "frames": ["rain_streak"], "pos": Vector3(0, 9, 0), "box": Vector3(20, 1, 12),
		"amount": 1000, "life": 1.1, "dir": Vector3(0.12, -1, 0), "spread": 0.0, "speed": Vector2(11, 13),
		"energy": 1.3, "billboard": 2},
	{"name": "Splashes", "frames": ["splash_0", "splash_1", "splash_2"], "pos": Vector3(0, 0.12, 0.5),
		"box": Vector3(18, 0, 3), "amount": 90, "life": 0.3, "speed": Vector2(0, 0), "energy": 0.8, "by_age": true},
	{"name": "Ripples", "frames": ["ripple_0", "ripple_1", "ripple_2", "ripple_3"], "pos": Vector3(0, WATER_Y + 0.02, 8),
		"box": Vector3(18, 0, 4), "amount": 60, "life": 0.5, "speed": Vector2(0, 0), "energy": 0.7, "by_age": true},
]

## Depth of the normal maps on blocks (StandardMaterial3D.normal_scale).
const NORMAL_SCALE := 2.0
const FRINGE_X := Vector2(-26, 26)
