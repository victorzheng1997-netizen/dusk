extends Sprite3D
## Pip, Kit's otter. Set dressing with manners: no body, no talk prompt. He
## sits on the open side of Kit, and bounds round her when Rook or Wick
## comes to stand where he is.

const FRAMES := {
	"": preload("res://art/world/chars/pip/idle_right_0.png"),
	"show": preload("res://art/world/chars/pip/pose_show.png"),
	"hide": preload("res://art/world/chars/pip/pose_hide.png"),
}
const FOOT_INSET_PX := 8
## Feet, from Kit's. East is the clear patch of cobbles by the lobster pots.
const EAST := Vector3(0.7, 0, 0.05)
const WEST := Vector3(-0.7, 0, 0.05)
## The far side of Kit, so a bound never crosses her face.
const BEHIND_Z := -0.4
const BOUND_TIME := 0.5
const NOTICE := 3.5
## Uneven gaps between glances, in seconds. A glance lasts GLANCE.
const RESTS := [5.2, 7.9, 4.3, 6.6]
const GLANCE := 1.3

var pose := ""
## Where his feet belong. `position` also carries the frame's empty rows.
var spot := EAST
var _feet := EAST
var _lift := 0.0
var _lighting: ShaderMaterial
var _shadow: MeshInstance3D
var _bound: Tween
var _gesture: Tween
var _wait := 0.0
var _rest := 0
@onready var _kit: Npc = get_parent()
@onready var _harbour: Harbour = _kit.owner


func _init() -> void:
	# The same upright, lit, shadow-casting sprite as everyone else.
	pixel_size = WorldScale.px(1)
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	shaded = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	offset = Vector2(0, FRAMES[""].get_height() / 2.0)
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	layers = 1 | Walker.CHAR_LAYER
	_lighting = Walker.actor_material(null, false)
	# Breathing: his head leans one texel now and then. The feet stay put.
	_lighting.set_shader_parameter("amp_px", 1.0)
	material_override = _lighting


func _ready() -> void:
	_shadow = _harbour.wick.get_node("Shadow").duplicate() as MeshInstance3D
	add_child(_shadow)
	reset()


## Story beats: "show" holds up the button, "hide" tucks it away, "rest"
## settles him. Any of them can cut into another.
func cue(action: String) -> void:
	_stop_gesture()
	_land()
	_look_at(_harbour.rook.global_position)
	match action:
		"show", "hide":
			_set_pose(action)
			_hop(3.0 if action == "show" else 1.0)
		_:
			if pose == "show":
				# The button goes back under his chin before his paws go down.
				_set_pose("hide")
				_gesture = _tween()
				_gesture.tween_interval(0.28)
				_gesture.tween_callback(_set_pose.bind(""))
			else:
				_set_pose("")


## Confirm can end a silent beat before the movement does.
func land_beat() -> void:
	_land()
	if _gesture and _gesture.is_valid():
		_gesture.custom_step(60.0)
	reset_physics_interpolation()


## Back to sitting quietly, from anywhere.
func reset() -> void:
	_stop_gesture()
	_land()
	_set_pose("")
	_wait = RESTS[_rest]
	_look_at(_harbour.rook.global_position if _near() else _kit.global_position)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if pose != "" or _moving():
		return
	if _crowded(spot):
		var other := WEST if spot == EAST else EAST
		if not _crowded(other):
			_go(other)
			return
	if _near():
		_turn(_harbour.rook.global_position)
		return
	# Alone with Kit: mostly he watches her, with a look over his shoulder.
	_wait -= delta
	if _wait <= -GLANCE:
		_rest = (_rest + 1) % RESTS.size()
		_wait = RESTS[_rest]
	var away := _kit.global_position.x + spot.x * 2.0
	_turn(_kit.global_position if _wait > 0.0 else Vector3(away, 0, 0))


func _near() -> bool:
	return _harbour.rook.global_position.distance_to(_kit.global_position) < NOTICE


## Someone standing on him, or close enough in front to hide him.
func _crowded(at: Vector3) -> bool:
	for who: Walker in [_harbour.rook, _harbour.wick]:
		var d := who.global_position - (_kit.global_position + at)
		if who.visible and absf(d.x) < 0.55 and d.z > -0.4 and d.z < 1.1:
			return true
	return false


func _moving() -> bool:
	return (_bound and _bound.is_valid()) or (_gesture and _gesture.is_valid())


## Three quick bounds behind Kit, settling on her other side.
func _go(to: Vector3) -> void:
	_stop_gesture()
	var from := _feet
	spot = to
	_look_at(_kit.global_position + to)
	_bound = _tween()
	_bound.tween_method(func(u: float):
		_feet = from.lerp(to, u) + Vector3(0, 0, sin(u * PI) * BEHIND_Z)
		_lift = absf(sin(u * PI * 3.0)) * 9.0
		_place()
	, 0.0, 1.0, BOUND_TIME)


func _land() -> void:
	if _bound:
		_bound.kill()
		_bound = null
	_feet = spot
	_lift = 0.0
	_place()


func _stop_gesture() -> void:
	if _gesture:
		_gesture.kill()
		_gesture = null


func _turn(at: Vector3) -> void:
	if _look_at(at):
		_hop(2.0)


func _hop(texels: float) -> void:
	_gesture = _tween()
	_gesture.tween_method(func(u: float):
		_lift = sin(u * PI) * texels
		_place()
	, 0.0, 1.0, 0.18)


## Painted facing right. True when he had to turn round.
func _look_at(at: Vector3) -> bool:
	var left := at.x < _kit.global_position.x + _feet.x
	if flip_h == left:
		return false
	flip_h = left
	return true


func _set_pose(to: String) -> void:
	pose = to
	texture = FRAMES[to]
	_lighting.set_shader_parameter("tex", texture)


## Height moves in whole texels. The shadow stays on the ground.
func _place() -> void:
	var up := WorldScale.px(roundf(_lift) - FOOT_INSET_PX)
	position = _feet + Vector3.UP * up
	if _shadow:
		_shadow.position.y = 0.02 - up


func _tween() -> Tween:
	return create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
