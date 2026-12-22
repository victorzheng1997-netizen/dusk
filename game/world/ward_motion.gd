extends Node3D
## Visual-only character blocking and animations for the Chapter 6 lower ward
## cutaway: both the Croft interview (walk = false) and Grace's walk to the
## yard gate (walk = true). Local space has y = 0 floor, camera from +Z at
## pitch 25 looking -Z, gate at x = -3.4 (z = -0.6..1.65), stairs foot at
## (1.0, 0, -1.25) ascending right, pen at (-1.5, 0, -2.35).

const FOOT_Y := -8.0 / WorldScale.TEXELS_PER_METRE
const WALK_STEP_S := 1.0 / Walker.WALK_FPS

var actors := {}
var foley: HarbourFoley
var _sprites := {}
var _materials := {}
var _tweens: Array[Tween] = []
var _props := {}
var _walk_mode := false
var _settling := false
var _wick_light: OmniLight3D
var _wick_idle := ""
var _wick_flip := false
var _elapsed := 0.0
var _tex_cache := {}


func build(walk: bool) -> void:
	settle()
	_clear()
	_walk_mode = walk
	_wick_idle = ""
	_elapsed = 0.0
	if walk:
		_spawn_actor("croft", Vector3(-2.6, 0.0, 0.45), true)
		_spawn_actor("grace", Vector3(-4.68, 0.0, 0.48), false)
		_spawn_actor("rook", Vector3(-5.61, 0.0, 0.62), false)
		_spawn_actor("wick", Vector3(-5.11, 0.0, 0.96), false)
	else:
		_spawn_actor("croft", Vector3(-2.6, 0.0, 0.45), true)
		_spawn_actor("rook", Vector3(-5.16, 0.0, 1.21), false)
		_spawn_actor("kit", Vector3(-5.96, 0.0, 0.39), false)
		_spawn_actor("wick", Vector3(-5.81, 0.0, 1.64), false)
	set_process(true)


func settle() -> void:
	var active := _tweens.duplicate()
	_tweens.clear()
	_settling = true
	for t in active:
		if is_instance_valid(t) and t.is_valid():
			t.custom_step(60.0)
			t.kill()
	_settling = false
	for id in actors:
		var holder: Node3D = actors[id]
		if is_instance_valid(holder):
			holder.position.y = 0.0
			holder.reset_physics_interpolation()
		var sp: Sprite3D = _sprites.get(id)
		if is_instance_valid(sp):
			sp.position.y = FOOT_Y
			sp.reset_physics_interpolation()
	for k in _props:
		var p: Sprite3D = _props[k]
		if is_instance_valid(p):
			p.reset_physics_interpolation()


func cue(id: String) -> void:
	if actors.is_empty():
		return
	settle()
	match id:
		"enter":
			if not _walk_mode:
				_cue_enter()
		"bell":
			_cue_bell()
		"stairs":
			if not _walk_mode:
				_cue_stairs()
		"papers":
			if not _walk_mode:
				_cue_papers()
		"account":
			if not _walk_mode:
				_cue_account()
		"point":
			if not _walk_mode:
				_cue_point()
		"bow":
			_set_frame("croft", "pose_bow", true)
		"listen":
			_set_frame("croft", "idle_right_0", true)
		"bend":
			if _walk_mode:
				_cue_bend()
		"glasses":
			if _walk_mode:
				_cue_glasses()
		"gate":
			if _walk_mode:
				_cue_gate()
		"rest":
			_cue_rest()
		"map":
			if _walk_mode:
				_cue_map()
		"mark":
			if _walk_mode:
				_cue_mark()


