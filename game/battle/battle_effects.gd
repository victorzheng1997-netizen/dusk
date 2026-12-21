class_name BattleEffects
extends Node3D
## One short-range light travels with the move and a second stays where it
## lands. Effects and tweens live only as long as this encounter. All
## positions use the stage's local space, and loose pieces fall to its floor.

const FX := "res://art/world/battle/effects/"
const WARM := Color("#F8C786")
const SEA := Color("#A0CADA")
const MOSS := Color("#9A8968")
const VOICE := Color("#BCA6D9")
const FRONT := Vector3(0, 0, 0.12)
const GRAVITY := 7.5
## Kicked up from the ground, so as dim and cool as the ground is.
const DUST := Color("#8C8A93")
const PUDDLE := Color("#7C9AAC")
var _light := OmniLight3D.new()
var _contact := OmniLight3D.new()
var _pulse: Tween
var _landed: Tween
var _materials := {}
var _wake: Tween
var _surfaces: Array[MeshInstance3D] = []
var _mist: ShaderMaterial
var _shade: Tween
var _grade: ColorRect
var bold := BoldMoves.new(self)
var staging := preload("res://battle/move_staging.gd").new(self)


func _ready() -> void:
	for light: OmniLight3D in [_light, _contact]:
		light.light_energy = 0.0
		light.light_specular = 0.0
		light.light_volumetric_fog_energy = 0.0
		light.shadow_enabled = false
		light.omni_range = 2.4
		light.hide()
		add_child(light)
	_light.omni_range = 3.2


## Loose pieces at each graphics preset.
func some(count: int) -> int:
	return ceili(count * 0.5) if Game.options.graphics == "low" else count


## Rides along with the projectile, so it lights the stones it passes and
## swings both fighters' shadows behind them. High and Max cast shadows.
func _glow(origin: Vector3, end: Vector3, tint: Color, energy: float, duration: float, arc := 0.0) -> void:
	if _pulse:
		_pulse.kill()
	var maximum := Game.options.graphics == "max"
	_light.omni_range = 4.6 if maximum else 3.2
	_light.light_specular = 0.65 if maximum else 0.0
	_light.light_volumetric_fog_energy = 0.55 if maximum else 0.0
	_light.light_color = tint
	_light.position = origin + Vector3.BACK * 0.53
	_light.shadow_enabled = Game.options.graphics in ["high", "max"]
	_light.show()
	_light.reset_physics_interpolation()
	_pulse = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pulse.tween_property(_light, "light_energy", energy, minf(0.1, duration * 0.5)).from(0.0)
	_pulse.parallel().tween_method(func(u: float):
		_light.position = origin.lerp(end, u) + Vector3(0, 4.0 * arc * u * (1.0 - u), 0.53)
	, 0.0, 1.0, duration)
	_pulse.tween_property(_light, "light_energy", 0.0, 0.17).set_trans(Tween.TRANS_SINE)
	_pulse.tween_callback(_light.hide)


## Low and close to the stone, where the blow landed. It comes up over three
## ticks and sinks slowly. Fire smoulders a moment longer than the rest.
func _land(at: Vector3, tint: Color, energy: float, fade: float) -> void:
	if _landed:
		_landed.kill()
	var maximum := Game.options.graphics == "max"
	_contact.omni_range = 3.65 if maximum else 2.4
	_contact.light_specular = 0.8 if maximum else 0.0
	if maximum:
		fade *= 1.55
	_contact.light_color = tint
	_contact.position = at + Vector3(0, -0.14, 0.5)
	_contact.show()
	_contact.reset_physics_interpolation()
	_landed = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_landed.tween_property(_contact, "light_energy", energy, 0.05).from(0.0)
	_landed.tween_property(_contact, "light_energy", energy * 0.4, fade * 0.4).set_trans(Tween.TRANS_SINE)
	_landed.tween_property(_contact, "light_energy", 0.0, fade * 0.6).set_trans(Tween.TRANS_SINE)
	_landed.tween_callback(_contact.hide)


