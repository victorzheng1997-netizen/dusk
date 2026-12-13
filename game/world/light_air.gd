extends MeshInstance3D
## Keep shafts on the actual fixtures. Their visibility, colour and flicker
## follow the story, including the cut to night and the five o'clock sunrise.
const BEAM := preload("res://world/shaders/light_air.gdshader")
const PANES := ["WestWindow", "EastWindow", "Dormer", "NorthWindow", "BackWindow",
	"Rain", "Sea", "Window", "Rose", "Glass-1", "Glass1"]

var lamp: OmniLight3D
var material := ShaderMaterial.new()
var window := false
var dust: GPUParticles3D
var _last_color := Color.BLACK
var _last_energy := -1.0


static func dress(room: Harbour) -> void:
	var outside := room.map_id in ["harbour", "marsh", "cannery", "churchyard", "last_bus", "city_walk"]
	for light in room.get_node("Lights").get_children():
		if not light is OmniLight3D:
			continue
		if outside:
			# Exclude facade lights, grave candles and actor fills.
			if not _street_lamp(room.map_id, light.name):
				continue
		elif not light.name in PANES:
			continue
		var air := new()
		air.setup(light, not outside)
		light.add_child(air)


static func _street_lamp(id: String, fixture: String) -> bool:
	match id:
		"harbour": return fixture in ["LampWestLight", "LampEastLight", "LandingLight", "LampGateLight", "PathLantern"]
		"city_walk": return fixture.begins_with("Lamp")
		"marsh", "cannery": return true # All stationary omni lights here are posts.
		_: return fixture.begins_with("Post") or fixture == "Stop"


func setup(fixture: OmniLight3D, through_glass: bool) -> void:
	lamp = fixture
	window = through_glass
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
	visible = preset != "low"
	set_process(visible)
	if window and preset == "high" and not dust:
		_dust()
	if dust:
		dust.emitting = preset == "high"
		dust.visible = dust.emitting
	var samples := 8 if window else 5
	material.set_shader_parameter("steps", samples if preset == "high" else samples - 2)
	_last_energy = -1.0
	_process(0.0)


func _process(_delta: float) -> void:
	if lamp.light_color == _last_color and lamp.light_energy == _last_energy:
		return
	_last_energy = lamp.light_energy
	_last_color = lamp.light_color
	var c := lamp.light_color.srgb_to_linear()
	var power := lamp.light_energy * (0.023 if window else 0.049)
	material.set_shader_parameter("radiance", Vector3(c.r, c.g, c.b) * power)

	if dust:
		dust.visible = dust.emitting and power > 0.001
		dust.process_material.color = Color(c.r, c.g, c.b) * minf(1.0, power * 10.0)


## Drift in the same direction as the beam. Reuse the quay's painted fleck.
func _dust() -> void:
	dust = preload("res://world/air_particles.gd").create({
		"name": "WindowDust",
		"pos": Vector3(0.31, -0.42, 0.72) - position,
		"amount": 15,
		"life": 7.0,
		"box": Vector3(0.55, 0.46, 0.48),
		"dir": Vector3(0.43, -0.58, 1.0),
		"spread": 24.0,
		"speed": Vector2(0.09, 0.24),
		"frames": [preload("res://art/world/fx/dust.png")],
		"color": Color.WHITE,
	})
	add_child(dust)
