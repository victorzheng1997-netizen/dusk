class_name PauseMenu
extends CanvasLayer
## Esc menu: Party, Field Guide, Case File, Map, Conversation log, Save, Options, Music credits, Quit game, Back.

signal open_case_file
signal open_log
signal party_changed

const LEVELS := ["volume", "music", "ambience", "effects", "voices"]
const SETTINGS := ["text_speed", "tv_mode", "auto_advance", "rumble", "buttons", "next_stop", "battle_speed", "hold_speed", "turn_zoom", "turn_arrow", "next_move", "exp_bar", "volume", "music", "ambience", "effects", "voices",
	"window", "resolution", "render_percent", "fps_limit", "vsync", "performance", "graphics"]
const TITLES := ["Text speed", "TV mode", "Auto-advance", "Controller rumble", "Buttons", "Next stop", "Battle speed", "Hold to speed up", "Turn zoom", "Turn arrow", "Enemy next move", "EXP in fights", "Master", "Music", "Ambience", "Effects", "Voices",
	"Display mode", "Resolution", "Render scale", "Frame limit", "VSync", "Performance stats", "Graphics"]

const Style := preload("res://ui/menu_style.gd")
const Journal := preload("res://ui/journal.gd")
const GROUPS := ["Gameplay", "Battle", "Audio", "Display"]
const STARTS := [0, 6, 12, 17]
const GROUP_HELP := [
	"Text, buttons and story hints.",
	"How fast fights play out and what they show.",
	"How loud everything is.",
	"The window, frame rate and graphics quality.",
]
const HELP := [
	"How quickly dialogue appears on screen.",
	"Make text larger, for playing on a TV from across the room.",
	"Move to the next line once there's been time to read it. Choices wait for you.",
	"Shake the controller when hits land.",
	"Choose what each key and controller button does.",
	"Show where to go next on the map and when you load.",
	"How quickly fights play out. Choosing is never rushed.",
	"Hold Run during a fight to play it three times as fast.",
	"Move the camera closer to whoever is taking a turn.",
	"Mark the fighter whose turn it is with an arrow.",
	"Show what each opponent plans to do next.",
	"Show progress toward the next level below HP.",
	"Adjust all sounds together.",
	"Adjust the score and songs.",
	"Adjust background sounds like wind and waves.",
	"Adjust action and interface sounds.",
	"Adjust the voice sounds that play with dialogue.",
	"Play in a window or fill the screen.",
	"Choose the output size. Native fits your screen.",
	"Lower the 3D resolution while keeping text sharp.",
	"Limit how many frames the game draws each second.",
	"Sync frames to the display to reduce screen tearing.",
	"Show frame rate, frame times, CPU and GPU use at the top.",
	"Lower lighting and effects quality for smoother play.",
]

signal settings_closed
## The game is saved, or the player chose to leave without it.
signal quitting
signal title_graphics_changed

class Navigation extends MenuList:
	func _process(delta: float) -> void:
		if not active or not is_visible_in_tree() or Engine.get_process_frames() == _built_frame:
			return
		if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
			Controls.click("move")
			var rows := ceili(items.size() / 2.0)
			move(-rows if index >= rows else mini(rows, items.size() - index - 1))
		else:
			super._process(delta)

	func _redraw() -> void:
		for child in get_children():
			child.free()
		var rows := ceili(items.size() / 2.0)
		for i in rows:
			var pair := HBoxContainer.new()
			add_child(pair)
			for j in [i, i + rows]:
				if j < items.size():
					var row := Label.new()
					row.text = items[j]
					Style.row(row, j == index, false, Vector2(146, 20 if rows == 5 else 25), 15)
					pair.add_child(row)


const MUSIC_CREDITS := """Home Was You  /  Katabasis I
Scott Buckley    www.scottbuckley.com.au
CC BY 4.0    creativecommons.org/licenses/by/4.0/
Trimmed, faded and mixed for looping playback.

Moil    Ruskerdax
The Bard's Tale    RandomMind
Regret    Wolfgang_
CC0 1.0

Original score    Astra, Opus and Neon"""

