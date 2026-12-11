class_name BattleScene
extends CanvasLayer
## Story battle overlay. start(battle_id) is awaitable and returns "won" or
## "lost". The overworld underneath is left untouched.

signal _picked(index: int)
signal _text_done

const TYPE_COLORS := {
	"Tide": Color("#3f6f8f"), "Ember": Color("#d0713a"), "Stone": Color("#8a7c68"),
	"Gale": Color("#8fb0b8"), "Wild": Color("#6f8a4a"), "Gloom": Color("#5b4a7a"),
}
const TUTORIAL_HINTS := [
	"Its shell shrugs off fire. Go for it with Lunge.",
	"Brine soaks embers. Keep your distance from that spray.",
]

## Test and capture seams.
var autoplay := false
var autoplay_move := -1  # fixed move index, or -1 for BattleAI
var text_time := 1.1

var engine: BattleEngine
var _battle := {}
var _cursor := 0
var _choosing := false
var _shown_at := 0
var _waiting_text := false
var _text_left := 0.0
var _ai_rng := RandomNumberGenerator.new()

var _root: Control
var _enemy_sprite: TextureRect
var _player_sprite: TextureRect
var _enemy_plate: Dictionary
var _player_plate: Dictionary
var _moves_panel: Control
var _move_labels: Array[Label] = []
var _text: Label


func _ready() -> void:
	layer = 30
	_build()
	_root.visible = false


func visible_now() -> bool:
	return _root.visible


func start(battle_id: String) -> String:
	_battle = GameData.battle(battle_id)
	var player: Creature = _lead()
	var foe := Creature.create(_battle.get("enemy", {}).get("species", ""), int(_battle.get("enemy", {}).get("level", 1)))
	if player == null or foe == null:
		push_error("battle %s: bad setup" % battle_id)
		return "lost"
	engine = BattleEngine.new(player, foe, randi() if not autoplay else 7)
	_ai_rng.seed = 11
	_root.visible = true
	_set_sprite(_enemy_sprite, foe.species_id, "front", "neutral")
	_set_sprite(_player_sprite, player.species_id, "back", "neutral")
	_refresh_plates()
	var opponent: String = GameData.speaker(_battle.get("opponent", "")).get("name", "")
	await _say(("%s sends out %s." % [opponent, foe.display_name()]) if opponent != "" else "%s blocks the way." % foe.display_name())
	while engine.result == "":
		if _battle.get("tutorial", false) and engine.turn < TUTORIAL_HINTS.size():
			await _say(TUTORIAL_HINTS[engine.turn])
		_set_sprite(_player_sprite, player.species_id, "back", "determined" if not _low(player) else "hurt")
		var index := await _pick_move()
		for e in engine.take_turn({"kind": "move", "index": index}):
			await _play(e)
	_root.visible = false
	return engine.result


func _lead() -> Creature:
	for c in Game.state.party:
		if not c.fainted():
			return c
	return Game.state.party[0] if not Game.state.party.is_empty() else null


func _pick_move() -> int:
	if autoplay:
		if autoplay_move >= 0:
			return mini(autoplay_move, engine.player.moves.size() - 1)
		return BattleAI.choose(engine.player, engine.enemy, _ai_rng)
	_show_moves()
	var i: int = await _picked
	_moves_panel.visible = false
	return i


func _play(e: Dictionary) -> void:
	var me := engine.player if e.get("side", "") == "player" else engine.enemy
	var who := _name_of(e.get("side", "player"))
	match e.t:
		"move":
			await _say("%s uses %s." % [who, GameData.move(e.move).get("name", e.move)])
		"miss":
			await _say("It misses.")
		"damage":
			_set_plate(e.side, int(e.hp))
			if e.get("source", "") == "burn":
				await _say("%s smarts from its burn." % who)
			elif e.mult >= 2.0:
				await _say("A heavy hit.")
			elif e.mult <= 0.5:
				await _say("It barely leaves a mark.")
			if _low(me):
				_set_sprite(_sprite_of(e.side), me.species_id, _view_of(e.side), "hurt")
		"status":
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
			_refresh_plates()
			await _say("%s can't go on." % who)
		"xp":
			await _say("%s gains %d experience." % [engine.player.display_name(), e.amount])
		"level":
			_refresh_plates()
			await _say("%s reaches level %d." % [engine.player.display_name(), e.level])


func _name_of(side: String) -> String:
	if side == "player":
		return engine.player.display_name()
	var owner: String = GameData.speaker(_battle.get("opponent", "")).get("name", "")
	return ("%s's %s" % [owner, engine.enemy.display_name()]) if owner != "" else engine.enemy.display_name()


func _sprite_of(side: String) -> TextureRect:
	return _player_sprite if side == "player" else _enemy_sprite


func _view_of(side: String) -> String:
	return "back" if side == "player" else "front"


func _low(c: Creature) -> bool:
	return c.hp * 10 <= c.max_hp() * 3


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
	_text.visible = false
	_choosing = true
	_shown_at = Engine.get_process_frames()
	_cursor = clampi(_cursor, 0, engine.player.moves.size() - 1)
	for i in 4:
		var l := _move_labels[i]
		if i < engine.player.moves.size():
			var m := GameData.move(engine.player.moves[i])
			l.text = m.get("name", "")
			l.get_parent().get_child(0).color = TYPE_COLORS.get(m.get("type", ""), Color.GRAY)
			l.get_parent().visible = true
		else:
			l.get_parent().visible = false
	_moves_panel.visible = true
	_highlight()


