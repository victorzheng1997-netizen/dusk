extends Node
## The "Game" autoload: owns the session state and the story scripts.

signal busy_changed(b: bool)
signal clue_added(id: String)
signal deduction_made(id: String)
## Just before a save is written: the map records where Rook stands.
signal saving
## Something the player should hear about once, shown by the map as a toast.
signal notice_posted

const Chapters := preload("res://core/chapters.gd")
const RECOVERED := "Your last save was damaged, so this is the one before it."
const SAVE_FAILED := "Couldn't save. Your disk may be full."

const STORY_DIR := "res://story"
const START_MAP := "harbour"
## Map ids as saves store them, and the scene each one opens.
## Visits beyond Greyhallow are saveable but have no town map pin.
const VISITS := {
	"barney_home": "res://maps/barney_home.tscn",
	"grace_home": "res://maps/grace_home.tscn",
	"vale_home": "res://maps/vale_home.tscn",
	"fire_city": "res://maps/fire_city.tscn",
	"fire_room": "res://maps/fire_room.tscn",
	"fire_flat": "res://maps/fire_flat.tscn",
}
const MAPS := {
	"marsh": "res://maps/marsh.tscn",
	"cannery": "res://maps/cannery.tscn",
	"office": "res://maps/office.tscn",
	"inn": "res://maps/inn.tscn",
	"inn_room": "res://maps/inn_room.tscn",
	"churchyard": "res://maps/churchyard.tscn",
	"chapel": "res://maps/chapel.tscn",
	"harbour": "res://maps/harbour.tscn",
	"cottage": "res://maps/cottage.tscn",
	"bedroom": "res://maps/bedroom.tscn",
	"practice": "res://maps/practice.tscn",
	"west_road": "res://maps/west_road.tscn",
	"records": "res://maps/records.tscn",
	"kennels": "res://maps/kennels.tscn",
	"marsh_road": "res://maps/marsh_road.tscn",
	"marsh_pen": "res://maps/marsh_pen.tscn",
	"feed_room": "res://maps/feed_room.tscn",
	"kit_home": "res://maps/kit_home.tscn",
}

var notice := ""
## The chapter the last save had reached, so the next one is kept as it begins.
var _chapter := 0
## Bots keep chapter starts too, though their saves aren't the player's.
var keeps_chapters := false
## Saving has failed since the last save that worked: say so only once.
var _save_failing := false
var state := GameStateData.new()
var story := {}
var story_errors: Array[String] = []
## Three games side by side. Use SaveSlots to choose between them.
var slots: Array[String] = ["user://save.json", "user://save_2.json", "user://save_3.json"]
## Where developer launches save, so they never touch the player's games.
const DEV_SAVE := "user://dev_save.json"
## The one being played. The rehearsal and tests set their own.
var save_path := first_save(OS.get_cmdline_user_args(), OS.is_debug_build())
var options := Options.load_from()
## The lines this player has read, across all their games.
var read := preload("res://core/read_lines.gd").new()
## A save has just been loaded: the map says where things stand.
var recap_due := false
## A new friend found the party full. The map asks once the scene is over.
var choose_who_rests := false
var busy := false:
	set(v):
		if v != busy:
			busy = v
			busy_changed.emit(v)


func _init() -> void:
	load_story()


## Decided here, not on the title: a recording can open a map directly.
func first_save(args: PackedStringArray, debug: bool) -> String:
	var dev := debug and Array(args).any(func(a): return a.begins_with("--dev-"))
	return DEV_SAVE if dev else slots[0]


func _ready() -> void:
	read.load_file()
	get_window().size_changed.connect(_on_resize, CONNECT_DEFERRED)
	add_child(PerformanceStats.new())
	if OS.is_debug_build() and not Engine.get_write_movie_path().is_empty():
		get_tree().process_frame.connect(_capture_frame)


func _on_resize() -> void:
	options.sync_render_size(get_window())


func _capture_frame() -> void:
	# macOS can occlude the window while Movie Maker is still writing
	# frames. Render to the viewport even when there is no drawable.
	if not DisplayServer.window_can_draw():
		RenderingServer.force_draw(false, get_process_delta_time())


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
	recap_due = false
	_chapter = 0
	state = GameStateData.new()
	state.party.append(Creature.create("wick", 12))


func has_save() -> bool:
	return SaveSystem.load_state(save_path) != null


func continue_game() -> bool:
	var s := SaveSystem.load_state(save_path)
	if s == null:
		return false
	if LongOpening.MAPS.has(s.map):
		if not LongOpening.installed:
			LongOpening.finish(s)
		else:
			# The scene rebuilds its actors and props at their starting marks.
			s.position = Vector3.INF
			s.facing = Vector2.DOWN
	# Chapter 2 used to play out at the office ledger.
	ChapterTwo.migrate(s)
	preload("res://world/chapter_eight.gd").recover_walk(s)
	if not has_map(s.map):
		# A place on a map this build doesn't have means nothing in the
		# harbour: keep the story and start at the spawn.
		push_warning("saved map '%s' is unknown, using the harbour" % s.map)
		s.map = START_MAP
		s.position = Vector3.INF
		s.facing = Vector2.DOWN
	state = s
	_chapter = Chapters.reached(s)
	recap_due = true
	if SaveSystem.recovered(save_path):
		post_notice(RECOVERED)
	return true


