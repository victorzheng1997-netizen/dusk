class_name ChapterTwo
extends RefCounted
## Chapter 2, The Paper Trail, on walkable maps. One per map: which scene
## plays when Rook arrives, who is where, what each Chapter 2 person or
## hotspot says, and the pieces the chapter adds to Chapter 1's maps.
## Harbour asks it first and falls back on the map's Place.
##
## The layout lives in tools/build_paper.gd. Scenery
## comes from world/paper_scenery.gd (dress) on Chapter 2's maps.

const Desk := preload("res://ui/paper_trail.gd")
const SCENERY := "res://world/paper_scenery.gd"
const SET_PIECE := "res://world/paper_stage.gd"
## Chapter 2's own maps (game/tools/build_paper.gd).
const Visitor := preload("res://world/kennel_visitor.gd")
const MAPS := ["records", "kennels", "marsh_road", "marsh_pen", "feed_room", "kit_home"]
## Chapter 1's maps the chapter walks through. Dressed only while it runs.
const REUSED := ["harbour", "cottage", "bedroom", "marsh", "cannery", "office"]
## Cut-aways to paper_stage: dialogue cue -> the set it plays on.
const CINEMA := {
	"follow": "road", "van": "van", "departure": "van", "ward_light": "works_gate",
	"run": "pen", "wait_back": "pen", "wick_down": "pen", "carrier": "pen", "safe": "pen",
}
## The one-room chapter saved at the ledger. Each checkpoint, newest first,
## and the map it now plays on, with the flags that put a save there.
const OLD_CHECKPOINTS := [
	["chapter_two_done", "cottage", []],
	["paper_will", "cottage", ["paper_walk_home", "paper_slept", "records_next", "at_records", "counter_ready", "kennels_next", "pen_open", "at_pen", "home_next"]],
	["paper_cottage", "cottage", ["paper_walk_home", "paper_slept", "records_next", "at_records", "counter_ready", "kennels_next", "pen_open", "at_pen", "home_next"]],
	["paper_road", "marsh_road", ["paper_walk_home", "paper_slept", "records_next", "at_records", "counter_ready", "kennels_next"]],
	["paper_kennel", "kennels", ["paper_walk_home", "paper_slept", "records_next", "at_records", "counter_ready", "kennels_next"]],
	["paper_records", "records", ["paper_walk_home", "paper_slept", "records_next", "at_records", "counter_ready"]],
	["paper_morning", "cottage", ["paper_walk_home", "paper_slept"]],
]
## Ways in and out that Chapter 2 adds to Chapter 1's maps:
## map -> [label, position of the box's foot, size, flag that opens it].
const DOORS := {
	"harbour": [["town_road", Vector3(-23.75, 0, -1.6), Vector3(0.5, 2, 2.8)],
		["kennel_drive", Vector3(14.6, 0, -5.1), Vector3(1.6, 2, 0.6)],
		["kit_door", Vector3(12.8, 4, -18.25), Vector3(1.4, 2, 0.6)]],
	"marsh": [["marsh_road", Vector3(-2.0, 0, -6.7), Vector3(2.0, 2, 0.5)]],
}

## Clover, at the open row of Ada's vegetable patch.
const CLOVER := Vector3(3.55, 0, -6.55)

var room: Harbour
var desk: Desk
var cinema: Node3D
var harrow: Npc


func _init(harbour: Harbour) -> void:
	room = harbour


## Under way: Rook has the mayor's signed request.
static func active(s: GameStateData) -> bool:
	return s.has_flag("fund_request")


## "night", "day", "evening", or "" outside the chapter.
static func time_of_day(s: GameStateData) -> String:
	if not active(s):
		return ""
	if s.has_flag("light_started") and not s.has_flag("home_kit"):
		return "day"
	if s.has_flag("chapter_seven_done"):
		return "evening"
	if s.has_flag("fire_started"):
		return "day"
	if s.has_flag("missing_solved"):
		return "evening"
	if s.has_flag("missing_started"):
		return "night" if s.has_flag("early_feed") and not s.has_flag("missing_morning_done") else "day"
	if s.has_flag("chapter_two_done") or s.has_flag("paper_evening"):
		return "evening"
	# The morning's kitchen reloads in daylight before its scene plays.
	if s.has_flag("paper_morning") or s.has_flag("paper_slept"):
		return "day"
	return "night"


