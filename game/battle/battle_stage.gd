class_name BattleStage
extends Node3D
## Temporary actors on the real quay. The dialogue owns the input lock.
## Presentation only. BattleEngine has already resolved each turn.

signal pose_reached(pose: String)

const WINDUP := 0.16
const FLIGHT := 0.34
const STRIKES := ["lunge", "pinch", "peck", "kiln_heave", "bramble_rush", "slate_charge", "springheel", "thornbound"]
const BRACES := ["hold_fast", "shell_up", "smouldercoat"]
const MIDDLING := 0.45
const FILL := 4.4

var _fx: BattleEffects
var _sounds: BattleFoley
var _miss := false
var _incoming := ""
## How hard the next hit lands, 0 to 1. A hit nobody described is middling.
var _force := MIDDLING
var _hush: Tween
var _jolt: Tween

@onready var _rook: Walker = $"../Rook"
@onready var _wick: Follower = $"../Wick"
@onready var _rig: CameraRig = $"../CameraRig"

var _actors := {}
var _return_pos: Vector3
var _return_facing: Vector2
var _fill_pos: Vector3
var _fill_range: float
var _fill_energy: float


func enter(battle_id: String, player_species: String, foe_species: String) -> void:
	var arena: Dictionary = HarbourLayout.ARENAS[battle_id]
	var centre: Vector3 = arena.centre
	var left := centre - Vector3.RIGHT * float(arena.spread)
	var right := centre + Vector3.RIGHT * float(arena.spread)
	_return_pos = _rook.global_position
	_return_facing = _rook.facing_vec
	for actor in [_rook, _wick]:
		actor.set_physics_process(false)
		actor.velocity = Vector3.ZERO
	_wick.hide()
	_fx = BattleEffects.new()
	add_child(_fx)
	_sounds = BattleFoley.new()
	add_child(_sounds)
	var player := _spawn("player", player_species, left)
	var foe := _spawn("enemy", foe_species, right)
	var fill := _rook.get_node("Fill") as OmniLight3D
	_fill_pos = fill.position
	_fill_range = fill.omni_range
	_fill_energy = fill.light_energy
	fill.light_energy = FILL
	fill.omni_range = 6.5
	# The same soft fill reaches both combatants while the camera is low.
	fill.position.x = arena.spread + arena.rook_back
	_walk_to(_rook, left - Vector3.RIGHT * float(arena.rook_back))
	player.global_position = _wick.global_position
	_slide(player, left)
	foe.global_position = right + Vector3.RIGHT * 0.65
	_slide(foe, right)
	await _rig.frame_battle(centre)
	_rook.face_toward(left)
	player.set_physics_process(true)
	foe.set_physics_process(true)
	pose_reached.emit("ready")


func exit() -> void:
	for t: Tween in [_hush, _jolt]:
		if t:
			t.kill()
	_rig._cam.v_offset = 0.0
	_force = MIDDLING
	for child in get_children():
		child.free()
	_actors.clear()
	_miss = false
	_incoming = ""
	var fill := _rook.get_node("Fill") as OmniLight3D
	fill.position = _fill_pos
	fill.omni_range = _fill_range
	fill.light_energy = _fill_energy
	_wick._trail.clear()
	_wick.show()
	_wick.global_position = _rook.global_position + Vector3.RIGHT * _wick.idle_gap
	_wick.reset_physics_interpolation()
	_walk_to(_wick, _return_pos - Vector3.RIGHT * _wick.idle_gap)
	_walk_to(_rook, _return_pos)
	await _rig.release(_return_pos)
	_rook.face_toward(_return_pos + Vector3(_return_facing.x, 0, _return_facing.y))
	_wick.face_toward(_wick.global_position + Vector3(_return_facing.x, 0, _return_facing.y))
	_rook.set_physics_process(true)
	_wick.set_physics_process(true)


func _slide(actor: Node3D, goal: Vector3) -> Tween:
	actor.reset_physics_interpolation()
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(actor, "global_position", goal, CameraRig.SWING_TIME * 0.85).set_trans(Tween.TRANS_SINE)
	return t


func _walk_to(actor: Walker, goal: Vector3) -> void:
	actor.face_toward(goal)
	actor._animate(0.0, 0.0)
	var t := _slide(actor, goal)
	t.parallel().tween_method(func(time: float):
		actor._animate(time - actor._walk_time, actor.walk_speed)
	, 0.0, CameraRig.SWING_TIME, CameraRig.SWING_TIME * 0.85)
	t.tween_callback(actor._animate.bind(0.0, 0.0))


