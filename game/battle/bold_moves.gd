class_name BoldMoves
extends RefCounted
## The moves with staging of their own: Black Flame, Squall, Dive, Toll,
## Shelter and Thick Fog, and the wind-ups for two of them. BattleStage says
## when, and BattleEffects lends its cards and its two lights.

## Seconds of wind-up, then seconds until it lands.
const PACE := {
	"black_flame": [0.34, 0.56], "squall": [0.24, 0.5], "dive": [0.26, 0.18],
	"toll": [0.24, 0.6], "shelter": [0.16, 0.3], "thick_fog": [0.24, 0.56], "drowse": [0.24, 0.56],
}
## How long the first half of a two-round move takes.
const WIND_UP := {"climb": 0.45, "deep_breath": 0.6, "stamp_twice": 0.86, "rime_swell": 0.72}
## These carry the only light, so the soft fill drops back further.
const DARK := ["black_flame", "toll"]
const RISE := 0.22          # how far it pulls up before a dive, in metres
const VIOLET := Color("#B9A9C4")
const MIST := Color("#A9B0BC")
const GRIT := Color("#A79E98")
const SLATE := Color("#3A414D")
const FRONT := BattleEffects.FRONT

var _fx: BattleEffects


func _init(fx: BattleEffects) -> void:
	_fx = fx


static func has(move: String) -> bool:
	return PACE.has(move) or WIND_UP.has(move)


## What happens around `s` while it draws breath.
func gather(s: BattleFighter, move: String, time: float) -> void:
	var mouth := _fx.mouth(s)
	match move:
		"black_flame":
			# Her candle goes into it, and comes back once it has left her.
			var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			t.tween_property(s, "banked", 0.0, time)
			t.tween_interval(PACE.black_flame[1])
			t.tween_property(s, "banked", 1.0, 0.18)
			t.tween_callback(s.flare)
			_draw_in(["black_ember"], mouth, 9, 0.62, time)
		"squall":
			_draw_in(["@leaf_0", "@dust", "@leaf_1"], s.position + Vector3.UP * 0.7 + FRONT, 9, 0.7, time)
		"deep_breath":
			_draw_in(["@dust", "@splash_2"], mouth, 12, 1.15, time)
			for i in 3:
				var from := mouth + s.forward * (1.5 - 0.3 * i) + Vector3(0, 0.22 - 0.3 * i, -0.1 * i)
				_fx.roll(["fog_bank_%d" % (i % 2)], from, mouth + s.forward * 0.25, time, {"tint": MIST, "flip": not s.flip_h, "ease": 2.0, "fade": 0.6})
		"climb":
			_fx.scuff(s.position, -s.forward, 5, false, 0.6)
			_fx.scuff(s.position, s.forward, 5, false, 0.6)
		"thick_fog", "drowse":
			_draw_in(["@dust"], s.position + Vector3.UP * 0.5 + FRONT, 8, 0.6, time)
		"rime_swell":
			_draw_in(["@splash_2", "@dust", "@splash_1"], s.position + Vector3.UP * 0.58 + FRONT, 11, 0.85, time)
			_fx.scuff(s.position + s.forward * 0.35, s.forward, 6, true, 0.55)
			_fx._glow(mouth, mouth + s.forward * 0.2, BattleEffects.SEA, 1.3, time)


func _draw_in(keys: Array, at: Vector3, count: int, from: float, time: float) -> void:
	for i in _fx.some(count):
		var ray := Vector3(cos(i * 2.4), sin(i * 2.4) * 0.8, 0) * (from + 0.09 * (i % 3))
		var tint := Color.WHITE if keys[0] == "black_ember" else MIST
		_fx._fly(keys[i % keys.size()], at + ray, at, time * (0.7 + 0.1 * (i % 3)), 0, 0, tint)


