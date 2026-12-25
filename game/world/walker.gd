class_name Walker
extends CharacterBody3D
## A free-moving character on foot (Rook). 8-way input with a little weight;
## the sprite faces 4 ways (left mirrors right) and steps at WALK_FPS.

signal moved(pos: Vector3)

const WALK_FPS := 10.0
## Render layer bit for character sprites, so a fill light can reach them
## without lighting the ground (see build_harbour.gd, Rook/Fill).
const CHAR_LAYER := 2
const GRAVITY := 20.0
const DIRS := {"down": Vector2(0, 1), "up": Vector2(0, -1), "right": Vector2(1, 0), "left": Vector2(-1, 0)}

@export var walk_speed := 3.2
@export var run_speed := 5.6
@export var accel := 28.0
@export var decel := 36.0
@export var frames_dir := ""
@export var candle_flame := false
## Transparent rows below the feet in the frame canvas.
@export var foot_inset_px := 0
## Reads keyboard input when true; followers and NPCs turn it off.
@export var player_controlled := true

var facing := "down"
## The true facing as a unit vector (8-way from input); `facing` is the
## 4-way sprite name derived from it. Talking and examining use this.
var facing_vec := Vector2(0, 1)
## When set to a Vector2, replaces keyboard input (tests, dev walks).
var input_override = null
var running := false
## A held story pose (Wick's "alert", "sniff"...), cleared when they move.
var pose := ""
## A staged profile can outlast the dialogue for a few frames while
## standing up. Movement, interactions and Continue use the real facing.
var pose_facing := ""

## No wind, so nobody standing still makes a lamp draw its shadows again.
const STILL := preload("res://world/shaders/actor_still.gdshader")
static var _frame_cache := {}
static var _exists_cache := {}
static var _blank_tex: Texture2D
var _sprite: Sprite3D
var _lighting: ShaderMaterial
var _frames := {}
var _walk_time := 0.0
var _walk_frame := -1  # Idle or a held pose.
var _script_steps := []
## Walking on a controller's stick, at any angle.
var _on_stick := false
## Whether a dialogue or menu held the player last tick.
var _was_held := false


func _ready() -> void:
	floor_snap_length = 0.3
	_sprite = WorldScale.sprite(_frame("idle", "down", 0))
	_sprite.name = "Sprite"
	_sprite.position.y = -WorldScale.px(foot_inset_px)
	_sprite.layers = 1 | CHAR_LAYER
	_lighting = actor_material(_sprite.texture, candle_flame)
	_lighting.shader = STILL
	_sprite.material_override = _lighting
	add_child(_sprite)
	if OS.is_debug_build() and player_controlled:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--dev-walk="):
				_script_steps = parse_walk(a.substr(11))


## Wick's pale hair tips wash out to grey, so the fur is tinted back to the
## violet of the portraits. Fights have the strongest fill light.
const WICK_COATS := {
	"battle/wick/": Vector3(0.6, 0.55, 0.69),
	"chars/wick/": Vector3(0.76, 0.69, 0.87),
	"chars/wick_city/": Vector3(0.9, 0.82, 1.0),
}


static func wick_coat(path: String) -> Vector3:
	for folder in WICK_COATS:
		if folder in path:
			return WICK_COATS[folder]
	return Vector3.ONE


