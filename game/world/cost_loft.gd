extends "res://world/cutaway.gd"
## Chapter 7 crew ending, "That evening": the net loft over the crew's store,
## as a dedicated cinematic set. Added under Harbour far from the walkable
## map; the real walkers and follow camera stay where they were.
##
##   begin()      builds the loft, takes the camera, plays the opening beat
##                (the woman unfolds a blanket, Kit opens two carriers)
##   cue(id)      "nose"  the little one looks out, Wick backs off
##                "foot"  it turns twice and lies on the woman's foot
##                "chin"  Kit reaches down, Wick puts her chin in her hand
##                Each cue first finishes the one before, so skipping is safe.
##   close()      gives the old camera back and frees the set
##
## Local space: floor y = 0, camera from +Z, back wall at z -2.4. Evening:
## a blue window at the back left, one hanging lantern over the blanket.
const Cast := preload("res://world/cost_loft_cast.gd")
const BACK_Z := -2.4
const WALL_H := 3.6
const BEAM_Y := 2.95
const WOOD := "5b4537"
const DARK := "3a2d2a"

var lantern: Node3D
var _t := 0.0


func begin() -> void:
	_enter(160)
	_build()
	var crew := Cast.new()
	cast = crew
	add_child(crew)
	crew.build_loft()
	_camera("LoftCamera", 18.2, 4.5, 0.04)
	_shot(Vector3(0.3, 0.62, -0.4), 22, -2, 21)
	camera.make_current()
	# A slow push in while the blanket goes down.
	_shot(Vector3(0.25, 0.55, -0.35), 22, 0, 18.5, 5.0)
	crew.open_scene()
	set_process(true)


func cue(id: String) -> void:
	_finish_move()
	match id:
		"nose":
			_shot(Vector3(0.35, 0.42, -0.3), 19, 7, 13.5, 0.8)
		"foot":
			_shot(Vector3(-0.6, 0.36, -0.08), 24, -7, 14.5, 1.1)
		"chin":
			_shot(Vector3(1.0, 0.5, -0.2), 20, 9, 14.5, 1.0)
		_:
			return
	cast.cue(id)


## The hanging lantern drifts a little in the draught from the door below.
func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(lantern):
		lantern.rotation.z = sin(_t * 0.9) * 0.035
		lantern.rotation.x = sin(_t * 0.63 + 1.1) * 0.02


# --- The loft ---------------------------------------------------------------


func _build() -> void:
	_floor()
	_walls()
	_roof()
	_gear()
	_lights()


func _floor() -> void:
	var boards := _box(Vector3(0, -0.1, -0.1), Vector3(12.0, 0.2, 9.0), "decking", "8f705a")
	boards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The hatch from the store below, shut, at the front right.
	_box(Vector3(3.15, 0.006, 1.05), Vector3(1.1, 0.012, 0.9), "planks", "4c3a30").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Vector3(3.15, 0.016, 0.62), Vector3(0.16, 0.012, 0.05), "rock", "434852").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floor_art("props/cottage_mat", -2.35, 0.75)


func _walls() -> void:
	# Weatherboard back wall under the roof, darker below the dado rail.
	_box(Vector3(0, WALL_H / 2.0, BACK_Z - 0.2), Vector3(12.0, WALL_H, 0.4), "planks_quiet", "7a5d49")
	_box(Vector3(0, 0.55, BACK_Z + 0.01), Vector3(12.0, 1.1, 0.04), "planks", "5e4639")
	_box(Vector3(0, 1.12, BACK_Z + 0.04), Vector3(12.0, 0.07, 0.08), "planks", DARK)
	# Studs and a wall plate tie it together.
	for x in [-3.35, 2.75]:
		_box(Vector3(x, WALL_H / 2.0, BACK_Z + 0.06), Vector3(0.2, WALL_H, 0.14), "planks", WOOD)
	_box(Vector3(0, BEAM_Y, BACK_Z + 0.08), Vector3(12.0, 0.22, 0.18), "planks", DARK)
	# Pegs with oilskins and floats.
	_box(Vector3(-0.2, 1.72, BACK_Z + 0.05), Vector3(2.6, 0.09, 0.08), "planks", WOOD)
	_prop("lead_hooks", -0.75, 1.3, BACK_Z + 0.08)
	_prop("dock_gloves", 0.45, 1.5, BACK_Z + 0.08)
	# Dark posts in the foreground frame the shot without crossing it.
	for x in [-4.6, 4.5]:
		var post := _box(Vector3(x, WALL_H / 2.0, 2.3), Vector3(0.32, WALL_H, 0.32), "planks", "33282a")
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _roof() -> void:
	_box(Vector3(0, WALL_H + 0.6, BACK_Z - 0.22), Vector3(16, 2, 0.22), "planks", DARK)
	for i in 7:
		var rafter := _box(Vector3(-4.2 + i * 1.4, BEAM_Y + 0.5, BACK_Z + 0.2), Vector3(0.14, 1.3, 0.14), "planks", WOOD)
		rafter.rotation.x = -0.75
	_box(Vector3(0, WALL_H - 0.05, BACK_Z + 0.55), Vector3(12.0, 0.1, 1.0), "slate_roof", "403434")


func _gear() -> void:
	# Left: nets in a crate, a coil of line, the crew's own lamp on a box.
	_prop("net", -3.55, 0, -1.75)
	_prop("towline", -2.7, 0, -2.0)
	_prop("room_crates", -3.75, 0, -0.85, true)
	_prop("room_stool", -1.75, 0, -1.6)
	# Right: pots stacked by the wall, a net drying from the rafters.
	_prop("lobster_pots", 3.75, 0, -1.75, true)
	_prop("fg_net_hanging", 3.55, 0.25, BACK_Z + 0.12)
	_prop("wicker_basket", -1.95, 0, 0.35)
	_prop("laundry_folded", -1.95, 0.42, 0.37)
	_prop("barrel", 4.0, 0, -0.55)


func _lights() -> void:
	# Blue evening through the back window.
	_window(-2.15, BACK_Z + 0.02, false, 0.7)
	# One lantern on the tie beam, over the blanket and the carriers.
	var glass := WorldScale.sprite(_tex("props/lantern_hanging"))
	glass.position.y = -1.41
	glass.modulate = Color(1.3, 1.15, 0.95)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern = _hanging_lantern("LoftLantern", Vector3(0.35, BEAM_Y - 0.1, -0.55), glass, Vector3(0, -1.12, 0.08), 2.4, 5.2)
	_air(lantern.get_node("LoftLanternLight"), false)
	_light(Vector3(-1.08, 0.9, 1.02), "f8c786", 0.48, 1.9).name = "BlanketBounce"
	# The crew's storm lantern on the crate, low and warm on the left.
	var storm := _prop("storm_lantern", -3.75, 0.62, -0.8)
	storm.shaded = false
	storm.modulate = Color(1.3, 1.15, 0.95)
	_light(Vector3(-3.7, 0.95, -0.5), "ffbf73", 0.9, 3.0, true).name = "LoftStormLight"
	# A little bounce off the floor so faces are not lost under the lamp.
	_light(Vector3(0.4, 0.35, 1.2), "c99b7a", 0.95, 4.5).name = "LoftBounce"
