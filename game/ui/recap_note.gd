extends CanvasLayer
## A slip from Rook's notebook after loading a save: what happened last and
## where to go next. It never holds the player up. It goes by itself, or as soon
## as a scene or a menu opens.

const Book := preload("res://ui/journal.gd")
const Style := preload("res://ui/menu_style.gd")
const NextStep := preload("res://core/next_step.gd")
const WAIT := 0.7
const STAY := 10.0
const AT := Vector2(14, 12)
const WIDTH := 262
const TV_WIDTH := 310
const SLIDE := 8.0

var _said: Dictionary
var _map: bool
var _slip: Control
var _left := WAIT + STAY


## {last, next} for this save, empty when there's nothing worth saying.
static func words(s: GameStateData) -> Dictionary:
	if s.has_flag("prologue_pending") or s.has_flag("home_walk"):
		return {}
	var last := NextStep.last(s)
	var next: String = NextStep.of(s).get("goal", "") if Game.options.next_stop else ""
	return {} if last + next == "" else {"last": last, "next": next}


func _init(said: Dictionary, map: bool) -> void:
	layer = 9  # Under the dialogue and the menus.
	_said = said
	_map = map


## Laid out once it's in the tree: until then a label can't count its lines.
func _build() -> void:
	_slip = Control.new()
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.position = AT - Vector2(0, SLIDE)
	_slip.modulate.a = 0.0
	add_child(_slip)
	var book := Book.new(_slip)
	var width := TV_WIDTH if Tv.on() else WIDTH
	# The words decide how tall the paper is, so they're written first.
	var y := 10
	Style.print_type(book.text("Where was I?", 14, y, 190, 14, Book.WINE), Tv.pt(12), "Baskerville", 1)
	y += 23
	for part in [[_said.last, Book.INK, "hand"], [_said.next, Book.WINE, "Gill Sans"]]:
		if part[0] == "":
			continue
		if y > 33:
			book.dots(14, width - 14, y + 4)
			y += 11
		var l := book.words(part[0], 14, y, width - 28, 110, Tv.pt(13), part[1], part[2])
		l.size.y = l.get_line_count() * l.get_line_height()
		y += int(l.size.y)
	if _map:
		var keys := book.text("", 14, y + 7, width - 28, 14, Book.INK)
		Style.print_type(keys, Tv.pt(12))
		Controls.prompt(keys, "{town_map}   Map")
		y += 24
	var under := _slip.get_child_count()
	book.sheet(0, 0, width, y + (13 if Tv.on() else 10))
	for i in _slip.get_child_count() - under:
		_slip.move_child(_slip.get_child(under + i), i)


func _ready() -> void:
	_build()
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_slip, "modulate:a", 1.0, 0.3).set_delay(WAIT)
	t.tween_property(_slip, "position", AT, 0.3).set_delay(WAIT)
	t.tween_callback(Book.rustle.bind(self)).set_delay(WAIT)


func _process(delta: float) -> void:
	_left -= delta
	if Game.busy:
		queue_free()
	elif _left <= 0.0:
		set_process(false)
		var t := create_tween()
		t.tween_property(_slip, "modulate:a", 0.0, 0.4)
		t.tween_callback(queue_free)
