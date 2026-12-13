extends Node
## THROWAWAY. Mr Dunmore gets Rook's coat, his own shoes and a lift up, then
## walks home with Jean. He stops on the way to wave at the first bus.
##
## Each beat is one of the draft's gestures, built in the order it plays, so
## a quick Confirm lands it.

const SHIRT := "res://art/world/chars/rook_shirt"
const JEAN := "res://art/world/chars/jean"

const SEAT := Vector3(5.3, 0, 10.2)
## Where he stops to wave, clear of the bench and of the bus's nose.
const KERB := Vector3(5.05, 0, 11.9)
const HOME := Vector3(0.4, 0, 11.95)
## Jean on his far side, half a step back.
const ARM := Vector3(0.46, 0, -0.1)
## Between their feet while she pulls him up. His hand is painted 27 px
## out and hers 28, both about 53 px up.
const HANDS := Vector3(55.0 / 64.0, 0, 0.02)
const BUS_IN := -13.0
const BUS_STOP := -1.75
const BUS_OUT := 21.0

var draft: Node
var old: Sprite3D
var jean: Npc
var driver: Sprite3D
var given := false
var _walked := 0.0


func start() -> void:
	old = draft.props.Dunmore
	jean = draft.room.get_node("Npcs/Jean")


func wear(frame: String, left := false) -> void:
	draft._frame(old, frame, left)
	old.set_meta("wearing", frame)


func _rook(t: Tween, pose: String) -> void:
	t.tween_callback(draft._pose.bind(draft.room.rook, pose, "left"))


func _noise(t: Tween, cue: String) -> void:
	t.tween_callback(draft._gesture_sound.bind(cue))


## Move some of the cast together. Each entry is [who, to, face left].
func _go(t: Tween, marks: Array, time: float, ease_out := false) -> void:
	var from := []
	t.tween_callback(func():
		from.clear()
		for m in marks:
			from.append(m[0].position)
			if m[0] is Walker:
				m[0].velocity = Vector3.ZERO
				draft._pose(m[0], "", "")
				m[0].face_toward(m[0].position + (Vector3.LEFT if m[2] else Vector3.RIGHT)))
	var step := t.tween_method(func(w: float):
		for i in marks.size():
			var who: Node3D = marks[i][0]
			var before := who.position
			who.position = (from[i] as Vector3).lerp(marks[i][1], w)
			_step(who, marks[i][2], before.distance_to(who.position))
	, 0.0, 1.0, time)
	if ease_out:
		step.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _step(who: Node3D, left: bool, moved: float) -> void:
	if who == old:
		# Short steps, and she keeps to his.
		_walked += moved
		wear("walk_right_%d" % (int(_walked / 0.2) % 4), left)
	elif who == jean and left and old.get_meta("wearing", "").begins_with("walk"):
		jean._show_frame(load("%s/walk_link_%d.png" % [JEAN, int(_walked / 0.2) % 4]))
		jean._sprite.flip_h = true
	elif who is Walker:
		who._animate(draft._dt(), 2.4 if moved > 0.0 else 0.0)


## The draft only settles the actors it knows about.
func _settle(t: Tween) -> void:
	t.tween_callback(func():
		for who: Node3D in [old, jean, draft.room.rook, draft.room.wick]:
			who.reset_physics_interpolation())


# ---------------------------------------------------------------- beats

## Off Rook's shoulders and round his.
func coat() -> void:
	var r: Walker = draft.room.rook
	# The advert is hidden, not gone. It would shove Rook off their marks.
	r.set_physics_process(false)
	r.position = Vector3(6.35, 0, 10.35)
	r.face_toward(SEAT)
	draft._close_up(Vector3(5.8, 0.62, 10.4), 19, 14.5)
	var t: Tween = draft._begin_gesture()
	_rook(t, "")
	t.tween_interval(0.25)
	_rook(t, "unbutton")
	_noise(t, "bedding")
	t.tween_interval(0.5)
	t.tween_callback(r.use_frames.bind(SHIRT))
	_rook(t, "coat")
	t.tween_interval(0.5)
	# In close enough to reach round him, without covering his face first.
	t.tween_property(r, "position", Vector3(5.98, 0, 10.35), 0.24).set_trans(Tween.TRANS_SINE)
	_rook(t, "drape")
	t.tween_callback(func():
		given = true
		wear("coat"))
	_noise(t, "bedding")
	# Let go at his collar, then clear his face before holding the pose.
	t.tween_property(r, "position:x", 6.13, 0.18).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.32)
	# Backwards, still looking at him.
	_go(t, [[r, Vector3(6.45, 0, 10.45), true]], 0.28)
	_rook(t, "")
	_settle(t)


