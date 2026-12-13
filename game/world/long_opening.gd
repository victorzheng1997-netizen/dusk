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
const ROOM := "res://prologue/laundry_row.tscn"
const SAVE := "user://long_opening.json"
## Shared with the rehearsal. Keep outside the base story directory.
const WORDS := "res://prologue/opening.dlg"
const CITY := "city_walk"
const FLAT := "city_flat"
const BUS := "last_bus"
const MAPS := {
	LAUNDRY: ROOM,
	CITY: "res://prologue/city_walk.tscn",
	FLAT: "res://prologue/city_flat.tscn",
	BUS: "res://prologue/last_bus.tscn",
}
const CALLBACKS := ["ada_grave", "tell_ada", "phone_memory"]

## New Game starts the longer one. The title sets this from the launch flag.
static var chosen := false
## Older builds may lack the city maps and dialogue.
static var installed := FileAccess.file_exists(WORDS) and MAPS.values().all(func(path): return ResourceLoader.exists(path))
static var _short := {}
static var _long := {}
static var _chapter := {}


## The launch argument selects the slot even if an incomplete installation
## can only play the short opening. Never offer to replace the ordinary save.
static func select_slot(args: PackedStringArray) -> void:
	if "--long-opening" in args:
		Game.save_path = SAVE
		chosen = installed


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
