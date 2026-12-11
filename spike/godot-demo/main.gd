extends Node2D
## Throwaway Godot test demo for Dusk: one foggy harbour screen, a detective,
## Wick following, dialogue with portraits, and a tiny case file.

const T := 16
const W := 30
const H := 20
const SPEED := 64.0  # pixels per second (4 tiles/s)

var base: Array = []          # rows of single-char strings
var solid := {}               # Vector2i -> true
var interact := {}            # Vector2i -> id

var tex_town: Texture2D
var tex_grass: Texture2D
var tex_dirt: Texture2D
var tex_water: Texture2D
var tex_hero: Texture2D
var tex_npc: Texture2D
var tex_wick_ow: Texture2D
var tex_wick_battle: Texture2D

var player: Sprite2D
var wick: Sprite2D
var wick_light: PointLight2D
var keeper: Sprite2D
var camera: Camera2D
var fog_mat: ShaderMaterial

var p_tile := Vector2i(9, 10)
var w_tile := Vector2i(9, 9)
var facing := Vector2i(0, 1)
var moving := false
var move_from := Vector2.ZERO
var move_to := Vector2.ZERO
var w_from := Vector2.ZERO
var w_to := Vector2.ZERO
var move_t := 0.0
var step_count := 0
var keeper_tile := Vector2i(21, 13)

# dialogue
var ui: CanvasLayer
var box: Panel
var portrait: TextureRect
var name_lbl: Label
var text_lbl: Label
var queue: Array = []
var on_done: Callable = Callable()
var typing := 0.0
var talking := false

var toast: Label
var toast_t := 0.0
var hint: Label
var case_panel: Panel
var case_lbl: Label

var clues: Array = []
var seen := {}
var wick_line := 0
const CLUE_TOTAL := 3


func _ready() -> void:
	tex_town = load("res://assets/town.png")
	tex_grass = load("res://assets/grass.png")
	tex_dirt = load("res://assets/dirt.png")
	tex_water = load("res://assets/water.png")
	tex_hero = load("res://assets/hero.png")
	tex_npc = load("res://assets/npc.png")
	tex_wick_ow = load("res://assets/wick_ow.png")
	tex_wick_battle = load("res://assets/wick_battle.png")
	# screenshot helpers: godot --path . -- --pos=18,16 --skip-intro
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pos="):
			var xy: PackedStringArray = a.substr(6).split(",")
			p_tile = Vector2i(int(xy[0]), int(xy[1]))
			w_tile = p_tile - Vector2i(0, 1)
	_build_map()
	_build_world()
	_build_ui()
	if "--case" in OS.get_cmdline_user_args():
		clues = ["A lamp on the pier at midnight, then darkness. (The lighthouse keeper)", "The end of the pier was repaired, not long ago."]
		_refresh_case()
		case_panel.visible = true
		return
	if "--portrait" in OS.get_cmdline_user_args():
		_say([["Wick", tex_wick_battle, "Wick hasn't left your side. It won't eat. It won't look at the water."]])
		return
	if "--skip-intro" in OS.get_cmdline_user_args():
		return
	_say([
		["", null, "Three days since the funeral. The fog hasn't lifted once."],
		["", null, "The police call it an accident. A breeder who knew this harbour for forty years, drowned off their own pier."],
		["Wick", tex_wick_battle, "Wick hasn't left your side. It won't eat. It won't look at the water."],
		["", null, "Look around. Arrow keys to walk, Z to talk or examine, C for your case file."],
	])


# ---------------------------------------------------------------- map

func _build_map() -> void:
	for y in H:
		var row: Array = []
		for x in W:
			var c := "."
			if y == 13:
				c = ":"
			elif y >= 14:
				c = "~"
				if (x == 18 or x == 19) and y <= 18:
					c = "="
			elif (x == 8 or x == 9) and y >= 7:
				c = ":"
			elif x == 23 and y >= 9:
				c = ":"
			row.append(c)
		base.append(row)
	_solid_rect(6, 0, 14, 6)    # inn
	_solid_rect(22, 0, 24, 8)   # the breeder's house
	_solid_rect(0, 0, 3, 6)     # trees
	for t in [Vector2i(15, 12), Vector2i(16, 12), Vector2i(27, 11)]:
		solid[t] = true
	interact[Vector2i(8, 6)] = "inn"
	interact[Vector2i(9, 6)] = "inn"
	interact[Vector2i(23, 8)] = "house"
	interact[Vector2i(18, 19)] = "pier"
	interact[Vector2i(19, 19)] = "pier"


