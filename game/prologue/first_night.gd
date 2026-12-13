extends Node3D
## The first night at Laundry Row: the lean, the basket, the
## blanket, the telephone on a long cord and the fall that names her.
##
## Every movement goes on the draft's own gesture tween, in the order it
## plays, so a quick Confirm lands it. `landed` lists what has finished.

const BED := Vector3(-2.5, 0.56, -1.0)
const HEAP := Vector3(-2.45, 0.5, -0.95)
const FOLDED := Vector3(-1.95, 0.62, -0.95)
const BASKET := Vector3(0.9, 19.0 / 64.0, 0.78)
const BY_BASKET := Vector3(0.3, 0, 0.82)
const BY_BED := Vector3(-1.95, 0, -0.62)
## Where Rook kneels with the receiver, facing the bed.
const CALL := Vector3(-0.85, 0, -0.3)
const LANDING := Vector3(-1.72, 0, -0.28)

const HOOK := Vector3(3.87, 1.3, 1.34)
const AT_PHONE := Vector3(3.45, 0, 1.22)
# Centre of the receiver in painted pixels from Rook's feet, facing right.
# Tuck it under the ear while walking or reaching out to catch the puppy.
const HAND := Vector2(24, 68)
const LIFT := Vector2(23, 45)
const STANDING := Vector2(13, 79)
const WALKING := Vector2(10, 80)
const SEATED := Vector2(15, 54)
const REACHING := Vector2(9, 51)
const Handset := preload("res://prologue/corded_handset.gd")

## Her flame and the end of her tail, from the painted profile.
const TAIL := Rect2(13, 32, 6, 13)
## Her head in the front view. Grows from the top, so the ears come first.
# Crop out the painted tail at x=16..20. The blanket has its own tail.
const HEAD := Vector2(21, 19)
const EARS := 13
const FACE := 27

var draft: Node
var blanket: Sprite3D
var tail: Sprite3D
var receiver := Handset.new("laundry_handset", HOOK + Vector3(0.09, -0.2, 0), false)
var grip := Vector3.ZERO
var off_hook := false
var worn := false
var wagging := false
var landed := []
var _heard := {}
var _time := 0.0


func _ready() -> void:
	var phone := Handset.prop("laundry_phone")
	phone.position = Vector3(4.0, 1.05, 1.3)
	add_child(phone)
	add_child(receiver)
	blanket = draft._sprite_prop("Blanket", "laundry_folded", FOLDED)
	blanket.offset.y -= 8
	blanket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail = draft._doll("Tail", draft.PUP, HEAP, "idle_right_0")
	tail.region_enabled = true
	tail.region_rect = TAIL
	tail.offset = Vector2(0, TAIL.size.y * 0.5)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#FFB45E")
	glow.light_energy = 0.35
	glow.omni_range = 1.1
	glow.light_specular = 0.0
	glow.position = Vector3(0, 0.25, 0.3)
	tail.add_child(glow)
	tail.hide()
	# She tips over, so she can't be a billboard. The camera never turns.
	draft.pup.material_override.set_shader_parameter("billboard_y", false)
	_follow()


func _physics_process(delta: float) -> void:
	_time += delta
	_follow()
	# She knows the word before Rook does.
	for word: String in _heard.keys():
		if draft.room.dialogue.visible_text().contains(word):
			var answer: Callable = _heard[word]
			_heard.erase(word)
			answer.call()


func _follow() -> void:
	var pup: Sprite3D = draft.pup
	if worn:
		blanket.position = pup.position + Vector3(-_px(11), _px(5), 0.05)
		tail.position = blanket.position + Vector3(-_px(13), _px(11), 0.02)
	tail.offset.x = roundf(sin(_time * 26.0) * 1.4) if wagging else 0.0
	if off_hook:
		receiver.position = draft.room.rook.position + grip
	else:
		receiver.position = HOOK
		receiver.rotation.z = PI * 0.5
	receiver.hang(off_hook)


func _px(n: float) -> float:
	return WorldScale.px(n)


