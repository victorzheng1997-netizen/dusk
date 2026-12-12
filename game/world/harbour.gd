class_name Harbour
extends Node3D
## The shared Greyhallow story layer: talking, examining, step triggers, the
## dialogue box, case file and pause menu, autosaves and dev flags. Ported
## from the 2D Overworld; movement itself lives in Walker.

signal dialogue_requested(label: String)

const DialogueBoxScene := preload("res://dialogue/dialogue_box.tscn")
const BattleSceneRes := preload("res://battle/battle_scene.tscn")
const CaseFileScene := preload("res://case/case_file_ui.tscn")
const PauseScene := preload("res://ui/pause_menu.tscn")
## How far Rook can reach (feet to feet, or feet to a trigger box), metres.
const REACH := 1.3
## Half-angle off Rook's facing that still counts as "in front".
const FACE_CONE_DEG := 55.0
## Feet inside the boundary walls and no higher than the top terrace. The
## ground runs on past the walls, so a save out there must not count.
const WALKABLE := AABB(Vector3(-24, -0.5, -20), Vector3(48, 4.9, 34))

## Off for anything that only needs the world (tests, the benchmark): no
## dialogue box, no intro, no autosave.
@export var run_dialogue := true
## Dev start-up flags; empty means read them from the command line.
var dev_args := PackedStringArray()

var gull_scene: GullScene
var _congregation := false
var _hint: Label
var _stationary := 0.0
var acting: HarbourActing
var dialogue: DialogueBox
var battle: BattleScene
var case_ui: CaseFileUI
var pause_menu: PauseMenu
var _dev_label := ""
var _dev_battle := ""
var _dev_case := false
var _dev_start := false
var _dev_shot := ""
## Scripted presses for captures: [[physics tick, action], ...].
var _dev_keys: Array = []
var _tick := 0
var _held := ""
var _held_frame := 0

@onready var rook: Walker = $Rook
@onready var wick: Walker = $Wick
@onready var stage := get_node_or_null("BattleStage") as BattleStage
@onready var map_id: String = get_meta("map_id", "harbour")


func _ready() -> void:
	Game.options.apply_graphics(self)
	# Keep the congregation in their pews until Rook leaves the room.
	_congregation = Game.state.has_flag("funeral_pending") and not Game.state.has_flag("service_done")
	if map_id == "churchyard":
		$World/Bus.visible = _congregation and not Game.state.has_flag("bus_arrived")
	for t in triggers():
		t.body_entered.connect(_on_trigger_entered.bind(t))
	if run_dialogue:
		refresh()  # the lad's gate is only solid while he's there
		_restore_rook()
		Game.saving.connect(_record_rook)
	var crossing := get_tree().root.has_node("MapPassage")
	if not crossing:
		_apply_dev_args()
	refresh()
	if not run_dialogue:
		return
	if map_id == "harbour":
		gull_scene = GullScene.new()
		gull_scene.name = "GullScene"
		add_child(gull_scene)
	dialogue = DialogueBoxScene.instantiate()
	add_child(dialogue)
	_hint = Label.new()
	_hint.position = Vector2(458, 308)
	_hint.size = Vector2(166, 36)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.add_theme_stylebox_override("normal", UiArt.frame("nameplate"))
	_hint.add_theme_color_override("font_color", Color("#F8C786"))
	_hint.hide()
	dialogue.add_child(_hint)
	Game.busy_changed.connect(func(busy: bool):
		if busy:
			_hint.hide()
			_stationary = 0.0
	)
	dialogue_requested.connect(_run_dialogue)
	dialogue.people = _people_on_screen
	dialogue.request_pose.connect(dialogue_pose)
	dialogue.request_icon.connect(dialogue_icon)
	if stage:
		battle = BattleSceneRes.instantiate()
		add_child(battle)
		dialogue.request_battle.connect(_on_battle)
	dialogue.request_befriend.connect(_on_befriend)
	case_ui = CaseFileScene.instantiate()
	add_child(case_ui)
	case_ui.deduction_dialogue.connect(_on_deduction_dialogue)
	pause_menu = PauseScene.instantiate()
	add_child(pause_menu)
	pause_menu.open_case_file.connect(func(): case_ui.open.call_deferred())
	var sound := HarbourSound.new()
	sound.name = "HarbourSound"
	sound.works = map_id in ["cannery", "office"]
	sound.indoors = map_id in ["office", "chapel", "cottage", "bedroom", "inn", "inn_room"]
	sound.tavern = map_id == "inn"
	sound.marsh = map_id == "marsh"
	sound.hilltop = map_id == "churchyard"
	add_child(sound)
	sound.bind(rook, wick, dialogue, case_ui)
	acting = HarbourActing.new()
	acting.name = "Acting"
	add_child(acting)
	dialogue.request_sound.connect(acting.sound)
	if map_id in ["inn", "inn_room"]:
		var life := preload("res://world/inn_life.gd").new()
		life.name = "InnLife"
		add_child(life)
	if Game.state.has_flag("prologue_pending") and map_id in ["cottage", "churchyard"]:
		var memory := preload("res://world/prologue.gd").new()
		memory.name = "Prologue"
		add_child(memory)
	Game.autosave()
	if crossing:
		return # MapPassage calls arrive once the curtain has lifted.
	if _dev_label != "":
		_run_dialogue.call_deferred(_dev_label)
	elif _dev_case:
		case_ui.open.call_deferred()
	elif _dev_battle != "":
		Game.busy = true
		_on_battle.call_deferred(_dev_battle)
	elif not _dev_start and map_id == "harbour" and not Game.state.has_flag("funeral_pending") and not Game.state.has_flag("intro_done") and Game.story.has("intro"):
		_run_dialogue("intro")
	elif not _dev_start or map_id == "churchyard" or has_node("Prologue"):
		arrive()
	if _dev_shot != "":
		ShotDirector.attach(self, _dev_shot)