func _solid_rect(x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			solid[Vector2i(x, y)] = true


func is_blocked(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= W or t.y >= H:
		return true
	if base[t.y][t.x] == "~":
		return true
	if t == keeper_tile:
		return true
	return solid.has(t)


# ---------------------------------------------------------------- world

class Ground extends Node2D:
	var m
	var gw := 0
	var gh := 0
	func _draw() -> void:
		for y in gh:
			for x in gw:
				var c: String = m.base[y][x]
				var d := Rect2(x * 16, y * 16, 16, 16)
				if c == ".":
					draw_texture_rect_region(m.tex_grass, d, Rect2((x % 3) * 16, (y % 3) * 16, 16, 16))
				elif c == ":":
					draw_texture(m.tex_dirt, d.position)
					if y == 13:
						draw_rect(Rect2(x * 16, 13 * 16 + 13, 16, 3), Color(0.22, 0.2, 0.2))
				elif c == "=":
					draw_rect(d, Color(0.40, 0.29, 0.20))
					for k in range(0, 16, 4):
						draw_rect(Rect2(x * 16, y * 16 + k, 16, 1), Color(0.25, 0.17, 0.12))
					if y >= 17:  # the new boards
						draw_rect(Rect2(x * 16, y * 16 + 1, 16, 14), Color(0.62, 0.50, 0.36))
						for k in range(0, 16, 4):
							draw_rect(Rect2(x * 16, y * 16 + k, 16, 1), Color(0.45, 0.35, 0.25))
					if x == 18:
						draw_rect(Rect2(x * 16, y * 16, 1, 16), Color(0.18, 0.12, 0.1))
					else:
						draw_rect(Rect2(x * 16 + 15, y * 16, 1, 16), Color(0.18, 0.12, 0.1))


func _stamp(src: Rect2, pos: Vector2, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex_town
	s.region_enabled = true
	s.region_rect = src
	s.centered = false
	s.position = pos
	parent.add_child(s)
	return s


func _light(pos: Vector2, color: Color, energy: float, scale_: float, parent: Node) -> PointLight2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var l := PointLight2D.new()
	l.texture = gt
	l.color = color
	l.energy = energy
	l.texture_scale = scale_
	l.position = pos
	parent.add_child(l)
	return l


func _build_world() -> void:
	var water := TextureRect.new()
	water.texture = tex_water
	water.stretch_mode = TextureRect.STRETCH_TILE
	water.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	water.position = Vector2(0, 14 * T)
	water.size = Vector2(W * T, 6 * T)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://water.gdshader")
	water.material = wm
	add_child(water)

	var ground := Ground.new()
	ground.m = self
	ground.gw = W
	ground.gh = H
	add_child(ground)

	var props := Node2D.new()
	add_child(props)
	_stamp(Rect2(144, 10, 144, 108), Vector2(96, 0), props)        # inn
	_stamp(Rect2(288, 12, 50, 132), Vector2(352, 0), props)        # breeder's house
	_stamp(Rect2(74, 18, 54, 101), Vector2(4, 4), props)           # trees
	_stamp(Rect2(146, 128, 12, 16), Vector2(15 * T + 2, 12 * T), props)
	_stamp(Rect2(146, 128, 12, 16), Vector2(16 * T + 2, 12 * T), props)
	_stamp(Rect2(82, 129, 12, 14), Vector2(27 * T + 2, 11 * T + 1), props)

	var ents := Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)

	keeper = Sprite2D.new()
	keeper.texture = tex_npc
	keeper.hframes = 3
	keeper.vframes = 4
	keeper.frame = 2  # back to us, looking at the sea
	keeper.position = _tile_pos(keeper_tile)
	ents.add_child(keeper)

	wick = Sprite2D.new()
	wick.texture = tex_wick_ow
	wick.position = _tile_pos(w_tile) + Vector2(0, 2)
	ents.add_child(wick)

	player = Sprite2D.new()
	player.texture = tex_hero
	player.hframes = 3
	player.vframes = 4
	player.frame = 2 * 3 + 1
	player.position = _tile_pos(p_tile)
	ents.add_child(player)

	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = W * T
	camera.limit_bottom = H * T
	player.add_child(camera)
	camera.make_current()

	var cm := CanvasModulate.new()
	cm.color = Color(0.40, 0.45, 0.60)
	add_child(cm)

	_light(Vector2(119, 47), Color(1.0, 0.75, 0.4), 1.1, 0.9, self)   # inn windows
	_light(Vector2(167, 47), Color(1.0, 0.75, 0.4), 1.1, 0.9, self)
	_light(Vector2(177, 82), Color(1.0, 0.72, 0.38), 1.3, 1.2, self)
	_light(_tile_pos(keeper_tile) + Vector2(6, 2), Color(1.0, 0.8, 0.5), 0.9, 1.0, self)  # keeper's lantern
	wick_light = _light(Vector2(8, -4), Color(1.0, 0.62, 0.25), 0.9, 0.7, wick)

	var fog_layer := CanvasLayer.new()
	fog_layer.layer = 1
	add_child(fog_layer)
	var fog := ColorRect.new()
	fog.size = Vector2(240, 160)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = load("res://fog.gdshader")
	fog.material = fog_mat
	fog_layer.add_child(fog)


func _tile_pos(t: Vector2i) -> Vector2:
	return Vector2(t.x * T + 8, t.y * T + 6)


# ---------------------------------------------------------------- UI

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", -2)
	return l


func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 2
	add_child(ui)

	box = Panel.new()
	box.position = Vector2(4, 110)
	box.size = Vector2(232, 46)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.10, 0.93)
	sb.border_color = Color(0.72, 0.66, 0.50)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	box.add_theme_stylebox_override("panel", sb)
	ui.add_child(box)

	portrait = TextureRect.new()
	portrait.position = Vector2(4, 3)
	portrait.size = Vector2(40, 40)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(portrait)

	name_lbl = _label(7, Color(0.93, 0.80, 0.50))
	box.add_child(name_lbl)
	text_lbl = _label(7, Color(0.92, 0.92, 0.95))
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text_lbl)
	box.visible = false

	hint = _label(5, Color(0.85, 0.85, 0.9, 0.85))
	hint.text = "Arrows: walk   Z: talk / examine   C: case file"
	hint.position = Vector2(4, 2)
	ui.add_child(hint)

	toast = _label(6, Color(0.95, 0.85, 0.55))
	toast.position = Vector2(4, 96)
	toast.modulate.a = 0.0
	ui.add_child(toast)

	case_panel = Panel.new()
	case_panel.position = Vector2(14, 10)
	case_panel.size = Vector2(212, 140)
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.90, 0.86, 0.76, 0.97)
	cs.border_color = Color(0.30, 0.24, 0.18)
	cs.set_border_width_all(2)
	case_panel.add_theme_stylebox_override("panel", cs)
	case_lbl = _label(6, Color(0.16, 0.13, 0.11))
	case_lbl.position = Vector2(10, 8)
	case_lbl.size = Vector2(192, 124)
	case_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	case_panel.add_child(case_lbl)
	case_panel.visible = false
	ui.add_child(case_panel)


