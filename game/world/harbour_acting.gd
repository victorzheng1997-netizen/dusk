class_name HarbourActing
extends Node
## Choreography for the harbour's @pose beats. Each actor can interrupt
## their own gesture. The text runner never waits for the animation.

const ChapterThree := preload("res://world/chapter_three.gd")
const DOWN := ["ready", "bend", "lower", "crouch", "kneel"]
const UP := ["crouch", "lower", "bend", "ready", ""]
const BEAT := 0.095
const POST_GHOST := 0.3
## How much of a lamp's light shaft stays in that close-up.
const SHAFT_GHOST := 0.15
const PIKE_STEP := 0.18
const PIKE_PRESS_STEP := 0.08
const PIKE_MAX_BACK := 0.28
const PIKE_LEAVE_DIR := Vector2(-0.35, -0.94)

@onready var _rook: Walker = $"../Rook"
@onready var _wick: Follower = $"../Wick"
@onready var _rig: CameraRig = $"../CameraRig"
@onready var _sound: HarbourSound = $"../HarbourSound"

var _tracks := {}
var _original := {}
var _framed := false
var _paired := false
## Lamp posts faded out of a close-up (see _ghost_posts).
var _ghosts: Array[Node3D] = []
var _fades: Array[Tween] = []
## People and props taken out of a close-up they would stand in front of.
var _aside: Array[Node3D] = []
var _low := false
## Rook is leaning over Ada's desk. Wick sniffs the drawer, not Rook's hand.
var _leaning := false
var _approach: Tween
var _rise: Tween
var _pike: Npc
var _pike_home := Vector3.INF
var _gate_home_x := 0.0
var _pike_back := 0.0
var _pike_step_target := Vector3.INF
var _pike_departed := false
var _pike_move: Tween
var _latch_tween: Tween
var _latch_home_y := NAN
var _latch_dropped := false
var _props: Node3D
var _cards: Sprite3D
var _chain_drop: Tween


