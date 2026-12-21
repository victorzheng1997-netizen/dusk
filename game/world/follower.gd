class_name Follower
extends Walker
## A companion that walks the leader's trail and keeps follow_distance
## behind (Wick). Uses Walker's movement and frames; input comes from the trail.
## Walking straight behind on screen would hide it behind the leader, so on
## up/down legs it drifts to one side, and when the leader stops it comes up
## level and stands beside them.

const TRAIL_STEP := 0.05
const TRAIL_MAX := 200
## Bright texel nearest the centre of each flame, measured on the final art.
## Each row is idle, then walk frames 0 through 3. Left mirrors right.
const FLAME_TEXELS := {
	"right": [Vector2(12, 53), Vector2(9, 45), Vector2(9, 45), Vector2(11, 42), Vector2(12, 42)],
	"down": [Vector2(64, 70), Vector2(63, 68), Vector2(64, 70), Vector2(63, 68), Vector2(64, 70)],
	"up": [Vector2(64, 70), Vector2(64, 69), Vector2(64, 70), Vector2(64, 69), Vector2(64, 70)],
}

const POSE_FLAMES := {
	"sleep": Vector2(20, 76), "sleep_breathe": Vector2(20, 76),
	"peek": Vector2(20, 76), "sprawl": Vector2(18, 75),
	"sit": Vector2(12, 79), "sit_breathe": Vector2(12, 79), "sit_blink": Vector2(12, 79),
	"lower": Vector2(7, 79), "chin": Vector2(5, 75), "paw_lift": Vector2(12, 55),
	"paw_one": Vector2(7, 55), "paws": Vector2(10, 58), "sniff": Vector2(11, 48),
	"happy": Vector2(22, 21), "uneasy": Vector2(8, 76), "growl": Vector2(5, 49),
	"alert": Vector2(23, 24), "listen": Vector2(9, 54), "search": Vector2(17, 24),
}

## Wick at three, in the city. The coat is darker and the tail sits lower than now.
const CITY_FLAMES := {
	"right": [Vector2(14, 51), Vector2(12, 44), Vector2(12, 42), Vector2(12, 44), Vector2(12, 42)],
	"down": [Vector2(63, 70), Vector2(61, 69), Vector2(63, 69), Vector2(63, 69), Vector2(63, 69)],
	"up": [Vector2(62, 69), Vector2(61, 68), Vector2(61, 69), Vector2(61, 68), Vector2(61, 69)],
}

## Right-facing story frames. The same flip as the sprite applies below.
const CITY_POSES := {
	"sprawl": Vector2(19, 65), "sit": Vector2(15, 71), "sit_breathe": Vector2(15, 71),
	"sit_blink": Vector2(15, 71), "chin": Vector2(9, 63), "paws": Vector2(14, 67),
	"sniff": Vector2(9, 44), "happy": Vector2(18, 27),
}

@export var target_path: NodePath
@export var follow_distance := 1.1
## Sideways offset (m) while the leader walks up or down the screen.
@export var side_offset := 0.75
## Gap (m) beside the leader when they stand still.
@export var idle_gap := 0.95
## Seconds the leader must stand still before we come up beside them.
@export var idle_delay := 0.35

var _trail: Array[Vector3] = []
var _target: Walker
## -1 keeps us on the leader's left (screen), +1 on the right.
var _side := -1.0
var _lateral := 0.0
var _still_time := 0.0
## Lamp posts that could stand between the camera and us. Our sprite is about
## a metre wide, so its centre keeps POST_CLEAR from a post's; never more than
## POST_REACH from the leader.
const POST_CLEAR := 0.75
const POST_REACH := 1.7
var _post_cache: Array[Vector3] = []
var _posts_found := false
## A temporary mark on the floor during a conversation in tight quarters.
var story_mark := Vector3.INF
var _ember_key := ""
@onready var _tail_light := get_node_or_null("Flame") as OmniLight3D
@onready var _embers := get_node_or_null("Embers") as GPUParticles3D


func _ready() -> void:
	player_controlled = false
	super._ready()
	_place_embers()
	_target = get_node_or_null(target_path) as Walker
	if _target:
		_target.moved.connect(_on_target_moved)


func _animate(delta: float, speed: float) -> void:
	super._animate(delta, speed)
	_place_embers()


