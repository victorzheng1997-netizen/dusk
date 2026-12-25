extends Node
## The kitchen and bus stop are fresh instances of the present-day maps.
## The memory never changes a shared environment, a door or a party member.
##
## Story beats arrive as `@pose memory <beat>`. Each one owns a single tween.
## A quick confirm runs the last beat to its end before the next begins, so
## the actors always start from the place the words expect.

const YOUNG := "res://art/world/chars/young_rook"
const ADA := "res://art/world/chars/ada"
const PUP := "res://art/world/chars/puppy_wick"
const DAY_WINDOW := "res://art/world/props/day_window.png"
const BASKET := "res://art/world/props/wicker_basket.png"
const BASKET_FRONT := "res://art/world/props/wicker_front.png"
const BUS := preload("res://art/world/props/chapel_bus.png")
const FOOT_PX := 8
# Candle centres measured from the middle of the puppy's foot line, y up.
const PUP_FLAME := {
	"idle_down_0": Vector2(-14, 20),
	"idle_right_0": Vector2(-16, 21),
	"peek": Vector2(-13, 16),
	"paw": Vector2(-18, 20),
	"held": Vector2(-18, 19),
	"sleep": Vector2(-17, 10),
}

## The kitchen flight, from the bottom tread (game/tools/build_interior.gd).
const STAIR_FOOT := Vector3(5.0, 0.263, 0.31)
const STAIR_STEP := Vector3(0, 0.23, -0.32)
const STAIR_TOP := 10
## High enough to clear her own portrait, low enough to stay in frame.
const ADA_TREAD := 4

# Marks on the cobbles. Hands meet the basket from either side.
const BASKET_X := 0.72
## Puts the actors' hands over the puppy and behind the basket's near rim.
const BASKET_Z := -0.045
const ADA_NEAR := 1.27
const ADA_BACK := 1.85
## Feet on the folded blanket, in painted pixels above the cobbles. The
## ribbon clears the near rim and the paws stay behind it.
const NEST := 19.0
## Inside the bus. Far above the hill, where the same sun still reaches.
const RIDE := Vector3(0, 60, 0)
const RIDE_BASKET := 0.875

var ada: Sprite3D
var pup: Sprite3D
var basket: Node3D
var flame: OmniLight3D
var ride: Node3D
var beat := ""
## The feed, while it's still to come or playing.
var feed: Node

var _tween: Tween
var _climb: Tween
var _landing := false
var _shade: ColorRect
var _sway: Tween

@onready var room: Harbour = get_parent()
@onready var rook: Walker = room.rook
@onready var rig: CameraRig = room.get_node("CameraRig")


func _ready() -> void:
	if room.map_id == "cottage" and not Game.state.has_flag(LongOpening.FED):
		# Before dawn the kitchen has its own light, cast and triggers.
		feed = load("res://prologue/feed_in_game.gd").new()
		feed.name = "Feed"
		room.add_child(feed)
		return
	room.wick.hide()
	room.wick.set_physics_process(false)
	rook.use_frames(YOUNG)
	rook.get_node("Fill").light_energy = 0.8
	room.dialogue.request_pose.connect(_on_pose)
	room.dialogue.beat_finished.connect(land)
	var world := room.get_node("Environment") as WorldEnvironment
	world.environment = world.environment.duplicate()
	# Night needs a heavy bloom. In daylight it only washes out the ink.
	world.environment.glow_intensity = 0.3
	var rect := room.get_node("Grade/Rect") as ColorRect
	rect.material = rect.material.duplicate()
	rect.material.set_shader_parameter("vignette", 0.1)
	rect.material.set_shader_parameter("split_tone", 0.1)
	rect.material.set_shader_parameter("contrast", 1.12)
	if room.map_id == "cottage":
		_kitchen(world.environment)
	else:
		_bus_stop(world.environment)