## A name ending in "^" is the same picture stood on end, so a fireball's tail
## becomes a flame.
func _material(key: String, flat := false) -> ShaderMaterial:
	var id := key + ("_flat" if flat else "")
	if not _materials.has(id):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://world/shaders/fx.gdshader")
		var path := (FX if not key.begins_with("@") else "res://art/world/fx/") + key.trim_prefix("@").trim_suffix("^") + ".png"
		var picture: Texture2D = preload("res://art/world/props/bank_roots.png") if key == "roots" else load(path)
		if key.ends_with("^"):
			var turned := picture.get_image()
			turned.rotate_90(CLOCKWISE)
			picture = ImageTexture.create_from_image(turned)
		mat.set_shader_parameter("f0", picture)
		mat.set_shader_parameter("energy", 1.55)
		if flat:
			mat.set_shader_parameter("billboard", 0)
		_materials[id] = mat
	return _materials[id]


func _card(key: String, tint: Color, flip: bool, flat := false) -> Sprite3D:
	var material := _material(key, flat)
	var s := WorldScale.sprite(material.get_shader_parameter("f0"))
	s.offset = Vector2.ZERO
	s.material_override = material
	s.modulate = tint
	s.flip_h = flip
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.hide()
	add_child(s)
	return s


## A moving sprite with a parabolic arc. Fade on the source texel grid.
func _fly(key: String, origin: Vector3, end: Vector3, duration: float, arc := 0.0,
		delay := 0.0, tint := Color.WHITE, flip := false, size := 1.0) -> void:
	var s := _card(key, tint, flip)
	s.pixel_size *= size
	s.position = origin
	s.reset_physics_interpolation()
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if delay > 0.0:
		t.tween_interval(delay)
		t.tween_callback(s.show)
	else:
		s.show()
	t.tween_method(func(u: float):
		s.position = origin.lerp(end, u) + Vector3.UP * (4.0 * arc * u * (1.0 - u))
		s.modulate.a = 1.0 - smoothstep(0.72, 1.0, u)
	, 0.0, 1.0, duration)
	t.tween_callback(s.queue_free)


## One pass through `keys` as it goes from `origin` to `end`. `look` can have
## a tint, flip, delay, loops, the point where it starts to fade, and an ease
## below 1 to arrive early and drift.
## "flat" lays it on the ground, stretched so the low camera sees it as drawn.
func roll(keys: Array, origin: Vector3, end: Vector3, duration: float, look := {}) -> void:
	var flat: bool = look.get("flat", false)
	var s := _card(keys[0], look.get("tint", Color.WHITE), look.get("flip", false), flat)
	s.pixel_size *= look.get("size", 1.0)
	if flat:
		s.rotation.x = -PI * 0.5
		var cam := get_viewport().get_camera_3d()
		s.scale.y = 1.0 / maxf(sin(absf(cam.global_rotation.x)) if cam else 0.0, 0.24)
	s.position = origin
	s.reset_physics_interpolation()
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if look.get("delay", 0.0) > 0.0:
		t.tween_interval(look.delay)
	t.tween_callback(s.show)
	var frames := keys.size() * int(look.get("loops", 1))
	t.tween_method(func(u: float):
		var key: String = keys[mini(int(u * frames), frames - 1) % keys.size()]
		s.material_override = _material(key, flat)
		s.texture = s.material_override.get_shader_parameter("f0")
		s.position = origin.lerp(end, pow(u, look.get("ease", 1.0)))
		s.modulate.a = 1.0 - smoothstep(look.get("fade", 0.72), 1.0, u)
	, 0.0, 1.0, duration)
	t.tween_callback(s.queue_free)


static func _texel(p: Vector3) -> Vector3:
	return p.snappedf(1.0 / WorldScale.TEXELS_PER_METRE)


