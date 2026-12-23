extends Control
## Options, Gameplay, Buttons. Lists what every button does on the device in
## hand. Confirm on a row waits for a press, and that button is the row's.

const Style := preload("res://ui/menu_style.gd")
const RESET := "reset"
const HELP := {
	"move_up": "Walk, and move around menus.",
	"move_left": "Walk, and move around menus.",
	"move_down": "Walk, and move around menus.",
	"move_right": "Walk, and move around menus.",
	"confirm": "Talk, look at things, choose, and go on to the next line.",
	"cancel": "Go back a step.",
	"run": "Hold to run, to speed up fights and to skip lines you've read.",
	"town_map": "Open the map of Greyhallow.",
	"case_file": "Open the case file.",
	"log": "Read back what people have said.",
	"pause": "Open the pause menu.",
}
const TOP := 45.0
const ROOM := 229.0

var index := 0
## Waiting for the button that the current row will have.
var waiting := false
var _keys: Label
var _list: Panel
var _device: Label
var _help: Label
var _said := ""
## The device the page was drawn for.
var _for := -1
## The button just chosen, until it's let go. It means something new now.
var _held := -1


func _init() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list = Style.panel(self, Rect2(16, 16, 412, 278))
	Style.label(_list, "Buttons", Rect2(16, 4, 200, 34), 21, Style.GOLD, "Baskerville")
	_device = Style.label(_list, "", Rect2(198, 7, 198, 30), 13, Style.MUTED)
	_device.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Style.rule(_list, Rect2(16, 38, 380, 1))
	var side := Style.panel(self, Rect2(440, 16, 184, 278))
	_help = Style.label(side, "", Rect2(14, 12, 156, 254), 15, Style.MUTED)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _ready() -> void:
	Controls.changed.connect(_on_device_changed)


func open(keys: Label) -> void:
	_keys = keys
	index = 0
	_said = ""
	show()
	_draw_page()


## What can be changed on the device in hand, then a way back to the usual ones.
func rows() -> Array:
	return Buttons.usual(_pad()).keys() + [RESET]


func _pad() -> bool:
	return Controls.device != Controls.KEYS


## Picking up something else while it waits leaves the button as it was.
func _on_device_changed() -> void:
	if not is_visible_in_tree() or Controls.device == _for:
		return
	_stop()
	_held = -1
	_said = ""
	index = mini(index, rows().size() - 1)
	_draw_page()


func _stop() -> void:
	waiting = false
	Controls.listener = Callable()


## False once the player is done with the page.
func navigate() -> bool:
	if waiting:
		return true
	if _held >= 0:
		if not Controls.is_down(_held):
			_held = -1
		return true
	var way := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	if way:
		Controls.click("move")
		index = posmod(index + way, rows().size())
		_said = ""
	elif Input.is_action_just_pressed("confirm"):
		Controls.click("choose")
		if rows()[index] == RESET:
			(Game.options.pad if _pad() else Game.options.keys).clear()
			_said = "Every button is back to its usual job."
			_save()
		else:
			waiting = true
			_said = ""
			Controls.listener = _take
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		Controls.click("back")
		hide()
		return false
	else:
		return true
	_draw_page()
	return true


## The press it was waiting for.
func _take(code: int) -> void:
	var pad := _pad()
	if not Buttons.allowed(code, pad):
		Controls.click("refuse")
		_said = "That one can't be changed. Press another."
		_draw_page()
		return
	_stop()
	_held = code
	Controls.click("choose")
	var action: String = rows()[index]
	var other := Buttons.give(action, code, pad)
	if other != "":
		_said = "%s had that one, so they've swapped." % Buttons.ACTIONS[other]
	_save()
	_draw_page()


func _save() -> void:
	Game.options.save()
	Controls.use_buttons()


func _draw_page() -> void:
	for row in get_tree().get_nodes_in_group(&"button_rows"):
		if _list.is_ancestor_of(row):
			row.free()
	var pad := _pad()
	_for = Controls.device
	var all := rows()
	_device.text = "Controller" if pad else "Keyboard"
	var step := minf(28, floorf(ROOM / all.size()))
	for i in all.size():
		var action: String = all[i]
		var row := Style.label(_list, "Put them all back" if action == RESET else Buttons.ACTIONS[action], Rect2(12, TOP + i * step, 388, step - 1))
		row.add_to_group(&"button_rows")
		Style.row(row, i == index, false, Vector2(388, step - 1), 14)
		row.size.y = step - 1
		if action == RESET:
			continue
		if waiting and i == index:
			var ask := Style.label(row, "Press a button" if pad else "Press a key", Rect2(178, 0, 198, step - 1), 14, Style.GOLD)
			ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ask.size.y = 0
			ask.position.y = floorf((step - 1 - ask.size.y) / 2.0)
			continue
		var cap := KeyRow.cap(action, Tv.pt(11) if step > 20 else 9 + int(Tv.on()))
		cap.set_meta(GrowText.OWN, true)
		cap.grow_horizontal = GROW_DIRECTION_BEGIN
		cap.grow_vertical = GROW_DIRECTION_BOTH
		row.add_child(cap)
		cap.size = cap.get_minimum_size()
		cap.position = Vector2(376 - cap.size.x, floorf((step - 1 - cap.size.y) / 2.0))
	var now: String = all[index]
	if waiting:
		_help.text = "Press the new %s for %s.\n\nTo leave it as it is, press the one it has now." % ["button" if pad else "key", Buttons.ACTIONS[now]]
	elif now == RESET:
		_help.text = "Go back to the usual %s." % ("controller buttons" if pad else "keys")
	else:
		_help.text = HELP[now]
	if _said != "":
		_help.text += "\n\n" + _said
	Controls.prompt(_keys, "" if waiting else "{up_down}   Select      {confirm}   %s      {cancel}   Back" % ("Put back" if now == RESET else "Change"))