static func actor_material(tex: Texture2D, candle: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/shaders/actor.gdshader")
	mat.set_shader_parameter("amp_px", 0.0)
	mat.set_shader_parameter("actor", true)
	mat.set_shader_parameter("candle", candle)
	if candle:
		mat.set_shader_parameter("coat", wick_coat(tex.resource_path))
	mat.set_shader_parameter("tex", tex)
	return mat


## "R40,D20" -> [[Vector2(1,0), 40], [Vector2(0,1), 20]]. Letters U D L R,
## with C for standing still; counts are physics ticks.
static func parse_walk(spec: String) -> Array:
	var out := []
	var dirs := {"U": Vector2(0, -1), "D": Vector2(0, 1), "L": Vector2(-1, 0), "R": Vector2(1, 0), "C": Vector2.ZERO}
	for part in spec.split(",", false):
		var p := part.strip_edges()
		if p.length() < 2 or not dirs.has(p[0]) or not p.substr(1).is_valid_int():
			return []
		out.append([dirs[p[0]], int(p.substr(1))])
	return out


func _physics_process(delta: float) -> void:
	var input := _read_input()
	var speed := run_speed if running else walk_speed
	var flat := Vector2(velocity.x, velocity.z)
	# A dialogue or menu opening stops the player where they stand. Easing
	# off would carry a running Rook almost half a metre on. Walks a scene
	# scripts afterwards still ease to a stop.
	var held := player_controlled and _game_busy()
	if held and not _was_held:
		flat = Vector2.ZERO
	_was_held = held
	if input.length() > 0.0:
		flat = flat.move_toward(input * speed, accel * delta)
	else:
		flat = flat.move_toward(Vector2.ZERO, decel * delta)
	velocity.x = flat.x
	velocity.z = flat.y
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if input.length() > 0.2:
		if _on_stick:
			_steer_face(input)
		else:
			_face(input)
	var before := global_position
	move_and_slide()
	if input.length() > 0.0 and global_position.distance_squared_to(before) <= 0.000001:
		_ease_off_corner()
	if global_position.distance_squared_to(before) > 0.000001:
		moved.emit(global_position)
	# Speed after sliding, so pushing into a wall shows the idle frame.
	_animate(delta, Vector2(velocity.x, velocity.z).length())


func _read_input() -> Vector2:
	_on_stick = false
	if input_override != null:
		return (input_override as Vector2).limit_length(1.0)
	if not _script_steps.is_empty():
		var step: Array = _script_steps[0]
		step[1] -= 1
		if step[1] <= 0:
			_script_steps.pop_front()
		return step[0]
	if not player_controlled or _game_busy():
		return Vector2.ZERO
	running = Input.is_action_pressed("run")
	var stick := Input.get_vector("stick_left", "stick_right", "stick_up", "stick_down")
	_on_stick = not stick.is_zero_approx()
	if _on_stick:
		return stick
	return Input.get_vector("move_left", "move_right", "move_up", "move_down").limit_length(1.0)


## Where to stand to something at x on a table: a little to the side of it,
## off whichever long edge `from` is on, just past the capsule so no corner
## can hold the walker there.
static func beside_table(table: CollisionShape3D, x: float, from: Vector3) -> Vector3:
	const SIDE := 0.38
	const GAP := 0.32
	var centre := table.global_position.z
	var half := (table.shape as BoxShape3D).size.z / 2.0 + GAP
	var z := centre + half if from.z >= centre else centre - half
	return Vector3(x + (SIDE if from.x > x else -SIDE), from.y, z)


## Walk to `mark` on the tween, then stand exactly there. Finishing the tween
## early (a skipped line) puts the walker straight on the mark.
func step_to(t: Tween, mark: Vector3) -> void:
	var walk := Vector2(mark.x - position.x, mark.z - position.z)
	if walk.length() > 0.05:
		t.tween_callback(func():
			running = false
			input_override = walk.normalized())
		# Getting up to speed takes a moment. Without it the last step is a jump.
		var run_up := walk_speed * walk_speed / (2.0 * accel)
		t.tween_interval(sqrt(2.0 * walk.length() / accel) if walk.length() < run_up
				else (walk.length() + run_up) / walk_speed)
	t.tween_callback(func():
		input_override = null
		velocity = Vector3.ZERO
		position = Vector3(mark.x, position.y, mark.z))


## Walk to `goal` (local) on the tween in `seconds`, taking as many steps as the
## distance needs, then stand there facing the same way as before.
func stroll(t: Tween, goal: Vector3, seconds: float) -> void:
	var was := [facing, facing_vec]
	var way := Vector2(goal.x - position.x, goal.z - position.z)
	t.tween_callback(_face.bind(way))
	t.tween_property(self, "position", goal, seconds).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_method(func(time: float):
		_walk_time = time
		_animate(0.0, walk_speed)
	, 0.0, way.length() / walk_speed, seconds)
	t.tween_callback(func():
		facing = was[0]
		facing_vec = was[1]
		_animate(0.0, 0.0))


## Standing on the floor with a box's vertical edge inside the capsule by its
## safe margin, the physics reports an overlap with no contact to push from and
## refuses every move. Rook was stuck like that at the end of Ada's kitchen
## table. Step level off the nearest box until the capsule is clear.
func _ease_off_corner() -> void:
	var shape := get_node_or_null("Shape") as CollisionShape3D
	if shape == null or not shape.shape is CapsuleShape3D:
		return
	var radius := (shape.shape as CapsuleShape3D).radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape.shape
	# Lift clear of the floor so only walls and furniture answer.
	var middle := global_position + shape.position
	q.transform.origin = middle + Vector3.UP * 0.05
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	var away := Vector3.ZERO
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 4):
		var rid: RID = hit.rid
		var index: int = hit.shape
		var box := PhysicsServer3D.body_get_shape(rid, index)
		if PhysicsServer3D.shape_get_type(box) != PhysicsServer3D.SHAPE_BOX:
			continue
		var half: Vector3 = PhysicsServer3D.shape_get_data(box)
		var to_world: Transform3D = PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM) * PhysicsServer3D.body_get_shape_transform(rid, index)
		var nearest := to_world * (to_world.affine_inverse() * middle).clamp(-half, half)
		var flat := Vector3(middle.x - nearest.x, 0.0, middle.z - nearest.z)
		if away == Vector3.ZERO or flat.length() < away.length():
			away = flat
	var gap := away.length()
	if gap < 0.0001 or gap >= radius:
		return
	global_position += away / gap * (radius - gap + 0.005)


