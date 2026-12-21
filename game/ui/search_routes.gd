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
	# Lane's pencil mark stays on the map when Rook walks to the bend.
	if cue in ["lane_cross", "lane_bend"]:
		draw_line(STEPS - Vector2(5, 5), STEPS + Vector2(5, 5), MARK, 3)
		draw_line(STEPS - Vector2(-5, 5), STEPS + Vector2(-5, 5), MARK, 3)
	match cue:
		"lane_bend":
			status = "From the steps to the bridge"
			var bend := Vector2(132, 63)
			draw_line(Vector2(137, 69), Vector2(169, 92), INK, 5)
			draw_circle(bend, 5, MARK)
			draw_string(DialogueBox.FONT, Vector2(172, 93), "Wall", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
			draw_string(DialogueBox.FONT, Vector2(69, 64), "Pipe", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
			draw_line(Vector2(99, 61), bend, MARK, 1)
		"lane_cross":
			status = "Lane’s post   /   Cannery steps"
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