func _say(entries: Array, done: Callable = Callable()) -> void:
	queue = entries.duplicate()
	on_done = done
	talking = true
	_next_line()


func _next_line() -> void:
	if queue.is_empty():
		box.visible = false
		talking = false
		if on_done.is_valid():
			var cb := on_done
			on_done = Callable()
			cb.call()
		return
	var e: Array = queue.pop_front()
	box.visible = true
	var has_pic: bool = e[1] != null
	portrait.texture = e[1]
	portrait.visible = has_pic
	var left := 50.0 if has_pic else 8.0
	name_lbl.text = e[0]
	name_lbl.position = Vector2(left, 2)
	text_lbl.position = Vector2(left, 11 if e[0] != "" else 5)
	text_lbl.size = Vector2(232 - left - 6, 34)
	text_lbl.text = e[2]
	text_lbl.visible_characters = 0
	typing = 0.0


func _add_clue(text: String) -> void:
	clues.append(text)
	toast.text = "Case file updated (%d/%d)" % [clues.size(), CLUE_TOTAL]
	toast_t = 2.5
	if clues.size() == CLUE_TOTAL:
		_say([
			["Wick", tex_wick_battle, "Wick's flame flares, just for a moment, as if it recognises something."],
			["", null, "That's the end of the test demo. Everything after this is the real game."],
		])


func _refresh_case() -> void:
	var s := "CASE FILE\nThe drowning at the harbour\n\nRuled: accident.\nYour view: not yet.\n\n"
	for i in CLUE_TOTAL:
		if i < clues.size():
			s += "- " + clues[i] + "\n"
		else:
			s += "- ?\n"
	case_lbl.text = s


# ---------------------------------------------------------------- input + update

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.physical_keycode
	if case_panel.visible:
		if k in [KEY_C, KEY_X, KEY_ESCAPE, KEY_Z, KEY_SPACE, KEY_ENTER]:
			case_panel.visible = false
		return
	if talking:
		if k in [KEY_Z, KEY_SPACE, KEY_ENTER]:
			if text_lbl.visible_characters < text_lbl.text.length():
				text_lbl.visible_characters = text_lbl.text.length()
			else:
				_next_line()
		return
	if k == KEY_C:
		_refresh_case()
		case_panel.visible = true
	elif k in [KEY_Z, KEY_SPACE, KEY_ENTER] and not moving:
		_examine()


