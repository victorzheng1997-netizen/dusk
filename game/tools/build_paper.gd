extends RefCounted
## Chapter 2's walkable maps: collision, camera, cast and hotspots only.
## Everything you can see comes from world/paper_scenery.gd when the map
## opens (ChapterTwo.furnish). Keep scenery and prompts aligned with these bounds.

## Per map: bounds (x0, z0, x1, z1), spawn and facing, camera, whether the
## map is outdoors, solids [name, x0, z0, x1, z1, height], triggers and cast.
const MAPS := {
	"fire_room": {
		"bounds": [-4.6, -3.0, 4.6, 3.0], "spawn": Vector3(-0.47, 0, -2.02), "outdoor": false,
		"camera": {"fov": 21.0, "distance": 18.5, "pitch": 31.0, "x": Vector2(-0.3, 0.3), "z": Vector2(-0.9, -0.35), "ahead": -0.8},
		"solids": [["Desk", -1.8, -1.54, 1.8, -0.46, 0.83], ["Shelf", -4.6, -3.0, -2.7, -2.2, 2.0]],
		"spots": [["fire_record", 0, -0.35, 3.6, 0.4]], "cast": [],
	},
	"barney_home": {
		"bounds": [-5.0, -3.0, 5.0, 3.0], "spawn": Vector3(0, 0, 2.18), "outdoor": false,
		"camera": {"fov": 23.0, "distance": 18.5, "pitch": 33.0, "x": Vector2(-0.5, 0.5), "z": Vector2(-1.1, -0.5), "ahead": -1.25},
		"solids": [["Fridge", 3.42, -3.0, 4.75, -1.99, 2.35], ["Dresser", -5.0, -3.0, -3.0, -2.27, 2.1],
			["Table", -4.85, -1.5, -2.65, -0.42, 0.83]],
		"spots": [["missing_gate", 0, 2.9, 2.1, 0.5], ["missing_fridge", 4.08, -1.8, 1.42, 0.55]],
		"cast": [
			{"name": "Kit", "label": "missing_guest", "frames": "kit", "pos": Vector3(2.68, 0, 0.82), "facing": "left"},
			{"name": "Carer", "label": "missing_carer", "frames": "carer", "pos": Vector3(-1.34, 0, -1.16), "facing": "right"},
			{"name": "Barney", "label": "missing_dog", "frames": "barney", "pos": Vector3(-0.36, 0, -0.58), "facing": "right", "shadow": "creature"},
		],
	},
	"grace_home": {
		"bounds": [-4.6, -3.0, 4.6, 3.0], "spawn": Vector3(0, 0, 2.18), "outdoor": false,
		"camera": {"fov": 22.0, "distance": 18.5, "pitch": 31.0, "x": Vector2(-0.5, 0.5), "z": Vector2(-1.1, -0.5), "ahead": -1.15},
		"solids": [["Dresser", 2.55, -3.0, 4.6, -2.2, 2.1], ["Table", -3.9, -1.35, -1.7, -0.27, 0.83]],
		"spots": [["grace_out", 0, 2.9, 2.1, 0.5]],
		"cast": [
			{"name": "Grace", "label": "knew_grace", "frames": "grace", "pos": Vector3(-1.04, 0, -0.81), "facing": "right"},
			{"name": "Kit", "label": "knew_grace_kit", "frames": "kit", "pos": Vector3(1.7, 0, 0.42), "facing": "left"},
		],
	},
	"vale_home": {
		"bounds": [-4.6, -3.0, 4.6, 3.0], "spawn": Vector3(0, 0, 2.18), "outdoor": false,
		"camera": {"fov": 22.5, "distance": 18.5, "pitch": 33.0, "x": Vector2(-0.4, 0.4), "z": Vector2(-1.1, -0.5), "ahead": -1.2},
		"solids": [["Dresser", -4.6, -3.0, -2.6, -2.27, 2.1], ["Table", -4.2, -1.5, -2.0, -0.42, 0.83]],
		"spots": [["vale_out", 0, 2.9, 2.1, 0.5]],
		"cast": [
			{"name": "MrsVale", "label": "trust_vale", "frames": "mrs_vale", "pos": Vector3(-1.15, 0, -0.95), "facing": "right"},
			{"name": "Kit", "label": "trust_vale_kit", "frames": "kit", "pos": Vector3(2.1, 0, 0.72), "facing": "left"},
		],
	},
	"west_road": {
		"bounds": [-7.0, -3.5, 7.0, 3.5], "spawn": Vector3(5.7, 0, 2.1), "facing": "left", "outdoor": true, "stage": true,
		"camera": {"fov": 24.0, "distance": 22.0, "pitch": 30.0, "x": Vector2(-1.7, 1.7), "z": Vector2(-1.6, -0.4), "ahead": -1.3},
		"solids": [["Practice", -7.0, -3.5, 7.0, -1.9, 3.0]],
		"spots": [["west_quay", 6.8, 2.1, 0.5, 2.2], ["practice_door", -0.5, -1.68, 1.6, 0.6]],
		"cast": [
			{"name": "Grace", "label": "missing_grace", "frames": "grace", "pos": Vector3(2.4, 0, -1.25), "facing": "left"},
			{"name": "Kit", "label": "missing_kit", "frames": "kit", "pos": Vector3(-3.9, 0, -0.95), "facing": "right"},
			{"name": "WallBellfry", "label": "west_road_wall", "frames": "bellfry", "pos": Vector3(4.28, 0, 0.45), "facing": "left", "shadow": "small", "pose": "roost"},
			{"name": "WallCindermoor", "label": "west_road_wall", "frames": "cindermoor", "pos": Vector3(5.15, 0, -0.45), "facing": "left", "shadow": "small", "pose": "sniff"},
		],
	},
	"practice": {
		"bounds": [-5.0, -3.0, 5.0, 3.0], "spawn": Vector3(0, 0, 2.1), "outdoor": false,
		"camera": {"fov": 22.0, "distance": 18.5, "pitch": 32.0, "x": Vector2(-0.4, 0.4), "z": Vector2(-1.1, -0.45), "ahead": -1.0},
		"solids": [["Desk", -1.9, -1.54, 1.9, -0.46, 0.83], ["Phone", 3.0, -3.0, 5.0, -1.76, 0.9],
			["Shelves", -5.0, -3.0, -3.0, -2.28, 2.1]],
		"spots": [["practice_out", 0, 2.85, 2.1, 0.5], ["missing_desk", 0, -0.35, 3.8, 0.45],
			["missing_phone", 4, -1.68, 1.9, 0.5]],
		"cast": [{"name": "Vet", "label": "missing_vet", "frames": "vet", "pos": Vector3(0.85, 0, -2.08), "facing": "left"}],
	},
	"records": {
		"bounds": [-7.0, -3.6, 7.0, 3.6], "spawn": Vector3(0, 0, 2.6), "outdoor": false,
		"camera": {"fov": 23.5, "distance": 20.0, "pitch": 33.0, "x": Vector2(-1.2, 1.2), "z": Vector2(-1.55, -0.6), "ahead": -1.25},
		"solids": [["Counter", 0.6, -3.6, 4.4, -2.5, 1.1], ["WorksLedge", 4.8, -3.6, 6.6, -2.7, 1.1],
			["Chair1", -4.72, -3.4, -4.12, -2.8, 0.9], ["Chair2", -3.92, -3.4, -3.32, -2.8, 0.9]],
		"spots": [["records_out", 0, 3.55, 2.0, 0.5], ["records_notices", -2.42, -3.3, 1.2, 0.5],
			["records_courtyard", -5.83, -3.3, 1.25, 0.5]],
		"cast": [
			{"name": "Sam", "label": "paper_sam", "frames": "sam", "pos": Vector3(2.5, 0, -3.1), "facing": "down"},
			{"name": "Kit", "label": "paper_kit", "frames": "kit", "pos": Vector3(-1.5, 0, -3.05), "facing": "down"},
			{"name": "Worker", "label": "paper_worker", "frames": "worker", "pos": Vector3(5.7, 0, -2.1), "facing": "up"},
		],
	},
	"kennels": {
		"bounds": [-9.0, -4.0, 9.0, 4.0], "spawn": Vector3(-7.6, 0, 2.4), "facing": "right", "outdoor": true, "stage": true,
		"camera": {"fov": 25.0, "distance": 24.0, "pitch": 31.0, "x": Vector2(-3.0, 3.0), "z": Vector2(-2.3, 0.6), "ahead": -1.6},
		"solids": [["Runs", -8.8, -4.0, -3.2, -1.6, 2.0], ["Washhouse", -2.4, -4.0, 1.6, -2.4, 3.0],
			["OfficeWall", 2.6, -4.0, 2.85, -0.8, 3.0], ["Desk", 4.8, -3.1, 7.2, -2.1, 0.8],
			["Shelf", 7.6, -4.0, 8.8, -3.3, 2.0], ["KettleShelf", 3.1, -4.0, 4.1, -3.7, 1.0]],
		"spots": [["kennels_out", -8.75, 2.4, 0.5, 2.4], ["kennel_books", 6.0, -1.85, 2.4, 0.5],
			["kennel_washhouse", -0.4, -2.15, 1.2, 0.5], ["kennel_kettle", 3.6, -3.4, 1.0, 0.6],
			["kennel_runs", -6.0, -1.35, 3.0, 0.5]],
		"cast": [
			{"name": "Kit", "label": "paper_kit", "frames": "kit", "pos": Vector3(7.6, 0, -2.4), "facing": "left"},
		],
	},
	"marsh_road": {
		"bounds": [-16.0, -3.6, 16.0, 3.6], "spawn": Vector3(-14.8, 0, 0), "facing": "right", "outdoor": true, "stage": true,
		"camera": {"fov": 25.0, "distance": 25.5, "pitch": 30.0, "x": Vector2(-10.0, 10.0), "z": Vector2(-2.0, 0.6), "ahead": -1.6},
		"solids": [["Van", 8.0, -2.9, 12.2, -1.2, 2.2], ["RoadEast", 15.9, -3.6, 16.4, 0.6, 3.0]],
		"spots": [["road_marsh", -15.75, 0, 0.5, 2.6], ["pen_path", 15.75, 2.2, 0.5, 2.2]],
		"steps": [["road_layby", 5.2, 0, 0.8, 7.2, "marsh_lead", "pen_open"]],
		"cast": [
			{"name": "Driver", "label": "paper_driver", "frames": "driver", "pos": Vector3(7.4, 0, -1.0), "facing": "left"},
			{"name": "DriverDog", "label": "paper_dog", "frames": "driver", "pos": Vector3(13.6, 0, 1.9), "facing": "left",
				"shadow": "creature", "species": "briarhound", "block_size": Vector3(1.0, 2, 3.4)},
			{"name": "Kit", "label": "paper_kit", "frames": "kit", "pos": Vector3(4.2, 0, -1.6), "facing": "right"},
			{"name": "Reedveil", "label": "wild_reedveil", "frames": "tinclaw", "pos": Vector3(-10.0, 0, -2.6),
				"facing": "right", "shadow": "small", "hidden_if": "reedveil_befriended"},
			{"name": "Roseshore", "label": "wild_roseshore", "frames": "tinclaw", "pos": Vector3(-4.5, 0, 2.8),
				"facing": "left", "shadow": "small", "hidden_if": "roseshore_befriended"},
			{"name": "Maplebur", "label": "wild_maplebur", "frames": "tinclaw", "pos": Vector3(0.5, 0, -2.6),
				"facing": "right", "shadow": "small", "hidden_if": "maplebur_befriended"},
		],
	},
	"marsh_pen": {
		"bounds": [-8.0, -3.6, 8.0, 3.6], "spawn": Vector3(-6.8, 0, 2.0), "facing": "right", "outdoor": true,
		"camera": {"fov": 25.0, "distance": 24.0, "pitch": 30.0, "x": Vector2(-2.5, 2.5), "z": Vector2(-2.0, 0.6), "ahead": -1.6},
		"solids": [["Bays", -5.0, -3.6, 5.6, -1.7, 2.0], ["FeedRoom", 6.0, -3.6, 8.0, -0.6, 3.0]],
		"spots": [["pen_out", -7.75, 2.0, 0.5, 2.4], ["feed_door", 6.9, -0.35, 1.1, 0.5], ["pen_loading", 3.5, 3.3, 2.4, 0.5]],
		"cast": [
			{"name": "W42", "label": "paper_w42", "frames": "w42", "pos": Vector3(4.4, 0, -2.3), "facing": "left",
				"shadow": "small", "pose": "rest"},
			{"name": "Kit", "label": "paper_kit", "frames": "kit", "pos": Vector3(3.2, 0, -1.2), "facing": "right"},
			{"name": "Driver", "label": "paper_driver", "frames": "driver", "pos": Vector3(1.6, 0, 0.4), "facing": "right"},
		],
	},
	"feed_room": {
		"bounds": [-3.5, -2.4, 3.5, 2.4], "spawn": Vector3(0, 0, 1.7), "outdoor": false,
		"camera": {"fov": 20.0, "distance": 20.0, "pitch": 33.0, "x": Vector2(-0.3, 0.3), "z": Vector2(-1.3, -0.8), "ahead": -1.25},
		"solids": [["Sacks", 1.2, -2.4, 3.4, -1.4, 1.2], ["Bench", -3.5, -0.6, -2.9, 1.2, 0.5]],
		"spots": [["feed_out", 0, 2.55, 1.8, 0.5], ["feed_phone", -1.4, -2.15, 1.0, 0.5]],
		"cast": [
			{"name": "Kit", "label": "paper_kit", "frames": "kit", "pos": Vector3(-2.4, 0, -1.9), "facing": "right"},
		],
	},
	"kit_home": {
		"bounds": [-5.0, -3.0, 5.0, 3.0], "spawn": Vector3(0, 0, 2.1), "outdoor": false,
		"camera": {"fov": 23.5, "distance": 20.0, "pitch": 33.0, "x": Vector2(-0.5, 0.5), "z": Vector2(-1.4, -0.9), "ahead": -1.25},
		"solids": [["Table", -1.4, -1.6, 1.4, -0.4, 0.8], ["Dresser", -4.8, -3.0, -3.2, -2.5, 2.0],
			["PupBasket", 3.2, -3.0, 4.6, -2.2, 0.5]],
		"spots": [["kit_out", 0, 3.05, 1.8, 0.5], ["kit_pups", 3.9, -1.95, 1.4, 0.5]],
		"cast": [
			{"name": "KitMum", "label": "paper_mum", "frames": "kit_mum", "pos": Vector3(-1.9, 0, -1.0), "facing": "right", "pose": "seated"},
			{"name": "Kit", "label": "paper_kit", "frames": "kit", "pos": Vector3(1.9, 0, -1.0), "facing": "left"},
		],
	},
}

