class_name Overworld
extends Node2D
## Grid movement, the follower, talking and triggers for one map.
## Reads input only while Game.busy is false.

signal dialogue_requested(label: String)

const TILE := 16
const DialogueBoxScene := preload("res://dialogue/dialogue_box.tscn")
const CaseFileScene := preload("res://case/case_file_ui.tscn")
const BattleSceneRes := preload("res://battle/battle_scene.tscn")
const PauseScene := preload("res://ui/pause_menu.tscn")

## Tests turn this off to check interact() without opening a dialogue.
@export var run_dialogue := true
var dialogue: DialogueBox
var case_ui: CaseFileUI
var battle: BattleScene
var pause_menu: PauseMenu

var grid: MapGrid
var trail: FollowerTrail
@onready var ground: TileMapLayer = $Ground
@onready var player: Actor = $Entities/Rook
@onready var follower: Actor = $Entities/Wick
var camera: Camera2D
var _dev_walk := ""  # debug: queued steps, e.g. "RRRUUL"
var _dev_label := ""
var _dev_case := false
var _dev_battle := ""


func _ready() -> void:
	grid = MapGrid.from_tilemap(ground)
	_apply_dev_args()
	var start := Game.state.cell
	if grid.is_solid(start):
		start = cell_of($PlayerStart)
	place_player(start, Game.state.facing)
	refresh()
	_setup_camera()
	if run_dialogue:
		dialogue = DialogueBoxScene.instantiate()
		add_child(dialogue)
		dialogue_requested.connect(_run_dialogue)
		dialogue.request_pose.connect(_on_pose)
		dialogue.request_icon.connect(_on_icon)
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
		Game.autosave()
		if _dev_label != "":
			_run_dialogue.call_deferred(_dev_label)
		elif not Game.state.has_flag("intro_done") and Game.story.has("intro"):
			_run_dialogue("intro")
		elif _dev_case:
			case_ui.open.call_deferred()
		elif _dev_battle != "":
			_dev_start_battle.call_deferred()


func _on_battle(battle_id: String) -> void:
	var result := await battle.start(battle_id)
	var label := Game.handle_battle_end(battle_id, result)
	if result == "lost":
		place_after_loss(battle_id)
	dialogue.resume(label)


func _dev_start_battle() -> void:
	Game.busy = true
	var result := await battle.start(_dev_battle)
	print("dev battle: ", result, " -> ", Game.handle_battle_end(_dev_battle, result))
	Game.busy = false


func _on_befriend(species: String, level: int) -> void:
	if Game.state.party.size() >= 4:
		return
	var c := Creature.create(species, level)
	if c:
		Game.state.party.append(c)


## After a lost story fight: Rook stands in front of the opponent, facing
## them, ready to talk and try again.
func place_after_loss(battle_id: String) -> void:
	var npc := find_npc(GameData.battle(battle_id).get("opponent", ""))
	if npc == null:
		return
	var occ := occupied()
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		var c: Vector2i = npc.cell + d
		if grid.can_enter(c, occ):
			place_player(c, -d)
			return


func _on_deduction_dialogue(label: String) -> void:
	case_ui.close()
	_run_dialogue(label)


func _run_dialogue(label: String) -> void:
	await dialogue.run(label)
	refresh()
	Game.autosave()


func actor_named(id: String) -> Actor:
	match id:
		"rook":
			return player
		"wick":
			return follower
	for n in npcs():
		if n.dlg_label == id or n.sprite_set == id:
			return n
	return null


func _on_pose(actor: String, pose: String) -> void:
	var a := actor_named(actor)
	if a:
		a.set_pose(pose)


func _on_icon(actor: String, icon: String) -> void:
	var a := actor_named(actor)
	if a:
		a.show_icon(icon)


func place_player(c: Vector2i, face: Vector2i) -> void:
	player.cell = c
	player.facing = face
	var behind := c - face
	if not grid.can_enter(behind, occupied()):
		behind = c
		for d in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			if grid.can_enter(c + d, occupied()):
				behind = c + d
				break
	follower.cell = behind
	follower.facing = face
	trail = FollowerTrail.new(c, behind)
	Game.state.cell = c
	Game.state.facing = face


func cell_of(n: Node2D) -> Vector2i:
	return Vector2i((n.position / float(TILE)).floor())


func npcs() -> Array:
	return $Entities.get_children().filter(func(n): return n is Npc)


