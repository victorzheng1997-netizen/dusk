extends "res://world/paper_fixtures.gd"
## Walkable Chapter 2 sets. All materials changed for the time of day are
## private to the current map, so returning to an older save keeps its night.

var _day_channel := false
var _door: Array[Node3D] = []


static func dress(room: Harbour) -> void:
	if room.get_node_or_null("World/PaperScenery"):
		return
	var art = new()
	art.name = "PaperScenery"
	room.get_node("World").add_child(art)
	art.scenery = art
	art._build(room)
	art.refresh(room)


func refresh(room: Harbour) -> void:
	if van:
		van.visible = ChapterTwo.van_on_road(Game.state)
	match room.map_id:
		"marsh_road": $LostKey.visible = not Game.state.has_flag("key_found")
		"kennels": $Laundry.visible = not Game.state.has_flag("towels_taken")
		"feed_room": $Delivered.visible = Game.state.has_flag("towels_left")
	if room.map_id == "marsh_pen":
		$BayGate.visible = not Game.state.has_flag("home_next")
		$Carrier.visible = $BayGate.visible


func _build(room: Harbour) -> void:
	var time: String = room.get_meta("paper_time","day")
	var day := time == "day"
	var inside := room.map_id in ["fire_room","fire_flat","barney_home","grace_home", "vale_home","practice","records","feed_room","kit_home","bedroom","cottage","office"]
	_day_channel = day
	if day:
		_daylight(room, inside, Game.state.has_flag("marsh_lead") and not Game.state.has_flag("missing_started"))
	match room.map_id:
		"fire_room": _interview()
		"fire_city": _prop("fingerpost",-5.16,0,3.78,true)
		"fire_flat":
			for z in [0.18, 1.32]:
				_box(Vector3(4.04, 1.14, z), Vector3(0.16, 2.28, 0.1), "planks_quiet", "94593d")
			_box(Vector3(4.04, 2.28, 0.75), Vector3(0.16, 0.12, 1.26), "planks_quiet", "94593d")
			_prop("enamel_bowl",1.92,0,-0.54,true).name = "WaterDish"
			$WaterDish.visible = Game.state.has_flag("fire_waiting") and Game.state.has_flag("missing_invited_wick")
		"barney_home": _barney_home()
		"grace_home": _grace_home()
		"vale_home": _vale_home()
		"practice": _practice()
		"west_road": _west_road()
		"records":
			_records()
			# A raised clerk's platform behind the public counter.
			room.get_node("Npcs/Sam/Sprite").position.y += 0.32
		"kennels": _kennels()
		"marsh_road": _road()
		"marsh_pen": _pen()
		"feed_room": _feed()
		"kit_home": _home(day)
		"cottage": _cottage(room,day)
		"harbour":
			if time != "night":
				room.get_node("Props/Boat").hide()
				room.get_node("Props/Fence").position.x = 12.96
				room.get_node("World/CottageFrontTrim").hide()
				_stall()
				var facade := room.get_node("World/CottageFront") as MeshInstance3D
				var wall := WorldScale.facade_material(_tex("facades/harbour_cottage_b"), _tex("facades/harbour_cottage_b_glow"))
				facade.material_override = _day_facade(wall) if day else wall
				_floor_art("props/cottage_mat",8.78,-4.12)
				_box(Vector3(14.6,-0.05,-6.48),Vector3(1.69,0.13,4.92),"cobbles_wet","ceb990")
				for x in [13.65,15.55]:
					_box(Vector3(x,0.78,-5.26),Vector3(0.18,1.56,0.18),"planks","916240")
					_box(Vector3(x,1.58,-5.26),Vector3(0.29,0.16,0.29),"planks","dbbb8f")
				_prop("backdrops/tree_b",16.47,0,-8.84)
				_prop("backdrops/tree_a",18.53,7,-22.3)
				_prop("backdrops/hill_roofs",12.5,6.85,-24.3)
				_prop("civic_board",-23.35,0,-2.93).scale *= 0.68
				_prop("fingerpost",-23.4,0,0.23,true)
				_prop("kennel_hut",16.46,0,-5.97)
				_prop("wild_iris",15.4,0,-4.45)
				_prop("washing_line",10.26,4,-18.13)
				_floor_art("props/cottage_mat",12.8,-17.96).position.y += 4
				_prop("fingerpost",12.94,0,-4.56)
		"marsh":
			if time != "night":
				for plant in room.get_node("World/Reeds").get_children():
					if absf(plant.position.x + 2.0) < 1.42 and plant.position.z < -6.0:
						plant.hide()
				_prop("fingerpost",-3.24,0,-6.38)
				_prop("wild_iris",-0.69,0,-6.61)
				_box(Vector3(-2,-0.06,-17.44),Vector3(1.74,0.17,23.2),"decking","d1b28e")


static var _water_normals := {}