func begin(label: String) -> void:
	_stop_rise()
	if label == "eulogy":
		_close_up(Vector3(0, 0.18, -1.43), 22.0, 19.0)
	elif label in ["fire_street", "fire_bakery", "fire_lane", "fire_steps", "fire_evening", "trust_offer", "trust_goodnight"]:
		_pair(false, true, 17.0, 26.0)
	elif label == "trust_vale_visit":
		var vale: Walker = get_parent().find_npc("trust_vale")
		if vale:
			_frame_beside(vale, Vector3(0.08,0,-0.68), 25)
	elif label in ["trust_close", "trust_cards_kennels", "knew_phone"]:
		var kit: Walker = get_parent().find_npc("paper_kit")
		if kit:
			_frame_beside(kit, Vector3(6.32,0,-1.24), 26, 6.12)
			_close_up(Vector3(6.12, 0.39, -1.72), 25, 12.5)
	elif label == "trust_nell_steps":
		var lane: Walker = get_parent().find_npc("trust_lane_steps")
		if lane:
			_frame_beside(lane, lane.position + Vector3(1.25,0,0.3))
	elif label == "fire_mouse":
		ChapterTwo.Visitor.frame(get_parent())
	elif label == "fire_corridor":
		_framed = true
		_rig.cut_story(Vector3(2.52, 0.42, -1.08), 19, 11.5)
	elif label in ["fire_hearing", "fire_after_tape"]:
		_face(_rook, "down")
		_close_up(Vector3(-0.85, 0.41, -0.48), 25, 15.5)
	elif label == "fire_notebook":
		_close_up(Vector3(-0.3, 0.25, -1.02), 44, 15)
	elif label == "fire_morning":
		if Game.state.has_flag("missing_offered_wick_stay"):
			_pair(false, true, 14.0, 23.0)
		else:
			# The open case needs floor space away from the boots by the door.
			_rook.position = Vector3(0.32, 0, 0.36)
			_wick.position = Vector3(-1.43, 0, 0.36)
			_rook.reset_physics_interpolation()
			_wick.reset_physics_interpolation()
			_pair(false, true, 14.0, 23.0, 112)
	elif label == "paper_dial_vet":
		_step_clear(Vector3(2.18,0,2.96))
		_face(_rook,"right")
		_close_up(Vector3(2.42,0.35,3.0),24,14)
	elif label == "missing_kitchen":
		_pair(false, true, 16.0, 24.0)
	elif label == "spar_tug":
		var tug: Walker = get_parent().find_npc("spar_tug")
		if tug:
			_frame_beside(tug, Vector3(12.25, 0, 1.15))
	elif label == "garden_clover":
		var clover: Walker = get_parent().find_npc("garden_clover")
		if clover:
			# Wick waits on the far side of the bed, clear of the cottage wall.
			_wick.story_mark = Vector3(2.75, 0, -6.05)
			# Always kneel here. Nearer the path, the gorse hides Clover at Rook's hand.
			_frame_beside(clover, Vector3(4.55, 0, -6.1), 26.0, INF, true)
			# The telephone would stand in front of Wick.
			_stand_aside(get_node_or_null("../Props/QuayPhone") as Sprite3D)
	elif label == "trust_ferry_office":
		var clerk: Walker = get_parent().find_npc("trust_ferry")
		if clerk:
			_frame_beside(clerk, clerk.position + Vector3(1.15, 0, 0.1), 24.0)
			_ghost_posts(minf(clerk.position.x, _rook.position.x), maxf(clerk.position.x, _rook.position.x), clerk.position.z)
	elif label == "keeper":
		var tobias: Walker = get_parent().find_npc("keeper")
		if tobias:
			_rook.velocity = Vector3.ZERO
			_close_up(tobias.position.lerp(_rook.position, 0.5) + Vector3.UP * 0.22, 23, 18)
			_ghost_posts(minf(tobias.position.x, _rook.position.x) - 0.5, maxf(tobias.position.x, _rook.position.x) + 0.5, minf(tobias.position.z, _rook.position.z))
	elif label == "spar_moss":
		var moss: Walker = get_parent().find_npc("spar_moss")
		if moss:
			_frame_beside(moss, Vector3(16.86, 0, 3.73))
	elif label == "missing_sewing":
		_beside_grace(Vector3(5.26, 0, -0.94))
		_close_up(Vector3(5.7, 0.08, -1.46), 37, 18)
	elif label == "missing_window":
		_beside_grace(Vector3(3.36, 0, -1.42), 2.5)
		_close_up(Vector3(2.07, 0.22, -1.65), 35, 18)
	elif label == "missing_search":
		_beside_grace(Vector3(27.24, 0, 1.68), 26.43)
		_close_up(Vector3(25.86, 0.2, 1.34), 28, 17)
	elif label == "missing_front":
		_wick.story_mark = Vector3(-3.04, 0, -0.52)
	elif label == "missing_outside":
		ChapterThree.wick_waits(get_parent())
		_close_up(Vector3(-1.38, 0.24, -0.45), 23, 17.5)
	elif label in ["missing_desk", "missing_vet"]:
		_close_up(Vector3(0, 0.15, -0.74), 29, 16.5)
	elif label in ["fire_look", "fire_fridge"]:
		_step_clear(Vector3(3.18, 0, -1.13))
		_face(_rook, "right")
		_close_up(Vector3(3.34, 0.67, -1.17), 22, 13)
	elif label == "fire_photo":
		_wick.story_mark = Vector3(-0.43, 0, 0.64)
		_step_clear(Vector3(2.15, 0, 1.05))
		_face(_rook, "left")
		_close_up(Vector3(0.49, 0.12, 0.21), 32, 17)
	elif label == "missing_doorway":
		_close_up(Vector3(0.15, 0.05, 0.64), 39, 20)
	elif label in ["missing_pups", "missing_office", "missing_cupboard", "missing_trust", "fire_kennels"]:
		var person: Walker = get_parent().find_npc("paper_mum" if label == "missing_pups" else "paper_kit")
		if person:
			if label == "fire_kennels":
				var at := _step_clear(Vector3(6.54, 0, -1.43))
				_face(_rook, "right" if at.x < person.position.x else "left")
				_face(person, "left" if at.x < person.position.x else "right")
				_close_up(Vector3(6.32, 0.23, -1.5), 27, 11.8)
			elif label == "missing_pups":
				_frame_witness(person)
			else:
				_frame_beside(person, Vector3(6.62, 0, -1.16), 34.0, 5.88)
	elif label in ["pike", "pike_after", "pike_loss", "pike_release", "ring", "ferris", "wild_tinclaw", "wild_haarmoth"]:
		var witness_id := "pike" if label in ["pike_after", "pike_loss", "pike_release"] else label
		var witness: Walker = get_parent().find_npc(witness_id)
		if witness:
			_rook.velocity = Vector3.ZERO
			if witness_id == "pike":
				_begin_pike(witness as Npc)
			_frame_witness(witness)
	elif label in ["ledger", "last_page"]:
		_rook.velocity = Vector3.ZERO
		var book := get_node("../World/Ledger") as Sprite3D
		var aim := _rook.position.lerp(book.position, 0.55)
		_close_up(aim + Vector3(0, 0.03, 0.86), 42, 16.75)
	elif label in ["tide_staff","yard_rest"]:
		_pair()
	elif label == "ada_grave":
		_pair(false, false)
		var marker := get_node("../World/Ada") as Sprite3D
		_close_up(_rook.position.lerp(marker.position, 0.28), 36, 16.5)
	elif label in ["mayor_yard", "grace_yard", "keeper_yard", "bryony", "lettie"]:
		var actor: Walker = get_parent().find_npc(label)
		_rook.velocity = Vector3.ZERO
		var pitch := 43 if absf(actor.position.x - _rook.position.x) < 0.65 else 22
		if label in ["bryony", "lettie"]:
			# Wick comes to the free side instead of wedging herself between
			# Rook and the witness while the key changes hands.
			if absf(actor.position.x - _rook.position.x) > 0.65:
				_wick._side = signf(_rook.position.x - actor.position.x)
				_wick._still_time = _wick.idle_delay
				if not _wick.footing(_wick.goal()).is_finite():
					# The stairs leave no room at Rook's right shoulder.
					# Wait by the table instead, still using her usual gait.
					var aisle := actor.position + Vector3(-0.66, 0, 1.16)
					if _wick.footing(aisle).is_finite():
						_wick.story_mark = aisle
			else:
				pitch = 51
		_close_up(_rook.position.lerp(actor.position, 0.5) + Vector3.UP * 0.2, pitch, 17.0)
	elif label.begins_with("wick_"):
		_pair()
	elif label in ["ada_note", "rook_photo", "ada_coat"]:
		_rook.velocity = Vector3.ZERO
		var spot: Node3D = get_node("../Triggers/" + label.to_pascal_case())
		if label == "rook_photo":
			# Look over the brim, even with Rook against the desk.
			var photo := get_node("../World/Photograph") as Sprite3D
			var gap := maxf(0.01, _rook.position.z - photo.position.z)
			var pitch := clampf(rad_to_deg(atan2(1.05, gap)), 36, 60)
			_close_up(_rook.position.lerp(photo.position, 0.66), pitch, 14.0)
		else:
			_close_up(_rook.global_position.lerp(spot.global_position, 0.56) + Vector3.UP * 0.08, 27, 17.0)
	elif label == "kit":
		var kit := get_node("../Npcs/Kit") as Walker
		_rook.velocity = Vector3.ZERO
		if _rook.position.x > kit.position.x:
			# The upturned boat is on this side. Wick waits in front of it.
			_wick.story_mark = Vector3(maxf(_rook.position.x + 0.75, 12.2), 0, maxf(_rook.position.z + 0.6, -1.75))
		_close_up(_rook.global_position.lerp(kit.global_position, 0.5) + Vector3.UP * 0.22, 22, 16.5)
	elif label == "pier_end":
		_rook.velocity = Vector3.ZERO
		_close_up(_rook.global_position + Vector3(0,0.06,0.25), 48, 13)
	elif label == "ada_door":
		_rook.velocity = Vector3.ZERO
		var tobias: Walker = get_parent().find_npc("keeper")
		if tobias:
			_stand_aside(tobias._sprite)
			_stand_aside(tobias.get_node("Shadow") as Node3D)
		_close_up(_rook.global_position + Vector3.UP * 0.18, 24.0, 18.0)


