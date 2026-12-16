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
