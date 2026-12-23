class_name CaseFileUI
extends CanvasLayer
## Rook's notebook. Only Evidence can change the case file.
## Opens only when the game is idle and holds Game.busy while open.

signal deduction_dialogue(label: String)
signal opened
## Answers a question in a conversation: the clue shown, or nothing.
signal presented(id: String)
signal put_away

enum Page { EVIDENCE, PEOPLE, PLACES, DEDUCTIONS }

const Style := preload("res://ui/menu_style.gd")
const Journal := preload("res://ui/journal.gd")
const Pages := preload("res://case/case_pages.gd")
const Profiles := preload("res://case/profiles.gd")
const ProfileView := preload("res://case/profile_view.gd")
const TABS := ["Evidence", "People", "Places", "Deductions"]
const EMPTY := ["No clues yet.", "No one noted yet.", "No places yet.", "No deductions yet."]
const ROWS := 6
const INK := Color("#312933")
const FADED := Color("#574550")
const MARK := Color("#273949")
const RULE := Color("#9a8968")
const CREAM := Color("#f3e5cc")
const GOLD := Color("#f8c786")
const NO_LINK := "That doesn't connect."
const LINKED := "I've already connected those two."
const WORTH := "Two of these records belong together."

var _open := false
var _opened_frame := -1
var _page: int = Page.EVIDENCE
var _entries: Array[Dictionary] = []
var _positions := {}
var _index := 0
var _marked: Array[String] = []
var _message := ""
var _misses := 0
var _message_left := 0.0
var _pending_label := ""
## Set while a conversation waits for a clue. Only Evidence opens then.
var _question := ""
var _only: Array = []
var _last_shown := ""

var _root: Control
var _field := preload("res://ui/town_map.gd").new()
var _paper: Panel
## The list and its details, hidden while a person's page is open.
var _leaf: Control
var view: ProfileView
## A dot on the People tab while a page there has something new.
var _news: ColorRect
var _tabs: Array[Label] = []
var _count: Label
var _list: VBoxContainer
var _portrait: TextureRect
var _slots: Array[Label] = []
var _title: Label
var _body: Label
var _source: Label
var _hint: Label
var _msg: Label
var _card: Panel
var _card_title: Label
var _card_text: Label


func _ready() -> void:
	layer = 20
	_build()
	_root.visible = false


func is_open() -> bool:
	return _open


func open() -> bool:
	# A scene that turns it off would never let it close again.
	if _open or Game.busy or process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	Game.busy = true
	_question = ""
	_turn_up()
	var file := Game.state.case_file
	if Game.state.has_flag("fund_request") and not Game.state.has_flag("light_vote"):
		_set_message(WORTH if not file.ready().is_empty() else "Check Places for your next lead.")
		_message_left = 0.0  # Stays until the player marks evidence or changes tabs.
	return true


## Opens over a conversation, which keeps Game.busy, to find a clue that
## answers `question`. `only` leaves out the rest of the evidence.
func present(question: String, only: Array = []) -> void:
	_question = question
	_only = only
	_turn_up()
	select(maxi(0, entry_ids().find(_last_shown)))
	_set_message(question)
	_message_left = 0.0


func _turn_up() -> void:
	_open = true
	_opened_frame = Engine.get_process_frames()
	_misses = 0
	_positions.clear()
	_pending_label = ""
	_marked.clear()
	_show_card(false)
	_root.visible = true
	_show_page(false)
	for i in _tabs.size():
		_tabs[i].visible = _question == "" or i == Page.EVIDENCE
	set_page(Page.EVIDENCE)
	opened.emit()


func close() -> void:
	if not _open:
		return
	_open = false
	_field.hide()
	_root.visible = false
	if _question == "":
		Game.busy = false


func clues() -> Array[String]:
	return Game.state.case_file.clues


func page() -> int:
	return _page


func entry_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry in _entries:
		ids.append(entry.id)
	return ids