func _close_up(centre: Vector3, pitch: float, lens: float) -> void:
	_framed = true
	_rig.frame_story(centre, pitch, lens)


## Frame the end of the step so the camera settles with Rook.
func _step_clear(mark: Vector3) -> Vector3:
	var at := _rook.footing(mark)
	if not at.is_finite() or at.distance_to(_rook.position) >= 2.5:
		return _rook.position
	_leaning = true
	_rook.step_to(_track(_rook), at)
	return at


func _frame_beside(person: Walker, mark: Vector3, pitch := 26.0, max_x := INF, always := false) -> void:
	var at := _rook.position
	if always or absf(at.x - person.position.x) < 0.84:
		at = _step_clear(mark)
	_face(person, "right" if person.position.x < at.x else "left")
	_face(_rook, "left" if person.position.x < at.x else "right")
	var aim := at.lerp(person.position, 0.46) + Vector3.UP * 0.14
	aim.x = minf(aim.x, max_x)
	_close_up(aim, pitch, 13.3 if is_finite(max_x) else 17.0)


## Somebody the scene wants elsewhere walks there, round anyone in the way, then
## turns and takes up their pose. A new pose or the end of the scene puts them
## straight on the mark.
func walk_to(actor: Walker, mark: Vector3, direction: String, pose := "") -> void:
	_face(actor, direction)
	actor.velocity = Vector3.ZERO
	if actor == _wick:
		_wick.input_override = Vector2.ZERO
	var speed := actor.run_speed if actor == _wick else actor.walk_speed
	var t := _track(actor)
	t.set_meta("walk", true)
	if actor.position.distance_to(mark) > 0.05:
		var way := Curve3D.new()
		way.add_point(actor.position)
		var round_them := _way_round(actor, mark)
		if round_them.is_finite():
			way.add_point(round_them)
		way.add_point(mark)
		var far := way.get_baked_length()
		t.tween_method(func(gone: float):
			var next := way.sample_baked(gone)
			var step := Vector2(next.x - actor.position.x, next.z - actor.position.z)
			actor.position = next
			if step.length() > 0.001:
				actor._face(step)
			actor._walk_time = gone / actor.walk_speed
			actor._animate(0.0, actor.walk_speed)
		, 0.0, far, maxf(0.3, far / speed)).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		actor.position = mark
		_face(actor, direction)
		actor.set_pose(pose))


## A point beside whoever stands on the straight line to `mark`, nearer the
## camera if there's floor there. INF when the way is clear.
func _way_round(actor: Walker, mark: Vector3) -> Vector3:
	const ROOM := 0.45
	const BERTH := 0.65
	for who: Npc in get_parent().npcs():
		if who == actor or not who.visible or _tracks.has(who):
			continue
		var near := Geometry3D.get_closest_point_to_segment(who.position, actor.position, mark)
		if Vector2(near.x - who.position.x, near.z - who.position.z).length() > ROOM:
			continue
		if near.distance_to(actor.position) < 0.1 or near.distance_to(mark) < 0.1:
			continue
		for z in [BERTH, -BERTH]:
			var at := actor.footing(who.position + Vector3(0, 0, z))
			if at.is_finite():
				return at
	return Vector3.INF


## Keep the brim clear of Grace, Sam at the window and the tide gauge.
func _beside_grace(mark: Vector3, obstruction_x := INF) -> void:
	var grace: Walker = get_parent().find_npc("missing_guide")
	if not grace:
		return
	var x := _rook.position.x
	if absf(x - grace.position.x) < 0.68 or absf(x - obstruction_x) < 0.7:
		x = _step_clear(mark).x
	_face(grace, "right" if grace.position.x < x else "left")
	_face(_rook, "left" if grace.position.x < x else "right")


func _frame_witness(witness: Walker) -> void:
	var pitch := 40 if absf(witness.position.x - _rook.position.x) < 0.6 else 21
	_close_up(_rook.position.lerp(witness.position, 0.46) + Vector3.UP * 0.14, pitch, 17.0)


func _face(actor: Walker, direction: String) -> void:
	# Keep the interaction vector intact for the save and the next press.
	if not _original.has(actor):
		_original[actor] = actor.facing
	if actor == _rook:
		_rook.pose_facing = direction
	else:
		actor.facing = direction
	actor.set_pose("")