func _daylight(room: Harbour, indoor: bool, late := false) -> void:
	var world := room.get_node("Environment") as WorldEnvironment
	var sky := room.get_node_or_null("CameraRig/Camera/Sky") as Node3D
	for path in ["Fog","Fx/QuayMist","Fx/Mist"]:
		var mist := room.get_node_or_null(path) as Node3D
		if mist:
			mist.hide()
	if sky:
		sky.hide()
	if world.has_meta("_full_environment"):
		world.environment = world.get_meta("_full_environment")
		world.remove_meta("_full_environment")
	world.environment = world.environment.duplicate()
	var env := world.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1c1926") if indoor else Color("#b6c7c3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b3b5cd") if indoor else Color("#bbcee0")
	env.ambient_light_energy = 0.73 if indoor else 0.91
	env.fog_enabled = not indoor
	env.fog_density = 0.0013
	env.fog_light_color = Color("#b8c9ce")
	env.fog_height = -0.56
	env.fog_height_density = 0.08 if room.map_id in ["harbour", "cannery"] else 0.65
	env.volumetric_fog_density = 0.0007
	env.volumetric_fog_albedo = Color("#b6ae98")
	env.glow_intensity = 0.76
	var sun := room.get_node_or_null("Lights/Moon") as DirectionalLight3D
	if not sun:
		sun = DirectionalLight3D.new()
		sun.name = "Moon"
		room.get_node("Lights").add_child(sun)
	sun.light_color = Color("#ffc581") if late else Color("#ffe3b3")
	sun.light_energy = 0.47 if indoor else (2.08 if late else 2.36)
	sun.basis = Basis.looking_at(Vector3(-0.83 if late else 0.65,-0.48 if late else -0.86,-0.46).normalized())
	if not indoor:
		sun.set_meta("day_exterior", true)
	sun.shadow_enabled = not indoor and Game.options.graphics != "low"
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 54.0
	for lamp in room.get_node("Lights").get_children():
		if lamp is OmniLight3D and lamp.name != "CharFill":
			if indoor and "Window" in lamp.name:
				lamp.light_color = Color("#ffe1a1")
				lamp.light_energy = 3.7
				lamp.omni_range = 6.0
			elif not indoor:
				lamp.hide()
				lamp.light_energy = 0.0
				if lamp is FlickerLight:
					lamp.base_energy = lamp.light_energy
				for pool in lamp.get_children():
					if pool is SpotLight3D:
						pool.hide()
	if not indoor:
		day_exterior(room)
		for node in room.find_children("*", "Node3D", true, false):
			if node.name.begins_with("Moths") or node.name.begins_with("Dust") or (node.name == "Glass" and node.get_parent() is Sprite3D):
				node.hide()
			if node is Npc and node.frames_dir.ends_with("/tobias"):
				node._lighting.set_shader_parameter("cold_lantern", true)
				if node.has_node("Lantern"):
					node.get_node("Lantern").hide()
	Game.options.apply_graphics(room)


static func _day_facade(wall: StandardMaterial3D) -> Material:
	if not wall.emission_texture or not wall.albedo_texture:
		var unlit := wall.duplicate() as StandardMaterial3D
		unlit.emission_enabled = false
		return unlit
	var paint := ShaderMaterial.new()
	paint.shader = SWAY_SHADER
	paint.set_shader_parameter("tex", wall.albedo_texture)
	paint.set_shader_parameter("glow", wall.emission_texture)
	paint.set_shader_parameter("amp_px", 0.0)
	paint.set_shader_parameter("billboard_y", false)
	paint.set_shader_parameter("daylight_panes", true)
	return paint


static func day_exterior(room: Node3D) -> void:
	# Generated marsh lamps share a name. Godot renames their sibling emitters.
	if room.has_node("Lights"):
		for emitter in room.get_node("Lights").get_children():
			if emitter is GPUParticles3D:
				emitter.hide()
				emitter.emitting = false
	for front in room.get_node("World").get_children():
		if front is MeshInstance3D and front.material_override is ShaderMaterial and front.material_override.shader == preload("res://world/shaders/wet_stone.gdshader"):
			front.material_override = front.material_override.duplicate()
			front.material_override.set_shader_parameter("strength", 0.0)
		if front is MeshInstance3D and front.material_override is StandardMaterial3D and front.material_override.emission_enabled:
			front.material_override = _day_facade(front.material_override)
	for sprite in room.find_children("*","Sprite3D",true,false):
		# The hidden Glass overlay leaves the painted amber pane on the post.
		if sprite.texture == preload("res://art/world/props/lamp_post.png"):
			if sprite.name == "Glass":
				sprite.hide()
				continue
			var post := ShaderMaterial.new()
			post.shader = SWAY_SHADER
			post.set_shader_parameter("tex", sprite.texture)
			post.set_shader_parameter("amp_px", 0.0)
			post.set_shader_parameter("day_lamp", true)
			sprite.material_override = post
			continue
		var paint := sprite.material_override as ShaderMaterial
		if not paint or paint.shader != preload("res://world/shaders/sway.gdshader"):
			continue
		if paint.get_shader_parameter("glow_energy") or paint.get_shader_parameter("self_glow"):
			var daytime := paint.duplicate() as ShaderMaterial
			daytime.set_shader_parameter("daylight_panes", paint.get_shader_parameter("glow") != null)
			daytime.set_shader_parameter("glow_energy",0.0)
			daytime.set_shader_parameter("self_glow",0.0)
			# Keep the painted glass lit by the sun instead of the night blackout.
			daytime.set_shader_parameter("glass",false)
			sprite.material_override = daytime
	var water := room.get_node_or_null("World/Water") as MeshInstance3D
	if water and water.material_override is ShaderMaterial:
		water.material_override = water.material_override.duplicate()
		_estuary(water.material_override, room.has_node("World/Moorings"))


