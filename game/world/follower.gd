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
	"right": [Vector2(11, 62), Vector2(11, 61), Vector2(10, 63), Vector2(10, 63), Vector2(10, 63)],
	"down": [Vector2(65, 74), Vector2(63, 74), Vector2(63, 72), Vector2(63, 74), Vector2(63, 74)],
	"up": [Vector2(65, 74), Vector2(63, 74), Vector2(65, 72), Vector2(64, 73), Vector2(63, 72)],
}

## Right-facing story frames. The same flip as the sprite applies below.
const POSE_FLAMES := {
	"sleep": Vector2(19, 67), "sleep_breathe": Vector2(19, 67),
	"peek": Vector2(19, 66), "sprawl": Vector2(20, 65),
	"sit": Vector2(14, 71), "sit_breathe": Vector2(14, 71), "sit_blink": Vector2(14, 71),
	"lower": Vector2(10, 66), "chin": Vector2(9, 62), "paw_lift": Vector2(9, 61),
	"paw_one": Vector2(11, 64), "paws": Vector2(13, 65), "sniff": Vector2(8, 44),
	"happy": Vector2(16, 27), "uneasy": Vector2(10, 83), "growl": Vector2(6, 43),
	"alert": Vector2(21, 29), "listen": Vector2(6, 46), "search": Vector2(16, 33),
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
## A temporary mark on the floor during a conversation in tight quarters.
var story_mark := Vector3.INF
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
	var dir := "right" if facing == "left" else facing
	var texel: Vector2 = POSE_FLAMES.get(pose, FLAME_TEXELS[dir][_walk_frame + 1])
	var x := texel.x + 0.5 - _sprite.texture.get_width() * 0.5
	var y := _sprite.texture.get_height() - foot_inset_px - texel.y - 0.5
	_embers.position = Vector3(WorldScale.px(-x if _sprite.flip_h else x), WorldScale.px(y), 0.02)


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
		return _target.global_position + Vector3(_side * idle_gap, 0, 0)
	return trail_point() + Vector3(_side * _lateral, 0, 0)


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
