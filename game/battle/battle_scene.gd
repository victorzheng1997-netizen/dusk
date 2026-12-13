class_name BattleScene
extends CanvasLayer
## Pixel HUD over the live harbour. The caller owns stage entry and exit.

signal _picked(action: Dictionary)
signal _text_done

const TUTORIAL_HINTS := [
	"Its shell shrugs off fire. Go for it with Lunge.",
	"Brine soaks embers. Keep your distance from that spray.",
]

## Befriending a wild creature: the engine's choice id and its menu text.
const FRIEND_CHOICES := [["offer", "Offer food"], ["wait", "Sit still"], ["wick", "Show Wick"]]
const FRIEND_LINES := {
	"offer": "Rook holds out some food.",
	"wait": "Rook sits very still.",
	"wick": "Rook brings Wick forward.",
}
const FRIEND_REPLIES := {
	"": "%s settles, then follows.",
	"wrong": "%s takes no interest.",
	"wary": "%s looks over, but it's still too wary.",
	"owned": "Rook already travels with a %s.",
}
## The tabs above the panel. A tab opens the page of the same name.
const TAB_NAMES := {"party": "Switch", "friend": "Befriend", "leave": "Leave", "moves": "Back"}

const CREAM := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const MUTED := Color("#DBB795")
const BAR_WIDTH := 192.0

## Keep autoplay off for interactive shots. Set battle_seed before start to
## repeat a fight, then select_move and choose_move when move_pending is true.
## The other turns are choose_switch, choose_friend and choose_leave. When
## switch_pending is true someone fainted and only choose_switch is taken.
var battle_seed := -1
var autoplay := false
var autoplay_move := -1  # fixed move index, or -1 for BattleAI
var text_time := 1.1

var engine: BattleEngine
var _battle := {}
# Each side as of the event on screen: {level, hp, maximum, status}. take_turn
# resolves the whole turn first, so the live creatures are already ahead.
var _shown := {}
var _page := "moves"  # or "party", "friend"
var _options: Array[Dictionary] = []  # {text, note, icon, ok} per cell
var _cursor := 0
var _last_move := 0
var _tabs: Array[String] = []
var _tab := -1  # -1 while the cursor is in the panel
var _choosing := false
var _shown_at := 0
var _waiting_text := false
var _text_left := 0.0
var _ai_rng := RandomNumberGenerator.new()

var _root: Control
var _stage: Node
var _enemy_plate: Dictionary
var _player_plate: Dictionary
var _moves_panel: Control
var _move_labels: Array[Label] = []
var _move_icons: Array[TextureRect] = []
var _move_types: Array[Label] = []
var _selection: ColorRect
var _tab_bar: Control
var _tab_labels: Array[Label] = []
var _text: Label


func _ready() -> void:
	layer = 30
	_build()
	_root.visible = false


func visible_now() -> bool:
	return _root.visible


func start(battle_id: String, stage: Node = null) -> String:
	_battle = GameData.battle(battle_id)
	var player := _lead()
	var enemy: Dictionary = _battle.get("enemy", {})
	var foe := Creature.create(enemy.get("species", ""), int(enemy.get("level", 1)))
	if player == null or foe == null:
		return "lost"
	_stage = stage
	var rng_seed := battle_seed if battle_seed >= 0 else (7 if autoplay else randi())
	var party: Array = Game.state.party
	for c in party:
		# A win leaves the last fight's stages on the creature.
		for key in Creature.STAT_KEYS:
			c.stages[key] = 0
	engine = BattleEngine.new(player, foe, rng_seed, party)
	engine.wild = _battle.get("wild", false)
	engine.friend_action = _battle.get("friend_action", "")
	engine.resting = Game.state.resting.map(func(c): return c.species_id)
	_ai_rng.seed = 11
	_last_move = 0
	_root.visible = true
	_refresh_plates()
	var opponent: String = GameData.speaker(_battle.get("opponent", "")).get("name", "")
	await _say(("%s sends out %s." % [opponent, foe.display_name()]) if opponent != "" else "%s blocks the way." % foe.display_name())
	if party.size() > 1 and not Game.state.has_flag("switch_hint_seen"):
		await _say("Switching takes a turn. After a faint, send a partner for free.")
		Game.state.set_flag("switch_hint_seen")
	if engine.wild and not Game.state.has_flag("wild_lesson"):
		await _say("At half HP or less, try Befriend. Press Up from the top row of moves.")
		Game.state.set_flag("wild_lesson")
	while engine.result == "":
		if _battle.get("tutorial", false) and not engine.must_switch and engine.turn < TUTORIAL_HINTS.size():
			await _say(TUTORIAL_HINTS[engine.turn])
		var action: Dictionary = await _pick_action()
		await _play_turn(engine.take_turn(action))
	_root.visible = false
	_stage = null
	return engine.result


