extends Control
## Rook's working diagram on the reverse of the search list. It only records
## the routes read aloud in the chapel, never Chapter 3's interpretation.
const PAPER := Color("#E4C6A3")
const INK := Color("#443748")
const MARK := Color("#883F36")
const GAUGE := Vector2(236, 94)
const BRIDGE := Vector2(164, 48)
const MILL := Vector2(32, 57)
const STEPS := Vector2(111, 94)
var marked := false


func _ready() -> void:
	position = Vector2(166, 9)
	size = Vector2(308, 137)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mark_grace() -> void:
	marked = true
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2(3, 4), size), Color("#100F1A88"))
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color("#966C55"), false, 1.0)
	# A thin path beyond the bridge has no recorded walker.
	draw_dashed_line(BRIDGE, Vector2(235, 16), INK, 1.0, 4.0)
	draw_polyline(PackedVector2Array([MILL, Vector2(71, 82), STEPS, Vector2(132, 63), BRIDGE, Vector2(219, 61), GAUGE]), INK, 2.0, true)
	for point in [MILL, STEPS, BRIDGE, GAUGE]:
		draw_circle(point, 3.0, INK)
	draw_string(DialogueBox.ITALIC, Vector2(17, 46), "Mill", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	draw_string(DialogueBox.ITALIC, Vector2(85, 35), "Footbridge", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	draw_string(DialogueBox.ITALIC, Vector2(46, 119), "Cannery steps", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	draw_string(DialogueBox.ITALIC, Vector2(193, 119), "Tide gauge", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	if marked:
		for i in 5:
			draw_line(GAUGE + Vector2.UP.rotated(i * TAU / 5) * 11,
				GAUGE + Vector2.UP.rotated((i + 2) * TAU / 5) * 11, MARK, 2.2, true)
