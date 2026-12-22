extends RefCounted
## Chapter 6, What Ada Knew.
## Dresses the cannery yard gate (Croft and the final walk with Grace),
## Grace's front room (grace_home), and the kennels washhouse/desk letter.

const Ward := preload("res://world/lower_ward.gd")
const STAGE_NODE := "KnewStage"
const CROFT_AT := Vector3(0.45, 0, 0.72)


static func _croft_phase(s: GameStateData) -> bool:
	return s.has_flag("knew_latch") and s.has_flag("knew_staff") and not s.has_flag("knew_told")


static func _walk_phase(s: GameStateData) -> bool:
	return s.has_flag("knew_told") and not s.has_flag("chapter_six_done")


## Idempotent map setup. Safe to call after existing setup and after dialogue.
static func setup(room: Harbour) -> void:
	var s := Game.state
	_clear_stage(room)
	if not s.has_flag("knew_started"):
		return
	match room.map_id:
		"cannery":
			_setup_cannery(room, s)
		"grace_home":
			_setup_grace_home(room, s)
		"kennels":
			_setup_kennels(room, s)


static func before_dialogue(room: Harbour, label: String) -> void:
	match label:
		"knew_letter":
			if room.map_id != "kennels":
				return
			var stage := _ensure_stage(room)
			var letter := stage.get_node_or_null("AdaLetter") as Sprite3D
			if letter == null:
				letter = _prop(stage, "AdaLetter", "ada_sealed", Vector3(-0.30, 0.71, -1.78))
			else:
				letter.position = Vector3(-0.30, 0.71, -1.78)
				letter.show()
			var kit := room.find_npc("paper_kit")
			if kit:
				_place(kit, Vector3(-0.4, 0, -1.92), "down")
			_place(room.rook, Vector3(0.65, 0, -1.58), "left")
			_hold_wick(room, Vector3(-1.35, 0, -1.45), "right", "sit")
			_frame(room, Vector3(-0.2, 0.16, -1.76), 26.0, 17.5, true)
		"knew_croft", "knew_walk":
			if room.map_id != "cannery" or (label == "knew_croft" and Game.state.has_flag("knew_account")) \
					or (label == "knew_walk" and Game.state.has_flag("chapter_six_done")):
				return
			var ward := Ward.new()
			ward.name = "LowerWard"
			room.add_child(ward)
			ward.begin(label == "knew_walk")
		"knew_grace":
			if room.map_id != "grace_home":
				return
			var grace := room.find_npc("knew_grace")
			if grace:
				room.acting._face(grace, "right")
			var kit := room.find_npc("knew_grace_kit")
			if kit:
				room.acting.walk_to(kit, Vector3(1.75, 0, -0.62), "left")
			room.acting.walk_to(room.rook, Vector3(0.45, 0, -0.45), "left")
			room.acting.walk_to(room.wick, Vector3(1.05, 0, 0.28), "left", "sit")
			_frame(room, Vector3(-0.05, 0.16, -0.58), 28.0, 17.5, false)


static func after_dialogue(room: Harbour, label: String) -> void:
	if room.has_node("LowerWard"):
		room.get_node("LowerWard").close()
	if label == "knew_letter" and room.map_id == "kennels":
		var kit := room.find_npc("paper_kit")
		if kit:
			_place(kit, Vector3(7.78, 0, -1.5), "left")
		_place(room.rook, Vector3(6.54, 0, -1.43), "right")
		if room.wick:
			_place(room.wick, Vector3(5.6, 0, -1.25), "right")
		if room.rig:
			room.rig.release(Vector3(6.54, 0, -1.43))
	if room.wick and label in ["knew_letter", "knew_croft", "knew_grace", "knew_walk"]:
		room.wick.input_override = null
	setup(room)


