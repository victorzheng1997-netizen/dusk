extends RefCounted
## Local, short-lived emitters use the same hard pixels and dithered fade
## as the particles baked into the harbour.
const FX_SHADER := preload("res://world/shaders/fx.gdshader")


static func create(spec: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = spec.name
	var life: float = spec.life
	p.amount = spec.amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.position = spec.pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = spec.box
	pm.direction = spec.dir
	pm.spread = spec.spread
	var speed: Vector2 = spec.speed
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = Vector3.ZERO
	if spec.get("turb", 0.0) > 0.0:
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = spec.turb
		pm.turbulence_influence_min = 0.1
		pm.turbulence_influence_max = 0.3
	var tint: Color = spec.color
	var g := Gradient.new()
	g.set_color(0, Color(tint.r, tint.g, tint.b, 0.0))
	g.set_color(1, Color(tint.r, tint.g, tint.b, 0.0))
	g.add_point(0.22, tint)
	g.add_point(0.78, tint)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var reach: Vector3 = spec.box + Vector3.ONE * (speed.y * life + 2.0)
	p.visibility_aabb = AABB(-reach, reach * 2.0)
	var frames: Array = spec.frames
	var f0 := frames[0] as Texture2D
	var q := QuadMesh.new()
	q.size = WorldScale.facade_size(f0) * float(spec.get("scale", 1.0))
	var mat := ShaderMaterial.new()
	mat.shader = FX_SHADER
	for i in frames.size():
		mat.set_shader_parameter("f%d" % i, frames[i])
	mat.set_shader_parameter("frames", frames.size())
	mat.set_shader_parameter("fps", float(spec.get("fps", 4.0)))
	mat.set_shader_parameter("billboard", int(spec.get("billboard", 1)))
	mat.set_shader_parameter("energy", float(spec.get("energy", 1.0)))
	q.material = mat
	p.draw_pass_1 = q
	return p
