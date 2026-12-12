class_name MarshLayout
extends RefCounted
## Contiguous, non-overlapping rectangles. Their shared edges are the
## openings onto the duckboards. Outside edges stop feet at the water.

const SPAWN := Vector3(-16.5, 0, 2)
const BANKS := [
	Rect2i(-18, -1, 9, 6), Rect2i(-4, -7, 8, 7),
	Rect2i(9, -1, 9, 6), Rect2i(23, -1, 7, 6),
]
# Centreline depth at the west and east shores of each bank.
const TRAILS := {-18: Vector2(2,1), -4: Vector2(-4,-4), 9: Vector2(1,2), 23: Vector2(2,1)}
const BOARDS := [
	Rect2i(-9, 0, 3, 2), Rect2i(-6, -5, 2, 7),
	Rect2i(4, -5, 3, 2), Rect2i(7, -5, 2, 7), Rect2i(18, 1, 5, 2),
]
const LAMPS := [Vector2(-17.45, 0.05), Vector2(-8.5, -0.14), Vector2(-3.75, -5.8),
	Vector2(5.64, -5.14), Vector2(10.2, -0.4), Vector2(18.12, 0.82), Vector2(28.75, 0.2)]
const CAST := [
	{"name": "Ferris", "label": "ferris", "frames": "ferris", "pos": Vector3(17.92,0,2),
		"facing": "left", "block_size": Vector3(0.5,2,2.08), "hidden_if": "gate_open"},
	{"name": "Tinclaw", "label": "wild_tinclaw", "frames": "tinclaw", "pos": Vector3(-11.5,0,3.3),
		"facing": "left", "shadow": "small", "hidden_if": "tinclaw_befriended"},
	{"name": "Haarmoth", "label": "wild_haarmoth", "frames": "haarmoth", "pos": Vector3(1.8,0,-5.55),
		"facing": "left", "shadow": "small", "hidden_if": "haarmoth_befriended"},
]


static func on_boards(pos: Vector3) -> bool:
	for deck in BOARDS:
		if Rect2(deck).has_point(Vector2(pos.x, pos.z)):
			return true
	return false