func _lead() -> Creature:
	var game := get_node_or_null("/root/Game")
	if game != null:
		for c in game.state.party:
			if not c.fainted() and not c.moves.is_empty():
				return c
	return null


## The normal turn menu is waiting, on its moves page.
func move_pending() -> bool:
	return _choosing and _page == "moves"


## The active creature fainted and the player must send another.
func switch_pending() -> bool:
	return _choosing and engine.must_switch


## Shows "moves", "party" or "friend" while a choice is waiting.
func open_page(page: String) -> bool:
	if not _choosing:
		return false
	if engine.must_switch:
		return page == "party"
	if page != "moves" and (page == "leave" or not _turn_tabs().has(page)):
		return false
	_show_page(page)
	return true


## Moves the cursor on the open page without choosing.
func select_option(index: int) -> bool:
	if not _choosing or index < 0 or index >= _options.size():
		return false
	if index != _cursor or _tab >= 0:
		_cursor = index
		_tab = -1
		_highlight()
	if _page == "moves":
		_last_move = index
	return true


func select_move(index: int) -> bool:
	return move_pending() and select_option(index)


func choose_move(index: int) -> bool:
	return select_move(index) and _choose({"kind": "move", "index": index})


func choose_switch(party_index: int) -> bool:
	return _choosing and engine.can_switch(party_index) and _choose({"kind": "switch", "index": party_index})


func choose_friend(index: int) -> bool:
	if not _choosing or engine.must_switch or not engine.wild or index < 0 or index >= FRIEND_CHOICES.size():
		return false
	return _choose({"kind": "friend", "choice": FRIEND_CHOICES[index][0]})


func choose_leave() -> bool:
	return _choosing and engine.wild and not engine.must_switch and _choose({"kind": "leave"})


func _choose(action: Dictionary) -> bool:
	_choosing = false
	_moves_panel.visible = false
	_tab_bar.visible = false
	_picked.emit(action)
	return true


func _pick_action() -> Dictionary:
	if autoplay:
		if engine.must_switch:
			return {"kind": "switch", "index": engine.first_reserve()}
		var index := mini(autoplay_move, engine.player.moves.size() - 1)
		if autoplay_move < 0:
			index = BattleAI.choose(engine.player, engine.enemy, _ai_rng)
		return {"kind": "move", "index": index}
	_show_page("party" if engine.must_switch else "moves")
	return await _picked


func _play_turn(events: Array) -> void:
	for i in events.size():
		var next: Dictionary = events[i + 1] if i + 1 < events.size() else {}
		# Only overlap recovery with a confirmed direct hit. A miss, a
		# status move or end-of-turn burn must finish independently.
		var hit: bool = events[i].t == "move" and next.get("t", "") == "damage" and not next.has("source")
		var missed: bool = events[i].t == "move" and next.get("t", "") == "miss"
		await _play(events[i], hit, missed)


## act() calls the other side "foe". The optional stage hooks, prepare_move()
## and set_condition(), keep the engine's "enemy" and are not awaited.
func _act(side: String, kind: String, move := "", hit := false) -> void:
	if _stage != null:
		await _stage.act("player" if side == "player" else "foe", kind, move, hit)


func _send_condition(side: String) -> void:
	var seen: Dictionary = _shown[side]
	var plate := _player_plate if side == "player" else _enemy_plate
	plate.status.text = seen.status
	plate.badge.visible = seen.hp > 0 and seen.status != ""
	if _stage != null and _stage.has_method("set_condition"):
		_stage.set_condition(side, seen.hp, seen.maximum, seen.status)


