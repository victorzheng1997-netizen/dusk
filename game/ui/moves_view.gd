extends Control
## Which four moves a friend brings to a fight, and which trait. Pick a move to
## leave out, then one to bring in. Under the four, the trait switches to the
## other one. The panel beside the lists says what they do.

const Style := preload("res://ui/menu_style.gd")
const RUST := Color("#EE9276")
const ROWS := 6
const ROW := 30

var friend: Creature
## The row on the left, and the one on the right or -1 until it's their turn.
var leaving := 0
var bringing := -1
var _keys: Label
var _note := ""
## Marked as new until the page is closed, so the marker can be seen.
var _looked := {}


func open(c: Creature, keys: Label) -> void:
	friend = c
	_keys = keys
	leaving = 0
	bringing = -1
	_note = ""
	_looked = {}
	show()
	_draw_page()


## Back one step. False once there's nowhere left to go but the party.
func back() -> bool:
	_note = ""
	if bringing >= 0:
		bringing = -1
		_draw_page()
		return true
	for id in _looked:
		friend.unseen.erase(id)
	hide()
	return false


func navigate() -> void:
	var way := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	var across := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if way:
		Controls.click("move")
		_note = ""
		if bringing >= 0:
			bringing = posmod(bringing + way, friend.spare().size())
		else:
			leaving = posmod(leaving + way, friend.moves.size() + int(_has_traits()))
	elif _on_trait() and (Input.is_action_just_pressed("confirm") or across != 0):
		Controls.click("choose")
		friend.choose_trait(_other_trait())
		_note = "%s will bring %s." % [friend.own_name(), GameData.trait_of(friend.trait_id).name]
	elif Input.is_action_just_pressed("confirm") or (across > 0 and bringing < 0):
		if bringing >= 0:
			_note = friend.swap_move(friend.moves[leaving], friend.spare()[bringing])
			bringing = bringing if _note != "" else -1
		elif friend.spare().is_empty():
			_note = "%s doesn't know any others yet." % friend.own_name()
		else:
			bringing = 0
		Controls.click("refuse" if _note != "" else "choose")
	elif across < 0 and bringing >= 0:
		Controls.click("back")
		bringing = -1
		_note = ""
	else:
		return
	_draw_page()


func _has_traits() -> bool:
	return friend.traits().size() > 1


## The row under the four moves.
func _on_trait() -> bool:
	return bringing < 0 and leaving == friend.moves.size()


func _other_trait() -> String:
	var all := friend.traits()
	return all[(all.find(friend.trait_id) + 1) % all.size()]


