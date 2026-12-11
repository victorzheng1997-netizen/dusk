class_name Atmosphere
extends Node2D
## The dusk grade, drifting fog, water shimmer and lamplight reflections.
## Fog follows the active camera.

@export var grade := Color(0.56, 0.59, 0.74)
@export var fog_density := 0.45
## Water area in tiles, for the shimmer overlay.
@export var water_rect := Rect2i(0, 10, 40, 8)
## World x positions (px) of lights that throw reflections onto the water.
@export var reflections: PackedFloat32Array = []

var _fog_mat: ShaderMaterial


func _ready() -> void:
	var cm := CanvasModulate.new()
	cm.name = "Grade"
	cm.color = grade
	add_child(cm)
	var layer := CanvasLayer.new()
	layer.name = "Fog"
	layer.layer = 1
	add_child(layer)
	var fog := ColorRect.new()
	fog.size = Vector2(320, 180)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog_mat = ShaderMaterial.new()
	_fog_mat.shader = preload("res://world/shaders/fog.gdshader")
	_fog_mat.set_shader_parameter("density", fog_density)
	fog.material = _fog_mat
	layer.add_child(fog)
	_add_water()


func _add_water() -> void:
	var r := Rect2(water_rect.position * 16, water_rect.size * 16)
	var sheen := ColorRect.new()
	sheen.name = "WaterSheen"
	sheen.position = r.position
	sheen.size = r.size
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/shaders/water.gdshader")
	m.set_shader_parameter("size_px", r.size)
	sheen.material = m
	add_child(sheen)
	# Broken lamplight columns on the water, brightest near the quay.
	for x in reflections:
		for i in 9:
			var streak := ColorRect.new()
			var fade := 1.0 - i / 9.0
			streak.color = Color(1.0, 0.7, 0.36, 0.55 * fade)
			streak.size = Vector2(round(10 - i * 0.6 - (i % 2) * 3), 1)
			streak.position = Vector2(round(x - streak.size.x / 2 + ((i % 3) - 1) * 2), r.position.y + 3 + i * 3)
			streak.material = add
			add_child(streak)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and _fog_mat:
		_fog_mat.set_shader_parameter("cam_offset", cam.get_screen_center_position() - Vector2(160, 90))