## Throw pieces off `at` and let them drop to the stone. Solid ones bounce
## once. Water breaks where it lands. Each one's path comes from its number,
## so a fight never touches the game's random sequence.
func _shed(keys: Array, at: Vector3, away: Vector3, count: int, tint: Color, power := 1.0, wet := false) -> void:
	var ground := 0.04
	for i in some(count):
		var a := fposmod(i * 0.618, 1.0)
		var b := fposmod(i * 0.414 + 0.3, 1.0)
		var speed := away * lerpf(0.2, 2.5, a) * power
		speed += Vector3(0, lerpf(0.8, 2.9, b) * power, lerpf(-0.8, 1.3, fposmod(i * 0.755, 1.0)) * power)
		var drop := maxf(at.y - ground, 0.0)
		var lands := (speed.y + sqrt(speed.y * speed.y + 2.0 * GRAVITY * drop)) / GRAVITY
		var hop := 0.0 if wet else minf(0.17, lands * 0.4)
		var s := _card(keys[i % keys.size()], tint, i % 2 == 1)
		s.position = _texel(at)
		s.reset_physics_interpolation()
		s.show()
		var rest := at + speed * lands
		rest.y = ground
		var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		t.tween_method(func(time: float):
			s.position = _texel(at + speed * time + Vector3.DOWN * GRAVITY * 0.5 * time * time)
		, 0.0, lands, lands)
		if wet:
			if i % 3 == 0:
				t.tween_callback(_fly.bind("@splash_%d" % (i % 2), rest, rest, 0.15, 0.0, 0.0, tint))
		else:
			t.tween_method(func(u: float):
				s.position = _texel(rest + Vector3(speed.x * hop * 0.4 * u, 0.28 * hop * 4.0 * u * (1.0 - u), 0))
			, 0.0, 1.0, hop)
			t.tween_property(s, "modulate:a", 0.0, 0.08 + 0.2 * b)
		t.tween_callback(s.queue_free)


## Weight on the stones: a push-off, a landing or a skid.
func scuff(at: Vector3, away: Vector3, count: int, wet: bool, power := 0.5) -> void:
	_shed(["@dust"], Vector3(at.x, 0.06, at.z) + FRONT, away, count, PUDDLE if wet else DUST, power, wet)


## Breath drawn before a cast. The motes close on the place it leaves from.
func gather(s: BattleFighter, move: String, time: float) -> void:
	if BoldMoves.has(move):
		bold.gather(s, move, time)
		return
	if move not in ["ember_flick", "brine_spray", "gust", "banked_coal", "marsh_snare", "undertow", "cinder_scatter", "scalding_jet", "kindle", "tailwind", "downdraft"]:
		return
	var at := mouth(s)
	var fire := move in ["ember_flick", "banked_coal", "cinder_scatter", "kindle"]
	var marsh := move == "marsh_snare"
	var tint := WARM if fire else (MOSS if marsh else SEA)
	var card := "@ember_a" if fire else ("@leaf_0" if marsh or move == "tailwind" else "@dust")
	for i in some(7):
		var ray := Vector3(cos(i * 2.4), sin(i * 2.4) * 0.8, 0) * (0.34 + 0.05 * (i % 3))
		_fly(card, at + ray, at, time * (0.7 + 0.1 * (i % 3)), 0, 0, tint)


func mouth(s: BattleFighter) -> Vector3:
	var height := 0.9
	var reach := 0.52
	match s.species:
		"sootmouse":
			height = 0.59
			reach = 0.23
		"steamussel":
			height = 0.44
			reach = 0.38
		"bellfry":
			height = 0.95
			reach = 0.28
		"thistlehop", "cindermoor": height = 0.71
		"rivetusk":
			height = 1.12
			reach = 0.67
		"briarhound": height = 1.39
		"tinclaw": height = 0.65
		"kilnback": height = 0.48
		"fenlure": height = 1.28
		"cairnram": height = 1.08
		"breakwater":
			height = 0.94
			reach = 0.48
	return s.position + s.forward * reach + Vector3.UP * height + FRONT


