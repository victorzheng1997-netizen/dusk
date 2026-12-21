extends RefCounted
## Secondary motion uses the painted battle frames and follows the stage clock.
## Paths depend on the actor and move only. No battle dice or global slow motion.

const GOLD := BattleEffects.WARM
const ICE := BattleEffects.SEA
const DARK := BattleEffects.VOICE
const LEAF := Color("#A9B0A8")
const FRONT := BattleEffects.FRONT
const SIGNATURE := ["black_flame", "toll", "squall", "breaker_wall", "slate_charge", "kiln_heave", "dive", "undertow"]
const TRAILS := {
	"wick": "@ember_b", "cindermoor": "@ember_a", "sootmouse": "@ember_b", "kilnback": "@ember_a",
	"gull": "feather", "bellfry": "feather", "breakwater": "@splash_1", "roseshore": "@splash_2",
	"tinclaw": "@dust", "rivetusk": "@ember_a", "drownbell": "black_ember",
	"maplebur": "@leaf_1", "reedveil": "@dust", "cairnram": "@leaf_1",
}
var fx: BattleEffects


func _init(effects: BattleEffects) -> void:
	fx = effects


func ring(at: Vector3, tint: Color, delay := 0.0, size := 1.0) -> void:
	var p := Vector3(at.x, 0.042, at.z)
	fx.roll(["toll_0", "toll_1", "toll_2", "toll_2"], p, p, 0.38,
			{"flat": true, "tint": tint, "delay": delay, "size": size, "fade": 0.48})


## A helix passes behind and in front of the moving core. Stagger each
## strand so its leading edge arrives exactly when the target recoils.
func spiral(key: String, a: Vector3, b: Vector3, tint: Color, duration: float, radius: float, count: int, collapse := false) -> void:
	var n := fx.some(count)
	for i in n:
		var phase := TAU * i / n
		var card := fx._card(key, tint, i % 2 == 0)
		var t := card.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		var delay := duration * 0.28 * i / n
		t.tween_method(func(u: float):
			var angle := phase + u * TAU * 0.84
			var r := radius * (1.0 - u if collapse else sin(u * PI))
			var offset := Vector3(cos(angle), sin(angle), 0.25 * cos(angle)) if collapse else Vector3(0, sin(angle), cos(angle))
			card.position = BattleEffects._texel(a.lerp(b, u) + r * offset)
			if not card.visible:
				card.reset_physics_interpolation()
				card.show()
		, 0.0, 1.0, duration - delay).set_delay(delay)
		t.tween_callback(card.queue_free)


func prepare(s: BattleFighter, target: BattleFighter, move: String, time: float) -> void:
	var at := target.position + Vector3.UP * 0.65 + FRONT
	match move:
		"ember_flick":
			if s.flame:
				spiral("@ember_b", s.position + s.flame.position, fx.mouth(s), GOLD, time, 0.32, 10)
		"kindle":
			var spent := target.condition == "Burned"
			spiral("@ember_a", at, at, GOLD, time, 1.32 if spent else 0.64, 22 if spent else 9, true)
		"black_flame":
			ring(target.position, DARK, 0.0, 1.25)
			spiral("black_ember", at, at, DARK, time, 1.48, 18, true)
		"breaker_wall", "rime_swell":
			ring(s.position, ICE)
			spiral("@splash_0", s.position, fx.mouth(s), ICE, time, 0.86, 12)
		"slate_charge", "kiln_heave", "stamp_twice":
			ring(s.position, GOLD, 0.0, 0.86)
			fx.scuff(s.position, -s.forward, 9, false, 0.85)
		"undertow", "deep_breath":
			ring(s.position, ICE)
			spiral("@splash_1", at, fx.mouth(s), ICE, time, 0.42, 12)
		"drowse", "downdraft", "thick_fog":
			spiral("@dust", s.position, fx.mouth(s), DARK, time, 0.92, 24)


## Sample the real attack pose, including the height of a leap. A dithered
## echo fades in place while the fighter continues on to the next mark.
func _echo(s: BattleFighter, tint: Color) -> void:
	if not is_instance_valid(s) or not s.visible:
		return
	var ghost := WorldScale.sprite(s.texture)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://world/shaders/fx.gdshader")
	ink.set_shader_parameter("f0", s.texture)
	ghost.material_override = ink
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.position = s.position - FRONT
	ghost.offset = s.offset
	ghost.flip_h = s.flip_h
	ghost.modulate = Color(tint, 0.48)
	fx.add_child(ghost)
	ghost.reset_physics_interpolation()
	var t := ghost.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(ghost, "modulate:a", 0.0, 0.16)
	t.tween_callback(ghost.queue_free)