func _examine() -> void:
	var f := p_tile + facing
	if f == w_tile:
		var lines := [
			"Wick presses against your leg. Its flame is barely a bead.",
			"Wick is staring at the end of the pier.",
			"Wick lets you scratch behind its ear. Just once.",
		]
		_say([["Wick", tex_wick_battle, lines[wick_line % lines.size()]]])
		wick_line += 1
		return
	if f == keeper_tile:
		keeper.frame = 0
		if not seen.has("keeper"):
			seen["keeper"] = true
			var pic := AtlasTexture.new()
			pic.atlas = tex_npc
			pic.region = Rect2(0, 0, 16, 16)
			_say([
				["Keeper", pic, "You're the one from the city. Thought you'd look older."],
				["Keeper", pic, "I'll tell you what I told the sergeant. The night they drowned, there was a lamp out on the pier. Midnight, near enough."],
				["Keeper", pic, "Then it went out. Lamps don't walk into the sea on their own, detective."],
			], _keeper_done)
		else:
			var pic2 := AtlasTexture.new()
			pic2.atlas = tex_npc
			pic2.region = Rect2(0, 0, 16, 16)
			_say([["Keeper", pic2, "Fog's thicker every year. Or I'm getting older. One of the two."]], _keeper_turn_back)
		return
	if not interact.has(f):
		return
	var id: String = interact[f]
	match id:
		"inn":
			_say([["", null, "The Drowned Lantern. Through the window, the barman wipes the same glass over and over."], ["", null, "Not tonight."]])
		"house":
			if not seen.has("house"):
				seen["house"] = true
				_say([
					["", null, "Police tape across the door, already sagging in the damp."],
					["", null, "The key you were given doesn't fit. The lock is brand new."],
				], func(): _add_clue("Someone changed the lock after the death. Who has the new key?"))
			else:
				_say([["", null, "The new lock. Shiny, and wrong."]])
		"pier":
			if not seen.has("pier"):
				seen["pier"] = true
				_say([
					["", null, "The last few boards are new. Pale wood, not yet gone grey with salt."],
					["", null, "Someone repaired the end of this pier. Recently."],
					["Wick", tex_wick_battle, "Wick stops at the edge and won't come any further."],
				], func(): _add_clue("The end of the pier was repaired, not long ago."))
			else:
				_say([["", null, "Black water. Nothing else."]])


func _keeper_done() -> void:
	keeper.frame = 2
	_add_clue("A lamp on the pier at midnight, then darkness. (The lighthouse keeper)")


func _keeper_turn_back() -> void:
	keeper.frame = 2


func _dir_held() -> Vector2i:
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		return Vector2i(0, -1)
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		return Vector2i(0, 1)
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		return Vector2i(-1, 0)
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		return Vector2i(1, 0)
	return Vector2i.ZERO


func _face(d: Vector2i, walk_frame: int) -> void:
	var row := 2
	player.flip_h = false
	if d == Vector2i(0, -1):
		row = 1
	elif d == Vector2i(1, 0):
		row = 0
	elif d == Vector2i(-1, 0):
		row = 0
		player.flip_h = true
	player.frame = row * 3 + walk_frame


func _process(delta: float) -> void:
	# typewriter
	if talking and text_lbl.visible_characters < text_lbl.text.length():
		typing += delta * 45.0
		text_lbl.visible_characters = int(typing)
	# toast
	if toast_t > 0.0:
		toast_t -= delta
		toast.modulate.a = clamp(toast_t, 0.0, 1.0)
	# hint fades after a while
	hint.modulate.a = move_toward(hint.modulate.a, 0.25, delta * 0.05)
	# fog follows the world
	fog_mat.set_shader_parameter("cam_offset", camera.get_screen_center_position() - Vector2(120, 80))
	# Wick's flame flickers
	wick_light.energy = 0.75 + randf() * 0.25

	if moving:
		move_t = min(move_t + delta * SPEED / T, 1.0)
		player.position = move_from.lerp(move_to, move_t)
		wick.position = w_from.lerp(w_to, move_t)
		if move_t < 0.5:
			_face(facing, 0 if step_count % 2 == 0 else 2)
		else:
			_face(facing, 1)
		if move_t >= 1.0:
			moving = false
	if moving or talking or case_panel.visible:
		return
	var d := _dir_held()
	if d == Vector2i.ZERO:
		return
	facing = d
	var target := p_tile + d
	if is_blocked(target):
		_face(d, 1)
		return
	# Wick steps into the tile you just left
	var old := p_tile
	if target == w_tile:
		w_tile = p_tile
	else:
		w_tile = old
	p_tile = target
	move_from = player.position
	move_to = _tile_pos(p_tile)
	w_from = wick.position
	w_to = _tile_pos(w_tile) + Vector2(0, 2)
	var wd := w_to - w_from
	if wd.x > 0.1:
		wick.flip_h = true
		wick_light.position = Vector2(-8, -4)
	elif wd.x < -0.1:
		wick.flip_h = false
		wick_light.position = Vector2(8, -4)
	move_t = 0.0
	moving = true
	step_count += 1