func _kitchen(air: Environment) -> void:
	# Rook has Ada's boots on, and nobody has moved the suitcase.
	room.get_node("World/Boots").hide()
	var case := WorldScale.sprite(load("res://art/world/props/case_upright.png"))
	case.name = "Case"
	case.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	case.offset.y -= FOOT_PX
	case.position = Vector3(0.95, 0, 2.95)
	room.add_child(case)
	air.ambient_light_color = Color("#E1D9D6")
	air.ambient_light_energy = 1.32
	# Begin halfway across the kitchen, looking up to Ada on the stairs.
	# Keep Rook above the dialogue panel by the table and the front door.
	if not Game.state.has_position() or not Game.state.has_flag("morning_began"):
		rook.position = Vector3(0, 0, 0.25)
		rook.face_toward(Vector3(5, 0, -1))
		rook.reset_physics_interpolation()
	rig.limits_z = Vector2(-1.55, 2.45)
	rig.look_ahead_z = -0.58
	rig.position = rig._goal()
	rig.reset_physics_interpolation()
	for spot in room.triggers():
		var label: String = "morning_bus" if spot.dlg_label == "go_out" else "morning_" + spot.dlg_label
		# Nine years ago, some things have no story yet.
		if not Game.story.has(label):
			spot.free()
			continue
		spot.dlg_label = label
	for lamp in ["DeskLight", "TeaLight", "StairLight"]:
		room.get_node("Lights/" + lamp).hide()
	for window in ["WestWindow", "EastWindow"]:
		var pane := room.get_node("World/" + window) as Sprite3D
		pane.texture = load(DAY_WINDOW)
		# The night view is a shader on the pane; daylight is the texture alone.
		pane.material_override = null
		pane.modulate = Color(1.65, 1.54, 1.32)
		var light := room.get_node("Lights/" + window) as OmniLight3D
		light.light_color = Color("#FFE9BE")
		light.light_energy = 3.4
		light.omni_range = 6.0
		# A patch of morning on the boards below each window.
		var sun := SpotLight3D.new()
		sun.name = "Sun"
		sun.light_color = Color("#FFDFA0")
		sun.light_energy = 12.0
		sun.light_specular = 0.0
		sun.spot_range = 9.0
		sun.spot_angle = 16.0
		sun.spot_attenuation = 0.4
		light.add_child(sun)
		sun.look_at_from_position(light.global_position + Vector3(-0.5, 2.1, -0.4), Vector3(light.global_position.x + 0.75, 0, 0.1))
	# Ada has come halfway down to talk. She's keeping Rook off the stairs
	# until the puppy is ready, and goes back up for her.
	if not Game.state.has_flag("packed_ticket"):
		ada = _actor("Ada", ADA)
		ada.position = _tread(ADA_TREAD)
		ada.reset_physics_interpolation()
		rook.moved.connect(_watch)
		_watch(rook.position)
	room.dialogue.closed.connect(func(_label):
		rook.pose_facing = ""
		rook.set_pose("")
		if ada and not _climb and Game.state.has_flag("packed_ticket"):
			_go_up()
	)


func _tread(i: int) -> Vector3:
	return STAIR_FOOT + STAIR_STEP * i


## Ada keeps her eyes on Rook around the kitchen.
func _watch(at: Vector3) -> void:
	var aside := at.x - ada.position.x
	var frame := "idle_down_0" if absf(aside) < 1.2 else "idle_right_0"
	if ada.get_meta("frame", "") != frame or ada.flip_h != (aside < -1.2):
		_look(ada, frame, aside < -1.2)


## One tread a stride, up past the top of the frame.
func _go_up() -> void:
	rook.moved.disconnect(_watch)
	_climb = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_climb.tween_callback(_look.bind(ada, "idle_up_0"))
	_climb.tween_interval(0.12)
	for i in range(ADA_TREAD + 1, STAIR_TOP + 1):
		# Each foot lands on its own tread.
		var stride := 0 if i % 2 else 2
		_climb.tween_callback(_look.bind(ada, "walk_up_%d" % stride))
		_climb.tween_property(ada, "position", _tread(i), 0.16).set_trans(Tween.TRANS_SINE)
		_climb.tween_callback(_noise.bind("step_wood"))
		_climb.tween_callback(_look.bind(ada, "walk_up_%d" % (stride + 1)))
		_climb.tween_interval(0.1)
	_climb.tween_callback(ada.hide)