func _process(delta: float) -> void:
	for i in range(_tweens.size() - 1, -1, -1):
		var t := _tweens[i]
		if not is_instance_valid(t) or not t.is_valid():
			_tweens.remove_at(i)
	if _wick_idle == "" or not _tweens.is_empty() or not _sprites.has("wick"):
		return
	_elapsed += delta
	if _wick_idle == "sit":
		var cycle := fmod(_elapsed, 4.6)
		var frame := "pose_sit_blink" if cycle < 0.12 else ("pose_sit_breathe" if cycle < 2.2 else "pose_sit")
		_set_frame("wick", frame, _wick_flip)


# --- Interview cues (walk = false) ------------------------------------------


func _cue_enter() -> void:
	_hide_props()
	_wick_idle = ""
	_step_walk("croft", Vector3(1.45, 0.0, 0.42), 1.05, false, "idle_right_0", true, 0.0, "stone", -2.0)
	_walk_actor("rook", Vector3(-0.35, 0.0, 0.52), 1.18, "idle_right_0", false, 0.12, -1.0)
	_step_walk("kit", Vector3(-1.35, 0.0, 0.28), 1.24, false, "idle_right_0", false, 0.22, "stone", -5.0, false)
	_walk_actor("wick", Vector3(-1.05, 0.0, 0.86), 1.2, "idle_right_0", false, 0.2, -2.5)


func _cue_bell() -> void:
	_wick_idle = ""
	var croft: Node3D = actors.croft
	var start_x := croft.position.x
	var t := _new_tween()
	t.tween_callback(_set_frame.bind("croft", "idle_right_0", false))
	t.tween_property(croft, "position:x", start_x + 0.14, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.32)
	t.tween_property(croft, "position:x", start_x, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_set_frame.bind("croft", "idle_right_0", true))
	var w := _new_tween()
	w.tween_callback(_set_frame.bind("wick", "pose_alert", false))
	w.tween_interval(0.45)
	w.tween_callback(_set_frame.bind("wick", "pose_listen", false))
	_set_frame("rook", "pose_ready", false)
	if actors.has("kit"):
		_set_frame("kit", "idle_right_0", false)


func _cue_stairs() -> void:
	_hide_props()
	_wick_idle = ""
	_step_walk("croft", Vector3(0.41, 0.0, -0.52), 0.72, false, "idle_right_0", true, 0.0, "stone", -2.5)
	_walk_actor("rook", Vector3(-0.42, 0.0, 0.04), 0.78, "idle_right_0", false, 0.08, -1.5)
	_step_walk("kit", Vector3(-1.98, 0.0, -0.32), 0.82, false, "idle_right_0", false, 0.16, "stone", -5.0, false)
	_walk_actor("wick", Vector3(-1.29, 0.0, 0.19), 0.8, "idle_right_0", false, 0.14, -3.0)


