extends RefCounted
## Pip beside Kit on the quay: where he sits, who he makes room for, and the
## button.

const SAVE := "user://test_pip_staging.json"
const Pip := preload("res://world/pip.gd")
var tree := Engine.get_main_loop() as SceneTree
var previous := Game.state
var path := Game.save_path
var busy := Game.busy


func _enter(at: Vector3, map := "harbour") -> Harbour:
	Game.new_game()
	Game.save_path = SAVE
	Game.state.set_flag("intro_done")
	Game.state.set_flag("service_done")
	Game.busy = false
	T.eq(Game.travel(map, at, Vector2.RIGHT), OK)
	await tree.scene_changed
	await _ticks(2)
	return tree.current_scene as Harbour


func _done() -> void:
	tree.current_scene.free()
	Game.save_path = path
	Game.state = previous
	Game.busy = busy
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func _ticks(count: int) -> void:
	for i in count:
		await tree.physics_frame


func _shows(pip: Pip, frame: String) -> void:
	T.eq(pip.texture.resource_path, "res://art/world/chars/pip/%s.png" % frame)
	T.eq(pip._lighting.get_shader_parameter("tex"), pip.texture)


## Sitting still with his feet on the cobbles and his shadow under him.
func _settled(h: Harbour) -> void:
	_shows(h.pip, "idle_right_0")
	T.eq(h.pip.pose, "")
	T.ok(h.pip.position.is_equal_approx(h.pip.spot + Vector3.DOWN * WorldScale.px(8)))
	T.ok(absf(h.pip._shadow.global_position.y - 0.02) < 0.001)


func test_sits_clear_of_kit_the_door_and_the_talk_prompt():
	var h := await _enter(Vector3(9.72, 0, -3.1))
	var kit := h.actor_named("kit")
	await _ticks(90)  # Wick comes to heel
	_settled(h)
	var at: Vector3 = kit.global_position + h.pip.spot
	T.ok(absf(at.x - kit.global_position.x) >= 0.6)
	T.ok(absf(at.x - h.find_child("AdaDoor").global_position.x) > 1.5)
	T.ok(absf(at.x - h.wick.global_position.x) > 1.0)
	T.ok(h.pip.flip_h, "looks at Rook")
	T.eq(h.pip.find_children("*", "CollisionObject3D", true, false), [])
	T.eq(h.pip.layers, 1 | Walker.CHAR_LAYER)
	T.eq(h.pip.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	T.ok(not h.npcs().has(h.pip))
	T.eq(h.actor_named("pip"), null)
	h.rook.face_toward(kit.global_position)
	T.eq(h._interaction_target().label, "kit")
	_done()


func test_makes_room_for_rook_and_comes_back():
	var h := await _enter(Vector3(11.75, 0, -2.6))
	h.wick.hide()  # Only Rook in the way.
	await _ticks(12)
	T.ok(h.pip.position.y > -WorldScale.px(8), "off the ground")
	T.ok(absf(h.pip._shadow.global_position.y - 0.02) < 0.001)
	await _ticks(40)
	T.eq(h.pip.spot, Pip.WEST)
	_settled(h)
	T.ok(not h.pip.flip_h, "still looking at Rook")
	h.rook.global_position = Vector3(9.9, 0, -2.8)
	await _ticks(60)
	T.eq(h.pip.spot, Pip.EAST)
	_settled(h)
	_done()


func test_shows_hides_and_rests():
	var h := await _enter(Vector3(9.72, 0, -3.1))
	Game.busy = true
	h.dialogue_pose("pip", "show")
	_shows(h.pip, "pose_show")
	await _ticks(40)
	_shows(h.pip, "pose_show")
	h.dialogue_pose("pip", "hide")
	await _ticks(40)
	_shows(h.pip, "pose_hide")
	h.dialogue_pose("pip", "rest")
	_settled(h)
	# From the button, his paws go by way of his chin.
	h.dialogue_pose("pip", "show")
	h.dialogue_pose("pip", "rest")
	_shows(h.pip, "pose_hide")
	await _ticks(24)
	_settled(h)
	_done()


func test_every_beat_can_be_cut_short():
	var h := await _enter(Vector3(9.72, 0, -3.1))
	Game.busy = true
	h.dialogue_pose("pip", "show")
	h.dialogue_pose("pip", "rest")
	h.acting.land_beat()
	_settled(h)
	# A new beat wins over the rest still playing.
	h.dialogue_pose("pip", "show")
	h.dialogue_pose("pip", "rest")
	h.dialogue_pose("pip", "show")
	await _ticks(40)
	_shows(h.pip, "pose_show")
	for beat in ["show", "hide", "rest"]:
		h.dialogue_pose("pip", beat)
		await _ticks(3)
		h.acting.finish()
		_settled(h)
		await _ticks(40)
		_settled(h)
	_done()


func test_holds_the_button_up_even_when_crowded():
	var h := await _enter(Vector3(9.72, 0, -3.1))
	Game.busy = true
	h.wick.hide()  # Otherwise she may take his other place.
	h.dialogue_pose("pip", "show")
	h.rook.global_position = Vector3(11.6, 0, -2.4)
	await _ticks(40)
	T.eq(h.pip.spot, Pip.EAST)
	_shows(h.pip, "pose_show")
	h.acting.finish()
	await _ticks(60)
	T.eq(h.pip.spot, Pip.WEST)
	_settled(h)
	_done()


func test_only_lives_on_the_quay():
	var h := await _enter(Vector3(0, 0, 2), "cottage")
	T.eq(h.pip, null)
	h.dialogue_pose("pip", "show")
	h.acting.land_beat()
	h.acting.finish()
	_done()
