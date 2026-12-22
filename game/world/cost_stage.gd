extends RefCounted
## Chapter 7, The Cost of Truth. Places the people and props for the visit
## chapter_seven.gd says is next, frames each conversation and hands the
## camera back afterwards. Story, saves, case notes and sound live elsewhere.
##
## Every setup first retires everyone it added (no label, hidden, not
## solid), then brings back only who the current step needs, so a finished
## visit or a won fight never leaves a second talkable copy behind.
## `hidden_if_flag` also hides each one once their visit flag is set.

const Loft := preload("res://world/cost_loft.gd")
const Practice := preload("res://world/cost_practice.gd")
const Knew := preload("res://world/knew_stage.gd")
const Seven := preload("res://world/chapter_seven.gd")
const Fixtures := preload("res://world/paper_fixtures.gd")
const STAGE_NODE := "CostStage"

## Quay, east of the pier head. Joss writes facing the board on their left.
const BOARD_AT := Vector3(8.68, 0, 1.47)
const JOSS_AT := BOARD_AT + Vector3(1.17, 0, 0.47)
## Pike by the west lamp, away from the pier and the kennel drive.
const PIKE_AT := HarbourLayout.QUAY_PHONE + Vector3(0.85, 0, 0.35)
## County Records, by the notices, clear of the counter and the works ledge.
const SILAS_AT := Vector3(-3.0, 0, -2.45)
const CLERK_AT := Vector3(6.13, 0, -1.94)
## The front edge of the kennel desk top, where the driver's list is read.
const KENNEL_DESK := Vector3(6.0, 0.81, -2.18)
## The ward gate in the cannery yard (crew route).
const GATE := Vector3(0.2, 0, 0.8)
## The ferry slip is the landing steps at the east end of the quay (van route).
const SLIP := HarbourLayout.LANDING


static func _on(s: GameStateData) -> bool:
	return s.has_flag("chapter_six_done") and s.has_flag("cost_started") and not s.has_flag("chapter_seven_done")


## Idempotent. Call when the map opens and after every conversation.
static func setup(room: Harbour) -> void:
	var s := Game.state
	if not s.has_flag("cost_started"):
		return
	_clear_props(room)
	_retire_all(room)
	if not _on(s):
		room.refresh()
		return
	var next := Seven.destination(s)
	match room.map_id:
		"harbour":
			_setup_harbour(room, s, next)
		"records":
			_setup_records(room, s, next)
		"cannery":
			_setup_ramp(room, s, next, false)
	room.refresh()


static func before_dialogue(room: Harbour, label: String) -> void:
	if not label.begins_with("cost_"):
		return
	match [room.map_id, label]:
		["kennels", "cost_offer"], ["kennels", "cost_tell"], ["kennels", "cost_manifest"], ["kennels", "cost_choice"], ["kennels", "cost_kit"]:
			var kit := _find_frames(room, "kit")
			if kit:
				Knew._place(kit, Vector3(7.2, 0, -1.75), "left")
			Knew._place(room.rook, Vector3(5.85, 0, -1.55), "right")
			Knew._hold_wick(room, Vector3(4.95, 0, -1.25), "right", "sit")
			Knew._frame(room, Vector3(6.12, 0.36, -1.75), 25.0, 13.0, true)
		["harbour", "cost_joss"]:
			_hide_during(room, "Props/BollardC", _ensure_stage(room))
			var keeper := room.find_npc("keeper")
			if keeper:
				keeper.set_present(false)
			Knew._place(room.rook, JOSS_AT + Vector3(1.0, 0, -0.3), "left")
			Knew._hold_wick(room, BOARD_AT + Vector3(-0.52, 0, 0.84), "right", "sit")
			Knew._frame(room, JOSS_AT + Vector3(0.05, 0.2, 0.05), 24.0, 17.0, true)
		["harbour", "cost_pike"]:
			# Tobias would stand right in front of the lens.
			var tobias := room.find_npc("keeper")
			if tobias:
				tobias.set_present(false)
			# The lamp in front stands further off than a close-up usually reaches.
			room.acting._ghost_posts(PIKE_AT.x - 1.0, PIKE_AT.x + 2.5, PIKE_AT.z + 2.0)
			Knew._place(room.rook, PIKE_AT + Vector3(1.05, 0, -0.25), "left")
			Knew._hold_wick(room, PIKE_AT + Vector3(1.9, 0, 0.15), "left", "sit")
			Knew._frame(room, PIKE_AT + Vector3(0.55, 0.2, -0.05), 26.0, 17.0, true)
		["records", "cost_dispatch"], ["records", "cost_clerk"]:
			Knew._place(room.rook, CLERK_AT + Vector3(-1.05, 0, 0.3), "right")
			Knew._hold_wick(room, CLERK_AT + Vector3(-1.9, 0, 0.75), "right", "sit")
			Knew._frame(room, CLERK_AT + Vector3(-1.24, 0.2, -0.2), 28.0, 12.0, true)
		["records", "cost_silas"]:
			Knew._place(room.rook, SILAS_AT + Vector3(1.2, 0, 0.25), "left")
			Knew._hold_wick(room, SILAS_AT + Vector3(2.05, 0, 0.7), "left", "sit")
			Knew._frame(room, SILAS_AT + Vector3(0.6, 0.2, -0.05), 28.0, 18.0, true)
		["cannery", "cost_ramp"], ["cannery", "cost_finale"]:
			# Clear of the gatepost, so the post never cuts across Rook.
			Knew._place(room.rook, GATE + Vector3(-0.95, 0, 0.5), "right")
			Knew._hold_wick(room, GATE + Vector3(-1.75, 0, 0.95), "right", "")
			Knew._frame(room, GATE + Vector3(-0.1, 0.3, 0.1), 26.0, 19.0, true)
		["harbour", "cost_ramp"], ["harbour", "cost_finale"]:
			# Park behind the cast for the close shot only. No new obstacle on the quay.
			var truck := Fixtures.new()
			truck.name = "SlipVan"
			for path in ["Props/GullBoat", "Props/LampGate", "GullScene/Guide"]:
				_hide_during(room, path, truck)
			var gull := room.find_npc("gull")
			if gull:
				gull.set_present(false)
			_ensure_stage(room).add_child(truck)
			truck.scenery = truck
			truck._van()
			truck.position = SLIP + Vector3(-3.85, 0, -1.38)
			Knew._place(room.rook, SLIP + Vector3(-2.6, 0, -0.75), "right")
			Knew._hold_wick(room, SLIP + Vector3(-3.3, 0, -0.45), "right", "")
			Knew._frame(room, SLIP + Vector3(-1.0, 0.3, -0.8), 26.0, 19.0, true)