func _cue_papers() -> void:
	_wick_idle = ""
	var rook: Node3D = actors.rook
	var croft: Node3D = actors.croft
	var start_pos := rook.position
	var reach_pos := start_pos + Vector3(0.18, 0.0, -0.06)
	var paper := _prop("Papers", "repair_claim", start_pos + Vector3(0.35, 0.78, 0.12))
	paper.scale = Vector3.ONE * 0.82
	paper.show()
	var t := _new_tween()
	t.tween_callback(_set_frame.bind("rook", "pose_reach", false))
	t.tween_property(rook, "position", reach_pos, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_property(paper, "position", croft.position + Vector3(-0.34, 0.78, 0.1), 0.32).set_trans(Tween.TRANS_SINE)
	t.tween_callback(paper.hide)
	t.tween_callback(_set_frame.bind("croft", "pose_read", true))
	if actors.has("kit"):
		t.tween_callback(_set_frame.bind("kit", "idle_right_0", false))
	t.tween_callback(_set_frame.bind("rook", "pose_ready", false))
	t.tween_property(rook, "position", start_pos, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.18)
	if actors.has("kit"):
		_set_frame("kit", "pose_take", false)


func _cue_account() -> void:
	_set_frame("croft", "pose_bow", true)
	_hide_props()
	var rt := _new_tween()
	rt.tween_callback(_set_frame.bind("rook", "pose_bow", false))
	rt.tween_interval(0.28)
	rt.tween_callback(_set_frame.bind("rook", "pose_ready", false))
	var wt := _new_tween()
	wt.tween_callback(_set_frame.bind("wick", "pose_lower", false))
	wt.tween_interval(0.2)
	wt.tween_callback(func():
		_wick_flip = false
		_wick_idle = "sit"
		_elapsed = 0.5
		_set_frame("wick", "pose_sit", false))
	if actors.has("kit"):
		_set_frame("kit", "idle_right_0", false)
	var cs: Sprite3D = _sprites.croft
	var ct := _new_tween()
	ct.tween_property(cs, "position:y", FOOT_Y - 0.02, 0.18).set_trans(Tween.TRANS_SINE)
	ct.tween_property(cs, "position:y", FOOT_Y, 0.2).set_trans(Tween.TRANS_SINE)


func _cue_point() -> void:
	_hide_props()
	var croft: Node3D = actors.croft
	var base := croft.position
	var t := _new_tween()
	t.tween_callback(_set_frame.bind("croft", "idle_right_0", true))
	t.tween_property(croft, "position:x", base.x - 0.1, 0.2).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_set_frame.bind("croft", "pose_point", true))
	t.tween_interval(0.85)
	t.tween_callback(_set_frame.bind("croft", "idle_right_0", true))
	t.tween_property(croft, "position:x", base.x, 0.22).set_trans(Tween.TRANS_SINE)
	var rt := _new_tween()
	rt.tween_interval(0.14)
	rt.tween_callback(_set_frame.bind("rook", "pose_turn", true))
	rt.tween_interval(0.18)
	rt.tween_callback(_set_frame.bind("rook", "idle_right_0", true))
	if actors.has("kit"):
		var kt := _new_tween()
		kt.tween_interval(0.18)
		kt.tween_callback(_set_frame.bind("kit", "idle_right_0", true))
	var wt := _new_tween()
	wt.tween_interval(0.16)
	wt.tween_callback(func():
		_wick_flip = true
		_wick_idle = "sit"
		_set_frame("wick", "pose_listen", true))
	wt.tween_interval(0.28)
	wt.tween_callback(_set_frame.bind("wick", "pose_sit", true))


# --- Final walk cues (walk = true) ------------------------------------------


func _cue_bend() -> void:
	_hide_props()
	_wick_idle = ""
	var linked := Game.state.has_flag("knew_arm")
	_step_walk("grace", Vector3(-4.38, 0.0, 0.45), 0.42, false, "pose_look", true, 0.0, "stone", -4.0)
	_walk_actor("rook", Vector3(-5.39, 0.0, 0.62), 0.42 if linked else 0.34, "idle_right_0", false, 0.0 if linked else 0.06, -2.5)
	_walk_actor("wick", Vector3(-5.91, 0.0, 1.17), 0.36, "pose_listen", false, 0.08, -3.5)
	_set_frame("croft", "idle_right_0", true)


func _cue_glasses() -> void:
	_wick_idle = ""
	var grace: Node3D = actors.grace
	var rook_at := grace.position + Vector3(-0.86, 0.0, 0.08)
	_walk_actor("rook", rook_at, 0.32, "pose_reach", false, 0.0, -3.5)
	var glasses := _prop("Glasses", "grace_glasses", rook_at + Vector3(0.24, 0.84, 0.08))
	glasses.hide()
	var t := _new_tween()
	t.tween_interval(0.32)
	t.tween_callback(_set_frame.bind("grace", "pose_look", true))
	t.tween_callback(glasses.show)
	t.tween_property(glasses, "position", grace.position + Vector3(-0.14, 0.92, 0.06), 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_set_frame.bind("grace", "pose_fold", true))
	t.tween_interval(0.22)
	t.tween_callback(glasses.hide)
	t.tween_callback(_set_frame.bind("rook", "idle_right_0", false))
	t.tween_interval(0.14)
	t.tween_callback(_set_frame.bind("grace", "idle_right_0", false))