## Game.busy (a dialogue or menu is open). Looked up by path, because the
## harbour builder runs without autoloads and can't compile a `Game` reference.
func _game_busy() -> bool:
	var g := get_node_or_null("/root/Game")
	return g != null and g.busy


## Story frames share the walk's ground line. Only a step clears a held pose.
func set_pose(p: String) -> void:
	pose = p
	_animate(0.0, 0.0)


## Change the painted set in place (young Rook). Every set shares one canvas.
func use_frames(dir: String) -> void:
	frames_dir = dir
	_frames.clear()
	if candle_flame and _lighting:
		_lighting.set_shader_parameter("coat", wick_coat(dir + "/"))
	_animate(0.0, 0.0)


## A small emote above the head (res://art/world/icons/<icon>.png) for a
## moment. Without the icon art nothing shows.
func show_icon(icon: String) -> void:
	var path := "res://art/world/icons/%s.png" % icon
	if not ResourceLoader.exists(path):
		return
	var s := WorldScale.sprite(load(path))
	s.position.y = WorldScale.px(_sprite.texture.get_height()) + 0.1
	s.layers = 1 | CHAR_LAYER
	add_child(s)
	get_tree().create_timer(1.5).timeout.connect(s.queue_free)


func _has_frame(name: String) -> bool:
	return frames_dir != "" and ResourceLoader.exists("%s/%s.png" % [frames_dir, name])


## Has the lamps nearby draw this one's shadow again. Godot does it whenever
## the sprite or its place changes, but not when the camera turns and the sprite
## turns with it (Harbour._turn_shadows).
func recast() -> void:
	if _sprite:
		RenderingServer.instance_geometry_set_cast_shadows_setting(_sprite.get_instance(),
			_sprite.cast_shadow as RenderingServer.ShadowCastingSetting)


## Turns to look at a world point (an NPC turning to Rook, Rook to a door).
func face_toward(p: Vector3) -> void:
	face_direction(Vector2(p.x - global_position.x, p.z - global_position.z))


## Restoring a saved diagonal via world coordinates can round one axis up.
func face_direction(v: Vector2) -> void:
	if v.length() > 0.001:
		_face(v)
		_animate(0.0, 0.0)


