extends "res://world/paper_fixtures.gd"
## Chapter 6: the lower ward under the cannery, as a dedicated cinematic set
## for Croft's account and Grace's walk. Built in local coordinates and
## dropped into the cannery world far from the walkable map.
##
## Camera reference: from +Z facing -Z at 25 degrees pitch, about 10 m wide,
## main cast at z 0.5. The yard gate at x -3.4, z 0.4 and the bend outside
## belong to the stage script, so nothing here stands in x -4 to -3.
##
## API for staging:
##   build()                      idempotent; call once after creating the node
##   stair_point(t)               a spot on the stair centreline, 0 foot to 1 landing
##   ring_bell(strength)          the WardBell pivot swings and settles
##   set_pen_open(open, seconds)  PenGate swings on its hinge (starts open)
##   drip(at, from_y)             one drop falls to `at` and rings out
##   sun_block                    shadow-only roof and walls that keep the map's
##                                sun out of the ward; hide it for a sunlit test
##   STAIR_FOOT, LANDING, PEN, PEN_FRONT, BELL_AT, HALFWAY are local points.

const WET := preload("res://world/shaders/wet_stone.gdshader")
const Calls := preload("res://prologue/call_sounds.gd")

const BACK_Z := -3.4
const STAIR_FOOT := Vector3(1.0, 0.0, -1.25)
const LANDING := Vector3(5.0, 2.4, -1.25)
const STEPS := 12
const RISE := 0.2
const RUN := (5.0 - 1.0) / 12.0
const STAIR_WIDTH := 1.1
## Halfway down: the step where Croft first sees the pens.
const HALFWAY := Vector3(2.83, 1.2, -1.25)
const PEN := Vector3(-1.5, 0.0, -2.35)
## Where someone stands to look into the open pen.
const PEN_FRONT := Vector3(-1.5, 0.0, -0.95)
const PEN_FRONT_Z := -1.3
const PEN_OPEN := 1.2
const BELL_AT := Vector3(4.55, 3.64, -3.12)
const RETURN_X := 7.6
const IRON := "434852"

var bell: Node3D
var pen_gate: Node3D
var lantern: Node3D
var sun_block: Node3D
## Looping ambient drips sound only once the cast is inside the ward.
var audio_active := false
var _bell_energy := 0.0
var _bell_t := 0.0
var _bell_player: AudioStreamPlayer3D
var _drip_players: Array[AudioStreamPlayer3D] = []
var _drip_clips: Array[AudioStreamWAV] = []
var _drip_next := 0
var _sway: Array[Node3D] = []
var _drips: Array[Dictionary] = []
var _wet_floors: Array = []
var _t := 0.0
var _gate_tween: Tween


func build() -> void:
	if get_child_count() > 0:
		return
	scenery = self
	set_notify_transform(true)
	_floor()
	_walls()
	_upper_floor()
	_stairs()
	_landing()
	_pen()
	_clutter()
	_lights()
	_sun_block()
	_build_audio()
	_drips_loop()
	_update_wet()
	set_process(true)


func _build_audio() -> void:
	_bell_player = AudioStreamPlayer3D.new()
	_bell_player.name = "WardBellAudio"
	_bell_player.bus = &"Effects"
	_bell_player.unit_size = 16.0
	_bell_player.max_db = 8.0
	_bell_player.volume_db = 8.0
	_bell_player.panning_strength = 0.65
	_bell_player.position = BELL_AT
	_bell_player.stream = Calls.ward_bell()
	add_child(_bell_player)
	_drip_clips = [Calls.drip(0), Calls.drip(1), Calls.drip(2)]
	for i in 2:
		var p := AudioStreamPlayer3D.new()
		p.name = "WardDripAudio%d" % i
		p.bus = &"Effects"
		p.unit_size = 16.0
		p.max_db = 6.0
		p.panning_strength = 0.7
		add_child(p)
		_drip_players.append(p)


func stop_audio() -> void:
	audio_active = false
	if is_instance_valid(_bell_player):
		_bell_player.stop()
	for p in _drip_players:
		if is_instance_valid(p):
			p.stop()


