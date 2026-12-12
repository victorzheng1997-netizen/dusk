extends Node
## An unplayed copy of the quay at high tide. No dialogue, save hooks or input.
## Keep the stage's resources private wherever they differ from gameplay.

const HARBOUR := preload("res://maps/harbour.tscn")
const TIDE := -0.46
const YAW := -82.5
const MOON_X := -9.0
var harbour: Harbour
var _water: ShaderMaterial
var _flame: FlickerLight
var _clock := 0.0
var _capture_end := 0
var _voice: AudioStreamPlayer
var _tide: AudioStreamPlayer


func _ready() -> void:
	if not Engine.get_write_movie_path().is_empty():
		_capture_end = OS.get_environment("DUSK_CAPTURE_FRAMES").to_int()
	harbour = HARBOUR.instantiate()
	harbour.run_dialogue = false
	add_child(harbour)
	harbour.set_process(false)
	harbour.set_physics_process(false)
	for actor in [harbour.rook, harbour.wick]:
		actor.set_physics_process(false)
		actor.pose_facing = "right"
	harbour.rook.position = Vector3(4.08, -0.04, 12.65)
	harbour.rook.set_pose("sit")
	harbour.wick.position = Vector3(3.36, -0.04, 13.54)
	_flame = harbour.get_node("Wick/Flame")
	_sit("sit")
	_frame_pier()
	_high_tide()
	harbour.reset_physics_interpolation()
	_tide = _play(HarbourSound.WATER, &"Ambience", -11.0, true)
	_voice = _play(HarbourSound.MEMORY, &"Music", -8.0, false)


func _frame_pier() -> void:
	var rig := harbour.get_node("CameraRig") as CameraRig
	rig.set_physics_process(false)
	rig.position = Vector3(4.4, 0.69, 14.34)
	rig.rotation_degrees.y = YAW
	var cam := rig.get_node("Camera") as Camera3D
	cam.fov = 26.0
	cam.rotation_degrees.x = -2.3
	cam.position = cam.transform.basis.z * 7.5
	var lens := cam.attributes as CameraAttributesPractical
	lens.dof_blur_near_distance = 5.3
	lens.dof_blur_near_transition = 1.6
	lens.dof_blur_far_distance = 9.0
	lens.dof_blur_far_transition = 18.0
	lens.dof_blur_amount = 0.025
	var sky := cam.get_node("Sky")
	sky.get_node("Flat").position.y = 21.0
	sky.get_node("Moon").position = Vector3(MOON_X, 16, -99.5)
	sky.get_node("Clouds").position.y = 14
	var tower := sky.get_node("Lighthouse") as MeshInstance3D
	tower.scale = Vector3.ONE * 0.51
	tower.position = Vector3(1.1, 6.2, -98.5)
	# Rocks break the waterline at the foot of the lighthouse.
	var ledge := cam.global_position - rig.basis.z * 46.0 + rig.basis.x * 0.78
	for p in [Vector3(-1.76, 0.8, 0), Vector3(1.57, 1.0, 0), Vector3(0, 1.6, 0.4),
			Vector3(-0.98, 1.26, 0.7), Vector3(0.92, 1.12, 0.82)]:
		var rock := WorldScale.sprite(preload("res://art/world/props/rock_small.png"))
		rock.pixel_size *= p.y * 1.8
		rock.flip_h = p.x > 0
		rock.position = ledge + rig.basis.x * p.x + rig.basis.z * p.z
		rock.position.y = TIDE - 0.25
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		harbour.add_child(rock)
	harbour.get_node("World/Post4").position.y -= 0.57
	harbour.get_node("World/Post9").position.y -= 0.55
	harbour.get_node("Props/Dressing/FgPostEast").hide()
	var fill := harbour.get_node("Rook/Fill") as OmniLight3D
	fill.position = rig.basis.z * 2.0 + Vector3.UP * 1.35
	fill.light_energy = 2.8
	Game.options.apply_graphics(harbour)


func _high_tide() -> void:
	var sea := harbour.get_node("World/Water") as MeshInstance3D
	sea.position = Vector3(22, TIDE, 27.6)
	sea.mesh = sea.mesh.duplicate()
	sea.mesh.size = Vector2(106, 50)
	_water = sea.material_override.duplicate()
	_water.shader = preload("res://world/shaders/title_water.gdshader")
	sea.material_override = _water
	_water.set_shader_parameter("water_y", TIDE)
	_water.set_shader_parameter("moon_offset_x", MOON_X / 99.5)
	_water.set_shader_parameter("moon_strength", 1.05)
	_water.set_shader_parameter("title_flame", _flame.global_position)
	var mist := harbour.get_node("Fx/Mist") as GPUParticles3D
	mist.position = Vector3(26, TIDE + 0.24, 9)
	mist.rotation_degrees.y = YAW
	mist.preprocess = 5