func _painted(at: Vector2, left: bool, z := 0.1) -> Vector3:
	return Vector3(_px(-at.x if left else at.x), _px(at.y), z)


# ---------------------------------------------------------------- pieces

func _noise(t: Tween, cue: String) -> void:
	t.tween_callback(draft._gesture_sound.bind(cue))


func _rook(t: Tween, pose: String, look: String) -> void:
	t.tween_callback(draft._pose.bind(draft.room.rook, pose, look))


func _done(t: Tween, what: String) -> void:
	t.tween_callback(func():
		landed.append(what)
		if draft.auto and what in ["burrow", "ears", "falls", "found"]:
			var frame := "heap" if what in ["burrow", "ears"] else "pile"
			var peeking := what in ["ears", "found"]
			if worn or not blanket.is_visible_in_tree() or not blanket.texture.resource_path.ends_with("laundry_" + frame + ".png"):
				push_error("Blanket did not settle into the %s after %s" % [frame, what])
			if draft.pup.visible != peeking or tail.visible != (what != "ears"):
				push_error("Wrong parts of Wick visible after " + what))


func _walk(t: Tween, to: Vector3, time: float, look: Vector3, carrying := Callable()) -> void:
	var r: Walker = draft.room.rook
	var from := [r.position]
	t.tween_callback(func():
		from[0] = r.position
		r.velocity = Vector3.ZERO
		draft._pose(r, "", "")
		if r.position.distance_to(to) > 0.05:
			r.face_toward(to))
	t.tween_method(func(w: float):
		r.position = (from[0] as Vector3).lerp(to, w)
		r._animate(draft._dt(), 3.0)
		if carrying.is_valid():
			carrying.call()
	, 0.0, 1.0, time)
	t.tween_callback(func(): r.face_toward(to + look))


## All of her, standing on her own feet.
func _whole(frame: String, left := false) -> void:
	var pup: Sprite3D = draft.pup
	draft._frame(pup, frame, left)
	pup.show()
	pup.rotation.z = 0.0
	pup.region_enabled = false
	pup.offset = Vector2(0, pup.texture.get_height() * 0.5 - 8)


## Only the top `rows` of her head, out of the blanket.
func _peep(rows: float) -> void:
	var pup: Sprite3D = draft.pup
	draft._frame(pup, "idle_down_0")
	pup.rotation.z = 0.0
	pup.region_enabled = true
	pup.region_rect = Rect2(HEAD, Vector2(27, maxf(1.0, roundf(rows))))
	pup.offset = Vector2(0, pup.region_rect.size.y * 0.5)
	pup.visible = rows >= 1.0


func _spread(frame: String, at: Vector3) -> void:
	blanket.texture = load("res://art/world/props/laundry_" + frame + ".png")
	blanket.position = at
	blanket.reset_physics_interpolation()


## Keep the woven border on its pixel grid as the puppy turns underneath.
func _stir(t: Tween, times: int) -> void:
	var rest := blanket.offset
	var shift := func(p: Vector2): blanket.offset = p.round()
	for i in times:
		var lift := rest + Vector2(-2 if i % 2 == 0 else 2, 3)
		t.tween_method(shift, rest, lift, 0.09)
		t.tween_method(shift, lift, rest, 0.09)
	t.tween_interval(0.07)


func _tail_up(t: Tween, at: Vector3) -> void:
	t.tween_callback(func():
		tail.position = at + Vector3.DOWN * _px(12)
		tail.show()
		tail.reset_physics_interpolation())
	t.tween_property(tail, "position", at, 0.14)


# ---------------------------------------------------------------- her first try