func _exit_tree() -> void:
	stop_audio()


# --- Staging API ------------------------------------------------------------


func stair_point(t: float) -> Vector3:
	t = clampf(t, 0.0, 1.0)
	var x := lerpf(STAIR_FOOT.x, LANDING.x, t)
	if t <= 0.0:
		return STAIR_FOOT
	var step := clampi(int((x - STAIR_FOOT.x) / RUN), 0, STEPS - 1)
	return Vector3(x, (step + 1) * RISE, STAIR_FOOT.z)


func ring_bell(strength := 1.0) -> void:
	_bell_energy = clampf(maxf(_bell_energy, strength), 0.0, 1.5)
	_bell_t = 0.0
	if is_instance_valid(_bell_player) and is_inside_tree():
		_bell_player.volume_db = 8.0 + linear_to_db(clampf(strength, 0.2, 1.2))
		_bell_player.play()


func set_pen_open(open: bool, seconds := 0.0) -> void:
	if pen_gate == null:
		return
	var angle := PEN_OPEN if open else 0.0
	if _gate_tween:
		_gate_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		pen_gate.rotation.y = angle
		return
	_gate_tween = create_tween()
	_gate_tween.tween_property(pen_gate, "rotation:y", angle, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func drip(at: Vector3, from_y := LANDING.y - 0.1) -> void:
	# Defer any looping drip at the same puddle so two drops never land together.
	for d in _drips:
		if d.loop and Vector2(d.top.x - at.x, d.top.z - at.z).length() < 0.25:
			d.clock = -1.5
			d.hit = false
	_add_drip(Vector3(at.x, from_y, at.z), at.y, 0.0, false)


# --- Ground -----------------------------------------------------------------


func _floor() -> void:
	# Yard cobbles outside the gate, worn flags inside.
	var yard := _box(Vector3(-7.7, -0.1, 1.5), Vector3(8.6, 0.2, 13.0), "cobbles_wet", "c4b6a4")
	yard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wet(yard, [])
	var flags := _box(Vector3(4.3, -0.1, 1.5), Vector3(15.4, 0.2, 13.0), "step_tread", "a9a5ab")
	flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Reflections fall straight below the warm lamps.
	_wet(flags, [Vector4(0.25, -1.62, 1.0, 0.55), Vector4(0.86, -0.58, 0.55, 0.32),
		Vector4(6.85, -3.15, 0.45, 0.35)])
	# Drain channel in front of the pens, with iron grates.
	_box(Vector3(2.6, 0.004, 1.55), Vector3(11.4, 0.012, 0.22), "rock", "3b3e47").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-1.9, 2.2, 6.0]:
		_box(Vector3(x, 0.012, 1.55), Vector3(0.52, 0.008, 0.3), "rock", "5a5e69").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floor_art("props/puddle_b", -1.75, -0.55)
	_floor_art("props/puddle_a", 0.4, -1.45)
	_floor_art("props/puddle_b", 5.3, -0.4)
	_floor_art("props/puddle_a", 3.2, 1.2)
	_floor_art("props/puddle_b", -6.4, 1.6)