func _bus_stop(air: Environment) -> void:
	air.background_color = Color("#A9C6D2")
	air.ambient_light_color = Color("#E4ECE8")
	air.ambient_light_energy = 1.05
	air.fog_enabled = false
	air.volumetric_fog_enabled = false
	# A clear morning: only the leaves still move. No mist, and nine years
	# before the funeral no candle or lamp to draw embers and moths.
	for drift: Node3D in room.get_node("Air").get_children():
		drift.visible = drift.name.ends_with("Leaves")
	# Damp stone stays, but nothing lit is there to shine in it.
	for id in ["Lane", "Walk", "Path"]:
		var wet := room.get_node("World/" + id) as MeshInstance3D
		wet.material_override = wet.material_override.duplicate()
		wet.material_override.set_shader_parameter("strength", 0.0)
	# Nine years before the funeral nobody has lit a candle here.
	for light: Light3D in room.get_node("Lights").get_children():
		light.visible = light.name == "Moon"
	for id in ["Flat", "Moon", "Clouds"]:
		rig.get_node("Camera/Sky/" + id).hide()
	var sun := room.get_node("Lights/Moon") as DirectionalLight3D
	sun.light_color = Color("#FFEBC8")
	sun.light_energy = 2.0
	for id in ["Bus", "Post-1", "Post1"]:
		var lit := room.get_node("World/" + id) as Sprite3D
		lit.material_override = lit.material_override.duplicate()
		lit.material_override.set_shader_parameter("self_glow", 0.0)
		lit.material_override.set_shader_parameter("glow_energy", 0.0)
	for id in ["Ada", "Wreath", "ForAda", "East", "West", "Welcome-1", "Welcome1"]:
		room.get_node("World/" + id).hide()

	# Story beats place everyone by hand, a pixel at a time.
	rook.set_physics_process(false)
	rook.face_toward(rook.position + Vector3.RIGHT)
	ada = _actor("Ada", ADA)
	basket = Node3D.new()
	basket.name = "Basket"
	add_child(basket)
	_shadow(basket)
	for part in [["Back", BASKET, 0.0], ["Front", BASKET_FRONT, 0.06]]:
		var side := WorldScale.sprite(load(part[1]))
		side.name = part[0]
		# The rig only pitches. Without the billboard the basket can tip.
		side.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		side.position.z = part[2]
		basket.add_child(side)
	pup = _actor("Puppy", PUP, basket)
	pup.material_override.set_shader_parameter("candle_energy", 0.45)
	flame = tail_light("Flame", 0.3, 0.9)
	pup.add_child(flame)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color("#100F1A")
	_shade.modulate.a = 0.0
	var curtain := CanvasLayer.new()
	curtain.layer = 6  # Above the grade, below the words.
	curtain.add_child(_shade)
	add_child(curtain)

	# Ada arrives with the basket still in both hands.
	ada.position = rook.position + Vector3(ADA_NEAR, 0, 0)
	_look(ada, "bend", true)
	basket.position = rook.position + Vector3(BASKET_X, 0.3, BASKET_Z)
	_nest("sleep", 3)
	rig.cut_story(_stage(0.62), 19, 19.5)
	room.dialogue.request_sound.disconnect(room.acting.sound)
	room.dialogue.request_sound.connect(_cue)


static func painted_actor(id: String, dir: String, initial := "idle_down_0") -> Sprite3D:
	var tex: Texture2D = load(dir + "/" + initial + ".png")
	var s := WorldScale.sprite(tex)
	s.name = id
	s.offset.y -= FOOT_PX
	s.layers = 1 | Walker.CHAR_LAYER
	s.material_override = Walker.actor_material(tex, dir == PUP)
	s.set_meta("dir", dir)
	return s


func _actor(id: String, dir: String, parent: Node = self) -> Sprite3D:
	var s := painted_actor(id, dir)
	parent.add_child(s)
	if id == "Ada":
		_shadow(s)
	return s


func _shadow(under: Node3D) -> void:
	var shadow := rook.get_node("Shadow").duplicate() as Node3D
	under.add_child(shadow)


## Show a painted frame, named without its `pose_`. Frames face right.
static func show_frame(who: Sprite3D, frame: String, left := false) -> void:
	var path := "%s/%s.png" % [who.get_meta("dir"), frame if frame.begins_with("idle") or frame.begins_with("walk") else "pose_" + frame]
	var tex: Texture2D = load(path)
	who.texture = tex
	who.flip_h = left
	who.set_meta("frame", frame)
	if who.material_override:
		who.material_override.set_shader_parameter("tex", tex)


func _look(who: Sprite3D, frame: String, left := false) -> void:
	show_frame(who, frame, left)
	if who == pup and flame:
		flame.position = puppy_light(frame, left)


