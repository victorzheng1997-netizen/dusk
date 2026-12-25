extends Node
## The "Controls" autoload: which device Rook is being played with, what its
## buttons are called, and how its stick works the menus.
##
## The actions are in project.godot, and which button does which is in
## core/buttons.gd, where the player can change them. The left stick
## has its own four actions, so it can walk at any angle and speed. Menus listen
## to move_*, and a flick of the stick presses one of those once.

## The player picked up something else.
signal changed
## The controller was asked to shake.
signal rumbled(kind: String)
## A menu answered a press with a sound.
signal clicked(kind: String)

enum {KEYS, PLAYSTATION, GAMEPAD}

const SONY := 0x054C
const PROMPTS := &"control_prompts"
const OWN_FONT := &"control_own_font"
const STEPS := {
	"move_up": Vector2.UP, "move_down": Vector2.DOWN,
	"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT,
}
## Tilt that counts as a press, and the lower one that lets it go.
const FLICK := 0.6
const LET_GO := 0.4

## How a controller shakes: the light motor, the heavy one, and for how long.
const RUMBLES := {
	"tap": [0.3, 0.0, 0.08],
	"strong": [0.5, 0.45, 0.15],
	"heavy": [0.6, 0.9, 0.24],
	"bell": [0.5, 0.0, 0.36],
}

var device := KEYS

## The game's fonts have no ✕ or ○. Menlo's shapes are one size and sit level
## with the words. Without it the system picks a font that has them.
var _shapes := FontVariation.new()
var _pad := -1
## The move_* action the stick is holding down, or "".
var _step := ""
var _clicks := {}
## While the player picks a new button, the next press goes here as a code from
## Buttons.code_of.
var listener := Callable()
## The note that holds the game while the controller is missing.
var _lost: CanvasLayer

