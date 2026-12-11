class_name Harbour
extends Node3D
## The harbour's story layer: talking, examining, step triggers, the
## dialogue box, case file and pause menu, autosaves and dev flags. Ported
## from the 2D Overworld; movement itself lives in Walker.

signal dialogue_requested(label: String)

const DialogueBoxScene := preload("res://dialogue/dialogue_box.tscn")
const CaseFileScene := preload("res://case/case_file_ui.tscn")
const PauseScene := preload("res://ui/pause_menu.tscn")
## How far Rook can reach (feet to feet, or feet to a trigger box), metres.
const REACH := 1.3
## Half-angle off Rook's facing that still counts as "in front".
const FACE_CONE_DEG := 55.0

## Off for anything that only needs the world (tests, the benchmark): no
## dialogue box, no intro, no autosave.
@export var run_dialogue := true
## Dev start-up flags; empty means read them from the command line.
var dev_args := PackedStringArray()

var dialogue: DialogueBox
var case_ui: CaseFileUI
var pause_menu: PauseMenu
var _dev_label := ""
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


func _ready() -> void:
	for t in triggers():
		t.body_entered.connect(_on_trigger_entered.bind(t))
	_apply_dev_args()
	refresh()
	if not run_dialogue:
		return
	dialogue = DialogueBoxScene.instantiate()
	add_child(dialogue)
	dialogue_requested.connect(_run_dialogue)
	dialogue.request_pose.connect(dialogue_pose)
	dialogue.request_icon.connect(dialogue_icon)
	dialogue.request_battle.connect(_on_battle)
	dialogue.request_befriend.connect(_on_befriend)
	case_ui = CaseFileScene.instantiate()
	add_child(case_ui)
	case_ui.deduction_dialogue.connect(_on_deduction_dialogue)
	pause_menu = PauseScene.instantiate()
	add_child(pause_menu)
	pause_menu.open_case_file.connect(func(): case_ui.open.call_deferred())
	Game.autosave()
	if _dev_label != "":
		_run_dialogue.call_deferred(_dev_label)
	elif _dev_case:
		case_ui.open.call_deferred()
	elif not _dev_start and not Game.state.has_flag("intro_done") and Game.story.has("intro"):
		_run_dialogue("intro")
	if _dev_shot != "":
		ShotDirector.attach(self, _dev_shot)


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
	for n in npcs():
		n.set_present(n.is_present(Game.state))


## Confirm pressed: whatever Rook faces and is nearest to, within REACH and
## FACE_CONE_DEG. Wick, people and examine spots all compete on distance.
func interact() -> bool:
	if Game.busy:
		return false
	var best_label := ""
	var best_d := INF
	var best_actor: Walker = null
	var cands: Array = [[wick, "wick_idle"]]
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
	if best_label == "":
		return false
	if best_actor:
		best_actor.face_toward(rook.global_position)
	dialogue_requested.emit(best_label)
	return true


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
	var a := actor_named(actor)
	if a:
		a.set_pose(pose)


func dialogue_icon(actor: String, icon: String) -> void:
	var a := actor_named(actor)
	if a:
		a.show_icon(icon)


func _run_dialogue(label: String) -> void:
	await dialogue.run(label)
	refresh()
	Game.autosave()


func _on_deduction_dialogue(label: String) -> void:
	case_ui.close()
	_run_dialogue(label)


## Chunk 2 stages the fight; until then the dialogue just carries on.
func _on_battle(_battle_id: String) -> void:
	dialogue.resume()


func _on_befriend(species: String, level: int) -> void:
	if Game.state.party.size() >= 4:
		return
	var c := Creature.create(species, level)
	if c:
		Game.state.party.append(c)


func _process(_delta: float) -> void:
	_release_dev_key()
	if not run_dialogue or Game.busy:
		return
	if Input.is_action_just_pressed("confirm"):
		interact()
	elif Input.is_action_just_pressed("case_file"):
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
	for a in args:
		if not a.begins_with("--dev-"):
			continue
		_dev_start = true
		if a.begins_with("--dev-label="):
			_dev_label = a.substr(12)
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
				rook.global_position = Vector3(float(p[0]), 0.05, float(p[1]))
				wick.global_position = rook.global_position + Vector3(-1, 0, 0)
