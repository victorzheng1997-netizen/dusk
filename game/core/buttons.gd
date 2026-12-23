class_name Buttons
extends RefCounted
## Which key and which controller button does what, and what each is called.
## The player can change them in Options, Gameplay, Buttons. Only their changes
## are saved, in Options.keys and Options.pad.
##
## A key is its place on the board (a physical keycode), so a layout like AZERTY
## keeps the same shape. A controller button is its number, or TRIGGER plus the
## axis for L2 and R2.

const ACTIONS := {
	"move_up": "Up", "move_left": "Left", "move_down": "Down", "move_right": "Right",
	"confirm": "Confirm", "cancel": "Back", "run": "Run", "town_map": "Map",
	"case_file": "Case file", "log": "Conversation log", "pause": "Pause menu",
}
const MOVES := ["move_up", "move_left", "move_down", "move_right"]
const TRIGGER := 100
## The usual ones, which the prompts show. project.godot has these and a few
## spares, such as the arrows, Space and Enter.
const KEYS := {
	"move_up": KEY_W, "move_left": KEY_A, "move_down": KEY_S, "move_right": KEY_D,
	"confirm": KEY_J, "cancel": KEY_K, "run": KEY_SHIFT, "town_map": KEY_M,
	"case_file": KEY_I, "log": KEY_L, "pause": KEY_ESCAPE,
}
## The left stick and the D-pad always move, so they aren't here.
const PAD := {
	"confirm": JOY_BUTTON_A, "cancel": JOY_BUTTON_B, "run": TRIGGER + JOY_AXIS_TRIGGER_RIGHT,
	"town_map": JOY_BUTTON_RIGHT_SHOULDER, "case_file": JOY_BUTTON_Y,
	"log": JOY_BUTTON_LEFT_SHOULDER, "pause": JOY_BUTTON_START,
}
## On a PlayStation controller, then on any other.
const PAD_NAMES := {
	JOY_BUTTON_A: ["✕", "A"], JOY_BUTTON_B: ["○", "B"], JOY_BUTTON_X: ["□", "X"], JOY_BUTTON_Y: ["△", "Y"],
	JOY_BUTTON_BACK: ["Create", "View"], JOY_BUTTON_START: ["Options", "Menu"],
	JOY_BUTTON_LEFT_STICK: ["L3", "LS"], JOY_BUTTON_RIGHT_STICK: ["R3", "RS"],
	JOY_BUTTON_LEFT_SHOULDER: ["L1", "LB"], JOY_BUTTON_RIGHT_SHOULDER: ["R1", "RB"],
	JOY_BUTTON_TOUCHPAD: ["Touchpad", "Touchpad"],
	TRIGGER + JOY_AXIS_TRIGGER_LEFT: ["L2", "LT"], TRIGGER + JOY_AXIS_TRIGGER_RIGHT: ["R2", "RT"],
}
## Keys without a letter or sign of their own that can still be used.
const KEY_NAMES := {
	KEY_ESCAPE: "Esc", KEY_TAB: "Tab", KEY_BACKSPACE: "Backspace", KEY_ENTER: "Enter", KEY_KP_ENTER: "Num Enter",
	KEY_INSERT: "Insert", KEY_DELETE: "Delete", KEY_HOME: "Home", KEY_END: "End",
	KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down",
	KEY_LEFT: "Left", KEY_UP: "Up", KEY_RIGHT: "Right", KEY_DOWN: "Down",
	KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_SPACE: "Space",
	KEY_KP_0: "Num 0", KEY_KP_1: "Num 1", KEY_KP_2: "Num 2", KEY_KP_3: "Num 3", KEY_KP_4: "Num 4",
	KEY_KP_5: "Num 5", KEY_KP_6: "Num 6", KEY_KP_7: "Num 7", KEY_KP_8: "Num 8", KEY_KP_9: "Num 9",
	KEY_KP_ADD: "Num +", KEY_KP_SUBTRACT: "Num -", KEY_KP_MULTIPLY: "Num *", KEY_KP_DIVIDE: "Num /", KEY_KP_PERIOD: "Num .",
}


static func usual(pad: bool) -> Dictionary:
	return PAD if pad else KEYS


