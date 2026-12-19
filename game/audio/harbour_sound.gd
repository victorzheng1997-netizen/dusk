class_name HarbourSound
extends Node
## The harbour owns its mix. Leaving the map releases all players and cues.

const WATER := preload("res://audio/quay.ogg")
const MEMORY := preload("res://audio/bus_memory.ogg")
const SKYLINE := preload("res://audio/skyline.ogg")
const CITY := preload("res://audio/city_street.ogg")
const RAIN := preload("res://audio/rain_window.ogg")
const WIND := preload("res://audio/wind.ogg")
const GULL := preload("res://audio/gull_far.ogg")
## Seconds between distant gulls, at random.
const GULL_GAP := Vector2(9.0, 25.0)

var water := AudioStreamPlayer.new()
var score := preload("res://audio/score.gd").new()
var piano := AudioStreamPlayer.new()
var clock := AudioStreamPlayer.new()
var foley := HarbourFoley.new()
## Weather over the bed: rain on Laundry Row's window, wind on the coast.
var air := AudioStreamPlayer.new()
var gull := AudioStreamPlayer.new()
var _rook: Walker
var _wick: Walker
var _boot_distance := 0.0
var _paw_distance := 0.0
var _fade: Tween
var _capture_end := 0
var indoors := false
var tavern := false
var marsh := false
var terrain := ""
var works := false
var hilltop := false
var city_street := false
var has_clock := false
var rain := false
var windy := false
var day_quay := false
var gulls := false
var under_roof := false
var _gull_wait := 6.0
var _roof_filter: AudioEffectLowPassFilter
var _roof_cutoff := 20500.0


## Muffle outdoor ambience under the lower ward roof (~900 Hz low-pass, -8 dB)
## and restore the open-air bus when returning outside.
func set_under_roof(on: bool) -> void:
	under_roof = on
	if on:
		_ensure_roof_filter()


func roof_cutoff() -> float:
	return _roof_filter.cutoff_hz if _roof_filter != null else 20500.0


func _ensure_roof_filter() -> void:
	if _roof_filter != null:
		return
	var bus_idx := AudioServer.get_bus_index(&"Ambience")
	if bus_idx < 0:
		return
	_roof_filter = AudioEffectLowPassFilter.new()
	_roof_filter.cutoff_hz = _roof_cutoff
	AudioServer.add_bus_effect(bus_idx, _roof_filter)


func _remove_roof_filter() -> void:
	if _roof_filter == null:
		return
	var bus_idx := AudioServer.get_bus_index(&"Ambience")
	if bus_idx >= 0:
		for i in range(AudioServer.get_bus_effect_count(bus_idx) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus_idx, i) == _roof_filter:
				AudioServer.remove_bus_effect(bus_idx, i)
	_roof_filter = null
	_roof_cutoff = 20500.0


func _init() -> void:
	# Made with the mixer so they are freed with it, bound to a map or not.
	for player in [foley, water, piano, score, clock, air, gull]:
		add_child(player)


func bind(rook: Walker, wick: Walker, dialogue: DialogueBox, case_ui: CaseFileUI) -> void:
	_rook = rook
	_wick = wick
	if not Engine.get_write_movie_path().is_empty():
		_capture_end = OS.get_environment("DUSK_CAPTURE_FRAMES").to_int()
	piano.bus = &"Music"
	score.bind(get_parent(), piano)
	clock.bus = &"Ambience"
	clock.volume_db = -4.0
	var ticks := preload("res://audio/clock.ogg").duplicate() as AudioStreamOggVorbis
	ticks.loop = true
	clock.stream = ticks
	dress_streams()
	rook.moved.connect(_boot)
	wick.moved.connect(_paw)
	dialogue.closed.connect(_end_phrase)
	case_ui.opened.connect(foley.play_cue.bind("paper"))
	Game.clue_added.connect(_clue)


## Chooses the bed and the weather from the flags the place set. Safe to
## run again: there is only ever one bed and one weather player.
func dress_streams() -> void:
	var source: AudioStreamOggVorbis = WATER
	if tavern:
		source = preload("res://audio/inn.ogg")
	elif marsh:
		source = preload("res://audio/marsh.ogg")
	elif works:
		source = preload("res://audio/cannery.ogg")
	elif city_street:
		source = CITY
	water.bus = &"Ambience"
	water.stream = _loop(source)
	water.volume_db = -55.0
	# A city window hears the rain, not the sea.
	if rain:
		water.stop()
	else:
		water.play()
	air.bus = &"Ambience"
	air.stop()
	air.stream = null
	if rain or windy:
		air.stream = _loop(RAIN if rain else WIND)
		air.volume_db = -55.0
		air.play()
	gull.bus = &"Ambience"
	gull.stream = GULL


## A private looping copy, named after its file.
static func _loop(source: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	var copy := source.duplicate() as AudioStreamOggVorbis
	copy.loop = true
	copy.resource_name = source.resource_path.get_file().get_basename()
	return copy


## Rain comes up in the quiet beats; wind sits under the sea. Both draw back
## while Rook talks.
func air_target() -> float:
	# Up on the hill the sea is far off and the wind is most of what you hear.
	var db := -20.0 if day_quay else -16.0
	if rain:
		db = -9.0
	elif hilltop:
		db = -13.0
	if Game.busy:
		db -= 5.0
	return db


## Now and then a gull far off, never over a line.
func tick_gulls(delta: float) -> void:
	if not gulls:
		return
	_gull_wait -= delta
	if _gull_wait > 0.0 or Game.busy or gull.playing:
		return
	gull.pitch_scale = randf_range(0.88, 1.06)
	gull.volume_db = randf_range(-30.0, -22.0)
	gull.play()
	_gull_wait = randf_range(GULL_GAP.x, GULL_GAP.y) * (0.7 if day_quay else 1.0)


func _exit_tree() -> void:
	_remove_roof_filter()
	score.bed.stop()
	score.fight.stop()
	air.stop()
	gull.stop()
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
	# Public wall clocks tick on their own; Ada's clock ticks once Rook winds it.
	if has_clock and not clock.playing and (terrain in ["records", "fire_room"] or Game.state.has_flag("clock_wound")) and not foley.is_playing():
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
	if under_roof:
		db -= 8.0
	water.volume_db = move_toward(water.volume_db, db, 25.0 * delta)
	if under_roof or _roof_filter != null:
		var goal := 900.0 if under_roof else 20500.0
		var t := 1.0 - exp(-delta * 6.5)
		_roof_cutoff = exp(lerpf(log(_roof_cutoff), log(goal), t))
		if absf(_roof_cutoff - goal) < 12.0:
			_roof_cutoff = goal
		if _roof_filter != null:
			_roof_filter.cutoff_hz = _roof_cutoff
		if not under_roof and _roof_cutoff >= 20400.0:
			_remove_roof_filter()
	if air.playing:
		air.volume_db = move_toward(air.volume_db, air_target(), 25.0 * delta)
	tick_gulls(delta)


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
	match terrain:
		"marsh_road":
			if pos.x > 13.1 and pos.z > 1.5:
				return "step_wood"
			return "step_stone" if absf(pos.z) < 1.22 or (absf(pos.x - 10.0) < 2.7 and pos.z < 0) else "step_marsh"
		"marsh_pen":
			return "step_wood" if absf(pos.x - 0.25) < 5.4 and pos.z < 2.33 else "step_stone"
		"kennels":
			return "step_wood" if pos.x > 2.7 and pos.z < -0.78 else "step_stone"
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