static func _estuary(mat: ShaderMaterial, quay := false) -> void:
	mat.set_shader_parameter("day_water", true)
	mat.set_shader_parameter("day_quay", quay)
	mat.set_shader_parameter("albedo", Color("#214c60") if quay else Color("#336572"))
	mat.set_shader_parameter("roughness", 0.78)
	mat.set_shader_parameter("moon_color",Color("#fff1cf"))
	mat.set_shader_parameter("moon_strength",0.0)
	mat.set_shader_parameter("moon_sheen",0.0)
	mat.set_shader_parameter("reflect_count",0)


func _channel(center: Vector3, size: Vector2) -> void:
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	surface.mesh = plane
	surface.position = center
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/shaders/water.gdshader")
	for key in ["normal_a","normal_b"]:
		if not _water_normals.has(key):
			var noise := FastNoiseLite.new()
			noise.seed = 11 if key == "normal_a" else 29
			noise.frequency = 0.018 if key == "normal_a" else 0.032
			var waves := NoiseTexture2D.new()
			waves.width = 256
			waves.height = 256
			waves.seamless = true
			waves.as_normal_map = true
			waves.bump_strength = 6.0
			waves.noise = noise
			_water_normals[key] = waves
		mat.set_shader_parameter(key, _water_normals[key])
	mat.set_shader_parameter("water_y",center.y)
	if _day_channel:
		_estuary(mat)
	else:
		# Keep the original channel lighting on evening and night visits.
		mat.set_shader_parameter("albedo", Color("#437f87"))
		mat.set_shader_parameter("moon_color", Color("#fff1cf"))
		mat.set_shader_parameter("moon_strength", 1.15)
		mat.set_shader_parameter("moon_sheen", 0.25)
	surface.material_override = mat
	surface.name = "Channel"
	surface.set_instance_shader_parameter("fine_swell", Game.options.graphics == "max")
	scenery.add_child(surface)


func _interior(width: float, depth: float, wall: String, color: String, exit_x := 0.0) -> void:
	var far := -depth/2
	var near := depth/2
	_box(Vector3(0,-0.21,0),Vector3(width,0.42,depth),"planks_quiet","d0ae8b").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(0,2.05,far-0.16),Vector3(width+0.56,4.1,0.32),wall,color)
	for side in [-1,1]:
		var edge: float = side*width/2
		_box(Vector3(edge+side*0.14,1.8,0),Vector3(0.28,3.6,depth),wall,color)
		for y in [0.11,1.02,3.52]:
			_box(Vector3(edge,y,0),Vector3(0.16,0.15,depth),"planks","855e4b")
		for z in [far+0.1,0,near-0.2]:
			_box(Vector3(edge,1.85,z),Vector3(0.23,3.7,0.24),"planks","694539")
		var jamb: float = exit_x + side*1.14
		_box(Vector3((edge+jamb)/2,0.22,near),Vector3(absf(edge-jamb),0.44,0.3),"planks","673f36")
		_box(Vector3(jamb,0.42,near),Vector3(0.24,0.84,0.28),"planks","563839")
		_box(Vector3(jamb,0.85,near),Vector3(0.32,0.19,0.35),"planks","a57d4a")
	for y in [0.1,1.02,3.48,3.83]:
		_box(Vector3(0,y,far),Vector3(width,0.14,0.2),"planks","895641")
	for i in 5:
		_box(Vector3(width*(i-2)/4,1.92,far+0.04),Vector3(0.2,3.84,0.24),"planks","734637")
	_floor_art("props/cottage_mat",exit_x,near-0.54)
	_box(Vector3(exit_x,-0.08,near+0.33),Vector3(2.25,0.16,0.7),"step_tread","cdb88a")
	_light(Vector3(exit_x,1.3,near+0.23),"ffe1aa",2.3,4.3)


func _counter(x: float, z: float, width: float) -> void:
	_box(Vector3(x,0.48,z),Vector3(width,0.96,0.85),"inn_panelling","b58869")
	_box(Vector3(x,1,z),Vector3(width+0.16,0.12,1.06),"planks","e7c395")
	_box(Vector3(x,0.11,z+0.43),Vector3(width,0.16,0.09),"office_boards","77533b")
	for side in [-1,1]:
		for rel in [0.17,0.48]:
			_box(Vector3(x+side*width*rel,1.86,z-0.21),Vector3(0.085,1.75,0.11),"planks","79533e")
	_box(Vector3(x,2.68,z-0.21),Vector3(width,0.14,0.17),"planks","936b43")
	_prop("cannery_ledger",x-0.76,1.06,z+0.03)
	_prop("flat_phone",x+width*0.31,1.06,z+0.04)
	_prop("cottage_books",x-width*0.41,1.06,z)
	_lamp(x+width*0.43,1.06,z-0.04,2.0)
	_lamp(x-width*0.38,1.06,z-0.07,0.65)


func _fence(x1: float, x2: float, z: float) -> void:
	var n := maxi(1,roundi((x2-x1)/2))
	for i in n:
		var fence := _prop("fence",lerpf(x1,x2,(i+0.5)/n),0,z)
		fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for x in [x1,x2]:
		_box(Vector3(x,0.61,z),Vector3(0.14,1.22,0.16),"planks","ab8259")