func _cue_gate() -> void:
	_hide_props()
	_wick_idle = ""
	var linked := Game.state.has_flag("knew_arm")
	# Grace leads only to the outside of the gatepost (x = -3.4), never enters.
	# All steps settle well inside the 1300 ms beat before Croft says "Here."
	_step_walk("grace", Vector3(-3.99, 0.0, 0.45), 0.64, false, "idle_right_0", false, 0.0, "stone", -4.0)
	_walk_actor("rook", Vector3(-5.07, 0.0, 0.58), 0.64 if linked else 0.56, "idle_right_0", false, 0.0 if linked else 0.12, -2.5)
	_walk_actor("wick", Vector3(-4.43, 0.0, 1.22), 0.58, "idle_right_0", false, 0.12, -3.5)
	_step_walk("croft", Vector3(-2.39, 0.0, 0.45), 0.48, true, "idle_right_0", true, 0.08, "stone", -3.0)


func _cue_rest() -> void:
	_wick_idle = ""
	var target := Vector3(-4.67, 0.0, 1.44) if _walk_mode else Vector3(-0.68, 0.0, 0.32)
	_walk_actor("wick", target, 0.55, "pose_lower", false, 0.0, -4.0)
	var t := _new_tween()
	t.tween_interval(0.68)
	t.tween_callback(func():
		_wick_flip = false
		_set_frame("wick", "pose_sprawl", false))
	var cs: Sprite3D = _sprites.croft
	var ct := _new_tween()
	ct.tween_interval(0.2)
	ct.tween_property(cs, "position:y", FOOT_Y - 0.025, 0.18).set_trans(Tween.TRANS_SINE)
	ct.tween_property(cs, "position:y", FOOT_Y, 0.22).set_trans(Tween.TRANS_SINE)


func _cue_map() -> void:
	var grace: Node3D = actors.grace
	var rook_to := grace.position + Vector3(-0.91, 0.0, 0.1)
	_walk_actor("rook", rook_to, 0.34, "pose_reach", false, 0.0, -3.5)
	var map_sp := _prop("Map", "cottage_note", grace.position + Vector3(-0.42, 0.76, 0.24))
	map_sp.scale = Vector3(0.45, 0.65, 1.0)
	map_sp.hide()
	var t := _new_tween()
	t.tween_interval(0.22)
	t.tween_callback(_set_frame.bind("grace", "pose_fold", true))
	t.tween_callback(map_sp.show)
	t.tween_property(map_sp, "scale", Vector3(1.15, 1.15, 1.0), 0.34).set_trans(Tween.TRANS_SINE)


func _cue_mark() -> void:
	var grace: Node3D = actors.grace
	var map_pos := grace.position + Vector3(-0.42, 0.76, 0.24)
	var map_sp := _prop("Map", "cottage_note", map_pos)
	map_sp.scale = Vector3(1.15, 1.15, 1.0)
	map_sp.show()
	var pencil := _prop("Pencil", "kit_pencil", map_pos + Vector3(0.08, 0.12, 0.05))
	pencil.rotation.z = 0.65
	pencil.scale = Vector3.ONE * 0.63
	pencil.show()
	var t := _new_tween()
	t.tween_callback(_set_frame.bind("grace", "pose_fold", true))
	t.tween_property(pencil, "position:y", map_pos.y + 0.03, 0.18).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.22)
	t.tween_property(pencil, "position:y", map_pos.y + 0.14, 0.14).set_trans(Tween.TRANS_SINE)
	t.tween_callback(pencil.hide)
	t.tween_property(map_sp, "scale", Vector3(0.42, 0.6, 1.0), 0.28).set_trans(Tween.TRANS_SINE)
	t.tween_callback(map_sp.hide)
	t.tween_callback(_set_frame.bind("rook", "idle_right_0", false))
	t.tween_interval(0.12)
	t.tween_callback(_set_frame.bind("grace", "idle_right_0", true))
	var wt := _new_tween()
	wt.tween_interval(0.56)
	wt.tween_callback(func():
		_wick_flip = true
		_wick_idle = "sit"
		_elapsed = 0.5
		_set_frame("wick", "pose_lower", true))
	wt.tween_interval(0.18)
	wt.tween_callback(_set_frame.bind("wick", "pose_sit", true))


