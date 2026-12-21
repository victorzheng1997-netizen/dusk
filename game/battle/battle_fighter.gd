class_name BattleFighter
extends Sprite3D
## Battle-only double. The feet and shadow stay on the quay during a leap.

const ART := "res://art/world/battle/"
const POSES := ["idle", "breathe", "windup", "attack", "cast", "guard", "hurt", "faint"]
## Transparent rows below the feet on every battle canvas.
const FOOT_INSET := 8
const HOVER := 22
## Bright texel nearest the centre of Wick's flame on each battle frame.
const FLAME_TEXELS := {
	"idle": Vector2(23, 86), "breathe": Vector2(23, 86), "windup": Vector2(29, 70),
	"attack": Vector2(8, 81), "cast": Vector2(27, 67), "guard": Vector2(22, 78),
	"hurt": Vector2(29, 96), "faint": Vector2(12, 107),
}

var species: String
var pose := ""
var home: Vector3
var forward: Vector3
var condition := ""
var health := 1.0
var flame: FlickerLight
var sparks: GPUParticles3D
var ink: ShaderMaterial
var shadow: Node3D
## Metres from the feet to the top of its head.
var tall := 1.0
## How much of her candle Wick has kept back. Black Flame takes most of it.
var banked := 1.0:
	set(to):
		banked = to
		_update_flame()
## Above 1 for a moment when Rook taps their knee and she comes back to them.
var boost := 1.0:
	set(to):
		boost = to
		_update_flame()
var covering := false       # standing in front of its partner
var _frames := {}
var _breath := 0.0
var _lift := 0


func setup(id: String, kind: String, foe: bool, at: Vector3, source: Follower) -> void:
	name = id
	species = kind
	home = at
	position = home
	flip_h = foe
	forward = Vector3.LEFT if flip_h else Vector3.RIGHT
	pixel_size = WorldScale.px(1.0)
	layers = 1 | Walker.CHAR_LAYER
	for key in POSES:
		var path := ART + kind + "/" + str(key) + ".png"
		if ResourceLoader.exists(path):
			_frames[key] = load(path)
	if not _frames.has("idle"):
		_frames.idle = preload("res://art/world/chars/wick/idle_right_0.png")
	ink = Walker.actor_material(_frames.idle, kind == "wick")
	material_override = ink
	shadow = source.get_node("Shadow").duplicate()
	add_child(shadow)
	if kind == "wick":
		flame = source.get_node("Flame").duplicate() as FlickerLight
		sparks = source.get_node("Embers").duplicate() as GPUParticles3D
		add_child(flame)
		add_child(sparks)
		# The origin follows Wick's tail. Already released sparks stay behind.
		sparks.local_coords = false
	tall = (_frames.idle.get_height() - FOOT_INSET - _frames.idle.get_image().get_used_rect().position.y) / WorldScale.TEXELS_PER_METRE
	if species == "haarmoth":
		tall += WorldScale.px(HOVER)
	set_pose("idle")
	_breath = 0.38 if flip_h else 0.0


func set_pose(frame: String) -> void:
	pose = frame
	texture = _frames.get(frame, _frames.idle)
	ink.set_shader_parameter("tex", texture)
	if frame == "idle":
		_breath = 0.0
	_place()
	_update_flame()


func lift(metres: float) -> void:
	_lift = roundi(metres * WorldScale.TEXELS_PER_METRE)
	# The higher it goes, the smaller the dark patch under it.
	shadow.scale = Vector3.ONE * lerpf(1.0, 0.5, clampf(metres, 0.0, 1.0))
	_place()


## How far off the ground it is, in metres.
func height() -> float:
	return WorldScale.px(_lift)


## One of its side's poses, for whoever is recording or testing.
func tag(kind: String) -> String:
	return ("foe_" if flip_h else "player_") + kind


func _place() -> void:
	var hover := 0
	if species == "haarmoth" and pose != "faint":
		hover = HOVER + (6 if pose == "breathe" else 0)
	offset.y = texture.get_height() * 0.5 - FOOT_INSET + _lift + hover
	if flame:
		var anchor: Vector2 = FLAME_TEXELS[pose]
		ink.set_shader_parameter("flame_texel", anchor + Vector2(0.5, 0.5))
		var x := anchor.x + 0.5 - texture.get_width() * 0.5
		var y := texture.get_height() - FOOT_INSET + _lift - anchor.y - 0.5
		flame.position = Vector3(WorldScale.px(-x if flip_h else x), WorldScale.px(y), 0.05)
		sparks.position = flame.position


## Her candle flares, then settles back over most of a second.
func flare() -> void:
	boost = 1.8
	create_tween().tween_property(self, "boost", 1.0, 0.8).set_ease(Tween.EASE_OUT)


func set_condition(hp: int, maximum: int, status: String) -> void:
	health = clampf(float(hp) / maxi(maximum, 1), 0.0, 1.0)
	condition = status
	if hp <= 0 and pose != "faint":
		# Stay down through the HP roll and any intervening damage text.
		set_pose("hurt")
	else:
		_update_flame()


func _update_flame() -> void:
	if not flame:
		return
	var heat := lerpf(0.32, 1.0, health)
	if condition == "Soaked" or condition == "Asleep":
		heat *= 0.52
	elif condition == "Shaken":
		heat *= 0.76
	if pose == "cast" or pose == "attack":
		heat *= 1.5
	elif pose == "hurt":
		heat *= 0.6
	elif pose == "faint":
		heat = 0.12
	heat *= banked * boost
	flame.flicker = 0.21 if condition == "Shaken" or health < 0.3 else 0.075
	flame.base_energy = heat * 0.78
	flame.light_energy = flame.base_energy
	sparks.amount_ratio = clampf(heat, 0.0, 1.0)
	sparks.emitting = health > 0.0 and pose != "faint"
	ink.set_shader_parameter("candle_energy", heat)


func _physics_process(delta: float) -> void:
	if not visible or pose not in ["idle", "breathe"] or health <= 0.0:
		return
	_breath += delta
	var period := 1.08
	match species:
		"tinclaw": period = 1.34
		"haarmoth": period = 0.56
		"kilnback": period = 1.48
		"fenlure": period = 0.96
		"cairnram": period = 1.18
		"breakwater": period = 1.55
	if condition == "Asleep":
		period *= 1.8
	elif health < 0.3 or condition == "Shaken":
		period *= 0.72
	if pose == "idle" and _breath >= period * 0.64:
		set_pose("breathe")
	elif _breath >= period:
		set_pose("idle")