func _bank(x1: int, x2: int, z: float, foreground: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5105 + int(z*100)
	var plants := ["marsh_sedge","marsh_reed_a","wild_iris","marsh_reed_b","gorse","marsh_sedge"]
	for i in range(x1,x2):
		if foreground and ((z < 3.9 and i in [2,3,4,5]) or (z == 3.94 and i in [-8,-7,-5,-4])):
			continue
		# Leave the approach from the east bridge and the battle lane clear of tall reeds.
		if foreground and x2 == 7 and (i >= 5 or i in [-4, -3, -2, -1]):
			continue
		var x := i+rng.randf_range(-0.23,0.23)
		var depth := z + rng.randf_range(-0.19,0.19)
		_prop(plants[rng.randi_range(0,5)],x,0,depth,i%2==0)
		if i%3==0:
			_prop("bank_roots" if i%2 else "bank_shelf",x,-0.35,z+0.18)
		if not foreground and i in [-23,-17,-14,-6,3,9,12,20]:
			var tree := _prop("marsh_willow",x,-0.24,z-0.18,i%2==0)
			tree.scale *= rng.randf_range(0.72,1.29)
			tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _west_road() -> void:
	_yard(14,3.5)
	_washhouse(-0.5,-1.9,9.6)
	_window(-3.2,-1.78,true,1.0,true)
	_window(2.2,-1.78,true,1.0,true)
	_prop("enamel_bowl",-3.1,0,-0.84)
	_prop("fingerpost",6.72,0,0.85)
	_prop("bench",3.55,0,-1.48)
	_prop("wild_iris",4.39,0,-1.55)
	_prop("wild_iris",-5.52,0,-1.56,true)
	_box(Vector3(4.725,0.56,-2.02),Vector3(0.85,1.12,0.38),"stone_wall","b5a594")
	_box(Vector3(6.75,0.56,-2.02),Vector3(0.8,1.12,0.38),"stone_wall","b5a594")
	_box(Vector3(5.75,0.16,-2.05),Vector3(1.2,0.32,0.34),"stone_wall","a89888")
	_prop("rock_small",4.92,0,-1.85)
	_prop("weeds_wall",6.32,0,-1.82)
	_box(Vector3(10,-0.1,2.1),Vector3(6.2,0.2,2.11),"decking","d5b784")


func _barney_home() -> void:
	_interior(10,6,"inn_panelling","e6c292")
	_window(-1.48,-2.8,true,1.0,true)
	_window(1.41,-2.8,true,1.0,true)
	_prop("cottage_dresser",-4,0,-2.55)
	_prop("room_jars",-4,2.2,-2.54)
	_prop("room_herbs",0,2.18,-2.72)
	_table(-3.75,-0.96,2.2)
	_lamp(-4.45,0.83,-1.06,2.8)
	_prop("tea_pair",-3.61,0.83,-0.8)
	_prop("room_plant",2.82,0,-2.52)
	_prop("enamel_bowl",2.55,0,-1.95)
	_box(Vector3(4.08,1.17,-2.49),Vector3(1.32,2.34,1.0),"whitewash","aecdc0")
	_box(Vector3(4.08,1.78,-1.97),Vector3(1.33,0.05,0.04),"planks","485454")
	_box(Vector3(3.58,1.32,-1.92),Vector3(0.07,0.58,0.1),"planks","735043")
	_prop("cottage_note",4.15,1.05,-1.87).name = "ShoppingList"
	if Game.state.has_flag("fire_started"):
		var photo := _prop("barney_photo",4.15,1.08,-1.86)
		photo.name = "PuppyPhoto"
		photo.pixel_size = 0.0025
		photo.visible = Game.state.has_flag("fire_photo")
		var magnet := _prop("pear_magnet",4.15,1.37,-1.83)
		magnet.name = "Pear"
		magnet.visible = photo.visible
		$ShoppingList.visible = not photo.visible
	_floor_art("props/rug_rag",0.48,-0.53,Vector2(2.91,1.58)).name = "BarneyRug"


func _grace_home() -> void:
	_interior(9.2,6,"whitewash","b8cdbe")
	_window(-2.8,-2.8,true,1.1,true)
	_window(-0.6,-2.8,true,1.0,true)
	_prop("cottage_dresser",3.55,0,-2.55)
	_prop("room_plant",2.55,0,-2.51)
	_table(-2.8,-0.81,2.2)
	_lamp(-3.55,0.83,-0.92,2.6)
	_prop("cottage_note",-2.16,0.83,-1.17)
	_prop("flat_phone",-2.9,0.83,-0.94)
	_floor_art("props/rug_rag",0.35,-0.35,Vector2(3.2,1.8))


func _vale_home() -> void:
	_interior(9.2,6,"inn_panelling","dfbe93")
	_window(-1.45,-2.8,true,1.0,true)
	_window(1.45,-2.8,true,1.0,true)
	_prop("cottage_dresser",-3.6,0,-2.55)
	_prop("room_jars",-3.6,2.2,-2.54)
	_prop("room_herbs",0,2.18,-2.72)
	_table(-3.1,-0.96,2.2)
	_lamp(-3.8,0.83,-1.06,2.8)
	_prop("tea_pair",-2.95,0.83,-0.8)
	_prop("cottage_note",-2.35,0.83,-0.82)
	_prop("room_plant",2.95,0,-2.52)
	_prop("enamel_bowl",2.35,0,-1.85)
	_floor_art("props/rug_rag",0.45,-0.55,Vector2(2.6,1.45))


func _practice() -> void:
	_interior(10,6,"whitewash","bdd9ca")
	_window(-1.78,-2.81,true,1.0,true)
	_window(1.78,-2.81,true,1.0,true)
	_prop("archive_shelf",-4,0,-2.54)
	_table(0,-1,3.8)
	_lamp(-1.43,0.83,-1.14,3.1)
	_prop("cottage_note",-0.76,0.83,-0.81)
	_prop("cannery_ledger",1.02,0.83,-0.93)
	_table(4,-2.34,1.9)
	_prop("flat_phone",3.62,0.83,-2.03)
	_light(Vector3(3.61,1.54,-1.85),"ffe1aa",1.45,2.6)
	_prop("room_jars",4.45,0.83,-2.55)
	_prop("room_plant",-4.47,0,-1.98)


func _timber_door(x: float, z: float) -> void:
	_box(Vector3(x,1.19,z),Vector3(1.56,2.38,0.14),"office_boards","604534")
	_box(Vector3(x,1.12,z+0.08),Vector3(1.31,2.24,0.08),"planks_quiet","607b79")
	for y in [0.62,1.66]:
		_box(Vector3(x,y,z+0.135),Vector3(1.03,0.8,0.038),"office_boards","496364")
	_box(Vector3(x+0.48,1.05,z+0.19),Vector3(0.18,0.067,0.12),"planks","ecbd69")


func _records() -> void:
	_interior(14,7.2,"inn_panelling","d5c2aa")
	_window(-1.26,-3.39)
	_window(-4.02,-3.39)
	_timber_door(-5.83,-3.32)
	_floor_art("props/cottage_mat",-5.83,-2.98,Vector2(1.53,0.76))
	_prop("civic_board",-2.42,0,-3.3).scale *= 0.78
	for x in [-4.42,-3.62]:
		_prop("chair_ladder",x,0,-2.95)
	for x in [1.36,3.63,5.84]:
		_prop("archive_shelf",x,0.6,-3.4)
	_prop("county_clock",0,2.12,-3.22).scale *= 0.68
	_counter(2.5,-2.94,3.8)
	_box(Vector3(5.7,0.48,-3.14),Vector3(1.8,0.96,0.89),"inn_panelling","c39871")
	_box(Vector3(5.7,1,-3.14),Vector3(1.95,0.1,1.0),"planks","ebb58a")
	_prop("cottage_books",6.07,1.05,-3.04)
	_prop("cottage_note",5.29,1.05,-2.81)
	_floor_art("props/rug_rag",2.5,-1.22,Vector2(3.8,1.58))
	_floor_art("props/cottage_rug",-2.01,0.44)
	for x in [-6.82,6.82]:
		_prop("sconce",x,1.64,0)
		_light(Vector3(x,2.02,0.14),"ffbf6a",2.4,4.1)
		_prop("room_plant",x,0,2.86)
	_light(Vector3(2.28,2.83,-1.81),"ffdb9a",2.4,4)


func _washhouse(x: float,z: float,width: float) -> void:
	_box(Vector3(x,1.58,z-1.74),Vector3(width,3.16,3.48),"whitewash","cab697")
	_box(Vector3(x,0.29,z),Vector3(width,0.58,0.09),"stone_wall","baa796")
	for side in [-1,1]:
		_box(Vector3(x+(width/2-0.12)*side,1.61,z+0.07),Vector3(0.18,3.22,0.19),"planks","6a5040")
	_box(Vector3(x,3.34,z-1.59),Vector3(width+0.49,0.26,4.34),"slate_roof_v2","839896").rotation.x = 0.23
	_box(Vector3(x,2.87,z+0.47),Vector3(width+0.51,0.18,0.18),"planks","a16e4b")
	_timber_door(x,z+0.13)
	_prop("lantern_hanging",x+0.78,1.85,z+0.29).shaded = false
	_light(Vector3(x+0.78,2.14,z+0.5),"ffbd69",1.34,3.1,true)
	_floor_art("props/cottage_mat",x,z+0.48)


func _yard(w: float, z: float, office := false) -> void:
	_channel(Vector3(0,-0.48,1),Vector2(94,54))
	_box(Vector3(0,-0.42,-1),Vector3(w+0.42,0.8,2*z+2.6),"grass_v2","dcd8b3").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(0,-0.06,0),Vector3(w,0.12,2*z),"cobbles_wet","d9c8ac").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bank(-int(w/2),int(w/2),z+0.18,true)
	_box(Vector3(0,-0.44,-9),Vector3(w+24,0.87,9),"grass_v2","b2b696").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bank(-int(w/2)-5,int(w/2)+5,-6,false)
	for i in range(-14,16,3):
		_prop("marsh_willow",i,0,-11.1,i%2==0)
	# The gate opens onto the path home, across the tidal channel.
	_box(Vector3(-w/2-3,-0.1,2.21),Vector3(6.2,0.2,2.11),"decking","d5b784")
	# Break the straight lip of the bank below the walking surface.
	for i in range(-int(w/2),int(w/2),2):
		_prop("bank_shelf" if i%3 else "bank_roots",i+0.65,-0.45,z+0.33,i%4==0)
	for x in [-w/2,w/2]:
		for i in 3:
			_prop("bank_roots" if i==1 else "bank_shelf",x,-0.44,-2.4+i*1.45,x>0)
		_prop("marsh_lilies",x+signf(x)*0.6,-0.46,z+0.75,x<0)
		_prop("marsh_willow",x,0,-4.6,x>0)
		if not office or x < 0:
			_prop("bush",x,0,-2.9)
		_prop("bollard",x,0,z)
	_floor_art("props/puddle_a",-1.8,1.41)
	_floor_art("props/puddle_b",3.76,0.6)


