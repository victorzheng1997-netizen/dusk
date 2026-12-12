class_name HarbourActing
extends Node
## Choreography for the harbour's @pose beats. Each actor can interrupt
## their own gesture. The text runner never waits for the animation.

const DOWN := ["ready", "bend", "lower", "crouch", "kneel"]
const UP := ["crouch", "lower", "bend", "ready", ""]
const BEAT := 0.095

@onready var _rook: Walker = $"../Rook"
@onready var _wick: Follower = $"../Wick"
@onready var _rig: CameraRig = $"../CameraRig"
@onready var _sound: HarbourSound = $"../HarbourSound"

var _tracks := {}
var _original := {}
var _framed := false
var _paired := false
var _low := false
var _approach: Tween
var _rise: Tween


func begin(label: String) -> void:
	_stop_rise()
	if label == "eulogy":
		_close_up(Vector3(0, 0.18, -1.43), 22.0, 19.0)
	elif label in ["pike", "ring", "ferris", "wild_tinclaw", "wild_haarmoth"]:
		var witness: Walker = get_parent().find_npc(label)
		_rook.velocity = Vector3.ZERO
		var pitch := 40 if absf(witness.position.x - _rook.position.x) < 0.6 else 21
		_close_up(_rook.position.lerp(witness.position, 0.46) + Vector3.UP * 0.14, pitch, 17.0)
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
		_close_up(_rook.global_position.lerp(kit.global_position, 0.5) + Vector3.UP * 0.22, 22, 16.5)
	elif label == "ada_door" or label == "pier_end":
		_rook.velocity = Vector3.ZERO
		_close_up(_rook.global_position + Vector3.UP * 0.18, 24.0, 18.0)


func _close_up(centre: Vector3, pitch: float, lens: float) -> void:
	_framed = true
	_rig.frame_story(centre, pitch, lens)


func _face(actor: Walker, direction: String) -> void:
	# Keep the interaction vector intact for the save and the next press.
	if not _original.has(actor):
		_original[actor] = actor.facing
	if actor == _rook:
		_rook.pose_facing = direction
	else:
		actor.facing = direction
	actor.set_pose("")


func _pair(comfort := false, frame_pair := true) -> void:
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
	var gap := WorldScale.px(36 if comfort else 29)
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
	_approach.tween_property(_wick, "global_position", goal, 0.32).set_trans(Tween.TRANS_SINE)
	if frame_pair:
		_close_up(at.lerp(goal, 0.5) + Vector3.UP * 0.12, 19.0, 14.0)


func _interrupt(actor: Walker) -> void:
	if not _original.has(actor):
		_original[actor] = actor.facing
	if _tracks.has(actor):
		_tracks[actor].kill()
		_tracks.erase(actor)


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
	else:
		_face(actor, "left" if actor.global_position.x > _rook.global_position.x else "right")
		if action == "open" and actor.name == "Ferris":
			_hold(actor, "stop")
			var chain := get_node("../World/Chain") as Node3D
			var t := chain.create_tween()
			t.tween_property(chain, "position:y", 0.22, 0.22).set_trans(Tween.TRANS_SINE)
			t.tween_property(chain, "position:y", -1.5, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		elif action == "regret":
			_close_up(actor.global_position.lerp(_rook.global_position, 0.5) + Vector3.UP * 0.22, 23.0, 18.0)
			_frames(_track(actor), actor, ["dip", "regret"], 0.31)
		else:
			_hold(actor, "" if action == "reset" else action)


func _rook_cue(action: String) -> void:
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
	var t := _track(_rook)
	match action:
		"unlock":
			_frames(t, _rook, ["lock", "key", "insert", "handle", "insert"], 0.18)
			_frames(t, _rook, ["turn", "insert", "turn"], 0.28)
			_frames(t, _rook, ["key", "bow"], 0.25)
		"sit", "inspect", "comfort", "kneel":
			_low = true
			_frames(t, _rook, DOWN)
			if action == "sit":
				_frames(t, _rook, ["sit"])
			elif action != "kneel":
				_frames(t, _rook, ["offer"])
		"rise":
			_frames(t, _rook, UP)
			_low = false


func _wick_cue(action: String) -> void:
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
	if action not in ["happy", "chin", "paws", "sniff", "other_pocket", "uneasy", "growl"]:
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
		"paws":
			_frames(t, _wick, ["paw_lift", "paw_one"], 0.19)
			t.tween_interval(0.24)
			_frames(t, _wick, ["paws"])
			_frames(_track(_rook), _rook, ["lift"])
		"sniff", "other_pocket":
			_rook.set_pose("ready")
			_frames(t, _wick, ["listen" if action == "sniff" else "lower", "sniff", "listen", "sniff"], 0.21)
		"uneasy":
			_wick.velocity = Vector3.ZERO
			_wick.input_override = Vector2.ZERO
			_frames(t, _wick, ["listen", "uneasy"], 0.18)
		"growl":
			_wick.input_override = Vector2.ZERO
			_wick.face_toward(_wick.global_position + Vector3.FORWARD)
			_frames(t, _wick, ["listen", "growl"], 0.24)


func finish() -> void:
	_wick.story_mark = Vector3.INF
	for t in _tracks.values():
		t.kill()
	_tracks.clear()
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
