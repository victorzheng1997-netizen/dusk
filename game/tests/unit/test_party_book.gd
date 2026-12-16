extends RefCounted
## The Party and Moves pages share one open book. Every word stays on its own
## page, clear of the spine, with the longest names and numbers in play.

const Journal := preload("res://ui/journal.gd")
## The two sheets of paper, from journal.gd's spread(54, 49, 532, 254, SPINE).
const LEFT := Rect2(63, 57, Journal.SPINE - 63, 234)
const RIGHT := Rect2(Journal.SPINE, 57, 576 - 10 - Journal.SPINE, 234)

var tree := Engine.get_main_loop() as SceneTree


func _press(action: String) -> void:
	await tree.process_frame
	Input.action_press(action)
	await tree.process_frame
	Input.action_release(action)
	await tree.process_frame


func _open() -> PauseMenu:
	Game.new_game()
	Game.busy = false
	Game.state.map = "inn"
	for id in ["gull", "tinclaw", "haarmoth"]:
		Game.state.party.append(Creature.create(id, 100))
	Game.state.party[2].hp = 0
	Game.state.party[1].unseen.append("squall")
	for id in ["drownbell", "kilnback", "fenlure", "cairnram", "thistlehop", "briarhound"]:
		Game.state.resting.append(Creature.create(id, 100))
	var p: PauseMenu = load("res://ui/pause_menu.tscn").instantiate()
	tree.root.add_child(p)
	p.open()
	p._on_chosen("Party")
	await tree.process_frame
	return p


func _done(p: Node) -> void:
	p.free()
	Controls.use(Controls.KEYS)
	Game.new_game()
	Game.busy = false


## Every visible word under `root` sits inside one page and fits its box.
func _on_pages(root: Node, where: String) -> void:
	for l: Label in root.find_children("*", "Label", true, false):
		if not l.is_visible_in_tree() or l.text == "" or l.get_global_rect().position.y < 50:
			continue  # the tabs stand above the pages
		var box := l.get_global_rect()
		var ink := Rect2(box.position, Vector2(minf(box.size.x, l.get_minimum_size().x), box.size.y))
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			ink.size = Vector2(box.size.x, l.get_line_count() * l.get_line_height())
			if l.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
				ink.position.y = box.end.y - ink.size.y
		elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			ink.position.x = box.end.x - ink.size.x
		T.ok(LEFT.encloses(ink) or RIGHT.encloses(ink), "%s: '%s' at %s" % [where, l.text, ink])
		T.ok(l.get_minimum_size().x <= box.size.x + 0.5 or l.autowrap_mode != TextServer.AUTOWRAP_OFF, "%s: '%s' fits" % [where, l.text])


func test_the_party_and_its_card_stay_on_their_pages():
	var p := await _open()
	for i in Game.state.party.size():
		p._show_party(i)
		await tree.process_frame
		_on_pages(p._book, "party %d" % i)
	T.ok(p._roster.get_child(1).has_node("New"), "a new move is marked in words")
	T.ok(p._card.find_child("Resting", true, false).text.begins_with("At Ada's: Drownbell"))
	p._show_party(1)
	await _press("case_file")
	T.ok(p._resting.get_parent().visible, "trading with Gull")
	for i in Game.state.resting.size():
		p._resting.refresh(Game.state.resting, i)
		await tree.process_frame
		_on_pages(p._book, "trading %d" % i)
	_done(p)


func test_the_moves_pages_stay_on_their_pages():
	var p := await _open()
	var wick: Creature = Game.state.party[0]
	for id in GameData._table("moves"):
		if GameData.move(id).has("note") and not id in wick.known and wick.known.size() < 15:
			wick.known.append(id)
	await _press("confirm")
	T.ok(p._moves.visible and not p._book.visible, "the moves spread replaces the party's")
	for device in [Controls.PLAYSTATION, Controls.KEYS]:
		Controls.use(device)
		for row in wick.moves.size() + 1:
			p._moves.leaving = row
			p._moves.bringing = -1
			p._moves._draw_page()
			await tree.process_frame
			_on_pages(p._moves, "row %d" % row)
		p._moves.leaving = 0
		for right in wick.spare().size():
			p._moves.bringing = right
			p._moves._draw_page()
			await tree.process_frame
			_on_pages(p._moves, "bring in %d" % right)
	await _press("cancel")
	await _press("cancel")
	T.ok(p._book.visible and not p._moves.visible, "back to the party's spread")
	_done(p)