func _walls() -> void:
	# Ward back wall: damp plaster over a stone plinth.
	_box(Vector3(2.3, 3.2, BACK_Z - 0.25), Vector3(10.6, 6.4, 0.5), "plaster_wall", "a3aba6")
	_box(Vector3(2.3, 0.45, BACK_Z - 0.02), Vector3(10.6, 0.9, 0.08), "stone_wall", "8e8a8f")
	# Damp runs under the high windows and from the landing.
	for run in [[-1.5, 1.7], [2.9, 1.4], [-2.35, 0.9], [4.0, 1.1]]:
		var h: float = run[1]
		_box(Vector3(run[0], 2.95 - h / 2.0, BACK_Z + 0.005), Vector3(0.3, h, 0.01), "plaster_wall", "6c7671")
	# Corner pier where the ward meets the yard wall.
	_box(Vector3(-2.82, 3.2, -3.0), Vector3(0.36, 6.4, 0.9), "quay_wall", "9c958f")
	# Right return with the plank door to the working pens. Keep it shut.
	_box(Vector3(RETURN_X + 0.15, 3.2, -1.8), Vector3(0.3, 6.4, 3.6), "plaster_wall", "98a09c")
	_box(Vector3(RETURN_X - 0.02, 0.45, -1.8), Vector3(0.06, 0.9, 3.6), "stone_wall", "8e8a8f")
	_box(Vector3(RETURN_X - 0.04, 1.05, -1.05), Vector3(0.05, 2.1, 1.0), "planks", "6b4c3c")
	for y in [0.35, 1.75]:
		_box(Vector3(RETURN_X - 0.07, y, -1.05), Vector3(0.03, 0.12, 0.96), "planks", "4f392d")
	_box(Vector3(RETURN_X - 0.08, 1.0, -0.66), Vector3(0.04, 0.06, 0.12), "rock", IRON)
	# The cannery's outer wall beyond the gate.
	_box(Vector3(-7.5, 3.2, BACK_Z - 0.25), Vector3(9.0, 6.4, 0.5), "quay_wall", "b2aaa2")
	for x in [-10.6, -7.3, -4.95]:
		_prop("weeds_wall", x, 0, BACK_Z + 0.06)
	_prop("ivy", -6.4, 3.1, BACK_Z + 0.04)
	_prop("weeds_wall", 6.9, 0, BACK_Z + 0.06, true)
	_prop("weeds_wall", -2.0, 0, BACK_Z + 0.06)
	# Dark timbers frame the shot without crossing the middle.
	for x in [-10.9, 9.6]:
		var post := _box(Vector3(x, 3.2, 4.2), Vector3(0.34, 6.4, 0.34), "planks", "3f322e")
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _upper_floor() -> void:
	# The cannery floor above the back of the ward, on one long beam.
	_box(Vector3(2.3, 5.0, -1.7), Vector3(10.6, 0.32, 0.28), "planks", "5a4134")
	for i in 8:
		_box(Vector3(-2.4 + i * 1.3, 5.25, -2.55), Vector3(0.18, 0.2, 1.7), "planks", "4e392f")
	_box(Vector3(2.3, 5.42, -2.55), Vector3(10.6, 0.14, 1.75), "planks_quiet", "6d5444")
	for x in [-0.38, 6.62]:
		_box(Vector3(x, 2.5, -1.7), Vector3(0.22, 5.0, 0.22), "planks", "5f4536")
		for side in [-1, 1]:
			var knee := _box(Vector3(x + side * 0.32, 4.6, -1.7), Vector3(0.7, 0.12, 0.12), "planks", "5a4134")
			knee.rotation.z = side * 0.72


# --- Stairs and landing -------------------------------------------------------