func dash(s: BattleFighter, move: String, reach: float, time: float) -> void:
	var d := s.forward
	var key: String = TRAILS.get(s.species, "@leaf_0")
	if s.species == "maplebur":
		spiral("@leaf_1", s.home + Vector3.UP * 0.4, s.home + d * reach + Vector3.UP * 0.4, LEAF, time, 0.67, 11)
	if s.species == "rivetusk" and move == "slate_charge":
		fx._glow(s.position, s.home + d * reach + Vector3.UP * 0.34, GOLD, 1.05, time)
	var tint := ICE if key.begins_with("@splash") else (GOLD if key.begins_with("@ember") else Color.WHITE)
	var end := s.home + d * reach
	if move in ["lunge", "swoop", "springheel", "thornbound", "snatch", "dive"]:
		for i in (3 if Game.options.graphics == "max" else 2):
			var t := fx.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			t.tween_callback(_echo.bind(s, tint)).set_delay(time * (0.46 + 0.16 * i))
	if s.species == "wick":
		fx._glow(s.position + Vector3.UP * 0.45, end + Vector3.UP * 0.54, GOLD, 1.65, time)
	for i in fx.some(9):
		var u := (i + 1.0) / 10.0
		var from := s.home.lerp(end, u * u) + Vector3(0, 0.09 + 0.11 * (i % 3), 0.14)
		if move in ["swoop", "dive"]:
			from.y += s.height() * (1.0 - u * u)
		fx._fly(key, from, from - d * 0.42 + Vector3.DOWN * 0.06, 0.26, 0.12 + 0.07 * (i % 3), time * u, tint, s.flip_h)
	if move in ["rime_shove", "breaker_wall", "slate_charge", "kiln_heave"]:
		for i in 4:
			var u := 0.25 + 0.22 * i
			var base := s.home.lerp(end, u * u) - FRONT
			var ice := move in ["rime_shove", "breaker_wall"]
			fx._fly("shards", base + Vector3.UP * 0.1, base + Vector3.UP * (0.4 + 0.13 * i),
					0.36, 0.08, time * u, ICE if ice else BattleEffects.DUST, i % 2 == 0, 0.72 + i * 0.16)


## Return true when this replaces the ordinary projectile.
func cast(s: BattleFighter, target: BattleFighter, move: String, time: float, crowd: Array) -> bool:
	var start := fx.mouth(s)
	var end := target.position + Vector3.UP * 0.64 + FRONT
	var d := s.forward
	match move:
		"ember_flick":
			if s.species == "wick":
				s.flare()
				spiral("@ember_a", start, end, GOLD, time, 0.33, 15)
		"kindle":
			var hot := target.condition == "Burned"
			var count := 5 if hot else 3
			for i in count:
				var a := TAU * i / count
				var rim := end + Vector3(cos(a), sin(a), -0.28) * (1.1 if hot else 0.72)
				fx._fly("fire" if absf(cos(a)) > 0.65 else "fire^", rim, end, time, 0.08, 0.0, GOLD, cos(a) > 0, 0.62)
			fx._glow(start, end, GOLD, 1.8, time)
			return true
		"behind_me":
			for i in 5:
				var foot := s.position + d * 0.49 + Vector3(0, 0.19, 0.19 * (i - 2))
				fx._fly("fire^", foot, foot + Vector3.UP * (0.64 + 0.17 * (i % 3)), 0.42, 0.11, i * 0.035, GOLD, s.flip_h, 0.82)
		"hold_fast", "shell_up", "shelter", "smouldercoat":
			for f: BattleFighter in crowd:
				ring(f.position, GOLD if s.species == "wick" else ICE)
				if s.species == "wick":
					spiral("@ember_b", f.position, f.position + Vector3.UP * 1.27, GOLD, time, 0.7, 13)
				if move == "shelter":
					ring(f.position, ICE, 0.13, 0.74)
		"low_growl", "mourning_cry", "echo_chamber":
			for f: BattleFighter in crowd:
				var voice := ICE if move == "mourning_cry" or s.species == "reedveil" else DARK
				var at := f.position + Vector3.UP * 0.6 + FRONT
				fx.roll(["cry"], start, at, time, {"tint": voice, "flip": s.flip_h, "size": 1.44})
				ring(f.position, voice, time * 0.72)
			if move == "low_growl":
				fx._glow(start, end, DARK, 1.1, time)
				return true
		"squall", "gust", "tailwind", "downdraft":
			if s.species == "reedveil":
				spiral("@leaf_0", start, end, LEAF, time, 0.48, 10)
			if s.species == "haarmoth":
				_echo(s, DARK)
				for side in [-1, 1]:
					var tip := start + Vector3(0.38 * side, 0.22, 0)
					fx._fly("wind", tip, tip + Vector3(side * 0.54, 0.44, 0), 0.36, 0.12, 0, DARK, side < 0, 0.71)
			var bird := s.species in ["gull", "bellfry"]
			spiral("feather" if bird else "@dust", start, end, ICE if bird else DARK, time, 0.62, 5 if bird else 22)
			if move == "downdraft":
				var high := end + Vector3.UP * 1.48
				for i in 3:
					fx._fly("wind", high + Vector3.RIGHT * (i - 1) * 0.49, end, time, 0, 0, DARK, i == 1)
				fx._glow(high, end, DARK, 1.3, time)
				return true
		"drowse", "thick_fog":
			for f: BattleFighter in crowd:
				var at := f.position + Vector3.UP * 0.8 + FRONT
				spiral("black_ember", at, at, DARK, time, 1.05, 14, true)
				fx.roll(["ward"], at, at + Vector3.UP * 0.42, 0.58, {"tint": DARK, "delay": time * 0.5})
		"scatterseed":
			for f: BattleFighter in crowd:
				for i in fx.some(7):
					fx._fly("@leaf_%d" % (i % 2), start, f.position + Vector3.UP * 0.38, time, 0.42 + 0.14 * i, 0, LEAF)
			return true
		"scalding_jet", "brine_spray", "undertow":
			spiral("@splash_1", start, end, ICE, time, 0.31, 12)
			if move == "scalding_jet":
				fx.roll(["fog_bank_1"], start, end, time, {"tint": Color.WHITE})
			if s.species == "roseshore":
				spiral("@leaf_1", start, end, GOLD, time, 0.52, 8)
		"cinder_scatter":
			for i in [-1, 1]:
				fx._fly("fire", start, end + Vector3.UP * i * 0.32, time, i * 0.32, 0, GOLD, s.flip_h, 0.58)
		"marsh_snare":
			spiral("@leaf_0", start, end, LEAF, time, 0.6, 15)
	return false


