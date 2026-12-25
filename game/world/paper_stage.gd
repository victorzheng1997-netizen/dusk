extends "res://world/paper_fixtures.gd"
## Cutaway sets for The Paper Trail. The office and its save coordinates
## stay in place. A second camera sees only the set beyond the map.
const Knew := preload("res://world/knew_stage.gd")
## Seconds Kit takes to reach the carrier.
const KIT_WALK := 0.6
var lens: Camera3D
var current := ""
var actors := {}
var shadows := {}
var cast: Node3D
var elapsed := 0.0
var lowered := false
var patient: Node3D
var barrier: Node3D
var hinge: Node3D
var approach: Tween
var ward: Sprite3D


func _ready() -> void:
	position = Vector3(64, 0, 0)
	set_process(false)


func cut(cue: String) -> void:
	if cue == current:
		return
	current = cue
	lowered = false
	actors.clear()
	shadows.clear()
	if scenery:
		scenery.free()
	scenery = Node3D.new()
	add_child(scenery)
	cast = Node3D.new()
	scenery.add_child(cast)
	lens = Camera3D.new()
	lens.environment = get_world_3d().environment.duplicate()
	lens.far = 46
	scenery.add_child(lens)
	elapsed = 0.0
	if cue == "works_gate":
		_works()
	else:
		_marsh(cue)
	lens.make_current()
	set_process(true)


func _frame(aim: Vector3, pitch := 25.0, fov := 20.0, yaw := 0.0) -> void:
	lens.rotation_degrees = Vector3(-pitch, yaw, 0)
	lens.position = aim + lens.basis.z * 16.0
	lens.fov = fov
	var focus := CameraAttributesPractical.new()
	focus.dof_blur_far_enabled = Game.options.graphics != "low"
	focus.dof_blur_near_enabled = focus.dof_blur_far_enabled
	focus.dof_blur_far_distance = 17.8
	focus.dof_blur_far_transition = 5.2
	focus.dof_blur_near_distance = 13.6
	focus.dof_blur_near_transition = 3.7
	focus.dof_blur_amount = 0.053
	lens.attributes = focus
	lens.reset_physics_interpolation()


func _person(id: String, x: float, z: float, left := false, frame := "idle_right_0") -> Sprite3D:
	var sprite := _prop("chars/" + id + "/" + frame, x, -0.125, z, left)
	sprite.layers = 1 | Walker.CHAR_LAYER
	sprite.material_override = Walker.actor_material(sprite.texture, id == "wick")
	actors[id] = sprite
	sprite.reparent(cast,false)
	var shadow := _floor_art("fx/shadow_person" if id in ["rook","kit","driver"] else "fx/shadow_creature", x, z)
	shadows[id] = shadow
	shadow.reparent(cast,false)
	if id == "wick":
		var pixel: Vector2 = Follower.POSE_FLAMES.get(frame.trim_prefix("pose_"), Follower.FLAME_TEXELS.right[0])
		sprite.material_override.set_shader_parameter("flame_texel", pixel + Vector2(0.5, 0.5))
		var light := _light(Vector3(x + (0.53 if left else -0.53), 0.4, z), "ff9949", 0.46, 1.9, true)
		light.light_cull_mask = 1
		light.reparent(cast,false)
	return sprite


func _pose(id: String, frame: String) -> void:
	if not actors.has(id):
		return
	var sprite: Sprite3D = actors[id]
	var tex := _tex("chars/" + id + "/" + frame)
	if sprite.texture == tex:
		return
	sprite.texture = tex
	sprite.material_override.set_shader_parameter("tex", tex)
	if id == "wick":
		sprite.material_override.set_shader_parameter("flame_texel", Follower.POSE_FLAMES[frame.trim_prefix("pose_")] + Vector2(0.5, 0.5))


func _process(delta: float) -> void:
	elapsed += delta
	if not lowered and current != "road":
		var t := fmod(elapsed, 4.6)
		_pose("wick", "pose_sit_blink" if t < 0.12 else ("pose_sit_breathe" if t < 2.2 else "pose_sit"))