## Found by path: Options uses this script, and the test runner and benchmarks
## load Options before the autoloads have names.
static func _changes(pad: bool) -> Dictionary:
	var options: Options = (Engine.get_main_loop() as SceneTree).root.get_node("Game").options
	return options.pad if pad else options.keys


## The button an action has now.
static func of(action: String, pad: bool) -> int:
	return _changes(pad).get(action, usual(pad)[action])


## The action that has this button, or "".
static func action_on(code: int, pad: bool) -> String:
	for action: String in usual(pad):
		if of(action, pad) == code:
			return action
	return ""


## Whether an action may have it. The D-pad, Caps Lock and the system's own keys
## and buttons can't be given away.
static func allowed(code: int, pad: bool) -> bool:
	return PAD_NAMES.has(code) if pad else KEY_NAMES.has(code) or (code > KEY_SPACE and code < 128)


## Gives an action a button. Whoever had it takes the old one, so no button does
## two things and nothing is left without one. Returns that other action, or "".
static func give(action: String, code: int, pad: bool) -> String:
	var other := action_on(code, pad)
	if other == action:
		return ""
	if other != "":
		_put(other, of(action, pad), pad)
	_put(action, code, pad)
	return other


static func _put(action: String, code: int, pad: bool) -> void:
	if usual(pad)[action] == code:
		_changes(pad).erase(action)
	else:
		_changes(pad)[action] = code


## Whatever a settings file says, kept only if it makes sense as a whole.
static func checked(saved: Variant, pad: bool) -> Dictionary:
	if not saved is Dictionary:
		return {}
	var out := {}
	for action in saved:
		if not usual(pad).has(action) or not saved[action] is int or not allowed(saved[action], pad):
			return {}
		out[action] = saved[action]
	var all := usual(pad).merged(out, true).values()
	return out if all.all(func(code): return all.count(code) == 1) else {}


## The controller button or key an event is about, or -1 for a stick.
static func code_of(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode
	if event is InputEventJoypadButton:
		return event.button_index
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return TRIGGER + event.axis
	return -1


static func _event(code: int, pad: bool) -> InputEvent:
	var event: InputEvent
	if not pad:
		event = InputEventKey.new()
		event.physical_keycode = code
	elif code >= TRIGGER:
		event = InputEventJoypadMotion.new()
		event.axis = code - TRIGGER
		event.axis_value = 1.0
	else:
		event = InputEventJoypadButton.new()
		event.button_index = code
	event.device = -1
	return event


## Tells the engine. A spare stays unless its button now does something else.
static func apply() -> void:
	for action: String in ACTIONS:
		# Nothing would let go of an action whose button was taken while down.
		if Input.is_action_pressed(action):
			Input.action_release(action)
		InputMap.action_erase_events(action)
		for pad in [false, true]:
			if usual(pad).has(action):
				InputMap.action_add_event(action, _event(of(action, pad), pad))
		for event: InputEvent in ProjectSettings.get_setting("input/" + action).events:
			var pad := event is not InputEventKey
			var code := code_of(event)
			if code != usual(pad).get(action, -1) and action_on(code, pad) == "":
				InputMap.action_add_event(action, event)


## What a button is called: on the player's own keyboard, or on their controller.
static func title(code: int, pad: bool, sony := false) -> String:
	if pad:
		return PAD_NAMES[code][0 if sony else 1]
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	var printed := code
	if DisplayServer.get_name() != "headless":
		printed = DisplayServer.keyboard_get_keycode_from_physical(code)
	return char(printed if printed > KEY_SPACE and printed < 256 else code)


## Every name a prompt can use, for the device in hand.
static func names(pad: bool, sony: bool) -> Dictionary:
	var out := {}
	for action: String in usual(pad):
		out[action] = title(of(action, pad), pad, sony)
	if pad:
		return out.merged({"move": "L stick", "up_down": "Up / Down", "left_right": "Left / Right"})
	var four := MOVES.map(func(action): return out[action])
	out.move = "".join(four) if four.all(func(n): return n.length() == 1) else "Move keys"
	if four == ["Up", "Left", "Down", "Right"]:
		out.move = "Arrows"
	out.up_down = "%s / %s" % [out.move_up, out.move_down]
	out.left_right = "%s / %s" % [out.move_left, out.move_right]
	return out
