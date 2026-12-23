class_name DialogueBox
extends CanvasLayer
## Shows .dlg dialogue: painted portraits, name, typed and voiced text, choices
## and the "Case file updated" toast. Holds Game.busy for the whole run.

signal closed(label: String)
signal request_battle(id: String)
signal request_befriend(species: String, level: int)
signal beat_finished
signal request_pose(actor: String, pose: String)
signal request_sound(cue: String)
signal request_icon(actor: String, icon: String)
## Asks for the case file, to answer `question` with a clue. `only` narrows it.
signal request_evidence(question: String, only: Array)

const FONT := preload("res://ui/fonts/Literata.ttf")
const ITALIC := preload("res://ui/fonts/Literata-Italic.ttf")
const BUSTS := "res://art/busts/%s_%s.png"
const FONT_SIZE := 15
const ROW := 20
const CHOICE_ROW := 23
## In TV mode, how far a long line or menu may push the words up the picture
## before they come down a size.
const TALLEST := 84.0
const CREAM := Color("#F3E5CC")
const GOLD := Color("#F8C786")
const TAN := Color("#DBB795")
const COMMA_PAUSE := 0.12
const STOP_PAUSE := 0.28
const GESTURE_BEAT := 0.3
const EASE_IN := 0.18
const EASE_OUT := 0.14
const SWAP := 0.12
const DROP := 12.0
const DIMMED := Color(0.42, 0.42, 0.5)
const CHOICE_GAP := 7.0
const ROOKS := ["rook", "young_rook"]
## Too young to speak. She stays lit while Rook talks to her.
const PUPPY := "puppy_wick"
## A last row shorter than this share of the column looks stranded.
const STRAY := 0.4
## Game time a new choice ignores Confirm, so a held or mashed press
## cannot pick it unread. Counted in frame time, never the wall clock.
const CHOICE_DELAY := 0.25
## Shortest gap between two voice sounds, so fast text does not rattle.
const VOICE_GAP := 0.075
const VOICE_LILT := [1.0, 1.04, 0.97, 1.02, 0.99]
const TOAST_TIME := 2.5
## Lines that move on by themselves: the least time after the last letter, and
## a moment on top of the reading time to notice a new line.
const AUTO_HOLD := 0.9
const AUTO_NOTICE := 0.8
## A card fades in over a picture, so it needs longer.
const AUTO_CARD := 4.5
## The last card of Chapter 1 brings its words in one after another.
const AUTO_LAST_CARD := 9.0
const LOOK := "Look through the case file."
## Holding Run through lines read before.
const SKIP := "Hold {run} to skip"
const SKIPPING := "Skipping"
## Game time each skipped line takes.
const SKIP_PACE := 0.06
## Lines read before, one after another, before the game offers to skip.
const SKIP_OFFER := 2

var _runner: DlgRunner
var _label := ""
var _open := false
var _waiting_battle := false
var _choice_options: Array = []
## The rows on screen: [words, index in _choice_options], or LOOK and -1.
var _menu: Array = []
var _short := false
var _looking := false
var _choice_index := 0
var _choice_wait := 0.0
var _opened_frame := -1
## Seconds until the next character. Holds the breaths and gesture beats.
var _until_next := 0.0
var _gestured := false
var _beat_left := 0.0
## The words without their markup, as typed.
var _plain := ""
## How far the words are raised to leave room for the choices.
var _lift := 0.0
## The size of the words now. Rows are spaced to match.
var _points := FONT_SIZE
var _backing: TextureRect
var _voice_pitch := 0.0
var _voice_wait := 0.0
var _voiced := 0
var _portrait_path := ""
var _toast_left := 0.0
## Portrait last shown on each side of this conversation. Rook's side is true.
var _cast := {}
## Swap art for a memory without changing the speaker, voice or history.
var portrait_cast := {}
var _speaker := ""
## Whether the line on screen had been read before, and how many in a row.
var _known := false
var _known_run := 0
var _skipping := false
var _skip_wait := 0.0
## Run has been let go since the scene opened or came back from a fight, so
## running into somebody never skips what they say.
var _skip_ready := false

