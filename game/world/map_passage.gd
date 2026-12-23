class_name MapPassage
extends CanvasLayer
## Own the input lock and the curtain across the scene change. A failed
## load fades back into the same room. Only the destination saves arrival.

const DOORS := {
	"morning_bus": ["churchyard", Vector3.INF, Vector2.DOWN, "Catch bus"],
	"eight_oclock": ["cottage", Vector3.INF, Vector2.DOWN, ""],
	"laundry_out": [LongOpening.CITY, Vector3.INF, Vector2.DOWN, ""],
	"city_out": [LongOpening.FLAT, Vector3.INF, Vector2.DOWN, ""],
	"flat_out": [LongOpening.BUS, Vector3.INF, Vector2.DOWN, ""],
	"bus_out": ["churchyard", Vector3.INF, Vector2.DOWN, ""],
	"marsh_path": ["marsh", Vector3(-16.5, 0, 2), Vector2.RIGHT, "Marsh"],
	"marsh_out": ["harbour", Vector3(22.7, 0, -0.5), Vector2.LEFT, "Quay"],
	"works_path": ["cannery", Vector3(-8.4, 0, 1), Vector2.RIGHT, "Cannery"],
	"works_out": ["marsh", Vector3(28.75, 0, 2), Vector2.LEFT, "Marsh"],
	"office_door": ["office", Vector3(0, 0, 2.2), Vector2.UP, "Office"],
	"office_out": ["cannery", Vector3(6, 0, -1.65), Vector2.DOWN, "Cannery"],
	"inn_door": ["inn", Vector3(0, 0, 3.32), Vector2.UP, "Enter"],
	"inn_out": ["harbour", Vector3(-9, 0, -2.82), Vector2.DOWN, "Outside"],
	"inn_up": ["inn_room", Vector3(3.3, 0, 1.55), Vector2.UP, "Upstairs"],
	"inn_down": ["inn", Vector3(6.4, 0, 1.38), Vector2.DOWN, "Downstairs"],
	"hill_road": ["churchyard", Vector3(0, 0, 5.32), Vector2.UP, "Chapel"],
	"chapel_door": ["chapel", Vector3(0, 0, 4.4), Vector2.UP, "Enter"],
	"chapel_out": ["churchyard", Vector3(0, 0, -4.25), Vector2.DOWN, "Outside"],
	"quay_road": ["harbour", Vector3(0, 4, -18.5), Vector2.DOWN, "Quay"],
	"ada_door": ["cottage", Vector3(0, 0, 2.4), Vector2.UP, "Enter"],
	"go_out": ["harbour", Vector3(8.5, 0, -3.38), Vector2.DOWN, "Outside"],
	"go_up": ["bedroom", Vector3(3.3, 0, 1.55), Vector2.UP, "Upstairs"],
	"go_down": ["cottage", Vector3(5, 0, 1.15), Vector2.DOWN, "Downstairs"],
	# Chapter 2 (ChapterTwo.DOORS adds the first, third and fifth to Chapter 1's maps).
	"west_sign": ["west_road", Vector3.INF, Vector2.LEFT, "Vet"],
	"west_quay": ["harbour", Vector3(-22.35, 0, 0.25), Vector2.RIGHT, "Quay"],
	"practice_door": ["practice", Vector3.INF, Vector2.UP, "Practice"],
	"practice_out": ["west_road", Vector3(-0.5, 0, -0.75), Vector2.DOWN, "Outside"],
	"town_road": ["records", Vector3.INF, Vector2.UP, "Town"],
	"records_out": ["harbour", Vector3(-22.8, 0, -1.6), Vector2.RIGHT, "Quay"],
	"kennel_drive": ["kennels", Vector3.INF, Vector2.RIGHT, "Kennels"],
	"kennels_out": ["harbour", Vector3(14.6, 0, -4.0), Vector2.DOWN, "Quay"],
	"kit_door": ["kit_home", Vector3.INF, Vector2.UP, "Enter"],
	"kit_out": ["harbour", Vector3(12.8, 4, -17.3), Vector2.DOWN, "Outside"],
	"marsh_road": ["marsh_road", Vector3.INF, Vector2.RIGHT, "Marsh Road"],
	"road_marsh": ["marsh", Vector3(-2.0, 0, -5.6), Vector2.DOWN, "Marsh"],
	"pen_path": ["marsh_pen", Vector3.INF, Vector2.RIGHT, "Holding pen"],
	"pen_out": ["marsh_road", Vector3(14.6, 0, 2.2), Vector2.LEFT, "Marsh Road"],
	"feed_door": ["feed_room", Vector3.INF, Vector2.UP, "Feed room"],
	"feed_out": ["marsh_pen", Vector3(6.9, 0, 0.5), Vector2.DOWN, "Outside"],
	"grace_out": ["cannery", Vector3(-8.4, 0, 1), Vector2.RIGHT, "Cannery"],
	"vale_out": ["records", Vector3(0.0, 0, 2.2), Vector2.UP, "County Records"],
}


