class_name SeeThrough
extends RefCounted
## Whatever stands between the camera and somebody in a fight goes faint until
## it's over: a bollard or a lamp post. A bystander or a wild creature who would
## be seen against a fighter, in front or behind, leaves the picture, so nobody
## looks like part of the fight who isn't.

const LEFT := 0.28
const TIME := 0.3
## How far in front it has to be, in metres, and how much the two have to
## overlap, in pixels of the 640 by 360 screen.
const NEARER := 0.1
const OVERLAP := 2.0

static var _paint := {}     # texture: the part of it that's painted
static var _soft := {}      # shader: the same one able to blend

var _was := {}              # sprite: how it was drawn before
var _fades := {}
var _shadows: Array[Node3D] = []


## `cast` are the sprites to keep in view, `at` where each will be standing.
func clear(room: Node, cam: Camera3D, cast: Array, at: Array) -> void:
	var blocking := {}
	for s: Sprite3D in room.find_children("*", "Sprite3D", true, false):
		if s in cast or not s.texture or not s.is_visible_in_tree() or cam.is_ancestor_of(s):
			continue
		var shape := outline(s, cam, s.global_position)
		var bystander := s.get_parent() is Npc
		for i in cast.size():
			if bystander and shape.intersection(outline(cast[i], cam, at[i]).grow(-OVERLAP)).has_area():
				blocking[s] = true
				_send_off(s.get_parent())
				break
			if _depth(cam, s.global_position) < _depth(cam, at[i]) - NEARER \
					and shape.intersection(outline(cast[i], cam, at[i]).grow(-OVERLAP)).has_area():
				blocking[s] = true
				break
	# The glass of a lamp goes with its post.
	for s: Sprite3D in blocking.keys():
		for part in s.find_children("*", "Sprite3D", true, false):
			blocking[part] = true
	for s in _was.keys():
		if not is_instance_valid(s):
			_was.erase(s)
			_fades.erase(s)
		elif not blocking.has(s):
			_fade(s, 1.0)
	for s: Sprite3D in blocking:
		if not _was.has(s):
			var ink := s.material_override as ShaderMaterial
			_was[s] = {"a": s.modulate.a, "cut": s.alpha_cut, "shader": ink.shader if ink else null}
			if ink:
				ink.shader = _blending(ink.shader)
			s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_fade(s, 0.0 if s.get_parent() is Npc else LEFT)


## The shadow goes with them.
func _send_off(npc: Npc) -> void:
	var shadow := npc.get_node_or_null("Shadow") as Node3D
	if shadow and shadow.visible and not shadow in _shadows:
		shadow.hide()
		_shadows.append(shadow)


## Everything comes back while the camera swings away.
func restore() -> void:
	for s in _was:
		if is_instance_valid(s):
			_fade(s, 1.0)


## Exactly as it was before the fight.
func finish() -> void:
	for s in _was:
		if not is_instance_valid(s):
			continue
		if _fades.has(s):
			_fades[s].kill()
		s.modulate.a = _was[s].a
		s.alpha_cut = _was[s].cut
		if _was[s].shader:
			s.material_override.shader = _was[s].shader
	_was = {}
	_fades = {}
	for shadow in _shadows:
		if is_instance_valid(shadow):
			shadow.show()
	_shadows.clear()


func hidden() -> Array:
	return _was.keys().filter(func(s): return is_instance_valid(s))


func _fade(s: Sprite3D, share: float) -> void:
	if _fades.has(s):
		_fades[s].kill()
	_fades[s] = s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fades[s].tween_property(s, "modulate:a", _was[s].a * share, TIME).set_trans(Tween.TRANS_SINE)


## Our sprite shader cuts hard edges, which drops anything half transparent.
## The paintings are hard edged already, so without the cut they look the same.
static func _blending(shader: Shader) -> Shader:
	if not _soft.has(shader):
		var copy := Shader.new()
		copy.code = shader.code.replace("ALPHA_SCISSOR_THRESHOLD = 0.5;", "")
		_soft[shader] = copy
	return _soft[shader]


static func _depth(cam: Camera3D, at: Vector3) -> float:
	return -(cam.global_transform.affine_inverse() * at).z


## Where its painted part falls on the 640 by 360 screen.
static func outline(s: Sprite3D, cam: Camera3D, at: Vector3) -> Rect2:
	if not _paint.has(s.texture):
		_paint[s.texture] = Rect2(s.texture.get_image().get_used_rect())
	var paint: Rect2 = _paint[s.texture]
	var size := s.texture.get_size()
	var right := cam.global_basis.x if s.billboard != BaseMaterial3D.BILLBOARD_DISABLED else s.global_basis.x
	var left := (size.x - paint.end.x if s.flip_h else paint.position.x) - size.x * 0.5 + s.offset.x
	var top := size.y * 0.5 - paint.position.y + s.offset.y
	var grid := Vector2(Options.GRID) / Vector2(cam.get_viewport().get_visible_rect().size)
	var out := Rect2()
	for corner in [Vector2(left, top), Vector2(left + paint.size.x, top - paint.size.y)]:
		var point: Vector3 = at + (right * corner.x + s.global_basis.y * corner.y) * s.pixel_size
		var p := cam.unproject_position(point) * grid
		out = Rect2(p, Vector2.ZERO) if out == Rect2() else out.expand(p)
	return out
