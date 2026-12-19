class_name Npc
extends Walker
## A person or creature standing in the harbour that can be talked to.
## Stands still; turns to face whoever talks to it. A non-zero block_size
## adds a solid box at its feet (the lad shutting the east quay).

@export var dlg_label := ""
@export var hidden_if_flag := ""
@export var start_facing := "down"
@export var block_size := Vector3.ZERO
## Sprite scale for stand-ins from the 2D build only; final art is 1.0.
@export var placeholder_scale := 1.0
## A held pose from the start (W42 resting, Kit's mum seated).
@export var start_pose := ""


## How brightly a carried lantern's glass glows, per unit of its light.
const LANTERN_GLOW := 1.5


func _ready() -> void:
	player_controlled = false
	super._ready()
	_sprite.pixel_size *= placeholder_scale
	facing = start_facing
	facing_vec = DIRS.get(start_facing, Vector2(0, 1))
	_animate(0.0, 0.0)
	if start_pose != "":
		set_pose(start_pose)
	# The painted glass glows with the lantern's own light.
	var lantern := get_node_or_null("Lantern") as OmniLight3D
	if lantern:
		_lighting.set_shader_parameter("lantern_glow", LANTERN_GLOW * lantern.light_energy)
	elif frames_dir.ends_with("/tobias"):
		_lighting.set_shader_parameter("cold_lantern", true)
	# NPCs never walk; their bodies only block.
	set_physics_process(false)
	set_process(_uses_battle_art())


func _uses_battle_art() -> bool:
	return _species() != ""


func _species() -> String:
	if has_meta("species"):
		return get_meta("species")
	if dlg_label == "ring":
		return "drownbell"
	# A wild one's fight names its species (wild_road_tinclaw is a Tinclaw).
	if dlg_label.begins_with("wild_"):
		var fight := GameData.battle(dlg_label)
		if not fight.get("enemies", []).is_empty():
			return fight.enemies[0].species
	for start in ["wild_", "home_"]: # Wild ones, and friends at Ada's.
		if dlg_label.begins_with(start):
			return dlg_label.trim_prefix(start)
	return ""


## Wild encounters share the battle silhouettes, with the same foot line.
## Always show a profile, even when approached from directly below.
func _frame(kind: String, dir: String, n: int) -> Texture2D:
	if _uses_battle_art():
		var idle := _animal_frame("idle")
		if idle:
			return idle
	return super._frame(kind, dir, n)


func _animal_frame(key: String) -> Texture2D:
	if not _frames.has(key):
		var path := "res://art/world/battle/%s/%s.png" % [_species(), key]
		_frames[key] = load(path) if ResourceLoader.exists(path) else null
	return _frames[key]


func _process(_delta: float) -> void:
	if not _uses_battle_art() or not visible:
		return
	var time := Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)
	var flying := _species() == "haarmoth"
	var cycle := 0.56 if flying else 1.85
	var key := "breathe" if fmod(time, cycle) < cycle * 0.44 else "idle"
	# Break the breathing cycle for a short, species-specific feeding pose.
	if _species() in ["reedveil", "roseshore", "maplebur"] and fposmod(time + position.x, 6.8) < 1.16:
		key = "forage"
	var frame := _animal_frame("faint" if pose == "tired" else key)
	if frame:
		_show_frame(frame)
	if flying:
		_sprite.position.y = WorldScale.px(16 + roundf(sin(time * 3.2) * 4.0))


func is_present(state: GameStateData) -> bool:
	return hidden_if_flag == "" or not state.has_flag(hidden_if_flag)


## Shows or hides the NPC together with everything that makes it solid.
func set_present(on: bool) -> void:
	visible = on
	for c in find_children("*", "CollisionShape3D", true, false):
		c.disabled = not on


## Centres of Tobias's painted glass, measured in texels from his feet.
static func lantern_position(direction: String, frame: String) -> Vector3:
	var centre := Vector2(21, 32)
	if frame == "dip":
		centre = Vector2(23, 24)
	elif frame == "regret":
		centre = Vector2(20, 11)
	if direction == "left" or (direction == "down" and frame == ""):
		centre.x = -centre.x
	return Vector3(WorldScale.px(centre.x), WorldScale.px(centre.y), 0.1)


func set_pose(frame: String) -> void:
	super.set_pose(frame)
	var lantern := get_node_or_null("Lantern") as OmniLight3D
	if lantern:
		lantern.position = lantern_position(pose_facing if pose_facing != "" else facing, frame)