func _bay(x: float, z: float, w: float, hut: bool, last := false) -> void:
	_box(Vector3(x,1.25,z-2.04),Vector3(w,2.5,0.18),"office_boards","869792")
	_box(Vector3(x,0.034,z-1),Vector3(w,0.068,2),"decking","d0ae87")
	for side in [-1,1]:
		_box(Vector3(x+side*(w/2-0.06),0.85,z-1),Vector3(0.12,1.7,2.04),"planks","a88057")
	if hut:
		_prop("kennel_hut",x,0.08,z-1.45)
	else:
		_prop("inn_keys",x,1.57,z-1.9)
		if last:
			_prop("laundry_folded",x-0.29,0.08,z-1.46)
		elif x < -3:
			_prop("room_barrel",x-0.56,0.08,z-1.46)
			_prop("room_sack",x+0.41,0.08,z-1.24)
		elif x < 0:
			_prop("straw_bales",x-0.24,0.08,z-1.46)
		else:
			_prop("wicker_basket",x-0.52,0.08,z-1.32)
	_prop("enamel_bowl",x+w*0.27,0.08,z-0.45)
	_box(Vector3(x,2.57,z-1.68),Vector3(w+0.03,0.15,1.28),"slate_roof_v2","799090").rotation.x = 0.19
	var panel := Node3D.new()
	panel.position = Vector3(x,0,z)
	add_child(panel)
	if last:
		panel.name = "BayGate"
	for y in [0.14,0.51]:
		_box(Vector3(0,y,0),Vector3(w,0.08,0.1),"planks","b5824a").reparent(panel,false)
	for fraction in [-0.39,-0.23,0.23,0.39]:
		_box(Vector3(w*fraction,0.325,0),Vector3(0.037,0.37,0.055),"rock","47505b").reparent(panel,false)


