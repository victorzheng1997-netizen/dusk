extends RefCounted
## Temporary foley for the opening. All variation is local to the sound,
## so playing a cue never changes the game's random sequence.

const RATE := 22050
const PERIOD := 3.4
const STRIKES := [0.0, 0.55]
const BURST := 0.36


static func ringing_at(elapsed: float) -> bool:
	for start: float in STRIKES:
		if elapsed >= start and elapsed < start + BURST:
			return true
	return false


static func _clip(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(2 * i, roundi(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	return clip


## A hammer alternates between two slightly different bells. Let the last
## strike decay into the gap while the cradle is still.
static func ring() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(roundi(1.45 * RATE))
	for start: float in STRIKES:
		for strike in 12:
			var at := roundi((start + strike * BURST / 12) * RATE)
			var pitch := 914.0 if strike % 2 else 797.0
			for i in roundi(0.50 * RATE):
				var t := float(i) / RATE
				var p := TAU * pitch * t
				var body := sin(p) + 0.52 * sin(2.63 * p) + 0.23 * sin(4.15 * p)
				var click := sin(6.21 * p) * exp(-240.0 * t)
				samples[at + i] += (body + click) * minf(t * 950.0, 1.0) * exp(-17.0 * t) * 0.078
	return _clip(samples)


## Short downstrokes, lighter returns, a pause, then one long stroke.
static func pen() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 621
	var samples := PackedFloat32Array()
	samples.resize(roundi(1.54 * RATE))
	for stroke in [[0.03, 0.12], [0.16, 0.068], [0.24, 0.15], [0.41, 0.08],
			[0.55, 0.11], [0.83, 0.08], [0.92, 0.13], [1.07, 0.06], [1.18, 0.31]]:
		var at := roundi(stroke[0] * RATE)
		var n := roundi(stroke[1] * RATE)
		var previous := 0.0
		var current := 0.0
		var pitch := rng.randf_range(1100.0, 2100.0)
		for i in n:
			var w := float(i) / n
			var pressure := sin(PI * w)
			var speed := 0.7 + 0.6 * pressure
			var grain := rng.randf_range(-1, 1)
			var next := 1.78 * cos(TAU * pitch * speed / RATE) * current - 0.81 * previous + grain
			previous = current
			current = next
			samples[at + i] = (0.022 * next + 0.044 * grain) * pressure
	return _clip(samples)


## A single firm graphite stroke for marking a map without writing a note.
static func pencil_mark() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 629
	var samples := PackedFloat32Array()
	samples.resize(roundi(0.24 * RATE))
	var at := roundi(0.02 * RATE)
	var n := roundi(0.19 * RATE)
	var previous := 0.0
	var current := 0.0
	var pitch := 1480.0
	for i in n:
		var w := float(i) / n
		var pressure := sin(PI * w)
		var speed := 0.75 + 0.55 * pressure
		var grain := rng.randf_range(-1.0, 1.0)
		var next := 1.78 * cos(TAU * pitch * speed / RATE) * current - 0.81 * previous + grain
		previous = current
		current = next
		samples[at + i] = (0.022 * next + 0.044 * grain) * pressure
	return _clip(samples)


## Small wire-pulled wall call bell above the lower ward stairs.
## Five quick clapper strikes and a short bronze ring, finishing under 1 s.
static func ward_bell() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(roundi(0.94 * RATE))
	var strikes := [0.0, 0.072, 0.146, 0.228, 0.318]
	var weights := [0.92, 1.0, 0.88, 0.72, 0.50]
	var partials := [
		[1.0, 0.55, 6.2],
		[2.03, 0.36, 10.5],
		[2.79, 0.22, 16.0],
		[3.88, 0.12, 24.0],
		[5.12, 0.06, 34.0],
	]
	var base := 1175.0
	for s_idx in strikes.size():
		var start := roundi(float(strikes[s_idx]) * RATE)
		var weight: float = weights[s_idx]
		var tail := mini(samples.size() - start, roundi(0.62 * RATE))
		for i in tail:
			var t := float(i) / RATE
			var env_in := minf(t * 1400.0, 1.0)
			var tone := 0.0
			for p in partials:
				tone += sin(TAU * base * float(p[0]) * t) * float(p[1]) * exp(-float(p[2]) * t)
			var clapper := sin(TAU * 4320.0 * t) * exp(-260.0 * t) * 0.24
			samples[start + i] += (tone + clapper) * env_in * weight * 0.115
	# Smooth tail fade over the last 60 ms so the clip ends cleanly at zero.
	var fade_n := roundi(0.06 * RATE)
	for i in fade_n:
		var idx := samples.size() - fade_n + i
		samples[idx] *= 1.0 - float(i) / float(fade_n)
	return _clip(samples)


## Water drop hitting a shallow stone puddle, with three seeded pitch variants.
static func drip(variant: int = 0) -> AudioStreamWAV:
	var idx := posmod(variant, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 710 + idx * 17
	var base: float = [890.0, 1060.0, 780.0][idx]
	var samples := PackedFloat32Array()
	samples.resize(roundi(0.16 * RATE))
	var phase := 0.0
	var reflection := roundi(0.021 * RATE)
	for i in samples.size():
		var t := float(i) / RATE
		# Upward bubble-detachment chirp characteristic of a drop hitting water.
		var freq := base * (1.0 + 0.78 * (1.0 - exp(-t / 0.016)))
		phase += TAU * freq / RATE
		var bubble := sin(phase) * minf(t * 750.0, 1.0) * exp(-36.0 * t) * 0.15
		var splash := rng.randf_range(-1.0, 1.0) * exp(-420.0 * t) * 0.032
		var direct := bubble + splash
		samples[i] += direct
		if i + reflection < samples.size():
			samples[i + reflection] += direct * 0.24
	var fade_n := roundi(0.015 * RATE)
	for i in fade_n:
		var k := samples.size() - fade_n + i
		samples[k] *= 1.0 - float(i) / float(fade_n)
	return _clip(samples)


## Both appearances use the same breath and three falling notes.
static func whistle() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var samples := PackedFloat32Array()
	var phase := 0.0
	for tone in [[880.0, 0.32], [740.0, 0.32], [587.0, 0.7]]:
		var n := roundi(tone[1] * RATE)
		for i in n:
			var w := float(i) / n
			var bend := 1.0 - 0.035 * exp(-25.0 * w) - 0.022 * w * w
			phase += TAU * tone[0] * bend / RATE
			var env := smoothstep(0, 0.12, w) * (1.0 - smoothstep(0.68, 1.0, w))
			var breath := rng.randf_range(-0.038, 0.038)
			samples.append((sin(phase) + breath) * env * 0.135)
	return _clip(samples)


## The launderette below. Two seconds that loop, so the noise has to come
## round to where it started or every turn of the drum begins with a tick.
static func machines() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var n := RATE * 2
	var blend := RATE / 10
	var noise := PackedFloat32Array()
	var low := 0.0
	for i in n + blend:
		low = low * 0.97 + rng.randf_range(-1.0, 1.0) * 0.03
		noise.append(low)
	for i in blend:
		noise[i] = lerpf(noise[n + i], noise[i], float(i) / blend)
	var samples := PackedFloat32Array()
	for i in n:
		var beat := 0.55 + 0.45 * sin(i * TAU * 2.0 / RATE)
		samples.append((sin(i * TAU * 55.0 / RATE) * 0.4 + noise[i] * 2.2) * beat * 0.5)
	var clip := _clip(samples)
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = n
	return clip


## A low roll through the closed kitchen window.
static func thunder() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	var samples := PackedFloat32Array()
	samples.resize(3 * RATE)
	var rumble := 0.0
	var wind := 0.0
	for i in samples.size():
		var time := float(i) / RATE
		rumble = lerpf(rumble, rng.randf_range(-1, 1), 0.039)
		wind = lerpf(wind, rumble, 0.021)
		var swell := 0.7 + 0.22 * sin(time * 11) + 0.08 * sin(time * 23)
		samples[i] = wind * swell * minf(1, time * 28) * exp(-time * 1.5) * 3.0
	return _clip(samples)