## How long the line has been up, and how long since its last letter.
var _shown_for := 0.0
var _still_for := 0.0
## The player is in another window.
var _away := false

var _root: Control
var _slots := {}
var _marker: TextureRect
var _marker_home := Vector2.ZERO
var _ease: Tween
var _swap: Tween
var _name: Label
var _rule: TextureRect
var _text: RichTextLabel
var _choices: VBoxContainer
## Whether this scene has shown a line yet.
var _spoken := false
var _voice: AudioStreamPlayer
var _toast: Label
var _skip_note: Label
var ending: EndingCard
## What was said earlier, to scroll back through.
var past := ConversationLog.new()


func _ready() -> void:
	layer = 10
	_build()
	ending = EndingCard.new()
	add_child(ending)
	add_child(past)
	_root.visible = false
	_toast.visible = false


func is_open() -> bool:
	return _open


func waiting_for_battle() -> bool:
	return _waiting_battle


func begin(label: String) -> bool:
	if _open or not Game.story.has(label):
		return false
	_runner = DlgRunner.new(Game.story, Game.state)
	if not _runner.start(label):
		return false
	_label = label
	_beat_left = 0.0
	_open = true
	_opened_frame = Engine.get_process_frames()
	_skip_ready = false
	_known_run = 0
	Game.busy = true
	_gestured = false
	_cast.clear()
	Game.state.remember("break")
	_next()
	return true


## Awaitable: runs a whole dialogue.
func run(label: String) -> void:
	if begin(label) and _open:
		await closed


## The confirm seam: finish typing, else move on. Never picks a choice.
func advance() -> void:
	if not _open or _waiting_battle or choice_pending():
		return
	if _typing():
		# Revealing all the words also finishes the change of speaker.
		if _swap and _swap.is_valid() and _swap.is_running():
			_swap.custom_step(SWAP + 0.001)
		_text.visible_characters = -1
		return
	_next()


func choose(i: int) -> void:
	if not choice_pending() or i < 0 or i >= _choice_options.size():
		return
	Game.state.remember("choice", _choice_options[i].text)
	_runner.choose(i)
	_choice_options = []
	_choices.visible = false
	_next()


## The rows a menu shows. Every clue it accepts sits behind one row.
static func menu_rows(options: Array) -> Array:
	var rows := []
	for i in options.size():
		if not options[i].has("clue"):
			rows.append([options[i].text, i])
		elif rows.is_empty() or rows[0][1] != -1:
			rows.push_front([LOOK, -1])
	return rows


func _pick(row: int) -> void:
	if _menu[row][1] >= 0:
		choose(_menu[row][1])
		return
	var listed := _choice_options.map(func(o): return o.get("clue", "")).filter(func(id): return id != "")
	_looking = true
	_hide_now()
	request_evidence.emit(_plain, listed if _short else [])


## The clue Rook shows, from the case file.
func present(id: String) -> void:
	put_away()
	var labels := _choice_options.map(func(o): return o.get("clue", "-"))
	var at := labels.find(id)
	if at < 0:
		at = labels.find("")
	if at >= 0:
		_choice_options[at] = _choice_options[at].merged({"text": GameData.clue(id).title}, true)
		choose(at)


## Back from the case file. The press that closed it does nothing here.
func put_away() -> void:
	_looking = false
	_opened_frame = Engine.get_process_frames()
	_ease_in()


## Looks back over the talk so far, or over the last one while Rook walks.
## Never during a gesture, a fight or an ending card.
func open_log() -> bool:
	if past.is_open() or ending.visible:
		return false
	if _open and (_waiting_battle or in_beat()):
		return false
	if not _open:
		if Game.busy:
			return false
		Game.busy = true
		past.closed.connect(func(): Game.busy = false, CONNECT_ONE_SHOT)
	past.open(Game.state.log)
	return true