func set_page(i: int) -> void:
	_page = posmod(i, TABS.size())
	_set_message("")
	match _page:
		Page.EVIDENCE:
			_entries.clear()
			for id in clues():
				if _question == "" or _only.is_empty() or id in _only:
					_entries.append(GameData.clue(id))
		Page.PEOPLE:
			_entries = Pages.people(Game.state)
		Page.PLACES:
			_entries = Pages.places(Game.state)
		Page.DEDUCTIONS:
			_entries.clear()
			for id in Game.state.case_file.deductions:
				for d in GameData.deductions():
					if d.id == id:
						_entries.append(d)
						break
	select(_positions.get(_page, 0))


## Opens somebody's full page, if they have one.
func read_page(id: String) -> void:
	if not Profiles.has(id):
		return
	view.open(id)
	_show_page(true)
	_count.text = ""
	_update_hint()


func close_page() -> void:
	_show_page(false)
	select(maxi(0, entry_ids().find(view.id)))


func _show_page(showing: bool) -> void:
	view.visible = showing
	_leaf.visible = not showing


## The next person up or down the list with a page of their own.
func _next_page(step: int) -> void:
	var readable := entry_ids().filter(Profiles.has)
	read_page(readable[posmod(readable.find(view.id) + step, readable.size())])


func select(i: int) -> void:
	_index = clampi(i, 0, maxi(0, _entries.size() - 1))
	_positions[_page] = _index
	_refresh()


## Marks or unmarks the selected clue. At most two are marked.
func mark() -> void:
	if _page != Page.EVIDENCE or _entries.is_empty():
		return
	_set_message("")
	var id: String = _entries[_index].id
	if _marked.has(id):
		_marked.erase(id)
	elif _marked.size() < 2:
		_marked.append(id)
	_refresh()


func marked() -> Array[String]:
	return _marked


func confirm_marked() -> String:
	if _page != Page.EVIDENCE or _marked.size() != 2:
		return ""
	var id := submit_pair(_marked[0], _marked[1])
	_marked.clear()
	_refresh()
	return id


## The deduction seam: try a pair, show the result, no penalty on a miss.
func submit_pair(a: String, b: String) -> String:
	if Game.state.case_file.connected(a, b):
		_set_message(LINKED)
		return ""
	var id := Game.make_deduction(a, b)
	if id == "":
		_misses += 1
		_set_message(_pair_prompt(a, b) if _misses >= 2 else NO_LINK)
		return ""
	_misses = 0
	for d in GameData.deductions():
		if d.id == id:
			_set_message(d.title)
			var label := "deduce_" + id
			_read_card(d, label if Game.story.has(label) else "")
			break
	return id


## After repeated misses, ask a question about the evidence the player chose.
## Never name the other half of a pair or reveal a clue they haven't found.
func _pair_prompt(a: String, b: String) -> String:
	var file := Game.state.case_file
	for d in file.ready():
		for pair in CaseFile.pairs(d):
			if (a in pair or b in pair) and pair.all(file.has_clue):
				return d.hint
	return NO_LINK


## Reviewing an earned card never replays its story or awards it again.
func _read_card(d: Dictionary, follow_up := "") -> void:
	_pending_label = follow_up
	_card_title.text = d.title
	_card_text.text = d.text
	_show_card(true)


func card_visible() -> bool:
	return _card.visible


func _show_card(showing: bool) -> void:
	_paper.visible = not showing
	_card.visible = showing


## The player has read the deduction card: hand over to its dialogue.
func dismiss_card() -> void:
	_show_card(false)
	if _pending_label != "":
		var label := _pending_label
		_pending_label = ""
		deduction_dialogue.emit(label)


func message() -> String:
	return _message


