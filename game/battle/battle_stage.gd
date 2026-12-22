class_name BattleStage
extends Node3D
## The fight as you see it on the real quay: Rook behind, up to two creatures a
## side, whoever is behind the fight at the far end. The dialogue owns the
## input lock. Presentation only: BattleRules has already settled what happens.
## Fighters go by the rules' ids, "p0" and "e0".

signal pose_reached(pose: String)

## Between one creature's call and the next as a fight opens.
const GREET_GAP := 0.55
const WINDUP := 0.16
const FLIGHT := 0.4
const LUNGE := 0.22
const STRIKES := ["snatch", "lunge", "pinch", "peck", "kiln_heave", "bramble_rush", "slate_charge", "springheel", "thornbound", "dive", "swoop", "pry", "rime_shove", "breaker_wall"]
const BRACES := ["hold_fast", "shell_up", "smouldercoat", "shelter"]
const FILL := 4.4
## Where two on a side stand, from the centre of the arena. The first friend
## and the second enemy are in front. One alone stands at the arena's spread.
const FRIENDS := [Vector3(-1.68, 0, 0.62), Vector3(-3.08, 0, -0.5)]
const FOES := [Vector3(3.5, 0, -0.5), Vector3(1.6, 0, 0.62)]
## Where somebody Rook whistled for makes their move.
const HELPER := Vector3(-1.1, 0, 1.25)
## Aim low, so the fight stands clear of the words.
const AIM := Vector3(0, -0.42, 0)
const CLIMB := 0.75
## Down from above: how high it goes first. The rest strike along the ground.
const DROPS := {"dive": CLIMB + BoldMoves.RISE, "swoop": 0.62}
const PACE := {"breaker_wall": [0.32, 0.31], "slate_charge": [0.28, 0.29], "undertow": [0.28, 0.52], "kiln_heave": [0.3, 0.27], "swoop": [0.28, 0.19], "kindle": [0.26, 0.26], "tailwind": [0.2, 0.5]}
## How much of the way over to them the camera goes, the furthest it may, and
## how many degrees the lens closes in.
const LEAN := 0.22
const LEAN_MOST := 0.5
const LEAN_CLOSE := 2.6
const STEP := 0.3
## Metres a second for whoever is behind the fight, a brisk walk.
const OWNER_PACE := 4.4

var fighters := {}
var see_through := SeeThrough.new()
var _fx: BattleEffects
var _sounds: BattleFoley
var _hush: Tween
var _jolt: Tween

@onready var _rook: Walker = $"../Rook"
@onready var _wick: Follower = $"../Wick"
@onready var _rig: CameraRig = $"../CameraRig"

var _owner: Node3D
var _owner_pos: Vector3
var _owner_walk: Tween
var _return_pos: Vector3
var _return_facing: Vector2
var _rook_does := ""
var _attending := ""
var _steps := {}
var _rook_home: Vector3
var _centre: Vector3
var _arena := ""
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
	_arena = battle_id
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
	_rook_home = centre - Vector3(back, 0, 0.1)
	_walk_to(_rook, _rook_home)
	_owner = boss
	if _owner:
		_owner_pos = _owner.global_position
		if arena.has("owner"):
			_step_back(_owner, centre + arena.owner)
	await _rig.frame_battle(centre + AIM)
	_clear_the_view()
	_rook.face_toward(centre)
	pose_rook("fight")
	for f: BattleFighter in fighters.values():
		f.set_physics_process(true)
	pose_reached.emit("ready")


## Nothing in front of anybody. Whoever comes in later may be taller, so this
## runs again for them.
func _clear_the_view() -> void:
	var cast: Array = [_rook._sprite]
	var at: Array = [_rook_home]
	if _owner is Walker:
		cast.append(_owner._sprite)
		at.append(_centre + HarbourLayout.ARENAS[_arena].owner if HarbourLayout.ARENAS[_arena].has("owner") else _owner.global_position)
	for f: BattleFighter in fighters.values():
		cast.append(f)
		at.append(to_global(f.home))
	see_through.clear(get_parent(), _rig._cam, cast, at)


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
	_attending = ""
	for t: Tween in _steps.values():
		t.kill()
	_steps = {}
	for child in get_children():
		child.free()
	fighters.clear()
	if _owner_walk:
		# A short fight can end before they get there.
		_owner_walk.custom_step(60.0)
		_owner_walk.kill()
		_owner_walk = null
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
	see_through.restore()
	await _rig.release(_return_pos)
	see_through.finish()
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