## She turns side on, drops her weight on Rook's knee and Rook gives a bit.
func lean() -> void:
	var r: Walker = draft.room.rook
	var pup: Sprite3D = draft.pup
	var t: Tween = draft._begin_gesture()
	var seat := r.position
	var against := seat + Vector3(0.38, 0, 0.08)
	t.tween_callback(_whole.bind("idle_down_0"))
	t.tween_property(pup, "position", against + Vector3(0.06, 0, 0), 0.16)
	t.tween_interval(0.3)
	t.tween_callback(_whole.bind("peek"))
	t.tween_property(pup, "position", against, 0.12)
	t.parallel().tween_property(pup, "rotation:z", deg_to_rad(11), 0.12)
	_noise(t, "bedding")
	t.tween_property(r, "position", seat + Vector3(-_px(4), 0, 0), 0.09)
	t.tween_interval(0.12)
	t.tween_property(r, "position", seat + Vector3(-_px(2), 0, 0), 0.2)
	_done(t, "lean")


## The machines have stopped. She sits up and listens.
func quiet() -> void:
	_whole("idle_down_0")


func into_basket() -> void:
	var r: Walker = draft.room.rook
	var pup: Sprite3D = draft.pup
	var t: Tween = draft._begin_gesture()
	var carry := func():
		var left := r.facing == "left" or (r.facing in ["up", "down"] and r.position.x < -1.9)
		pup.flip_h = left
		pup.position = r.position + _painted(Vector2(17, 46), left)
	_walk(t, BY_BED, clampf(r.position.distance_to(BY_BED) / 3.4, 0.05, 0.3), Vector3.LEFT)
	_rook(t, "lift", "left")
	t.tween_callback(_whole.bind("held", true))
	t.tween_property(pup, "position", BY_BED + _painted(LIFT - Vector2(0, 12), true), 0.16)
	t.tween_interval(0.12)
	_rook(t, "hold", "left")
	t.tween_callback(carry)
	t.tween_interval(0.14)
	_walk(t, BY_BASKET, 0.74, Vector3.RIGHT, carry)
	_rook(t, "lift", "right")
	t.tween_property(pup, "position", BASKET + Vector3(0, _px(6), 0), 0.16)
	t.tween_property(pup, "position", BASKET, 0.1)
	_noise(t, "bedding")
	t.tween_callback(_whole.bind("idle_down_0"))
	t.tween_interval(0.16)
	_rook(t, "", "")
	_done(t, "basket")


func out_again() -> void:
	var t: Tween = draft._begin_gesture()
	t.tween_callback(draft.room.rook.face_toward.bind(BED))
	bed_run(t)


func bed_run(t: Tween) -> void:
	var pup: Sprite3D = draft.pup
	t.tween_callback(_whole.bind("idle_right_0", true))
	var edge := Vector3(-1.5, 0, -0.5)
	draft._bound(t, pup.position, edge, clampf(pup.position.distance_to(edge) / 3.2, 0.25, 0.75))
	t.tween_method(func(w: float):
		pup.position = edge.lerp(BED, w) + Vector3.UP * sin(w * PI) * 0.2
	, 0.0, 1.0, 0.28)
	_noise(t, "bedding")
	t.tween_callback(_whole.bind("idle_down_0"))
	_done(t, "bed")


# ---------------------------------------------------------------- the blanket

## She pulls it over herself from the foot of the bed and turns round twice.
func burrow() -> void:
	var t: Tween = draft._begin_gesture()
	_noise(t, "bedding")
	t.tween_callback(func():
		_whole("sleep")
		blanket.position = FOLDED)
	t.tween_property(blanket, "position", HEAP + Vector3(0.15, 0.12, 0), 0.2).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_spread.bind("heap", HEAP + Vector3(0.15, 0.12, 0)))
	t.tween_property(blanket, "position", HEAP, 0.14).set_trans(Tween.TRANS_SINE)
	t.tween_callback(draft.pup.hide)
	_stir(t, 2)
	_tail_up(t, HEAP + Vector3(-0.33, 0.28, 0.07))
	t.tween_interval(0.25)
	_done(t, "burrow")


## A shiver and the tail stops. Rook hasn't noticed yet.
func _heard_wick() -> void:
	var t: Tween = draft._begin_gesture()
	t.tween_callback(func(): wagging = false)
	_stir(t, 1)