func arrive() -> void:
	if has_node("Prologue"):
		$Prologue.arrive()
	elif map_id == "marsh" and not Game.state.has_flag("marsh_arrived"):
		_run_dialogue("marsh_arrival")
	elif map_id == "churchyard" and $World/Bus.visible:
		Game.busy = true
		var bus := $World/Bus as Sprite3D
		# Start high on the bell tower and settle behind the travellers.
		var rig := $CameraRig as CameraRig
		rig.set_physics_process(false)
		var stop := rig.position
		rig.position = Vector3(-3.6, 4.06, -2.72)
		$CameraRig/Camera.fov = 39.0
		rig.reset_physics_interpolation()
		var departure := create_tween()
		departure.tween_interval(0.68)
		departure.tween_callback($HarbourSound.play_cue.bind("bus"))
		departure.tween_property(bus, "position:x", -23.0, 2.88).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		departure.parallel().tween_property(rig, "position", stop + Vector3(0, 0, 0.7), 2.82).set_trans(Tween.TRANS_SINE)
		departure.parallel().tween_property($CameraRig/Camera, "fov", rig.fov, 2.82).set_trans(Tween.TRANS_SINE)
		await departure.finished
		bus.hide()
		$HarbourSound.play_cue("bell")
		await _run_dialogue("arrival")
		rig.set_physics_process(true)
	elif map_id == "chapel" and _congregation:
		_run_dialogue("eulogy")
	elif map_id == "harbour" and Game.state.has_flag("funeral_pending"):
		Game.state.set_flag("funeral_pending", false)
		_run_dialogue("intro")
	elif map_id == "inn_room" and $InnLife.sleeping:
		$InnLife.play()
	elif map_id == "cottage" and Game.state.has_flag("ada_key") and not Game.state.has_flag("homecoming"):
		var visit := CottageHomecoming.new()
		visit.name = "Homecoming"
		add_child(visit)
		visit.play()


func npcs() -> Array:
	return $Npcs.get_children().filter(func(n): return n is Npc)


func triggers() -> Array:
	return $Triggers.get_children().filter(func(n): return n is Trigger)


func find_npc(label: String) -> Npc:
	for n in npcs():
		if n.dlg_label == label:
			return n
	return null


