extends MeshInstance3D
## Keep shafts on the actual fixtures. Their visibility, colour and flicker
## follow the story, including the cut to night and the five o'clock sunrise.
const BEAM := preload("res://world/shaders/light_air.gdshader")
const PANES := ["WestWindow", "EastWindow", "Dormer", "NorthWindow", "BackWindow",
	"Rain", "Sea", "Window", "Rose", "Glass-1", "Glass1"]

var lamp: OmniLight3D
var material := ShaderMaterial.new()
var window := false
var intensity := 0.0
var dust: GPUParticles3D
var bounce: OmniLight3D
## 0 to 1. A close-up fades the shaft so a face inside it is not washed out.
var dim := 1.0:
	set(v):
		dim = v
		_last_energy = -1.0
var _preset := "high"
var _last_color := Color.BLACK
var _last_energy := -1.0


static func dress(room: Harbour) -> void:
	dress_lights(room.get_node("Lights"), room.map_id, not ChapterTwo.active(Game.state))


static func dress_lights(lights: Node, place: String, enhanced := true) -> void:
	var outside := place in ["harbour", "marsh", "cannery", "churchyard", "last_bus", "city_walk"]
	for light in lights.get_children():
		if not light is OmniLight3D:
			continue
		if outside:
			# Exclude facade lights, grave candles and actor fills.
			if not _street_lamp(place, light.name):
				continue
		elif not light.name in PANES:
			continue
		var air := new()
		air.setup(light, not outside)
		if enhanced:
			air.intensity = 0.035 if air.window else 0.069
			air.material.set_shader_parameter("leaded", air.window and place not in ["city_flat", "laundry_row"])
		light.add_child(air)


static func _street_lamp(id: String, fixture: String) -> bool:
	return HarbourLayout.street_lamp(id, fixture)


func setup(fixture: OmniLight3D, through_glass: bool) -> void:
	lamp = fixture
	window = through_glass
	intensity = 0.023 if window else 0.049
	name = "LightAir"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := BoxMesh.new()
	var height := HarbourLayout.LAMP_HEAD if lamp.name == "PathLantern" else lamp.position.y
	if window:
		box.size = Vector3(4.0, height + 1.0, 5.3)
		position = Vector3(1.0, 0.45 - height * 0.5, 2.05)
	else:
		box.size = Vector3(3.8, height + 0.5, 3.8)
		position.y = 0.15 - height * 0.5
	mesh = box
	material.shader = BEAM
	material.set_shader_parameter("extent", box.size * 0.5)
	material.set_shader_parameter("source", -position)
	material.set_shader_parameter("window", window)
	material_override = material


func _ready() -> void:
	quality(Game.options.graphics)


func quality(preset: String) -> void:
	_preset = preset
	var active := preset != "low"
	set_process(active)
	var full := preset in ["high", "max"]
	var maximum := preset == "max"
	if maximum and not bounce:
		bounce = OmniLight3D.new()
		bounce.name = "Bounce"
		bounce.position = Vector3(0.12, -mesh.size.y * 0.5 + 0.75, 0.15)
		bounce.omni_range = 3.8 if window else 3.1
		bounce.light_specular = 0.15
		bounce.light_volumetric_fog_energy = 0.25
		add_child(bounce)
	if bounce:
		bounce.visible = maximum
	if (window and full or maximum) and not dust:
		_dust()
	if dust:
		var count := 40 if maximum and window else 15
		if dust.amount != count:
			dust.amount = count
		dust.emitting = full if window else maximum
		dust.visible = dust.emitting
	var samples := 8 if window else 5
	if preset == "max":
		samples *= 2
	material.set_shader_parameter("steps", samples if full else samples - 2)
	_last_energy = -1.0
	if active:
		_process(0.0)
	else:
		visible = false


func _process(_delta: float) -> void:
	if lamp.light_color == _last_color and lamp.light_energy == _last_energy:
		return
	_last_energy = lamp.light_energy
	_last_color = lamp.light_color
	var c := lamp.light_color.srgb_to_linear()
	var power := lamp.light_energy * intensity * dim
	if _preset == "max":
		bounce.light_color = lamp.light_color
		bounce.light_energy = minf(lamp.light_energy * 0.23, 1.1) * dim
		power *= 2.35 if window else 1.85
	visible = _preset != "low" and power > 0.0001
	material.set_shader_parameter("radiance", Vector3(c.r, c.g, c.b) * power)

	if dust:
		dust.visible = dust.emitting and power > 0.001
		dust.process_material.color = Color(c.r, c.g, c.b) * minf(1.0, power * 10.0)


## Drift in the same direction as the beam. Reuse the quay's painted fleck.
func _dust() -> void:
	dust = preload("res://world/air_particles.gd").create({
		"name": "WindowDust" if window else "LampDust",
		"pos": (Vector3(0.31, -0.42, 0.72) if window else Vector3(0, -1.65, 0)) - position,
		"amount": 15,
		"life": 7.0,
		"box": Vector3(0.55, 0.46, 0.48),
		"dir": Vector3(0.43, -0.58, 1.0) if window else Vector3(0.65, 1, 0.2),
		"spread": 24.0,
		"speed": Vector2(0.09, 0.24),
		"frames": [preload("res://art/world/fx/dust.png")],
		"color": Color.WHITE,
	})
	add_child(dust)