func _play(e: Dictionary, hit := false, missed := false) -> void:
	var who := _name_of(e.get("side", "player"))
	match e.t:
		"move":
			await _say("%s uses %s." % [who, GameData.move(e.move).get("name", e.move)])
			if _stage != null and _stage.has_method("prepare_move"):
				_stage.prepare_move(e.side, e.move, missed)
			await _act(e.side, "attack", e.move, hit)
		"miss":
			await _say("It misses.")
		"damage":
			var mult: float = e.get("mult", 1.0)
			if _stage != null and _stage.has_method("prepare_hit"):
				var seen: Dictionary = _shown[e.side]
				_stage.prepare_hit(float(seen.hp - int(e.hp)) / maxi(seen.maximum, 1), mult)
			await _act(e.side, "hurt", e.get("source", ""))
			_shown[e.side].hp = int(e.hp)
			_send_condition(e.side)
			await _set_plate(e.side, true)
			if e.get("source", "") == "burn":
				await _say("%s smarts from its burn." % who)
			elif mult >= 2.0:
				await _say("A heavy hit.")
			elif mult <= 0.5:
				await _say("It barely leaves a mark.")
		"status":
			_shown[e.side].status = e.status
			_send_condition(e.side)
			var lines := {"Soaked": "%s is soaked through.", "Burned": "%s is burned.",
				"Shaken": "%s is shaken.", "Asleep": "%s drifts off to sleep.", "": "%s shakes it off."}
			await _say(lines.get(e.status, "%s is affected.") % who)
		"skip":
			await _say(("%s is fast asleep." if e.reason == "asleep" else "%s freezes up.") % who)
		"stat":
			await _say("%s braces itself." % who if e.stages > 0 else "%s falters." % who)
		"noeffect":
			await _say("Nothing happens.")
		"faint":
			await _act(e.side, "faint")
			await _say("%s can't go on." % who)
		"switch":
			var newcomer: String = GameData.species(e.species).get("name", e.species)
			if e.fainted:
				await _say("%s steps in." % newcomer)
			else:
				await _say("%s falls back. %s steps in." % [GameData.species(e.from).get("name", e.from), newcomer])
			if _stage != null and _stage.has_method("switch_player"):
				await _stage.switch_player(e.species)
			_last_move = 0
			_shown.player = {"level": e.level, "hp": e.hp, "maximum": e.maximum, "status": e.status}
			_set_plate("player")
			_show_xp()
			_send_condition("player")
		"friend":
			await _say(FRIEND_LINES.get(e.choice, ""))
			var reply: String = FRIEND_REPLIES[e.reason]
			await _say(reply % engine.enemy.display_name() if reply.contains("%s") else reply)
		"leave":
			await _say("Rook backs away and leaves it be.")
		"xp":
			await _show_xp(true)
			await _say("%s gains %d experience." % [engine.player.display_name(), e.amount])
		"level":
			# One turn can grant several levels. Each adds its own HP.
			var seen: Dictionary = _shown.player
			var maximum := Creature.create(engine.player.species_id, int(e.level)).max_hp()
			seen.level = int(e.level)
			seen.hp += maximum - int(seen.maximum)
			seen.maximum = maximum
			_send_condition("player")
			_set_plate("player")
			_player_plate.xp.size.x = 0
			await _show_xp(true)
			await _say("%s reaches level %d." % [engine.player.display_name(), e.level])


func _name_of(side: String) -> String:
	if side == "player":
		return engine.player.display_name()
	var owner: String = GameData.speaker(_battle.get("opponent", "")).get("name", "")
	return ("%s's %s" % [owner, engine.enemy.display_name()]) if owner != "" else engine.enemy.display_name()


func _say(t: String) -> void:
	_text.text = t
	_text.visible = true
	if autoplay and text_time <= 0.0:
		return
	_waiting_text = true
	_text_left = text_time
	_shown_at = Engine.get_process_frames()
	await _text_done


func _show_moves() -> void:
	_show_page("moves")


func _show_page(page: String) -> void:
	_page = page
	_choosing = true
	_shown_at = Engine.get_process_frames()
	_text.visible = false
	_tab = -1
	_cursor = 0
	_options.clear()
	match page:
		"moves":
			for id in engine.player.moves:
				var m := GameData.move(id)
				_options.append({"text": m.get("name", ""), "note": m.get("type", ""),
					"icon": m.get("type", ""), "ok": true})
			_cursor = clampi(_last_move, 0, _options.size() - 1)
		"party":
			# Cells match party slots, so the active and fainted stay listed.
			for i in mini(engine.party.size(), _move_labels.size()):
				var c: Creature = engine.party[i]
				_options.append({"text": c.display_name(), "note": "%d/%d" % [c.hp, c.max_hp()],
					"icon": c.types().front(), "ok": engine.can_switch(i)})
			_cursor = maxi(engine.first_reserve(), 0)
		"friend":
			for choice in FRIEND_CHOICES:
				_options.append({"text": choice[1], "note": "", "icon": "", "ok": true})
	for i in _move_labels.size():
		var cell := _move_labels[i].get_parent() as Control
		cell.visible = i < _options.size()
		if cell.visible:
			_move_labels[i].text = _options[i].text
			_move_types[i].text = _options[i].note
			_move_icons[i].texture = UiArt.type_icon(_options[i].icon)
	_moves_panel.visible = true
	_show_tabs()
	_highlight()