func actor_named(id: String) -> Walker:
	match id:
		"rook":
			return rook
		"wick":
			return wick
	for n in npcs():
		if n.dlg_label == id or n.name.to_lower() == id:
			return n
	return null


## Re-applies flag-driven presence. Call after any dialogue.
func refresh() -> void:
	if map_id == "cannery":
		$World/Latch.visible = not Game.state.has_flag("pike_won")
		$World/Sleeper.visible = Game.state.has_flag("ring_won")
		$World/Pulley.material_override.set_shader_parameter("amp_px",0.0 if Game.state.has_flag("bell_tied") else 4.0)
	if map_id == "marsh":
		$World/Chain.visible = not Game.state.has_flag("gate_open")
	for n in npcs():
		if map_id == "chapel":
			n.set_present(_congregation)
		elif map_id == "churchyard":
			n.set_present(Game.state.has_flag("funeral_pending") and Game.state.has_flag("service_done"))
		else:
			n.set_present(n.is_present(Game.state) and not n.get_meta("resting", false))
	if gull_scene:
		gull_scene.restore()


## For Game.saving: where Rook stands goes in the save.
func _record_rook() -> void:
	Game.state.map = map_id
	Game.state.position = rook.global_position
	Game.state.facing = rook.facing_vec


## Continue: Rook where the save left them, Wick beside them, camera already
## there. Stays at the spawn for a new game, a version 1 save, or a place
## that has since become a wall or a drop.
func _restore_rook() -> void:
	var state := Game.state
	if state.map != map_id or not state.has_position():
		return
	var at := _footing(rook, state.position)
	if not at.is_finite():
		push_warning("saved position %s is no good, using the spawn" % state.position)
		return
	var look := Vector3(state.facing.x, 0, state.facing.y)
	rook.global_position = at
	rook.face_toward(at + look)
	rook.reset_physics_interpolation()
	# Her own place beside Rook, else in front or behind (the pier is narrow).
	# Rook's own spot always has room for her.
	wick.global_position = at
	for side in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		var spot := _footing(wick, at + side * wick.idle_gap)
		if spot.is_finite() and absf(spot.y - at.y) < 0.7:
			wick.global_position = spot
			break
	wick.face_toward(wick.global_position + look)
	wick.reset_physics_interpolation()
	var rig: CameraRig = $CameraRig
	rig.global_position = rig._goal()
	rig.reset_physics_interpolation()


func _footing(who: Walker, p: Vector3) -> Vector3:
	var bounds: AABB = get_meta("walkable", WALKABLE)
	var at := who.footing(p) if bounds.has_point(p) else Vector3.INF
	return at if bounds.has_point(at) else Vector3.INF


## Confirm pressed: whatever Rook faces and is nearest to, within REACH and
## FACE_CONE_DEG. Wick, people and examine spots all compete on distance.
func interact() -> bool:
	if Game.busy:
		return false
	var target := _interaction_target()
	if target.is_empty():
		return false
	if MapPassage.available(target.label):
		MapPassage.cross(self, target.label)
		return true
	if target.actor:
		target.actor.face_toward(rook.global_position)
	dialogue_requested.emit(target.label)
	return true


## Use the same nearby target for the prompt and for confirming it.
func _interaction_target() -> Dictionary:
	var best_label := ""
	var best_d := INF
	var best_actor: Walker = null
	var cands: Array = [[wick, "wick_idle"]] if wick.visible else []
	for n in npcs():
		if n.visible and n.dlg_label != "":
			cands.append([n, n.dlg_label])
	for c in cands:
		var a: Walker = c[0]
		var d := _flat(a.global_position - rook.global_position)
		if d.length() <= REACH and _in_front(d) and d.length() < best_d:
			best_d = d.length()
			best_label = c[1]
			best_actor = a
	for t in triggers():
		if t.kind != "examine" or not t.is_active(Game.state):
			continue
		var dist: float = t.distance_to_point(rook.global_position)
		var toward := _flat(t.global_position - rook.global_position)
		# The box centre must be in front even when Rook stands in the box, or
		# a door answers with Rook's back to it.
		if dist <= REACH and _in_front(toward) and dist < best_d:
			best_d = dist
			best_label = t.dlg_label
			best_actor = null
	return {} if best_label == "" else {"label": best_label, "actor": best_actor}


