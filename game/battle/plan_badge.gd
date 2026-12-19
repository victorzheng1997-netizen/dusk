class_name PlanBadge
extends Control
## What an enemy does next, in pictures: the move's icon, the damage, and the
## face of whoever it lands on. Drawn around its own position.

const GOLD := Color("#F8C786")
const HOT := Color("#F0683C")
const MUTED := Color("#8F8A93")
const DARK := Color("#0A0C14")
const ICON := 17.0
const DISC := 12.5      # half the dark disc behind the icon
const FACE := 10.5
const NUMBER := 19
const TIP := 13.0       # the small arrow before a face, and its room
const SECOND := 16.0    # how far the second face shows from behind the first
## Where the head is on each creature's fight sprite: its middle, then how far
## out from there to show, in the sprite's own pixels.
const HEADS := {
	"rivetusk": Vector3(91, 82, 25),
	"breakwater": Vector3(84, 52, 23),
	"reedveil": Vector3(74, 54, 16), "roseshore": Vector3(92, 80, 17), "maplebur": Vector3(89, 97, 15),
	"wick": Vector3(87, 58, 21), "gull": Vector3(74, 82, 14), "tinclaw": Vector3(66, 86, 19),
	"drownbell": Vector3(100, 68, 18), "haarmoth": Vector3(85, 55, 19), "kilnback": Vector3(106, 90, 14),
	"fenlure": Vector3(80, 37, 19), "cairnram": Vector3(93, 44, 20), "thistlehop": Vector3(80, 92, 16),
	"bellfry": Vector3(76, 73, 18), "briarhound": Vector3(97, 46, 19), "sootmouse": Vector3(73, 83, 15),
	"cindermoor": Vector3(83, 94, 16), "steamussel": Vector3(66, 97, 27)}

var icon: Texture2D
## 0: an ordinary move. A half: getting ready. 1: what it got ready for.
var ring := 0.0
## Each is {"amount": damage or 0, "who": species}.
var hits: Array = []
var bad := false
var stopped := false
var _sprites := {}
var _font: Font = DialogueBox.type_face(DialogueBox.FONT, 680)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func wide() -> float:
	if stopped or hits.is_empty():
		return DISC * 2
	return DISC * 2 + (3 + _number_wide() if _most() > 0 else 0.0) + TIP + FACE * 2 + SECOND * (hits.size() - 1)


## The same move can hurt one of them a little more. The bigger number shows.
func _most() -> int:
	return hits.reduce(func(m, h): return maxi(m, h.amount), 0)


func _number_wide() -> float:
	return _font.get_string_size(str(_most()), HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER).x


func _draw() -> void:
	if not icon:
		return
	var c := MUTED if stopped else (HOT if bad else GOLD)
	var faint := 0.45 if stopped else 1.0
	var x := -wide() * 0.5 + DISC
	draw_circle(Vector2(x, 0), DISC, Color(DARK, 0.82), true, -1, true)
	if ring > 0.0:
		draw_arc(Vector2(x, 0), DISC - 0.6, 0, TAU, 40, Color(c, 0.25), 1.8, true)
		draw_arc(Vector2(x, 0), DISC - 0.6, -PI / 2, -PI / 2 + TAU * ring, 40, c, 1.8, true)
	draw_texture_rect(icon, Rect2(x - ICON * 0.5, -ICON * 0.5, ICON, ICON), false, Color(1, 1, 1, faint))
	if stopped:
		var half := DISC * 0.72
		draw_line(Vector2(x - half, half), Vector2(x + half, -half), Color("#F3E5CC"), 1.8, true)
		return
	if hits.is_empty():
		return
	x += DISC
	if _most() > 0:
		x += 3
		draw_string_outline(_font, Vector2(x, 7), str(_most()), HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER, 6, Color(DARK, 0.9))
		draw_string(_font, Vector2(x, 7), str(_most()), HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER, c)
		x += _number_wide()
	var tip := PackedVector2Array([Vector2(x + 4, -4), Vector2(x + 8, 0), Vector2(x + 4, 4)])
	draw_polyline(tip, Color(DARK, 0.85), 4.5, true)
	draw_polyline(tip, c, 1.8, true)
	x += TIP + FACE
	# Overlapping, with the first in front: one hit on both, not one then the other.
	for i in range(hits.size() - 1, -1, -1):
		_draw_face(Vector2(x + SECOND * i, 0), hits[i], c)


func _draw_face(at: Vector2, h: Dictionary, c: Color) -> void:
	draw_circle(at, FACE + 1.8, c, true, -1, true)
	draw_circle(at, FACE + 0.4, Color("#7A6C7A"), true, -1, true)
	if not HEADS.has(h.who):
		return
	if not _sprites.has(h.who):
		_sprites[h.who] = load("res://art/world/battle/%s/idle.png" % h.who)
	var head: Vector3 = HEADS[h.who]
	var edge := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 36:
		var d := Vector2.from_angle(TAU * i / 36)
		edge.append(at + d * FACE)
		uv.append((Vector2(head.x, head.y) + d * head.z) / _sprites[h.who].get_size())
	draw_polygon(edge, PackedColorArray([Color.WHITE]), uv, _sprites[h.who])