## Optional mid-scene cues for @pose knew <cue>.
static func pose(room: Harbour, cue: String) -> bool:
	if room.has_node("LowerWard") and cue != "return":
		room.get_node("LowerWard").cue(cue)
		return true
	var stage := room.get_node_or_null("World/" + STAGE_NODE) as Node3D
	match cue:
		"open":
			if stage:
				_swap_prop(stage, "AdaLetter", "ada_open", Vector3(-0.30, 0.71, -1.78))
		"photo", "reverse":
			if stage:
				_photo(stage, cue == "reverse")
		"away":
			if stage:
				stage.get_node("AdaLetter").hide()
				stage.get_node("Photograph").hide()
		"set_down":
			if stage and stage.has_node("GraceGlasses"):
				stage.get_node("GraceGlasses").show()
				_frame(room, Vector3(-2.44,0.82,-0.83), 50, 8, false)
		"glasses":
			_frame(room, Vector3(-0.05,0.16,-0.58), 28, 17.5, false)
			if stage:
				for id in ["GraceGlasses", "GracePencil"]:
					var n := stage.get_node_or_null(id)
					if n:
						n.hide()
		"return":
			if room.has_node("LowerWard"):
				room.get_node("LowerWard").close()
		_:
			return false
	return true


# --- Map setups -------------------------------------------------------------


static func _setup_cannery(room: Harbour, s: GameStateData) -> void:
	var croft_here := _croft_phase(s) or _walk_phase(s)
	var croft := room.find_npc("knew_croft")
	if croft_here:
		croft = _ensure_croft(room)
		_place(croft, CROFT_AT, "left")
		croft.set_present(true)
	elif croft:
		croft.set_present(false)
		return
	else:
		return
	var stage := _ensure_stage(room)
	_prop(stage, "GateLatch", "ward_latch", Vector3(0.0, 0.88, -0.02))
	if _croft_phase(s):
		var kit := room.find_npc("paper_kit")
		if kit and kit.visible:
			_place(kit, Vector3(-2.1, 0, 0.32), "right")
		else:
			_person_prop(stage, "StageKit", "kit", Vector3(-2.1, 0, 0.32), false)
	elif _walk_phase(s):
		_person_prop(stage, "StageGrace", "grace", Vector3(-1.35, 0, 0.88), false)


static func _setup_grace_home(room: Harbour, s: GameStateData) -> void:
	var grace := room.find_npc("knew_grace")
	if grace:
		_place(grace, grace.position, "right")
	var kit := room.find_npc("knew_grace_kit")
	if kit:
		_place(kit, kit.position, "left")
	if s.has_flag("knew_told"):
		return
	var stage := _ensure_stage(room)
	_prop(stage, "GraceGlasses", "grace_glasses", Vector3(-2.38, 0.855, -0.48)).hide()
	_prop(stage, "GracePencil", "kit_pencil", Vector3(-2.91, 0.84, -0.52)).scale *= 0.65


static func _setup_kennels(room: Harbour, s: GameStateData) -> void:
	if s.has_flag("knew_letter"):
		return
	var stage := _ensure_stage(room)
	_prop(stage, "AdaLetter", "ada_sealed", Vector3(5.32, 0.84, -2.42))


# --- Helpers ----------------------------------------------------------------


static func _clear_stage(room: Harbour) -> void:
	var world := room.get_node_or_null("World")
	if world == null:
		return
	var old := world.get_node_or_null(STAGE_NODE)
	if old:
		world.remove_child(old)
		old.free()


static func _ensure_stage(room: Harbour) -> Node3D:
	var world := room.get_node("World")
	var stage := world.get_node_or_null(STAGE_NODE) as Node3D
	if stage == null:
		stage = Node3D.new()
		stage.name = STAGE_NODE
		world.add_child(stage)
	return stage


static func _ensure_croft(room: Harbour) -> Npc:
	var croft := room.find_npc("knew_croft")
	if croft == null:
		room.chapter_two._add_person("Croft", "knew_croft", "croft", CROFT_AT, "left").set_meta("speaker", "croft")
		croft = room.find_npc("knew_croft")
	return croft


static func _person_shadow() -> MeshInstance3D:
	var tex: Texture2D = load("res://art/world/fx/shadow_person.png")
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = WorldScale.facade_size(tex)
	shadow.mesh = quad
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shadow.material_override = mat
	shadow.position.y = 0.02
	return shadow