## Whoever is behind the fight walks to their place. A long way takes longer
## than the camera, so they come in behind the creatures at a real pace.
func _step_back(who: Node3D, goal: Vector3) -> void:
	var far := who.global_position.distance_to(goal)
	if far < 0.6 or not (who is Walker and who._has_frame("walk_right_0")):
		_slide(who, goal)
		return
	who.reset_physics_interpolation()
	_owner_walk = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	who.stroll(_owner_walk, who.get_parent().to_local(goal), clampf(far / OWNER_PACE, CameraRig.SWING_TIME * 0.85, 1.5))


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
	_clear_the_view()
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
	call_out(id)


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
	call_out(id)
	arriving.set_physics_process(true)
	_clear_the_view()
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
func _quiet(time: float, left := 0.68, windup := WINDUP) -> void:
	if _hush:
		_hush.kill()
	var fill := _rook.get_node("Fill") as OmniLight3D
	_hush = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE)
	_hush.tween_property(fill, "light_energy", FILL * left, windup)
	_hush.tween_interval(time)
	_hush.tween_property(fill, "light_energy", FILL, 0.4)


## The first kick follows the side of the hit. Small blows leave the camera still.
func _knock(force: float, direction := 1.0) -> void:
	if force < 0.7:
		return
	if _jolt:
		_jolt.kill()
	var cam := _rig._cam
	_jolt = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_jolt.tween_method(func(u: float):
		cam.v_offset = direction * WorldScale.px(2.4 * force) * cos(u * TAU * 1.5) * (1.0 - u)
	, 0.0, 1.0, 0.2)


## `who` uses a move on `target`, or on itself. With `hit`, it returns at the
## moment of contact, so the hurt plays over the recovery.
func use(who: String, move: String, target := "", hit := false) -> void:
	var s: BattleFighter = fighters.get(who)
	if not s or not s.visible:
		return
	# It goes from wherever it had stepped to.
	if _steps.has(who):
		_steps[who].kill()
	if GameData.move(move).get("then", "") != "":
		await _wind_up(s, move)
	elif GameData.move(move).get("covers", false):
		await _get_in_front(who, move)
	else:
		await _attack(s, fighters.get(target, s), move, hit)


## Everyone a move reaches: the other side, or with `ours` its own.
func _side(s: BattleFighter, ours := false) -> Array:
	var them := fighters.values().filter(func(f): return f.visible and (f.flip_h == s.flip_h) == ours)
	them.sort_custom(func(a, b): return absf(a.home.x - s.home.x) < absf(b.home.x - s.home.x))
	return them


