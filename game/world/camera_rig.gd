class_name CameraRig
extends Node3D
## Fixed-pitch follow camera with a narrow lens and tilt-shift depth of field.
## The rig sits at the target's feet; the camera hangs back along the pitch.

@export var target_path: NodePath
@export var pitch_deg := 32.0
@export var fov := 30.0
@export var distance := 32.0
@export var smoothing := 6.0
@export var limits_x := Vector2(-10, 10)
## Aim this far up-screen (toward -z) of the target, to frame the buildings.
@export var look_ahead_z := -3.0

var _target: Node3D
var _cam: Camera3D


func _ready() -> void:
	_cam = get_node_or_null("Camera")
	if _cam == null:
		_cam = Camera3D.new()
		_cam.name = "Camera"
		add_child(_cam)
	var p := deg_to_rad(pitch_deg)
	_cam.position = Vector3(0, sin(p) * distance, cos(p) * distance)
	_cam.rotation = Vector3(-p, 0, 0)
	_cam.fov = fov
	_cam.current = true
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = distance + 8.0
	attrs.dof_blur_far_transition = 10.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = distance - 10.0
	attrs.dof_blur_near_transition = 4.0
	attrs.dof_blur_amount = 0.06
	_cam.attributes = attrs
	_target = get_node_or_null(target_path)
	if _target:
		global_position = _goal()
		reset_physics_interpolation()


func _goal() -> Vector3:
	var t := _target.global_position
	return Vector3(clampf(t.x, limits_x.x, limits_x.y), t.y, t.z + look_ahead_z)


func _physics_process(delta: float) -> void:
	if _target:
		global_position = global_position.lerp(_goal(), 1.0 - exp(-smoothing * delta))