func _stairs() -> void:
	var z := STAIR_FOOT.z
	var front := z + STAIR_WIDTH / 2.0 + 0.04
	var back := z - STAIR_WIDTH / 2.0 - 0.04
	for i in STEPS:
		var x0 := STAIR_FOOT.x + i * RUN
		var top := (i + 1) * RISE
		var finish := "planks"
		var tint: String = ["8d6a4e", "7f5f46", "94704f", "86654a"][i % 4]
		# One replaced tread, paler than its neighbours.
		if i == 7:
			finish = "repairs"
			tint = "c8b48c"
		_box(Vector3(x0 + RUN * 0.5 + 0.02, top - 0.03, z), Vector3(RUN + 0.06, 0.06, STAIR_WIDTH), finish, tint)
		# Nosing darker where hands and boots catch it.
		_box(Vector3(x0 + 0.03, top - 0.02, z), Vector3(0.05, 0.05, STAIR_WIDTH + 0.01), "planks", "54402f")
		if finish == "planks":
			# Boots wear a paler hollow in the middle of each tread.
			_box(Vector3(x0 + RUN * 0.55, top + 0.001, z + 0.06), Vector3(RUN * 0.5, 0.004, 0.44), "planks_quiet", "c9a37c")
		# Half-height risers. The stores show through underneath.
		_box(Vector3(x0 + 0.02, top - 0.12, z), Vector3(0.035, 0.12, STAIR_WIDTH - 0.04), "planks", "4f3a2f")
	var length := Vector2(LANDING.x - STAIR_FOOT.x, LANDING.y).length()
	var slope := atan2(LANDING.y, LANDING.x - STAIR_FOOT.x)
	var mid_x := (STAIR_FOOT.x + LANDING.x) / 2.0
	for side_z in [front, back]:
		var stringer := _box(Vector3(mid_x, LANDING.y / 2.0 - 0.12, side_z), Vector3(length + 0.3, 0.3, 0.08), "planks", "5c4334")
		stringer.rotation.z = slope
	# Open side: newel, balusters and a rail polished by years of hands.
	_box(Vector3(STAIR_FOOT.x - 0.04, 0.62, front), Vector3(0.15, 1.24, 0.15), "planks", "5a3f31")
	_box(Vector3(STAIR_FOOT.x - 0.04, 1.27, front), Vector3(0.2, 0.07, 0.2), "planks", "7a5a42")
	for i in [1, 3, 5, 9, 11]:
		var bx: float = STAIR_FOOT.x + (i + 0.5) * RUN
		_box(Vector3(bx, (i + 1) * RISE + 0.47, front), Vector3(0.05, 0.94, 0.05), "planks", "6a4d3b")
	# The baluster at the seventh step snapped long ago and leans in its slot.
	var broken := _box(Vector3(STAIR_FOOT.x + 7.5 * RUN + 0.06, 8 * RISE + 0.28, front - 0.03), Vector3(0.05, 0.56, 0.05), "planks", "6a4d3b")
	broken.rotation.z = -0.38
	var rail := _box(Vector3(mid_x, LANDING.y / 2.0 + 1.05, front), Vector3(length + 0.25, 0.07, 0.08), "planks", "9b7552")
	rail.rotation.z = slope
	# Bracing in the dark under the flight.
	for x in [2.2, 3.6]:
		_box(Vector3(x, (x - STAIR_FOOT.x) / RUN * RISE / 2.0, back), Vector3(0.1, (x - STAIR_FOOT.x) / RUN * RISE, 0.1), "planks", "4a372c")


func _landing() -> void:
	_box(Vector3(5.8, 2.32, -2.05), Vector3(1.6, 0.16, 2.7), "planks", "7a5a44")
	_box(Vector3(5.8, 2.18, -0.69), Vector3(1.64, 0.26, 0.06), "planks", "54402f")
	for x in [5.05, 6.55]:
		_box(Vector3(x, 1.16, -0.78), Vector3(0.16, 2.32, 0.16), "planks", "5d4334")
	var brace := _box(Vector3(5.8, 1.7, -0.78), Vector3(1.6, 0.1, 0.08), "planks", "4a372c")
	brace.rotation.z = -0.55
	# Rail along the landing edge and its open side.
	var front := STAIR_FOOT.z + STAIR_WIDTH / 2.0 + 0.04
	for x in [5.0, 5.8, 6.56]:
		_box(Vector3(x, LANDING.y + 0.5, front), Vector3(0.09 if x == 5.0 else 0.05, 1.0, 0.09 if x == 5.0 else 0.05), "planks", "5a3f31")
	_box(Vector3(5.78, LANDING.y + 1.0, front), Vector3(1.62, 0.07, 0.08), "planks", "9b7552")
	_box(Vector3(6.56, LANDING.y + 1.0, -2.05), Vector3(0.08, 0.07, 2.7), "planks", "9b7552")
	for z in [-1.6, -2.5]:
		_box(Vector3(6.56, LANDING.y + 0.5, z), Vector3(0.05, 1.0, 0.05), "planks", "6a4d3b")
	# Door up to the top floor of the ward.
	_box(Vector3(5.8, LANDING.y + 1.1, BACK_Z + 0.05), Vector3(1.62, 2.2, 0.12), "planks", "506967")
	for height in [0.55, 1.62]:
		_box(Vector3(5.8, LANDING.y + height, BACK_Z + 0.13), Vector3(1.45, 0.12, 0.08), "planks", "46372c")
	_box(Vector3(6.35, LANDING.y + 1.0, BACK_Z + 0.17), Vector3(0.18, 0.08, 0.1), "planks", "c39765")
	for side in [-1, 1]:
		_box(Vector3(5.8 + side * 0.86, LANDING.y + 1.12, BACK_Z + 0.06), Vector3(0.14, 2.24, 0.12), "planks", "4c382c")
	_box(Vector3(5.8, LANDING.y + 2.28, BACK_Z + 0.06), Vector3(1.86, 0.16, 0.14), "planks", "4c382c")
	# The ward bell on its bracket by the door, wired to the floor above.
	_box(Vector3(BELL_AT.x, BELL_AT.y + 0.02, BACK_Z + 0.03), Vector3(0.18, 0.26, 0.05), "planks", "5b4133")
	_box(Vector3(BELL_AT.x, BELL_AT.y + 0.02, BACK_Z + 0.16), Vector3(0.06, 0.06, 0.3), "rock", IRON)
	_box(Vector3(BELL_AT.x, 4.4, BACK_Z + 0.04), Vector3(0.016, 1.5, 0.016), "rock", "2c2f36")
	bell = Node3D.new()
	bell.name = "WardBell"
	bell.position = BELL_AT
	add_child(bell)
	var dome := _hanging_sprite("props/ward_bell")
	dome.name = "Bell"
	bell.add_child(dome)