func combatant(side: String) -> BattleFighter:
	return _actors.get("enemy" if side == "foe" else side)


func _spawn(side: String, species: String, at: Vector3) -> BattleFighter:
	var fighter := BattleFighter.new()
	fighter.setup(side, species, to_local(at), _wick)
	add_child(fighter)
	fighter.set_physics_process(false)
	_actors[side] = fighter
	return fighter


## Exchange doubles in the same pool of light without rebuilding the stage.
func switch_player(species_id: String) -> void:
	var outgoing := combatant("player")
	if not outgoing:
		return
	var mark := outgoing.home
	var edge := mark - Vector3.RIGHT * 0.86
	if outgoing.visible:
		outgoing.set_physics_process(false)
		outgoing.set_pose("guard")
		outgoing.ink.set_shader_parameter("dissolve", 0.0)
		var back := outgoing.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		back.tween_property(outgoing, "position", edge, 0.24).set_trans(Tween.TRANS_SINE)
		back.parallel().tween_property(outgoing.ink, "shader_parameter/dissolve", 1.0, 0.24)
		await back.finished
	outgoing.free()
	var arriving := _spawn("player", species_id, to_global(mark))
	arriving.position = edge
	arriving.reset_physics_interpolation()
	arriving.ink.set_shader_parameter("dissolve", 1.0)
	var step := arriving.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	step.tween_property(arriving, "position", mark, 0.32).set_trans(Tween.TRANS_SINE)
	step.parallel().tween_property(arriving.ink, "shader_parameter/dissolve", 0.0, 0.24)
	await step.finished
	_scuff(arriving, arriving.forward, 3)
	arriving.set_physics_process(true)
	pose_reached.emit("sent_" + species_id)


func set_condition(side: String, hp: int, maximum: int, status: String) -> void:
	var actor := combatant(side)
	if actor:
		actor.set_condition(hp, maximum, status)


## Told just before a hurt: the share of their strength it takes, and whether
## it was the right thing to hit them with.
func prepare_hit(lost: float, mult: float) -> void:
	_force = clampf(0.2 + lost * 1.5, 0.0, 1.0)
	if mult >= 2.0:
		_force = maxf(_force, 0.85)
	elif mult <= 0.5:
		_force = minf(_force, 0.2)


## Puddles on the quay and the marsh. Dry boards and stone everywhere else.
func wet(at: Vector3) -> bool:
	match get_parent().get_meta("map_id", "harbour"):
		"harbour": return at.z > 0.0 and HarbourSound.surface(at) == "step_stone"
		"marsh": return not MarshLayout.on_boards(at)
	return false


func _scuff(s: BattleFighter, away: Vector3, count: int, power := 0.5) -> void:
	if s.species != "haarmoth":
		_fx.scuff(s.position, away, count, wet(s.global_position), power)


## The soft fill drops back while a move carries its own light, so the light
## it throws is the one you notice. Nobody ever falls out of sight.
func _quiet(time: float) -> void:
	if _hush:
		_hush.kill()
	var fill := _rook.get_node("Fill") as OmniLight3D
	_hush = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	_hush.tween_property(fill, "light_energy", FILL * 0.68, WINDUP)
	_hush.tween_interval(time)
	_hush.tween_property(fill, "light_energy", FILL, 0.4)


## A heavy blow knocks the camera down a texel or two. Others don't move it.
func _knock(force: float) -> void:
	if force < 0.7:
		return
	if _jolt:
		_jolt.kill()
	var cam := _rig._cam
	_jolt = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_jolt.tween_method(func(u: float):
		cam.v_offset = WorldScale.px(2.4 * force) * cos(u * TAU * 1.5) * (1.0 - u)
	, 0.0, 1.0, 0.2)


func prepare_move(_side: String, _move: String, missed: bool) -> void:
	_miss = missed


func act(side: String, kind: String, move := "", hit := false) -> void:
	var s := combatant(side)
	if not s or not s.visible:
		return
	var tag := "player" if side == "player" else "foe"
	match kind:
		"attack":
			var missed := _miss
			_miss = false
			_incoming = move if hit and not missed else ""
			await _attack(s, tag, move, hit and not missed, missed)
		"hurt":
			var source := move if move != "" else _incoming
			_incoming = ""
			await _hurt(s, tag, source)
		"faint":
			await _faint(s, tag)