## It leaves `s`. `at` is everyone it reaches, nearest first.
func launch(s: BattleFighter, at: Array, move: String, flight: float) -> void:
	var d := s.forward
	var start := _fx.mouth(s)
	var middle := Vector3.ZERO
	for f: BattleFighter in at:
		middle += f.home / at.size()
	match move:
		"black_flame":
			var end := middle - d * 0.2 + Vector3.UP * 0.42 + FRONT
			_fx.roll(["black_flame_0", "black_flame_1"], start, end, flight, {"flip": s.flip_h, "loops": 3, "ease": 1.5, "fade": 0.94})
			for i in _fx.some(9):
				var off := Vector3.UP * (i % 4 - 1.5) * 0.07
				_fx._fly("black_ember", start + off, end + off - d * 0.2, flight, 0.04 * (i % 3), 0.03 + i * 0.02)
			_fx._glow(start, end, VIOLET, 2.4, flight)
		"squall":
			_sweep(s, at, flight)
		"toll":
			_ring_out(s, middle, flight)
		"shelter":
			for i in at.size():
				var f: BattleFighter = at[i]
				var key := "slab_%d" % (i % 2)
				_raise(key, f.home + d * 0.52 + Vector3(0, 0, 0.2), 0.05 * i, s.flip_h)
				_fx.scuff(f.home + d * 0.5, d, 6, false, 0.7)
			_fx._glow(middle + d * 0.5, middle + d * 0.5 + Vector3.UP * 0.5, BattleEffects.SEA, 1.0, flight)
		"thick_fog", "drowse":
			_roll_in(s, at, flight)


## One wall of wind and rain through the whole side, reaching the nearest of
## them as the blow lands and blowing itself out behind the last.
func _sweep(s: BattleFighter, at: Array, flight: float) -> void:
	var d := s.forward
	var near: BattleFighter = at[0]
	var far: BattleFighter = at[-1]
	var tall := WorldScale.px(60)
	var from := Vector3(s.position.x, tall, near.home.z) + d * 0.5
	var pace := (absf(near.home.x - from.x) - 0.2) / flight
	var run := absf(far.home.x - from.x) + 0.9
	for row in 2:
		var z: float = [near, far][row].home.z + 0.14
		var a := Vector3(from.x, tall, z) - d * 0.3 * row
		_fx.roll(["squall_0", "squall_1"], a, a + d * run, run / pace, {"flip": s.flip_h, "loops": 4})
		if near == far:
			break
	for i in _fx.some(18):
		var u := fposmod(i * 0.618, 1.0)
		var p := Vector3(from.x, 0.15 + 1.5 * u, lerpf(near.home.z, far.home.z, fposmod(i * 0.414, 1.0)) + 0.2)
		var key: String = ["@leaf_0", "@splash_2", "@leaf_1", "@dust", "@splash_1"][i % 5]
		_fx._fly(key, p, p + d * (run + 0.4 * u), run / pace * lerpf(0.8, 1.15, u), 0.1 * (i % 3), 0.014 * i, MIST)
	_fx._glow(from, from + d * run, BattleEffects.SEA, 1.4, run / pace)


## Rings on the stone, the first one heavy and a fainter one after it.
func _ring_out(s: BattleFighter, middle: Vector3, flight: float) -> void:
	var foot := Vector3(s.position.x, 0.03, s.position.z)
	var end := Vector3(middle.x, 0.03, middle.z)
	for i in 2:
		_fx.roll(["toll_0", "toll_1", "toll_2", "toll_2"], foot, end, flight * 1.35,
				{"flat": true, "flip": s.flip_h, "delay": 0.13 * i, "ease": 1.4})
	# Every puddle it crosses jumps.
	for i in _fx.some(10):
		var u := fposmod(i * 0.618, 1.0)
		var p := foot.lerp(end, u) + Vector3(0, 0.08, lerpf(-0.6, 0.8, fposmod(i * 0.414, 1.0)))
		_fx._fly("@splash_%d" % (i % 3), p, p + Vector3.UP * 0.1, 0.24, 0.12, flight * u + 0.05, BattleEffects.SEA)
	_fx._glow(foot + Vector3.UP * 0.4, end + Vector3.UP * 0.4, VIOLET, 1.7, flight)