var _open := false
var _root: Control
var _menu: MenuList
var _detail: Label
var _settings: Panel
var _rows: Array[Label] = []
var _values: Array[Label] = []
var _readout: Label
var _keys: Label
var _controls: String
var _roster := PartyRoster.new()
## The party book: its spread and the roster on the left page.
var _book: Control
var _party_count: Label
var _card: StatsCard
var _resting := preload("res://ui/resting_list.gd").new()
var _resting_note: Label
## Asking who makes room for the friend who just joined.
var _newcomer := false
var _sub := ""
var _opt_index := 0
## Options opens on its list of sections. True once inside one.
var _in_section := false
var _opened_frame := -1
## The main list, to come back to from the question about quitting.
var _items := []


var _map := preload("res://ui/town_map.gd").new()
var _direct_map := false
var _guide := preload("res://ui/field_guide_view.gd").new()
var _moves := preload("res://ui/moves_view.gd").new()
var _buttons := preload("res://ui/buttons_page.gd").new()
var _updated: ColorRect
var _learned: ColorRect
var _nav: Panel
var _place: Label
var _shade: ColorRect
var _heading: Label
var _location: Label
var _preview := preload("res://ui/menu_preview.gd").new()
var _groups: Array[Label] = []
var _sections: Panel
var _help: Label
var _title_only := false


func _ready() -> void:
	layer = 25
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_shade = Style.rule(_root, Rect2(0, 0, 640, 360), Color(Journal.NAVY, 0.37))
	var book := Journal.new(_root)
	_nav = book.panel(302, 16, 322, 280, Color("#1C2635"), Journal.NAVY, 6)
	var cover := Journal.new(_nav)
	cover.panel(4, 4, 314, 271, Color("#1C2635"), Color("#A08057"), 4)
	Style.pause_heading(cover.text("PAUSED", 20, 10, 90, 20, Journal.BRASS), 22)
	_place = cover.text("", 105, 11, 196, 18, Journal.DUST)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cover.sheet(12, 149, 297, 114)
	cover.ribbon(288, 146, 32)
	_preview.position = Vector2(25, 156)
	_preview.size = Vector2(270, 102)
	_nav.add_child(_preview)
	_menu = Navigation.new()
	_menu.position = Vector2(13, 38)
	_menu.add_theme_constant_override("separation", 2)
	_nav.add_child(_menu)
	_updated = Style.rule(_nav, Rect2(146, 69, 5, 5), Style.GOLD)
	_learned = Style.rule(_nav, Rect2(146, 48, 5, 5), Style.GOLD)
	for page in [_guide, _moves, _map, _buttons]:
		_root.add_child(page)
		page.hide()
	_menu.chosen.connect(_on_chosen)
	_menu.focused.connect(_focus_item)
	var panel := Style.panel(_root, Rect2(16, 16, 412, 278))
	panel.name = "Detail"
	_heading = Style.label(panel, "", Rect2(16, 4, 220, 34), 21, Style.GOLD, "Baskerville")
	_location = Style.label(panel, "", Rect2(215, 6, 181, 30), 14, Style.MUTED)
	_location.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Style.rule(panel, Rect2(16, 38, 380, 1))
	_detail = Style.label(panel, "", Rect2(16, 44, 380, 226))
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_book()
	_build_resting()
	var controls := Style.panel(_root, Rect2(0, 318, 640, 42))
	controls.name = "Controls"
	_keys = Style.label(controls, "", Rect2(28, 4, 584, 34), 19, Style.PAPER, "")
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_settings()
	GrowText.new(_root)
	get_window().size_changed.connect(_update_readout, CONNECT_DEFERRED)
	_root.hide()


