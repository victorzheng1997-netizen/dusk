class_name LongOpening
extends RefCounted
## Each city scene restarts at its opening mark on Continue.
## Run `godot --path game -- --long-opening` for a title with its own save.
##
## A save keeps the opening it was started with. Without FLAG nothing here
## does anything, so a short opening always finishes as one.

const FLAG := "long_opening"
const FED := "fed_litter"
const LAUNDRY := "laundry_row"
## The same room as the rehearsal, under its own id. Exports leave tools out,
## so they have neither this nor the words.
const ROOM := "res://tools/draft/laundry_row.tscn"
const SAVE := "user://long_opening.json"
## Still the rehearsal's words, so there's only one copy while they change.
const WORDS := "res://tools/draft/draft.dlg"
const CITY := "city_walk"
const FLAT := "city_flat"
const BUS := "last_bus"
const MAPS := {
	LAUNDRY: ROOM,
	CITY: "res://tools/draft/city_walk.tscn",
	FLAT: "res://tools/draft/city_flat.tscn",
	BUS: "res://tools/draft/last_bus.tscn",
}
const CALLBACKS := ["ada_grave", "tell_ada", "phone_memory"]

## New Game starts the longer one. The title sets this from the launch flag.
static var chosen := false
## False in every release build, and anywhere the pieces are missing.
static var installed := OS.is_debug_build() and FileAccess.file_exists(WORDS) and MAPS.values().all(func(path): return ResourceLoader.exists(path))
static var _short := {}
static var _long := {}
static var _chapter := {}


static func asked_for() -> bool:
	return installed and "--long-opening" in OS.get_cmdline_user_args()


## From here until the game closes, every save goes to the opening's own slot.
static func choose() -> void:
	chosen = true
	Game.save_path = SAVE


static func under_way() -> bool:
	return installed and Game.state.has_flag(FLAG) and Game.state.has_flag("prologue_pending")


## A city save in a build without those rooms. The goodbye is already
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


## A save from the earlier opening has never seen the two calls. Keep
## the original grave and quay conversations for those players.
static func tell() -> void:
	var opening := under_way()
	var callbacks := installed and Game.state.has_flag(FLAG) and Game.state.has_flag("heard_pike")
	if not is_same(Game.story, _long) and not is_same(Game.story, _chapter):
		if not opening and not callbacks:
			return
		_short = Game.story
		_long = _short.duplicate()
		_chapter = _short.duplicate()
		var words: Dictionary = DlgParser.parse(FileAccess.get_file_as_string(WORDS)).nodes
		_long.merge(words, true)
		for label in CALLBACKS:
			_chapter[label] = words[label]
	Game.story = _long if opening else (_chapter if callbacks else _short)
