extends Node
## Render with godot --path game res://tools/build_town_view.tscn
## Generate layout references outside the game. Never overwrite the paintings.
const OUT := "res://../build/town-references"
const Scenery := preload("res://world/paper_scenery.gd")
var view := SubViewport.new()
var stage := Scenery.new()
var sky := Environment.new()
var sun := DirectionalLight3D.new()


func _ready() -> void:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
		get_tree().quit(1)
		return
	view.size = Vector2i(1536, 600)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.add_child(stage)
	stage.scenery = stage
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 102
	camera.rotation_degrees = Vector3(-33, 4, 0)
	camera.position = Vector3(21, 0, -20) + camera.basis.z * 90
	camera.environment = sky
	stage.add_child(camera)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.background_mode = Environment.BG_COLOR
	sky.glow_enabled = true
	sky.glow_intensity = 0.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 145
	stage.add_child(sun)
	_harbour()
	_hill()
	_marsh()
	_coast()
	for shaft in stage.find_children("*", "MeshInstance3D", true, false):
		if shaft.get_script() == preload("res://world/light_air.gd"):
			shaft.free()
	await get_tree().create_timer(0.8).timeout
	for phase in ["night", "dusk", "day", "morning"]:
		if phase == "day":
			for group in stage.get_children():
				if group.has_node("World"):
					Scenery.day_exterior(group)
		_light(phase)
		for i in 5:
			await RenderingServer.frame_post_draw
		var err := view.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT).path_join("town_%s.png" % phase))
		if err != OK:
			get_tree().quit(1)
			return
	get_tree().quit()


func _light(phase: String) -> void:
	var night := phase == "night"
	var late := phase == "dusk"
	var morning := phase == "morning"
	sky.fog_enabled = morning
	sky.fog_light_color = Color("cce5ed")
	sky.fog_density = 0.00065
	sky.ambient_light_color = Color("92abef" if night else "baa5c5" if late else "dceaff")
	sky.ambient_light_energy = 0.39 if night else 0.57 if late else 0.72
	sun.rotation_degrees = Vector3(-27 if late else -43, -38 if not late else 58, 0)
	sun.light_color = Color("92b6ff" if night else "ff9751" if late else "ffe6bd")
	sun.light_energy = 0.38 if night else 1.2 if late else 0.88 if morning else 1.42
	for lamp in stage.find_children("*", "OmniLight3D", true, false):
		lamp.visible = night or late


# Take scenery out of the packed rooms before they enter the tree. No
# encounters, scripts on room roots, player actors or cameras run here.
func _set_piece(id: String, at: Vector3, factor: float) -> Node3D:
	var room: Node = load("res://maps/" + id + ".tscn").instantiate()
	var group := Node3D.new()
	group.position = at
	group.scale *= factor
	for part in ["World", "Props", "Lights"]:
		var child := room.get_node_or_null(part)
		if child:
			child.owner = null
			child.reparent(group, false)
	for n in group.find_children("*", "", true, false):
		if n is DirectionalLight3D or n is StaticBody3D or n is GPUParticles3D:
			n.queue_free()
	room.free()
	stage.add_child(group)
	return group


func _harbour() -> void:
	var town := _set_piece("harbour", Vector3.ZERO, 1)
	var world := town.get_node("World")
	var sea := world.get_node("Water") as MeshInstance3D
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(140, 110)
	sea.position = Vector3(21, -1.6, -10)
	var water := sea.material_override as ShaderMaterial
	for n in world.get_children():
		if n.name in ["TerraceWall3","TerraceGrass3","MarshPath","Gangway"]:
			n.free()
		elif n is MeshInstance3D and n.mesh is BoxMesh and n.mesh.size.x > 30:
			var right: float = n.position.x + n.mesh.size.x / 2
			if right > 24:
				var trim := right - 24
				n.mesh = n.mesh.duplicate()
				n.mesh.size.x -= trim
				n.position.x -= trim / 2
	for prop in town.get_node("Props").get_children():
		if prop.name.begins_with("Barricade") or prop.name == "Fringe":
			prop.free()
	water.set_shader_parameter("moon_strength", 0.12)
	# Close the skyline with the town's own upper terrace houses.
	for piece in ["WestHouse", "WestHouseFront", "WestHouseRoof"]:
		var house := world.get_node(piece).duplicate()
		house.position += Vector3(32, 0, -8)
		world.add_child(house)
	_yard("west_road", Vector3(-23, 0.08, -3.8), 0.88)
	_yard("kennels", Vector3(17.9, 0.1, -4.3), 0.62)