func _pair(comfort := false, frame_pair := true, lens := 14.0, pitch := 19.0, gap_px := 58) -> void:
	if _paired:
		return
	_paired = true
	_rook.velocity = Vector3.ZERO
	_wick.velocity = Vector3.ZERO
	_wick.input_override = Vector2.ZERO
	var side := -1.0 if _wick.global_position.x <= _rook.global_position.x else 1.0
	var at := _rook.global_position
	# Put Wick just in front of the coat, so the muzzle and paws reliably
	# cover the knee. Use the other side next to a wall or the pier edge.
	# For the loss scene Wick turns away to put the flame by Rook's hand.
	var gap := WorldScale.px(72 if comfort else gap_px)
	var goal := _wick.global_position
	for sign_x in [side, -side]:
		var candidate := at + Vector3(sign_x * gap, 0.06, 0.05)
		var spot := _wick.footing(candidate)
		if spot.is_finite() and absf(spot.y - at.y) < 0.11:
			goal = spot
			side = sign_x
			break
	_face(_rook, "left" if side < 0 else "right")
	_face(_wick, "right" if side < 0 else "left")
	if comfort:
		_wick.facing = _rook.pose_facing
		_hold(_wick, "lower")
	_wick._side = side
	_approach = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var far := _wick.global_position.distance_to(goal)
	if far < 0.35:
		_approach.tween_property(_wick, "global_position", goal, 0.32).set_trans(Tween.TRANS_SINE)
	else:
		# Any further and she would skate, so she trots over.
		_wick.stroll(_approach, goal, maxf(0.32, far / _wick.run_speed))
		if comfort:
			_approach.tween_callback(_wick.set_pose.bind("lower"))
	if frame_pair:
		_close_up(at.lerp(goal, 0.5) + Vector3.UP * 0.12, pitch, lens)
		_ghost_posts(minf(at.x, goal.x), maxf(at.x, goal.x), at.z)


## A lamp post nearer the camera than the pair would cut through them in the
## close-up, so it fades to a ghost until the scene ends. So does its light
## shaft, which would wash out a face standing in it.
func _ghost_posts(x0: float, x1: float, z: float) -> void:
	for n in get_parent().find_children("*", "Sprite3D", true, false):
		var post := n as Sprite3D
		if post.texture == null or not post.texture.resource_path.ends_with("/lamp_post.png"):
			continue
		var p := post.global_position
		if p.z > z + 0.2 and p.z - z < 3.5 and p.x > x0 - Follower.POST_CLEAR and p.x < x1 + Follower.POST_CLEAR:
			post.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			_fade_out(post, "modulate:a", POST_GHOST)
			_ghosts.append(post)
			for air in get_parent().find_children("LightAir", "", true, false):
				var at: Vector3 = air.lamp.global_position
				if Vector2(at.x - p.x, at.z - p.z).length() < 0.4:
					_fade_out(air, "dim", SHAFT_GHOST)
					_ghosts.append(air)


func _fade_out(thing: Node, what: String, to: float) -> void:
	var t := create_tween()
	t.tween_property(thing, what, to, 0.25)
	_fades.append(t)


## Leaves the picture until the scene ends.
func _stand_aside(thing: Node3D) -> void:
	if thing and thing.visible:
		thing.hide()
		_aside.append(thing)


func _unghost_posts() -> void:
	for thing in _aside:
		if is_instance_valid(thing):
			thing.show()
	_aside.clear()
	# A quick talk can end before they finish, and they'd carry on without it.
	for t in _fades:
		t.kill()
	_fades.clear()
	for n in _ghosts:
		if not is_instance_valid(n):
			continue
		if n is Sprite3D:
			n.modulate.a = 1.0
			n.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		else:
			n.dim = 1.0
	_ghosts.clear()


func _interrupt(actor: Walker) -> void:
	if not _original.has(actor):
		_original[actor] = actor.facing
	if _tracks.has(actor):
		_land_walk(_tracks[actor])
		_tracks[actor].kill()
		_tracks.erase(actor)
	if actor == _wick and _approach and _approach.is_valid():
		_approach.custom_step(60.0)  # Her steps would undo the new pose.


func _land_walk(t: Tween) -> void:
	if t.is_valid() and t.has_meta("walk"):
		t.custom_step(60.0)


func _hold(actor: Walker, frame: String) -> void:
	_interrupt(actor)
	actor.set_pose(frame)


func _track(actor: Walker) -> Tween:
	_interrupt(actor)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tracks[actor] = t
	return t


func _frames(t: Tween, actor: Walker, frames: Array, duration := BEAT) -> void:
	for frame in frames:
		t.tween_callback(actor.set_pose.bind(frame))
		t.tween_interval(duration)


func sound(cue: String) -> void:
	if cue != "two_taps":
		_sound.play_cue(cue)
		return
	_low = true
	var t := _track(_rook)
	_frames(t, _rook, DOWN)
	_frames(t, _rook, ["lift"], 0.14)
	t.tween_callback(_sound.play_cue.bind(cue))
	# The second knock in the recording lands 211 ms after the first.
	_frames(t, _rook, ["tap", "lift"], 0.1055)
	_frames(t, _rook, ["tap", "kneel"])