func _set_message(m: String) -> void:
	_message = m
	_msg.text = m
	_update_slots()
	_message_left = 2.5 if m != "" else 0.0


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_msg.text = ""
			_update_slots()
	if not _open or Engine.get_process_frames() == _opened_frame:
		return
	if _field.visible:
		if Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("case_file"):
			_field.hide()
			select(entry_ids().find(_field.selected))
		elif Input.is_action_just_pressed("pause"):
			close()
		else:
			_field.navigate()
		return
	if _card.visible:
		if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("cancel"):
			Controls.click("back")
			dismiss_card()
		return
	if _question != "":
		_answer()
		return
	if view.visible:
		_read()
		return
	if Input.is_action_just_pressed("cancel"):
		Controls.click("back")
		if _marked.is_empty():
			close()
		else:
			_marked.pop_back()
			_refresh()
	elif Input.is_action_just_pressed("case_file") or Input.is_action_just_pressed("pause"):
		Controls.click("back")
		close()
	elif Input.is_action_just_pressed("move_left"):
		Journal.rustle(_root, true)
		set_page(_page - 1)
	elif Input.is_action_just_pressed("move_right"):
		Journal.rustle(_root, true)
		set_page(_page + 1)
	elif _entries.is_empty():
		return
	elif Input.is_action_just_pressed("move_up"):
		Controls.click("move")
		select(posmod(_index - 1, _entries.size()))
	elif Input.is_action_just_pressed("move_down"):
		Controls.click("move")
		select(posmod(_index + 1, _entries.size()))
	elif Input.is_action_just_pressed("confirm"):
		if _page == Page.PLACES and _entries[_index].id in _field.PLACES:
			_field.open_field(_entries, _entries[_index].id, _hint)
		elif _page == Page.DEDUCTIONS:
			Controls.click("choose")
			_read_card(_entries[_index])
		elif _page == Page.PEOPLE and Profiles.has(_entries[_index].id):
			Journal.rustle(_root, true)
			read_page(_entries[_index].id)
		elif _page == Page.EVIDENCE:
			if _marked.size() == 2:
				# A pair that leads nowhere knocks, under the words that say so.
				Controls.click("choose" if confirm_marked() != "" else "refuse")
			else:
				Controls.click("choose")
				mark()


func _read() -> void:
	if Input.is_action_just_pressed("cancel"):
		Controls.click("back")
		close_page()
	elif Input.is_action_just_pressed("case_file") or Input.is_action_just_pressed("pause"):
		Controls.click("back")
		close()
	for way in [["move_left", -1], ["move_right", 1]]:
		if Input.is_action_just_pressed(way[0]) and view.turn(way[1]):
			Journal.rustle(_root, true)
			_update_hint()
	for way in [["move_up", -1], ["move_down", 1]]:
		if Input.is_action_just_pressed(way[0]):
			Journal.rustle(_root, true)
			_next_page(way[1])


func _answer() -> void:
	for close_key in ["cancel", "case_file", "pause"]:
		if Input.is_action_just_pressed(close_key):
			Controls.click("back")
			close()
			put_away.emit()
			return
	if _entries.is_empty():
		return
	for step in [["move_up", -1], ["move_down", 1]]:
		if Input.is_action_just_pressed(step[0]):
			Controls.click("move")
			select(posmod(_index + step[1], _entries.size()))
			return
	if Input.is_action_just_pressed("confirm"):
		Controls.click("choose")
		_last_shown = _entries[_index].id
		close()
		presented.emit(_last_shown)


func _refresh() -> void:
	Journal.select_tab(_tabs, _page, 10)
	var total := _entries.size()
	_count.text = "%d / %d" % [_index + 1, total] if total > 0 else ""
	for c in _list.get_children():
		c.free()
	# All six original clues fit together. On longer pages keep context on
	# both sides of the cursor, except at the beginning and end.
	_list.add_theme_constant_override("separation", 0 if total >= ROWS else 8)
	var first := clampi(_index - 2, 0, maxi(0, total - ROWS))
	for i in range(first, mini(first + ROWS, total)):
		_add_row(_entries[i], i == _index)
	_details({} if total == 0 else _entries[_index])
	_update_slots()
	_update_hint()