var b


func build(builder, root: Node3D, _upstairs := false) -> void:
	b = builder
	var id: String = root.get_meta("map_id")
	var m: Dictionary = MAPS[id]
	var world := b._add(root, Node3D.new(), "World") as Node3D
	b._add(root, Node3D.new(), "Lights")
	var r: Array = m.bounds
	root.set_meta("walkable", AABB(Vector3(r[0], -0.08, r[1]), Vector3(r[2] - r[0], 0.3, r[3] - r[1])))
	_bounds(world, r)
	for s in m.solids:
		_solid(world, s[0], s[1], s[2], s[3], s[4], s[5])
	var spawn: Vector3 = m.spawn
	# Wick waits beside Rook, never between Rook and the way out.
	var side: Vector3 = Vector3.LEFT * 0.9 if m.get("facing", "up") == "up" else Vector3.BACK * 0.8
	root.get_node("Rook").position = spawn
	root.get_node("Wick").position = spawn + side
	b._add(root, Marker3D.new(), "Spawn").position = spawn
	var c: Dictionary = m.camera
	var rig := root.get_node("CameraRig") as CameraRig
	rig.fov = c.fov
	rig.distance = c.distance
	rig.pitch_deg = c.pitch
	rig.limits_x = c.x
	rig.limits_z = c.z
	rig.look_ahead_z = c.ahead
	_light_the_room(root, m.outdoor)
	if m.get("stage", false):
		b._add_stage(root)
	b._build_npcs(root.get_node("Npcs"), m.cast)
	for d in m.cast:
		var n := root.get_node("Npcs/" + d.name) as Npc
		n.start_pose = d.get("pose", "")
		if d.has("species"):
			n.set_meta("species", d.species)
	var spots := []
	for s in m.spots:
		spots.append({"name": s[0].to_pascal_case(), "id": s[0], "label": s[0], "kind": "examine",
			"pos": Vector3(s[1], 0, s[2]), "size": Vector3(s[3], 1.8, s[4])})
	for s in m.get("steps", []):
		spots.append({"name": s[0].to_pascal_case(), "id": s[0], "label": s[0], "kind": "step",
			"pos": Vector3(s[1], 0, s[2]), "size": Vector3(s[3], 2.0, s[4]), "requires": s[5], "hidden_if": s[6]})
	b._build_triggers(root.get_node("Triggers"), spots)