func _hanging_sprite(key: String) -> Sprite3D:
	var sprite := WorldScale.sprite(_tex(key))
	# Hang from the pivot instead of standing on it, and swing in the
	# picture plane: the camera never yaws on this set.
	sprite.offset.y = -sprite.texture.get_height() / 2.0
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	return sprite


# --- The pen ----------------------------------------------------------------


func _pen() -> void:
	var x0 := PEN.x - 1.1
	var x1 := PEN.x + 1.1
	var depth := PEN_FRONT_Z - BACK_Z
	var zc := (PEN_FRONT_Z + BACK_Z) / 2.0
	_box(Vector3(PEN.x, 0.03, zc), Vector3(2.2, 0.06, depth), "planks_quiet", "8a7a68").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [x0, x1]:
		_box(Vector3(x, 0.45, zc), Vector3(0.06, 0.9, depth), "office_boards", "6f6a62")
		_box(Vector3(x, 1.62, zc), Vector3(0.07, 0.07, depth), "rock", IRON)
		var bars := int(depth / 0.16)
		for k in bars:
			_box(Vector3(x, 1.26, BACK_Z + 0.12 + k * 0.16), Vector3(0.035, 0.72, 0.035), "rock", IRON)
		_box(Vector3(x, 0.86, PEN_FRONT_Z), Vector3(0.12, 1.72, 0.12), "planks", "5c4133")
	# Fixed front bars up to the gate.
	var hinge := x1 - 0.07
	var leaf := 0.92
	var panel_end := hinge - leaf - 0.02
	for y in [0.08, 0.85, 1.6]:
		_box(Vector3((x0 + panel_end) / 2.0, y, PEN_FRONT_Z), Vector3(panel_end - x0, 0.06, 0.06), "rock", IRON)
	var bx := x0 + 0.13
	while bx < panel_end - 0.04:
		_box(Vector3(bx, 0.84, PEN_FRONT_Z), Vector3(0.035, 1.52, 0.035), "rock", IRON)
		bx += 0.13
	_box(Vector3(panel_end, 0.84, PEN_FRONT_Z), Vector3(0.07, 1.68, 0.07), "rock", IRON)
	# The gate leaf swings on its hinge. It stands open.
	pen_gate = Node3D.new()
	pen_gate.name = "PenGate"
	pen_gate.position = Vector3(hinge, 0, PEN_FRONT_Z)
	add_child(pen_gate)
	var parts: Array[Node3D] = []
	for y in [0.1, 0.86, 1.58]:
		parts.append(_box(Vector3(-leaf / 2.0, y, 0), Vector3(leaf, 0.06, 0.06), "rock", IRON))
	var gx := -0.06
	while gx > -leaf:
		parts.append(_box(Vector3(gx, 0.84, 0), Vector3(0.035, 1.48, 0.035), "rock", IRON))
		gx -= 0.13
	parts.append(_box(Vector3(-leaf + 0.03, 0.84, 0), Vector3(0.06, 1.6, 0.06), "rock", IRON))
	parts.append(_box(Vector3(-leaf + 0.08, 0.92, 0.05), Vector3(0.14, 0.05, 0.05), "rock", "6b6f78"))
	for part in parts:
		part.reparent(pen_gate, false)
	pen_gate.rotation.y = PEN_OPEN
	# Empty. A bed and a bowl, nothing else.
	_prop("ward_bed", PEN.x - 0.32, 0.06, BACK_Z + 0.62)
	_prop("ward_bowl", PEN.x + 0.58, 0.06, PEN_FRONT_Z - 0.38)
	_box(Vector3(PEN.x + 0.45, 0.7, BACK_Z + 0.03), Vector3(0.1, 0.1, 0.05), "rock", IRON)


