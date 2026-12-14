class_name CameraRig
extends Node3D
## Fixed-pitch follow camera with a narrow lens and tilt-shift depth of field.
## The rig sits at the target's feet; the camera hangs back along the pitch.

@export var target_path: NodePath
@export var pitch_deg := 32.0
@export var fov := 30.0
@export var distance := 32.0
@export var smoothing := 6.0
@export var limits_x := Vector2(-13, 19)
## Aim this far up-screen (toward -z) of the target, to frame the buildings.
@export var look_ahead_z := -3.0
@export var limits_z := Vector2(-INF, INF)

var _target: Node3D
var _cam: Camera3D
var _framing := false
var _swing_tween: Tween
var _battle_tween: Tween
const BATTLE_FOV := 22.5
const SWING_TIME := 0.8
const LEAN_TIME := 0.28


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
	_focus(attrs, distance)
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_transition = 6.0
	attrs.dof_blur_amount = 0.07
	_cam.attributes = attrs
	_target = get_node_or_null(target_path)
	if _target:
		global_position = _goal()
		reset_physics_interpolation()


func _goal() -> Vector3:
	return _follow_point(_target.global_position)


func _follow_point(t: Vector3) -> Vector3:
	return Vector3(clampf(t.x, limits_x.x, limits_x.y), t.y, clampf(t.z + look_ahead_z, limits_z.x, limits_z.y))


func _physics_process(delta: float) -> void:
	if _target and not _framing:
		var goal := _goal()
		# Settle the final fraction of a screen pixel after a stop.
		if global_position.distance_to(goal) < 0.001:
			global_position = goal
		else:
			global_position = global_position.lerp(goal, 1.0 - exp(-smoothing * delta))


func frame_battle(centre: Vector3) -> void:
	_framing = true
	await _swing(centre + Vector3.UP * 0.47, 14.0, 16.0, BATTLE_FOV)


## Lean towards `x`, metres to the side of the fight's middle, while somebody
## there decides what to do. 0 and no `close` goes back to the whole fight.
func lean(x: float, close: float) -> void:
	if _battle_tween:
		_battle_tween.kill()
	_battle_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_battle_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_battle_tween.tween_property(_cam, "fov", BATTLE_FOV - close, LEAN_TIME)
	_battle_tween.parallel().tween_property(_cam, "h_offset", x, LEAN_TIME)


## Track the strike into contact, then ease back to the menu framing.
## Animate the lens and optical centre only, keeping both feet in focus.
func track_strike(direction: float, contact: float, strength: float) -> void:
	if _battle_tween:
		_battle_tween.kill()
	_battle_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_battle_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_battle_tween.tween_property(_cam, "fov", BATTLE_FOV - 1.65 * strength, contact)
	_battle_tween.parallel().tween_property(_cam, "h_offset", direction * 0.33 * strength, contact)
	_battle_tween.tween_interval(0.055)
	_battle_tween.tween_property(_cam, "fov", BATTLE_FOV, 0.31)
	_battle_tween.parallel().tween_property(_cam, "h_offset", 0.0, 0.31)


## A close look at the boat or the steps. A quick confirm can interrupt it.
func frame_story(aim: Vector3, pitch: float, lens: float) -> void:
	_framing = true
	_swing(aim, pitch, 16.0, lens)


## The same framing with no travel, for a cut behind a dark screen.
func cut_story(aim: Vector3, pitch: float, lens: float) -> void:
	frame_story(aim, pitch, lens)
	_swing_tween.custom_step(SWING_TIME)
	reset_physics_interpolation()


func release(at := Vector3.INF) -> void:
	if _battle_tween:
		_battle_tween.kill()
		_battle_tween = null
		_cam.h_offset = 0.0
	# Rook may still be walking back when the return swing begins.
	await _swing(_goal() if at == Vector3.INF else _follow_point(at), pitch_deg, distance, fov)
	_framing = false


func _swing(aim: Vector3, pitch: float, radius: float, lens: float) -> void:
	# Interpolate the orbit, keeping the focus band on the actors all the way in.
	var start := global_position
	var angle := -_cam.rotation_degrees.x
	var length := _cam.position.length()
	var old_fov := _cam.fov
	var attrs := _cam.attributes as CameraAttributesPractical
	var pose := func(t: float):
		var p := deg_to_rad(lerpf(angle, pitch, t))
		var r := lerpf(length, radius, t)
		global_position = start.lerp(aim, t)
		_cam.position = Vector3(0, sin(p), cos(p)) * r
		_cam.rotation.x = -p
		_cam.fov = lerpf(old_fov, lens, t)
		_focus(attrs, r)
	if _swing_tween and _swing_tween.is_valid():
		_swing_tween.kill()
	_swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_swing_tween.tween_method(pose, 0.0, 1.0, SWING_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _swing_tween.finished


## Keep the nearer band wide enough for the character's head when the camera
## leads the walk. Tighten the far band as the camera orbits into a close-up.
func _focus(attrs: CameraAttributesPractical, radius: float) -> void:
	var close := clampf((distance - radius) / (distance - 16.0), 0.0, 1.0)
	attrs.dof_blur_far_distance = radius + lerpf(3.35, 0.55, close)
	attrs.dof_blur_far_transition = lerpf(7.5, 3.0, close)
	attrs.dof_blur_near_distance = radius - lerpf(5.1, 5.0, close)