static func _hide_during(room: Harbour, path: String, owner: Node) -> void:
	var prop := room.get_node_or_null(path) as Node3D
	if prop and prop.visible:
		prop.hide()
		owner.tree_exited.connect(prop.show, CONNECT_ONE_SHOT)


## Clear the combat lanes, then restore the shot before the result line.
static func battle_view(room: Harbour, fighting: bool) -> void:
	var stage := room.get_node_or_null("World/CostStage")
	if stage:
		stage.visible = not fighting
	if fighting or not room.dialogue.is_open():
		return
	var aim := SLIP + Vector3(-1.0, 0.3, -0.8) if room.map_id == "harbour" else GATE + Vector3(-0.1, 0.3, 0.1)
	Knew._frame(room, aim, 26.0, 19.0, true)


static func after_dialogue(room: Harbour, label: String) -> void:
	if not label.begins_with("cost_"):
		return
	_close_ending(room)
	if room.wick:
		room.wick.input_override = null
		room.wick.set_pose("")
	if room.rig:
		room.rig.release(room.rook.global_position)
	setup(room)


static func _close_ending(room: Harbour) -> void:
	var ending = room.get_node_or_null("CostEnding")
	if ending == null:
		return
	var sound := room.get_node("HarbourSound") as HarbourSound
	sound.set_under_roof(false)
	sound.score.hold(&"cost_ending", false)
	if ending is Practice:
		sound.clock.stop()
		sound.clock.bus = &"Ambience"
	ending.close()


