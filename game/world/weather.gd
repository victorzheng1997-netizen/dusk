class_name Weather
extends Node3D
## Rain on the harbour: streaks round the camera, splashes on the quay,
## ripples on the water, and wet, glossier stone. Off by default;
## --dev-weather=rain turns it on. Children Rain, Splashes and Ripples are
## built by build_harbour.gd.

const WET_ROUGHNESS := 0.5

var raining := false
var _dry := {}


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
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m == null or not m.uv1_triplanar:
			continue
		if on and not _dry.has(m):
			_dry[m] = m.roughness
			m.roughness *= WET_ROUGHNESS
		elif not on and _dry.has(m):
			m.roughness = _dry[m]
	if not on:
		_dry.clear()
