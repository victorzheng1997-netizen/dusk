class_name HarbourSound
extends Node
## The harbour owns its mix. Leaving the map releases all players and cues.

const WATER := preload("res://audio/quay.ogg")
const MEMORY := preload("res://audio/bus_memory.ogg")
const SKYLINE := preload("res://audio/skyline.ogg")

var water := AudioStreamPlayer.new()
var score := preload("res://audio/score.gd").new()
var piano := AudioStreamPlayer.new()
var clock := AudioStreamPlayer.new()
var foley := HarbourFoley.new()
var _rook: Walker
var _wick: Walker
var _boot_distance := 0.0
var _paw_distance := 0.0
var _fade: Tween
var _capture_end := 0
var indoors := false
var tavern := false
var marsh := false
var works := false
var hilltop := false
var city_street := false
var has_clock := false


func bind(rook: Walker, wick: Walker, dialogue: DialogueBox, case_ui: CaseFileUI) -> void:
	_rook = rook
	_wick = wick
	if not Engine.get_write_movie_path().is_empty():
		_capture_end = OS.get_environment("DUSK_CAPTURE_FRAMES").to_int()
	add_child(foley)
	water.bus = &"Ambience"
	piano.bus = &"Music"
	add_child(water)
	add_child(piano)
	add_child(score)
	score.bind(get_parent(), piano)
	clock.bus = &"Ambience"
	clock.volume_db = -4.0
	var ticks := preload("res://audio/clock.ogg").duplicate() as AudioStreamOggVorbis
	ticks.loop = true
	clock.stream = ticks
	add_child(clock)
	var looped := (preload("res://audio/inn.ogg") if tavern else WATER).duplicate() as AudioStreamOggVorbis
	if marsh:
		looped = preload("res://audio/marsh.ogg").duplicate() as AudioStreamOggVorbis
	if works:
		looped = preload("res://audio/cannery.ogg").duplicate() as AudioStreamOggVorbis
	looped.loop = true
	water.stream = looped
	water.volume_db = -55.0
	water.play()
	rook.moved.connect(_boot)
	wick.moved.connect(_paw)
	dialogue.closed.connect(_end_phrase)
	case_ui.opened.connect(foley.play_cue.bind("paper"))
	Game.clue_added.connect(_clue)


func _exit_tree() -> void:
	score.bed.stop()
	score.fight.stop()
	water.stop()
	piano.stop()
	clock.stop()


func _clue(_id: String) -> void:
	foley.play_cue("confirm")


func _process(delta: float) -> void:
	# Fixed-length captures leave six extra frames for mixer shutdown.
	if _capture_end > 0 and Engine.get_process_frames() >= _capture_end:
		queue_free()
		return
	# Ada's clock ticks once Rook has wound it, after the key stops turning.
	if has_clock and not clock.playing and Game.state.has_flag("clock_wound") and not foley.is_playing():
		clock.play()
	# The tide rises in the mix on the pier and recedes uphill. Leave space
	# for the piano while it is audible, even if the player skips a line.
	var shore := smoothstep(-13.0, 6.0, _rook.global_position.z)
	var db := -29.0 if indoors else lerpf(-26.0, -6.0, shore)
	if works:
		db = -19.0 if indoors else (-10.0 if Game.busy else -5.0)
	elif marsh:
		db = -10.0 if Game.busy else -5.0
	elif tavern:
		db = -12.0 if Game.busy else -7.0
	elif hilltop or city_street:
		db = -21.0
	# The quay draws back under talk and fights, as the places above do, and
	# leaves the same space for the piano. Never both at once.
	var quay := not (indoors or works or marsh or tavern or hilltop or city_street)
	if (piano.playing and Game.options.music > 0.0) or (quay and Game.busy):
		db -= 4.0
	water.volume_db = move_toward(water.volume_db, db, 25.0 * delta)


static func surface(pos: Vector3) -> String:
	var on_deck := pos.x >= HarbourLayout.PIER_X.x and pos.x <= HarbourLayout.PIER_X.y
	if on_deck and pos.z > HarbourLayout.QUAY_EDGE_Z and pos.z <= HarbourLayout.PIER_END_Z:
		return "step_wood"
	if pos.z < -4.0 and (pos.x < HarbourLayout.PATH_X.x or pos.x > HarbourLayout.PATH_X.y):
		return ""
	return "step_stone"


func boot_cue(pos: Vector3) -> String:
	# The city street, lane and shelter road are all cobbled.
	if city_street:
		return "step_stone"
	if marsh:
		return "step_wood" if MarshLayout.on_boards(pos) else "step_marsh"
	if hilltop and absf(pos.x) > 1.54 and (pos.z > 4 or pos.z < (-1.1 if pos.x > 0 else 0.85)):
		return ""
	return "step_wood" if indoors else surface(pos)


func _boot(pos: Vector3) -> void:
	if not _rook.is_on_floor():
		return
	# The displacement from move_and_slide excludes teleports and wall pushes.
	var d := _rook.get_position_delta()
	_boot_distance += Vector2(d.x, d.z).length()
	var stride := 1.38 if _rook.running else 0.98
	if _boot_distance >= stride:
		_boot_distance = fmod(_boot_distance, stride)
		var cue := boot_cue(pos)
		if cue != "":
			foley.play_cue(cue)


func _paw(_pos: Vector3) -> void:
	if not _wick.is_on_floor():
		return
	var d := _wick.get_position_delta()
	_paw_distance += Vector2(d.x, d.z).length()
	if _paw_distance >= 1.19:
		_paw_distance = fmod(_paw_distance, 1.19)
		foley.play_cue("paw")


func play_cue(cue: String) -> void:
	if cue != "bus_memory" and cue != "skyline":
		foley.play_cue(cue)
		return
	if _fade:
		_fade.kill()
	piano.stream = MEMORY if cue == "bus_memory" else SKYLINE
	piano.volume_db = -4.0 if cue == "bus_memory" else 0.0
	piano.play()


func _end_phrase(_label: String) -> void:
	if not piano.playing or (_fade and _fade.is_running()):
		return
	_fade = create_tween()
	_fade.tween_property(piano, "volume_linear", 0.0, 2.0)
	_fade.tween_callback(piano.stop)