## Called by the battle flow. An optional label replaces the rest of the
## current dialogue.
func resume(label := "") -> void:
	if not _waiting_battle:
		return
	_waiting_battle = false
	_skip_ready = false
	if label != "":
		_runner = DlgRunner.new(Game.story, Game.state)
		if not _runner.start(label):
			_close()
			return
	_next()


## Remove the person opposite Rook when they leave during a scene.
func dismiss_listener() -> void:
	_cast.erase(false)


## Put someone who never speaks opposite Rook, until the next person talks.
func show_listener(id: String, mood := "neutral") -> void:
	_cast[id in ROOKS] = _find_portrait(id, mood)


func in_beat() -> bool:
	return _beat_left > 0.0


func choice_pending() -> bool:
	return not _choice_options.is_empty()


func speaker_name() -> String:
	return _name.text


func visible_text() -> String:
	if _text.visible_characters < 0:
		return _plain
	return _plain.substr(0, _text.visible_characters)


func portrait_path() -> String:
	return _portrait_path


func toast_visible() -> bool:
	return _toast.visible


func _next() -> void:
	if in_beat():
		_beat_left = 0.0
		beat_finished.emit()
	if ending.visible:
		ending.dismiss()
	while true:
		var e := _runner.next()
		match e.t:
			"line":
				_show(e.speaker, e.mood, e.text)
				return
			"narr":
				_show("", "", e.text)
				if e.get("card", false):
					_text.visible_characters = -1
					_hide_now()
					_toast.hide()
					ending.present(e.text)
				return
			"choice":
				_short = e.get("short", false)
				_show_choices(e.options)
				return
			"clue":
				Game.clue_added.emit(e.id)
				show_toast("{case_file}   Case file updated")
			"deduction":
				Game.deduction_made.emit(e.id)
				show_toast("{case_file}   Case file updated")
			"heal":
				show_toast("Party recovered")
			"battle":
				_skipping = false
				_waiting_battle = true
				_ease_out()
				request_battle.emit(e.id)
				return
			"befriend":
				request_befriend.emit(e.species, e.level)
			"beat":
				_know("", _runner.where())
				_beat_left = e.ms / 1000.0
				_gestured = false
				_marker.hide()
				_hide_now()
				# A subsequent choice must never bring the previous line back.
				_speaker = ""
				_name.text = ""
				_portrait_path = ""
				_place("", false, "")
				_text.visible_characters = -1
				return
			"pose":
				_gestured = true
				request_pose.emit(e.actor, e.pose)
			"sound":
				request_sound.emit(e.id)
			"icon":
				request_icon.emit(e.actor, e.icon)
			"listen":
				show_listener(e.actor, e.mood)
			"end":
				_close()
				return


func _show(speaker: String, mood: String, text: String) -> void:
	_spoken = true
	_backing.position = DialogueLayout.SHADE.position
	_backing.size = DialogueLayout.SHADE.size
	_marker.hide()  # The old line may have advanced after this frame’s UI update.
	var info := GameData.speaker(speaker) if speaker != "" else {}
	_name.text = GameData.speaker_name(speaker, Game.state) if speaker != "" else ""
	if info.get("silent", false) or (speaker != "wick" and not GameData.species(speaker).is_empty()):
		_name.text = ""  # Behaviour under a portrait, with no spoken attribution.
	_know(speaker, text)
	Game.state.remember("line" if _name.text != "" else "narr", text, _name.text)
	_portrait_path = _find_portrait(speaker, mood)
	_voice_pitch = info.get("voice", 1.0) if _name.text != "" else 0.0
	_voice_wait = 0.0
	var left := speaker in ROOKS
	if speaker != "":
		_cast[left] = _portrait_path
		if not left and _portrait_path != "" and not _cast.has(true):
			var grown := Game.state.map in [LongOpening.CITY, LongOpening.FLAT, LongOpening.BUS]
			var rook := "young_rook" if Game.state.has_flag("prologue_pending") and not grown else "rook"
			_cast[true] = _find_portrait(rook, "neutral")
	_text.visible_characters = 0
	_shown_for = 0.0
	_still_for = 0.0
	_place(speaker, left, text)
	_until_next = GESTURE_BEAT if _gestured else 0.0
	_gestured = false
	# Let the box settle, or the portraits change over, before the words.
	if not _root.visible or _root.modulate.a < 0.5:
		_until_next = maxf(_until_next, EASE_IN)
	elif speaker != _speaker:
		_until_next = maxf(_until_next, SWAP)
	_speaker = speaker
	_ease_in()