func _place_embers() -> void:
	if not _embers or not _sprite:
		return
	var look := pose_facing if pose_facing != "" and _walk_frame == -1 else facing
	var dir := "right" if look == "left" else look
	var key := "%s|%s|%d|%d|%s|%d" % [frames_dir, pose, _walk_frame, int(_sprite.flip_h), dir, _sprite.texture.get_rid().get_id()]
	if key == _ember_key:
		return
	_ember_key = key
	var city := frames_dir.ends_with("/wick_city")
	var tips := CITY_FLAMES if city else FLAME_TEXELS
	var poses := CITY_POSES if city else POSE_FLAMES
	var texel: Vector2 = poses.get(pose, tips[dir][_walk_frame + 1])
	_lighting.set_shader_parameter("flame_texel", texel + Vector2(0.5, 0.5))
	var x := texel.x + 0.5 - _sprite.texture.get_width() * 0.5
	var y := _sprite.texture.get_height() - foot_inset_px - texel.y - 0.5
	_embers.position = Vector3(WorldScale.px(-x if _sprite.flip_h else x), WorldScale.px(y), 0.02)
	if _tail_light:
		_tail_light.position = _embers.position + Vector3.UP * 0.04


func _on_target_moved(pos: Vector3) -> void:
	if _trail.is_empty() or _trail[-1].distance_to(pos) > TRAIL_STEP:
		_trail.append(pos)
		if _trail.size() > TRAIL_MAX:
			_trail.pop_front()


## Where to head: beside the leader once they have stood still a moment,
## otherwise the trail point shifted sideways by the current lateral offset.
func goal() -> Vector3:
	if story_mark.is_finite():
		return story_mark
	if _target == null:
		return global_position
	if _still_time >= idle_delay:
		return beside_spot()
	return trail_point() + Vector3(_side * _lateral, 0, 0)


## Where to stand beside the stopped leader: idle_gap to our side, unless a
## lamp post nearer the camera would hide us there. Then step past the post,
## or try the other side, never more than POST_REACH from the leader.
func beside_spot() -> Vector3:
	var at := _target.global_position
	var first := at + Vector3(_side * idle_gap, 0, 0)
	var post = _hiding_post(first)
	if post == null:
		return first
	for side in [_side, -_side]:
		var spot := at + Vector3(side * idle_gap, 0, 0)
		post = _hiding_post(spot)
		if post == null:
			if _free(spot):
				return spot
			continue
		for x in [post.x + side * POST_CLEAR, post.x - side * POST_CLEAR]:
			var reach: float = (x - at.x) * side
			var c := Vector3(x, at.y, at.z)
			if reach >= 0.8 and reach <= POST_REACH and _hiding_post(c) == null and _free(c):
				return c
	return first


## Nobody else (Tobias, say) stands where we would.
func _free(spot: Vector3) -> bool:
	for n in get_parent().get_children() + (get_parent().get_node("Npcs").get_children() if get_parent().has_node("Npcs") else []):
		if n is Walker and n != self and n != _target and (n as Walker).visible:
			var d := (n as Walker).global_position - spot
			if Vector2(d.x, d.z).length() < 0.8:
				return false
	return true


## A post between the camera and spot that would cover us, or null.
func _hiding_post(spot: Vector3) -> Variant:
	for p in _posts():
		if p.z > spot.z + 0.2 and p.z - spot.z < 3.5 and absf(p.x - spot.x) < POST_CLEAR:
			return p
	return null


## Lamp posts on this map, found once (they never move).
func _posts() -> Array[Vector3]:
	if not _posts_found and is_inside_tree() and get_parent():
		_posts_found = true
		for n in get_parent().find_children("*", "Sprite3D", true, false):
			var t := (n as Sprite3D).texture
			if t and t.resource_path.ends_with("/lamp_post.png"):
				_post_cache.append((n as Sprite3D).global_position)
	return _post_cache


## The point follow_distance back along the trail from the leader, or our own
## position while the trail is still too short.
func trail_point() -> Vector3:
	if _target == null:
		return global_position
	var prev := _target.global_position
	var left := follow_distance
	for i in range(_trail.size() - 1, -1, -1):
		var p := _trail[i]
		var seg := prev.distance_to(p)
		if seg >= left:
			return prev.lerp(p, left / seg) if seg > 0.0 else p
		left -= seg
		prev = p
	return global_position


func _read_input() -> Vector2:
	if input_override != null:
		return super._read_input()
	if _target == null:
		return Vector2.ZERO
	running = _target.running
	var dt := get_physics_process_delta_time()
	var lead := Vector2(_target.velocity.x, _target.velocity.z)
	if lead.length() > 0.3:
		_still_time = 0.0
		# Lateral offset grows with how much the leader moves up/down the screen.
		_lateral = move_toward(_lateral, side_offset * absf(lead.normalized().y), 1.5 * dt)
	else:
		_still_time += dt
		var dx := global_position.x - _target.global_position.x
		if _still_time < dt * 1.5 and absf(dx) > 0.2:
			_side = signf(dx)  # keep whichever side we are on when they stop
	var g := goal()
	var d := Vector2(g.x - global_position.x, g.z - global_position.z)
	if d.length() < 0.05:
		if _still_time >= idle_delay:
			facing = _target.facing  # stand with them, looking the same way
		return Vector2.ZERO
	return d.normalized() * clampf(d.length() / 0.3, 0.0, 1.0)