func _interaction_hint(delta: float) -> void:
	if Vector2(rook.velocity.x, rook.velocity.z).length() > 0.15:
		_stationary = 0.0
		_hint.hide()
		return
	_stationary += delta
	if _stationary < 0.22:
		return
	# Recheck at 10 Hz as Wick settles beside Rook.
	_stationary = 0.12
	var target := _interaction_target()
	_hint.visible = not target.is_empty()
	if _hint.visible:
		var action := "Talk" if target.actor else "Examine"
		if MapPassage.available(target.label):
			action = MapPassage.DOORS[target.label][3]
		elif target.label in ["yard_rest","inn_bed"]:
			action = "Rest"
		elif target.label == "wick_idle":
			action = "Talk to Wick"
		elif target.label in ["gull", "wild_tinclaw", "wild_haarmoth", "ring"]:
			action = "Approach"
		_hint.text = "Z    " + action


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _in_front(d: Vector2) -> bool:
	if d.length() < 0.001:
		return true
	return absf(rad_to_deg(rook.facing_vec.angle_to(d))) <= FACE_CONE_DEG


func _on_trigger_entered(body: Node3D, t: Trigger) -> void:
	if body != rook or t.kind != "step" or Game.busy or not t.is_active(Game.state):
		return
	dialogue_requested.emit(t.dlg_label)


func dialogue_pose(actor: String, pose: String) -> void:
	if map_id == "inn_room" and actor == "wick" and $InnLife.sleeping:
		wick.set_pose(pose)
		return
	if actor == "gull" and gull_scene:
		gull_scene.cue(pose)
		return
	var a := actor_named(actor)
	if a and acting:
		acting.cue(a, pose)
	elif a:
		a.set_pose(pose)


## Screen rectangles of everyone in view, so a menu can keep clear of them.
func _people_on_screen() -> Array:
	var cam := get_viewport().get_camera_3d()
	var found := []
	if cam == null:
		return found
	for who: Node3D in find_children("*", "Walker", true, false):
		if not who.is_visible_in_tree() or cam.is_position_behind(who.global_position):
			continue
		var feet := cam.unproject_position(who.global_position)
		var head := cam.unproject_position(who.global_position + Vector3.UP * (0.9 if who == wick else 1.7))
		var wide := absf(feet.y - head.y) * (1.2 if who == wick else 0.5)
		found.append(Rect2(feet.x - wide * 0.5, head.y, wide, feet.y - head.y).abs())
	return found


func dialogue_icon(actor: String, icon: String) -> void:
	var a := actor_named(actor)
	if a:
		a.show_icon(icon)


func _run_dialogue(label: String) -> void:
	if dialogue.is_open():
		return
	if label == "wick_idle" and map_id != "harbour":
		match map_id:
			"cottage", "bedroom":
				label = "wick_home"
			"inn", "inn_room":
				label = "wick_lantern"
			"marsh":
				label = "wick_reeds"
			"cannery", "office":
				label = "wick_works"
			_:
				label = "wick_away"
	elif label == "keeper_yard" and map_id == "chapel":
		label = "keeper_pew"
	acting.begin(label)
	var by_steps := map_id == "harbour" and label == "deduce_d_sabotage" and rook.global_position.distance_to(HarbourLayout.LANDING) < 2.5
	if by_steps:
		$CameraRig.frame_story(rook.global_position + Vector3(-0.35, -0.08, 0.3), 25.0, 21.0)
	await dialogue.run(label)
	acting.finish()
	if label == "yard_rest" and Game.state.has_flag("yard_rest_pending"):
		Game.state.set_flag("yard_rest_pending",false)
		for c in Game.state.party:
			c.heal_full()
	if label == "inn_bed" and Game.state.has_flag("inn_rest_pending"):
		await $InnLife.rest()
	if gull_scene:
		gull_scene.finish()
	if by_steps:
		$CameraRig.release()
	if label == "deduce_d_sabotage":
		wick.input_override = null
	var lad := find_npc("lad")
	if lad and lad.visible and Game.state.has_flag("lad_gone"):
		_walk_off(lad)
	for id in ["ferris", "pike"]:
		var guard := find_npc(id)
		if guard and guard.visible and not guard.is_present(Game.state):
			_walk_off(guard, true)
	refresh()
	Game.autosave()
	# Approaching from the east can put Rook inside the area before
	# Gull joins. No second body_entered signal will fire in that case.
	if label == "gull" and Game.state.has_flag("gull_befriended"):
		var steps := $Triggers/QuaySteps as Trigger
		if steps.overlaps_body(rook):
			_on_trigger_entered.call_deferred(rook, steps)