# --- Dressing ---------------------------------------------------------------


func _clutter() -> void:
	# Under the stairs: stores, leads and the first-aid box.
	_prop("room_sack", 1.85, 0, -2.6)
	_prop("room_sack", 2.35, 0, -3.0, true)
	_prop("room_crates", 3.2, 0, -2.95)
	_prop("straw_bales", 4.25, 0, -3.05, true)
	_prop("lead_hooks", 2.05, 1.3, BACK_Z + 0.04)
	_prop("ward_rota", 1.3, 1.42, BACK_Z + 0.05)  # Clear of everyone's hat in every shot.
	_prop("first_aid", 0.3, 1.62, BACK_Z + 0.05)
	_box(Vector3(0.35, 1.36, BACK_Z + 0.16), Vector3(1.2, 0.05, 0.3), "planks", "6e513e")
	_prop("repair_tools", 0.62, 1.39, BACK_Z + 0.18)
	_prop("wash_pail", 0.15, 0, -2.25)
	# Under the landing and beside it.
	_prop("barrels", 5.85, 0, -2.85)
	_prop("ward_keys", 5.05, 1.48, -0.68)
	_prop("wash_pail", 6.95, 0, -0.32, true)
	_prop("cannery_pulley", 7.0, 3.15, -1.62, true)
	# Slop trough against the return, a tap above it.
	_box(Vector3(7.12, 0.3, -2.4), Vector3(0.8, 0.6, 1.2), "stone_wall", "8c8784")
	_box(Vector3(7.12, 0.58, -2.4), Vector3(0.62, 0.02, 1.0), "rock", "3c4a57")
	_box(Vector3(RETURN_X - 0.1, 1.15, -2.4), Vector3(0.2, 0.05, 0.05), "rock", IRON)
	_box(Vector3(RETURN_X - 0.06, 1.6, -2.4), Vector3(0.04, 0.9, 0.04), "rock", IRON)
	# Outside: the cannery yard along the wall.
	_prop("crates", -9.2, 0, -2.75)
	_prop("barrel", -7.6, 0, -2.95)
	_prop("lobster_pots", -10.9, 0, -2.4, true)