func _focus_item(item: String) -> void:
	_heading.text = "Resume" if item == "Back" else item
	_location.text = SaveSlots.PLACES.get(Game.state.map, Game.state.map.capitalize())
	_place.text = _location.text
	_detail.hide()
	_roster.hide()
	_preview.show()
	_preview.show_item(item)
	if _sub == "quit":
		Controls.prompt(_keys, "{confirm}   Select        {cancel}   Back")
	elif item == "Back":
		Controls.prompt(_keys, "{move}   Move      {run}   Run      {confirm}   Interact      {log}   Log      {cancel}   Resume")
	else:
		Controls.prompt(_keys, _controls)


func is_open() -> bool:
	return _open


func open() -> bool:
	if _open or Game.busy:
		return false
	_open = true
	_opened_frame = Engine.get_process_frames()
	Game.busy = true
	_sub = ""
	_controls = "{move}  Move    {confirm}  Select    {town_map}  Map    {case_file}  Case file    {log}   Log    {cancel}  Resume"
	if not _map.available():
		_controls = "{move}   Move      {confirm}   Select      {log}   Log      {cancel}   Resume"
		_items = ["Conversation log", "Save", "Options", "Music credits", "Quit game", "Back"]
	else:
		_items = ["Party", "Field Guide", "Case File", "Map", "Conversation log", "Save", "Options", "Music credits", "Quit game", "Back"]
	_menu.set_items(_items)
	_refresh_marker()
	_menu.active = true
	_root.get_node("Detail").hide()
	_shade.color.a = 0.16
	_nav.show()
	_settings.hide()
	_readout.get_parent().hide()
	_sections.hide()
	_resting.get_parent().hide()
	_card.hide()
	_book.hide()
	_newcomer = false
	_map.hide()
	_direct_map = false
	_guide.hide()
	_moves.hide()
	Controls.prompt(_keys, _controls)
	_root.visible = true
	return true


func map_available() -> bool:
	return _map.available()


func open_map() -> void:
	if _map.available() and open():
		_direct_map = true
		_on_chosen("Map")


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	Game.busy = false


func party_lines() -> Array[String]:
	var out: Array[String] = []
	for c in Game.state.party:
		out.append("%s  Lv %d  HP %d/%d" % [c.own_name(), c.level, c.hp, c.max_hp()])
	return out


## After befriending someone with a full party: straight to who rests instead.
func open_newcomer() -> bool:
	if Game.state.resting.is_empty() or not open():
		return false
	_newcomer = true
	_on_chosen("Party")
	return true


## Straight to the party, from someone at Ada's.
func open_party() -> void:
	if not Game.state.resting.is_empty() and open():
		_on_chosen("Party")
		_show_party(_first_to_rest())


func _first_to_rest() -> int:
	for i in Game.state.party.size():
		if Game.state.can_rest(i):
			return i
	return -1


func _trading() -> bool:
	return not Game.state.resting.is_empty() and Game.state.can_trade()


## The party with the cursor on `member`, and the resting friends beside it
## with theirs on `rested`, or -1 while nobody is trading places.
func _show_party(member: int, rested := -1) -> void:
	var s := Game.state
	if _newcomer:
		rested = s.resting.size() - 1
	_roster.selected = member
	_roster.refresh(s.party, party_lines())
	_party_count.text = "%d of %d travelling" % [s.party.size(), DlgRunner.PARTY_MAX]
	# The friend's card, or the list at Ada's while trading places with it.
	var trading := _newcomer or rested >= 0
	_resting.get_parent().visible = trading
	_card.visible = not trading
	_card.show_friend(s.party[member], s.resting)
	_resting.refresh(s.resting, rested)
	if _newcomer:
		var friend: String = s.resting[-1].own_name()
		_resting_note.text = "Who goes home to Ada's so %s can come along?" % friend
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Send home        {cancel}   Send %s home" % friend)
	elif rested >= 0:
		_resting_note.text = "Who takes %s's place?" % s.party[member].own_name()
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Swap        {cancel}   Back")
	else:
		_resting_note.text = "Wick always comes along." if _trading() else "Trade places there, or anywhere Rook can rest."
		var trade := "{case_file}   Trade places        " if _trading() and s.can_rest(member) else ""
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Moves        " + trade + "{cancel}   Back")