func _draw_page() -> void:
	for child in get_children():
		child.free()
	var spare := friend.spare()
	var panel := Style.panel(self, Rect2(16, 16, 412, 278))
	var face := TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.position = Vector2(14, 3)
	face.size = Vector2(34, 34)
	face.texture = PartyRoster.portrait_of(friend)
	panel.add_child(face)
	Style.label(panel, friend.own_name() + "'s moves", Rect2(58, 4, 230, 34), 21, Style.GOLD, "Baskerville")
	Style.label(panel, "Lv %d" % friend.level, Rect2(296, 6, 100, 30), 15, Style.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Style.rule(panel, Rect2(16, 40, 380, 1))
	Style.label(panel, "In fights", Rect2(16, 44, 180, 22), 13, Style.MUTED)
	Style.label(panel, "Also knows", Rect2(214, 44, 180, 22), 13, Style.MUTED)
	Style.rule(panel, Rect2(205, 48, 1, 198))
	for i in friend.moves.size():
		_row(panel, friend.moves[i], Vector2(12, 68 + i * ROW), i == leaving, bringing >= 0)
	var first := clampi(bringing - 3, 0, maxi(0, spare.size() - ROWS))
	for i in range(first, mini(first + ROWS, spare.size())):
		_row(panel, spare[i], Vector2(210, 68 + (i - first) * ROW), i == bringing, false)
	if _has_traits():
		var at := Vector2(12, 68 + 4 * ROW + 8)
		Style.label(panel, "Trait", Rect2(16, at.y - 4, 120, 18), 13, Style.MUTED)
		at.y += 15
		if _on_trait():
			var bar := Style.label(panel, "", Rect2(at, Vector2(188, ROW - 1)))
			Style.row(bar, true, false, Vector2(188, ROW - 1))
		Style.label(panel, GameData.trait_of(friend.trait_id).name, Rect2(at + Vector2(22, 0), Vector2(160, ROW - 2)), 15, Style.GOLD if _on_trait() else Style.PAPER)
	if spare.is_empty():
		Style.label(panel, "Nothing else yet.", Rect2(214, 70, 180, 26), 14, Style.MUTED)
	if spare.size() > ROWS:
		Style.label(panel, "%d/%d" % [maxi(bringing, 0) + 1, spare.size()], Rect2(330, 44, 64, 22), 13, Style.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var says := Style.label(panel, _note if _note != "" else "Four go into a fight. The rest are never forgotten.", Rect2(16, 250, 380, 24), 13, (Style.GOLD if _note.ends_with("will bring %s." % GameData.trait_of(friend.trait_id).get("name", "")) else RUST) if _note != "" else Style.MUTED)
	says.name = "Note"
	var side := Style.panel(self, Rect2(440, 16, 184, 278))
	if _on_trait():
		_about_trait(side, friend.trait_id, "Brings", 6, Style.GOLD)
		Style.rule(side, Rect2(12, 140, 160, 1))
		_about_trait(side, _other_trait(), "Or", 143, Style.PAPER)
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Switch trait        {cancel}   Back")
		return
	_about(side, friend.moves[leaving], "Leave out" if bringing >= 0 else "In fights", 6, Style.PAPER if bringing >= 0 else Style.GOLD)
	if bringing >= 0:
		Style.rule(side, Rect2(12, 140, 160, 1))
		_about(side, spare[bringing], "Bring in", 143, Style.GOLD)
		_looked[spare[bringing]] = true
	Controls.prompt(_keys, "{up_down}   Choose        {confirm}   %s        {cancel}   Back" % ("Bring in" if bringing >= 0 else "Leave out"))


## `held` keeps the one being left out marked while its replacement is chosen.
func _row(panel: Panel, id: String, at: Vector2, current: bool, held: bool) -> void:
	var m := GameData.move(id)
	var wide := 188
	if current and held:
		panel.add_child(PartyRoster.highlight(Rect2(at, Vector2(wide, ROW - 1))))
	elif current:
		var bar := Style.label(panel, "", Rect2(at, Vector2(wide, ROW - 1)))
		Style.row(bar, true, false, Vector2(wide, ROW - 1))
	_icon(panel, m.type, Rect2(at + Vector2(19, 6), Vector2(17, 17)))
	var name_label := Style.label(panel, m.name, Rect2(at + Vector2(41, 0), Vector2(90, ROW - 2)), 15, Style.GOLD if current and not held else Style.PAPER)
	if id in friend.unseen:
		Style.rule(panel, Rect2(at + Vector2(45 + name_label.get_minimum_size().x, 9), Vector2(5, 5)), Style.GOLD)
	Style.label(panel, effort(m), Rect2(at + Vector2(wide - 62, 0), Vector2(58, ROW - 2)), 13, Style.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _about(side: Panel, id: String, tag: String, y: float, ink: Color) -> void:
	var m := GameData.move(id)
	var price := effort(m)
	Style.label(side, tag, Rect2(13, y, 158, 22), 13, Style.MUTED)
	_icon(side, m.type, Rect2(13, y + 25, 19, 19))
	Style.label(side, m.name, Rect2(38, y + 21, 134, 27), 17, ink)
	Style.label(side, m.type + "   " + (price if price == "Free" else price + " effort"), Rect2(13, y + 46, 160, 20), 13, Style.MUTED)
	var says := Style.label(side, "", Rect2(13, y + 67, 160, 64), 13)
	says.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.text = UiArt.about(m)


func _about_trait(side: Panel, id: String, tag: String, y: float, ink: Color) -> void:
	var t := GameData.trait_of(id)
	Style.label(side, tag, Rect2(13, y, 158, 22), 13, Style.MUTED)
	Style.label(side, t.name, Rect2(13, y + 21, 158, 27), 17, ink)
	Style.label(side, "Trait   Always on", Rect2(13, y + 46, 160, 20), 13, Style.MUTED)
	var says := Style.label(side, "", Rect2(13, y + 67, 160, 64), 13)
	says.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.text = t.note


func _icon(parent: Node, type: String, area: Rect2) -> void:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.texture = UiArt.type_icon(type)
	icon.position = area.position
	icon.size = area.size
	parent.add_child(icon)


static func effort(m: Dictionary) -> String:
	if int(m.get("cost", 0)) > 0:
		return "Costs %d" % m.cost
	return "Builds %d" % m.gain if int(m.get("gain", 0)) > 0 else "Free"
