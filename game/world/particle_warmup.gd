extends RefCounted
## Arriving somewhere, the mist, birds and dust have to be in the air already,
## so Godot plays out a whole lifetime of each before the first frame: 13,000
## steps on the marsh. What drifts at a steady speed ends up in the same place
## in fewer, longer steps. Moths and leaves swirl, so they keep the short ones.

const STEPS_A_SECOND := 4
## Shorter warm-ups cost next to nothing.
const WORTH_IT := 3.0
## Godot plays the lifetime out in the first frame or two that draws them.
const DRAWN := 3


static func hurry(room: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pace := {}
	for p: GPUParticles3D in room.find_children("*", "GPUParticles3D", true, false):
		if steady(p):
			pace[p] = p.fixed_fps
			p.fixed_fps = STEPS_A_SECOND
	if pace.is_empty():
		return
	for i in DRAWN:
		await RenderingServer.frame_post_draw
	for p in pace:
		if is_instance_valid(p):
			p.fixed_fps = pace[p]


static func steady(p: GPUParticles3D) -> bool:
	var motion := p.process_material as ParticleProcessMaterial
	return (motion != null and not motion.turbulence_enabled and motion.damping_max == 0.0
		and motion.gravity.length() <= 0.01 and p.preprocess >= WORTH_IT
		and p.fixed_fps > STEPS_A_SECOND)