## `crowd` is everyone it reaches, for the moves that reach more than one.
func launch(s: BattleFighter, target: BattleFighter, move: String, flight: float, crowd := []) -> void:
	if staging.cast(s, target, move, flight, crowd if crowd else [target]):
		return
	if BoldMoves.has(move):
		bold.launch(s, crowd if crowd else [target], move, flight)
		return
	var d := s.forward
	var start := mouth(s)
	var end := target.position - d * 0.24 + Vector3.UP * 0.59 + FRONT
	match move:
		"tailwind":
			_lift(s, crowd, flight)
		"hold_fast", "shell_up", "smouldercoat", "behind_me":
			var foot := s.position + FRONT + Vector3.UP * 0.05
			var shell := move == "shell_up"
			var tint := SEA if shell else WARM
			_fly("ward", foot, foot + Vector3.UP * 0.24, 0.43, 0.0, 0.0, tint, s.flip_h, 1.2)
			if move == "smouldercoat":
				_shed(["@ember_a", "@ember_b"], foot, -d, 9, WARM, 0.75)
			if shell:
				_fly("shards", foot + d * 0.38, foot + d * 0.53 + Vector3.UP * 0.82, 0.38, 0.1)
			for i in 8:
				var p := _texel(foot + Vector3.RIGHT * ((i - 3.5) * 0.21))
				_fly("@dust", p, p + Vector3.UP * (0.65 + 0.12 * (i % 3)), 0.4, 0, 0.02 * (i % 3), tint)
			_glow(foot, foot + Vector3.UP * 0.44, tint, 1.0, 0.26)
		"mourning_cry", "echo_chamber":
			var bird := move == "mourning_cry"
			var tint := SEA if bird or move == "echo_chamber" else VOICE
			_fly("cry", start, end, flight, 0.3 if bird else -0.14, 0, tint, s.flip_h)
			_fly("cry", start, end, flight, 0.18 if bird else -0.08, 0.095, tint, s.flip_h, 0.6)
			if bird:
				_fly("feather", start, end + Vector3.DOWN * 0.47, 0.59, 0.35)
			_glow(start, end, tint, 0.85, flight)
		"ember_flick", "brine_spray", "gust", "banked_coal", "marsh_snare", "undertow", "cinder_scatter", "scalding_jet":
			var fire := move in ["ember_flick", "banked_coal", "cinder_scatter", "kindle"]
			var gust := move == "gust"
			var marsh := move == "marsh_snare"
			var tint := WARM if fire else (MOSS if marsh else SEA)
			var arc := 0.32 if move == "banked_coal" else (0.27 if fire else (0.06 if gust else (0.12 if marsh else 0.18)))
			var key := "fire" if fire else ("wind" if (gust or marsh) else "brine")
			_fly(key, start, end, flight, arc, 0.0, MOSS if marsh else Color.WHITE, s.flip_h, {"banked_coal": 1.15, "undertow": 1.15}.get(move, 1.0))
			for i in some(8):
				var tex := "@ember_b" if fire else ("@leaf_%d" % (i % 2) if marsh else ("@dust" if gust else "@splash_%d" % (i % 3)))
				var spread := Vector3.UP * (i % 4 - 1.5) * 0.085
				_fly(tex, start + spread, end + spread, flight, arc + 0.05 * (i % 3), i * 0.014, tint)
			_glow(start, end, tint, 2.3 if fire else 1.5, flight, arc)
			if fire:
				# Sparks drop off the tongue of flame and die on the stone.
				for i in 3:
					var u := 0.25 + 0.25 * i
					var along := start.lerp(end, u) + Vector3.UP * (4.0 * arc * u * (1.0 - u))
					create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_callback(
							_shed.bind(["@ember_a"], along, d, 2, WARM, 0.35)).set_delay(flight * u)


## A wind at everyone's back, low through their legs and up past the last.
func _lift(s: BattleFighter, crowd: Array, flight: float) -> void:
	var d := s.forward
	for i in crowd.size():
		var f: BattleFighter = crowd[i]
		var from := f.home - d * 0.75 + Vector3.UP * 0.22 + FRONT
		for j in 2:
			_fly("wind", from + Vector3.UP * 0.34 * j, from + d * 1.7 + Vector3.UP * (0.34 * j + 0.3), flight, 0.1, 0.07 * i + 0.1 * j, SEA, s.flip_h, 1.0 - 0.25 * j)
		for j in some(8):
			var p := from + Vector3(-d.x * 0.1 * (j % 3), 0.15 * (j % 5), 0.04 * (j % 2))
			_fly("@leaf_%d" % (j % 2) if j % 3 else "@dust", p, p + d * (1.5 + 0.14 * (j % 4)) + Vector3.UP * (0.35 + 0.1 * (j % 3)), flight * (0.9 + 0.1 * (j % 3)), 0.12 * (j % 3), 0.03 * j, SEA if j % 3 == 0 else Color.WHITE)
	var middle := s.home
	_glow(middle - d * 0.4 + Vector3.UP * 0.3, middle + d * 0.8 + Vector3.UP * 0.6, SEA, 1.3, flight)


## How right it was to hit them with that, readable without the words: a burst
## when it found a weakness, a dull scuff when it slid off.
func verdict(s: BattleFighter, mult: float) -> void:
	var p := s.position + s.forward * 0.26 + Vector3.UP * minf(0.66, s.tall * 0.55) + FRONT * 1.5
	if mult > 1.0:
		roll(["strong_0", "strong_1", "strong_1", "strong_2"], p, p, 0.34, {"flip": not s.flip_h, "fade": 0.86})
		for i in some(10):
			var ray := Vector3(cos(i * 2.4), sin(i * 2.4), 0)
			_fly("@ember_b", p + ray * 0.3, p + ray * (0.95 + 0.12 * (i % 3)), 0.3, 0, 0.03, WARM)
	elif mult < 1.0:
		roll(["glance_0", "glance_1"], p + s.forward * 0.16, p + s.forward * 0.3, 0.34, {"flip": not s.flip_h})