## The van waits in the lay-by until Rook gets past it to the pen.
static func van_on_road(s: GameStateData) -> bool:
	return s.has_flag("marsh_lead") and not s.has_flag("pen_open")


## The main path's next step: the map it happens on, the scene it plays and
## a line for the case file. Empty outside the chapter or once it's over.
## The bots, the export check and the tests walk the chapter by this.
static func step(s: GameStateData) -> Dictionary:
	var f := func(flag: String) -> bool: return s.has_flag(flag)
	if not f.call("fund_request") or f.call("chapter_two_done"):
		return {}
	if not f.call("paper_slept"):
		return {"map": "cottage", "scene": "paper_night", "goal": "Go back to Ada's cottage for the night."}
	if not f.call("records_next"):
		return {"map": "cottage", "scene": "paper_morning", "goal": "Morning at Ada's cottage."}
	if not f.call("counter_ready"):
		return {"map": "records", "scene": "paper_counter" if f.call("kit_tomorrow") else "paper_queue",
			"goal": "Take the mayor's note to County Records. The town road leaves the west end of the quay."}
	if not f.call("kennels_next"):
		# Kit's call to dispatch splits the counter into three visits.
		if not f.call("dispatch_hold"):
			return {"map": "records", "scene": "paper_records", "goal": "Talk to the clerk at the public window."}
		if not f.call("cards"):
			return {"map": "records", "scene": "paper_sam_index", "goal": "Kit is on hold to dispatch. Go back to Sam at the window."}
		return {"map": "records", "scene": "paper_hold", "goal": "Go back to Kit at the telephone."}
	if not f.call("marsh_lead"):
		return {"map": "kennels", "scene": "paper_kennel", "goal": "Kit is waiting in the kennel office. The gate is beside Ada's cottage."}
	if not f.call("pen_open"):
		return {"map": "marsh_road", "scene": "paper_road", "goal": "Catch the driver in the lay-by on Marsh Road. The road leaves the top of the marsh."}
	if not f.call("at_pen"):
		return {"map": "marsh_pen", "scene": "paper_pen", "goal": "Take the footpath to the holding pen."}
	if not (f.call("vet_called") or f.call("bed_confirmed")):
		return {"map": "feed_room", "scene": "paper_vet_phone", "goal": "Go with Kit to the feed room phone, or stay with W42."}
	if not f.call("home_next"):
		return {"map": "marsh_pen", "scene": "paper_confirmed", "goal": "Go back out to W42."}
	if not f.call("help_agreed"):
		return {"map": "cottage", "scene": "paper_cottage_return", "goal": "Go home. Kit is coming round after the vet's."}
	if not f.call("placed_call"):
		return {"map": "cottage", "scene": "paper_dial_vet", "goal": "Ring the practice from the phone by the cottage door."}
	if f.call("kit_home_next") and not f.call("mum_visit"):
		return {"map": "kit_home", "scene": "paper_mum_stop", "goal": "Go to Kit's house on the top terrace before her shift."}
	if f.call("works_next"):
		return {"map": "cannery", "scene": "paper_shift_gate", "goal": "Meet Kit at the staff gate of Coyle's works."}
	return {}


## A save from the one-room chapter (everything played at the office
## ledger) opens where its checkpoint now happens. True when it changed.
static func migrate(s: GameStateData) -> bool:
	if s.has_flag("paper_walkable") or not s.has_flag("fund_request"):
		return false
	s.set_flag("paper_walkable")
	for c in OLD_CHECKPOINTS:
		if s.has_flag(c[0]):
			for f in c[2]:
				s.set_flag(f)
			if s.map == "office":
				s.map = c[1]
				s.position = Vector3.INF
				s.facing = Vector2.DOWN
			return true
	# Before the morning: the walk home.
	s.set_flag("paper_walk_home")
	return true


# --- Building --------------------------------------------------------------