func _place(speaker: String, left: bool, text: String) -> void:
	var l := DialogueLayout.narration()
	if speaker != "":
		l = DialogueLayout.speech(left, _portrait_path != "")
	_write(text, l.text, speaker == "")
	_name.visible = _name.text != ""
	_name.add_theme_font_size_override("font_size", Tv.pt(10))
	_rule.visible = _name.visible
	_name.size = l.name.size
	# Leave room for the choices now, so the words never move once read.
	_text.position = l.text.position
	var ahead: Array = _runner.choices_ahead() if _runner else []
	_lift = DialogueLayout.lift(_words_end() + CHOICE_GAP, _choices_height(ahead))
	while _points > FONT_SIZE and _lift > TALLEST:
		_write(text, l.text, speaker == "", _points - 1)
		_text.position = l.text.position
		_lift = DialogueLayout.lift(_words_end() + CHOICE_GAP, _choices_height(ahead))
	_settle(l)
	_reach_up()
	if _swap:
		_swap.kill()
	var settled := _root.visible and _root.modulate.a > 0.5
	if settled:
		_swap = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for side: bool in _slots:
		var face: TextureRect = _slots[side]
		var path: String = _cast.get(side, "")
		var talking := side == left
		var shown := speaker != "" and path != ""
		if shown:
			var who := path.get_file().get_slice("_", 0)
			if face.get_meta("who", who) != who:
				face.modulate.a = 0.0  # Someone else steps in.
			face.set_meta("who", who)
			face.texture = load(path)
		var lit := talking or path.get_file().begins_with(PUPPY)
		var tint := Color.WHITE if lit else DIMMED
		tint.a = 1.0 if shown else 0.0
		var area := DialogueLayout.portrait(side, talking)
		if not settled:
			face.modulate = tint
			face.position = area.position
			face.size = area.size
			continue
		_swap.tween_property(face, "modulate", tint, SWAP)
		if shown:
			_swap.tween_property(face, "position", area.position, SWAP)
			_swap.tween_property(face, "size", area.size, SWAP)


## Puts the name, rule, words and end marker where the layout and lift say.
func _settle(l: Dictionary) -> void:
	_text.position = l.text.position - Vector2(0, _lift)
	_name.position = l.name.position - Vector2(0, _lift + (2.0 if Tv.on() else 0.0))
	_rule.position = _name.position + Vector2(0, 20)
	var last := maxi(_text.get_line_count() - 1, 0)
	_marker_home = _text.position + Vector2(_text.get_line_width(last) + 16, last * row() + 7 + (row() - ROW) / 2.0)


## The space each line of the words takes.
func row() -> int:
	return ROW + _points - FONT_SIZE


func choice_row() -> int:
	return maxi(CHOICE_ROW + _points - FONT_SIZE, ceili(type_face(FONT).get_height(_points)))


func _size_words(points: int) -> void:
	_points = points
	for style in ["normal", "italics"]:
		_text.add_theme_font_size_override(style + "_font_size", points)
	var tall := maxf(FONT.get_height(points), ITALIC.get_height(points))
	_text.add_theme_constant_override("line_separation", roundi(row() - tall))