func _yard(id: String, at: Vector3, factor: float) -> void:
	var yard := Scenery.new()
	stage.add_child(yard)
	yard.scenery = yard
	yard.position = at
	yard.scale *= factor
	match id:
		"west_road": yard._west_road()
		"kennels": yard._kennels()
		"pen": yard._pen()
	for n in yard.get_children():
		if n is MeshInstance3D and (n.mesh is PlaneMesh or n.mesh is BoxMesh and n.mesh.size.x > 25):
			n.free()
		elif n is Node3D and n.position.z < -7:
			n.free()


func _hill() -> void:
	var church := _set_piece("churchyard", Vector3(0, 4, -26), 0.66)
	church.get_node("World/Downs").free()
	stage._box(Vector3(-5, 1, -42), Vector3(58, 5.98, 42), "grass_v2", "cacaaf")
	for i in 68:
		var tree := stage._prop("chapel_yew" if i % 4 == 0 else "backdrops/tree_a" if i % 2 else "backdrops/tree_b", -34 + (i % 29) * 2.1 + sin(i * 2.6), 4, -36 - floori(i / 29.0) * 5 + sin(i) * 2.8, i%3==0)
		tree.scale *= 1.7 + cos(i * 5.7) * 0.83
	for x in [-29,-27,-24,-21,-12,-10,10,13,20,21,23]:
		stage._prop("chapel_yew",x,4,-27 + sin(x)).scale *= 1.1
	var records := Scenery.new()
	stage.add_child(records)
	records.scenery = records
	records.position = Vector3(-24,4,-23)
	records._washhouse(0,0,8)
	records._window(-2.6,0.14,true,0.7,true)
	records._window(2.6,0.14,true,0.7,true)
	records._prop("county_clock",0,2.38,0.35)
	stage._box(Vector3(-24,4,-20),Vector3(2.4,0.03,6),"cobbles","c1b4ad")
	for x in [-28,-21,-14,-7,5,13]:
		stage._prop("bush",x,2,-11.6+sin(x)).scale *= 1.75
		stage._prop("flowers_a",x+0.8,2,-10.5)
	for x in [-24,-18,-9,8,18]:
		stage._prop("lamp_post",x,2,-10.3)
		stage._light(Vector3(x,4.8,-10.1),"ffbd70",4.5,6.3,false)