## Where our feet would rest if we were put at p: p itself on solid ground,
## the ground below when p is in the air (up to FALL), or INF when something
## solid is in the way or there is nothing to stand on.
func footing(p: Vector3) -> Vector3:
	const FALL := 3.0
	const SLACK := 0.05  # resting on a floor or against a wall isn't overlap
	var shape := get_node("Shape") as CollisionShape3D
	var body := shape.shape.duplicate() as CapsuleShape3D
	body.height -= SLACK * 2.0
	body.radius -= SLACK
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.transform.origin = p + shape.position
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(q, 1).is_empty():
		return Vector3.INF
	q.motion = Vector3.DOWN * FALL
	var fall := space.cast_motion(q)
	if fall[0] >= 1.0:
		return Vector3.INF
	var at := p + Vector3.DOWN * maxf(fall[0] * FALL - SLACK, 0.0)
	# The cast can stop a few centimetres into the floor; a ray is exact.
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * FALL, collision_mask, [get_rid()])
	var floor_hit := space.intersect_ray(ray)
	if not floor_hit.is_empty():
		at.y = maxf(at.y, floor_hit.position.y)
	return at


## A thumb never holds an exact diagonal. Keep the facing until the stick is
## clearly past it, so the sprite doesn't flicker between two sides.
func _steer_face(v: Vector2) -> void:
	var ahead := v.dot(DIRS[facing])
	if ahead > v.length() * 0.6:
		facing_vec = v.normalized()
	else:
		_face(v)


func _face(v: Vector2) -> void:
	facing_vec = v.normalized()
	if absf(v.x) > absf(v.y):
		facing = "right" if v.x > 0 else "left"
	else:
		facing = "down" if v.y > 0 else "up"


func _animate(delta: float, speed: float) -> void:
	if _sprite == null:
		return
	var look := pose_facing if pose_facing != "" and speed <= 0.2 else facing
	var dir := "right" if look == "left" else look
	_sprite.flip_h = look == "left"
	if speed > 0.2:
		pose = ""
		_walk_time += delta * (speed / walk_speed)
		_walk_frame = int(_walk_time * WALK_FPS) % 4
		_show_frame(_frame("walk", dir, _walk_frame))
	else:
		_walk_time = 0.0
		_walk_frame = -1
		if pose != "":
			var key := "pose_" + pose
			if not _frames.has(key):
				_frames[key] = load("%s/%s.png" % [frames_dir, key]) if _has_frame(key) else null
			_show_frame(_frames[key] if _frames[key] else _frame("idle", dir, 0))
		else:
			_show_frame(_frame("idle", dir, 0))


func _show_frame(tex: Texture2D) -> void:
	if _sprite.texture != tex:
		# Some seated and resting actors only have a pose, so the first
		# texture may be a blank pixel. Keep the feet on the same line.
		_sprite.offset.y = tex.get_height() * 0.5
		_sprite.texture = tex
		_lighting.set_shader_parameter("tex", tex)


## The named frame, else that direction's idle, else idle down, else a
## blank pixel, so a missing file never leaves the sprite without a texture.
func _frame(kind: String, dir: String, n: int) -> Texture2D:
	var key := "%s_%s_%d" % [kind, dir, n]
	if not _frames.has(key):
		var cache_key := "%s/%s" % [frames_dir, key]
		if _frame_cache.has(cache_key):
			_frames[key] = _frame_cache[cache_key]
		else:
			var tex: Texture2D = null
			# Some townsfolk are only painted in profile.
			if frames_dir != "":
				for k in [key, "idle_%s_0" % dir, "idle_down_0", "idle_right_0"]:
					var p := "%s/%s.png" % [frames_dir, k]
					if not _exists_cache.has(p):
						_exists_cache[p] = ResourceLoader.exists(p)
					if _exists_cache[p]:
						tex = load(p)
						break
			if tex == null:
				if _blank_tex == null:
					var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
					_blank_tex = ImageTexture.create_from_image(img)
				tex = _blank_tex
			_frame_cache[cache_key] = tex
			_frames[key] = tex
	return _frames[key]