func triggers() -> Array:
	return $Triggers.get_children().filter(func(n): return n is Trigger)


func find_npc(label: String) -> Npc:
	for n in npcs():
		if n.dlg_label == label:
			return n
	return null


## Cells blocked by people and creatures that are present.
func occupied() -> Dictionary:
	var out := {}
	for n in npcs():
		if n.visible and n.blocks:
			out[n.cell] = true
	return out


## Re-applies flag-driven visibility. Call after any dialogue.
func refresh() -> void:
	for n in npcs():
		n.visible = n.is_present(Game.state)


## Test and bot seam for one step of movement. Returns true if Rook moved.
func try_step(dir: Vector2i, run := false) -> bool:
	if Game.busy or player.moving or dir == Vector2i.ZERO:
		return false
	player.facing = dir
	Game.state.facing = dir
	var target := player.cell + dir
	if not grid.can_enter(target, occupied()):
		return false
	var from := player.cell
	var speed := Actor.RUN_SPEED if run else Actor.WALK_SPEED
	player.step_to(target, speed)
	follower.step_to(trail.leader_moved(from, target), speed)
	Game.state.cell = target
	player.step_finished.connect(_on_arrived, CONNECT_ONE_SHOT)
	return true


## Confirm pressed: Wick first, then a person, then an examine trigger.
func interact() -> bool:
	if Game.busy or player.moving:
		return false
	var front := player.cell + player.facing
	if follower.cell == front:
		follower.facing = -player.facing
		return _request("wick_idle")
	for n in npcs():
		if n.visible and n.cell == front and n.dlg_label != "":
			n.facing = -player.facing
			return _request(n.dlg_label)
	for t in triggers():
		if t.kind == "examine" and t.is_active(Game.state) and t.cells().has(front):
			return _request(t.dlg_label)
	return false


func _on_arrived(c: Vector2i) -> void:
	for t in triggers():
		if t.kind == "step" and t.is_active(Game.state) and t.cells().has(c):
			_request(t.dlg_label)
			return


func _request(label: String) -> bool:
	if label == "":
		return false
	dialogue_requested.emit(label)
	return true


func _process(_delta: float) -> void:
	if Game.busy or player.moving:
		return
	if _dev_walk != "":
		var k := _dev_walk[0]
		_dev_walk = _dev_walk.substr(1)
		var dirs := {"U": Vector2i.UP, "D": Vector2i.DOWN, "L": Vector2i.LEFT, "R": Vector2i.RIGHT}
		if k == "C":
			interact()
		elif dirs.has(k):
			try_step(dirs[k])
		return
	if Input.is_action_just_pressed("confirm"):
		interact()
		return
	if Input.is_action_just_pressed("case_file") and case_ui:
		case_ui.open()
		return
	if Input.is_action_just_pressed("pause") and pause_menu:
		pause_menu.open()
		return
	var dir := Vector2i.ZERO
	if Input.is_action_pressed("move_up"):
		dir = Vector2i.UP
	elif Input.is_action_pressed("move_down"):
		dir = Vector2i.DOWN
	elif Input.is_action_pressed("move_left"):
		dir = Vector2i.LEFT
	elif Input.is_action_pressed("move_right"):
		dir = Vector2i.RIGHT
	if dir != Vector2i.ZERO:
		try_step(dir, Input.is_action_pressed("run"))


func _setup_camera() -> void:
	camera = Camera2D.new()
	player.add_child(camera)
	camera.position = Vector2(0, -8)
	var r := ground.get_used_rect()
	camera.limit_left = r.position.x * TILE
	camera.limit_top = r.position.y * TILE
	camera.limit_right = r.end.x * TILE
	camera.limit_bottom = r.end.y * TILE
	camera.make_current()


func _apply_dev_args() -> void:
	if not OS.is_debug_build():
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dev-cell="):
			var p := a.substr(11).split(",")
			if p.size() == 2:
				Game.state.cell = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--dev-label="):
			_dev_label = a.substr(12)
		elif a.begins_with("--dev-clues="):
			for c in a.substr(12).split(",", false):
				Game.state.case_file.add_clue(c)
		elif a.begins_with("--dev-battle="):
			_dev_battle = a.substr(13)
		elif a == "--dev-case":
			_dev_case = true
		elif a.begins_with("--dev-walk="):
			_dev_walk = a.substr(11)
		elif a.begins_with("--dev-flags="):
			for f in a.substr(12).split(",", false):
				Game.state.set_flag(f)