func _lights() -> void:
	# Grey day through two high, grimy windows.
	_high_window(-1.5, 3.0, 0.85)
	_high_window(2.9, 3.25, 0.65)
	# A hurricane lantern hangs from the beam over the aisle by the pen.
	lantern = Node3D.new()
	lantern.name = "AisleLantern"
	lantern.position = Vector3(0.25, 4.84, -1.66)
	add_child(lantern)
	var chain := _box(Vector3(0, -0.36, 0), Vector3(0.02, 0.72, 0.02), "rock", "2c2f36")
	chain.reparent(lantern, false)
	var glass := _hanging_sprite("props/lantern_hanging")
	glass.position.y = -0.72
	glass.shaded = false
	glass.modulate = Color(1.25, 1.12, 0.95)
	lantern.add_child(glass)
	var flame := _light(Vector3.ZERO, "ffb062", 2.3, 5.6, true)
	flame.name = "AisleLanternLight"
	flame.reparent(lantern, false)
	flame.position = Vector3(0, -1.72, 0.06)
	flame.set_meta("preset_shadow", true)
	flame.shadow_enabled = Game.options.graphics != "low"
	flame.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	flame.shadow_bias = 0.05
	_sway.append(lantern)
	# Storm lantern on the newel post.
	var storm := _prop("storm_lantern", STAIR_FOOT.x - 0.04, 1.31, STAIR_FOOT.z + STAIR_WIDTH / 2.0 + 0.06)
	storm.shaded = false
	storm.modulate = Color(1.3, 1.15, 0.95)
	_light(Vector3(STAIR_FOOT.x - 0.04, 1.55, STAIR_FOOT.z + 0.75), "ffbf73", 1.0, 3.2, true).name = "NewelLanternLight"
	# Candle sconce by the landing door.
	var sconce := _prop("sconce", 6.85, 2.75, BACK_Z + 0.06)
	sconce.shaded = false
	_light(Vector3(6.85, 3.45, BACK_Z + 0.3), "ffc27a", 0.9, 3.4, true).name = "LandingSconceLight"
	# Daylight spilling in through the yard gate the stage script builds.
	_light(Vector3(-3.7, 1.7, 0.4), "dbe6ec", 1.4, 5.2).name = "GateDaylight"


func _high_window(x: float, y: float, dim: float) -> void:
	var pane := _prop("cannery_window", x, y, BACK_Z + 0.03)
	pane.scale = Vector3(0.5, 0.5, 1)
	pane.shaded = false
	pane.modulate = Color(1.2, 1.26, 1.32)
	_box(Vector3(x, y - 0.03, BACK_Z + 0.08), Vector3(1.7, 0.08, 0.18), "stone_wall", "b5aea6")
	var light := _light(Vector3(x, y + 0.55, BACK_Z + 0.45), "cfdde6", 2.4, 6.0)
	light.name = "WardWindow%d" % roundi(x * 10)
	var haze := Air.new()
	haze.setup(light, true)
	light.add_child(haze)
	# Keep these shafts out of the cannery map's own fixture count.
	haze.name = "WardShaft"
	haze.dim = dim


## The ward is under the cannery. Invisible slabs shade it from the map's
## sun so only the windows, lamps and the open gate light it.
func _sun_block() -> void:
	sun_block = Node3D.new()
	sun_block.name = "SunBlock"
	add_child(sun_block)
	var slabs := [
		[Vector3(2.4, 8.6, 0.0), Vector3(11.0, 0.4, 7.6)],
		[Vector3(2.4, 4.3, 3.7), Vector3(11.0, 8.6, 0.3)],
		[Vector3(RETURN_X + 0.45, 4.3, 0.0), Vector3(0.3, 8.6, 7.6)],
	]
	for slab in slabs:
		var block := _box(slab[0], slab[1], "rock", "000000")
		block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		block.reparent(sun_block, false)


# --- Water ------------------------------------------------------------------


func _wet(block: MeshInstance3D, lamps: Array) -> void:
	var base := block.material_override as StandardMaterial3D
	var finish := base.albedo_texture.resource_path.get_file().get_basename()
	var sheen := ShaderMaterial.new()
	sheen.shader = WET
	sheen.set_shader_parameter("stone", base.albedo_texture)
	sheen.set_shader_parameter("normals", base.normal_texture)
	sheen.set_shader_parameter("normal_depth", base.normal_scale)
	sheen.set_shader_parameter("roughness", 0.6)
	sheen.set_shader_parameter("relief", _tex("heights/" + finish))
	sheen.set_shader_parameter("variation", _tex("heights/stone_wall"))
	sheen.set_shader_parameter("density", WorldScale.TEXELS_PER_METRE)
	block.material_override = sheen
	_wet_floors.append([sheen, lamps])