func show_tail() -> void:
	draft._close_up(Vector3(-1.75, 0.12, -0.55), 24, 12.5)
	var t: Tween = draft._begin_gesture()
	t.tween_callback(func(): wagging = true)
	_heard["wick"] = _heard_wick
	_done(t, "tail")


func ears() -> void:
	_heard.clear()
	var t: Tween = draft._begin_gesture()
	var pup: Sprite3D = draft.pup
	t.tween_callback(func(): wagging = false)
	t.tween_property(tail, "position:y", HEAP.y, 0.12)
	t.tween_callback(tail.hide)
	_noise(t, "bedding")
	_stir(t, 2)
	t.tween_callback(func():
		pup.position = HEAP + Vector3(0.12, 0.24, -0.02)
		pup.reset_physics_interpolation())
	t.tween_method(_peep, 0.0, float(EARS), 0.14)
	t.tween_interval(0.42)
	t.tween_method(_peep, float(EARS), float(FACE), 0.1)
	t.tween_callback(func(): _heard["Wick?"] = _called)
	_done(t, "ears")


## Her own name, once. She shoots up out of it.
func _called() -> void:
	var t: Tween = draft._begin_gesture()
	var pup: Sprite3D = draft.pup
	var at := pup.position.y
	t.tween_property(pup, "position:y", at + _px(5), 0.07)
	t.tween_property(pup, "position:y", at, 0.09)
	_stir(t, 1)