## What this turn offers besides a move. Wick alone against the lad has
## nothing, so the first fight shows no tabs at all.
func _turn_tabs() -> Array[String]:
	var out: Array[String] = []
	if engine.first_reserve() >= 0:
		out.append("party")
	if engine.wild:
		out.append("friend")
		out.append("leave")
	return out


func _show_tabs() -> void:
	for label in _tab_labels:
		label.get_parent().free()
	_tab_labels.clear()
	_tabs.clear()
	if _page == "moves":
		_tabs = _turn_tabs()
	elif not engine.must_switch:
		_tabs.append("moves")
	var x := 16.0
	for id in _tabs:
		var title: String = TAB_NAMES[id]
		var frame := Panel.new()
		frame.add_theme_stylebox_override("panel", UiArt.frame("nameplate"))
		_tab_bar.add_child(frame)
		var label := _label(frame, Rect2(10, 4, 0, 24), 20, CREAM)
		var width := ceilf(label.get_theme_font("font").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) + 16.0
		label.text = title
		label.size = Vector2(width, 24)
		frame.position = Vector2(x, 224)
		frame.size = Vector2(width + 20.0, 32)
		x += frame.size.x + 4.0
		_tab_labels.append(label)
	_tab_bar.visible = true


func _highlight() -> void:
	_selection.visible = _tab < 0
	for i in _move_labels.size():
		var selected := _tab < 0 and i == _cursor
		var usable: bool = i < _options.size() and _options[i].ok
		var label := _move_labels[i]
		label.add_theme_color_override("font_color", MUTED if not usable else (GOLD if selected else CREAM))
		UiArt.set_cursor(label, selected)
		if selected:
			_selection.position = (label.get_parent() as Control).position
	for i in _tab_labels.size():
		_tab_labels[i].add_theme_color_override("font_color", GOLD if i == _tab else CREAM)
		UiArt.set_cursor(_tab_labels[i], i == _tab)


func _focus_tab(index: int) -> void:
	_tab = index
	_highlight()


func _confirm() -> void:
	if _tab >= 0:
		if _tabs[_tab] == "leave":
			choose_leave()
		else:
			_show_page(_tabs[_tab])
		return
	match _page:
		"moves":
			choose_move(_cursor)
		"party":
			choose_switch(_cursor)
		"friend":
			choose_friend(_cursor)


func _cancel() -> void:
	if _tab >= 0:
		_focus_tab(-1)
	elif _page != "moves" and not engine.must_switch:
		_show_page("moves")


func _process(delta: float) -> void:
	if _waiting_text:
		_text_left -= delta
		var skip := Engine.get_process_frames() != _shown_at and Input.is_action_just_pressed("confirm")
		if _text_left <= 0.0 or skip:
			_waiting_text = false
			_text_done.emit()
		return
	if not _choosing or Engine.get_process_frames() == _shown_at:
		return
	if Input.is_action_just_pressed("confirm"):
		_confirm()
	elif Input.is_action_just_pressed("cancel"):
		_cancel()
	elif _tab >= 0:
		if Input.is_action_just_pressed("move_right"):
			_focus_tab(mini(_tab + 1, _tabs.size() - 1))
		elif Input.is_action_just_pressed("move_left"):
			_focus_tab(maxi(_tab - 1, 0))
		elif Input.is_action_just_pressed("move_down"):
			_focus_tab(-1)
	else:
		var n := _options.size()
		var c := _cursor
		if Input.is_action_just_pressed("move_right") and c % 2 == 0 and c + 1 < n:
			c += 1
		elif Input.is_action_just_pressed("move_left") and c % 2 == 1:
			c -= 1
		elif Input.is_action_just_pressed("move_down") and c + 2 < n:
			c += 2
		elif Input.is_action_just_pressed("move_up"):
			if c >= 2:
				c -= 2
			elif not _tabs.is_empty():
				_focus_tab(0)
				return
		select_option(c)


## Take both sides as they stand. Only safe while no events are waiting.
func _refresh_plates() -> void:
	for side in ["enemy", "player"]:
		var c := engine.player if side == "player" else engine.enemy
		_shown[side] = {"level": c.level, "hp": c.hp, "maximum": c.max_hp(), "status": c.status}
		_set_plate(side)
		_send_condition(side)
	_show_xp()


func _show_xp(animate := false) -> void:
	var level: int = _shown.player.level
	var start := level * level * level
	var end := (level + 1) * (level + 1) * (level + 1)
	var progress := 1.0 if level >= 100 else clampf(float(engine.player.xp - start) / (end - start), 0.0, 1.0)
	var fill: ColorRect = _player_plate.xp
	var width := roundf((BAR_WIDTH - 34) * progress)
	if animate and text_time > 0.0 and width != fill.size.x:
		var tween := create_tween()
		tween.tween_property(fill, "size:x", width, 0.32)
		await tween.finished
	else:
		fill.size.x = width