# --- Movement and actor helpers ---------------------------------------------


func _play_step(id: String, surface := "stone", gain_db := 0.0) -> void:
	if _settling or foley == null or foley.active_voices() >= 4:
		return
	var cue := "paw" if id == "wick" else ("step_wood" if surface == "wood" else "step_stone")
	foley.play_cue(cue, gain_db)


func _walk_actor(id: String, to: Vector3, dur: float, end_frame: String, end_flip: bool, delay := 0.0, step_db := -1.5, play_steps := true) -> void:
	var holder: Node3D = actors[id]
	var delta := to - holder.position
	if delta.length() < 0.02:
		_set_frame(id, end_frame, end_flip)
		return
	var dir := "right"
	var walk_flip := delta.x < 0.0
	if absf(delta.z) > absf(delta.x) * 1.15:
		dir = "down" if delta.z > 0.0 else "up"
		walk_flip = false
	var move := _new_tween()
	if delay > 0.0:
		move.tween_interval(delay)
	move.tween_property(holder, "position", to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var steps := maxi(2, roundi(dur / WALK_STEP_S))
	var dt := dur / float(steps)
	var anim := _new_tween()
	if delay > 0.0:
		anim.tween_interval(delay)
	for i in steps:
		anim.tween_callback(_set_frame.bind(id, "walk_%s_%d" % [dir, i % 4], walk_flip))
		if play_steps and i % 2 == 0:
			anim.tween_callback(_play_step.bind(id, "stone", step_db))
		anim.tween_interval(dt)
	anim.tween_callback(_set_frame.bind(id, end_frame, end_flip))


func _step_walk(id: String, to: Vector3, dur: float, walk_flip: bool, end_frame: String, end_flip: bool, delay := 0.0, surface := "stone", step_db := -2.0, play_steps := true) -> void:
	var holder: Node3D = actors[id]
	var sp: Sprite3D = _sprites[id]
	var move := _new_tween()
	if delay > 0.0:
		move.tween_interval(delay)
	move.tween_callback(_set_frame.bind(id, "idle_right_0", walk_flip))
	move.tween_property(holder, "position", to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var step_period := 0.30 if id == "grace" else 0.24
	var steps := maxi(2, roundi(dur / step_period))
	var half := dur / float(steps * 2)
	var bob := _new_tween()
	if delay > 0.0:
		bob.tween_interval(delay)
	for i in steps:
		var passing := "idle_right_0"
		if id in ["kit", "croft", "grace"]:
			bob.tween_callback(_set_frame.bind(id, "walk_right_%d" % (i % 2 * 2), walk_flip))
			passing = "walk_right_%d" % (i % 2 * 2 + 1)
		bob.tween_property(sp, "position:y", FOOT_Y + 0.025, half).set_trans(Tween.TRANS_SINE)
		bob.tween_callback(_set_frame.bind(id, passing, walk_flip))
		if play_steps:
			bob.tween_callback(_play_step.bind(id, surface, step_db))
		bob.tween_property(sp, "position:y", FOOT_Y, half).set_trans(Tween.TRANS_SINE)
	bob.tween_callback(_set_frame.bind(id, end_frame, end_flip))


func _spawn_actor(id: String, at: Vector3, flip_h: bool) -> void:
	var holder := Node3D.new()
	holder.name = id.capitalize()
	holder.position = at
	add_child(holder)
	var tex := _tex("chars/%s/idle_right_0" % id)
	var sp := WorldScale.sprite(tex)
	sp.name = "Sprite"
	sp.position.y = FOOT_Y
	sp.layers = 1 | Walker.CHAR_LAYER
	var mat := Walker.actor_material(tex, id == "wick")
	sp.material_override = mat
	sp.flip_h = flip_h
	holder.add_child(sp)
	var shadow := _shadow("shadow_creature" if id == "wick" else "shadow_person")
	holder.add_child(shadow)
	actors[id] = holder
	_sprites[id] = sp
	_materials[id] = mat
	if id == "wick":
		_wick_flip = flip_h
		_wick_light = OmniLight3D.new()
		_wick_light.name = "Flame"
		_wick_light.light_color = Color("#ff9949")
		_wick_light.light_energy = 0.46
		_wick_light.omni_range = 1.9
		_wick_light.light_cull_mask = 1
		_wick_light.shadow_enabled = Game.options.graphics != "low"
		holder.add_child(_wick_light)
		_update_wick_flame("idle_right_0", flip_h)


func _set_frame(id: String, frame: String, flip_h: bool) -> void:
	if not _sprites.has(id):
		return
	var sp: Sprite3D = _sprites[id]
	var tex := _tex("chars/%s/%s" % [id, frame])
	sp.flip_h = flip_h
	if sp.texture != tex:
		sp.texture = tex
		sp.offset.y = tex.get_height() * 0.5
		_materials[id].set_shader_parameter("tex", tex)
	if id == "wick":
		_wick_flip = flip_h
		_update_wick_flame(frame, flip_h)


func _update_wick_flame(frame: String, flip_h: bool) -> void:
	var texel := Vector2(12, 53)
	if frame.begins_with("pose_"):
		texel = Follower.POSE_FLAMES.get(frame.trim_prefix("pose_"), texel)
	elif frame.begins_with("walk_") or frame.begins_with("idle_"):
		var parts := frame.split("_")
		if parts.size() >= 3:
			var dir := parts[1]
			var idx := 0 if parts[0] == "idle" else int(parts[2]) + 1
			var row: Array = Follower.FLAME_TEXELS.get(dir, Follower.FLAME_TEXELS.right)
			texel = row[clampi(idx, 0, row.size() - 1)]
	_materials.wick.set_shader_parameter("flame_texel", texel + Vector2(0.5, 0.5))
	if _wick_light:
		_wick_light.position = Vector3(0.53 if flip_h else -0.53, 0.4, 0.05)


func _shadow(key: String) -> MeshInstance3D:
	var tex := _tex("fx/" + key)
	var mesh := MeshInstance3D.new()
	mesh.name = "Shadow"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = WorldScale.facade_size(tex)
	mesh.mesh = quad
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.material_override = mat
	mesh.position.y = 0.02
	return mesh


func _prop(node_name: String, key: String, at: Vector3) -> Sprite3D:
	var sp: Sprite3D = _props.get(node_name)
	if not is_instance_valid(sp):
		var tex := _tex("props/" + key)
		sp = WorldScale.sprite(tex)
		sp.name = node_name
		sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.layers = 1 | Walker.CHAR_LAYER
		add_child(sp)
		_props[node_name] = sp
	sp.position = at
	sp.rotation = Vector3.ZERO
	sp.scale = Vector3.ONE
	return sp


func _hide_props() -> void:
	for k in _props:
		var sp: Sprite3D = _props[k]
		if is_instance_valid(sp):
			sp.hide()


func _new_tween() -> Tween:
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tweens.append(t)
	return t


func _tex(rel: String) -> Texture2D:
	if not _tex_cache.has(rel):
		_tex_cache[rel] = load("res://art/world/%s.png" % rel)
	return _tex_cache[rel]


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	actors.clear()
	_sprites.clear()
	_materials.clear()
	_props.clear()
	_wick_light = null
