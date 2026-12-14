extends SceneTree
## Local design comparison only. No production scene or save is changed.

const CREAM := Color("#F3E5CC")
const BRASS := Color("#F8C786")
const NAVY := Color("#141725")
const INK := Color("#312933")
const WINE := Color("#592D41")
const DUST := Color("#DBB795")
const TABS := ["Habitat", "Notes", "Study", "Moves"]
const IDS := ["wick", "gull", "tinclaw", "haarmoth"]

class GuidePage extends Control:
	func _process(delta: float) -> void:
		get_tree()._tick(delta)


var page := GuidePage.new()
var mode := 0
var subject := 0
var tab := 1
var move_no := 0
var data
var guide
var pier
var art: TextureRect
var poses := []
var clock := 0.0
var capture := false
var paper := ShaderMaterial.new()
var rustle := AudioStreamPlayer.new()
var transition: Tween
var active_tab: Panel
var switch_requested := false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = floor(FRAGCOORD.xy / 2.0);
	float fibre = fract(52.982 * fract(dot(p, vec2(0.06711, 0.00584))));
	float shade = 0.035 * fibre + 0.046 * UV.y + 0.022 * UV.x;
	COLOR.rgb *= vec3(1.0, 0.995, 0.97) - shade * vec3(0.55, 0.85, 1.1);
}
"""
	paper.shader = shader
	root.add_child(rustle)
	rustle.bus = "Effects"
	rustle.volume_db = -11
	var args := OS.get_cmdline_user_args()
	capture = "--stills" in args
	var game := root.get_node("Game")
	game.new_game()
	game.options.resolution = "720p"
	game.options.apply(self)
	data = load("res://core/game_data.gd")
	guide = load("res://core/field_guide.gd")
	root.window_input.connect(_window_input)
	root.get_node("Controls").changed.connect(_draw)
	pier = load("res://ui/title_harbour.gd").new()
	root.add_child(pier)
	if capture:
		pier.stop_audio()
	var layer := CanvasLayer.new()
	layer.layer = 35
	root.add_child(layer)
	layer.add_child(page)
	page.size = Vector2(640, 360)
	_draw()
	if capture:
		await create_timer(1.1).timeout
		var folder := args[args.find("--stills") + 1]
		for i in 2:
			mode = i
			_draw()
			await process_frame
			await RenderingServer.frame_post_draw
			var err := root.get_texture().get_image().save_png(folder.path_join(["notebook.png", "archive.png"][i]))
			if err != OK:
				quit(1)
				return
		if "--audit" in args:
			for i in range(1, IDS.size()):
				subject = i
				mode = 0
				_draw()
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(folder.path_join(IDS[i] + ".png"))
			await _audit()
		quit()


func _rect(x: int, y: int, w: int, h: int, color: Color) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = color
	bar.position = Vector2(x, y)
	bar.size = Vector2(w, h)
	page.add_child(bar)
	return bar


func _text(words: String, x: int, y: int, width: int, points: int, ink: Color, center := false) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.size = Vector2(width, points + 4)
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = words
	page.add_child(l)
	return l


func _image(path: String, x: int, y: int, side: int) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = load(path)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.position = Vector2(x, y)
	sprite.size = Vector2(side, side)
	page.add_child(sprite)
	return sprite


func _body(words: String, x: int, y: int, w: int, ink: Color) -> void:
	var l := _text("", x, y, w, 14, ink)
	l.add_theme_font_override("font", load("res://ui/fonts/Literata-Italic.ttf" if tab == 1 else "res://ui/fonts/Literata.ttf"))
	l.add_theme_constant_override("line_spacing", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = words.replace("put. I'm", "put.\nI'm")
	l.name = "Observation"


func _types(x: int, y: int, ink: Color) -> void:
	for kind in data.species(IDS[subject]).types:
		var icon := _image("res://art/ui/type_%s.png" % kind.to_lower(), x, y + 4, 16)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var l := _text(kind, x + 21, y, 44, 19, ink)
		x += 38 + ceili(l.get_minimum_size().x)


func _copy() -> Array:
	var id: String = IDS[subject]
	var s: Dictionary = data.species(id)
	match tab:
		0:
			return ["Habitat", guide.HABITAT[id]]
		1:
			return ["Rook's notes", guide.FRIEND[id]]
		2:
			var weak: Array = s.weak.filter(func(t): return t not in ["Electric", "Ice"])
			return ["Matchups", "Weak to " + ", ".join(weak) + ".\nResists " + ", ".join(s.resists) + "."]
		_:
			var m: Dictionary = data.move(s.learnset[move_no][1])
			return [m.name + "    %d/%d" % [move_no + 1, s.learnset.size()], m.note]


func _draw() -> void:
	for child in page.get_children():
		child.free()
	poses.clear()
	var copy := _copy()
	var id: String = IDS[subject]
	root.title = "Dusk   /   " + ["B1    Open Journal", "B2    Midnight Journal"][mode] + "     •     Tab switches concepts"
	if mode == 0:
		_book(id, copy)
	else:
		_archive(id, copy)
	_controls()


# The bindings and paper are Godot controls. All character art comes from Dusk.
func _panel(x: int, y: int, w: int, h: int, fill: Color, edge: Color, radius := 3) -> Panel:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = false
	p.add_theme_stylebox_override("panel", s)
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	page.add_child(p)
	return p


func _wash(x: int, y: int, w: int, h: int, colors: Array, stops: Array) -> void:
	var t := TextureRect.new()
	var texture := GradientTexture1D.new()
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array(stops)
	texture.gradient.colors = PackedColorArray(colors)
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2(x, y)
	t.size = Vector2(w, h)
	page.add_child(t)


func _sheet(x: int, y: int, w: int, h: int) -> void:
	_panel(x + 1, y + 4, w, h, DUST, Color("#866D6B"))
	_panel(x, y + 2, w, h, CREAM, Color("#C79E84"))
	_panel(x, y, w, h, CREAM, DUST)
	var grain := _rect(x + 1, y + 1, w - 2, h - 2, CREAM)
	grain.material = paper


func _ribbon(x: int, y: int, length: int) -> void:
	var tag := Polygon2D.new()
	tag.polygon = PackedVector2Array([Vector2(0,0),Vector2(15,0),Vector2(15,length),Vector2(8,length-5),Vector2(0,length)])
	tag.color = Color("#91465A")
	tag.position = Vector2(x, y)
	page.add_child(tag)
	_rect(x + 2, y, 1, length - 4, Color("#BC7279"))
	_rect(x + 12, y, 1, length - 4, WINE)


func _binding(x: int, y: int, h: int) -> void:
	_wash(x - 14, y, 29, h, [Color(INK, 0), Color(INK, 0.13), Color(INK, 0.47), Color(INK, 0.19), Color(INK, 0)], [0, 0.3, 0.49, 0.65, 1])
	for i in range(y + 15, y + h - 9, 23):
		_rect(x - 4, i, 9, 3, Color(INK, 0.68))
		_rect(x - 3, i, 7, 1, DUST)


func _tabs(x: int, y: int, step: int) -> void:
	for i in TABS.size():
		var active := i == tab
		var top := y - 5 if active else y
		var left := x + step * i
		var button := _panel(left, top, step - 3, 35, Color("#91465A") if active else Color("#222F41"), Color("#BC7279") if active else Color("#54566F"), 4)
		_text(TABS[i], left, top + 1, step - 3, 19, CREAM if active else DUST, true)
		if active:
			active_tab = button
			_rect(left + 8, top + 24, step - 19, 1, BRASS)


func _name(id: String, x: int, y: int, color: Color) -> void:
	var n := _text(data.species(id).name, x, y, 210, 32 if id == "wick" else 24, color)
	n.add_theme_font_override("font", load("res://ui/fonts/Literata.ttf"))


func _sprite(id: String, x: int, y: int, side: int) -> void:
	for pose in ["idle", "breathe"]:
		poses.append(load("res://art/world/battle/%s/%s.png" % [id, pose]))
	art = _image(poses[0].resource_path, x, y, side)
	art.flip_h = true


func _book(id: String, copy: Array) -> void:
	_rect(0, 0, 640, 360, Color(NAVY, 0.37))
	_panel(59, 57, 530, 253, Color(NAVY, 0.66), Color(NAVY, 0.35), 9)
	_tabs(76, 25, 68)
	_panel(54, 49, 532, 254, WINE, INK, 7)
	_panel(57, 52, 526, 247, WINE, Color("#BC7279"), 5)
	_sheet(63, 57, 290, 234)
	_sheet(353, 57, 223, 234)
	_binding(352, 58, 233)
	_ribbon(336, 286, 29)
	_text("FIELD GUIDE", 373, 65, 112, 19, WINE)
	_text("%02d / %02d" % [subject + 1, IDS.size()], 493, 65, 60, 17, WINE, true)
	_rect(372, 90, 180, 1, Color("#C79E84"))
	var mood := "trusting" if id == "gull" else "neutral"
	var portrait := _image("res://art/busts/%s_%s.png" % [id, mood], 377, 92, 168)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.flip_h = id == "tinclaw"
	_rect(372, 260, 180, 1, Color("#9E8078"))
	var nickname: String = data.speaker(id).name
	_text("Befriended" if nickname == data.species(id).name else nickname, 372, 261, 180, 19, WINE, true)
	_name(id, 87, 77, INK)
	_types(88, 125, INK)
	_sprite(id, 238, 56, 96)
	_rect(87, 158, 241, 1, Color("#9E8078"))
	_text(copy[0], 87, 164, 244, 22, WINE)
	_body(copy[1], 87, 194, 244, INK)


func _archive(id: String, copy: Array) -> void:
	_wash(0, 0, 640, 360, [Color(NAVY, 0), Color(NAVY, 0.06), Color(NAVY, 0.62)], [0, 0.4, 1])
	_tabs(334, 21, 69)
	_panel(319, 49, 305, 260, Color(NAVY, 0.65), Color(NAVY, 0.3), 6)
	_panel(313, 45, 304, 259, Color("#1C2635"), NAVY, 6)
	_panel(317, 49, 296, 250, Color("#1C2635"), Color("#A08057"), 4)
	_text("FIELD GUIDE", 338, 59, 116, 20, BRASS)
	_text("%02d / %02d" % [subject + 1, IDS.size()], 535, 60, 61, 18, DUST, true)
	_name(id, 338, 89, CREAM)
	_types(339, 133, CREAM)
	_sprite(id, 488, 55, 112)
	_sheet(324, 168, 281, 123)
	_ribbon(569, 164, 34)
	_text(copy[0], 341, 176, 215, 20, WINE)
	_rect(341, 202, 247, 1, Color("#C79E84"))
	_body(copy[1], 341, 207, 247, INK)


func _controls() -> void:
	var prompts = root.get_node("Controls")
	_rect(0, 318, 640, 42, Color(NAVY, 0.91))
	_rect(0, 318, 640, 1, Color(DUST, 0.35))
	var actions := [["{up_down}", "Creature"], ["{left_right}", "Tab"], ["{confirm}", "Next move" if tab == 3 else "Next tab"], ["{cancel}", "Back"]]
	var x := 22 if prompts.device else 64
	for a in actions:
		var key := _text("", x, 327, 88 if prompts.device else 46, 19, BRASS, true)
		prompts.prompt(key, a[0])
		_text(a[1], x + (90 if prompts.device else 50), 327, 60 if a == actions[3] else 88, 19, CREAM)
		x += 139 if prompts.device == 0 else (176 if a == actions[0] else 143)


func _window_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		switch_requested = true


func _tick(delta: float) -> void:
	if not pier:
		return
	clock = fmod(clock + delta, 1.75)
	if poses.size() == 2:
		art.texture = poses[int(clock > 1.12)]
	if capture:
		return
	if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		quit()
		return
	var y := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	var x := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if Input.is_action_just_pressed("case_file") or switch_requested:
		switch_requested = false
		mode = 1 - mode
	elif y:
		subject = posmod(subject + y, IDS.size())
		move_no = 0
	elif x:
		tab = posmod(tab + x, 4)
	elif Input.is_action_just_pressed("confirm"):
		if tab == 3:
			move_no = (move_no + 1) % data.species(IDS[subject]).learnset.size()
		else:
			tab += 1
	else:
		return
	_draw()
	if transition:
		transition.kill()
	rustle.stream = load("res://audio/foley/page.wav" if y else "res://audio/foley/paper.wav")
	rustle.play()
	var note := page.get_node("Observation") as Label
	transition = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	transition.tween_property(note, "modulate:a", 1.0, 0.14).from(0.2)
	transition.tween_property(note, "position:y", note.position.y, 0.14).from(note.position.y + 4)
	transition.tween_property(active_tab, "position:y", active_tab.position.y, 0.12).from(active_tab.position.y + 5)
	return


func _audit() -> void:
	for device in [1, 2, 0]:
		root.get_node("Controls").use(device)
		await process_frame
		for l in page.get_children():
			if l is Label and l.position.y == 327 and l.get_rect().end.x > 640:
				print("Check footer ", l.text, l.get_rect())
	for layout in 2:
		mode = layout
		for i in IDS.size():
			subject = i
			for t in 4:
				tab = t
				for n in (data.species(IDS[i]).learnset.size() if t == 3 else 1):
					move_no = n
					_draw()
					await process_frame
					var body := page.get_node("Observation") as Label
					if body.get_rect().end.y > [289, 289][mode]:
						print("Overflow ", [mode, i, t, n, body.get_rect()])
	capture = false
	var before := mode
	var key := InputEventKey.new()
	key.keycode = KEY_TAB
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	print("Tab switched: ", before != mode)
	key.pressed = false
	Input.parse_input_event(key)
	for action in ["move_up", "move_right", "confirm", "case_file"]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		Input.parse_input_event(event)
		await process_frame
		await process_frame
		event.pressed = false
		Input.parse_input_event(event)
		await process_frame
		print(action, " ", [mode, subject, tab, move_no])
	print("Guide audit complete")