## The party page: pick a friend to see their moves, or to trade for one who is
## resting. A newcomer is already picked, so it only asks who makes room.
func _run_party() -> void:
	var s := Game.state
	var choosing := _resting.selected >= 0 and not _newcomer
	var way := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	if way:
		Controls.click("move")
	if way and choosing:
		_resting.move(way)
	elif way:
		var i := _roster.selected
		for n in s.party.size():
			i = posmod(i + way, s.party.size())
			if not _newcomer or s.can_rest(i):
				break
		_show_party(i)
	elif Input.is_action_just_pressed("confirm"):
		Controls.click("choose")
		if choosing or _newcomer:
			s.swap(_roster.selected, _resting.selected)
			var done := _newcomer
			if done:
				close()
			else:
				_show_party(_roster.selected)
			party_changed.emit()
		else:
			_moves.open(s.party[_roster.selected], _keys)
			Journal.rustle(_root, true)
			for other: Control in [_book, _nav, _resting.get_parent(), _card]:
				other.hide()
	elif Input.is_action_just_pressed("case_file") and not choosing and not _newcomer and _trading() and s.can_rest(_roster.selected):
		Controls.click("choose")
		_show_party(_roster.selected, 0)
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		Controls.click("back")
		if _newcomer:
			close()
		elif choosing:
			_show_party(_roster.selected)
		else:
			_leave_detail()


func _refresh_marker() -> void:
	_updated.visible = "Field Guide" in _menu.items and Game.state.guide.pages(Game.state).any(func(e): return e.unread)
	_learned.visible = "Party" in _menu.items and Game.state.party.any(func(c): return not c.unseen.is_empty())


func _leave_detail() -> void:
	_map.hide()
	if _sub == "guide":
		_guide.hide()
		_refresh_marker()
	_sub = ""
	_show_settings(false)
	if _title_only:
		_title_only = false
		_open = false
		_root.hide()
		settings_closed.emit()
		return
	_menu.active = true
	_menu._built_frame = Engine.get_process_frames()
	_root.get_node("Detail").hide()
	_shade.color.a = 0.16
	_nav.show()
	_book.hide()
	_resting.get_parent().hide()
	_card.hide()
	_focus_item(_menu.selected())
	Controls.prompt(_keys, _controls)


## The spread, then the roster on its left page and the friend's card on its
## right. The list at Ada's takes the card's place while trading.
func _build_book() -> void:
	_book = Control.new()
	_book.name = "PartyBook"
	_book.size = Vector2(640, 360)
	_root.add_child(_book)
	var book := Journal.new(_book)
	book.party_book(0)
	_party_count = book.heading("THE PARTY", "", 80, 218)
	var left := Control.new()
	left.name = "LeftPage"
	left.position = Vector2(63, 57)
	left.size = Vector2(Journal.SPINE - 63, 234)
	_book.add_child(left)
	_roster.position = Vector2(11, 37)
	_roster.size = Vector2(PartyRoster.WIDTH, PartyRoster.ROW * DlgRunner.PARTY_MAX)
	left.add_child(_roster)
	_card = StatsCard.new()
	_book.add_child(_card)


func _build_resting() -> void:
	var panel := Control.new()
	panel.name = "AtAdas"
	panel.position = Vector2(Journal.SPINE + 4, 57)
	panel.size = Vector2(246, 234)
	_book.add_child(panel)
	var page := Journal.new(panel)
	page.heading("AT ADA'S", "Resting", 16, 216)
	for child in panel.get_children():
		child.position.y -= 57
	_resting.position = Vector2(12, 37)
	_resting.size = Vector2(224, _resting.ROWS * _resting.ROW + 14)
	panel.add_child(_resting)
	_resting_note = page.words("", 16, 196, 216, 34, 13, Journal.INK, "hand")
	_resting_note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func open_title_options() -> void:
	_title_only = true
	_open = true
	_opened_frame = Engine.get_process_frames()
	_root.show()
	_resting.get_parent().hide()
	_card.hide()
	_on_chosen("Options")