## Still wearing it. One paw out for Rook and no mattress underneath. The
## blanket goes first and she lands in it.
func falls() -> void:
	_heard.clear()
	var t: Tween = draft._begin_gesture()
	var pup: Sprite3D = draft.pup
	var edge := Vector3(-2.05, BED.y, -0.8)
	t.tween_callback(func():
		_whole("idle_right_0")
		pup.position = BED
		_spread("cape", BED)
		# The flame is on its own layer outside the wool. Keep the face and
		# paws in place while cropping the second flame from the profile.
		pup.region_enabled = true
		pup.region_rect = Rect2(20, 0, 44, 64)
		pup.offset.x = 10
		worn = true
		tail.show()
		_follow()
		for s: Node3D in [pup, blanket, tail]:
			s.reset_physics_interpolation())
	_noise(t, "paw")
	t.tween_method(func(w: float):
		pup.position = BED.lerp(edge, w) + Vector3.UP * absf(sin(w * PI * 3.0)) * _px(4)
	, 0.0, 1.0, 0.5)
	t.tween_callback(draft._frame.bind(pup, "paw"))
	_rook(t, "offer", "left")
	_to(t, REACHING, true, 37.0, 0.1)
	t.tween_interval(0.2)
	# The blanket slips off first. She tips over into it while reaching.
	t.tween_callback(func():
		worn = false
		_whole("paw")
		tail.hide())
	t.tween_property(blanket, "position", LANDING, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_method(func(w: float):
		pup.rotation.z = -PI * 0.5 * smoothstep(0.0, 1.0, w)
		pup.position = edge.lerp(LANDING, w) + Vector3.UP * sin(w * PI) * 0.14
		pup.position.y = maxf(pup.position.y, _px(6))
	, 0.0, 1.0, 0.32)
	t.parallel().tween_callback(_spread.bind("pile", LANDING)).set_delay(0.24)
	t.tween_callback(func():
		pup.hide()
		draft._shake = 1.4)
	_noise(t, "timber")
	_noise(t, "bedding")
	_stir(t, 1)
	t.tween_callback(func(): draft._shake = 0.0)
	t.tween_interval(0.25)
	_tail_up(t, LANDING + Vector3(-0.22, 0.23, 0))
	t.tween_callback(func(): wagging = true)
	_done(t, "falls")


## The heap looks at Rook.
func found() -> void:
	var t: Tween = draft._begin_gesture()
	var pup: Sprite3D = draft.pup
	_noise(t, "bedding")
	_stir(t, 1)
	t.tween_callback(func():
		pup.position = LANDING + Vector3(0.14, 0.2, -0.02)
		pup.reset_physics_interpolation())
	t.tween_method(_peep, 0.0, float(FACE), 0.14)
	_rook(t, "phone_sit", "left")
	_to(t, SEATED, true, 62.0, 0.1)
	t.tween_interval(0.2)
	_done(t, "found")


# ---------------------------------------------------------------- the telephone

func _to(t: Tween, hold: Vector2, left: bool, tilt: float, time: float) -> void:
	# The raised hand is on the far side. Let the fingers cover the grip.
	t.tween_property(self, "grip", _painted(hold, left, -0.07), time).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(receiver, "rotation:z", deg_to_rad(tilt if left else 180.0 - tilt), time)
	t.tween_callback(_settle_phone)


func _settle_phone() -> void:
	_follow()
	if draft._skipping:
		receiver.reset_physics_interpolation()
	if draft.auto and draft.room.rook.pose in ["phone", "phone_sit"]:
		var rook: Walker = draft.room.rook
		var seated := rook.pose == "phone_sit"
		var expected := _painted(SEATED if seated else STANDING, seated, -0.07)
		if (rook._sprite.texture.resource_path != draft.YOUNG + "/pose_" + rook.pose + ".png"
				or rook._sprite.flip_h != seated or not off_hook
				or not receiver.position.is_equal_approx(rook.position + expected)):
			push_error("Receiver missed Rook's " + rook.pose + " pose")


## Off the hook, tucked under one ear, and as far as the cord will go.
func phone() -> void:
	var r: Walker = draft.room.rook
	var t: Tween = draft._begin_gesture()
	_walk(t, AT_PHONE, clampf(r.position.distance_to(AT_PHONE) / 3.2, 0.06, 0.4), Vector3.RIGHT)
	_rook(t, "hold", "right")
	t.tween_interval(0.16)
	t.tween_callback(func():
		grip = HOOK - r.position
		off_hook = true)
	_noise(t, "timber")
	_to(t, HAND, false, 30.0, 0.14)
	_rook(t, "phone", "right")
	_to(t, STANDING, false, 66.0, 0.18)
	# It rings at Ada's end once it's at Rook's ear.
	_noise(t, "ring")
	t.tween_interval(0.36)
	t.tween_callback(draft._close_up.bind(Vector3(-1.45, 0.05, -0.45), 24, 14.5))
	t.tween_callback(func():
		draft._pose(r, "", "")
		grip = _painted(WALKING, true, -0.07)
		receiver.rotation.z = deg_to_rad(66.0)
		receiver.reset_physics_interpolation())
	_walk(t, CALL, 1.3, Vector3.LEFT)
	_rook(t, "phone_sit", "left")
	_to(t, SEATED, true, 62.0, 0.1)
	_done(t, "phone")


# ---------------------------------------------------------------- lights out

## Rook has the edge of the mattress. Keep the puppy and flame separate.
func night() -> void:
	var pup: Sprite3D = draft.pup
	wagging = false
	off_hook = false
	tail.hide()
	_whole("sleep")
	draft.room.rook.hide()
	_spread("cover", Vector3(-2.56, 0.70, -0.93))
	# High enough that the blanket doesn't hide her flame.
	pup.position = Vector3(-2.52, 0.97, -1.1)
	# Her curled tail is lower than in the standing frame. Let the warm
	# spill reach the pillow once the table lamp goes out.
	var flame := pup.get_node("TailLight") as OmniLight3D
	flame.position = Vector3(-_px(17), _px(10), 0.26)
	flame.omni_range = 1.45
	flame.light_energy = 0.65
	var sleeper: Sprite3D = draft._doll("Sleeper", draft.YOUNG, Vector3(-3.02, 0.65, -1.23), "pose_sleep")
	_follow()
	if draft.auto and (not receiver.position.is_equal_approx(HOOK) or not sleeper.is_visible_in_tree()):
		push_error("Rook must be in bed and the phone on its hook at lights out")
	for s: Node3D in [sleeper, pup, blanket, receiver]:
		s.reset_physics_interpolation()