## Wick moves off his feet. Jean crosses in front, turns and kneels.
## Swap loose shoes for the painted pair while her hands cover the toes.
## The slippers go in her dressing gown pocket.
func shoes() -> void:
	var wick: Walker = draft.room.wick
	var t: Tween = draft._begin_gesture().set_parallel()
	draft._take_mark(t, wick, Vector3(3.55, 0, 11.4), 0.65, Vector3.RIGHT)
	t.tween_callback(draft._pose.bind(wick, "sit")).set_delay(0.65)
	draft._take_mark(t, draft.room.rook, Vector3(6.98, 0, 10.6), 0.48)
	draft._take_mark(t, jean, Vector3(6.08, 0, 10.72), 0.85)
	t.tween_callback(draft._face_shoes.bind(true)).set_delay(0.85)
	t.tween_callback(draft._pose.bind(jean, "kneel", "left")).set_delay(0.92)
	for i in 2:
		var shoe: Sprite3D = draft.props["Shoe%d" % i]
		var foot := Vector3(5.65 - i * 0.22, 0, 10.44)
		t.tween_property(shoe, "global_position", foot, 0.3).set_delay(0.92 + i * 0.12)
		t.tween_callback(shoe.hide).set_delay(1.36)
	t.tween_callback(wear.bind("coat_shoes")).set_delay(1.36)
	# set_parallel(false) would still join the last step. Chain past it.
	_settle(t.chain())


## Up he gets, and over to the road on her arm.
func up() -> void:
	draft._close_up(Vector3(4.9, 0.8, 11.0), 20, 20)
	var t: Tween = draft._begin_gesture()
	t.tween_callback(draft._pose.bind(jean, "help", "left"))
	# On his line, so her hands and his meet at the same height.
	t.tween_property(jean, "position", SEAT + HANDS, 0.2).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.35)
	t.tween_callback(wear.bind("rise"))
	_noise(t, "bedding")
	t.tween_interval(0.5)
	# Their leaning frames have off-centre feet. Keep the shoes planted
	# as they straighten, then let the first steps close the gap.
	t.tween_callback(func():
		wear("idle_right_0")
		old.position.x -= WorldScale.px(10)
		old.reset_physics_interpolation())
	t.tween_interval(0.4)
	t.tween_callback(func():
		draft._pose(jean, "", "")
		jean.position.x += WorldScale.px(17)
		jean.reset_physics_interpolation()
		wear("idle_right_0", true))
	t.tween_interval(0.2)
	_go(t, [[old, KERB, true], [jean, KERB + ARM, true]], 1.5)
	t.tween_callback(func(): wear("idle_right_0", true))
	t.tween_callback(func(): jean._animate(0.0, 0.0))
	_settle(t)


## The bus pulls up short of him, so the wave isn't behind it.
func bus() -> void:
	draft._close_up(Vector3(3.55, 0.9, 11.7), 18, 22.5)
	draft._sound("bus")
	var b: Sprite3D = draft._sprite_prop("Bus", "chapel_bus", Vector3(BUS_IN, 0, 14.0))
	b.flip_h = true
	# The driver's side window ends 96 pixels above the wheels. Both
	# frames share the same cap and shoulder position within the pane.
	driver = WorldScale.sprite(preload("res://art/world/props/city_driver.png"))
	driver.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	driver.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	driver.offset.y -= 8
	driver.position = Vector3(WorldScale.px(167), WorldScale.px(96), 0.02)
	b.add_child(driver)
	var lamp := OmniLight3D.new()
	lamp.name = "Headlamp"
	lamp.light_color = Color("#FFE2A8")
	lamp.light_energy = 0.6
	lamp.omni_range = 3.0
	lamp.light_specular = 0.0
	lamp.position = Vector3(4.2, 0.8, 0.3)
	b.add_child(lamp)
	var t: Tween = draft._begin_gesture()
	t.tween_property(b, "position:x", BUS_STOP, 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_callback(func(): wear("wave_stand", true)).set_delay(1.15)
	# The driver sees him first, then returns his greeting.
	t.tween_interval(0.22)
	t.tween_callback(driver.set_texture.bind(preload("res://art/world/props/city_wave.png")))
	for i in 2:
		t.tween_property(lamp, "light_energy", 5.0, 0.09).set_delay(0.18)
		t.tween_property(lamp, "light_energy", 0.6, 0.16)
	t.tween_interval(0.5)


## It goes by in front of them. When it's gone they're on their way home.
func home() -> void:
	var b: Sprite3D = draft.props.Bus
	var wick: Walker = draft.room.wick
	var t: Tween = draft._begin_gesture()
	t.tween_callback(func(): wear("idle_right_0", true))
	t.tween_callback(driver.set_texture.bind(preload("res://art/world/props/city_driver.png")))
	t.tween_interval(0.15)
	_go(t, [[old, HOME, true], [jean, HOME + ARM, true]], 3.0)
	t.parallel().tween_property(b, "position:x", BUS_OUT, 2.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_callback(draft._pose.bind(wick, "sit", "left")).set_delay(1.75)
	t.parallel().tween_property(draft.shade, "modulate:a", 1.0, 0.45).set_delay(2.55)
	t.tween_callback(b.hide)
	t.tween_callback(_check)


func _check() -> void:
	if not draft.auto:
		return
	if not given or not old.get_meta("wearing", "").begins_with("walk") or old.position.distance_to(HOME) > 0.05:
		push_error("Mr Dunmore didn't walk home in the coat")
	if draft.props.Shoe0.visible or draft.props.Shoe1.visible:
		push_error("Jean went home still carrying his shoes")


## After the cut. The coat's gone home with him, so Rook sits in a shirt.
func leave() -> void:
	old.hide()