## Asks first, because Back sits right beside it. Saving can fail, so then it
## says so and leaves the choice with the player.
func _ask_to_quit(leave := "Save and quit") -> void:
	_sub = "quit"
	_updated.hide()
	_learned.hide()
	_menu.set_items(["Keep playing", leave])


func _keep_playing() -> void:
	_sub = ""
	_menu.set_items(_items, [], "Quit game")
	_refresh_marker()


func _on_chosen(item: String) -> void:
	match item:
		"Quit game":
			_ask_to_quit()
			return
		"Keep playing":
			_keep_playing()
			return
		"Save and quit":
			if Game.save_now() != OK:
				_ask_to_quit("Quit anyway")
				return
			_menu.active = false
			quitting.emit()
			return
		"Quit anyway":
			_menu.active = false
			quitting.emit()
			return
	_shade.color.a = 0.37 if item in ["Field Guide", "Party"] else 0.62
	_preview.hide()
	_heading.text = item
	_roster.visible = item == "Party"
	_book.visible = item == "Party"
	_detail.visible = not _roster.visible
	match item:
		"Party":
			_nav.hide()
			_root.get_node("Detail").hide()
			_sub = "party"
			_menu.active = false
			Journal.rustle(_root)
			_show_party(_first_to_rest() if _newcomer else 0)
		"Field Guide":
			var entries := Game.state.guide.pages(Game.state)
			if entries.is_empty():
				_show_detail("guide", "No sightings yet.")
				return
			_sub = "guide"
			_menu.active = false
			_root.get_node("Detail").hide()
			_nav.hide()
			_guide.open(entries, _keys)
		"Map":
			_sub = "map"
			_menu.active = false
			_nav.hide()
			_root.get_node("Detail").hide()
			_map.open(_keys)
		"Case File":
			close()
			open_case_file.emit()
		"Conversation log":
			close()
			open_log.emit()
		"Save":
			var err := Game.save_now()
			_show_detail("saved", _saved() if err == OK else Game.SAVE_FAILED)
		"Options":
			_opt_index = 0
			_sub = "options"
			_menu.active = false
			_root.get_node("Detail").hide()
			_nav.hide()
			_sections.show()
			_settings.show()
			_readout.get_parent().show()
			_enter_section(false)
		"Music credits":
			_show_detail("credits", MUSIC_CREDITS)
		"Back":
			close()


func _saved() -> String:
	var paths := SaveSlots.paths()
	return "Saved." if paths.size() == 1 else "Saved in slot %d." % (paths.find(Game.save_path) + 1)


func _show_detail(kind: String, text: String) -> void:
	_nav.hide()
	_root.get_node("Detail").position.x = 114
	_sub = kind
	_menu.active = false
	Style.print_type(_detail, 14 if kind == "credits" else 15)
	Controls.prompt(_keys, "{confirm}   Done        {cancel}   Back")
	_detail.text = text
	_root.get_node("Detail").visible = true