## What a menu sounds like. Levels are baked into the files (docs/audio/menus.md).
const CLICKS := {
	"move": preload("res://audio/ui/ui_move.wav"),
	"choose": preload("res://audio/ui/ui_choose.wav"),
	"back": preload("res://audio/ui/ui_back.wav"),
	"refuse": preload("res://audio/ui/ui_refuse.wav"),
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100  # Menus read the stick in the same frame.
	var menlo := SystemFont.new()
	menlo.font_names = ["Menlo"]
	menlo.font_weight = 700
	_shapes.base_font = menlo
	_shapes.variation_embolden = 0.6
	# One player each, so a choice doesn't cut off the tick before it.
	for kind: String in CLICKS:
		var player := AudioStreamPlayer.new()
		player.stream = CLICKS[kind]
		player.bus = &"Effects"
		player.max_polyphony = 2
		add_child(player)
		_clicks[kind] = player
	# Tests and recordings show the usual keys, whatever the player has.
	if DisplayServer.get_name() == "headless" or Engine.get_write_movie_path() != "":
		return
	Buttons.apply()
	Input.joy_connection_changed.connect(_on_connection)
	for pad in Input.get_connected_joypads():
		_on_connection(pad, true)


func use(kind: int) -> void:
	if kind == device:
		return
	device = kind
	refresh()


## The player changed what a button does.
func use_buttons() -> void:
	Buttons.apply()
	refresh()


## Writes every prompt on screen again, at the size it should be now.
func refresh() -> void:
	for label: Label in get_tree().get_nodes_in_group(PROMPTS):
		_write(label)
	# The caps have other words on them now. Larger ones may have to shrink.
	for label: Label in get_tree().get_nodes_in_group(PROMPTS).filter(func(l): return l.has_node("Keys")):
		label.get_node("Keys").fit_again()
	changed.emit()


## "{confirm}   Select" with the button's name in it.
func fill(template: String) -> String:
	return template.format(Buttons.names(device != KEYS, device == PLAYSTATION))


## Sets a label's text and keeps the button names in it right, each on its own
## cap (key_row.gd). Style the label first: the caps take its font and size, and
## it may borrow the button shapes on top of its own font.
func prompt(label: Label, template: String) -> void:
	label.set_meta(PROMPTS, template)
	label.add_to_group(PROMPTS)
	# Loaded here because it uses scripts that need this autoload first.
	var rows: GDScript = load("res://ui/key_row.gd")
	var row := label.get_node_or_null("Keys")
	if rows.wanted(template):
		if not row:
			row = rows.new(label)
			label.add_child(row)
		row.write(template)
		label.visible_characters = 0
	elif row:
		label.remove_child(row)
		row.free()
		label.visible_characters = -1
	_write(label)


## How wide a prompt is on screen, without any panel behind it.
func width(label: Label) -> float:
	var row := label.get_node_or_null("Keys") as Control
	return row.get_combined_minimum_size().x if row else label.get_theme_font("font").get_string_size(
			label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x


func _write(label: Label) -> void:
	label.text = fill(label.get_meta(PROMPTS))
	if label.has_node("Keys"):
		return # Its caps show the shapes.
	# Only while they're needed, because they make the line a little taller.
	if device == PLAYSTATION and not label.has_meta(OWN_FONT):
		var own := label.get_theme_font("font")
		var both := FontVariation.new()
		both.base_font = own
		both.fallbacks = [_shapes]
		label.set_meta(OWN_FONT, own)
		label.add_theme_font_override("font", both)
	elif device != PLAYSTATION and label.has_meta(OWN_FONT):
		label.add_theme_font_override("font", label.get_meta(OWN_FONT))
		label.remove_meta(OWN_FONT)


## A menu's answer to a press: "move", "choose", "back" or "refuse".
func click(kind: String) -> void:
	clicked.emit(kind)
	(_clicks[kind] as AudioStreamPlayer).play()


## Only for whoever is holding one, and only if they want it.
func rumble(kind: String) -> void:
	if device == KEYS or not Game.options.rumble:
		return
	rumbled.emit(kind)
	var how: Array = RUMBLES[kind]
	if _pad >= 0:
		Input.start_joy_vibration(_pad, how[0], how[1], how[2])


static func is_playstation(pad_name: String, info: Dictionary) -> bool:
	var n := pad_name.to_lower()
	for word in ["dualsense", "dualshock", "playstation", "sony", "ps3", "ps4", "ps5"]:
		if n.contains(word):
			return true
	return str(info.get("vendor_id", "")) == str(SONY)


func _use_pad(pad: int) -> void:
	_pad = pad
	use(PLAYSTATION if is_playstation(Input.get_joy_name(pad), Input.get_joy_info(pad)) else GAMEPAD)


## Not on the title, where nothing is going on without the player.
func _playing() -> bool:
	var scene := get_tree().current_scene
	return scene == null or scene.scene_file_path != ProjectSettings.get_setting("application/run/main_scene")


## The controller in use dropped out. Everything waits until the player is ready.
func _hold_the_game() -> void:
	if not is_instance_valid(_lost):
		_lost = load("res://ui/controller_lost.gd").new()
		get_tree().root.add_child.call_deferred(_lost)
	_lost.tell(false)
	get_tree().paused = true


## The next physics step, however long the game is held. For loops that move
## somebody a step at a time: the tree's own signal keeps going while paused.
func next_step() -> void:
	await get_tree().physics_frame
	while get_tree().paused:
		await get_tree().physics_frame


func _on_connection(pad: int, connected: bool) -> void:
	if connected:
		_use_pad(pad)
		if is_instance_valid(_lost):
			_lost.tell(true)
		return
	if pad == _pad:
		_pad = -1
		if device != KEYS and _playing():
			_hold_the_game()
	if Input.get_connected_joypads().is_empty():
		use(KEYS)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		use(KEYS)
	elif event is InputEventJoypadButton:
		_use_pad(event.device)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) >= FLICK:
			_use_pad(event.device)
		_let_go()
	if listener.is_valid():
		_hear(event)


## A press while the player picks a new button does nothing else.
func _hear(event: InputEvent) -> void:
	var code := Buttons.code_of(event)
	var pressed: bool = event.axis_value >= FLICK if event is InputEventJoypadMotion else event.is_pressed()
	if code >= 0 and pressed and not event.is_echo():
		get_viewport().set_input_as_handled()
		listener.call(code)


## Whether a key, or a button on the controller in use, is still down.
func is_down(code: int) -> bool:
	if device == KEYS:
		return Input.is_physical_key_pressed(code)
	if code >= Buttons.TRIGGER:
		return Input.get_joy_axis(_pad, code - Buttons.TRIGGER) >= LET_GO
	return Input.is_joy_button_pressed(_pad, code)


func _stick() -> Vector2:
	return Input.get_vector("stick_left", "stick_right", "stick_up", "stick_down")


func _let_go() -> void:
	if _step != "" and _stick().dot(STEPS[_step]) < LET_GO:
		Input.action_release(_step)
		_step = ""


func _process(_delta: float) -> void:
	# Both axes of a flick have arrived by now, so its main direction is clear.
	_let_go()
	var at := _stick()
	if _step != "" or at.length() < FLICK:
		return
	if absf(at.x) > absf(at.y):
		_step = "move_right" if at.x > 0.0 else "move_left"
	else:
		_step = "move_down" if at.y > 0.0 else "move_up"
	Input.action_press(_step)
