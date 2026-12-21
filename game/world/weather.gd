class_name Weather
extends Node3D
## Rain on the harbour: streaks round the camera, splashes on the quay,
## ripples on the water, and wet, glossier stone. Off by default;
## --dev-weather=rain turns it on. Children Rain, Splashes and Ripples are
## built by build_harbour.gd.

const WET_ROUGHNESS := 0.5

var raining := false
var _dry := {}


func quality(maximum: bool) -> void:
	for id in ["Splashes", "Ripples"]:
		var drops := get_node_or_null(id) as GPUParticles3D
		if drops:
			if not drops.has_meta("base_count"):
				drops.set_meta("base_count", drops.amount)
			var count := int(drops.get_meta("base_count")) * (3 if maximum else 1)
			if drops.amount != count:
				drops.amount = count
				drops.emitting = raining


func set_rain(on: bool) -> void:
	raining = on
	for n in ["Rain", "Splashes", "Ripples"]:
		var p := get_node_or_null(n) as GPUParticles3D
		if p:
			p.emitting = on
			p.visible = on
	var world := get_node_or_null("../../World")
	if world == null:
		return
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override
		if m is ShaderMaterial and m.shader == preload("res://world/shaders/wet_stone.gdshader"):
			m.set_shader_parameter("strength", 1.65 if on else 1.0)
			if not _dry.has(m):
				_dry[m] = m.get_shader_parameter("roughness")
			m.set_shader_parameter("roughness", _dry[m] * WET_ROUGHNESS if on else _dry[m])
			continue
		if not (m is StandardMaterial3D and m.uv1_triplanar):
			continue
		if on and not _dry.has(m):
			_dry[m] = m.roughness
			m.roughness *= WET_ROUGHNESS
		elif not on and _dry.has(m):
			m.roughness = _dry[m]
	if not on:
		_dry.clear()