## The map is loaded: add what the chapter needs to Chapter 1's maps.
func open() -> void:
	var s := Game.state
	if room.map_id in DOORS:
		for d in DOORS[room.map_id]:
			_add_spot(d[0], d[1], d[2], "paper_morning")
	if not active(s):
		return
	Visitor.add(room)
	if room.map_id == "harbour" and s.has_flag("trust_signed"):
		# Keep the kennel drive open between the bow and the barrow.
		_quay_prop("tug_skiff", Vector3(11.78, 0, -1.65), Vector3(2.94, 1, 0.78))
		_quay_prop("fish_barrow", Vector3(15.56, 0, -1.1), Vector3(1.73, 0.85, 0.58))
		_quay_prop("towline", Vector3(14.42, 0, 1.85))
		if not s.knows("breakwater"):
			_add_person("Tug", "spar_tug", "breakwater", Vector3(13.6, 0, 1.38), "left")
			_add_person("Deckhand", "trust_deckhand", "deckhand", Vector3(15.15, 0, 0.92), "left")
		if not s.has_flag("trust_cards_reports"):
			# Wears the dock worker's sprite, but it's the ferry clerk over the prompt.
			_add_person("FerryClerk", "trust_ferry", "worker", Vector3(-3.9, 0, 1.15), "left").set_meta("speaker", "ferry_clerk")
	if room.map_id == "harbour" and s.has_flag("knew_letter") and not s.knows("thistlehop"):
		_add_person("Clover", "garden_clover", "thistlehop", CLOVER, "right").set_pose("nibble")
	if s.has_flag("trust_signed") and not s.has_flag("trust_nell_done"):
		if room.map_id == "cannery":
			_add_person("Lane", "trust_lane_steps", "lane", Vector3(-4.2, 0, -1.25), "left")
		elif room.map_id == "office":
			_add_person("Lane", "trust_lane_counter", "lane", Vector3(2.25, 0, -0.55), "left")
	if room.map_id == "cannery" and s.has_flag("trust_signed") and not s.has_flag("chapter_five_done"):
		_add_person("Lad", "trust_lad", "lad", Vector3(3.4, 0, 1.6), "left")
		_add_person("Rivetusk", "", "rivetusk", Vector3(4.72, 0, 1.32), "left")
	if s.has_flag("missing_visit_done"):
		match room.map_id:
			"kennels": _add_person("Grace", "missing_guide", "grace", Vector3(4.23, 0, -1.84), "right")
			"records": _add_person("Grace", "missing_guide", "grace", Vector3(1.19, 0, -1.84), "right")
			"marsh":
				_add_person("Grace", "missing_guide", "grace", Vector3(25.15, 0, 1.06), "right")
				var moss := _add_person("Moss", "spar_moss", "cairnram", Vector3(15.7, 0, 3.45), "right")
				moss.set_pose("graze")
	if room.map_id == "harbour" and s.has_flag("missing_office"):
		_add_spot("west_sign", Vector3(-23.4, 0, 0.23), Vector3(0.75, 2, 1.1))
	if room.map_id == "practice":
		room.wick.hide()
		room.get_node("Triggers/MissingDesk").action_text = "Ask the vet"
		room.get_node("Triggers/MissingPhone").action_text = "Phone"
	if s.has_flag("paper_morning"):
		match room.map_id:
			"harbour":
				_add_spot("quay_board", Vector3(-22.36, 0, -3.71), Vector3(1.6, 2, 0.5)).action_text = "Read jobs"
				_add_spot("quay_stall", Vector3(-18.7, 0, -3.06), Vector3(3, 2, 0.62)).action_text = "Visit stall"
				_add_solid("Stall", Vector3(-18.7, 0.45, -3.58), Vector3(3, 0.9, 0.9))
			"marsh_road":
				_add_spot("quay_key", Vector3(-7.4, 0, 3.49), Vector3(1.5, 1, 0.42)).hidden_if_flag = "key_found"
			"kennels":
				_add_spot("quay_towels", Vector3(-1.96, 0, -2.15), Vector3(0.7, 1, 0.48)).hidden_if_flag = "towels_taken"
			"feed_room":
				_add_spot("towel_bench", Vector3(-2.91, 0, 0.32), Vector3(0.45, 1, 1.34)).hidden_if_flag = "towels_left"
	match room.map_id:
		"cottage":
			_add_person("Kit", "paper_kit", "kit", Vector3(-2.75, 0, 1.0), "left")
			_add_solid("PhoneTable", Vector3(2.92, 0.4, 3.2), Vector3(0.7, 0.8, 0.5))
			_add_spot("paper_phone", Vector3(2.92, 0, 2.8), Vector3(0.9, 1.8, 0.5)).action_text = "Use the phone"
		"cannery":
			_add_person("Kit", "paper_kit", "kit", Vector3(-6.6, 0, -0.4), "left")
	var kettle := room.get_node_or_null("Triggers/KennelKettle") as Trigger
	if kettle:
		kettle.action_text = "Rest"
	var phone := room.get_node_or_null("Triggers/FeedPhone") as Trigger
	if phone:
		phone.action_text = "Use the phone"