func _works() -> void:
	_box(Vector3(0,-0.15,0),Vector3(20,0.3,15),"cobbles_wet","afb9cf")
	_box(Vector3(0,2,-3.04),Vector3(20,4,0.4),"stone_wall","97a0bc")
	_prop("cannery_gate",1.22,0,-2.73)
	_prop("room_crates",-3.92,0,-1.35)
	_prop("cannery_tins",-3.93,1.5,-1.29)
	_prop("room_barrel",3.83,0,-1.48)
	_prop("cannery_pulley",3.64,1.54,-2.58)
	_prop("fg_net_hanging",-4.8,0,2.6)
	_prop("fg_post_rope",4.44,0,2.9)
	for x in [-0.85,3.21]:
		_prop("lantern_hanging",x,1.63,-2.46).shaded = false
		_air(_light(Vector3(x,2.04,-2.14),"ffb764",4.7,6.2,true),false)
	_floor_art("props/puddle_a",1,1.08)
	_floor_art("props/puddle_b",-2.1,1.5)
	_person("rook",0.71,-0.15)
	_person("kit",1.95,-0.58,true,"pose_key")
	_person("wick",-0.39,0.05,false,"pose_sit")
	ward = _prop("cannery_window",-1.97,0.78,-2.61)
	_frame(Vector3(-0.29,0.59,0.48),19,20)


func _marsh(cue: String) -> void:
	var pen := cue == "pen"
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color("#697c81")
	lens.environment.ambient_light_color = Color("#a7bed5")
	lens.environment.ambient_light_energy = 1.03
	lens.environment.fog_enabled = true
	lens.environment.fog_density = 0.0025
	lens.environment.fog_light_color = Color("#87a1bb")
	lens.environment.fog_sky_affect = 0
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-31,-53,0)
	sun.light_energy = 1.28
	sun.light_color = Color("#ffdfaf")
	sun.shadow_enabled = Game.options.graphics != "low"
	sun.directional_shadow_max_distance = 35
	scenery.add_child(sun)
	_box(Vector3(0,-0.31,0),Vector3(35,0.53,35),"grass_v2","c9cbac")
	_box(Vector3(0,-0.12,0),Vector3(22,0.24,4.25),"decking" if pen else "cobbles_wet","cca98b" if pen else "c0b3a8")
	for x in [-8.0,-4.0,0.0,4.0,8.0]:
		_prop("marsh_willow",x,0,-10.0,x < 0).scale *= 1.55
	for x in [-7.5,-4.1,2.62,6.5]:
		_prop("marsh_willow",x,0,-6.4,x > 0)
	for i in 17:
		_prop(["marsh_sedge","bush","gorse","marsh_reed_a"][i%4],i-8,0,-3.58-0.31*(i%3))
		_prop("marsh_sedge" if i%2 else "flowers_a",i-8,0,2.54+0.25*(i%3))
	for x in [-4.15,4.3]:
		_prop("marsh_reed_a",x,0,3.25,x > 0)
		_prop("marsh_reed_b",x*0.83,0,3.49)
	_prop("marsh_marker",-3.35,0,-2.28)
	_person("rook",-1.47,0.25)
	_person("wick",-2.61,0.62,false,"pose_sit" if pen else "pose_listen")
	if pen:
		_box(Vector3(3.75,1.66,-2.86),Vector3(3.95,3.32,1.34),"office_boards","72878b")
		_prop("inn_keys",2.39,1.52,-2.09)
		_prop("cannery_window",4.41,1,-2.09)
		_box(Vector3(1.92,1.57,-2.01),Vector3(0.25,3.14,0.26))
		_prop("lantern_hanging",1.95,1.97,-1.86).shaded = false
		_air(_light(Vector3(1.95,2.32,-1.65),"ffbe66",2.8,5.2,true),false)
		for i in 6:
			_prop("fence",i*2-5,0,-1.83)
		_prop("room_sack",3.57,0,-1.07)
		_prop("room_crates",-3.93,0,-1.03)
		_person("kit",1.97,-0.41,true,"pose_unlock")
		_carrier()
		patient = Node3D.new()
		scenery.add_child(patient)
		var pup := _person("w42",0.89,0.58,false,"pose_tug")
		for n in [pup,shadows.w42]:
			n.reparent(patient,false)
		barrier = Node3D.new()
		scenery.add_child(barrier)
		for x in [0.05,0.43,0.81,1.19,1.57]:
			_box(Vector3(x,0.48,0.76),Vector3(0.043,0.96,0.05),"rock","414755").reparent(barrier,false)
		for y in [0.1,0.95]:
			_box(Vector3(0.81,y,0.76),Vector3(1.68,0.075,0.08),"planks","906342").reparent(barrier,false)
		_frame(Vector3(0,0.03,0.89),24,19, -6)
	else:
		_van()
		_floor_art("props/puddle_b",-0.8,1.32)
		_person("kit",-2.89,-0.84)
		_person("driver",2.22,0.47,true)
		_frame(Vector3(0,0.07,0.68),23,23,-13)


