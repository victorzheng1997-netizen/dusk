extends CanvasLayer
## The controller dropped out mid-game, so everything is held until the player
## says to go on, with the controller again or with the keyboard.

const Book := preload("res://ui/journal.gd")
const Style := preload("res://ui/menu_style.gd")
const SIZE := Vector2(300, 118)
const WORDS := {
	false: ["Controller disconnected", "Reconnect it, or carry on with the keyboard."],
	true: ["Controller connected", "The game is paused. Carry on when you're ready."],
}

var _heading: Label
var _words: Label
var _back := false
## The physics step Confirm was pressed on, or -1.
var _pressed := -1


func _init() -> void:
	layer = 110  # Above curtains and menus, under the performance figures.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	Style.rule(self, Rect2(Vector2.ZERO, Options.GRID), Color(Book.NAVY, 0.6))
	var slip := Control.new()
	slip.position = ((Vector2(Options.GRID) - SIZE) / 2.0).floor()
	add_child(slip)
	var book := Book.new(slip)
	book.sheet(0, 0, int(SIZE.x), int(SIZE.y))
	_heading = book.text("", 20, 16, int(SIZE.x) - 40, 22, Book.WINE)
	Style.print_type(_heading, 18, "Baskerville", 1)
	_words = book.words("", 20, 44, int(SIZE.x) - 40, 34, 13, Book.INK, "Gill Sans")
	var keys := book.text("", 20, 86, int(SIZE.x) - 40, 16, Book.INK)
	Style.print_type(keys, Tv.pt(13))
	Controls.prompt(keys, "{confirm}   Continue")
	GrowText.new(slip)
	tell(_back)


## Whether the controller is back.
func tell(back: bool) -> void:
	_back = back
	if _heading:
		_heading.text = WORDS[back][0]
		_words.text = WORDS[back][1]


func _process(_delta: float) -> void:
	if _pressed < 0:
		if Input.is_action_just_pressed("confirm"):
			_pressed = Engine.get_physics_frames()
			Controls.click("choose")
	elif Engine.get_physics_frames() >= _pressed + 2:
		# That press is over, so nothing underneath answers it too.
		get_tree().paused = false
		queue_free()