func _marsh() -> void:
	var banks := _set_piece("marsh", Vector3(35.7, 0, -1.2), 0.65)
	banks.get_node("World/Water").free()
	# Clear a gap through the batched reeds where the road joins the boards.
	for reed in banks.get_node("World/Reeds").get_children():
		if reed is FoliageBatch:
			for i in reed.positions.size():
				var point: Vector3 = reed.positions[i]
				if absf(point.x) < 2.5 and point.z < -7:
					reed.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3.DOWN * 50))
		elif reed is Sprite3D and absf(reed.position.x) < 3.0 and reed.position.z < -7:
			reed.free()
	var works := _set_piece("cannery", Vector3(63, 0, -0.7), 0.68)
	if works.has_node("World/Water"):
		works.get_node("World/Water").free()
	_yard("pen", Vector3(52, 0.1, -30), 1.1)
	stage._box(Vector3(51, -1.2, -45), Vector3(64, 2.3, 42), "grass_v2", "c7c4ae")
	var road := Scenery.new()
	stage.add_child(road)
	road.scenery = road
	road.position = Vector3(47, 0, -18.0)
	road._road()
	road.van.free()
	road.get_node("LostKey").free()
	for n in road.get_children():
		if n is MeshInstance3D and (n.mesh is PlaneMesh or n.mesh is BoxMesh and n.mesh.size.x > 55):
			n.free()
			continue
		if n is Sprite3D:
			var pen_exit: bool = absf(n.position.x - 9) < 2.5 and n.position.z < -1.7
			var crossing: bool = absf(n.position.x + 11.3) < 1.6 and n.position.z > 1.5
			if pen_exit or crossing or (n.position.z < -10 and n.position.x > -4):
				n.free()
	stage._box(Vector3(35.7,-0.14,-10),Vector3(2.4,0.34,12),"decking","cda076")
	stage._box(Vector3(55.85,-0.13,-23.0),Vector3(3,0.26,7.5),"decking","d8af83")
	for x in [34.5,36.9,54.4,57.3]:
		for z in ([-7,-10,-13] if x < 40 else [-21,-23,-25]):
			stage._prop("bollard", x,0,z)
	# The trees along the tidal road give way to the same wooded ridge
	# that runs behind the chapel. Leave openings around the pen.
	for i in 34:
		var x := 24 + i * 1.56
		stage._prop("backdrops/tree_b" if i % 3 else "chapel_yew", x, 0, -51 + sin(i * 2.6) * 3, i % 2 == 0).scale *= 2.2 + 0.6 * sin(i)
		if i % 7 in [0, 1, 2, 4]:
			stage._prop("marsh_willow", x, 0, -41 + cos(i) * 3, i % 2 == 0).scale *= 1.15 + 0.45 * sin(i)
	stage._bank(24,42,-24,true)
	stage._bank(62,78,-24,true)
	for i in 12:
		stage._prop("chapel_yew",22 + cos(i*4.2) * 2.4,2 if i > 8 else 4,-35+i*1.95,i%2==0).scale *= 1.0+0.4*sin(i*2.4)
	for x in [47,59,34.5]:
		var z := -10.0 if x < 40 else -26.8
		stage._prop("lamp_post",x,0,z)
		stage._light(Vector3(x,2.8,z+0.2),"ffbb66",6.0,8.3,false)
	stage._light(Vector3(52,3,-29),"ffbb76",6.0,9.1,false)
	for x in [31,40,50,60,66]:
		stage._prop("lamp_post",x,0,-19.4)
		stage._light(Vector3(x,2.8,-19),"ffbd73",5.2,7.8,false)


func _coast() -> void:
	stage._box(Vector3(-27,-1.3,7),Vector3(12,1.7,10),"rock","b8aea5")
	stage._box(Vector3(-27,-0.48,7),Vector3(12,0.25,10),"grass_v2","cfcca6")
	var tower := stage._prop("backdrops/lighthouse",-24,-0.36,10)
	tower.scale *= 0.88
	var glass := ShaderMaterial.new()
	glass.shader = Scenery.SWAY_SHADER
	glass.set_shader_parameter("tex", tower.texture)
	glass.set_shader_parameter("glow",preload("res://art/world/backdrops/lighthouse_glow.png"))
	glass.set_shader_parameter("glow_energy",2.7)
	glass.set_shader_parameter("amp_px",0.0)
	tower.material_override = glass
	stage._light(Vector3(-24,6.5,10.5),"ffbf79",4.3,6.0,false)
	for i in 18:
		stage._prop("heather_rock" if i%2 else "gorse",-21+sin(i)*0.5,-0.46,3+i*0.53,i%2==0)
	for i in 15:
		stage._prop("mussel_rock",-26+i*0.55,-1.6,12+sin(i)).scale *= 3.5
	stage._prop("moored_boat",-13,-1.55,6).scale *= 1.6
	stage._prop("moored_boat",7,-1.6,9,true).scale *= 1.1
	stage._prop("marsh_skiff",42,-1.58,7)
	stage._prop("tug_skiff",59,-1.6,6,true).scale *= 1.5