## "@pose cost <cue>". True when handled.
static func pose(room: Harbour, cue: String) -> bool:
	if cue in ["loft", "practice"]:
		_close_ending(room)
		var cutaway = Practice.new() if cue == "practice" else Loft.new()
		cutaway.name = "CostEnding"
		room.add_child(cutaway)
		cutaway.begin()
		var sound := room.get_node("HarbourSound") as HarbourSound
		sound.set_under_roof(true)
		sound.score.hold(&"cost_ending", true)
		if cue == "practice":
			# The clock is in the room, so the roof must not muffle it.
			sound.clock.bus = &"Effects"
			sound.clock.play()
		return true
	var ending = room.get_node_or_null("CostEnding")
	if ending:
		ending.cue(cue)
		return true
	match cue:
		# Joss at the board: writing, then the chalk goes down.
		"threat":
			Knew._frame(room, JOSS_AT + Vector3(0.64, 0.34, 0), 18, 12, false)
			room.acting._hold(room.rook, "ready")
		"recover":
			room.rook.set_pose("")
			Knew._frame(room, JOSS_AT + Vector3(0.05, 0.2, 0.05), 24, 17, false)
		"escape":
			# The hill road is out of sight from the yard, so the car is only heard.
			# Everyone looks up from the ramp towards it.
			for who in [room.rook, room.wick, room.find_npc("cost_crew")]:
				if who:
					room.acting._face(who, "right")
			Knew._frame(room, GATE + Vector3(0.2, 0.36, -0.3), 28, 21, false)
		"custody":
			var stage := _ensure_stage(room)
			for i in 2:
				var at := SLIP + Vector3(1.26 if i == 0 else -0.64, 0, -0.62 if i == 0 else -0.12)
				# One walks down to Coyle. The other is already with Rook, back to us.
				var from := at + (Vector3(2.1, 0, -0.3) if i == 0 else Vector3.ZERO)
				var officer := Knew._person_prop(stage, "Officer%d" % i, "driver" if i == 0 else "pike", from, true)
				if i == 0:
					Knew.walk_prop(officer.create_tween(), officer.get_child(0), officer, "driver", at, 0.8)
				else:
					var uniform := officer.get_child(0) as Sprite3D
					uniform.texture = preload("res://art/world/chars/pike/idle_up_0.png")
					uniform.material_override = Walker.actor_material(uniform.texture, false)
			Knew._frame(room, SLIP + Vector3(-0.7, 0.36, -0.65), 24, 17, false)
		"books":
			for i in 3:
				var book := _prop(_ensure_stage(room), "Volume%d" % i, "cannery_ledger", SLIP + Vector3(-3.94, 1.13, -2.97 + i * 0.44))
				book.scale = Vector3.ONE * 0.35
				book.rotation.x = -1.38
				book.modulate = Color("#827366")
			Knew._frame(room, SLIP + Vector3(-3.88, 1.08, -2.44), 57, 8, false)
		"chalk":
			var writer := room.find_npc("cost_joss")
			if writer:
				writer.face_direction(Vector2.LEFT)
			_hold(room, "cost_joss", "chalk")
		"ticket":
			_hold(room, "cost_joss", "ticket")
			var diary := _prop(_ensure_stage(room), "Diary", "cannery_ledger", JOSS_AT + Vector3(0, 0.79, 0.12))
			if diary:
				diary.scale = Vector3.ONE * 0.39
		"joss_turn":
			var diary := room.get_node_or_null("World/CostStage/Diary")
			if diary:
				diary.hide()
			var joss := room.find_npc("cost_joss")
			if joss:
				joss.set_pose("")
				joss.face_toward(room.rook.global_position)
		"answer":
			room.acting.props("rook_phone")
		"hang_up":
			room.acting.props("hang")
		"pike_report":
			_hold(room, "cost_pike", "report")
		"pike_lower":
			_hold(room, "cost_pike", "lower")
		"silas_open":
			_hold(room, "cost_silas", "open")
		"silas_notes":
			_hold(room, "cost_silas", "notes")
		"finding":
			_prop(_ensure_stage(room), "Finding", "council_finding", SILAS_AT + Vector3(0.6, 1.0, -0.15))
		"manifest":
			_prop(_ensure_stage(room), "Manifest", "van_manifest", KENNEL_DESK + Vector3(-0.45, 0, 0))
		"claims":
			_prop(_ensure_stage(room), "Claims", "foster_claim", KENNEL_DESK + Vector3(0.45, 0, 0))
		"stamp":
			var beast := _find_frames(room, "rivetusk")
			if beast:
				beast.set_pose("sniff")
		"settle":
			var beast := _find_frames(room, "rivetusk")
			if beast:
				beast.set_pose("")
		"return":
			after_dialogue(room, "cost_return")
		_:
			return false
	return true


# --- Map setups -------------------------------------------------------------


static func _setup_harbour(room: Harbour, s: GameStateData, next: Dictionary) -> void:
	# The board stays once Rook knows whose it is.
	_prop(_ensure_stage(room), "TideBoard", "tide_board", BOARD_AT)
	if next.get("label") == "cost_joss":
		var joss := _person(room, "Joss", "cost_joss", "worker", JOSS_AT, "left", "worker")
		joss.hidden_if_flag = "cost_testimony"
		joss.set_pose("chalk")
	if next.get("label") == "cost_pike":
		var pike := _person(room, "Pike", "cost_pike", "pike", PIKE_AT, "right", "pike")
		pike.hidden_if_flag = "cost_pike"
	if s.has_flag("cost_van") and next.get("map") == "harbour":
		_setup_ramp(room, s, next, true)


