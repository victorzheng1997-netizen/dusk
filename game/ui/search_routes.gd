extends "res://prologue/search_map.gd"
## The original sketch stays intact. Rook adds arrows to a working copy.
const MP := preload("res://core/missing_progress.gd")
const TRACED := Color("#13544E")
var cue := ""


func _ready() -> void:
	super()
	mark_grace()


func _draw() -> void:
	super()
	var s := Game.state
	var left := MP.traces_left(s)
	if "steps" not in left:
		_arrow(STEPS, Vector2(132, 63), BRIDGE)
	if "gauge" not in left:
		_arrow(GAUGE, Vector2(219, 61), BRIDGE)
	if "mill" not in left:
		_arrow(STEPS, Vector2(71, 82), MILL)
	if s.has_flag(MP.ACROSS):
		draw_dashed_line(BRIDGE, Vector2(235, 16), MARK, 2.5, 4.0)
	var status := "Trace the routes    %d / 3" % (3 - left.size())
	match cue:
		"search": status = "Nell’s search   /   Rook’s sketch"
		"retry": status = "Try again"
		"aligned": status = "Correct   /   Grace at the gauge"
		"across": status = "Correct   /   Beyond the bridge"
		"conclusion": status = "Three routes   /   One later search"
		"solved": status = "Solved   /   Routes recorded"
		"traces":
			if left.is_empty():
				status = "All three routes traced"
	draw_rect(Rect2(0, 137, 308, 24), MARK if cue == "retry" else TRACED)
	draw_string(DialogueBox.FONT, Vector2(0, 154), status, HORIZONTAL_ALIGNMENT_CENTER, 308, 14, Color.WHITE)


func _arrow(start: Vector2, bend: Vector2, end: Vector2) -> void:
	draw_polyline(PackedVector2Array([start, bend, end]), TRACED, 3.0, true)
	var tip := bend.lerp(end, 0.58)
	var axis := bend.direction_to(end)
	var tail := tip - 10 * axis
	var side := axis.orthogonal() * 5
	draw_colored_polygon(PackedVector2Array([tip, tail + side, tail - side]), TRACED)