func _attack(s: BattleFighter, tag: String, move: String, hit: bool, missed: bool) -> void:
	var target := combatant("enemy" if tag == "player" else "player")
	var strike := move in STRIKES or move == ""
	var brace := move in BRACES
	var travel := 0.19 if strike else FLIGHT
	var reach := 0.0 if brace else 0.095
	if strike:
		var gap := 1.1 if move != "peck" else 1.0
		reach = 0.5 if move == "" else absf(target.home.x - s.home.x) - gap
		if missed:
			reach -= 0.62
	if not brace and move not in ["low_growl", "mourning_cry"]:
		_rig.track_strike(s.forward.x, WINDUP + travel, 1.0 if strike else 0.58)
	_sounds.play_cue(move)
	if not strike:
		_quiet(FLIGHT)
		_fx.gather(s, move, WINDUP)
	s.set_pose("windup")
	pose_reached.emit(tag + "_windup")
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(s, "position", s.home - s.forward * (0.13 if strike else 0.045), WINDUP).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.set_pose.bind("attack" if strike else ("guard" if brace else "cast")))
	if not strike:
		t.tween_callback(_fx.launch.bind(s, target, move, missed, FLIGHT))
		t.tween_property(s, "position", s.home + s.forward * reach, FLIGHT * 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_callback(pose_reached.emit.bind(move + "_cast"))
		t.tween_interval(FLIGHT * 0.5)
	else:
		t.tween_callback(_scuff.bind(s, -s.forward, 5, 0.6))
		t.tween_property(s, "position", s.home + s.forward * reach, travel).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if move not in ["pinch", "kiln_heave"]:
			var height := 0.42 if move in ["peck", "springheel"] else (0.12 if move == "slate_charge" else 0.15)
			t.parallel().tween_method(func(u: float): s.lift(height * 4.0 * u * (1.0 - u)), 0.0, 1.0, travel)
	if strike:
		t.tween_callback(_scuff.bind(s, s.forward, 4))
	t.tween_callback(pose_reached.emit.bind(tag + "_attack"))
	if missed:
		t.tween_callback(_sounds.play_cue.bind("miss"))
		t.tween_callback(pose_reached.emit.bind(tag + "_miss"))
	t.tween_interval(0.035 if strike else 0.017)
	await t.finished

	# Direct damage plays next. Hold at contact for three ticks, recover
	# during recoil, and plant the feet before another turn can begin.
	var recovery := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	recovery.tween_interval(0.05 if hit else 0.085)
	if strike:
		recovery.tween_callback(s.set_pose.bind("windup"))
	recovery.tween_property(s, "position", s.home, 0.185).set_trans(Tween.TRANS_SINE)
	recovery.tween_callback(s.set_pose.bind("idle"))
	if not hit:
		await recovery.finished


func _hurt(s: BattleFighter, tag: String, source: String) -> void:
	var burn := source == "burn"
	var force := _force
	_force = MIDDLING
	s.set_pose("hurt")
	_fx.impact(s, source, force)
	if not burn:
		_sounds.play_cue("impact")
		_knock(force)
	s.ink.set_shader_parameter("hit_flash", 0.12 if burn else 0.19)
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var recoil := Vector3.ZERO if burn else -s.forward * lerpf(0.12, 0.31, force)
	# The harder it lands, the longer both of them hang on the contact.
	t.tween_interval(lerpf(0.034, 0.075, force))
	t.tween_callback(pose_reached.emit.bind(tag + "_hurt"))
	if not burn:
		t.tween_callback(_scuff.bind(s, -s.forward, roundi(lerpf(2, 8, force)), 0.55))
	t.tween_property(s, "position", s.home + recoil, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s.ink, "shader_parameter/hit_flash", 0.0, 0.115)
	t.tween_property(s, "position", s.home, 0.145).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.set_pose.bind("idle"))
	await t.finished


func _faint(s: BattleFighter, tag: String) -> void:
	_sounds.play_cue("faint")
	s.ink.set_shader_parameter("dissolve", 0.0)
	s.set_pose("hurt")
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(0.115)
	t.tween_callback(s.set_pose.bind("faint"))
	t.tween_callback(pose_reached.emit.bind(tag + "_faint"))
	t.tween_callback(_scuff.bind(s, s.forward, 5, 0.6))
	t.tween_callback(_scuff.bind(s, -s.forward, 5, 0.6))
	t.tween_interval(0.34)
	t.tween_property(s.ink, "shader_parameter/dissolve", 1.0, 0.36)
	t.tween_callback(s.hide)
	await t.finished