func _write(text: String, area: Rect2, aside: bool, points := Tv.pt(FONT_SIZE)) -> void:
	_size_words(points)
	_text.size = area.size
	_text.add_theme_color_override("default_color", TAN if aside else CREAM)
	_text.add_theme_font_override("normal_font", type_face(ITALIC if aside else FONT))
	_text.add_theme_font_override("italics_font", type_face(FONT if aside else ITALIC))
	_text.text = markup(text)
	_plain = _text.get_parsed_text()
	# Draw the column in until the last row holds more than a stray word.
	var rows := _text.get_line_count()
	while rows > 1 and _text.get_line_width(rows - 1) < area.size.x * STRAY:
		_text.size.x -= 6
		if _text.get_line_count() > rows:
			_text.size.x += 6
			break


func _words_end() -> float:
	return _text.position.y + _text.get_line_count() * row()


## *word* leans on a word. {word} marks something worth remembering.
static func markup(text: String) -> String:
	var out := text.replace("[", "[lb]")
	for pair in [["\\*([^*]+)\\*", "[i]$1[/i]"], ["\\{([^}]+)\\}", "[color=#%s]$1[/color]" % GOLD.to_html(false)]]:
		out = RegEx.create_from_string(pair[0]).sub(out, pair[1], true)
	return out


func _ease_in() -> void:
	if _skipping:
		if not _root.visible:
			_root.modulate.a = 0.0
			_root.visible = true
		return
	if not _root.visible:
		_root.modulate.a = 0.0
		_root.position.y = DROP
	_root.visible = true
	_move_root(1.0, 0.0, EASE_IN)


func _ease_out() -> void:
	_marker.hide()
	if not _root.visible:
		return
	_move_root(0.0, DROP, EASE_OUT)
	_ease.chain().tween_callback(_root.hide)


func _move_root(alpha: float, drop: float, time: float) -> void:
	if _ease:
		_ease.kill()
	_ease = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ease.tween_property(_root, "modulate:a", alpha, time)
	_ease.tween_property(_root, "position:y", drop, time)


func _hide_now() -> void:
	if _ease:
		_ease.kill()
	_root.modulate.a = 0.0
	_root.hide()


func _find_portrait(speaker: String, mood: String) -> String:
	for m in [mood, "neutral"]:
		var p := BUSTS % [portrait_cast.get(speaker, "sam" if speaker == "clerk" else speaker), m]
		if ResourceLoader.exists(p):
			return p
	return ""