## The wet-stone shader works in world space. Move the reflections with the set.
func _update_wet() -> void:
	var origin := global_position if is_inside_tree() else position
	for entry in _wet_floors:
		var sources := PackedVector4Array()
		for s: Vector4 in entry[1]:
			sources.append(Vector4(s.x + origin.x, s.y + origin.z, s.z, s.w))
		var count := mini(8, sources.size())
		sources.resize(8)
		var sheen: ShaderMaterial = entry[0]
		sheen.set_shader_parameter("source_count", count)
		sheen.set_shader_parameter("sources", sources)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_TRANSFORM_CHANGED:
		_update_wet()


func _drips_loop() -> void:
	# From the beam by the pen into the puddle at the stair foot.
	_add_drip(Vector3(0.4, 4.84, -1.45), 0.0, 3.4, true)
	# Off the landing lip.
	_add_drip(Vector3(5.3, 2.1, -0.4), 0.0, 4.6, true, 1.9)


func _add_drip(top: Vector3, floor_y: float, period: float, loop: bool, delay := 0.0) -> void:
	var drop := WorldScale.sprite(_tex("fx/rain_streak"))
	drop.shaded = false
	drop.modulate = Color(0.86, 0.93, 1.0)
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop.position = top
	drop.visible = false
	add_child(drop)
	var ring := WorldScale.sprite(_tex("fx/ripple_0"))
	ring.shaded = false
	ring.modulate = Color(0.8, 0.88, 0.95)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(top.x, floor_y + 0.01, top.z)
	ring.visible = false
	add_child(ring)
	_drips.append({"drop": drop, "ring": ring, "top": top, "floor": floor_y,
		"fall": sqrt(2.0 * maxf(0.05, top.y - floor_y) / 9.8), "period": period,
		"clock": -delay, "loop": loop, "hit": false})


func _play_drip(d: Dictionary) -> void:
	if _drip_players.is_empty() or _drip_clips.is_empty() or not is_inside_tree():
		return
	if d.loop and not audio_active:
		return
	var player: AudioStreamPlayer3D = null
	for p in _drip_players:
		if not p.playing:
			player = p
			break
	if player == null:
		return
	var top: Vector3 = d.top
	player.position = Vector3(top.x, float(d.floor) + 0.05, top.z)
	player.stream = _drip_clips[_drip_next % _drip_clips.size()]
	_drip_next += 1
	# Looping drips sit gently at about -24 dB peak (clip peak is ~-16.5 dBFS);
	# the scripted beat drip sits ~10 dB clearer.
	player.volume_db = -8.0 if d.loop else 2.0
	player.play()


func _step_drip(d: Dictionary, delta: float) -> bool:
	d.clock += delta
	var clock: float = d.clock
	var drop: Sprite3D = d.drop
	var ring: Sprite3D = d.ring
	var fall: float = d.fall
	drop.visible = clock >= 0.0 and clock < fall
	if drop.visible:
		var top: Vector3 = d.top
		drop.position.y = top.y - 4.9 * clock * clock
	var since := clock - fall
	if since >= 0.0 and not d.hit:
		d.hit = true
		_play_drip(d)
	ring.visible = since >= 0.0 and since < 0.44
	if ring.visible:
		ring.texture = _tex("fx/ripple_%d" % mini(3, int(since / 0.11)))
	if clock >= maxf(d.period, fall + 0.45):
		if not d.loop:
			drop.queue_free()
			ring.queue_free()
			return false
		d.clock = 0.0
		d.hit = false
	return true


func _process(delta: float) -> void:
	_t += delta
	for i in _sway.size():
		_sway[i].rotation.z = 0.03 * sin(_t * 1.1 + i * 1.7)
	if bell:
		if _bell_energy > 0.002:
			_bell_t += delta
			bell.rotation.z = _bell_energy * 0.36 * sin(_bell_t * 15.0)
			_bell_energy *= exp(-delta * 1.7)
		else:
			_bell_energy = 0.0
			bell.rotation.z = 0.0
	for d in _drips.duplicate():
		if not _step_drip(d, delta):
			_drips.erase(d)