func _sit(frame: String) -> void:
	harbour.wick.set_pose(frame)
	var sparks := harbour.get_node("Wick/Embers") as GPUParticles3D
	sparks.position = sparks.position.rotated(Vector3.UP, deg_to_rad(YAW))
	_flame.position = sparks.position + Vector3.UP * 0.04
	_flame.base_energy = 0.21
	if _water:
		_water.set_shader_parameter("title_flame", _flame.global_position)


func _process(delta: float) -> void:
	if _capture_end > 0 and Engine.get_process_frames() >= _capture_end:
		stop_audio()
		set_process(false)
		return
	_clock += delta
	var blink := fmod(_clock, 6.75)
	var pose := "sit_blink" if blink > 3.3 and blink < 3.46 else ("sit_breathe" if fmod(_clock, 2.25) > 1.46 else "sit")
	if harbour.wick.pose != pose:
		_sit(pose)
	_water.set_shader_parameter("flame_energy", _flame.light_energy)


func _play(stream: AudioStream, bus: StringName, gain: float, looped: bool) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	var cue := stream.duplicate() as AudioStreamOggVorbis
	cue.loop = looped
	player.stream = cue
	player.volume_db = -48.0
	add_child(player)
	player.play()
	create_tween().tween_property(player, "volume_db", gain, 0.9).set_trans(Tween.TRANS_SINE)
	return player


func stop_audio() -> void:
	_tide.stop()
	_voice.stop()


func fade_out(duration: float) -> void:
	for player in [_tide, _voice]:
		create_tween().tween_property(player, "volume_db", -55.0, duration).set_trans(Tween.TRANS_SINE)


## Keep the camera low enough that the bearer stays above the frame.
## The light moving over the wet posts, then nothing, is all Tobias saw.
func last_light() -> void:
	set_process(false)
	harbour.rook.hide()
	harbour.wick.hide()
	harbour.get_node("Props").hide()
	harbour.get_node("Lights").hide()
	harbour.get_node("Npcs").hide()
	_tide.volume_db = -7
	var rig := harbour.get_node("CameraRig") as CameraRig
	rig.position = Vector3(3.32, -0.39, 12.25)
	rig.rotation_degrees.y = -82
	var camera := rig.get_node("Camera") as Camera3D
	camera.rotation_degrees.x = -9
	camera.position = camera.basis.z * 6.8
	camera.fov = 25
	camera.get_node("Sky").hide()
	var lantern := OmniLight3D.new()
	lantern.light_color = Color("#FFAB50")
	lantern.omni_range = 4.1
	lantern.light_energy = 5.0
	lantern.light_volumetric_fog_energy = 3.5
	harbour.add_child(lantern)
	var world := harbour.get_node("Environment") as WorldEnvironment
	world.environment = world.environment.duplicate()
	world.environment.ambient_light_energy = 0.42
	world.environment.volumetric_fog_density = 0.028
	_water.set_shader_parameter("reflect_count", 0)
	_water.set_shader_parameter("moon_strength", 0.25)
	_water.set_shader_parameter("flame_energy", 1.35)
	var sound := HarbourFoley.new()
	add_child(sound)
	# Only the bottom of the lamp passes the top of the frame.
	var glass := WorldScale.sprite(preload("res://art/world/props/cottage_lamp.png"))
	glass.position.y = -0.30
	var flame := ShaderMaterial.new()
	flame.shader = preload("res://world/shaders/sway.gdshader")
	flame.set_shader_parameter("tex", glass.texture)
	flame.set_shader_parameter("amp_px", 0.0)
	flame.set_shader_parameter("glass", true)
	flame.set_shader_parameter("self_glow", 2.5)
	glass.material_override = flame
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern.add_child(glass)
	var walk := func(t: float):
		lantern.position = Vector3(2.87, 0.73 + 0.055*sin(t*11), 9.42 + 1.11*t)
		_water.set_shader_parameter("title_flame", lantern.position)
	walk.call(0.0)
	harbour.reset_physics_interpolation()
	var moment := create_tween()
	moment.tween_method(walk, 0.0, 3.42, 3.42)
	moment.tween_callback(sound.play_cue.bind("timber"))
	moment.tween_interval(0.17)
	moment.tween_callback(glass.hide)
	moment.tween_property(lantern, "position:y", -0.61, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	moment.parallel().tween_property(lantern, "light_energy", 0.0, 0.15)
	moment.parallel().tween_method(func(v: float): _water.set_shader_parameter("flame_energy", v), 1.35, 0.0, 0.16)
	moment.tween_interval(1.18)
	moment.tween_property(_tide, "volume_db", -55.0, 0.6)