## Everyone is in place: the art side dresses the map for the time of day.
func furnish() -> void:
	var own := room.map_id in MAPS or room.map_id in ["practice", "west_road", "grace_home", "vale_home"]
	# Chapter 1's maps keep their own look on the title and in the benchmark.
	if not own and not (room.run_dialogue and room.map_id in REUSED and active(Game.state)):
		return
	var when := time_of_day(Game.state)
	room.set_meta("paper_time", when if when != "" else "day")
	load(SCENERY).dress(room)


func _add_spot(label: String, at: Vector3, size: Vector3, requires := "") -> Trigger:
	var t := Trigger.new()
	t.name = label.to_pascal_case()
	t.prompt_point = {
		"quay_key": Vector3(-7.4, 0.49, 3.61),
		"quay_towels": Vector3(-1.89, 0.48, -2.24),
		"towel_bench": Vector3(-3.19, 0.82, 0.35),
		"quay_board": Vector3(-22.36, 1.46, -3.71),
		"quay_stall": Vector3(-18.7, 2.71, -3.58),
	}.get(label, Vector3.INF)
	t.trigger_id = label
	t.dlg_label = label
	t.requires_flag = requires
	t.size = size
	t.position = at + Vector3(0, size.y / 2.0, 0)
	t.collision_layer = 0
	t.collision_mask = 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.name = "Shape"
	t.add_child(shape)
	room.get_node("Triggers").add_child(t)
	return t


func _quay_prop(id: String, at: Vector3, size := Vector3.ZERO) -> void:
	var prop := WorldScale.sprite(load("res://art/world/props/%s.png" % id))
	prop.name = id
	prop.position = at
	room.get_node("Props").add_child(prop)
	if size != Vector3.ZERO:
		_add_solid(id, at + Vector3.UP * size.y * 0.5, size)