## Feet stop at every edge. Exits are examine boxes just inside them.
func _bounds(world: Node3D, r: Array) -> void:
	const T := 0.4
	var floor_body := Node3D.new()
	b._add(world, floor_body, "SolidFloor")
	floor_body.position = Vector3((r[0] + r[2]) / 2.0, -0.15, (r[1] + r[3]) / 2.0)
	b._collider(floor_body, Vector3(r[2] - r[0] + 2 * T, 0.3, r[3] - r[1] + 2 * T))
	_solid(world, "EdgeNorth", r[0] - T, r[1] - T, r[2] + T, r[1], 4.0)
	_solid(world, "EdgeSouth", r[0] - T, r[3], r[2] + T, r[3] + T, 4.0)
	_solid(world, "EdgeWest", r[0] - T, r[1], r[0], r[3], 4.0)
	_solid(world, "EdgeEast", r[2], r[1], r[2] + T, r[3], 4.0)


func _solid(world: Node3D, id: String, x0: float, z0: float, x1: float, z1: float, h: float) -> void:
	var block := Node3D.new()
	b._add(world, block, "Solid" + id)
	block.position = Vector3((x0 + x1) / 2.0, h / 2.0, (z0 + z1) / 2.0)
	b._collider(block, Vector3(x1 - x0, h, z1 - z0))


## A plain light for the stand-in look. The art pass replaces the lighting
## (paper_scenery.gd); this only keeps the cast readable before it lands.
func _light_the_room(root: Node3D, outdoor: bool) -> void:
	var env: Environment = root.get_node("Environment").environment
	env.volumetric_fog_enabled = false
	env.fog_enabled = false
	env.background_color = Color("#8FA5BF") if outdoor else Color("#100F1A")
	env.ambient_light_color = Color("#C9C3BA")
	env.ambient_light_energy = 1.1 if outdoor else 0.9
	root.get_node("Rook/Fill").light_energy = 1.55