## `force` is 0 for a graze and 1 for a blow that really costs them.
func impact(s: BattleFighter, move: String, force := 0.45) -> void:
	_wake_at(s, move)
	staging.impact(s, move, force)
	if BoldMoves.has(move):
		bold.impact(s, move, force)
		return
	var p := s.position + s.forward * 0.39 + Vector3.UP * 0.52 + FRONT
	var away := -s.forward
	var cool := move in ["gust", "brine_spray", "pinch", "undertow", "springheel", "echo_chamber", "scalding_jet", "swoop", "pry", "downdraft", "rime_shove", "breaker_wall"]
	var marsh := move in ["marsh_snare", "bramble_rush", "thornbound"]
	var tint := MOSS if marsh else (SEA if cool else WARM)
	if move == "burn":
		p = s.position + Vector3.UP * 0.3 + FRONT
		_fly("fire", p, p + Vector3.UP * 0.46, 0.26, 0, 0, WARM, false, 0.5)
		for i in some(5):
			var from := p + Vector3(-0.3 + 0.15 * i, 0.04 * (i % 2), 0)
			_fly("@ember_a", from, from + Vector3(0.05 * (i % 3 - 1), 0.6 + 0.08 * (i % 3), 0), 0.5, 0, 0.04 * i, WARM)
		_land(p, WARM, 0.8, 0.42)
		return
	_fly("hit", p, p + Vector3.UP * 0.08, 0.13, 0, 0, tint, false, 0.75)
	if move in ["pinch", "lunge", "bramble_rush", "slate_charge", "thornbound", "swoop", "pry"]:
		_fly("cut", p + Vector3.DOWN * 0.13, p + Vector3.UP * 0.27, 0.17, 0, 0, tint, not s.flip_h)
	if move in ["peck", "gust", "swoop", "downdraft"]:
		_fly("feather", p, p + away * 0.48 + Vector3.DOWN * 0.37, 0.46, 0.32)
	if move in ["kiln_heave", "slate_charge", "echo_chamber", "pry", "rime_shove", "breaker_wall"]:
		_fly("shards", p, p + away * 0.35 + Vector3.UP * 0.35, 0.32, 0.18)
	var count := roundi(lerpf(6, 15, force))
	if Game.options.graphics == "max":
		count += 5
		_afterglow(move, p, away)
	var power := lerpf(0.65, 1.15, force)
	match move:
		"kindle":
			# It stands up around them. Bigger the more it costs them.
			for i in 3:
				var up := s.position + FRONT + Vector3([0.0, -0.36, 0.34][i], [0.5, 0.36, 0.4][i], [0.06, -0.2, 0.0][i])
				_fly("fire^", up, up + Vector3.UP * (0.2 + 0.25 * force), 0.46, 0, 0.06 * i, Color.WHITE, i == 1, lerpf(0.9, 1.5, force) * [1.0, 0.75, 0.85][i])
			_shed(["@ember_a", "@ember_b"], p, away, count + 5, WARM, power * 1.2)
		"ember_flick", "banked_coal", "cinder_scatter":
			_shed(["@ember_a", "@ember_b"], p, away, count, WARM, power)
		"brine_spray", "undertow":
			_shed(["@dust", "@splash_2", "@dust"], p, away, count + 3, SEA, power, true)
		"scalding_jet":
			_shed(["@splash_1", "@dust", "@splash_2"], p, away, count, SEA, power, true)
			_shed(["@ember_a"], p, away, 4, WARM, power)
		"gust", "bramble_rush", "thornbound", "springheel":
			# Whatever was lying on the quay goes with it.
			_shed(["@leaf_0", "@dust", "@leaf_1", "@dust"], p, away, count, Color("#A9B0A8"), power)
		"marsh_snare":
			_shed(["@leaf_0", "@splash_1", "@leaf_1", "@dust"], p, away, count + 2, MOSS, power, true)
		"kiln_heave":
			_shed(["@dust", "@ember_a", "@dust"], p, away, count + 2, WARM, power)
		"rime_shove", "breaker_wall":
			_shed(["@splash_2", "@dust", "@splash_1"], p, away, count + (5 if move == "breaker_wall" else 2), SEA, power * (1.15 if move == "breaker_wall" else 1.0), true)
		_:
			_shed(["@dust", "@ember_a"] if not cool else ["@dust"], p, away, count, tint, power)
	_land(p, tint, lerpf(0.8, 1.5, force), 0.46 if move in ["ember_flick", "banked_coal", "cinder_scatter", "kindle"] else 0.26)