func cue(actor: Walker, action: String) -> void:
	if actor == _rook:
		_rook_cue(action)
	elif actor == _wick:
		_wick_cue(action)
	elif actor.name in ["Tug", "Rivetusk"]:
		_face(actor, "left" if _rook.position.x < actor.position.x else "right")
		_hold(actor, action)
	elif actor.name == "Clover":
		_face(actor, "left" if _rook.position.x < actor.position.x else "right")
		if action == "hop":
			# Two short hops, nose to the leaf in Rook's hand. Once it has eaten,
			# the next pair brings it in beside Rook.
			var t := _track(actor)
			# Stay behind Rook. The gorse in front would hide it.
			var fed := absf(actor.position.x - _rook.position.x) < 0.95
			var to := _rook.position + Vector3(-0.5 if fed else -0.88, 0, -0.3)
			var mid := actor.position.lerp(to, 0.5)
			t.tween_callback(actor.set_pose.bind(""))
			t.tween_property(actor, "position", mid + Vector3.UP * 0.12, 0.14)
			t.tween_property(actor, "position", mid, 0.1)
			t.tween_property(actor, "position", to + Vector3.UP * 0.12, 0.14)
			t.tween_property(actor, "position", to, 0.1)
			t.tween_callback(actor.set_pose.bind("nibble"))
		else:
			_hold(actor, "" if action == "look" else action)
	elif actor.name == "Moss":
		_face(actor, "left" if _rook.position.x < actor.position.x else "right")
		if action == "stamp":
			_frames(_track(actor), actor, ["watch", "graze", "watch", "graze", "watch"], 0.15)
		else:
			_hold(actor, action)
	elif action == "watch_works":
		# From both the cottage and the marsh gate the cannery lies east.
		_interrupt(actor)
		_face(actor, "right")
	elif actor.name == "Kit" and action == "watch_pip":
		# He can be on either side of Kit, depending on Rook's approach.
		var pip: Node3D = get_parent().pip
		if pip:
			_interrupt(actor)
			_face(actor, "right" if pip.global_position.x > actor.global_position.x else "left")
	elif actor.name == "Kit" and action == "fidget":
		# One nervous turn of the key before Kit holds it out.
		_frames(_track(actor), actor, ["fidget", "hesitate", "fidget"], 0.23)
	elif actor.name == "Kit" and action == "handover":
		var side := "right" if actor.position.x > _rook.position.x else "left"
		_face(_rook, side)
		_hold(_rook, "reach")
		var take := _track(actor)
		take.tween_interval(0.25)
		take.tween_callback(actor.set_pose.bind(""))
		take.tween_interval(0.18)
		take.tween_callback(_rook.set_pose.bind(""))
	elif actor.name == "Grace" and action == "flyers":
		_face(actor, "left")
		_hold(actor, "fold")
		_close_up(_rook.position.lerp(actor.position, 0.6) + Vector3.UP * 0.15, 28, 19)
	elif actor.name == "Harrow" and action == "straighten":
		_frames(_track(actor), actor, ["notes", "adjust", "notes"], 0.32)
	elif actor.name == "Harrow" and action == "withdraw":
		# He pulls back just as Wick's growl lands.
		var recoil := _track(actor)
		recoil.tween_interval(0.24)
		recoil.tween_callback(actor.set_pose.bind(""))
		_close_up(actor.position.lerp(_rook.position, 0.55) + Vector3.UP * 0.2, 24, 16.5)
	elif actor.name == "Pike":
		_pike_cue(actor as Npc, action)
	else:
		_face(actor, "left" if actor.global_position.x > _rook.global_position.x else "right")
		if action == "cards" and actor.name == "Ferris":
			_pass_cards(actor)
		elif action == "open" and actor.name == "Ferris":
			_put_away_cards()
			_frame_witness(actor)
			_face(actor, "right")
			_hold(actor, "stop")
			var chain := get_node("../World/Chain") as Node3D
			_chain_drop = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_chain_drop.tween_property(chain, "position:y", 0.22, 0.22).set_trans(Tween.TRANS_SINE)
			_chain_drop.tween_property(chain, "position:y", -1.5, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_chain_drop.tween_callback(chain.hide)
			_chain_drop.tween_callback(_face.bind(actor, "left"))
		elif action == "regret":
			_close_up(actor.global_position.lerp(_rook.global_position, 0.5) + Vector3.UP * 0.22, 23.0, 18.0)
			_frames(_track(actor), actor, ["dip", "regret"], 0.31)
		else:
			_hold(actor, "" if action == "reset" else action)


## Use the existing paper prop. Both hands and the stack stay above the choices.
func _pass_cards(ferris: Walker) -> void:
	_put_away_cards()
	var side := 1.0 if ferris.position.x >= _rook.position.x else -1.0
	_face(_rook, "right" if side > 0.0 else "left")
	_hold(ferris, "stop")
	_hold(_rook, "reach")
	var aim := _rook.position.lerp(ferris.position, 0.5)
	_close_up(aim + Vector3.UP * 0.2, 24, 14.5)
	_cards = WorldScale.sprite(preload("res://art/world/props/cottage_note.png"))
	_cards.name = "TimeCards"
	_cards.layers = 1 | Walker.CHAR_LAYER
	add_child(_cards)
	_cards.global_position = ferris.global_position + Vector3(-side * 0.39, 0.94, 0.16)
	_cards.reset_physics_interpolation()
	var hand := _rook.global_position + Vector3(side * 0.43, 0.81, 0.16)
	var pass_stack := _track(ferris)
	pass_stack.tween_interval(0.1)
	pass_stack.tween_property(_cards, "global_position", hand, 0.36).set_trans(Tween.TRANS_SINE)
	pass_stack.tween_callback(ferris.set_pose.bind("downcast"))


func _put_away_cards() -> void:
	if _cards:
		_cards.hide()
		_cards.queue_free()
		_cards = null
		_rook.set_pose("")


func _begin_pike(pike: Npc) -> void:
	if pike == null:
		return
	if _pike != pike or not _pike_home.is_finite():
		_pike = pike
		_pike_home = pike.position
		var gate := pike.get_node_or_null("Gate") as Node3D
		_gate_home_x = gate.position.x if gate else 0.0
	_pike_back = 0.0
	_pike_departed = false
	_pike_step_target = Vector3.INF


func _pike_cue(pike: Npc, action: String) -> void:
	if pike == null:
		return
	if _pike != pike or not _pike_home.is_finite():
		_begin_pike(pike)
	var toward_rook := "left" if pike.global_position.x > _rook.global_position.x else "right"
	match action:
		"clutch":
			# Rook expects to be handed the report. Pike closes up instead.
			_face(_rook, "right" if toward_rook == "left" else "left")
			_frames(_track(_rook), _rook, ["reach", ""], 0.42)
			var refuse := _track(pike)
			refuse.tween_interval(0.15)
			refuse.tween_callback(pike.set_pose.bind("clutch"))
		"hesitate":
			_close_up(_rook.position.lerp(pike.position, 0.58) + Vector3.UP * 0.22, 22, 14.5)
			_frames(_track(pike), pike, ["report", "clutch", "lower"], 0.26)
		"back":
			_land_pike()
			_interrupt(pike)
			_face(pike, toward_rook)
			var next_back := PIKE_STEP if _pike_back <= 0.0 else minf(_pike_back + PIKE_PRESS_STEP, PIKE_MAX_BACK)
			_step_pike(pike, next_back)
		"window":
			_land_pike()
			_interrupt(pike)
			if _pike_back < PIKE_STEP:
				_pike_back = PIKE_STEP
				var retreat := 1.0 if _rook.global_position.x <= _pike_home.x else -1.0
				_pike_step_target = _pike_home + Vector3(retreat * _pike_back, 0.0, 0.0)
				_place_pike(pike, _pike_step_target)
			_face(pike, "up")
			_close_up(_rook.position.lerp(pike.position, 0.5) + Vector3(0.0, 0.22, -0.2), 19.0, 18.0)
		"face":
			_land_pike()
			_interrupt(pike)
			_face(pike, toward_rook)
			_frame_witness(pike)
		"open":
			_frame_witness(pike)
			_land_pike()
			_interrupt(pike)
			_face(pike, "right" if toward_rook == "left" else "left")
			_drop_latch()
			var t := _track(pike)
			t.tween_interval(0.26)
			t.tween_callback(_face.bind(pike, toward_rook))
			t.tween_callback(pike.set_pose.bind("lower"))
		"leave":
			get_parent().dialogue.dismiss_listener()
			_land_pike()
			_interrupt(pike)
			_finish_latch(true)
			if pike.visible and not _pike_departed:
				_pike_departed = true
				get_parent().encounters.depart(pike, PIKE_LEAVE_DIR.normalized())
			_restore_pike_transform()
			_original.erase(pike)
			_wick.velocity = Vector3.ZERO
			_wick.input_override = Vector2.ZERO
			_face(_wick, "right" if _wick.global_position.x <= _rook.global_position.x else "left")
			var wick_look := _rook.global_position + (_wick.global_position - _rook.global_position).limit_length(1.6)
			_close_up(_rook.global_position.lerp(wick_look, 0.42) + Vector3.UP * 0.14, 20.0, 20.0)
		_:
			_land_pike()
			_face(pike, toward_rook)
			_hold(pike, "" if action == "reset" else action)


func _place_pike(pike: Npc, pos: Vector3) -> void:
	pike.position = pos
	var gate := pike.get_node_or_null("Gate") as Node3D
	if gate:
		gate.position.x = _gate_home_x - (pos.x - _pike_home.x)


func _step_pike(pike: Npc, dist: float) -> void:
	_pike_back = dist
	var start_x := pike.position.x
	var retreat := 1.0 if _rook.global_position.x <= _pike_home.x else -1.0
	var end_x := _pike_home.x + retreat * dist
	_pike_step_target = Vector3(end_x, _pike_home.y, _pike_home.z)
	if is_equal_approx(start_x, end_x):
		return
	_pike_move = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pike_move.tween_method(func(u: float):
		var x := lerpf(start_x, end_x, u)
		var lift := sin(u * PI) * WorldScale.px(2)
		_place_pike(pike, Vector3(x, _pike_home.y + lift, _pike_home.z))
	, 0.0, 1.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pike_move.tween_callback(func():
		_place_pike(pike, _pike_step_target)
		_pike_move = null
	)


func _land_pike() -> void:
	if _pike_move and _pike_move.is_valid():
		_pike_move.kill()
	_pike_move = null
	if _pike and _pike_step_target.is_finite():
		_place_pike(_pike, _pike_step_target)


func _restore_pike_transform() -> void:
	if _pike and _pike_home.is_finite():
		_place_pike(_pike, _pike_home)
		_pike.reset_physics_interpolation()


func _drop_latch() -> void:
	var latch := get_node_or_null("../World/Latch") as Node3D
	if latch == null:
		return
	if is_nan(_latch_home_y):
		_latch_home_y = latch.position.y
	if _latch_tween and _latch_tween.is_valid():
		_latch_tween.kill()
	_latch_dropped = true
	latch.visible = true
	latch.position.y = _latch_home_y
	_latch_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_latch_tween.tween_property(latch, "position:y", 0.08, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_latch_tween.tween_callback(func():
		latch.visible = false
		latch.position.y = _latch_home_y
		_latch_tween = null
	)


func _finish_latch(hide_latch := false) -> void:
	if _latch_tween and _latch_tween.is_valid():
		_latch_tween.kill()
	_latch_tween = null
	var latch := get_node_or_null("../World/Latch") as Node3D
	if latch and not is_nan(_latch_home_y):
		latch.position.y = _latch_home_y
		if hide_latch:
			latch.visible = false
	_latch_home_y = NAN


## The rest of the way down to one knee, from wherever Rook is now. A skipped
## or repeated gesture never pops back up to standing first.
func _kneel_from_here() -> Array:
	_low = true
	if _rook.pose in ["kneel", "lift", "tap", "offer", "kneel_book", "kneel_book_pass"]:
		return ["kneel"]
	if _rook.pose in ["reach", "pet"]:
		return ["lower", "crouch", "kneel"]
	return DOWN.slice(DOWN.find(_rook.pose) + 1)


func _rook_cue(action: String) -> void:
	if action == "beside_barney":
		land_beat()
		_face(_rook, "left")
		_leaning = true
		var move := _track(_rook)
		_rook.step_to(move, Vector3(2.06, 0, 0.02))
		_frames(move, _rook, ["bend", "kneel", "sit"], 0.13)
		_close_up(Vector3(1.11, 0.43, 0.35), 23, 11.1)
		return
	if action == "hinge":
		_face(_rook, "right")
		_close_up(Vector3(0.57, 0.02, 3.31), 21, 11.5)
		_frames(_track(_rook), _rook, _kneel_from_here())
		return
	if action == "beckon":
		_hold(_rook, "beckon")
		return
	if action == "comfort":
		_pair(true)
	if action == "sit":
		var towards := _wick.global_position if get_parent().has_node("Homecoming") else HarbourLayout.GULL_PERCH
		_face(_rook, "left" if _rook.global_position.x > towards.x else "right")
	elif action == "inspect":
		var desk := get_node_or_null("../Triggers/AdaNote") as Trigger
		var centre := desk.position.x if desk else HarbourLayout.PIER_X.x + 1.0
		_face(_rook, "left" if _rook.global_position.x > centre else "right")
	elif action == "unlock":
		_face(_rook, "up")
	elif action == "watch":
		# Pike heads away from the camera. Rook looks after him.
		_rook.velocity = Vector3.ZERO
		_face(_rook, "up")
	var t := _track(_rook)
	var desk_top := get_node_or_null("../World/DeskBody/Body/Shape") as CollisionShape3D
	if action == "inspect" and desk_top and get_node_or_null("../Triggers/AdaNote"):
		# The drawers and the paper are at table height. Step up to the desk
		# and lean in with a hand out, the way young Rook does.
		_leaning = true
		_rook.step_to(t, Walker.beside_table(desk_top, desk_top.global_position.x, _rook.position))
		t.tween_callback(_rook.set_pose.bind("reach"))
		return
	match action:
		"unlock":
			_frames(t, _rook, ["lock", "key", "insert", "handle", "insert"], 0.18)
			_frames(t, _rook, ["turn", "insert", "turn"], 0.28)
			_frames(t, _rook, ["key", "bow"], 0.25)
		"sit", "inspect", "comfort", "kneel", "hold":
			# "hold" gives Wick a hand without staging the pair again.
			_frames(t, _rook, _kneel_from_here())
			if action == "sit":
				_frames(t, _rook, ["sit"])
			elif action != "kneel":
				_frames(t, _rook, ["offer"])
		"kneel_book":
			_frames(t, _rook, _kneel_from_here() + ["kneel_book"])
		"kneel_book_pass":
			# The notebook changes hands, so the near one is free for Wick.
			_low = true
			_frames(t, _rook, ["kneel_book_pass"])
		"stroke":
			_frames(t, _rook, ["reach", "pet"], 0.2)
			_frames(t, _rook, ["reach", "pet"], 0.3)
			_frames(t, _rook, ["reach", "ready"], 0.16)
		"falter":
			# A hand starts to move, gives up, then slides off the knee.
			_frames(t, _rook, _kneel_from_here())
			_frames(t, _rook, ["lift"], 0.22)
			_frames(t, _rook, ["kneel"], 0.32)
			_frames(t, _rook, ["crouch"])
		"watch":
			t.tween_interval(0.5)
			_frames(t, _rook, ["bow"])
		"open":
			# The fist stays shut on the knee for a moment.
			_frames(t, _rook, _kneel_from_here())
			_frames(t, _rook, ["tap"], 0.24)
			_frames(t, _rook, ["lift"], 0.2)
			_frames(t, _rook, ["offer"])
		"rise":
			_frames(t, _rook, UP.slice(0, 2))
			# Too late to need help standing up if the scene ends from here.
			t.tween_callback(func(): _low = false)
			_frames(t, _rook, UP.slice(2))


func _wick_cue(action: String) -> void:
	if action == "height_sit":
		# A fast reader can reach the joke while Wick is still walking.
		var walk: Tween = _tracks.get(_wick)
		if walk and walk.is_valid():
			walk.custom_step(5.0)
		_hold(_wick, "sit")
		return
	if action == "heights":
		get_parent().get_node("World/PaperScenery").show_door(true)
		_close_up(Vector3(0.68, 0.22, 3.44), 18, 13.5)
		_face(_rook, "right")
		_wick.velocity = Vector3.ZERO
		_wick.input_override = Vector2.ZERO
		_face(_wick, "right")
		var approach := _track(_wick)
		_wick.step_to(approach, Vector3(0.37, 0, 3.1))
		approach.tween_callback(func():
			_wick.input_override = Vector2.ZERO
			_face(_wick, "right"))
		_frames(approach, _wick, ["listen", "lower"], 0.16)
		return
	if action == "lean":
		# The standing coat is four pixels narrower than the bent knee.
		_pair(false, true, 19.0, 19.5, 54)
		action = "chin"
	if action == "settle":
		_wick.velocity = Vector3.ZERO
		_wick.input_override = Vector2.ZERO
		var seal := get_node("../Npcs/Drownbell") as Walker
		_face(_wick, "right" if _wick.position.x < seal.position.x else "left")
		_frames(_track(_wick), _wick, ["lower", "peek", "sleep"], 0.27)
		return
	if action == "guard":
		# Edge across the front of Rook's boots, facing the offered hand.
		_wick.velocity = Vector3.ZERO
		_wick.input_override = Vector2.ZERO
		_face(_wick, "right")
		var lean := _track(_wick)
		_frames(lean, _wick, ["listen"], 0.2)
		lean.tween_property(_wick, "position", _rook.position + Vector3(-0.47, 0, 0.23), 0.35).set_trans(Tween.TRANS_SINE)
		_frames(lean, _wick, ["uneasy"])
		return
	if action == "search":
		_wick.velocity = Vector3.ZERO
		_wick.input_override = Vector2.ZERO
		_face(_wick, "left" if _wick.global_position.x > _rook.global_position.x else "right")
	if action in ["chin", "comfort"]:
		if not _paired:
			_interrupt(_rook)
			_pair(false, true, 19.0, 19.5)
		if _wick.pose == "chin":
			_interrupt(_wick)  # Already there. Don't lift her head and start again.
			return
	if action in ["notice", "look_up", "paw"]:
		_wick.velocity = Vector3.ZERO
		_wick.input_override = Vector2.ZERO
	if action not in ["happy", "chin", "comfort", "notice", "look_up", "paw", "paws", "sniff", "other_pocket", "uneasy", "growl"]:
		_hold(_wick, action)
		return
	var t := _track(_wick)
	match action:
		"happy":
			_frames(_track(_rook), _rook, ["reach", "pet", "reach", "pet", "reach", "ready"], 0.18)
			_frames(t, _wick, ["alert", "happy"], 0.22)
			t.tween_interval(0.45)
			_frames(t, _wick, ["lower", "listen", "happy"], 0.11)
		"chin":
			_frames(t, _wick, ["lower", "chin"], 0.21)
		"comfort":
			# She sees it in Rook first, then comes in under the hand.
			t.tween_interval(0.5)
			_frames(t, _wick, ["lower", "chin"], 0.24)
		"notice":
			# Head up after whoever left. Then one paw toward Rook.
			_frames(t, _wick, ["alert"], 0.56)
			_frames(t, _wick, ["listen"])
		"look_up":
			t.tween_interval(0.14)
			_frames(t, _wick, ["lower", "alert"], 0.16)
		"paw":
			# One paw stays on Rook's wrist.
			t.tween_interval(0.2)
			_frames(t, _wick, ["paw_one"])
		"paws":
			_frames(t, _wick, ["paw_lift", "paw_one"], 0.19)
			t.tween_interval(0.24)
			_frames(t, _wick, ["paws"])
			_frames(_track(_rook), _rook, _kneel_from_here() + ["lift"])
		"sniff", "other_pocket":
			if not _low and not _leaning:
				_hold(_rook, "ready")
			_frames(t, _wick, ["listen" if action == "sniff" else "lower", "sniff", "listen", "sniff"], 0.21)
		"uneasy":
			_wick.velocity = Vector3.ZERO
			_wick.input_override = Vector2.ZERO
			_frames(t, _wick, ["listen", "uneasy"], 0.18)
		"growl":
			_wick.input_override = Vector2.ZERO
			_wick.face_toward(_wick.global_position + Vector3.FORWARD)
			_frames(t, _wick, ["listen", "growl"], 0.24)


## Confirm can end the silent interval before the movement finishes.
func land_beat() -> void:
	if _chain_drop and _chain_drop.is_valid():
		_chain_drop.custom_step(60.0)
	if _pike_move:
		_land_pike()
		_pike.reset_physics_interpolation()
	if _latch_tween:
		_finish_latch(true)
	if _approach and _approach.is_valid():
		_approach.custom_step(60.0)
		_wick.reset_physics_interpolation()
	for actor in _tracks.keys():
		var t: Tween = _tracks[actor]
		if t.is_valid():
			t.custom_step(60.0)
			actor.reset_physics_interpolation()
	if _cards:
		_cards.reset_physics_interpolation()
	if get_parent().pip:
		get_parent().pip.land_beat()


func props(cue_name: String) -> void:
	land_beat()
	if cue_name == "packed":
		if _props:
			_props.put_away()
		return
	if not _props:
		_props = preload("res://world/fire_props.gd").new()
		add_child(_props)
	_props.play(cue_name)


func finish() -> void:
	if get_parent().map_id == "cottage" and get_parent().has_node("World/PaperScenery"):
		get_parent().get_node("World/PaperScenery").show_door(false)
	if _props:
		_props.restore_receiver()
		_props.hide()
		_props.queue_free()
		_props = null
	if _chain_drop and _chain_drop.is_valid():
		_chain_drop.custom_step(60.0)
	_chain_drop = null
	_put_away_cards()
	if get_parent().pip:
		get_parent().pip.reset()
	_wick.story_mark = Vector3.INF
	_unghost_posts()
	for t in _tracks.values():
		_land_walk(t)
		t.kill()
	_tracks.clear()
	if _pike_move and _pike_move.is_valid():
		_pike_move.kill()
	_pike_move = null
	_finish_latch(_latch_dropped)
	_latch_dropped = false
	_restore_pike_transform()
	_pike = null
	_pike_home = Vector3.INF
	_pike_back = 0.0
	_pike_step_target = Vector3.INF
	_pike_departed = false
	if _approach:
		_approach.kill()
		_approach = null
	if _framed:
		_rig.release()
		_framed = false
	if _original.has(_wick):
		_wick.input_override = null
	_paired = false
	for actor in _original:
		if actor == _rook and _low:
			_rise = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_frames(_rise, _rook, UP, 0.072)
			_rise.tween_callback(_end_rise)
		elif actor == _rook:
			_end_rise()
		else:
			actor.facing = _original[actor]
			actor.set_pose("")
	_original.clear()
	_low = false
	if _leaning:
		_rook.input_override = null
		_leaning = false


func _end_rise() -> void:
	_rook.pose_facing = ""
	_rook.set_pose("")
	_rise = null


func _stop_rise() -> void:
	if _rise:
		_rise.kill()
		_end_rise()


func _physics_process(_delta: float) -> void:
	if _rise and _rook.velocity.length_squared() > 0.01:
		_stop_rise()