func _set_plate(side: String, animate := false) -> void:
	var plate := _player_plate if side == "player" else _enemy_plate
	var c := engine.player if side == "player" else engine.enemy
	var hp: int = _shown[side].hp
	var maximum: int = _shown[side].maximum
	plate.name.text = c.display_name()
	plate.name.add_theme_font_size_override("font_size", 20 if plate.has("hp") and c.display_name().length() > 8 else 24)
	plate.level.text = "Lv %d" % _shown[side].level
	if plate.has("hp"):
		plate.hp.text = "%d/%d" % [hp, maximum]
	var bar: ColorRect = plate.bar
	bar.color = Color("#BF815A") if hp * 10 <= maximum * 3 else GOLD
	var width := BAR_WIDTH * hp / maximum
	if animate and text_time > 0.0:
		var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(bar, "size:x", width, 0.25)
		await tween.finished
	else:
		bar.size.x = width


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	# Mirror the stage positions and leave the middle clear for the attack.
	_player_plate = _plate(Vector2(16, 16), true)
	_enemy_plate = _plate(Vector2(400, 16), false)
	var panel := Panel.new()
	panel.position = Vector2(16, 256)
	panel.size = Vector2(608, 88)
	panel.add_theme_stylebox_override("panel", UiArt.frame("battle_panel"))
	_root.add_child(panel)
	_text = _label(panel, Rect2(24, 12, 560, 64), 24, CREAM)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_moves_panel = Control.new()
	_moves_panel.visible = false
	panel.add_child(_moves_panel)
	_selection = ColorRect.new()
	_selection.size = Vector2(284, 30)
	_selection.color = Color("#273949")
	_moves_panel.add_child(_selection)
	for i in Creature.MAX_MOVES:
		var cell := Control.new()
		cell.position = Vector2(16 + (i % 2) * 292, 12 + (i / 2) * 34)
		_moves_panel.add_child(cell)
		var icon := TextureRect.new()
		icon.size = Vector2(20, 20)
		icon.position = Vector2(8, 6)
		cell.add_child(icon)
		_move_icons.append(icon)
		_move_labels.append(_label(cell, Rect2(36, 2, 172, 26), 24, CREAM))
		var type_label := _label(cell, Rect2(208, 2, 64, 26), 20, MUTED)
		type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_move_types.append(type_label)
	_tab_bar = Control.new()
	_tab_bar.visible = false
	_root.add_child(_tab_bar)


func _label(parent: Control, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _plate(pos: Vector2, show_hp: bool) -> Dictionary:
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", UiArt.frame("nameplate"))
	frame.position = pos
	frame.size = Vector2(224, 74 if show_hp else 52)
	_root.add_child(frame)
	var creature_name := _label(frame, Rect2(16, 6, 88, 26), 24, CREAM)
	var level := _label(frame, Rect2(104, 8, 44, 24), 20, MUTED)
	var badge := Panel.new()
	badge.add_theme_stylebox_override("panel", UiArt.frame("nameplate"))
	badge.position = Vector2(0 if show_hp else 148, frame.size.y)
	badge.size = Vector2(76, 32)
	badge.hide()
	frame.add_child(badge)
	var status := _label(badge, Rect2(4, 4, 68, 24), 20, GOLD)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plate := {"name": creature_name, "level": level, "badge": badge, "status": status}
	if show_hp:
		var hp := _label(frame, Rect2(148, 8, 60, 24), 20, CREAM)
		hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		plate.hp = hp
		_label(frame, Rect2(16, 42, 32, 22), 20, CREAM).text = "XP"
		var xp_track := ColorRect.new()
		xp_track.position = Vector2(50, 50)
		xp_track.size = Vector2(BAR_WIDTH - 34, 8)
		xp_track.color = Color("#314655")
		frame.add_child(xp_track)
		var fill := ColorRect.new()
		fill.color = CREAM
		fill.size = Vector2(0, 8)
		xp_track.add_child(fill)
		plate.xp = fill
	else:
		level.position.x = 164
		level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var track := ColorRect.new()
	track.color = Color("#464863")
	track.position = Vector2(16, 34)
	track.size = Vector2(BAR_WIDTH, 6)
	frame.add_child(track)
	var bar := ColorRect.new()
	bar.size = track.size
	track.add_child(bar)
	plate.bar = bar
	return plate
