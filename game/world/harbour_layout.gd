class_name HarbourLayout
extends RefCounted
## The harbour as data: blocks, facades, props, lights and walls. Metres;
## x east, z toward the camera, y up; quay top at y 0. build_harbour.gd turns
## this into maps/harbour.tscn. Composition follows art/target/style_a_16bit.png.

const QUAY_TOP_Y := 0.0
const QUAY_EDGE_Z := 2.6
const PIER_X := Vector2(3.0, 5.0)
const PIER_END_Z := 14.0
const SPAWN := Vector3(0, 0, 1)

## {name, min, max, tex, rough, solid}. tex is relative to res://art/world/textures.
const BLOCKS := [
	{"name": "QuaySlab", "min": Vector3(-16, -0.2, -4), "max": Vector3(16, 0, 0), "tex": "cobbles"},
	{"name": "QuayWet", "min": Vector3(-16, -0.2, 0), "max": Vector3(16, 0, 2.6), "tex": "cobbles_wet", "rough": 0.3},
	{"name": "QuayWall", "min": Vector3(-16, -2.4, 2.2), "max": Vector3(16, -0.2, 2.6), "tex": "quay_wall"},
	{"name": "PierDeck", "min": Vector3(3, -0.25, 2.6), "max": Vector3(5, -0.05, 14), "tex": "planks"},
	{"name": "Inn", "min": Vector3(-14, 0, -8), "max": Vector3(-4, 6, -4), "tex": "plaster_wall"},
	{"name": "Cottage", "min": Vector3(5, 0, -8), "max": Vector3(12, 4.5, -4.5), "tex": "stone_wall"},
	{"name": "HillLeft", "min": Vector3(-16, 0, -10), "max": Vector3(-1.5, 1.2, -4), "tex": "grass"},
	{"name": "HillRight", "min": Vector3(1.5, 0, -10), "max": Vector3(16, 1.2, -4.5), "tex": "grass"},
	{"name": "HillMid", "min": Vector3(-16, 0, -16), "max": Vector3(16, 2.6, -10), "tex": "grass"},
	{"name": "HillTop", "min": Vector3(-16, 0, -24), "max": Vector3(16, 4.0, -16), "tex": "grass"},
	{"name": "RockLeft", "min": Vector3(-4.5, 1.2, -9.5), "max": Vector3(-2.0, 2.2, -7.5), "tex": "rock"},
	{"name": "RockRight", "min": Vector3(2.0, 2.6, -14.5), "max": Vector3(4.8, 3.6, -12.0), "tex": "rock"},
]

## Pier posts: 0.25 m square, visual only.
const POST_XS := [3.0, 5.0]
const POST_ZS := [3.5, 6.0, 8.5, 11.0, 13.5]
const POST_Y := Vector2(-3.0, 0.6)

## Stair flights up the hill path: {x, z_from, z_to, y_from, y_to, count}.
const STEPS := [
	{"x": Vector2(-1.5, 1.5), "z_from": -4.0, "z_to": -10.0, "y_from": 0.0, "y_to": 1.2, "count": 4},
	{"x": Vector2(-1.5, 1.5), "z_from": -10.0, "z_to": -16.0, "y_from": 1.2, "y_to": 2.6, "count": 5},
	{"x": Vector2(-1.5, 1.5), "z_from": -16.0, "z_to": -22.0, "y_from": 2.6, "y_to": 4.0, "count": 5},
]

## Roofs as prisms: {name, min, max} of the roof volume; the ridge runs along x.
const ROOFS := [
	{"name": "InnRoof", "min": Vector3(-14.4, 6, -8.4), "max": Vector3(-3.6, 9, -3.6)},
	{"name": "CottageRoof", "min": Vector3(4.6, 4.5, -8.4), "max": Vector3(12.4, 7, -4.1)},
]

## Wall faces: {name, tex, glow, size_px, centre_x, centre_z, facing}. facing is
## the outward normal. Bottom edge sits on y 0.
const FACADES := [
	{"name": "InnFront", "tex": "inn_front", "glow": "inn_front_glow", "size_px": Vector2(320, 192), "centre": Vector2(-9, -3.99), "facing": Vector3.BACK},
	{"name": "InnSide", "tex": "inn_side", "glow": "inn_side_glow", "size_px": Vector2(128, 192), "centre": Vector2(-3.99, -6), "facing": Vector3.RIGHT},
	{"name": "CottageFront", "tex": "cottage_front", "glow": "cottage_front_glow", "size_px": Vector2(224, 144), "centre": Vector2(8.5, -4.49), "facing": Vector3.BACK},
	{"name": "CottageSide", "tex": "cottage_side", "glow": "", "size_px": Vector2(112, 144), "centre": Vector2(4.99, -6.25), "facing": Vector3.LEFT},
]

