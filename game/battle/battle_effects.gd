class_name BattleEffects
extends Node3D
## One short-range light follows the action. Effects and tweens live only
## as long as this encounter. All positions use the stage's local space.

const FX := "res://art/world/battle/effects/"
const WARM := Color("#F8C786")
const SEA := Color("#A0CADA")
const VOICE := Color("#BCA6D9")
const FRONT := Vector3(0, 0, 0.12)
var _light := OmniLight3D.new()
var _pulse: Tween
var _materials := {}


func _ready() -> void:
	_light.light_energy = 0.0
	_light.light_specular = 0.0
	_light.light_volumetric_fog_energy = 0.0
	_light.shadow_enabled = false
	_light.omni_range = 2.4
	add_child(_light)


func _glow(origin: Vector3, end: Vector3, tint: Color, energy: float, duration: float) -> void:
	if _pulse:
		_pulse.kill()
	_light.light_color = tint
	_light.position = origin + Vector3.BACK * 0.53
	_pulse = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pulse.tween_property(_light, "light_energy", energy, 0.045)
	_pulse.parallel().tween_property(_light, "position", end + Vector3.BACK * 0.53, duration)
	_pulse.tween_property(_light, "light_energy", 0.0, 0.17).set_trans(Tween.TRANS_SINE)


func _card(key: String, tint: Color, flip: bool) -> Sprite3D:
	if not _materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://world/shaders/fx.gdshader")
		var path := (FX if not key.begins_with("@") else "res://art/world/fx/") + key.trim_prefix("@") + ".png"
		mat.set_shader_parameter("f0", load(path))
		mat.set_shader_parameter("energy", 1.55)
		_materials[key] = mat
	var material: ShaderMaterial = _materials[key]
	var s := WorldScale.sprite(material.get_shader_parameter("f0"))
	s.offset = Vector2.ZERO
	s.material_override = material
	s.modulate = tint
	s.flip_h = flip
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.hide()
	add_child(s)
	return s


## A moving sprite with a parabolic arc. Fade on the source texel grid.
func _fly(key: String, origin: Vector3, end: Vector3, duration: float, arc := 0.0,
		delay := 0.0, tint := Color.WHITE, flip := false, size := 1.0) -> void:
	var s := _card(key, tint, flip)
	s.pixel_size *= size
	s.position = origin
	s.reset_physics_interpolation()
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if delay > 0.0:
		t.tween_interval(delay)
		t.tween_callback(s.show)
	else:
		s.show()
	t.tween_method(func(u: float):
		s.position = origin.lerp(end, u) + Vector3.UP * (4.0 * arc * u * (1.0 - u))
		s.modulate.a = 1.0 - smoothstep(0.72, 1.0, u)
	, 0.0, 1.0, duration)
	t.tween_callback(s.queue_free)


func _burst(at: Vector3, tint: Color, water := false) -> void:
	for i in 10:
		var ray := Vector3(cos(i * 2.4), sin(i * 2.4), 0.0)
		var finish := at + ray * (0.42 + 0.045 * i)
		var tex := "@splash_%d" % (i % 3) if water else ("@ember_a" if i % 2 else "@ember_b")
		_fly(tex, at, finish, 0.16 + i * 0.012, 0.08, 0, tint)


func launch(s: BattleFighter, target: BattleFighter, move: String, missed: bool, flight: float) -> void:
	var d := s.forward
	var start := s.position + d * 0.52 + Vector3.UP * (0.65 if s.species == "tinclaw" else 0.9) + FRONT
	var end := target.position - d * 0.24 + Vector3.UP * 0.59 + FRONT
	if missed:
		end += Vector3.UP * 1.06 + d * 0.45
	match move:
		"hold_fast", "shell_up":
			var foot := s.position + FRONT + Vector3.UP * 0.05
			var shell := move == "shell_up"
			var tint := SEA if shell else WARM
			_fly("ward", foot, foot + Vector3.UP * 0.24, 0.43, 0.0, 0.0, tint, s.flip_h, 1.2)
			if shell:
				_fly("shards", foot + d * 0.38, foot + d * 0.53 + Vector3.UP * 0.82, 0.38, 0.1)
			for i in 8:
				var p := foot + Vector3.RIGHT * ((i - 3.5) * 0.21)
				_fly("@dust", p, p + Vector3.UP * (0.65 + 0.12 * (i % 3)), 0.4, 0, 0.02 * (i % 3), tint)
			_glow(foot, foot + Vector3.UP * 0.44, tint, 1.0, 0.26)
		"low_growl", "mourning_cry":
			var bird := move == "mourning_cry"
			var tint := SEA if bird else VOICE
			_fly("cry", start, end, flight, 0.3 if bird else -0.14, 0, tint, s.flip_h)
			_fly("cry", start, end, flight, 0.18 if bird else -0.08, 0.095, tint, s.flip_h, 0.6)
			if bird:
				_fly("feather", start, end + Vector3.DOWN * 0.47, 0.59, 0.35)
			_glow(start, end, tint, 0.85, flight)
		"ember_flick", "brine_spray", "gust":
			var fire := move == "ember_flick"
			var gust := move == "gust"
			var tint := WARM if fire else SEA
			var arc := 0.27 if fire else (0.06 if gust else 0.18)
			var key := "fire" if fire else ("wind" if gust else "brine")
			_fly(key, start, end, flight, arc, 0.0, Color.WHITE, s.flip_h)
			for i in 8:
				var tex := "@ember_b" if fire else ("@dust" if gust else "@splash_%d" % (i % 3))
				var spread := Vector3.UP * (i % 4 - 1.5) * 0.085
				_fly(tex, start + spread, end + spread, flight, arc + 0.05 * (i % 3), i * 0.014, tint)
			_glow(start, end, tint, 1.45 if fire else 1.15, flight)


func impact(s: BattleFighter, move: String) -> void:
	var p := s.position + s.forward * 0.39 + Vector3.UP * 0.52 + FRONT
	var cool := move in ["gust", "brine_spray", "pinch"]
	var tint := SEA if cool else WARM
	if move == "burn":
		p = s.position + Vector3.UP * 0.3 + FRONT
		_fly("fire", p, p + Vector3.UP * 0.46, 0.26, 0, 0, WARM, false, 0.5)
	else:
		_fly("hit", p, p + Vector3.UP * 0.08, 0.13, 0, 0, tint, false, 0.75)
		if move == "pinch" or move == "lunge":
			_fly("cut", p + Vector3.DOWN * 0.13, p + Vector3.UP * 0.27, 0.17, 0, 0, tint, not s.flip_h)
		elif move == "peck" or move == "gust":
			_fly("feather", p, p - s.forward * 0.48 + Vector3.DOWN * 0.37, 0.46, 0.32)
		_burst(p, tint, move == "brine_spray")
	_glow(p, p, tint, 1.05, 0.07)