static func _prop(parent: Node3D, node_name: String, key: String, at: Vector3) -> Sprite3D:
	var path := "res://art/world/props/%s.png" % key
	var sprite := WorldScale.sprite(load(path))
	sprite.name = node_name
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = at
	parent.add_child(sprite)
	return sprite


## Keep the front and the inscription above the tallest choice box.
static func _photo(stage: Node3D, reverse: bool) -> void:
	var panel := stage.get_node_or_null("Photograph") as CanvasLayer
	if panel == null:
		panel = CanvasLayer.new()
		panel.layer = 8
		panel.name = "Photograph"
		stage.add_child(panel)
		var card := Sprite2D.new()
		card.name = "Card"
		card.position = Vector2(505, 92)
		card.texture = preload("res://art/world/inspection/k72_photo.png")
		panel.add_child(card)
	if reverse:
		var card := panel.get_node("Card") as Sprite2D
		card.texture = preload("res://art/world/inspection/k72_reverse.png")
		var note := Label.new()
		note.text = "K72.\nStill won't eat fish."
		note.position = Vector2(-70, -29)
		note.add_theme_font_override("font", preload("res://ui/fonts/Literata-Italic.ttf"))
		note.add_theme_font_size_override("font_size", 15)
		note.add_theme_color_override("font_color", Color("#473324"))
		card.add_child(note)


static func _swap_prop(stage: Node3D, node_name: String, key: String, at: Vector3) -> void:
	var item := stage.get_node_or_null(node_name) as Sprite3D
	if item == null:
		_prop(stage, node_name, key, at)
		return
	var tex: Texture2D = load("res://art/world/props/%s.png" % key)
	item.texture = tex
	item.offset.y = tex.get_height() * 0.5
	item.show()


static func _person_prop(parent: Node3D, node_name: String, id: String, at: Vector3, flip_h: bool) -> Node3D:
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = at
	var tex: Texture2D = load("res://art/world/chars/%s/idle_right_0.png" % id)
	var sprite := WorldScale.sprite(tex)
	sprite.offset.y -= 8
	sprite.layers = 1 | Walker.CHAR_LAYER
	sprite.material_override = Walker.actor_material(tex, false)
	sprite.flip_h = flip_h
	holder.add_child(sprite)
	holder.add_child(_person_shadow())
	parent.add_child(holder)
	return holder


## A painted stand-in walks to `to` on the tween, then stands. `mover` is what
## moves: the sprite itself, or whatever holds it.
static func walk_prop(t: Tween, sprite: Sprite3D, mover: Node3D, id: String, to: Vector3, seconds: float) -> void:
	var from := mover.position
	var steps := maxi(2, roundi(seconds * Walker.WALK_FPS))
	for i in steps + 1:
		var tex: Texture2D = load("res://art/world/chars/%s/%s.png" % [id, "idle_right_0" if i == steps else "walk_right_%d" % (i % 4)])
		t.tween_callback(func():
			sprite.texture = tex
			if sprite.material_override:
				sprite.material_override.set_shader_parameter("tex", tex))
		if i < steps:
			t.tween_property(mover, "position", from.lerp(to, float(i + 1) / steps), seconds / steps)


static func _place(actor: Walker, at: Vector3, direction: String) -> void:
	actor.position = at
	actor.velocity = Vector3.ZERO
	actor.pose = ""
	actor.pose_facing = ""
	actor.facing = direction
	actor.facing_vec = Walker.DIRS.get(direction, Vector2.DOWN)
	actor.reset_physics_interpolation()
	actor._animate(0.0, 0.0)


static func _hold_wick(room: Harbour, at: Vector3, direction: String, pose_name: String) -> void:
	if room.wick == null:
		return
	if room.acting and not room.acting._original.has(room.wick):
		room.acting._original[room.wick] = room.wick.facing
	room.wick.input_override = Vector2.ZERO
	_place(room.wick, at, direction)
	room.wick.set_pose(pose_name)


static func _frame(room: Harbour, aim: Vector3, pitch: float, fov: float, cut: bool) -> void:
	if room.rig == null:
		return
	if room.acting:
		room.acting._framed = true
	if cut:
		room.rig.cut_story(aim, pitch, fov)
	else:
		room.rig.frame_story(aim, pitch, fov)