func _kennels() -> void:
	_yard(18,4,true)
	for i in 3:
		_bay(-7.86+i*1.86,-1.6,1.86,true)
	_washhouse(-0.4,-2.4,4)
	_prop("washing_line",-0.44,2.68,-2.02)
	_prop("laundry_pile",-1.89,0,-2.24).name = "Laundry"
	_prop("wicker_basket",0.98,0,-2.18)
	# The yard's walking surface is y=0. Separate the wood and rug by
	# fractions of a texel so neither hides the boots on a held pose.
	_box(Vector3(5.84,-0.014,-2.4),Vector3(6.27,0.06,3.29),"planks_quiet","ffdbb4")
	_box(Vector3(5.84,1.84,-4.14),Vector3(6.44,3.68,0.28),"whitewash","edd7b4")
	_box(Vector3(2.73,1.65,-2.4),Vector3(0.23,3.3,3.2),"stone_wall","bba499")
	# A return outside the walking boundary, flush with the yard edge.
	_box(Vector3(9.115,1.65,-2.4),Vector3(0.23,3.3,3.2),"stone_wall","bba499")
	_box(Vector3(5.86,3.57,-3.89),Vector3(6.46,0.22,0.44),"planks","724935")
	_window(5.71,-3.89,true,0.12)
	_prop("archive_shelf",8,0.002,-3.52)
	_table(6,-2.62,2.4)
	_prop("cannery_ledger",6,0.83,-2.39)
	_prop("flat_phone",7.03,0.83,-2.49)
	_prop("flat_handset",7.03,1.02,-2.47).name = "DeskReceiver"
	_lamp(5.14,0.83,-2.62,1.35)
	_box(Vector3(3.61,0.53,-3.83),Vector3(1,1.06,0.46),"inn_panelling","c08852")
	_prop("cottage_kettle",3.61,1.06,-3.74)
	_prop("room_herbs",3.64,2.47,-3.76)
	_floor_art("props/rug_rag",6,-1.23).position.y = 0.021
	_fence(-9,9,4.22)
	_prop("fingerpost",-8.86,0,0.13)
	_prop("fern_wall",7.61,0,3.99)
	_prop("wild_iris",-6.34,0,3.76)


func _road() -> void:
	_channel(Vector3(0,-0.39,0),Vector2(110,90))
	_box(Vector3(0,-0.45,-0.35),Vector3(48,0.88,8.3),"grass_v2","d1c6a1")
	_box(Vector3(0,-0.09,0),Vector3(48,0.18,2.43),"cobbles_wet","c3b39a")
	_box(Vector3(10,-0.09,-2.12),Vector3(5.4,0.18,1.88),"cobbles","b19c82")
	_box(Vector3(17,-0.085,2.38),Vector3(7.8,0.17,1.75),"decking","dbc59e")
	_box(Vector3(0,-0.55,-13.8),Vector3(70,1.04,11),"grass_v2","829a92")
	_bank(-24,24,-4.12,false)
	_bank(-24,24,3.94,true)
	_bank(-26,26,-9.28,false)
	for i in [-22,-19,-9,-3,6,8,17,22]:
		_prop("marsh_willow",i,0,-14.0,i%3==0).scale *= 1.14+0.35*sin(i)
	_prop("moored_boat",-10.6,-0.38,-6.4)
	for x in [-11.6,-9.6,0.3,6.7,11.5]:
		_prop("rock_small",x,0,-3.35)
		_prop("flowers_b",x+0.36,0,-3.1,true)
	for x in [-5.05,-4.18,-3.39]:
		_prop("rock_small",x,-0.02,3.32)
	_prop("bush",0.61,0,-3.66)
	for i in range(-17,18,2):
		if i%5 in [0,1]:
			_prop("marsh_lilies",i,-0.37,5.23+0.71*cos(i),i%3==0)
		_prop("tuft_a" if i%3 else "pebbles",i,0,1.28+0.09*sin(i))
		_prop("tuft_b",i,0,-1.28)
	for x in [-14.0,2.53,14.63]:
		_prop("fern_wall",x,0,-3.74)
		_prop("wild_iris",x-1,0,-3.26)
	for x in [-11.0,-4.2,5.65,12.41]:
		_floor_art("props/puddle_b",x,0.75*sin(x))
	_prop("marsh_skiff",-7.4,-0.32,4.69)
	_floor_art("props/house_key",-7.4,3.28,Vector2(0.56,0.48)).name = "LostKey"
	$LostKey.position.y = 0.012
	$LostKey.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	$LostKey.material_override.albedo_color = Color(1.85,1.66,1.3)
	_prop("fingerpost",-16.88,0,-1.47)
	_prop("fingerpost",15.58,0,0.31,true)
	_prop("marsh_marker",5.77,0,-3.21)
	_van()
	van.position = Vector3(8.45,0,-0.97)
	van.scale.x = 0.89



