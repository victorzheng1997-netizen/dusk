class_name Follower
extends Walker
## A companion that walks the leader's trail and keeps follow_distance
## behind (Wick). Uses Walker's movement and frames; input comes from the trail.

const TRAIL_STEP := 0.05
const TRAIL_MAX := 200

@export var target_path: NodePath
@export var follow_distance := 1.1

var _trail: Array[Vector3] = []
var _target: Walker


func _ready() -> void:
	player_controlled = false
	super._ready()
	_target = get_node_or_null(target_path) as Walker
	if _target:
		_target.moved.connect(_on_target_moved)


func _on_target_moved(pos: Vector3) -> void:
	if _trail.is_empty() or _trail[-1].distance_to(pos) > TRAIL_STEP:
		_trail.append(pos)
		if _trail.size() > TRAIL_MAX:
			_trail.pop_front()


## The point follow_distance back along the trail from the leader, or our own
## position while the trail is still too short.
func goal() -> Vector3:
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
	var g := goal()
	var d := Vector2(g.x - global_position.x, g.z - global_position.z)
	if d.length() < 0.05:
		return Vector2.ZERO
	return d.normalized() * clampf(d.length() / 0.3, 0.0, 1.0)
