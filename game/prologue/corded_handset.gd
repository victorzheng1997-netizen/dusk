extends Node3D
## One painted receiver follows the hand, with a cord hanging from its mouthpiece.
## The two phones have different plugs, cord lengths and resting surfaces.

## Rook's phone poses are painted holding the receiver. This is its mouthpiece,
## in painted pixels from Rook's feet, facing right.
const MOUTH := {"phone": Vector2(13, 71), "phone_sit": Vector2(5, 44)}

## Whoever answers it, once their poses hold the receiver themselves.
var holder: Walker
var _handle: Sprite3D
var _cord: Array[MeshInstance3D] = []
var _socket: Vector3
var _desk: bool


static func prop(key: String) -> Sprite3D:
	var sprite := WorldScale.sprite(load("res://art/world/props/" + key + ".png"))
	sprite.offset.y -= 8
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.layers = 1 | Walker.CHAR_LAYER
	return sprite


func _init(key: String, socket: Vector3, desk: bool) -> void:
	_socket = socket
	_desk = desk
	top_level = true
	var handle := prop(key)
	# The eight painted rows sit in the centre of the 32 by 24 canvas.
	handle.offset = Vector2.ZERO
	add_child(handle)
	_handle = handle
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color("#443748" if desk else "#54566F")
	rubber.roughness = 0.8
	var segment := BoxMesh.new()
	segment.size = Vector3(0.024, 0.024, 1)
	segment.material = rubber
	for i in (22 if desk else 40):
		var bit := MeshInstance3D.new()
		bit.mesh = segment
		bit.top_level = true
		bit.layers = 1 | Walker.CHAR_LAYER
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bit)
		_cord.append(bit)


func move_socket(at: Vector3) -> void:
	_socket = at


func hang(off_hook: bool) -> void:
	var to := to_global(Vector3(0.13 if _desk else -0.13, -0.055, 0))
	var in_hand := off_hook and is_instance_valid(holder) and MOUTH.has(holder.pose)
	_handle.visible = not in_hand
	if in_hand:
		var mouth: Vector2 = MOUTH[holder.pose]
		to = holder.global_position + Vector3(WorldScale.px(-mouth.x if holder._sprite.flip_h else mouth.x), WorldScale.px(mouth.y), 0.1)
	var slack := 1.5 if off_hook else 0.25
	if _desk:
		slack = clampf(1.05 - _socket.distance_to(to) * 0.12, 0.52, 0.82) if off_hook else 0.06
	var last := _socket
	for i in _cord.size():
		var w := (i + 1.0) / _cord.size()
		var p := _socket.lerp(to, w) + Vector3.DOWN * sin(w * PI) * slack
		if _desk and off_hook:
			# Drape around the counter’s end, clear of the seated listener.
			p.x += 0.42 * sin(w * PI) * (1.5 - w)
		p.y = maxf(p.y, _socket.y - 0.03 if _desk and p.z < -1.94 else 0.025)
		var d := p - last
		_cord[i].visible = d.length_squared() > 0.000004
		if _cord[i].visible:
			var up := Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
			var basis := Basis.looking_at(d, up).scaled_local(Vector3(1, 1, d.length()))
			_cord[i].global_transform = Transform3D(basis, (last + p) * 0.5)
		last = p