func _details(entry: Dictionary) -> void:
	var path: String = entry.get("portrait", "")
	_portrait.texture = load(path) if path != "" and ResourceLoader.exists(path) else null
	_portrait.visible = _portrait.texture != null
	var person := _portrait.visible
	_title.position = Vector2(410, 62) if person else Vector2(312, 50)
	_title.text = entry.get("title", EMPTY[_page])
	_title.size = Vector2(172 if person else 270, 32)
	_source.position = Vector2(410, 94) if person else Vector2(312, 212)
	_source.text = entry.get("relation", "")
	if _page == Page.EVIDENCE and not entry.is_empty():
		_source.text = "Source: " + entry.source
	elif _page == Page.PLACES and entry.get("id", "") == Game.state.map:
		_source.text = "You are here"
	_source.size = Vector2(172 if person else 270, 30)
	_body.position.y = 146 if person else 84
	_body.text = entry.get("text", "")
	if _page == Page.DEDUCTIONS and entry.is_empty():
		_body.text = "Mark two clues on Evidence, then connect the pair."
	var bottom := 242 if person or _source.text == "" else 210
	_body.add_theme_font_size_override("font_size", 15)
	if _body.get_minimum_size().y > bottom - _body.position.y:
		_body.add_theme_font_size_override("font_size", 12)
	_body.size = Vector2(270, bottom - _body.position.y)


func _update_slots() -> void:
	_msg.visible = _marked.is_empty() and _msg.text != ""
	for i in _slots.size():
		var slot := _slots[i]
		slot.visible = not _msg.visible
		var title := "Empty"
		if i < _marked.size():
			title = GameData.clue(_marked[i]).title
		slot.text = "[%d]  %s" % [i + 1, title]
		slot.add_theme_color_override("font_color", MARK if i < _marked.size() else FADED)


func _update_hint() -> void:
	_news.visible = _question == "" and Pages.people(Game.state).any(func(p): return Profiles.unread(p.id, Game.state))
	if _question != "":
		var act := "{up_down}  Select    {confirm}  Show this    " if not _entries.is_empty() else ""
		Controls.prompt(_hint, act + "{cancel}  Back")
		return
	if view.visible:
		var turn := "{left_right}  Turn page    " if view.spreads() > 1 else ""
		Controls.prompt(_hint, turn + "{up_down}  Person    {cancel}  Back")
		return
	var keys := ["{left_right}  Tabs"]
	if _entries.size() > 1:
		keys.append("{up_down}  Select")
	if _page == Page.EVIDENCE and not _entries.is_empty():
		if _marked.size() == 2:
			keys.append("{confirm}  Connect pair")
		elif _marked.is_empty():
			keys.append("{confirm}  Mark clue")
		else:
			keys.append("{confirm}  Unmark" if _marked.has(_entries[_index].id) else "{confirm}  Mark second")
	elif _page == Page.PLACES and not _entries.is_empty() and _entries[_index].id in _field.PLACES:
		keys.append("{confirm}  Field map")
	elif _page == Page.DEDUCTIONS and not _entries.is_empty():
		keys.append("{confirm}  Read card")
	elif _page == Page.PEOPLE and not _entries.is_empty() and Profiles.has(_entries[_index].id):
		keys.append("{confirm}  Open page")
	keys.append("{cancel}  Close" if _marked.is_empty() else "{cancel}  Undo    {case_file}  Close")
	Controls.prompt(_hint, "    ".join(keys))


func _add_row(entry: Dictionary, selected: bool) -> void:
	var row := Label.new()
	Style.print_type(row, 15)
	row.text = entry.title
	row.custom_minimum_size = Vector2(272, 32)
	row.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_theme_color_override("font_color", CREAM if selected else INK)
	# Keep both gutters fixed so marking a clue never shifts its title or cursor.
	var style := StyleBoxFlat.new()
	style.draw_center = selected
	style.bg_color = MARK
	style.content_margin_left = 22
	style.content_margin_right = 30
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	row.add_theme_stylebox_override("normal", style)
	UiArt.set_cursor(row, selected)
	if selected:
		var cursor: TextureRect = row.get_node("Cursor")
		cursor.position = Vector2(6, 10)
	_list.add_child(row)
	if _page == Page.PEOPLE and Profiles.unread(entry.id, Game.state):
		row.add_child(PartyRoster.new_tag(Vector2(238, 10)))
	var slot := _marked.find(entry.id) if _page == Page.EVIDENCE else -1
	if slot >= 0:
		var number := _label(row, Rect2(242, 0, 26, 32), GOLD if selected else MARK)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.text = "[%d]" % (slot + 1)