## Upright sprites, feet at pos: {name, tex, pos}. tex under res://art/world/props.
const PROPS := [
	{"name": "Crates", "tex": "crates", "pos": Vector3(-15.0, 0, -3.3)},
	{"name": "Net", "tex": "net", "pos": Vector3(-13.6, 0, -3.2)},
	{"name": "BarrelsInn", "tex": "barrels", "pos": Vector3(-11.6, 0, -3.4)},
	{"name": "BarrelDoor", "tex": "barrel", "pos": Vector3(-6.4, 0, -3.5)},
	{"name": "InnSign", "tex": "inn_sign", "pos": Vector3(-3.0, 0, -3.2)},
	{"name": "LampWest", "tex": "lamp_post", "pos": Vector3(-2.2, 0, 2.0)},
	{"name": "LampEast", "tex": "lamp_post", "pos": Vector3(6.2, 0, 2.0)},
	{"name": "BollardA", "tex": "bollard", "pos": Vector3(-12.0, 0, 2.3)},
	{"name": "BollardB", "tex": "bollard", "pos": Vector3(-6.0, 0, 2.3)},
	{"name": "BollardC", "tex": "bollard", "pos": Vector3(9.5, 0, 2.3)},
	{"name": "BollardD", "tex": "bollard", "pos": Vector3(14.0, 0, 2.3)},
	{"name": "Boat", "tex": "boat", "pos": Vector3(13.8, 0, -2.6)},
	{"name": "Fence", "tex": "fence", "pos": Vector3(13.4, 0, -4.7)},
	{"name": "BushPath", "tex": "bush", "pos": Vector3(2.4, 1.2, -5.2)},
	{"name": "BushHill", "tex": "bush", "pos": Vector3(-3.4, 2.6, -11.0)},
	{"name": "RockPath", "tex": "rock_small", "pos": Vector3(-2.2, 1.2, -5.0)},
	{"name": "RockHill", "tex": "rock_small", "pos": Vector3(3.0, 2.6, -11.5)},
]

## {name, pos, color, energy, radius, shadow, flicker}
const LIGHTS := [
	{"name": "InnWindowsWest", "pos": Vector3(-12, 2.6, -3.3), "color": Color("#F8C786"), "energy": 0.8, "radius": 5.0, "shadow": false, "flicker": 0.04},
	{"name": "InnDoorLantern", "pos": Vector3(-9, 2.8, -3.4), "color": Color("#EEA964"), "energy": 1.0, "radius": 5.0, "shadow": false, "flicker": 0.1},
	{"name": "InnWindowsEast", "pos": Vector3(-6, 2.6, -3.3), "color": Color("#F8C786"), "energy": 0.8, "radius": 5.0, "shadow": false, "flicker": 0.04},
	{"name": "InnSideWindow", "pos": Vector3(-3.4, 2.6, -6), "color": Color("#F8C786"), "energy": 0.5, "radius": 3.5, "shadow": false, "flicker": 0.04},
	{"name": "CottageCrack", "pos": Vector3(8.5, 1.6, -4.0), "color": Color("#EEA964"), "energy": 0.25, "radius": 2.0, "shadow": false, "flicker": 0.15},
	{"name": "LampWestLight", "pos": Vector3(-2.2, 3.3, 2.0), "color": Color("#EEA964"), "energy": 1.4, "radius": 8.0, "shadow": true, "flicker": 0.06},
	{"name": "LampEastLight", "pos": Vector3(6.2, 3.3, 2.0), "color": Color("#EEA964"), "energy": 1.4, "radius": 8.0, "shadow": true, "flicker": 0.06},
]

## Invisible collision walls: {name, min, max}.
const WALLS := [
	{"name": "EdgeWest", "min": Vector3(-16, -1, 2.6), "max": Vector3(3, 3, 3.0)},
	{"name": "EdgeEast", "min": Vector3(5, -1, 2.6), "max": Vector3(16, 3, 3.0)},
	{"name": "PierWest", "min": Vector3(2.6, -1, 2.6), "max": Vector3(3, 3, 14.4)},
	{"name": "PierEast", "min": Vector3(5, -1, 2.6), "max": Vector3(5.4, 3, 14.4)},
	{"name": "PierEnd", "min": Vector3(2.6, -1, 14), "max": Vector3(5.4, 3, 14.4)},
	{"name": "BoundWest", "min": Vector3(-16.4, -1, -24), "max": Vector3(-16, 6, 3)},
	{"name": "BoundEast", "min": Vector3(16, -1, -24), "max": Vector3(16.4, 6, 3)},
]