func _attack(s: BattleFighter, target: BattleFighter, move: String, hit: bool) -> void:
	var strike := move in STRIKES
	var brace := move in BRACES
	var pace: Array = BoldMoves.PACE.get(move, PACE.get(move, [WINDUP, LUNGE if strike else FLIGHT]))
	var windup: float = pace[0]
	var travel: float = pace[1]
	var reach := 0.0 if brace else 0.095
	var height := s.height()
	var about := GameData.move(move)
	var crowd := [target]
	var ours := about.has("team") or move == "tailwind"
	if about.get("all", false) or ours:
		crowd = _side(s, ours)
	# Aim along the line to them, so a strike lands on the right row.
	var line := target.home - s.home
	if absf(line.x) > 0.01:
		s.forward = Vector3(line.x, 0, line.z) / absf(line.x)
	if strike:
		reach = absf(line.x) - (1.1 if move not in ["peck", "dive", "swoop"] else 1.0)
	var signature: bool = move in _fx.staging.SIGNATURE
	if Game.options.turn_zoom and not brace and move not in ["low_growl", "mourning_cry", "thick_fog", "tailwind", "drowse"]:
		_rig.track_strike(s.forward.x, windup + travel, 1.55 if signature else (1.0 if strike else 0.58))
	_sounds.play_cue(move)
	if move in BoldMoves.DARK or move == "low_growl":
		_fx.eclipse(windup, travel, 1.0 if move == "black_flame" else 0.58)
	_fx.staging.prepare(s, target, move, windup)
	if not strike:
		_quiet(travel, 0.32 if move in BoldMoves.DARK else (0.48 if move == "low_growl" else 0.68), windup)
		_fx.gather(s, move, windup)
	s.set_pose("windup")
	pose_reached.emit(s.tag("windup"))
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(s, "position", s.home - s.forward * (0.13 if strike else 0.045), windup).set_trans(Tween.TRANS_SINE)
	if DROPS.has(move):
		# A beat upwards, then everything at once.
		var top := maxf(height + BoldMoves.RISE, DROPS[move])
		t.parallel().tween_method(s.lift, height, top, windup).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(_fx.bold.plunge.bind(s, top, reach, travel))
		height = top
	t.tween_callback(s.set_pose.bind("attack" if strike else ("guard" if brace else "cast")))
	if not strike:
		t.tween_callback(_fx.launch.bind(s, target, move, travel, crowd))
		t.tween_property(s, "position", s.home + s.forward * reach, travel * 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_callback(pose_reached.emit.bind(move + "_cast"))
		t.tween_interval(travel * 0.5)
	else:
		t.tween_callback(_fx.staging.dash.bind(s, move, reach, travel))
		if not DROPS.has(move):
			t.tween_callback(_scuff.bind(s, -s.forward, 5, 0.6))
		# Tall chargers can disappear behind the front row when targeting
		# the back. Approach just to the camera side of the blocking ally.
		var contact := s.home + s.forward * reach
		if s.species in ["breakwater", "cairnram", "rivetusk", "kilnback"]:
			for other: BattleFighter in _side(s):
				if other != target and absf(other.home.x - contact.x) < 1.18:
					contact.z = other.home.z + 0.32
		t.tween_property(s, "position", contact, travel).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var hop := 0.0
		if move not in ["pinch", "kiln_heave", "pry", "rime_shove"] and not DROPS.has(move):
			hop = 0.42 if move in ["peck", "springheel"] else (0.12 if move in ["slate_charge", "breaker_wall"] else 0.15)
			if move == "lunge" and s.species == "wick":
				hop = 0.29
			if move == "snatch":
				hop = 0.57
		t.parallel().tween_method(func(u: float): s.lift(hop * 4.0 * u * (1.0 - u) + height * (1.0 - u * u)), 0.0, 1.0, travel)
		t.tween_callback(_scuff.bind(s, s.forward, 4))
	t.tween_callback(pose_reached.emit.bind(s.tag("attack")))
	t.tween_interval(0.035 if strike else 0.017)
	await t.finished
	s.forward = Vector3.LEFT if s.flip_h else Vector3.RIGHT

	# Direct damage plays next. Hold at contact for a few ticks, recover
	# during recoil, and plant the feet before another turn can begin.
	var recovery := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	recovery.tween_interval(0.08 if signature or not hit else 0.05)
	if strike:
		recovery.tween_callback(s.set_pose.bind("windup"))
	recovery.tween_property(s, "position", s.home, 0.185).set_trans(Tween.TRANS_SINE)
	recovery.tween_callback(s.set_pose.bind("idle"))
	if not hit:
		await recovery.finished


## Across to whoever is beside them, braced, and back.
func _get_in_front(who: String, move: String) -> void:
	var s: BattleFighter = fighters[who]
	_sounds.play_cue(move)
	for other: String in fighters:
		if other != who and fighters[other] in _side(s, true):
			await cover(who, other)
			break
	_fx.launch(s, s, move, FLIGHT)
	pose_reached.emit(move + "_cast")
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(0.42)
	await t.finished
	await settle()


## Half of a two-round move. A climb stays up there until it comes down.
func _wind_up(s: BattleFighter, move: String) -> void:
	var time: float = BoldMoves.WIND_UP[move]
	if move != "stamp_twice":
		_sounds.play_cue(move)
	_fx.staging.prepare(s, s, move, time)
	_fx.gather(s, move, time)
	s.set_pose("windup")
	pose_reached.emit(s.tag("windup"))
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if move == "stamp_twice":
		for i in 2:
			t.tween_interval(time * 0.23)
			t.tween_callback(s.set_pose.bind("guard"))
			t.tween_callback(_sounds.play_cue.bind(move))
			t.tween_callback(_fx.scuff.bind(s.position + s.forward * 0.4, s.forward, 5, false, 0.55))
			t.tween_interval(time * 0.27)
			t.tween_callback(s.set_pose.bind("windup"))
	elif move == "climb":
		t.tween_method(s.lift, 0.0, CLIMB, time).set_trans(Tween.TRANS_SINE)
	else:
		_quiet(time, 0.5)
		t.tween_interval(time)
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
	if mult > 1.0:
		force = maxf(force, 0.85)
	elif mult < 1.0:
		force = minf(force, 0.2)
	# Keep resisted hits light even on signature moves.
	if source in _fx.staging.SIGNATURE and mult >= 1.0:
		force = maxf(force, 0.85)
	s.set_pose("hurt")
	_fx.impact(s, source, force)
	if not burn:
		_fx.verdict(s, mult)
		_sounds.accent(source)
		_sounds.play_cue("impact_strong" if mult > 1.0 else ("impact_weak" if mult < 1.0 else "impact"))
		_knock(force, -s.forward.x)
		Controls.rumble("strong" if mult > 1.0 else ("heavy" if force >= 0.7 else "tap"))
	s.ink.set_shader_parameter("hit_flash", 0.12 if burn else (0.42 if mult > 1.0 else (0.04 if mult < 1.0 else 0.19)))
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var rest := s.position if s.covering else s.home
	var recoil := Vector3.ZERO if burn else -s.forward * lerpf(0.12, 0.43, force)
	# The harder it lands, the longer both of them hang on the contact.
	t.tween_interval(lerpf(0.04, 0.08, force))
	t.tween_callback(pose_reached.emit.bind(s.tag("hurt")))
	if not burn:
		t.tween_callback(_scuff.bind(s, -s.forward, roundi(lerpf(2, 8, force)), 0.55))
	t.tween_property(s, "position", rest + recoil, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s.ink, "shader_parameter/hit_flash", 0.0, 0.115)
	t.tween_property(s, "position", rest, 0.145).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.set_pose.bind("idle"))
	await t.finished