func _label(parent: Node, rect: Rect2, color: Color, font_size := 14, family := "Gill Sans") -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	if family != "":
		Style.print_type(l, font_size, family)
	else:
		l.add_theme_font_size_override("font_size", font_size)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	l.position = rect.position
	l.size = rect.size
	return l


func _rule(parent: Node, rect: Rect2) -> void:
	var line := ColorRect.new()
	line.position = rect.position
	line.size = rect.size
	line.color = RULE
	parent.add_child(line)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(Journal.NAVY, 0.37)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	_paper = Panel.new()
	_paper.position = Vector2(20, 8)
	_paper.size = Vector2(600, 344)
	_paper.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_root.add_child(_paper)
	var book := Journal.new(_paper)
	_tabs = book.tabs(TABS, 18, 10, 122)
	book.spread(0, 34, 600, 261, 300, 202)
	book.rect(-20, 310, 640, 42, Color(Journal.NAVY, 0.94))
	book.rect(-20, 310, 640, 1, Color(Journal.DUST, 0.35))
	_count = _label(_paper, Rect2(508, 4, 74, 30), CREAM)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_news = book.rect(int(_tabs[Page.PEOPLE].position.x) + 108, 9, 4, 4, Journal.BRASS)
	_leaf = Control.new()
	_paper.add_child(_leaf)
	view = ProfileView.new()
	view.visible = false
	_paper.add_child(view)
	_list = VBoxContainer.new()
	_list.position = Vector2(16, 50)
	_leaf.add_child(_list)
	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.position = Vector2(312, 54)
	_portrait.size = Vector2(88, 88)
	_leaf.add_child(_portrait)
	_title = _label(_leaf, Rect2(), MARK, 19, "Baskerville")
	_body = _label(_leaf, Rect2(312, 84, 270, 126), INK, 15, "Baskerville")
	_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_constant_override("line_spacing", 0)
	_source = _label(_leaf, Rect2(), FADED)
	_rule(_leaf, Rect2(18, 246, 564, 1))
	_slots.append(_label(_leaf, Rect2(20, 250, 270, 32), MARK))
	_slots.append(_label(_leaf, Rect2(312, 250, 270, 32), MARK))
	_msg = _label(_leaf, Rect2(18, 250, 564, 32), MARK, 16)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _label(_paper, Rect2(18, 313, 564, 36), CREAM, 20, "")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_field)
	_field.hide()
	_build_card()
	GrowText.new(_root)


func _build_card() -> void:
	_card = Panel.new()
	_card.position = Vector2(56, 52)
	_card.size = Vector2(528, 256)
	_card.add_theme_stylebox_override("panel", UiArt.frame("paper_frame"))
	_card.visible = false
	_root.add_child(_card)
	_rule(_card, Rect2(32, 32, 176, 1))
	_rule(_card, Rect2(320, 32, 176, 1))
	var kicker := _label(_card, Rect2(208, 18, 112, 26), FADED)
	kicker.text = "DEDUCTION"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title = _label(_card, Rect2(24, 44, 480, 48), MARK, 28, "Baskerville")
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_text = _label(_card, Rect2(32, 94, 464, 98), INK, 17, "Baskerville")
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.add_theme_constant_override("line_spacing", -2)
	var prompt := Panel.new()
	prompt.position = Vector2(172, 196)
	prompt.size = Vector2(184, 42)
	prompt.add_theme_stylebox_override("panel", UiArt.frame("menu_frame"))
	_card.add_child(prompt)
	var hint := _label(prompt, Rect2(12, 6, 160, 30), GOLD, 22, "")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Controls.prompt(hint, "{confirm}   Continue")
