extends Node
## The "Game" autoload: owns the session state and the story scripts.

signal busy_changed(b: bool)
signal clue_added(id: String)
signal deduction_made(id: String)

const STORY_DIR := "res://story"

var state := GameStateData.new()
var story := {}
var story_errors: Array[String] = []
var save_path := "user://save.json"
var options := Options.load_from()
var busy := false:
	set(v):
		if v != busy:
			busy = v
			busy_changed.emit(v)


func _init() -> void:
	load_story()


func load_story() -> void:
	story = {}
	story_errors = []
	var d := DirAccess.open(STORY_DIR)
	if d == null:
		return
	var files := Array(d.get_files()).filter(func(f): return f.ends_with(".dlg"))
	files.sort()
	for f in files:
		var r := DlgParser.parse(FileAccess.get_file_as_string(STORY_DIR + "/" + f))
		for e in r.errors:
			story_errors.append("%s %s" % [f, e])
			push_error("story: %s %s" % [f, e])
		story.merge(r.nodes)


func new_game() -> void:
	state = GameStateData.new()
	state.party.append(Creature.create("wick", 12))
	state.cell = Vector2i(-1, -1)
	state.facing = Vector2i(0, -1)


func has_save() -> bool:
	return SaveSystem.load_state(save_path) != null


func continue_game() -> bool:
	var s := SaveSystem.load_state(save_path)
	if s == null:
		return false
	state = s
	return true


func save_now() -> Error:
	return SaveSystem.save(state, save_path)


## Skips a state with no party: SaveSystem won't load one, so writing it
## would lose the player's real save (a scene run without the title).
func autosave() -> void:
	if state.party.is_empty():
		push_warning("autosave skipped: no party")
		return
	var err := save_now()
	if err != OK:
		push_warning("autosave failed: %s" % error_string(err))


func make_deduction(a: String, b: String) -> String:
	var id := state.case_file.try_deduce(a, b)
	if id == "":
		return ""
	for d in GameData.deductions():
		if d.id == id and d.get("sets_flag", "") != "":
			state.set_flag(d.sets_flag)
	deduction_made.emit(id)
	return id


## Settles a story battle and returns the dialogue label to run next.
## A loss is never a game over: the party is healed and the scene puts
## Rook back in front of the opponent to try again.
func handle_battle_end(battle_id: String, result: String) -> String:
	var b := GameData.battle(battle_id)
	if result == "won":
		# No autosave here: the follow-up dialogue still has to run. The
		# overworld saves when that dialogue ends.
		state.set_flag(battle_id + "_won")
		return b.get("on_win", "")
	for c in state.party:
		c.heal_full()
	return b.get("on_lose", "")