# Separate the painted slatted door at the hinge. It swings across W42
# only once his tail is inside, even when the player advances quickly.
func _carrier() -> void:
	var body := _prop("travel_carrier",-0.56,0,-0.52)
	body.region_enabled = true
	body.region_rect = Rect2(0,0,53,72)
	body.offset = Vector2(-13.5,36)
	hinge = Node3D.new()
	scenery.add_child(hinge)
	hinge.position = Vector3(-0.36,0.13,-0.27)
	var door := _prop("travel_carrier",0,0,0)
	door.reparent(hinge,false)
	door.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	door.double_sided = true
	door.region_enabled = true
	door.region_rect = Rect2(53,0,27,72)
	door.offset = Vector2(13.5,36)
	door.scale = Vector3(2.42,0.92,1.0)
	hinge.rotation.y = -1.24


func _exit_van() -> void:
	actors.driver.hide()
	shadows.driver.hide()
	actors.kit.hide()
	shadows.kit.hide()
	var move := van.create_tween()
	move.tween_property(van,"position:x",-11.0,2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _approach(target: Vector3, seconds: float) -> void:
	if approach and approach.is_valid():
		approach.kill()
	approach = patient.create_tween()
	approach.tween_property(patient, "position", target, seconds).set_trans(Tween.TRANS_SINE)


func direct(cue: String) -> void:
	match cue:
		"follow", "departure":
			_exit_van()
		"run":
			_pose("kit","idle_right_0")
			_pose("w42","pose_step")
			_frame(Vector3(-0.09,0.1,0.8),21,16,-4)
			barrier.create_tween().tween_property(barrier,"position:x",1.99,0.67)
		"wait_back":
			_approach(Vector3(-0.72,0,-0.34),1.45)
		"wick_down":
			lowered = true
			_pose("wick","pose_sprawl")
			_approach(Vector3(-0.72,0,-0.34),1.45)
		"carrier":
			_frame(Vector3(-0.64,0.22,0.42),22,13,-4)
			_pose("w42","pose_tug")
			_approach(Vector3(-1.19,0,-0.76),0.66)
		"safe":
			_pose("w42","pose_rest")
			_approach(Vector3(-1.58,0.13,-0.97),0.44)
			approach.parallel().tween_property(actors.w42, "scale", Vector3.ONE * 0.64, 0.44)
			shadows.w42.hide()
			# Kit walks over and shuts the door behind him.
			var kit: Sprite3D = actors.kit
			var to := Vector3(0.27,-0.125,-0.23)
			var shadow_to := Vector3(to.x, shadows.kit.position.y, to.z)
			var walk := kit.create_tween()
			Knew.walk_prop(walk, kit, kit, "kit", to, KIT_WALK)
			walk.tween_callback(_pose.bind("kit", "pose_unlock"))
			walk.tween_property(hinge, "quaternion", Quaternion(Vector3.UP, -PI), 0.48).set_trans(Tween.TRANS_SINE)
			kit.create_tween().tween_property(shadows.kit, "position", shadow_to, KIT_WALK)
		"ward_light":
			actors.kit.hide()
			shadows.kit.hide()
			_frame(Vector3(-1.36,0.9,-0.38),17,17)
			var wave := _prop("chars/kit/pose_wave",-1.97,0.97,-2.42)
			wave.region_enabled = true
			wave.region_rect = Rect2(32,8,64,57)
			wave.offset = Vector2(0,28.5)
			wave.shaded = false
			wave.modulate = Color(0.95,0.81,0.69)
			ward.material_override = ShaderMaterial.new()
			ward.material_override.shader = preload("res://world/shaders/sway.gdshader")
			ward.material_override.set_shader_parameter("tex",ward.texture)
			ward.material_override.set_shader_parameter("amp_px",0.0)
			ward.material_override.set_shader_parameter("glow",_tex("props/cannery_window_glow"))
			ward.material_override.set_shader_parameter("glow_energy",0.11)
			var light := _light(Vector3(-2.82,1.68,-1.99),"ffb963",0,6.7)
			light.create_tween().tween_property(light,"light_energy",2.1,0.28)