func _add_solid(id: String, centre: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Solid" + id
	body.position = centre
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	room.get_node("World").add_child(body)


## Somebody to talk to, made the way the map builder makes them.
func _add_person(node: String, label: String, frames: String, at: Vector3, facing: String) -> Npc:
	var n := Npc.new()
	n.name = node
	n.frames_dir = "res://art/world/chars/" + frames
	n.dlg_label = label
	n.start_facing = facing
	n.foot_inset_px = 8
	n.position = at
	n.collision_layer = 1
	n.collision_mask = 1
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	shape.shape = cap
	shape.position.y = 0.8
	n.add_child(shape)
	var tex: Texture2D = load("res://art/world/fx/shadow_person.png")
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = WorldScale.facade_size(tex)
	shadow.mesh = quad
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shadow.material_override = m
	shadow.position.y = 0.02
	n.add_child(shadow)
	room.get_node("Npcs").add_child(n)
	return n


# --- Story -----------------------------------------------------------------


## Plays the scene due on arrival, if there is one.
func arrive() -> bool:
	var label := _arrival()
	if label == "":
		return false
	room.play_scene(label)
	return true


func _arrival() -> String:
	var s := Game.state
	if not active(s) or s.has_flag("chapter_two_done"):
		return ""
	var f := func(flag: String) -> bool: return s.has_flag(flag)
	match room.map_id:
		"cottage":
			if f.call("paper_will") and not f.call("help_agreed"):
				return "paper_will"
			if (f.call("home_next") or f.call("paper_cottage")) and not f.call("paper_will"):
				return "paper_cottage_return"
			if f.call("paper_slept") and not f.call("records_next"):
				return "paper_morning"
			if f.call("paper_walk_home") and not f.call("paper_slept"):
				return "paper_night"
		"records":
			if f.call("records_next") and not f.call("counter_ready"):
				s.set_flag("at_records")
				return "paper_counter" if f.call("kit_tomorrow") else "paper_queue"
		"marsh_road":
			if f.call("paper_road") and not f.call("pen_open"):
				return "paper_road"
		"marsh_pen":
			if f.call("pen_open") and not f.call("at_pen"):
				return "paper_pen"
			if f.call("vet_called") and not f.call("home_next"):
				return "paper_confirmed"
		"feed_room":
			if f.call("feed_call") and not f.call("vet_called") and not f.call("bed_confirmed"):
				return "paper_vet_phone"
		"kit_home":
			if f.call("kit_home_next") and not f.call("mum_visit"):
				return "paper_mum_stop"
		"cannery":
			if f.call("works_next") and not f.call("chapter_two_done"):
				return "paper_shift_gate"
	return ""


## What a Chapter 2 person or hotspot says now. "" leaves it to the Place.
func scene_for(label: String) -> String:
	var s := Game.state
	var f := func(flag: String) -> bool: return s.has_flag(flag)
	match label:
		"paper_kit":
			return _kit()
		"paper_sam":
			if (f.call("counter_ready") or f.call("paper_records")) and not f.call("kennels_next"):
				# Kit's call to dispatch splits the counter into three visits.
				if not f.call("dispatch_hold"):
					return "paper_records"
				if not f.call("cards"):
					return "paper_sam_index"
				return "paper_return_records" if not f.call("sam_approved") else "paper_sam_waiting"
			if f.call("kennels_next") and not f.call("sam_approved"):
				return "paper_return_records"
			return "paper_sam_after"
		"paper_worker":
			return "paper_worker_after"
		"paper_driver":
			if room.map_id == "marsh_road":
				return "paper_road"
			return "paper_driver_pen"
		"paper_dog":
			return "paper_dog_path"
		"road_layby":
			return "paper_road"
		"pen_path":
			return "paper_path_blocked"
		"paper_w42":
			if f.call("feed_call") and not f.call("bed_confirmed") and not f.call("vet_called"):
				return "paper_watch"
			return "paper_w42_look"
		"paper_mum":
			return "paper_mum_after" if f.call("mum_visit") else "paper_mum_day"
		"paper_phone":
			if f.call("help_agreed") and not f.call("placed_call"):
				return "paper_dial_vet"
			return "paper_phone_quiet"
		"ring_rest":
			if f.call("paper_walk_home") and not f.call("paper_slept"):
				return "paper_seal"
		"wick_idle":
			if room.map_id == "cottage" and f.call("help_agreed") and not f.call("placed_call"):
				return "paper_stair"
	return ""


func _kit() -> String:
	var s := Game.state
	match room.map_id:
		"records":
			if s.has_flag("counter_ready") and not s.has_flag("paper_records"):
				return "paper_kit_counter"
			if s.has_flag("dispatch_hold") and not s.has_flag("dispatch_copy"):
				return "paper_hold" if s.has_flag("cards") else "paper_kit_on_hold"
		"kennels":
			if s.has_flag("kennels_next") and not s.has_flag("marsh_lead"):
				return "paper_kennel"
		"marsh_road":
			return "paper_road"
		"feed_room":
			if s.has_flag("feed_call") and not s.has_flag("vet_called"):
				return "paper_vet_phone"
		"cottage":
			if s.has_flag("help_agreed") and not s.has_flag("placed_call"):
				return "paper_kitchen_again"
		"kit_home":
			return "paper_kit_home"
	return "paper_kit_busy"


## 1 here, 0 not, -1 not this chapter's business.
func presence(npc: Npc) -> int:
	var s := Game.state
	var f := func(flag: String) -> bool: return s.has_flag(flag)
	if npc.dlg_label == "paper_kit" and room.map_id == "kennels" and s.has_flag("light_started"):
		return 1 if s.has_flag("chapter_eight_done") else 0
	if npc.dlg_label == "missing_guest" and s.has_flag("fire_started"):
		return 0
	if npc.dlg_label in ["spar_tug", "trust_deckhand"]:
		return 1 if s.has_flag("trust_signed") and not s.knows("breakwater") else 0
	if npc.dlg_label == "fire_mouse":
		return Visitor.presence(s)
	if npc.dlg_label == "garden_clover":
		return 1 if s.has_flag("knew_letter") and not s.knows("thistlehop") else 0
	if npc.dlg_label == "trust_ferry":
		return 1 if s.has_flag("trust_cards_ear") and not s.has_flag("trust_cards_reports") else 0
	if npc.dlg_label == "trust_lad":
		return 1 if s.has_flag("trust_signed") and not s.has_flag("chapter_five_done") else 0
	if npc.dlg_label == "knew_croft":
		return 0 if s.has_flag("chapter_six_done") else 1
	if npc.dlg_label in ["trust_lane_steps", "trust_lane_counter"]:
		return 1 if s.has_flag("trust_signed") and not s.has_flag("trust_nell_done") else 0
	if room.map_id == "records" and npc.dlg_label == "paper_worker" and s.has_flag("trust_signed"):
		if s.has_flag("cost_started"):
			return 0
		if not s.has_flag("trust_vale_done"):
			return 0
		if not s.has_flag("trust_bill_done"):
			return 1
	if s.has_flag("trust_signed") and npc.dlg_label in ["kit", "paper_kit"]:
		if room.map_id == "cottage":
			return 1 if s.has_flag("trust_cards_reports") and not s.has_flag("trust_cards_done") else 0
		if room.map_id == "records":
			return 1 if not s.has_flag("trust_bill_done") else 0
		return 1 if room.map_id == "kennels" else 0
	if npc.dlg_label == "spar_moss":
		return 1 if s.has_flag("missing_solved") and not s.knows("cairnram") else 0
	if npc.dlg_label == "west_road_wall":
		return 1 if s.has_flag("missing_office") and not s.has_flag("west_road_wall_won") else 0
	if npc.dlg_label == "missing_guide":
		var next := preload("res://world/chapter_three.gd").destination(s)
		return 1 if next.get("map") == room.map_id and not s.has_flag("missing_solved") else 0
	if room.map_id == "west_road":
		if npc.dlg_label == "missing_grace" and not s.has_flag("grace_called"):
			return 0
		return 0 if s.has_flag("missing_practice_done") else 1
	if s.has_flag("missing_started") and npc.dlg_label in ["kit", "paper_kit"]:
		var at_desk := s.has_flag("missing_letter_read") and not s.has_flag("missing_office")
		return 1 if room.map_id == "kennels" and (at_desk or s.has_flag("missing_practice_done")) else 0
	if room.map_id == "harbour" and npc.dlg_label == "kit":
		# Kit spends the chapter at records, the kennels and the pen.
		# After it she has work, and nothing left to say about Chapter 1.
		return 0 if f.call("paper_morning") else -1
	var here := true
	match [room.map_id, npc.dlg_label]:
		["records", "paper_kit"]:
			here = f.call("records_next") and not f.call("kennels_next")
		["records", "paper_worker"]:
			here = f.call("wage_dispute")
		["kennels", "paper_kit"]:
			here = f.call("kennels_next") and not f.call("marsh_lead")
		["marsh_road", "paper_driver"], ["marsh_road", "paper_dog"]:
			here = van_on_road(s)
		["marsh_road", "paper_kit"]:
			here = f.call("marsh_lead") and not f.call("paper_road")
		["marsh_pen", "paper_w42"]:
			here = not f.call("home_next")
		["marsh_pen", "paper_driver"]:
			here = f.call("pen_open") and not f.call("home_next")
		["marsh_pen", "paper_kit"]:
			here = f.call("pen_open") and not f.call("home_next") \
					and not (f.call("feed_call") and not f.call("bed_confirmed") and not f.call("vet_called"))
		["feed_room", "paper_kit"]:
			here = f.call("feed_call") and not f.call("bed_confirmed") and not f.call("vet_called")
		["kit_home", "paper_kit"]:
			here = f.call("kit_home_next") and not f.call("works_next")
		["cottage", "paper_kit"]:
			var morning: bool = f.call("paper_slept") and f.call("kit_tomorrow") and not f.call("records_next")
			var afternoon: bool = f.call("home_next") and not (f.call("kit_home_next") or f.call("works_next") or f.call("chapter_two_done"))
			here = morning or afternoon
		["cannery", "paper_kit"]:
			here = f.call("works_next") and not f.call("chapter_two_done")
		_:
			return -1
	return 1 if here else 0


## Runs after every conversation, with the dialogue's flags settled.
func refresh() -> void:
	var s := Game.state
	if room.map_id == "kennels" and s.has_flag("fire_started"):
		Visitor.refresh(room)
	var art := room.get_node_or_null("World/PaperScenery")
	if art:
		art.refresh(room)
	var van := room.get_node_or_null("World/SolidVan") as Node3D
	if van:
		for c in van.find_children("*", "CollisionShape3D", true, false):
			c.disabled = not van_on_road(s)
	if room.map_id == "records":
		var kit := room.get_node_or_null("Npcs/Kit") as Npc
		if kit and s.has_flag("counter_ready"):
			# On hold to dispatch, she waits by the telephone at the far end.
			var on_phone := s.has_flag("dispatch_hold") and not s.has_flag("dispatch_copy")
			kit.position = Vector3(3.7, 0, -2.0) if on_phone else Vector3(1.2, 0, -2.0)
			kit.face_toward(kit.global_position + Vector3.FORWARD)


## "@pose paper <cue>": documents, checkpoints and the three cut-aways.
func pose(actor: String, cue: String) -> bool:
	if actor != "paper":
		if actor != "kit" or room.map_id not in ["marsh_road", "marsh_pen"]:
			return false
		var who := room.actor_named(actor) as Npc
		if cue == "leave" and who:
			room.encounters.depart(who, Vector2.RIGHT)
			return true
		if cue == "return" and who:
			who.set_present(true)
			return true
		return false
	if cue == "companion" and room.map_id == "marsh_road":
		# Keep the driver, van and the dog at the pen path in the same shot.
		room.acting._close_up(Vector3(9.2, 0.12, 0.65), 26, 23)
	if cue == "checkpoint":
		Game.autosave()
		return true
	if cue in CINEMA:
		if desk:
			desk.display(cue)
		_cut_away(cue)
		return true
	_end_cut_away()
	match cue:
		"office":
			_mayor_arrives()
		"depart":
			_mayor_leaves()
	if not desk:
		desk = Desk.new()
		room.add_child(desk)
	desk.display(cue)
	return true


func _mayor_arrives() -> void:
	if is_instance_valid(harrow):
		return
	harrow = Npc.new()
	harrow.frames_dir = "res://art/world/chars/harrow"
	harrow.foot_inset_px = 8
	harrow.start_facing = "left"
	harrow.position = room.rook.position + Vector3(1.6, 0, 0.08)
	room.add_child(harrow)
	room.wick.story_mark = room.rook.position + Vector3(0.78, 0, 0.28)


func _mayor_leaves() -> void:
	if not is_instance_valid(harrow):
		return
	harrow.queue_free()
	harrow = null
	room.wick.story_mark = Vector3.INF


func _cut_away(cue: String) -> void:
	if not ResourceLoader.exists(SET_PIECE):
		return
	if not cinema:
		cinema = load(SET_PIECE).new()
		cinema.name = "PaperCutAway"
		room.add_child(cinema)
	if cinema.has_method("cut"):
		cinema.cut(CINEMA[cue])
	if cinema.has_method("direct"):
		cinema.direct(cue)


func _end_cut_away() -> void:
	if cinema:
		cinema.queue_free()
		cinema = null
		room.rig.get_node("Camera").make_current()


## The conversation is over: put the map back and move the story on.
func after_dialogue(_label: String) -> Array:
	_end_cut_away()
	if desk:
		desk.queue_free()
		desk = null
	_mayor_leaves()
	var s := Game.state
	if s.has_flag("paper_requested"):
		# The ledger's menu asked for the chapter. It opens at the desk.
		s.set_flag("paper_requested", false)
		room.play_scene.call_deferred("paper_start")
		return []
	if room.map_id == "cottage" and s.has_flag("paper_slept") and not s.has_flag("paper_morning"):
		# Morning: the same kitchen by daylight, behind a fade.
		return ["cottage", room.rook.global_position, room.rook.facing_vec, ""]
	return []


func before_battle(_battle_id: String) -> void:
	Visitor.land_kit(room)
	room.acting.finish()


func after_battle(battle_id: String, result: String) -> void:
	if result == "won" and battle_id.begins_with("wild_"):
		# Back on the next visit, like the marsh's own.
		var animal := room.find_npc(battle_id)
		if animal:
			animal.set_meta("resting", true)
			animal.set_present(false)
	elif result == "won" and battle_id == "west_road_wall":
		for n: Npc in room.npcs():
			if n.dlg_label == battle_id:
				n.set_present(false)