func _show_choices(options: Array) -> void:
	_skipping = false
	_choice_options = options
	_choice_index = 0
	_choice_wait = CHOICE_DELAY
	for c in _choices.get_children():
		c.free()
	_menu = menu_rows(options)
	# Every answer keeps to one line, and they all stay the same size.
	var size := _points
	for entry in _menu:
		while size > FONT_SIZE and type_face(FONT).get_string_size(entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > DialogueLayout.COLUMN - 12:
			size -= 1
	for entry in _menu:
		var l := Label.new()
		style_body(l)
		l.add_theme_font_size_override("font_size", size)
		l.text = entry[0]
		l.custom_minimum_size = Vector2(DialogueLayout.COLUMN, choice_row())
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_choices.add_child(l)
	_highlight()
	if not _spoken or not _root.visible:
		# A scene can open with the choices alone. They go where a line would.
		_name.text = ""
		_speaker = ""
		_place("", false, "")
	# Already zero when the line before knew these were coming.
	var more := DialogueLayout.lift(_words_end() + CHOICE_GAP, _choices_height(options))
	for part: Control in [_text, _name, _rule]:
		part.position.y -= more
	_lift += more
	_reach_up()
	_choices.position = Vector2(_text.position.x, _words_end() + CHOICE_GAP)
	_choices.size = Vector2(DialogueLayout.COLUMN, _choices_height(options))
	_choices.visible = true
	_text.visible_characters = -1
	_ease_in()


## The shade follows words that are lifted for a long menu, so their top line
## stays readable against daylight.
func _reach_up() -> void:
	var extension := maxf(0.0, _lift * 1.6)
	_backing.position.y = DialogueLayout.SHADE.position.y - extension
	_backing.size.y = DialogueLayout.SHADE.size.y + extension


func _choices_height(options: Array) -> float:
	return menu_rows(options).size() * float(choice_row())


func _highlight() -> void:
	for i in _choices.get_child_count():
		var l: Label = _choices.get_child(i)
		var on := i == _choice_index
		l.add_theme_stylebox_override("normal", _choice_bar(on))
		l.modulate = GOLD if on else Color("#BDB4A8")


## The chosen answer sits on a fading bar with a gold edge.
static func _choice_bar(on: bool) -> StyleBox:
	var bar: StyleBox = StyleBoxEmpty.new()
	if on:
		var glow := _fade(Color(GOLD, 0.2), Color(GOLD, 0.0), false)
		glow.gradient.add_point(0.006, Color(GOLD, 0.2))
		glow.gradient.add_point(0.0059, GOLD)
		glow.gradient.set_color(0, GOLD)
		glow.width = int(DialogueLayout.COLUMN)
		bar = StyleBoxTexture.new()
		bar.texture = glow
	bar.content_margin_left = 10
	return bar


func dismiss_toast() -> void:
	_toast_left = 0
	_toast.hide()


# Keep the backing close to short notices and let longer save warnings wrap.
func _fit_toast() -> void:
	var width := Controls.width(_toast)
	var padding := _toast.get_theme_stylebox("normal").get_minimum_size().x
	var fitted := Vector2(minf(404, ceilf(width) + padding + 2), 0)
	_toast.size = fitted
	# A label remembers its height from the old width, so wrap again and refit.
	_toast.update_minimum_size()
	_toast.size = fitted
	# Draw it in while the lines stay the same, so no word is left on its own.
	var rows := _toast.get_line_count()
	while rows > 1 and _toast.size.x > 160:
		_toast.size = Vector2(_toast.size.x - 6, 0)
		_toast.update_minimum_size()
		if _toast.get_line_count() > rows:
			_toast.size = Vector2(_toast.size.x + 6, 0)
			_toast.update_minimum_size()
			_toast.size.y = 0
			break
	_toast.position = Vector2(628 - _toast.size.x, 10)


func show_toast(message: String, seconds := TOAST_TIME) -> void:
	_toast.add_theme_font_size_override("font_size", Tv.pt(FONT_SIZE))
	Controls.prompt(_toast, message)
	_fit_toast()
	_toast.visible = true
	_toast_left = seconds


func _close() -> void:
	_skipping = false
	_skip_note.hide()
	_spoken = false
	_beat_left = 0.0
	ending.dismiss()
	_open = false
	_waiting_battle = false
	_choice_options = []
	_looking = false
	_choices.visible = false
	_ease_out()
	Game.busy = false
	closed.emit(_label)


func _typing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _plain.length()


## The breath after a character. Only where the sentence carries on.
static func pause_after(text: String, i: int) -> float:
	if i + 1 >= text.length() or text[i + 1] != " ":
		return 0.0
	var mark := text[i]
	if mark in ["\"", "'"] and i > 0:
		mark = text[i - 1]
	if mark in [".", "!", "?"]:
		return STOP_PAUSE
	return COMMA_PAUSE if mark in [",", ";", ":"] else 0.0


func _type(delta: float) -> void:
	var cps: float = Game.options.text_cps()
	_until_next -= delta
	_voice_wait -= delta
	while _until_next <= 0.0 and _typing():
		var i := _text.visible_characters
		_text.visible_characters += 1
		_until_next += 1.0 / cps + pause_after(_plain, i) * minf(1.0, 45.0 / cps)
		_speak(_plain[i])


## A soft sound under the words, pitched for whoever is talking. Narration
## and animals stay silent.
func _speak(letter: String) -> void:
	if _voice_pitch <= 0.0 or _voice_wait > 0.0 or letter.to_lower() == letter.to_upper():
		return
	_voice_wait = VOICE_GAP
	_voiced += 1
	_voice.pitch_scale = _voice_pitch * VOICE_LILT[_voiced % VOICE_LILT.size()]
	_voice.play()


func _process(delta: float) -> void:
	if past.is_open() or _looking:
		return
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.visible = false
	if not _open or _waiting_battle:
		_skip_note.hide()
		return
	if _skip(delta):
		return
	if in_beat():
		# Consume at most one transition per frame, including a confirm at expiry.
		if delta >= _beat_left or (Engine.get_process_frames() != _opened_frame and Input.is_action_just_pressed("confirm")):
			_next()
		else:
			_beat_left -= delta
		return
	if _typing():
		_type(delta)
	_marker.visible = not _typing() and not choice_pending() and not ending.visible
	if _marker.visible:
		_marker.position = _marker_home + Vector2(0, Time.get_ticks_msec() / 400 % 2)
	if choice_pending():
		_choice_wait = maxf(_choice_wait - delta, 0.0)
	if Engine.get_process_frames() == _opened_frame:
		return
	if Input.is_action_just_pressed("log"):
		open_log()
	elif choice_pending():
		if Input.is_action_just_pressed("move_up"):
			Controls.click("move")
			_choice_index = posmod(_choice_index - 1, _menu.size())
			_highlight()
		elif Input.is_action_just_pressed("move_down"):
			Controls.click("move")
			_choice_index = posmod(_choice_index + 1, _menu.size())
			_highlight()
		elif Input.is_action_just_pressed("confirm") and _choice_wait <= 0.0:
			Controls.click("choose")
			_pick(_choice_index)
	elif Input.is_action_just_pressed("confirm") or _time_to_go_on(delta):
		advance()


func _notification(what: int) -> void:
	# A recording's window is often behind others.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = Engine.get_write_movie_path() == ""
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false


## True once a line has been up long enough to read, for players who let the
## dialogue move on by itself.
func _time_to_go_on(delta: float) -> bool:
	var cps: float = Game.options.auto_cps()
	if cps <= 0.0 or _away:
		return false
	_shown_for += delta
	if ending.visible:
		return _shown_for >= (AUTO_LAST_CARD if ending.is_last() else AUTO_CARD)
	if _typing():
		return false
	_still_for += delta
	return _still_for >= AUTO_HOLD and _shown_for >= AUTO_NOTICE + _plain.length() / cps


## Notes the line down as read, and whether it already was.
func _know(speaker: String, text: String) -> void:
	_known = Game.read.mark(Game.read.key(_runner.label if _runner else "", speaker, text))
	_known_run = _known_run + 1 if _known else 0


## Run held through lines read before: they go by unseen, along with their
## gestures, until something new, a choice, a fight or an ending card. True
## while it's going.
func _skip(delta: float) -> bool:
	var held := Input.is_action_pressed("run")
	_skip_ready = _skip_ready or not held
	var can := _known and not choice_pending() and not ending.visible
	if held and _skip_ready and can:
		if not _skipping:
			_skipping = true
			_skip_wait = SKIP_PACE
			_marker.hide()
			_move_root(0.0, 0.0, EASE_OUT)
			_offer_skip(SKIPPING)
		_skip_note.visible = not _toast.visible
		_skip_wait -= delta
		if _skip_wait <= 0.0:
			_skip_wait = SKIP_PACE
			_next()
		return true
	if _skipping:
		_skipping = false
		if not in_beat() and not ending.visible:
			_ease_in()
	if can and _known_run >= SKIP_OFFER and not _toast.visible:
		_offer_skip(SKIP)
	else:
		_skip_note.hide()
	return false


func _offer_skip(words: String) -> void:
	if not _skip_note.visible or _skip_note.get_meta(Controls.PROMPTS, "") != words:
		_skip_note.add_theme_font_size_override("font_size", Tv.pt(12))
		Controls.prompt(_skip_note, words)
		_skip_note.show()
		_place_skip()


func _place_skip() -> void:
	_skip_note.size = Vector2(ceilf(Controls.width(_skip_note)) + 2, 18)
	_skip_note.position = Vector2(628 - _skip_note.size.x, 12)


func _portrait_slot(left: bool) -> TextureRect:
	var face := TextureRect.new()
	face.name = "Left" if left else "Right"
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.modulate.a = 0.0
	_root.add_child(face)
	return face


static func _fade(from: Color, to: Color, down: bool) -> GradientTexture2D:
	var wash := GradientTexture2D.new()
	wash.gradient = Gradient.new()
	wash.gradient.colors = PackedColorArray([from, to])
	wash.fill_to = Vector2(0, 1) if down else Vector2(1, 0)
	wash.width = 1 if down else 256
	wash.height = 256 if down else 1
	return wash


func _shade() -> TextureRect:
	var wash := _fade(Color("#14172500"), Color("#141725F2"), true)
	wash.gradient.add_point(0.2, Color("#14172540"))
	wash.gradient.add_point(0.42, Color("#141725A6"))
	wash.gradient.add_point(0.66, Color("#141725E6"))
	var shade := TextureRect.new()
	shade.texture = wash
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = DialogueLayout.SHADE.position
	shade.size = DialogueLayout.SHADE.size
	return shade


## The dialogue serif at a reading weight.
static func type_face(font: Font, weight := 430, spacing := 0) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = font
	f.variation_opentype = {"wght": weight, "opsz": 24}
	f.spacing_glyph = spacing
	f.opentype_features = {"liga": 0}  # Joined letters would appear in pairs while typing.
	return f


static func style_body(label: Label) -> void:
	label.add_theme_font_override("font", type_face(FONT))
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_constant_override("line_spacing", 0)
	_shadow(label)


static func _shadow(words: Control) -> void:
	words.add_theme_color_override("font_shadow_color", Color("#0A0C14B3"))
	words.add_theme_constant_override("shadow_offset_x", 0)
	words.add_theme_constant_override("shadow_offset_y", 1)
	words.add_theme_constant_override("shadow_outline_size", 3)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_backing = _shade()
	_root.add_child(_backing)
	for left: bool in [true, false]:
		_slots[left] = _portrait_slot(left)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_size_words(FONT_SIZE)
	_shadow(_text)
	# Lay the whole line out first, so a word never hops rows as it types.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_root.add_child(_text)
	_name = Label.new()
	style_body(_name)
	_name.uppercase = true
	_name.add_theme_font_override("font", type_face(FONT, 640, 1))
	_name.add_theme_font_size_override("font_size", 10)
	_name.add_theme_color_override("font_color", GOLD)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_root.add_child(_name)
	_rule = TextureRect.new()
	_rule.texture = _fade(Color(GOLD, 0.8), Color(GOLD, 0.0), false)
	_rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rule.size = Vector2(DialogueLayout.RULE, 0.67)
	_root.add_child(_rule)
	_marker = TextureRect.new()
	_marker.texture = load(UiArt.DIR + "cursor.png")
	_marker.rotation = PI / 2
	_marker.scale = Vector2(1.5, 1.5)
	_marker.hide()
	_root.add_child(_marker)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 0)
	_choices.visible = false
	_root.add_child(_choices)
	_voice = AudioStreamPlayer.new()
	_voice.stream = preload("res://audio/voice.wav")
	_voice.bus = &"Voices"
	_voice.max_polyphony = 3
	_voice.volume_db = -9.0
	add_child(_voice)
	_toast = Label.new()
	style_body(_toast)
	Controls.changed.connect(_fit_toast)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#121321da")
	panel.set_corner_radius_all(4)
	panel.set_content_margin_all(5)
	_toast.add_theme_stylebox_override("normal", panel)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast.modulate = Color(0.95, 0.8, 0.5)
	add_child(_toast)
	_skip_note = Label.new()
	style_body(_skip_note)
	_skip_note.add_theme_font_size_override("font_size", 12)
	_skip_note.add_theme_color_override("font_color", CREAM)
	_skip_note.hide()
	add_child(_skip_note)
	Controls.changed.connect(_place_skip)