static func available(label: String) -> bool:
	if label == "morning_bus":
		return Game.state.has_flag("prologue_pending") and Game.state.has_flag("packed_ticket")
	if label == "marsh_path":
		# Existing saves beyond the marsh keep their route back.
		return Game.state.has_flag("quay_steps_searched") and (
			Game.state.has_flag("marsh_arrived") or Game.state.has_flag("gate_open")
			or (Game.state.has_flag("homecoming") and Game.state.case_file.has_clue("ada_note")))
	if label == "pen_path":
		return Game.state.has_flag("pen_open")
	if label == "works_path":
		return Game.state.has_flag("gate_open")
	if label == "office_door":
		return Game.state.has_flag("ring_won") and Game.state.case_file.has_clue("early_report")
	if label == "inn_up":
		return Game.state.has_flag("met_bryony")
	if label == "quay_road" and Game.state.has_flag("funeral_pending"):
		return Game.state.has_flag("farewell")
	return DOORS.has(label) and (label != "ada_door" or Game.state.has_flag("ada_key"))


static func cross(origin: Node, label: String) -> void:
	var curtain := MapPassage.new()
	curtain.name = "MapPassage"
	origin.get_tree().root.add_child(curtain)
	curtain._change(origin, DOORS[label])


var _shade: ColorRect


## Cover an ending before its camera is retired. Ordinary doors fade from clear.
func cover(opaque := true) -> void:
	Game.busy = true
	layer = 100
	_shade = ColorRect.new()
	_shade.color = Color("#100F1A")
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.modulate.a = 1.0 if opaque else 0.0
	add_child(_shade)


func _change(origin: Node, door: Array) -> void:
	if not _shade:
		cover(false)
	# Load the next room while this one fades, so the dark is shorter.
	var ahead := Game.map_path(_leads_to(door)[0])
	# Not in tests: without a screen Godot can't make textures on two threads at once.
	var loading := DisplayServer.get_name() != "headless" and ResourceLoader.load_threaded_request(ahead) == OK
	var sound := origin.get_node("HarbourSound") as HarbourSound
	sound.score.leaving = true
	var fade := create_tween()
	fade.tween_property(_shade, "modulate:a", 1.0, 0.28)
	fade.parallel().tween_property(sound.water, "volume_db", -56.0, 0.28)
	await fade.finished
	var at: Vector3 = door[1]
	if door[0] == "chapel" and Game.state.has_flag("funeral_pending") and not Game.state.has_flag("service_done"):
		at = Vector3(-0.65, 0, -0.48)
	# The first descent cuts ahead to the water for the wreath scene.
	# Future trips use the connecting path at the top of the steps.
	if door[0] == "harbour" and Game.state.has_flag("funeral_pending"):
		at = HarbourLayout.SPAWN
	var way := _leads_to(door)
	var to: String = way[0]
	var returning: bool = way[1]
	# Held until the change of scene has picked it up.
	var _room: Resource = ResourceLoader.load_threaded_get(ahead) if loading else null
	var err := Game.travel(to, at, door[2])
	if err == OK:
		if to == LongOpening.BUS:
			Game.state.set_flag("heard_pike")
		if returning:
			Game.state.set_flag("prologue_pending", false)
			Game.state.set_flag("prologue_done")
		await get_tree().scene_changed
	else:
		sound.score.leaving = false
		push_error("Opening %s: %s" % [to, error_string(err)])
	await create_tween().tween_property(_shade, "modulate:a", 0.0, 0.32).finished
	Game.busy = false
	if err == OK:
		get_tree().current_scene.arrive()
	queue_free()


## The map a door opens on, and whether it's the bus home to the present.
func _leads_to(door: Array) -> Array:
	# The return bus opens a fresh copy of the same stop nine years later.
	var to: String = door[0]
	var returning: bool = Game.state.has_flag("prologue_pending") and Game.state.map in ["churchyard", LongOpening.BUS] and to == "churchyard"
	# The longer opening has a first night in the city before those years.
	if returning and Game.state.map == "churchyard" and LongOpening.under_way():
		return [LongOpening.LAUNDRY, false]
	return [to, returning]
