extends Control
## Which four moves a friend brings to a fight, and which trait. Pick a move to
## leave out, then one to bring in. Under the four, the trait switches to the
## other one. The panel beside the lists says what they do.

const Style := preload("res://ui/menu_style.gd")
const Journal := preload("res://ui/journal.gd")
## How many could-bring-ins show at once, the height of a row, and the four.
const ROWS := 3
const ROW := 27
const MAX_ROWS := Creature.MAX_MOVES
## How many it also knows fit under the one explained.
const SHOWN := 4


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


## The left page holds the four and the trait. The right page explains the
## one under the cursor, or lists what could come in for it.
func _draw_page() -> void:
	for child in get_children():
		child.free()
	var spare := friend.spare()
	var panel := Control.new()
	panel.size = Vector2(640, 360)
	add_child(panel)
	var book := Journal.new(panel)
	book.party_book(1)
	book.heading(friend.own_name().to_upper() + "'S MOVES", "Level %d" % friend.level, 80, 218)
	Style.print_type(book.text("In fights", 80, 91, 120, 14, Journal.WINE), 12)
	for i in friend.moves.size():
		_row(book, friend.moves[i], Vector2(74, 108 + i * ROW), 230, i == leaving, bringing >= 0)
	if _has_traits():
		var y := 108 + MAX_ROWS * ROW + 2
		Style.print_type(book.text("Trait", 80, y, 120, 14, Journal.WINE), 12)
		if _on_trait():
			panel.add_child(PartyRoster.highlight(Rect2(74, y + 18, 230, ROW - 1)))
		Style.print_type(book.text(GameData.trait_of(friend.trait_id).name, 86, y + 19, 150, ROW - 6, Journal.INK), 16, "Baskerville")
		if _on_trait():
			var swap := book.text("Switch", 234, y + 19, 66, ROW - 6, Journal.WINE)
			Style.print_type(swap, 12)
			swap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var refused := _note != "" and not _note.ends_with("will bring %s." % GameData.trait_of(friend.trait_id).get("name", ""))
	var says := book.words(_note if _note != "" else "Four go into a fight. The rest are never forgotten.", 80, 266, 222, 20, 12, Journal.ROSE if refused else Journal.INK, "hand")
	says.name = "Note"
	var x := Journal.SPINE + 20
	if _on_trait():
		book.heading("TRAIT", "Always on", x, 216)
		_about_trait(book, friend.trait_id, "Brings", 94, Journal.INK)
		book.rect(x, 186, 216, 1, Color("#9E8078"))
		_about_trait(book, _other_trait(), "Or", 192, Color(Journal.INK, 0.75))
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Switch trait        {cancel}   Back")
		return
	if bringing < 0:
		book.heading("IN FIGHTS", "%d of %d" % [leaving + 1, friend.moves.size()], x, 216)
		_about(book, friend.moves[leaving], 94, 114, false)
		book.rect(x, 212, 216, 1, Color("#9E8078"))
		Style.print_type(book.text("Also knows", x, 216, 120, 14, Journal.WINE), 12)
		if spare.is_empty():
			book.words("Nothing else yet.", x, 236, 216, 18, 13, Journal.INK, "hand")
		for i in mini(spare.size(), SHOWN):
			var m := GameData.move(spare[i])
			var at := Vector2(x + (i % 2) * 110, 236 + (i / 2) * 18)
			_icon(panel, m.type, Rect2(at + Vector2(0, 3), Vector2(12, 12)))
			var n := book.text(m.name, int(at.x) + 16, int(at.y), 92, 13, Journal.INK)
			Style.print_type(n, 12)
		if spare.size() > SHOWN:
			var more := book.text("and %d more" % (spare.size() - SHOWN), x, 216, 216, 10, Journal.WINE)
			Style.print_type(more, 11)
			more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Leave out        {cancel}   Back")
		return
	book.heading("BRING IN", "for " + GameData.move(friend.moves[leaving]).name, x, 216)
	var first := clampi(bringing - 1, 0, maxi(0, spare.size() - ROWS))
	for i in range(first, mini(first + ROWS, spare.size())):
		_row(book, spare[i], Vector2(x - 4, 94 + (i - first) * ROW), 224, i == bringing, false)
	if spare.size() > ROWS:
		var count := book.text("%d of %d" % [bringing + 1, spare.size()], x, 172, 216, 10, Journal.WINE)
		Style.print_type(count, 11)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	book.rect(x, 186, 216, 1, Color("#9E8078"))
	_about(book, spare[bringing], 190, 96, true)
	_looked[spare[bringing]] = true
	Controls.prompt(_keys, "{up_down}   Choose        {confirm}   Bring in        {cancel}   Back")


## `held` keeps the one being left out marked while its replacement is chosen.
func _row(book: Journal, id: String, at: Vector2, wide: int, current: bool, held: bool) -> void:
	var m := GameData.move(id)
	if current:
		var bar := PartyRoster.highlight(Rect2(at, Vector2(wide, ROW - 1)))
		if held:
			bar.color = Color(Journal.ROSE, 0.22)
		book.page.add_child(bar)
	_icon(book.page, m.type, Rect2(at + Vector2(9, 5), Vector2(16, 16)))
	var name_label := book.text(m.name, int(at.x) + 31, int(at.y), wide - 104, ROW - 6, Journal.INK)
	Style.print_type(name_label, 16, "Baskerville")
	if id in friend.unseen:
		book.page.add_child(PartyRoster.new_tag(at + Vector2(37 + name_label.get_minimum_size().x, 7)))
	var price := book.text("Leaving" if current and held else effort(m), int(at.x) + wide - 72, int(at.y), 68, ROW - 6, Journal.ROSE if current and held else Journal.WINE)
	Style.print_type(price, 12)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _about(book: Journal, id: String, y: int, room: int, short: bool) -> void:
	var m := GameData.move(id)
	var x := Journal.SPINE + 20
	var price := effort(m)
	_icon(book.page, m.type, Rect2(x + 1, y + 5, 20, 20))
	var title := book.text(m.name, x + 26, y, 190, 26, Journal.INK)
	Style.print_type(title, 18 if short else 22, "Baskerville")
	var facts := book.text("%s    %s" % [m.type, price if price == "Free" else price + " effort"], x + 1, y + 30, 215, 12, Journal.WINE)
	Style.print_type(facts, 12)
	book.words(UiArt.about(m), x, y + 52, 216, room - 52, 14, Journal.INK)


func _about_trait(book: Journal, id: String, tag: String, y: int, ink: Color) -> void:
	var t := GameData.trait_of(id)
	var x := Journal.SPINE + 20
	Style.print_type(book.text(tag, x, y, 100, 12, Journal.WINE), 12)
	Style.print_type(book.text(t.name, x, y + 16, 216, 24, ink), 22, "Baskerville")
	book.words(t.note, x, y + 46, 216, 44, 14, ink)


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