func post_notice(text: String) -> void:
	notice = text
	notice_posted.emit()


## The waiting notice, once.
func take_notice() -> String:
	var text := notice
	notice = ""
	return text


func has_map(id: String) -> bool:
	return VISITS.has(id) or MAPS.has(id) or (LongOpening.MAPS.has(id) and LongOpening.installed)


## The scene for a map id. An unknown id gives the harbour.
func map_path(id: String) -> String:
	if LongOpening.MAPS.has(id) and LongOpening.installed:
		return LongOpening.MAPS[id]
	return VISITS.get(id, MAPS.get(id, MAPS[START_MAP]))


## Opens another map with Rook at `at` (their feet, in metres), facing
## `facing` (x, z). Vector3.INF means that map's own spawn. The caller owns
## the fade and Game.busy, and the new map saves from its _ready. On an error
## nothing has changed and the current map stays open.
func travel(id: String, at: Vector3, facing: Vector2) -> Error:
	if not has_map(id):
		push_warning("can't travel to unknown map '%s'" % id)
		return ERR_DOES_NOT_EXIST
	var err := get_tree().change_scene_to_file(map_path(id))
	if err != OK:
		return err
	# The new map enters the tree at the end of the frame, so it reads these.
	state.map = id
	state.position = at if at.is_finite() else Vector3.INF
	state.facing = facing.normalized() if facing.is_finite() and not facing.is_zero_approx() else Vector2.DOWN
	return OK


func save_now() -> Error:
	saving.emit()
	var err := SaveSystem.save(state, save_path)
	if err == OK:
		_save_failing = false
		# Tests, rehearsals and recordings have saves of their own.
		if save_path in slots:
			read.save_file()
		if save_path in slots or keeps_chapters:
			_keep_chapter()
	return err


## Reaching a chapter leaves a copy of the game for chapter select.
func _keep_chapter() -> void:
	var now: int = Chapters.reached(state)
	if now > _chapter:
		Chapters.keep(now, state)
	_chapter = now


## Skips a state with no party: SaveSystem won't load one, so writing it
## would lose the player's real save (a scene run without the title).
func autosave() -> void:
	if state.party.is_empty():
		push_warning("autosave skipped: no party")
		return
	var err := save_now()
	if err != OK:
		push_warning("autosave failed: %s" % error_string(err))
		if not _save_failing:
			post_notice(SAVE_FAILED)
		_save_failing = true


func make_deduction(a: String, b: String) -> String:
	var id := state.case_file.try_deduce(a, b)
	if id == "":
		return ""
	state.note_deduction(id)
	deduction_made.emit(id)
	return id


## Settles a story battle and returns the dialogue label to run next.
## A loss is never a game over: the party is healed and the scene puts
## Rook back in front of the opponent to try again.
func handle_battle_end(battle_id: String, result: String) -> String:
	var b := GameData.battle(battle_id)
	if b.get("spar", false):
		for d: Dictionary in b.enemies:
			state.set_flag("sparred_" + d.species)
		state.heal_everyone()
		# A story spar names its own way on, and remembers a win.
		var own: String = {"won": "on_win", "left": "on_leave"}.get(result, "on_lose")
		if b.has(own):
			if result == "won":
				state.set_flag(battle_id + "_won")
			return b[own]
		if b.has("on_finish"):
			return b.on_finish
		return {"won": "spar_win", "left": "spar_stop"}.get(result, "spar_loss")
	if b.get("wild", false):
		if result == "left" and b.get("joins", true):
			return b.on_leave
		if result == "befriended" and not b.get("joins", true):
			# Settled, but it has a home of its own to go to.
			state.set_flag(battle_id + "_won")
			return b.on_friend
		if result == "befriended":
			var species: String = b.enemies[0].species
			if state.knows(species):
				return b.on_leave
			choose_who_rests = not state.welcome(Creature.create(species, int(b.enemies[0].level)))
			state.set_flag(species + "_befriended")
			return b.on_friend
	if result == "left" and b.has("on_leave"):
		# Calling off a story fight is never worse than losing it.
		state.heal_everyone()
		return b.on_leave
	if result == "won":
		# No autosave here: the follow-up dialogue still has to run. The
		# overworld saves when that dialogue ends.
		state.set_flag(battle_id + "_won")
		return b.get("on_win", "")
	state.heal_everyone()
	return b.get("on_lose", "")
