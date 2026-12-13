class_name LongOpening
extends RefCounted
## Opt-in: the longer opening, as far as the real game can play it. The
## goodbye's bus goes to Laundry Row first, and to the funeral after that.
## Run `godot --path game -- --long-opening` for a title with its own save.
##
## A save keeps the opening it was started with. Without FLAG nothing here
## does anything, so a short opening always finishes as one.

const FLAG := "long_opening"
const LAUNDRY := "laundry_row"
## The same room as the rehearsal, under its own id. Exports leave tools out,
## so they have neither this nor the words.
const ROOM := "res://tools/draft/laundry_row.tscn"
const SAVE := "user://long_opening.json"
## Still the rehearsal's words, so there's only one copy while they change.
const WORDS := "res://tools/draft/draft.dlg"
const GOODBYE := ["morning_goodbye", "morning_taps"]

## New Game starts the longer one. The title sets this from the launch flag.
static var chosen := false
## False in every release build, and anywhere the pieces are missing.
static var installed := OS.is_debug_build() and ResourceLoader.exists(ROOM) and FileAccess.file_exists(WORDS)
static var _short := {}
static var _long := {}


static func asked_for() -> bool:
	return installed and "--long-opening" in OS.get_cmdline_user_args()


## From here until the game closes, every save goes to the opening's own slot.
static func choose() -> void:
	chosen = true
	Game.save_path = SAVE


static func under_way() -> bool:
	return installed and Game.state.has_flag(FLAG) and Game.state.has_flag("prologue_pending")


## A save from Laundry Row in a build without it. The goodbye is already
## said, so go on to the funeral instead of losing that too.
static func finish(state: GameStateData) -> void:
	for flag: String in state.flags.keys():
		if flag.begins_with("d_"):
			state.set_flag(flag, false)
	state.set_flag("prologue_pending", false)
	state.set_flag("prologue_done")
	state.set_flag("funeral_pending")
	state.map = "churchyard"
	state.position = Vector3.INF
	state.facing = Vector2.DOWN


## Every map calls this as it opens. The longer goodbye and the first night
## are only in the story while a save that has them is playing.
static func tell() -> void:
	var telling := not _long.is_empty() and is_same(Game.story, _long)
	if under_way() and not telling:
		_short = Game.story
		_long = _short.duplicate()
		var words: Dictionary = DlgParser.parse(FileAccess.get_file_as_string(WORDS)).nodes
		for label: String in words:
			if label in GOODBYE or label.begins_with("d4_"):
				_long[label] = words[label]
		Game.story = _long
	elif telling and not under_way():
		Game.story = _short