## Open the gate immediately. A separate walker takes the path around
## the barrels so the lad's blocking body never travels down the quay.
func _walk_off(lad: Npc, step_aside := false) -> void:
	var walker := Walker.new()
	walker.player_controlled = false
	walker.frames_dir = lad.frames_dir
	walker.foot_inset_px = lad.foot_inset_px
	walker.collision_layer = 0
	walker.collision_mask = 1
	walker.add_child(lad.get_node("Shape").duplicate())
	walker.add_child(lad.get_node("Shadow").duplicate())
	add_child(walker)
	walker.global_position = lad.global_position
	walker.reset_physics_interpolation()
	walker.input_override = Vector2.RIGHT
	walker.face_toward(lad.global_position + Vector3.RIGHT)
	var walk := walker.create_tween()
	if step_aside:
		walker.input_override = Vector2.UP
		walk.tween_interval(0.18)
	else:
		walk.tween_interval(0.65)
		walk.tween_callback(func(): walker.input_override = Vector2.UP)
		walk.tween_interval(1.25)
	walk.tween_property(walker.get_node("Sprite"), "transparency", 1.0, 0.45)
	walk.parallel().tween_property(walker.get_node("Shadow"), "transparency", 1.0, 0.45)
	walk.tween_callback(walker.queue_free)


func _on_deduction_dialogue(label: String) -> void:
	case_ui.close()
	# Solving the pair away from the book leaves the reveal at the desk.
	if label == "deduce_d_payoff" and map_id == "office" and rook.position.distance_to($World/Ledger.position) <= 2.45:
		_run_dialogue("last_page")
	else:
		_run_dialogue(label)


func _on_battle(battle_id: String) -> void:
	var enemy: Dictionary = GameData.battle(battle_id).get("enemy", {})
	var result := "lost"
	for c in Game.state.party:
		if not c.fainted() and not c.moves.is_empty():
			if map_id in ["marsh", "cannery"]:
				acting.finish()
			# A creature standing in the yard becomes the fighter itself.
			var animal := find_npc(battle_id) if battle_id == "ring" or GameData.battle(battle_id).get("wild", false) else null
			if animal:
				animal.hide()
			await stage.enter(battle_id, c.species_id, enemy.get("species", ""))
			result = await battle.start(battle_id, stage)
			await stage.exit()
			if animal and (battle_id == "ring" or result in ["left", "lost"]):
				animal.show()
			break
	var label := Game.handle_battle_end(battle_id, result)
	if map_id == "marsh" and result == "won" and battle_id.begins_with("wild_"):
		# A beaten wild animal returns on the next visit. No permanent
		# gate closes on a player who accidentally knocks one out.
		var animal := find_npc(battle_id)
		if animal:
			animal.set_meta("resting", true)
			animal.set_present(false)
	if result == "lost":
		place_after_loss(battle_id)
	if map_id == "cannery":
		acting.begin(battle_id)
	elif map_id == "marsh" and battle_id == "marsh_gate":
		acting.begin("ferris")
	if dialogue.is_open():
		# The original run owns the autosave, including the follow-up.
		dialogue.resume(label)
	else:
		# --dev-battle skipped the opening conversation.
		print("dev battle: ", result, " -> ", label)
		if label != "":
			_run_dialogue(label)
		else:
			Game.busy = false