func _pen() -> void:
	_yard(16,3.6)
	_box(Vector3(0.25,0,-0.66),Vector3(10.8,0.02,5.98),"decking","c49979")
	# A ramp to the loading gate and two hitching posts on the tide side.
	_box(Vector3(3.5,-0.13,5.84),Vector3(2.74,0.26,4.91),"decking","be997a")
	for x in [2.18,4.82]:
		_prop("fg_post_rope",x,-0.34,6.01).scale *= 0.48
	for i in 4:
		_bay(-3.68+2.65*i,-1.7,2.65,false,i==3)
	_washhouse(6.98,-0.61,2.04)
	_fence(-8,1.94,3.69)
	_fence(5,8,3.69)
	_prop("bollard",2.07,0,3.68)
	_prop("bollard",4.91,0,3.68)
	_prop("room_crates",-7.14,0,-3.25)
	_prop("straw_bales",-6.06,0,-3.14)
	_prop("fingerpost",-7.77,0,-0.56)
	_prop("travel_carrier",2.07,0.09,-2.43).name = "Carrier"
	_prop("lantern_hanging",3.12,1.63,-2.02).shaded = false
	_air(_light(Vector3(3.14,2.04,-1.89),"ffc471",2.63,4.75,true),false)


func _feed() -> void:
	_interior(7,4.8,"office_boards","99ada3")
	_window(0.34,-2.21)
	_box(Vector3(-1.43,0.96,-2.17),Vector3(1.15,0.12,0.48),"planks","c2895b")
	_prop("flat_phone",-1.4,1.02,-2.04)
	_prop("cottage_note",-1.39,1.73,-2.24)
	_prop("straw_bales",2.48,0,-1.9)
	_prop("room_sack",1.51,0,-1.67)
	_prop("room_sack",3.02,0,-1.56,true)
	_prop("room_herbs",2.29,2.52,-2.23)
	_box(Vector3(-3.23,0.28,0.31),Vector3(0.58,0.56,1.8),"planks","af7753")
	_prop("enamel_bowl",-3.16,0.56,0.98)
	_prop("laundry_folded",-3.19,0.56,0.35).name = "Delivered"
	_lamp(-3.19,0.56,-0.31)
	_prop("inn_keys",-2.67,1.74,-2.24)
	_floor_art("props/rug_rag",0,0.1,Vector2(2.5,1.61))


func _home(day: bool) -> void:
	_interior(10,6,"whitewash","c5bc9d")
	_window(-1.92,-2.77,day)
	_window(1.89,-2.77,day)
	_prop("cottage_clock",0,1.66,-2.72)
	_prop("cottage_dresser",-4,0,-2.61)
	_prop("room_jars",-4,2.2,-2.62)
	_prop("room_plant",4.61,0,-2.79)
	_prop("room_herbs",3.75,2.12,-2.69)
	_table(0,-1,2.8)
	_lamp(0.89,0.83,-1.22,3.8)
	_prop("tea_pair",-0.4,0.83,-0.78)
	_prop("cottage_note",0.28,0.83,-0.89)
	_floor_art("props/cottage_rug",0,-0.14)
	_prop("wicker_basket",3.91,0,-2.45)
	for i in 3:
		_prop("chars/litter_%d/pose_sleep" % i,3.58+0.33*i,0.08,-2.4+0.03*i,i==1)
	_prop("wicker_front",3.91,0,-2.27)
	_light(Vector3(3.87,1.2,-1.58),"ffce8f",1.3,3.3)
	_prop("room_herbs",-3.05,2.06,-2.62)


## The kitchen door stands open against the cutaway wall. Keep the foot
## of the jamb visible from the mat when Rook crouches to look at it.
func show_door(shown: bool) -> void:
	for part in _door:
		part.visible = shown