static func tail_light(id: String, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = id
	light.light_color = Color("#F8C786")
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.0
	light.position = puppy_light("idle_down_0", false)
	return light


static func puppy_light(frame: String, left: bool) -> Vector3:
	var tip: Vector2 = PUP_FLAME[frame]
	return Vector3(WorldScale.px(-tip.x if left else tip.x), WorldScale.px(tip.y), 0.1)


func _rook(frame: String, left := false) -> void:
	rook.pose_facing = "left" if left else "right"
	rook.set_pose(frame)


## The puppy between the two halves of the basket, feet on the blanket.
func _nest(frame: String, height := NEST, left := false) -> void:
	_look(pup, frame, left)
	pup.position = Vector3(0, WorldScale.px(height), 0.03)


func _stage(x: float) -> Vector3:
	return rook.position + Vector3(x, 0.08, 0.08)


## Where a painted point of Rook's right-facing frame sits inside the basket.
func _hand(x: float, y: float) -> Vector3:
	return rook.position + Vector3(WorldScale.px(x), WorldScale.px(y), 0.12) - basket.position


func _on_pose(actor: String, pose: String) -> void:
	if actor == "memory":
		play(pose)
	elif actor == "draft":
		# Three gestures only the longer goodbye asks for.
		match pose:
			"show_tickets": _rook("ticket")
			"reach_in": _rook("reach")
			"paw_up": _nest("paw", NEST, true)


func _cue(cue: String) -> void:
	if cue == "bus_memory":
		room.get_node("HarbourSound").play_cue(cue)
		play("departure")
	elif cue == "two_taps":
		play("taps")
	else:
		room.get_node("HarbourSound").play_cue(cue)


func _noise(cue: String) -> void:
	if not _landing:
		room.get_node("HarbourSound").play_cue(cue)


## Finish the current gesture at once. Never leaves a prop in mid-air.
func land() -> void:
	if _tween and _tween.is_valid() and _tween.is_running():
		_landing = true
		_tween.custom_step(60.0)
		_landing = false
		for node: Node3D in [ada, basket, pup]:
			if node:
				node.reset_physics_interpolation()


func play(next: String) -> void:
	land()
	beat = next
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var t := _tween
	if room.map_id == "cottage":
		_kitchen_beat(t, next)
	else:
		_stop_beat(t, next)
	t.tween_interval(0.01)


func _kitchen_beat(t: Tween, next: String) -> void:
	match next:
		"receipt":
			_rook("ticket")
		"read", "found":
			# Both are on a table top. Rook steps up to the edge beside the
			# paper or the teapot, then stands to it with both hands.
			var item := room.get_node("World/" + ("Letter" if next == "read" else "Tea")) as Node3D
			var table := room.get_node("World/%s/Body/Shape" % ("DeskBody" if next == "read" else "KitchenTableBody")) as CollisionShape3D
			var left := rook.position.x > item.position.x
			rook.step_to(t, Walker.beside_table(table, item.position.x, rook.position))
			t.tween_callback(_rook.bind("table", left))
			if next == "found":
				t.tween_interval(0.42)
				t.tween_callback(_rook.bind("ticket", left))
		"pocket":
			rook.pose_facing = ""
			rook.set_pose("")


func _stop_beat(t: Tween, next: String) -> void:
	match next:
		"set_down":
			t.tween_interval(0.2)
			t.tween_property(basket, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(flame, "light_energy", 0.05, 0.16)
			t.tween_property(flame, "light_energy", 0.3, 0.3)
			t.tween_callback(_look.bind(ada, "tie", true))
		"ears":
			_look(ada, "tie", true)
			_nest("peek", 4)
			rig.frame_story(_stage(0.62), 19, 15.5)
			t.tween_property(pup, "position:y", WorldScale.px(NEST), 0.3).set_trans(Tween.TRANS_SINE)
			t.tween_interval(0.2)
			t.tween_callback(_look.bind(pup, "idle_down_0"))
			t.tween_property(pup, "position:y", WorldScale.px(NEST + 3), 0.08)
			t.tween_property(pup, "position:y", WorldScale.px(NEST), 0.1)
			# One last pull on the long end, then both hands away.
			_frames(t, ada, [["bend", 0.2], ["tie", 0.3], ["bend", 0.16], ["idle_right_0", 0.1]])
		"boot":
			_rook("reach")
			_nest("idle_right_0", NEST, true)
		"smooth":
			_frames(t, ada, [["bend", 0.14], ["tie", 0.1]])
			var thumb := ada.position.x
			t.tween_property(ada, "position:x", thumb + WorldScale.px(3), 0.3).set_trans(Tween.TRANS_SINE)
			t.tween_property(ada, "position:x", thumb, 0.2)
		"lift":
			# Let Rook meet the puppy before Ada gets the camera out.
			room.dialogue.show_listener(DialogueBox.PUPPY, "happy")
			_look(ada, "idle_right_0", true)
			rig.frame_story(_stage(0.74) + Vector3(0, 0.1, 0), 19, 14.5)
			_rook("lift")
			_look(pup, "held", true)
			t.tween_property(pup, "position", _hand(31, 36), 0.24).set_trans(Tween.TRANS_SINE)
			t.tween_callback(_rook.bind("hold"))
			t.tween_property(pup, "position", _hand(28, 56), 0.2).set_trans(Tween.TRANS_SINE)
		"camera":
			_step(t, ada, rook.position.x + ADA_BACK)
			t.tween_callback(_look.bind(ada, "camera", true))
		"photograph":
			t.tween_interval(0.45)
			t.tween_callback(_noise.bind("confirm"))  # Mechanical click of Ada's shutter.
			t.tween_callback(func(): _shade.color = Color("#F3E5CC"))
			t.tween_property(_shade, "modulate:a", 0.55, 0.035)
			t.tween_property(_shade, "modulate:a", 0.0, 0.28)
			t.tween_callback(func(): _shade.color = Color("#100F1A"))
		"ask":
			# Keep all three faces to the left of the answers.
			rig.frame_story(_stage(2.2), 19, 16)
			_rook("lift")
			_look(ada, "idle_right_0", true)
			t.tween_property(pup, "position", _hand(31, 36), 0.16)
			t.tween_callback(func(): _look(pup, "idle_right_0", true))
			t.tween_property(pup, "position", Vector3(0, WorldScale.px(NEST), 0.03), 0.22).set_trans(Tween.TRANS_SINE)
			t.tween_callback(_rook.bind(""))
			_step(t, ada, rook.position.x + ADA_NEAR)
		"kettle":
			_two_shot()
			_frames(t, ada, [["idle_down_0", 0.5], ["idle_right_0", 0.1]])
		"kettle_out":
			rook.pose_facing = "down"
			rook.set_pose("")
			_nest("idle_right_0", NEST, true)
		"four":
			_two_shot()
			_nest("paw", NEST, true)
		"tip":
			room.dialogue.show_listener(DialogueBox.PUPPY, "eager")
			# The near rim goes over first. Rook gets a shin there in time.
			_nest("paw", NEST, true)
			var rest := basket.position.x
			t.tween_property(basket, "rotation:z", 0.24, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(basket, "position:x", rest - 0.12, 0.2)
			t.tween_callback(_rook.bind("reach"))
			t.tween_interval(0.3)
			t.tween_property(basket, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(basket, "position:x", rest, 0.3)
			t.tween_callback(func(): _nest("idle_down_0"))
		"fuss":
			_two_shot()
			_nest("idle_down_0")
			_frames(t, ada, [["tie", 0.28], ["bend", 0.2], ["tie", 0.24], ["bend", 0.2], ["tie", 0.1]])
		"joke":
			_frames(t, ada, [["idle_down_0", 0.62], ["idle_right_0", 0.1]])
		"money":
			_two_shot()
			_rook("")
			_look(ada, "idle_right_0", true)
			_nest("idle_down_0")
		"tickets":
			rig.frame_story(_stage(0.3), 19, 17)
			_rook("", true)
			t.tween_interval(0.14)
			t.tween_callback(_rook.bind("ticket", true))
		"teach":
			_two_shot()
			_rook("")
			_look(ada, "bend", true)
			_nest("peek")
		"tried":
			_frames(t, ada, [["idle_down_0", 0.1]])
		"departure":
			_depart(t)
		"paw":
			_rook("offer")
			_nest("paw", NEST, true)
			t.tween_interval(0.3)
			t.tween_property(pup, "position", Vector3(-0.07, WorldScale.px(NEST + 4), 0.03), 0.12)
			t.tween_property(pup, "position:y", WorldScale.px(NEST), 0.1)
		"taps":
			_taps(t)
		"sleep":
			_rook("tap")
			_look(pup, "sleep", true)
			pup.position = _hand(20, 27)
		"years":
			_years(t)


func _two_shot() -> void:
	rig.frame_story(_stage(0.66), 19, 15.5)


func _frames(t: Tween, who: Sprite3D, frames: Array) -> void:
	for f in frames:
		t.tween_callback(_look.bind(who, f[0], f[0] != "idle_down_0"))
		t.tween_interval(f[1])


## Two short steps, facing Rook the whole way. Backing off runs the walk in reverse.
func _step(t: Tween, who: Sprite3D, x: float) -> void:
	var from := who.position.x
	for i in 4:
		t.tween_callback(_look.bind(who, "walk_right_%d" % (3 - i if x > from else i), true))
		t.tween_property(who, "position:x", lerpf(from, x, 0.25 * (i + 1)), 0.11)
	t.tween_callback(_look.bind(who, "idle_right_0", true))


## Ada waves from the kerb while the bus goes. Then join the two inside.
func _depart(t: Tween) -> void:
	var bus := room.get_node("World/Bus") as Sprite3D
	t.tween_property(_shade, "modulate:a", 1.0, 0.2)
	t.tween_callback(func():
		rook.hide()
		basket.hide()
		_look(ada, "wave", true)
		rig.cut_story(ada.position + Vector3(-0.9, 0.2, 0.1), 19, 19)
		_noise("bus")
	)
	t.tween_property(_shade, "modulate:a", 0.0, 0.22)
	t.tween_property(bus, "position:x", -23.0, 2.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_shade, "modulate:a", 1.0, 0.24)
	t.tween_callback(_board)
	t.tween_property(_shade, "modulate:a", 0.0, 0.3)
	t.tween_property(pup, "position:y", WorldScale.px(NEST), 0.36).set_trans(Tween.TRANS_SINE)


func _board() -> void:
	room.dialogue.show_listener(DialogueBox.PUPPY, "curious")
	if not ride:
		_build_ride()
	rook.position = RIDE
	rook.show()
	_rook("")
	rook.reset_physics_interpolation()
	basket.position = RIDE + Vector3(RIDE_BASKET, 0, BASKET_Z)
	basket.show()
	basket.reset_physics_interpolation()
	_nest("peek", 3)
	pup.reset_physics_interpolation()
	# Leave room for the two answers on the right.
	rig.cut_story(_stage(1.75), 19, 16)


func _taps(t: Tween) -> void:
	rig.frame_story(_stage(0.5), 19, 14.5)
	_nest("idle_right_0", NEST, true)
	_rook("offer")
	t.tween_interval(0.12)
	t.tween_callback(_noise.bind("two_taps"))
	# The second knock in the recording lands 211 ms after the first.
	for i in 2:
		t.tween_callback(_rook.bind("tap"))
		t.tween_interval(0.1055)
		t.tween_callback(_rook.bind("offer"))
		t.tween_interval(0.1055)
	t.tween_callback(_rook.bind("lift"))
	t.tween_callback(func(): _look(pup, "held", true))
	var from := Vector3(0, WorldScale.px(NEST), 0.03)
	var to := _hand(31, 36)
	t.tween_method(func(w: float):
		pup.position = from.lerp(to, w) + Vector3.UP * sin(w * PI) * 0.2
	, 0.0, 1.0, 0.32)


## The same seat and the same knee, nine years apart.
func _years(t: Tween) -> void:
	t.tween_property(_shade, "modulate:a", 1.0, 0.26)
	t.tween_callback(func():
		basket.hide()
		rook.use_frames("res://art/world/chars/rook")
		_rook("kneel")
		var wick := room.wick
		wick.position = RIDE + Vector3(0.95, 0, 0.06)
		wick.facing = "left"
		wick.set_pose("sit")
		wick.show()
		wick.reset_physics_interpolation()
		var air := (room.get_node("Environment") as WorldEnvironment).environment
		air.ambient_light_color = Color("#828FAE")
		air.ambient_light_energy = 0.8
		var sun := room.get_node("Lights/Moon") as DirectionalLight3D
		sun.light_color = Color("#9DB4D8")
		sun.light_energy = 0.4
		for panel: Sprite3D in ride.get_node("Wall").get_children():
			panel.modulate = Color(0.62, 0.62, 0.86)
			if panel.material_override:
				panel.material_override.set_shader_parameter("night", true)
		ride.get_node("Daylight").hide()
		ride.get_node("Lamp").show()
	)
	t.tween_property(_shade, "modulate:a", 0.0, 0.32)


## The bus from the aisle, made of its own painted panels.
func _build_ride() -> void:
	ride = Node3D.new()
	ride.name = "Ride"
	ride.position = RIDE
	add_child(ride)
	var wall := Node3D.new()
	wall.name = "Wall"
	wall.position = Vector3(0.6, 0, -0.75)
	ride.add_child(wall)
	# Five windows, twice over, above the long green panel.
	for i in 3:
		_panel(wall, Rect2(155, 26, 288, 96), Vector3((i - 1) * 4.5, 0.75, 0))
	for i in 5:
		_panel(wall, Rect2(160, 122, 192, 48), Vector3((i - 2) * 3.0, 0, 0))
	var floorboards := _box(Vector3(14, 0.1, 9), Vector3(0.6, -0.05, 3.5))
	floorboards.name = "Floor"
	# Dark varnished rails distinguish the seats from the pale floor.
	for x in [-1.5, 2.9]:
		_trim(Vector3(1.32, 0.07, 0.13), Vector3(x, 1.1, -0.68))
		_trim(Vector3(1.29, 0.10, 0.06), Vector3(x, 0.41, -0.21))
		for side in [-1, 1]:
			_trim(Vector3(0.07, 0.68, 0.09), Vector3(x + side * 0.6, 0.77, -0.61))
		_box(Vector3(1.25, 0.1, 0.48), Vector3(x, 0.44, -0.46))
		_box(Vector3(1.25, 0.62, 0.08), Vector3(x, 0.78, -0.68))
		for leg in [-0.52, 0.52]:
			_box(Vector3(0.08, 0.4, 0.4), Vector3(x + leg, 0.2, -0.46))
	# Opposite row, just inside the bottom corners of the aisle view.
	for x in [-1.82, 3.65]:
		_trim(Vector3(1.58, 0.84, 0.16), Vector3(x, 0.48, 4.56))
		_trim(Vector3(1.68, 0.09, 0.22), Vector3(x, 0.92, 4.56))
	# Morning passes over the seats as the road turns.
	var light := OmniLight3D.new()
	light.name = "Daylight"
	light.light_color = Color("#FFDFA0")
	light.light_energy = 0.8
	light.omni_range = 4.0
	light.light_specular = 0.0
	light.position = Vector3(-2.5, 1.7, 0.4)
	ride.add_child(light)
	var lamp := light.duplicate() as OmniLight3D
	lamp.name = "Lamp"
	lamp.position = Vector3(0.5, 2.0, 0.7)
	lamp.light_energy = 1.1
	lamp.hide()
	ride.add_child(lamp)
	_sway = create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_sway.tween_property(light, "position:x", 3.5, 2.6).from(-2.5)
	_sway.parallel().tween_property(wall, "position:y", WorldScale.px(1), 0.2).set_delay(0.7)
	_sway.parallel().tween_property(wall, "position:y", 0.0, 0.2).set_delay(1.1)


func _panel(wall: Node3D, part: Rect2, at: Vector3) -> void:
	var s := WorldScale.sprite(BUS)
	s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	s.region_enabled = true
	s.region_rect = part
	s.offset = Vector2(0, part.size.y * 0.5)
	s.position = at
	# Keep the view continuous across the three sections of coachwork.
	if at.y > 0:
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://world/shaders/bus_glass.gdshader")
		glass.set_shader_parameter("body", BUS)
		glass.set_shader_parameter("roofs", preload("res://art/world/backdrops/hill_roofs.png"))
		glass.set_shader_parameter("tree", preload("res://art/world/backdrops/tree_a.png"))
		glass.set_shader_parameter("offset_px", at.x * WorldScale.TEXELS_PER_METRE)
		s.material_override = glass
	wall.add_child(s)


func _trim(size: Vector3, at: Vector3) -> void:
	var wood := _box(size, at)
	var mat := WorldScale.block_material(preload("res://art/world/textures/step_tread.png"))
	mat.albedo_color = Color("#AD8065")
	wood.material_override = mat


func _box(size: Vector3, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.material_override = WorldScale.block_material(preload("res://art/world/textures/planks.png"))
	box.position = at
	ride.add_child(box)
	return box


func arrive() -> void:
	if feed:
		await feed.play()
		MapPassage.cross(room, "eight_oclock")
		return
	if room.map_id == "cottage":
		if not Game.state.has_flag("morning_began"):
			await room.play_scene("before_we_left")
		return
	await room.dialogue.run("morning_goodbye")
	MapPassage.cross(room, "morning_bus")