func place_after_loss(battle_id: String) -> void:
	var npc := find_npc(GameData.battle(battle_id).get("opponent", ""))
	if not npc or not HarbourLayout.ARENAS.has(battle_id):
		return
	var centre: Vector3 = HarbourLayout.ARENAS[battle_id].centre
	var offset := npc.global_position.direction_to(centre)
	rook.velocity = Vector3.ZERO
	rook.global_position = npc.global_position + offset
	rook.face_toward(npc.global_position)
	rook.reset_physics_interpolation()
	wick.velocity = Vector3.ZERO
	wick.global_position = rook.global_position + offset
	wick.face_toward(npc.global_position)
	wick.reset_physics_interpolation()
	npc.face_toward(rook.global_position)


func _on_befriend(species: String, level: int) -> void:
	if Game.state.party.size() >= DlgRunner.PARTY_MAX:
		return
	var c := Creature.create(species, level)
	if c:
		Game.state.party.append(c)
		dialogue.show_toast("%s joined the party" % GameData.speaker(species).get("name", c.display_name()))


func _process(_delta: float) -> void:
	_release_dev_key()
	if not run_dialogue or Game.busy:
		return
	_interaction_hint(_delta)
	if Input.is_action_just_pressed("confirm"):
		interact()
	elif Input.is_action_just_pressed("case_file") and not has_node("Prologue"):
		case_ui.open()
	elif Input.is_action_just_pressed("pause"):
		pause_menu.open()


## "120:confirm,180:case_file" -> [[120, "confirm"], [180, "case_file"]];
## [] if any part is malformed.
static func parse_keys(spec: String) -> Array:
	var out := []
	for part in spec.split(",", false):
		var kv := part.strip_edges().split(":")
		if kv.size() != 2 or not kv[0].is_valid_int() or kv[1] == "":
			return []
		out.append([int(kv[0]), kv[1]])
	return out


## Presses each scripted action on its physics tick. It's released on the
## next process frame, so every _process sees exactly one "just pressed"
## even when several physics ticks run between frames.
func _physics_process(_delta: float) -> void:
	if _dev_keys.is_empty():
		return
	_tick += 1
	if _held == "" and _tick >= _dev_keys[0][0]:
		_held = _dev_keys.pop_front()[1]
		_held_frame = Engine.get_process_frames()
		Input.action_press(_held)


func _release_dev_key() -> void:
	if _held != "" and Engine.get_process_frames() > _held_frame:
		Input.action_release(_held)
		_held = ""


func _apply_dev_args() -> void:
	if not OS.is_debug_build():
		return
	var args := dev_args if not dev_args.is_empty() else OS.get_cmdline_user_args()
	var has_position := false
	for a in args:
		if not a.begins_with("--dev-"):
			continue
		_dev_start = true
		if a.begins_with("--dev-label="):
			_dev_label = a.substr(12)
		elif a.begins_with("--dev-battle="):
			var id := a.trim_prefix("--dev-battle=")
			if HarbourLayout.ARENAS.has(id) and not GameData.battle(id).is_empty():
				_dev_battle = id
			else:
				push_warning("Unknown harbour battle: " + id)
		elif a.begins_with("--dev-clues="):
			for c in a.substr(12).split(",", false):
				Game.state.case_file.add_clue(c)
		elif a == "--dev-case":
			_dev_case = true
		elif a.begins_with("--dev-flags="):
			for f in a.substr(12).split(",", false):
				Game.state.set_flag(f)
		elif a.begins_with("--dev-keys="):
			_dev_keys = parse_keys(a.substr(11))
		elif a == "--dev-weather=rain":
			var w := get_node_or_null("CameraRig/Weather") as Weather
			if w:
				w.set_rain(true)
		elif a.begins_with("--dev-shot="):
			_dev_shot = a.substr(11)
		elif a.begins_with("--dev-pos="):
			var p := a.substr(10).split(",")
			if p.size() == 2:
				has_position = true
				rook.global_position = Vector3(float(p[0]), 0.05, float(p[1]))
				wick.global_position = rook.global_position + Vector3(-1, 0, 0)
	if _dev_battle != "" and not has_position and _dev_label == "" and not _dev_case:
		place_after_loss(_dev_battle)