func _kitchen_door() -> void:
	_box(Vector3(1.18,1.22,3.36),Vector3(0.19,2.44,0.22),"planks","895a41")
	_box(Vector3(1.57,1.16,3.58),Vector3(1.08,2.32,0.12),"planks_quiet","805138")
	for y in [0.34,1.82]:
		_box(Vector3(1.56,y,3.67),Vector3(1.07,0.19,0.07),"planks","995e3a")
		_box(Vector3(1.33,y,3.72),Vector3(0.54,0.1,0.04),"step_tread","75593d")
		_box(Vector3(1.058,y,3.73),Vector3(0.084,0.21,0.085),"step_tread","d39751")
	_box(Vector3(1.09,0.32,3.71),Vector3(0.28,0.21,0.038),"whitewash","ffd497").rotation.z = -0.13
	# Wick's mark sits just above the hinge. Rook's climb the same stile.
	for y in [0.52, 1.04, 1.19, 1.36, 1.45, 1.57, 1.66, 1.99]:
		var tick := _box(Vector3(1.19,y,3.647),Vector3(0.24,0.024,0.016),"planks_quiet","352634")
		if y == 0.52:
			tick.name = "WickHeight"
	_light(Vector3(1.36,0.8,4.62),"ffd49a",3.25,2.25)


func _cottage(room: Harbour, day: bool) -> void:
	if Game.state.has_flag("missing_started"):
		# The cutaway front wall comes into view only for the height marks.
		var first := get_child_count()
		_kitchen_door()
		for i in range(first,get_child_count()):
			_door.append(get_child(i))
		show_door(false)
	_box(Vector3(2.92,0.39,3.2),Vector3(0.7,0.78,0.5),"inn_panelling","bc8958")
	_box(Vector3(2.92,0.8,3.2),Vector3(0.78,0.06,0.57),"planks","e5b680")
	_prop("flat_phone",2.92,0.83,3.2)
	_prop("flat_handset",2.92,1.02,3.22).name = "DeskReceiver"
	_light(Vector3(2.76,1.12,4.1),"ffdba6",2.6,2.7)
	if day:
		for id in ["WestWindow","EastWindow"]:
			var pane := room.get_node("World/"+id) as Sprite3D
			pane.material_override = null
			pane.texture = _tex("props/day_window")
			pane.modulate = Color(1.38,1.21,1)
		_prop("tea_pair",-4.24,0.84,1.58)
		_prop("cottage_note" if Game.state.has_flag("home_next") else "city_loaf",-4.9,0.84,1.29)

func _stall() -> void:
	_table(-18.7,-3.58,3)
	for side in [-1,1]:
		_box(Vector3(-18.7+1.39*side,1.51,-3.93),Vector3(0.12,3.02,0.12),"planks","825338")
	for i in 9:
		var colour := "af4b39" if i%2 else "d8cab0"
		var x := -18.7+(i-4)*0.38
		_box(Vector3(x,3.14,-3.79),Vector3(0.38,0.09,1.83),"whitewash",colour).rotation.x = 0.24
		_box(Vector3(x,2.83,-2.9),Vector3(0.38,0.28,0.08),"whitewash",colour)
	_prop("city_loaf",-19.71,0.84,-3.53)
	_prop("room_jars",-19.12,0.84,-3.48)
	_prop("cannery_ledger",-17.81,0.84,-3.41)
	_prop("chars/worker/idle_right_0",-18.48,0.1,-3.98)


func _interview() -> void:
	_interior(9.2, 6, "whitewash", "91aca8")
	# Frosted interior glass in a painted timber frame.
	_box(Vector3(-1.32, 1.95, -2.86), Vector3(2.15, 1.57, 0.14), "planks_quiet", "785543")
	for x in [-1.81, -0.83]:
		_box(Vector3(x, 1.95, -2.78), Vector3(0.91, 1.34, 0.04), "whitewash", "bad6d2")
	_box(Vector3(-1.32, 1.17, -2.8), Vector3(2.27, 0.09, 0.25))
	_light(Vector3(-1.32, 2.0, -2.37), "ffe1aa", 3.4, 5.6)
	_prop("archive_shelf", -3.64, 0, -2.52)
	_prop("county_clock", 1.03, 1.82, -2.78)
	_prop("room_plant", 3.94, 0, -2.44)
	_timber_door(2.43,-2.78)
	_table(0, -1, 3.6)
	_lamp(1.41, 0.83, -1.32, 2.25)
	_prop("cottage_note", -0.43, 0.83, -0.72)
	_prop("tea_pair", 0.05, 0.83, -1.27)
	_prop("cannery_ledger", 0.95, 0.83, -0.66).scale = Vector3.ONE * 0.74
	# A portable open reel machine. Two spindles and a bank of transport keys.
	const DECK_X := -1.21
	var deck := _box(Vector3(DECK_X, 0.91, -1.02), Vector3(0.85, 0.16, 0.61), "whitewash", "343844")
	_box(Vector3(DECK_X, 1, -1.02), Vector3(0.79, 0.04, 0.56), "whitewash", "c6bba0")
	for x in [DECK_X - 0.19, DECK_X + 0.19]:
		var reel := Node3D.new()
		scenery.add_child(reel)
		reel.add_to_group("fire_reels")
		reel.position = Vector3(x, 1.035, -1.08)
		var disc := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.165
		cylinder.bottom_radius = 0.165
		cylinder.height = 0.04
		disc.mesh = cylinder
		disc.material_override = deck.material_override
		reel.add_child(disc)
		for angle in [0.0, PI / 2]:
			var spoke := _box(Vector3.ZERO, Vector3(0.26, 0.014, 0.034), "whitewash", "dbbb8f")
			spoke.reparent(reel, false)
			spoke.position.y = 0.025
			spoke.rotation.y = angle
	for i in 5:
		var key := _box(Vector3(DECK_X - 0.23 + i * 0.116, 1.04, -0.815), Vector3(0.093, 0.045, 0.09), "whitewash", "b44536" if i == 0 else "343844")
		if i == 1:
			key.name = "PlayKey"