static func _setup_records(room: Harbour, s: GameStateData, next: Dictionary) -> void:
	# The dock worker no longer queues at the ledge. Joss is at the board.
	var worker := room.find_npc("paper_worker")
	if worker:
		worker.set_present(false)
	if next.get("label") == "cost_dispatch":
		var clerk := _person(room, "DispatchClerk", "cost_clerk", "dispatch_clerk", CLERK_AT, "left", "dispatch_clerk")
		clerk.hidden_if_flag = "cost_timber"
	if next.get("label") == "cost_silas":
		var silas := _person(room, "Silas", "cost_silas", "harrow", SILAS_AT, "right", "harrow")
		silas.hidden_if_flag = "cost_finding"


## The rescue. Crew route at the cannery gate, van route at the slip.
static func _setup_ramp(room: Harbour, s: GameStateData, next: Dictionary, van: bool) -> void:
	if next.get("scene") != "cost_ramp" or next.get("map") != room.map_id:
		return
	var clear := s.has_flag("cost_clear")
	var at := SLIP if van else GATE
	var stage := _ensure_stage(room)
	for i in 3:
		_prop(stage, "Carrier%d" % i, "travel_carrier",
				at + Vector3((1.0 + i * 0.42) * (1.0 if van else -1.0), 0, -0.45 + i * 0.08))
	_person(room, "RampKit", "cost_ramp_kit", "kit", at + Vector3(-2.0 if van else -1.75, 0, 0.0 if van else -0.15), "right", "kit")
	if not clear:
		var handler := _person(room, "Handler", "cost_ramp", "handler", at + Vector3(-1.3 if van else 1.95, 0, -0.1), "left", "handler")
		handler.hidden_if_flag = "cost_clear"
		var beast := _person(room, "Rivetusk", "", "rivetusk", at + Vector3(-0.55 if van else 0.9, 0, 0.25), "left", "")
		beast.hidden_if_flag = "cost_clear"
	if van:
		var coyle := _person(room, "Coyle", "cost_ramp" if clear else "", "coyle", at + Vector3(0.4, 0, -0.75), "left", "coyle")
		coyle.hidden_if_flag = "chapter_seven_done"
	else:
		_person(room, "Crew", "cost_crew", "crew_member", at + Vector3(-2.75, 0, 0.3), "right", "crew_member")
		if clear:
			_person(room, "Foreman", "cost_ramp", "foreman", at + Vector3(1.1, 0, -0.2), "left", "foreman")


# --- Helpers ----------------------------------------------------------------


## Flag that is always set while the stage is on, so refresh keeps a retired
## person hidden.
const RETIRED := "cost_started"


## Adds someone once. A second setup finds them by node name, puts them back
## on their mark and gives them their label again. Anyone setup does not ask
## for stays retired: no label, hidden, not solid.
static func _person(room: Harbour, node: String, label: String, frames: String, at: Vector3,
		facing: String, speaker: String) -> Npc:
	var n := room.get_node("Npcs").get_node_or_null(node) as Npc
	if n == null or not n.has_meta("cost_stage"):
		n = room.chapter_two._add_person(node, label, frames, at, facing)
		n.set_meta("cost_stage", true)
	else:
		Knew._place(n, at, facing)
	n.dlg_label = label
	n.hidden_if_flag = ""
	n.set_pose("")
	if speaker != "":
		n.set_meta("speaker", speaker)
	n.set_present(true)
	return n


static func _retire_all(room: Harbour) -> void:
	for n in room.npcs():
		if n.has_meta("cost_stage"):
			n.dlg_label = ""
			n.hidden_if_flag = RETIRED
			n.set_pose("")
			n.set_present(false)


## A visible person by sprite folder (Kit carries different labels by map).
static func _find_frames(room: Harbour, frames: String) -> Npc:
	var dir := "res://art/world/chars/" + frames
	for n in room.npcs():
		if n.visible and n.frames_dir == dir:
			return n
	return null


## Skips a missing prop instead of failing the scene.
static func _prop(parent: Node3D, node_name: String, key: String, at: Vector3) -> Sprite3D:
	if not ResourceLoader.exists("res://art/world/props/%s.png" % key):
		push_warning("CostStage: no prop %s" % key)
		return null
	var old := parent.get_node_or_null(node_name)
	if old:
		parent.remove_child(old)
		old.free()
	return Knew._prop(parent, node_name, key, at)


static func _hold(room: Harbour, label: String, frame: String) -> void:
	var who := room.find_npc(label)
	if who:
		who.set_pose(frame)


static func _ensure_stage(room: Harbour) -> Node3D:
	var world := room.get_node("World")
	var stage := world.get_node_or_null(STAGE_NODE) as Node3D
	if stage == null:
		stage = Node3D.new()
		stage.name = STAGE_NODE
		world.add_child(stage)
	return stage


static func _clear_props(room: Harbour) -> void:
	var world := room.get_node_or_null("World")
	var old := world.get_node_or_null(STAGE_NODE) if world else null
	if old:
		world.remove_child(old)
		old.free()