func _highlight() -> void:
	for i in 4:
		_move_labels[i].modulate = Color(1, 0.85, 0.55) if i == _cursor else Color(0.85, 0.82, 0.78)
		_move_labels[i].text = ("> " if i == _cursor else "  ") + _move_labels[i].text.trim_prefix("> ").trim_prefix("  ")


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
	var n := engine.player.moves.size()
	var c := _cursor
	if Input.is_action_just_pressed("move_right") and c % 2 == 0 and c + 1 < n:
		c += 1
	elif Input.is_action_just_pressed("move_left") and c % 2 == 1:
		c -= 1
	elif Input.is_action_just_pressed("move_down") and c + 2 < n:
		c += 2
	elif Input.is_action_just_pressed("move_up") and c >= 2:
		c -= 2
	elif Input.is_action_just_pressed("confirm"):
		_choosing = false
		_picked.emit(_cursor)
		return
	if c != _cursor:
		_cursor = c
		_highlight()


func _set_sprite(r: TextureRect, species: String, view: String, mood: String) -> void:
	var tex: Texture2D = null
	for v in [view, "front"]:
		for m in [mood, "neutral"]:
			var p := "res://art/sprites/%s/battle/%s_%s.png" % [species, v, m]
			if tex == null and ResourceLoader.exists(p):
				tex = load(p)
				r.flip_h = v != view  # no back sprite yet: mirror the front
	r.texture = tex
	r.get_child(0).visible = tex == null
	(r.get_child(0) as Label).text = species.capitalize()


func _refresh_plates() -> void:
	_set_plate("enemy", engine.enemy.hp)
	_set_plate("player", engine.player.hp)


## Shows `hp` on one side's plate (the HP as of the event being played).
func _set_plate(side: String, hp: int) -> void:
	for pair in [[_enemy_plate, engine.enemy, "enemy"], [_player_plate, engine.player, "player"]]:
		if pair[2] != side:
			continue
		var plate: Dictionary = pair[0]
		var c: Creature = pair[1]
		plate.name.text = c.display_name()
		plate.level.text = "Lv %d" % c.level
		var w := 96.0 * float(hp) / float(maxi(c.max_hp(), 1))
		var bar: ColorRect = plate.bar
		var tw := create_tween()
		tw.tween_property(bar, "size:x", w, 0.25 if text_time > 0.0 else 0.0)
		if plate.has("hp"):
			plate.hp.text = "%d/%d" % [hp, c.max_hp()]


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	# Placeholder backdrop until Task A5's painted harbour backdrop.
	var sky := ColorRect.new()
	sky.color = Color("#262a3a")
	sky.size = Vector2(320, 180)
	_root.add_child(sky)
	var sea := ColorRect.new()
	sea.color = Color("#151b28")
	sea.position = Vector2(0, 70)
	sea.size = Vector2(320, 110)
	_root.add_child(sea)
	var quay := ColorRect.new()
	quay.color = Color("#3b3946")
	quay.position = Vector2(0, 112)
	quay.size = Vector2(320, 20)
	_root.add_child(quay)
	_enemy_sprite = _sprite(Vector2(196, 6))
	_player_sprite = _sprite(Vector2(22, 34))
	_enemy_plate = _plate(Vector2(10, 12), false)
	_player_plate = _plate(Vector2(200, 106), true)
	var panel := Panel.new()
	panel.position = Vector2(4, 134)
	panel.size = Vector2(312, 42)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1c1b26f0")
	st.border_color = Color("#b8a88a")
	st.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", st)
	_root.add_child(panel)
	_text = Label.new()
	_text.position = Vector2(10, 6)
	_text.size = Vector2(292, 30)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.modulate = Color(0.93, 0.9, 0.84)
	panel.add_child(_text)
	_moves_panel = Control.new()
	_moves_panel.visible = false
	panel.add_child(_moves_panel)
	for i in 4:
		var cell := Control.new()
		cell.position = Vector2(10 + (i % 2) * 150, 6 + (i / 2) * 16)
		var tag := ColorRect.new()
		tag.size = Vector2(4, 10)
		tag.position = Vector2(0, 2)
		cell.add_child(tag)
		var l := Label.new()
		l.position = Vector2(8, 0)
		cell.add_child(l)
		_moves_panel.add_child(cell)
		_move_labels.append(l)


func _sprite(pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.position = pos
	r.size = Vector2(96, 96)
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	var ph := Label.new()
	ph.position = Vector2(20, 40)
	ph.modulate = Color(0.8, 0.75, 0.7)
	r.add_child(ph)
	_root.add_child(r)
	return r


func _plate(pos: Vector2, show_hp: bool) -> Dictionary:
	var box := Control.new()
	box.position = pos
	_root.add_child(box)
	var name := Label.new()
	name.modulate = Color(0.93, 0.9, 0.84)
	box.add_child(name)
	var level := Label.new()
	level.position = Vector2(76, 0)
	level.modulate = Color(0.75, 0.7, 0.65)
	box.add_child(level)
	var track := ColorRect.new()
	track.color = Color("#2a2733")
	track.position = Vector2(0, 13)
	track.size = Vector2(96, 2)
	box.add_child(track)
	var bar := ColorRect.new()
	bar.color = Color("#e0843f")
	bar.position = Vector2(0, 13)
	bar.size = Vector2(96, 2)
	box.add_child(bar)
	var out := {"name": name, "level": level, "bar": bar}
	if show_hp:
		var hp := Label.new()
		hp.position = Vector2(60, 15)
		hp.modulate = Color(0.75, 0.7, 0.65)
		box.add_child(hp)
		out.hp = hp
	return out