func impact(s: BattleFighter, move: String, force: float) -> void:
	var p := s.position + FRONT + Vector3.UP * 0.61
	var away := -s.forward
	match move:
		"kindle", "banked_coal", "ember_flick", "cinder_scatter":
			var spent := move == "kindle" and s.condition == "Burned"
			var count := 9 if spent else (5 if move == "kindle" else 3)
			for i in count:
				var angle := TAU * i / count
				var ray := Vector3(cos(angle), sin(angle), -0.25)
				var end := p + ray * (1.24 if spent else 0.58)
				end.y = maxf(end.y, 0.22)
				fx._fly("fire^", p, end, 0.3 if spent else 0.21, 0.08, 0, GOLD, i % 2 == 0, 0.78 if spent else 0.45)
			if spent:
				ring(s.position, GOLD, 0, 1.48)
		"black_flame":
			ring(s.position, DARK, 0.07, 1.56)
			fx.roll(["black_pyre_0", "black_pyre_1", "black_pyre_2"], p - FRONT * 2,
					p - FRONT * 2 + Vector3.UP * 0.88, 0.62, {"loops": 2, "size": 1.85, "tint": DARK})
		"breaker_wall", "rime_shove":
			ring(s.position, ICE)
			if move == "breaker_wall":
				for i in 3:
					var foot := s.position + away * (i - 1) * 0.56 - FRONT
					fx.bold._raise("slab_%d" % (i % 2), foot, 0.055 * i, i == 1, ICE)
					fx._fly("shards", foot + Vector3.UP * 0.45, foot + Vector3.UP * 1.32, 0.34, 0.1, 0.055 * i, ICE)
		"slate_charge", "kiln_heave", "pinch", "pry":
			var heavy := move in SIGNATURE
			if heavy:
				ring(s.position, GOLD, 0, 1.35)
				fx._shed(["shards", "@dust", "@dust"], p, away, 7, BattleEffects.DUST, 0.82)
			else:
				fx._fly("cut", p + Vector3.UP * 0.28, p - Vector3.UP * 0.19, 0.18, 0, 0.035, ICE, s.flip_h)
				fx._shed(["@ember_b"], p, away, 7, GOLD, 0.78)
		"marsh_snare", "bramble_rush", "thornbound", "scatterseed":
			for i in 3:
				var foot := s.position + away * 0.36 * (i - 1) + FRONT
				fx._fly("roots", foot - Vector3.UP * 0.16, foot + Vector3.UP * 0.31, 0.51, 0.18, 0.05 * i, LEAF, i == 1, 0.76)
			fx._shed(["@leaf_0", "@leaf_1"], p, -away, 8, LEAF, 0.85)
		"toll", "undertow", "brine_spray", "scalding_jet":
			ring(s.position, DARK if move == "toll" else ICE)
			if move == "toll":
				ring(s.position, DARK, 0.14, 1.57)
				spiral("black_ember", s.position, p + Vector3.UP * 0.96, DARK, 0.56, 0.84, 16)
			elif move == "undertow":
				for side in [-1, 1]:
					var wave: Vector3 = s.position + Vector3.RIGHT * side * 0.68
					fx.roll(["squall_0", "squall_1"], wave + Vector3.UP * 0.28, p + Vector3.UP * 0.52,
							0.44, {"flip": side > 0, "loops": 2, "tint": ICE})
		"gust", "downdraft", "squall", "echo_chamber":
			var strong := move == "downdraft" and s.condition == "Shaken"
			var tint := DARK if move == "downdraft" else ICE
			spiral("@leaf_1", p - Vector3.UP * 0.44, p + Vector3.UP * 0.97, tint, 0.42, 1.1 if strong else 0.76, 14)
			if strong or move == "squall":
				ring(s.position, tint, 0, 1.33)
		"swoop", "snatch", "peck", "springheel":
			fx._fly("cut", p - away * 0.36, p + away * 0.4, 0.18, 0.16, 0, ICE, not s.flip_h)
	if force > 0.72 and move not in SIGNATURE:
		ring(s.position, GOLD, 0.03, 0.9)
