class_name BattleStage
extends Node3D
## The fight as you see it on the real quay: Rook behind, up to two creatures a
## side, whoever is behind the fight at the far end. The dialogue owns the
## input lock. Presentation only: BattleRules has already settled what happens.
## Fighters go by the rules' ids, "p0" and "e0".

signal pose_reached(pose: String)

const WINDUP := 0.16
const FLIGHT := 0.34
const STRIKES := ["lunge", "pinch", "peck", "kiln_heave", "bramble_rush", "slate_charge", "springheel", "thornbound"]
const BRACES := ["hold_fast", "shell_up", "smouldercoat"]
const FILL := 4.4
## Where two on a side stand, from the centre of the arena. The first friend
## and the second enemy are in front. One alone stands at the arena's spread.
const FRIENDS := [Vector3(-1.05, 0, 0.62), Vector3(-2.2, 0, -0.5)]
const FOES := [Vector3(2.75, 0, -0.5), Vector3(0.98, 0, 0.62)]
## Where somebody Rook whistled for makes their move.
const HELPER := Vector3(-0.6, 0, 1.25)
## Aim low, so the fight stands clear of the words.
const AIM := Vector3(0, -0.42, 0)
const CLIMB := 0.75
## Moves without art or a sound of their own borrow the nearest.
const LOOKS := {"black_flame": "ember_flick", "squall": "gust", "dive": "peck", "toll": "mourning_cry",
	"climb": "gust", "deep_breath": "low_growl", "shelter": "shell_up", "thick_fog": "gust"}

var fighters := {}
var _fx: BattleEffects
var _sounds: BattleFoley
var _hush: Tween
var _jolt: Tween

@onready var _rook: Walker = $"../Rook"
@onready var _wick: Follower = $"../Wick"
@onready var _rig: CameraRig = $"../CameraRig"

var _owner: Node3D
var _owner_pos: Vector3
var _return_pos: Vector3
var _return_facing: Vector2
var _rook_does := ""
var _centre: Vector3
var _rook_moves: Tween
var _fill_pos: Vector3
var _fill_range: float
var _fill_energy: float


## `friends` and `foes` are {id: species} in order. `boss` is whoever is
## behind the fight, if they're here.
func enter(battle_id: String, friends: Dictionary, foes: Dictionary, boss: Node3D = null) -> void:
	var arena: Dictionary = HarbourLayout.ARENAS[battle_id]
	var centre: Vector3 = arena.centre
	_centre = centre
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
	_line_up(friends, centre, FRIENDS, -float(arena.spread))
	_line_up(foes, centre, FOES, float(arena.spread))
	var fill := _rook.get_node("Fill") as OmniLight3D
	_fill_pos = fill.position
	_fill_range = fill.omni_range
	_fill_energy = fill.light_energy
	fill.light_energy = FILL
	fill.omni_range = 8.0
	# The same soft fill reaches everyone while the camera is low.
	var back := float(arena.spread) + float(arena.rook_back)
	fill.position.x = back
	_walk_to(_rook, centre - Vector3(back, 0, 0.1))
	_owner = boss
	if _owner:
		_owner_pos = _owner.global_position
		if arena.has("owner"):
			_slide(_owner, centre + arena.owner)
	await _rig.frame_battle(centre + AIM)
	_rook.face_toward(centre)
	pose_rook("fight")
	for f: BattleFighter in fighters.values():
		f.set_physics_process(true)
	pose_reached.emit("ready")


func _line_up(group: Dictionary, centre: Vector3, spots: Array, alone: float) -> void:
	for i in group.size():
		var id: String = group.keys()[i]
		var at: Vector3 = centre + (spots[i] if group.size() > 1 else Vector3.RIGHT * alone)
		var f := _spawn(id, group[id], alone > 0.0, at)
		f.global_position = at + Vector3.RIGHT * 0.65 if alone > 0.0 else _wick.global_position - Vector3.RIGHT * 0.5 * i
		_slide(f, at)


func exit() -> void:
	for t: Tween in [_hush, _jolt, _rook_moves]:
		if t:
			t.kill()
	_rig._cam.v_offset = 0.0
	for child in get_children():
		child.free()
	fighters.clear()
	if _owner:
		_owner.global_position = _owner_pos
		_owner.reset_physics_interpolation()
		_owner = null
	var fill := _rook.get_node("Fill") as OmniLight3D
	fill.position = _fill_pos
	fill.omni_range = _fill_range
	fill.light_energy = _fill_energy
	_rook_does = ""
	_rook.set_pose("")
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


