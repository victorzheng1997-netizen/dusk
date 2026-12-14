extends SceneTree
## Preview only. Use the game's own controls with local macOS typefaces.
const SCREENS := ["Pause", "Field Guide", "Case File", "Guide preview"]
var game
var view
var maritime := false
var screen := 0
var fonts := {}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.new_game()
	game.state.map = "harbour"
	game.options.resolution = "720p"
	game.options.apply(self)
	var pier = load("res://ui/title_harbour.gd").new()
	root.add_child(pier)
	pier.stop_audio()
	var args := OS.get_cmdline_user_args()
	if "--stills" in args:
		var folder := args[args.find("--stills") + 1]
		await create_timer(0.75).timeout
		for i in SCREENS.size():
			screen = i
			for variant in [false, true]:
				maritime = variant
				_draw()
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				var path := folder.path_join("%s%d.png" % ["b" if maritime else "a", i])
				if root.get_texture().get_image().save_png(path) != OK:
					quit(1)
					return
		quit()
	else:
		_draw()
		root.window_input.connect(_key)


func _key(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_TAB: maritime = not maritime
		KEY_A: maritime = false
		KEY_B: maritime = true
		KEY_RIGHT, KEY_DOWN, KEY_SPACE: screen = posmod(screen + 1, SCREENS.size())
		KEY_LEFT, KEY_UP: screen = posmod(screen - 1, SCREENS.size())
		KEY_ESCAPE:
			quit()
			return
		_: return
	_draw.call_deferred()


func _face(label: Label, family: String, points: int, tracking := 0) -> void:
	var key := family + str(tracking)
	if not fonts.has(key):
		var base := SystemFont.new()
		base.font_names = PackedStringArray([family])
		var face := FontVariation.new()
		face.base_font = base
		face.spacing_glyph = tracking
		fonts[key] = face
		print(family, " -> ", base.get_font_name(), " ", base.get_font_style_name())
	label.add_theme_font_override("font", fonts[key])
	label.add_theme_font_size_override("font_size", points)


func _heading(label: Label, points: int) -> void:
	label.uppercase = maritime
	_face(label, "DIN Condensed" if maritime else "Baskerville", points + 2 if maritime else points, 1 if maritime else 0)
	if maritime:
		label.position.y += roundi(points * 0.16)


func _choice(label: Label) -> void:
	label.uppercase = maritime
	_face(label, "DIN Alternate" if maritime else "Gill Sans", 13 if maritime else 15)


func _draw() -> void:
	if view:
		view.free()
	game.busy = false
	root.title = "Dusk    /    %s    /    %s        Tab switches type     Arrows change screen     Esc closes" % ["B   Maritime" if maritime else "A   Literary", SCREENS[screen]]
	if screen == 2:
		view = load("res://case/case_file_ui.gd").new()
		root.add_child(view)
		view.set_process(false)
		view.open()
		view.set_page(2)
		for tab in view._tabs:
			_choice(tab)
		for row in view._list.get_children():
			_choice(row)
		_heading(view._title, 19)
		_face(view._body, "Gill Sans" if maritime else "Baskerville", 15)
		for l in [view._source, view._count, view._slots[0], view._slots[1]]:
			_face(l, "DIN Alternate" if maritime else "Gill Sans", 14)
		return
	view = load("res://ui/pause_menu.gd").new()
	root.add_child(view)
	view.set_process(false)
	view.open()
	view._menu.set_process(false)
	if screen == 1:
		view._on_chosen("Field Guide")
		var guide = view._guide
		guide.tab = 1
		guide._draw_page()
		for l in guide.get_child(0).get_children():
			if not l is Label or l.autowrap_mode != TextServer.AUTOWRAP_OFF:
				continue
			if l.text in guide.TABS:
				_choice(l)
			elif l.text == "Wick":
				_heading(l, 34)
			elif l.text == "Rook's notes":
				_heading(l, 18)
			elif l.text == "FIELD GUIDE":
				_face(l, "DIN Condensed" if maritime else "Baskerville", 16 if maritime else 12, 1)
				if maritime:
					l.position.y += 2
			else:
				_face(l, "DIN Alternate" if maritime else "Gill Sans", 14)
		return
	if screen == 3:
		view._menu.move(1)
	for l in view._nav.get_children():
		if l is Label and l.text == "PAUSED":
			l.position.y -= 3
		l.text = "Paused"
			_heading(l, 20)
	_face(view._place, "DIN Alternate" if maritime else "Gill Sans", 14)
	for pair in view._menu.get_children():
		for row in pair.get_children():
			_choice(row)
	for l in view._preview.get_children():
		if not l is Label:
			continue
		if l.uppercase:
			l.position.y -= 3
			l.uppercase = false
		if l.text in ["Wick", "New observations"]:
			_heading(l, 19)
		else:
			_face(l, "DIN Alternate" if maritime else "Gill Sans", 13 if screen == 0 else 14)