func _build_settings() -> void:
	_settings = Style.panel(_root, Rect2(16, 16, 412, 278))
	Style.label(_settings, "Options", Rect2(16, 4, 200, 34), 21, Style.GOLD, "Baskerville")
	Style.label(_settings, "Changes save automatically", Rect2(198, 7, 198, 30), 13, Style.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Style.rule(_settings, Rect2(16, 38, 380, 1))
	for i in SETTINGS.size():
		var row := Style.label(_settings, TITLES[i], Rect2(12, 0, 388, 29))
		_rows.append(row)
		var value := Style.label(row, "", Rect2(178, 0, 198, 29), 15, Style.GOLD)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_values.append(value)
	Style.rule(_settings, Rect2(16, 231, 380, 1))
	_help = Style.label(_settings, "", Rect2(16, 234, 380, 40), 14, Style.MUTED)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sections = Style.panel(_root, Rect2(440, 16, 184, 164))
	Style.label(_sections, "SECTIONS", Rect2(16, 4, 152, 34), 14, Style.GOLD)
	Style.rule(_sections, Rect2(12, 38, 160, 1))
	for i in GROUPS.size():
		_groups.append(Style.label(_sections, GROUPS[i], Rect2(10, 44 + 29 * i, 164, 28), 16))
	var info := Style.panel(_root, Rect2(440, 190, 184, 104))
	_readout = Style.label(info, "", Rect2(8, 4, 168, 96), 15, Style.MUTED)
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _update_readout() -> void:
	if _sub != "options":
		return
	var win := get_window()
	var output := Options.output_size(win)
	var world := Vector2i((Vector2(output) * win.scaling_3d_scale).round())
	_readout.text = "3D render\n%d x %d\nOutput\n%d x %d" % [world.x, world.y, output.x, output.y]


func _section() -> int:
	return STARTS.bsearch(_opt_index, false) - 1


func _enter_section(inside: bool) -> void:
	_in_section = inside
	_opt_index = STARTS[_section()]
	if inside:
		Controls.prompt(_keys, "{up_down}   Select      {left_right}   Change      {case_file}   Next section      {cancel}   Sections")
	else:
		Controls.prompt(_keys, "{up_down}   Choose section        {confirm}   Open        {cancel}   Back")
	_draw_options()


## Up and down stay among the sections, or inside the one that's open.
func _move_option(way: int) -> void:
	Controls.click("move")
	var at := _section()
	if _in_section:
		var first: int = STARTS[at]
		var count: int = (STARTS + [SETTINGS.size()])[at + 1] - first
		_opt_index = first + posmod(_opt_index - first + way, count)
	else:
		_opt_index = STARTS[posmod(at + way, STARTS.size())]
	_draw_options()


func _draw_options() -> void:
	var o := Game.options
	var group := _section()
	_help.text = HELP[_opt_index] if _in_section else GROUP_HELP[group]
	var last: int = (STARTS + [SETTINGS.size()])[group + 1]
	# Six rows sit at full height. A longer section closes up to fit.
	var step := mini(31, 186 / (last - STARTS[group]))
	for i in GROUPS.size():
		Style.row(_groups[i], group == i and not _in_section, false, Vector2(164, 28), 16)
		_groups[i].modulate = Color.WHITE if group == i or not _in_section else Color(1, 1, 1, 0.62)
		if group == i:
			_groups[i].add_theme_color_override("font_color", Style.GOLD)
	for i in SETTINGS.size():
		var key: String = SETTINGS[i]
		var value = o.get(key) if key != "buttons" else ""
		var caption: String
		match key:
			"volume", "music", "ambience", "effects", "voices": caption = "%d%%" % roundi(value * 100)
			"render_percent": caption = "%d%%" % value
			"fps_limit": caption = "%d fps" % value if value else "Unlimited"
			"vsync", "performance", "hold_speed", "turn_zoom", "turn_arrow", "next_move", "exp_bar", "rumble", "next_stop", "tv_mode": caption = "On" if value else "Off"
			"resolution": caption = value
			"buttons": caption = "Change"
			_: caption = value.capitalize()
		var current := _in_section and i == _opt_index
		var row := _rows[i]
		row.visible = STARTS.bsearch(i, false) - 1 == group
		row.position.y = 45 + (i - STARTS[group]) * step
		Style.row(row, current, false, Vector2(388, step - 2), 15)
		row.size.y = step - 2
		_values[i].size.y = step - 2
		_values[i].text = "<  %s  >" % caption if current and key != "buttons" else caption
	_update_readout()


func _change_option(d: int) -> void:
	var o := Game.options
	var key: String = SETTINGS[_opt_index]
	if key == "buttons":
		if d > 0:
			_show_settings(false)
			_buttons.open(_keys)
		return
	if key in LEVELS:
		o.set(key, clampf(snappedf(float(o.get(key)) + d * 0.1, 0.1), 0.0, 1.0))
		o.apply(null)
	else:
		var choices := Options.choices(key)
		o.set(key, choices[posmod(choices.find(o.get(key)) + d, choices.size())])
		match key:
			"window", "resolution": o.apply_display(get_window())
			"render_percent": o.sync_render_size(get_window())
			"fps_limit", "vsync": o.apply_pacing()
			"rumble": Controls.rumble("strong")
			"graphics":
				if _title_only:
					title_graphics_changed.emit()
				else:
					o.apply_graphics(get_parent())
	o.save()
	if key == "tv_mode":
		Controls.prompt(_keys, _keys.get_meta(Controls.PROMPTS))
	_draw_options()


func _show_settings(on: bool) -> void:
	for panel in [_settings, _sections, _readout.get_parent()]:
		panel.visible = on


func _process(_d: float) -> void:
	if not _open or Engine.get_process_frames() == _opened_frame:
		return
	if _sub == "map":
		if _map.field and Input.is_action_just_pressed("cancel"):
			_map.open(_keys, true)
			return
		if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("town_map"):
			Controls.click("back")
			if _direct_map:
				close()
			else:
				_leave_detail()
		else:
			_map.navigate()
		return
	if _sub == "guide" and _guide.visible:
		if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
			Controls.click("back")
			_leave_detail()
		else:
			_guide.navigate()
		return
	if _sub == "options" and _buttons.visible:
		if not _buttons.navigate():
			_show_settings(true)
			_enter_section(true)
			_opt_index = SETTINGS.find("buttons")
			_draw_options()
		return
	if _sub == "options":
		if Input.is_action_just_pressed("case_file"):
			Controls.click("move")
			_opt_index = STARTS[(_section() + 1) % STARTS.size()]
			_draw_options()
		elif Input.is_action_just_pressed("move_up"):
			_move_option(-1)
		elif Input.is_action_just_pressed("move_down"):
			_move_option(1)
		elif not _in_section and Input.is_action_just_pressed("confirm"):
			Controls.click("choose")
			_enter_section(true)
		elif _in_section and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause")):
			Controls.click("back")
			_enter_section(false)
		elif not _in_section and (Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right")):
			pass # Nothing to change until a section is open.
		elif Input.is_action_just_pressed("move_left"):
			_change_option(-1)
			Controls.click("move")
		elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("confirm"):
			_change_option(1)
			Controls.click("choose" if _buttons.visible else "move")
		elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
			Controls.click("back")
			_leave_detail()
		return
	if _sub == "party" and _moves.visible:
		if not (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause")):
			_moves.navigate()
			return
		Controls.click("back")
		if not _moves.back():
			Journal.rustle(_root, true)
			_book.show()
			_refresh_marker()
			_show_party(_roster.selected)
		return
	if _sub == "party":
		_run_party()
		return
	if _sub == "quit":
		if _menu.active and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause")):
			Controls.click("back")
			_keep_playing()
		return
	if _sub != "" and (Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("pause")):
		Controls.click("back")
		_leave_detail()
		return
	if _sub != "":
		return
	if Input.is_action_just_pressed("log"):
		Controls.click("choose")
		_on_chosen("Conversation log")
	elif Input.is_action_just_pressed("town_map") and "Map" in _menu.items:
		_on_chosen("Map")
	elif Input.is_action_just_pressed("case_file") and "Case File" in _menu.items:
		Controls.click("choose")
		_on_chosen("Case File")
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("pause"):
		Controls.click("back")
		close()