func _spawn(id: String, species: String, foe: bool, at: Vector3) -> BattleFighter:
	var fighter := BattleFighter.new()
	fighter.setup(id, species, foe, to_local(at), _wick)
	add_child(fighter)
	fighter.set_physics_process(false)
	fighters[id] = fighter
	return fighter


## A friend from Ada's comes in past Rook, and goes back the same way.
func arrive(id: String, species: String) -> void:
	var mark := to_local(_centre + HELPER)
	var f := _spawn(id, species, false, to_global(mark))
	f.position = mark - Vector3.RIGHT * 2.6
	f.reset_physics_interpolation()
	f.ink.set_shader_parameter("dissolve", 1.0)
	f.set_pose("attack" if species == "haarmoth" else "windup")
	var t := f.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(f, "position", mark, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(f.ink, "shader_parameter/dissolve", 0.0, 0.2)
	t.tween_callback(f.set_pose.bind("idle"))
	await t.finished
	_scuff(f, f.forward, 4)


func depart(id: String) -> void:
	var f: BattleFighter = fighters.get(id)
	if not f:
		return
	f.flip_h = true
	var t := f.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(f, "position", f.home - Vector3.RIGHT * 2.6, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(f.ink, "shader_parameter/dissolve", 1.0, 0.2).set_delay(0.22)
	await t.finished
	fighters.erase(id)
	f.free()


## Exchange doubles in the same pool of light without rebuilding the stage.
func send_in(from: String, id: String, species: String) -> void:
	var outgoing: BattleFighter = fighters[from]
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
	fighters.erase(from)
	outgoing.free()
	var arriving := _spawn(id, species, false, to_global(mark))
	arriving.position = edge
	arriving.reset_physics_interpolation()
	arriving.ink.set_shader_parameter("dissolve", 1.0)
	var step := arriving.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	step.tween_property(arriving, "position", mark, 0.32).set_trans(Tween.TRANS_SINE)
	step.parallel().tween_property(arriving.ink, "shader_parameter/dissolve", 0.0, 0.24)
	await step.finished
	_scuff(arriving, arriving.forward, 3)
	arriving.set_physics_process(true)
	pose_reached.emit("sent_" + species)


func set_condition(id: String, hp: int, maximum: int, status: String) -> void:
	if fighters.has(id):
		fighters[id].set_condition(hp, maximum, status)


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


## `who` uses a move on `target`, or on itself. With `hit`, it returns at the
## moment of contact, so the hurt plays over the recovery.
func use(who: String, move: String, target := "", hit := false) -> void:
	var s: BattleFighter = fighters.get(who)
	if not s or not s.visible:
		return
	if GameData.move(move).get("then", "") != "":
		await _wind_up(s, move)
	else:
		await _attack(s, fighters.get(target, s), move, hit)


func _attack(s: BattleFighter, target: BattleFighter, move: String, hit: bool) -> void:
	var look: String = LOOKS.get(move, move)
	var strike := look in STRIKES
	var brace := look in BRACES
	var travel := 0.19 if strike else FLIGHT
	var reach := 0.0 if brace else 0.095
	var height := s.height()
	# Aim along the line to them, so a strike lands on the right row.
	var line := target.home - s.home
	if absf(line.x) > 0.01:
		s.forward = Vector3(line.x, 0, line.z) / absf(line.x)
	if strike:
		reach = absf(line.x) - (1.1 if look != "peck" else 1.0)
	if not brace and look not in ["low_growl", "mourning_cry"]:
		_rig.track_strike(s.forward.x, WINDUP + travel, 1.0 if strike else 0.58)
	_sounds.play_cue(look)
	if not strike:
		_quiet(FLIGHT)
		_fx.gather(s, look, WINDUP)
	s.set_pose("windup")
	pose_reached.emit(s.tag("windup"))
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(s, "position", s.home - s.forward * (0.13 if strike else 0.045), WINDUP).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.set_pose.bind("attack" if strike else ("guard" if brace else "cast")))
	if not strike:
		t.tween_callback(_fx.launch.bind(s, target, look, FLIGHT))
		t.tween_property(s, "position", s.home + s.forward * reach, FLIGHT * 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_callback(pose_reached.emit.bind(move + "_cast"))
		t.tween_interval(FLIGHT * 0.5)
	else:
		t.tween_callback(_scuff.bind(s, -s.forward, 5, 0.6))
		t.tween_property(s, "position", s.home + s.forward * reach, travel).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var hop := 0.0
		if look not in ["pinch", "kiln_heave"]:
			hop = 0.42 if look in ["peck", "springheel"] else (0.12 if look == "slate_charge" else 0.15)
		t.parallel().tween_method(func(u: float): s.lift(hop * 4.0 * u * (1.0 - u) + height * (1.0 - u)), 0.0, 1.0, travel)
		t.tween_callback(_scuff.bind(s, s.forward, 4))
	t.tween_callback(pose_reached.emit.bind(s.tag("attack")))
	t.tween_interval(0.035 if strike else 0.017)
	await t.finished
	s.forward = Vector3.LEFT if s.flip_h else Vector3.RIGHT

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


## Half of a two-round move. A climb stays up there until it comes down.
func _wind_up(s: BattleFighter, move: String) -> void:
	var look: String = LOOKS.get(move, move)
	_sounds.play_cue(look)
	_fx.gather(s, look, FLIGHT)
	s.set_pose("windup")
	pose_reached.emit(s.tag("windup"))
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if move == "climb":
		t.tween_method(s.lift, 0.0, CLIMB, 0.45).set_trans(Tween.TRANS_SINE)
	else:
		t.tween_interval(0.45)
	await t.finished
	s.set_pose("idle")


## Back to the ground, if it was up. It's lost the move it was working up to.
func come_down(who: String) -> void:
	if fighters.has(who) and fighters[who].height() > 0.0:
		var s: BattleFighter = fighters[who]
		var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		t.tween_method(s.lift, s.height(), 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## `lost` is the share of their strength it takes, `mult` how right it was to
## hit them with. `source` is a move, or "burn".
func hurt(who: String, source: String, lost := 0.17, mult := 1.0) -> void:
	var s: BattleFighter = fighters.get(who)
	if not s or not s.visible:
		return
	var burn := source == "burn"
	var force := clampf(0.2 + lost * 1.5, 0.0, 1.0)
	if mult >= 2.0:
		force = maxf(force, 0.85)
	elif mult <= 0.5:
		force = minf(force, 0.2)
	s.set_pose("hurt")
	_fx.impact(s, LOOKS.get(source, source), force)
	if not burn:
		_sounds.play_cue("impact")
		_knock(force)
	s.ink.set_shader_parameter("hit_flash", 0.12 if burn else 0.19)
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var rest := s.position if s.covering else s.home
	var recoil := Vector3.ZERO if burn else -s.forward * lerpf(0.12, 0.31, force)
	# The harder it lands, the longer both of them hang on the contact.
	t.tween_interval(lerpf(0.034, 0.075, force))
	t.tween_callback(pose_reached.emit.bind(s.tag("hurt")))
	if not burn:
		t.tween_callback(_scuff.bind(s, -s.forward, roundi(lerpf(2, 8, force)), 0.55))
	t.tween_property(s, "position", rest + recoil, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s.ink, "shader_parameter/hit_flash", 0.0, 0.115)
	t.tween_property(s, "position", rest, 0.145).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.set_pose.bind("idle"))
	await t.finished


func faint(who: String) -> void:
	var s: BattleFighter = fighters.get(who)
	if not s or not s.visible:
		return
	_sounds.play_cue("faint")
	come_down(who)
	s.ink.set_shader_parameter("dissolve", 0.0)
	s.set_pose("hurt")
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(0.115)
	t.tween_callback(s.set_pose.bind("faint"))
	t.tween_callback(pose_reached.emit.bind(s.tag("faint")))
	t.tween_callback(_scuff.bind(s, s.forward, 5, 0.6))
	t.tween_callback(_scuff.bind(s, -s.forward, 5, 0.6))
	t.tween_interval(0.34)
	t.tween_property(s.ink, "shader_parameter/dissolve", 1.0, 0.36)
	t.tween_callback(s.hide)
	await t.finished


## Back on its feet.
func rise(who: String) -> void:
	if not fighters.has(who):
		return
	var s: BattleFighter = fighters[who]
	s.ink.set_shader_parameter("dissolve", 0.0)
	s.position = s.home
	s.covering = false
	s.show()
	s.set_pose("idle")


## Guard gone: a hard flash and a stagger.
func crack(who: String) -> void:
	var s: BattleFighter = fighters[who]
	come_down(who)
	_knock(1.0)
	_sounds.play_cue("pinch")
	s.set_pose("hurt")
	pose_reached.emit("broken")
	_fx._shed(["shards", "@dust"], s.position + Vector3(0, 0.7, 0.12), -s.forward, 10, BattleEffects.SEA, 1.1)
	s.ink.set_shader_parameter("hit_flash", 0.3)
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(s.ink, "shader_parameter/hit_flash", 0.0, 0.3)
	await t.finished
	s.set_pose("idle")


## Rook's hand in it. `pose` is Rook's, `who` is whoever it's for.
## Rook's own two-frame actions. "fight" is how they stand in between. Anything
## else is a single story pose.
func pose_rook(action: String) -> void:
	if action == _rook_does:
		return
	_rook_does = action
	if _rook_moves:
		_rook_moves.kill()
	if not _rook._has_frame("pose_%s_0" % action):
		_rook.set_pose(action)
		return
	_rook.set_pose(action + "_0")
	if not _rook._has_frame("pose_%s_1" % action):
		return
	var beat: float = {"fight": 0.95, "study": 0.42, "win": 0.6}.get(action, 0.2)
	_rook_moves = create_tween()
	_rook_moves.tween_interval(beat)
	_rook_moves.tween_callback(_rook.set_pose.bind(action + "_1"))
	# Breathing and writing go round. The rest hold where they land.
	if action in ["fight", "study"]:
		_rook_moves.tween_interval(beat)
		_rook_moves.tween_callback(_rook.set_pose.bind(action + "_0"))
		_rook_moves.set_loops()


func encourage(pose: String, who: String, tint: Color, sparks := false) -> void:
	pose_rook(pose)
	if not fighters.has(who):
		return
	var foot: Vector3 = fighters[who].position + BattleEffects.FRONT + Vector3.UP * 0.05
	_fx._fly("ward", foot, foot + Vector3.UP * 0.5, 0.5, 0.0, 0.0, tint, false, 1.2)
	for i in 8:
		var p := foot + Vector3.RIGHT * ((i - 3.5) * 0.18)
		_fx._fly("@ember_a" if sparks else "@dust", p, p + Vector3.UP * (0.8 + 0.1 * (i % 3)), 0.6, 0, 0.03 * (i % 4), tint)
	_fx._glow(foot, foot + Vector3.UP * 0.5, tint, 1.2, 0.4)
	_sounds.play_cue("hold_fast")


## Steps across to stand in front. settle() sends it back.
func cover(who: String, other: String) -> void:
	var s: BattleFighter = fighters[who]
	s.covering = true
	s.set_pose("guard")
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(s, "position", fighters[other].home + Vector3(0.45, 0, 0.12), 0.2).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.1)
	await t.finished


func settle() -> void:
	pose_rook("fight")
	for s: BattleFighter in fighters.values():
		if s.covering:
			s.covering = false
			var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			t.tween_property(s, "position", s.home, 0.2).set_trans(Tween.TRANS_SINE)
			t.tween_callback(s.set_pose.bind("idle"))
			await t.finished


## Just over a fighter's head, or their "owner"'s, on the 640 by 360 screen.
## `at_home` ignores any lunging about.
func over(who: String, at_home := false) -> Vector2:
	var at := global_position
	if fighters.has(who):
		var s: BattleFighter = fighters[who]
		at = to_global(s.home if at_home else s.position) + Vector3.UP * (s.tall + s.height())
	elif who == "rook":
		at = _rook.global_position + Vector3.UP * 1.95
	elif _owner:
		at = _owner.global_position + Vector3.UP * 1.95
	var cam := _rig._cam
	return cam.unproject_position(at) * Vector2(640, 360) / Vector2(cam.get_viewport().get_visible_rect().size)


func has_owner() -> bool:
	return _owner != null