## A creature's own voice, if it is still standing there.
func call_out(who: String, gain := 0.0, pitch := 1.0) -> void:
	var s: BattleFighter = fighters.get(who)
	if s and s.visible:
		_sounds.play_cue("call_" + s.species, gain, pitch)


## The other side calls as the fight opens and Rook's first friend answers.
func greet(foes: Array, friend: String) -> void:
	var t := create_tween()
	for who: String in foes:
		t.tween_callback(call_out.bind(who))
		t.tween_interval(GREET_GAP)
	t.tween_interval(0.15)
	t.tween_callback(call_out.bind(friend))


func faint(who: String) -> void:
	var s: BattleFighter = fighters.get(who)
	if not s or not s.visible:
		return
	call_out(who, -5.0, 0.84)
	_sounds.play_cue("faint")
	Controls.rumble("heavy")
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
	call_out(who, -3.0)
	s.set_pose("idle")


## Guard gone: a hard flash and a stagger.
func crack(who: String) -> void:
	var s: BattleFighter = fighters[who]
	come_down(who)
	_knock(1.0, -s.forward.x)
	_fx.staging.ring(s.position, BattleEffects.SEA, 0, 1.38)
	Controls.rumble("heavy")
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
	# The world kneels and taps twice itself, in time with the two_taps sound.
	if action == "tap":
		return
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


## Wick's flame jumps when she comes back to Rook's side.
func flare(who: String) -> void:
	if fighters.has(who):
		fighters[who].flare()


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


## Whoever is deciding, a creature or "rook", takes a step forward and the
## camera leans in on them, unless the player has turned that off. With ""
## they step back and it shows everybody. The enemies' plans have to
## stay on screen, so it never goes far.
func attend(who: String) -> void:
	if who == _attending:
		return
	_step(_attending, 0.0)
	_attending = who
	var body: Node3D = _rook if who == "rook" else fighters.get(who)
	if not body:
		_rig.lean(0.0, 0.0)
		return
	_step(who, STEP)
	if not Game.options.turn_zoom:
		return
	_rig.lean(clampf((body.global_position.x - _centre.x) * LEAN, -LEAN_MOST, LEAN_MOST), LEAN_CLOSE)


func _step(who: String, out: float) -> void:
	if _steps.has(who):
		_steps[who].kill()
	var body: Node3D = _rook if who == "rook" else fighters.get(who)
	if not body:
		return
	var place: Vector3 = _rook_home if who == "rook" else to_global(fighters[who].home)
	var t := body.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(body, "global_position", place + Vector3.RIGHT * out, 0.18).set_trans(Tween.TRANS_SINE)
	_steps[who] = t


## Steps across to stand in front. settle() sends it back.
func cover(who: String, other: String) -> void:
	var s: BattleFighter = fighters[who]
	s.covering = true
	s.set_pose("guard")
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var dx := -0.45 if who.begins_with("e") else 0.45
	t.tween_property(s, "position", fighters[other].home + Vector3(dx, 0, 0.12), 0.2).set_trans(Tween.TRANS_SINE)
	if s.species == "wick":
		t.parallel().tween_method(func(u: float): s.lift(1.12 * u * (1.0 - u)), 0.0, 1.0, 0.2)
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


## Where Rook's or the owner's face is on the 640 by 360 screen, hat and all.
func face_of(who: String) -> Rect2:
	var body: Node3D = _rook if who == "rook" else _owner
	if not body:
		return Rect2()
	var cam := _rig._cam
	var grid := Vector2(640, 360) / Vector2(cam.get_viewport().get_visible_rect().size)
	var top := cam.unproject_position(body.global_position + Vector3(0, 1.82, 0)) * grid
	var chin := cam.unproject_position(body.global_position + Vector3(0, 1.22, 0)) * grid
	var wide := (chin.y - top.y) * 0.62
	return Rect2(top.x - wide, top.y, wide * 2.0, chin.y - top.y)


func has_owner() -> bool:
	return _owner != null