## The second wave hangs behind the impact. Keep every piece on the battle
## clock and derive its path from the index, independent of the combat RNG.
func _afterglow(move: String, at: Vector3, away: Vector3) -> void:
	if move in ["ember_flick", "banked_coal", "cinder_scatter", "kindle", "kiln_heave"]:
		for i in 12:
			var rise := Vector3(0.13 * (i % 5 - 2), 0.6 + 0.17 * (i % 4), 0.08 * (i % 3))
			var start := at + away * (0.09 * (i - 5))
			_fly("@ember_a" if i % 2 else "@ember_b", start, start + rise + away * 0.36,
					0.48 + 0.08 * (i % 4), 0.12, 0.025 * i, WARM)
	elif move in ["brine_spray", "undertow", "scalding_jet", "rime_shove", "breaker_wall"]:
		for i in 3:
			var ground := at + away * (0.55 * (i - 1))
			ground.y = 0.045
			roll(["@ripple_0", "@ripple_1", "@ripple_2", "@ripple_3"], ground, ground,
					0.48, {"flat": true, "delay": 0.12 * i, "tint": SEA})
	elif move in ["gust", "downdraft", "bramble_rush", "marsh_snare", "thornbound"]:
		for i in 5:
			var end := at + away * (0.45 + i * 0.28)
			end.y = 0.05
			_fly("@leaf_%d" % (i % 2), at, end, 0.68, 0.28 + 0.11 * i, i * 0.04)


func eclipse(windup: float, travel: float, strength: float) -> void:
	_grade = get_node_or_null("../../Grade/Rect") as ColorRect
	if not _grade:
		return
	if _shade:
		_shade.kill()
	var amount := func(v: float): _grade.set_instance_shader_parameter("eclipse", v)
	_shade = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_shade.tween_method(amount, 0.0, strength, windup)
	_shade.tween_interval(travel)
	_shade.tween_method(amount, strength, 0.0, 0.36)


## Max carries the hit into the quay and adjacent water. The packed materials
## stay shared. A second hit takes over the reflection and clears the old one.
func _wake_at(s: BattleFighter, move: String) -> void:
	if Game.options.graphics != "max" or move == "burn":
		return
	var element: String = GameData.move(move).get("type", "")
	var kind := ["Fire", "Ice", "Water", "Wind", "Dark"].find(element) + 1
	if not kind:
		return
	if _surfaces.is_empty():
		for path in ["../../World/Water", "../../World/QuaySlab", "../../World/QuayWet", "../../World/PaperScenery/Channel"]:
			var surface := get_node_or_null(path) as MeshInstance3D
			if surface:
				_surfaces.append(surface)
	var bank := get_node_or_null("../../World/Drift") as FogVolume
	if bank:
		_mist = bank.material as ShaderMaterial
	if _surfaces.is_empty() and not _mist:
		return
	if _wake:
		_wake.kill()
	var at := s.global_position
	_wake = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_wake.tween_method(func(age: float):
		_paint_wake(Vector4(at.x, at.z, age, kind))
	, 0.0, 1.0, 0.95 if element in ["Ice", "Water"] else 0.64)
	_wake.tween_callback(_paint_wake.bind(Vector4.ZERO))


func _paint_wake(value: Vector4) -> void:
	if _mist:
		_mist.set_shader_parameter("gust", Vector3(value.x, value.y, value.z) if value.w == 4.0 else Vector3.ZERO)
	for surface in _surfaces:
		if is_instance_valid(surface):
			surface.set_instance_shader_parameter("battle_wake", value)


func _exit_tree() -> void:
	if is_instance_valid(_grade):
		_grade.set_instance_shader_parameter("eclipse", 0.0)
	_paint_wake(Vector4.ZERO)