## A slab comes up out of the ground, takes the strain and goes back down.
func _raise(key: String, foot: Vector3, delay: float, flip: bool, tint := SLATE) -> void:
	var s := _fx._card(key, tint, flip)
	var half := s.texture.get_height() * 0.5 / WorldScale.TEXELS_PER_METRE
	var under := foot + Vector3.DOWN * half
	s.position = under
	s.reset_physics_interpolation()
	s.show()
	var t := s.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var slide := func(u: float): s.position = BattleEffects._texel(under + Vector3.UP * 2.0 * half * u)
	t.tween_interval(maxf(delay, 0.001))
	t.tween_method(slide, 0.0, 1.0, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.42)
	t.tween_method(slide, 1.0, 0.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(s.queue_free)


## Banks roll in low around everyone's legs and hang there before they thin.
func _roll_in(s: BattleFighter, at: Array, flight: float) -> void:
	var d := s.forward
	for i in at.size():
		var f: BattleFighter = at[i]
		for layer in 3:
			var end := f.home + Vector3([-0.3, 0.45, 0.1][layer] * d.x, [0.3, 0.34, 0.62][layer], [0.3, 0.16, -0.3][layer])
			var start := Vector3(s.position.x, end.y, end.z) + d * 0.4
			_fx.roll(["fog_bank_%d" % ((i + layer) % 2)], start, end + d * 0.12, flight + 1.0,
					{"tint": MIST, "flip": layer == 1, "ease": 0.34, "delay": 0.06 * (i + layer)})
	_fx._glow(s.position + Vector3.UP * 0.5, at[0].home + Vector3.UP * 0.4, MIST, 0.7, flight)


## Where it lands on each of them.
func impact(s: BattleFighter, move: String, force: float) -> void:
	var foot := s.position + FRONT
	var chest := foot + s.forward * 0.39 + Vector3.UP * 0.52
	var away := -s.forward
	var count := roundi(lerpf(6, 15, force))
	var power := lerpf(0.65, 1.15, force)
	match move:
		"black_flame":
			# It takes hold low, then stands up all around them.
			for i in 3:
				var up := foot + Vector3([0.0, -0.46, 0.42][i], WorldScale.px(43), [0.06, -0.22, 0.0][i])
				_fx.roll(["black_pyre_0", "black_pyre_1", "black_pyre_2", "black_pyre_1", "black_pyre_2"], up, up + Vector3.UP * 0.06, 0.7 - 0.08 * i,
						{"flip": i == 1, "delay": 0.07 * i, "fade": 0.8})
			for i in _fx.some(10):
				var p := foot + Vector3(-0.4 + 0.09 * i, 0.1 + 0.07 * (i % 3), 0.04)
				_fx._fly("black_ember", p, p + Vector3(0.06 * (i % 3 - 1), 0.95 + 0.12 * (i % 4), 0), 0.75, 0, 0.035 * (i % 5))
			_fx._shed(["black_ember"], chest, away, count, Color.WHITE, power)
			_fx._land(chest, VIOLET, lerpf(1.7, 2.6, force), 0.75)
		"squall":
			_fx._shed(["@leaf_0", "@splash_1", "@leaf_1", "@dust"], chest, away, count + 3, MIST, power * 1.2, true)
			_fx._land(chest, BattleEffects.SEA, lerpf(0.7, 1.2, force), 0.3)
		"dive":
			_fx._fly("hit", chest, chest + Vector3.UP * 0.08, 0.13, 0, 0, GRIT, false, 0.75)
			_fx.roll(["dive_ring_0", "dive_ring_1", "dive_ring_1", "dive_ring_2"], Vector3(foot.x, 0.03, foot.z), Vector3(foot.x, 0.03, foot.z), 0.36, {"flat": true})
			_fx._shed(["@dust"], Vector3(chest.x, 0.15, chest.z), away, count + 6, GRIT, power * 1.15)
			_fx._land(chest, BattleEffects.WARM, lerpf(0.9, 1.5, force), 0.24)
		"toll":
			_fx._shed(["@splash_0", "@dust", "@splash_2"], foot + Vector3.UP * 0.12, away, count + 4, BattleEffects.SEA, power, true)
			_fx._land(chest, VIOLET, lerpf(0.9, 1.5, force), 0.45)


## The drop itself: slashes hang in the air along the line it fell.
func plunge(s: BattleFighter, height: float, reach: float, travel: float) -> void:
	for i in 3:
		var u := 0.28 + 0.27 * i
		var p := s.home + s.forward * reach * u * u + Vector3.UP * (height * (1.0 - u * u) + 0.75) + FRONT
		_fx.roll(["dive_streak"], p, p + s.forward * 0.08 + Vector3.DOWN * 0.08, 0.2, {"delay": travel * u, "flip": s.flip_h})
