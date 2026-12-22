extends RefCounted
## The speedups that mustn't change the picture: lamps keep their shadows while
## people stand still, steady particles warm up in fewer steps, and doors know
## early which room to load.

const Warmup := preload("res://world/particle_warmup.gd")


func _particles(preprocess: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var motion := ParticleProcessMaterial.new()
	motion.gravity = Vector3.ZERO
	p.process_material = motion
	p.preprocess = preprocess
	p.fixed_fps = 30
	return p


# Godot redraws lamp shadows every frame for a shader that reads TIME, so
# every TIME in the shared code has to sit inside an #ifndef STILL block.
func test_people_have_no_wind_in_their_shader():
	T.ok(Walker.STILL.code.contains("#define STILL"))
	var code := FileAccess.get_file_as_string("res://world/shaders/sway.gdshaderinc")
	var skipping := false
	var hidden := 0
	for line in code.split("\n"):
		if line.begins_with("#ifndef STILL"):
			skipping = true
		elif line.begins_with("#endif"):
			skipping = false
		elif line.split("//")[0].contains("TIME"):
			T.ok(skipping, "people would read TIME: " + line)
			hidden += 1
	T.ok(hidden > 0, "the wind is still there for plants")


func test_walkers_wear_it():
	var w := Walker.new()
	Engine.get_main_loop().root.add_child(w)
	T.eq(w._lighting.shader, Walker.STILL)
	w.recast()
	w.free()


func test_only_steady_particles_hurry():
	var mist := _particles(12.0)
	T.ok(Warmup.steady(mist))
	var brief := _particles(1.0)
	T.ok(not Warmup.steady(brief), "short warm-ups are cheap")
	var moths := _particles(12.0)
	moths.process_material.turbulence_enabled = true
	T.ok(not Warmup.steady(moths), "swirls need the short steps")
	var leaves := _particles(12.0)
	leaves.process_material.gravity = Vector3(0, -0.4, 0)
	T.ok(not Warmup.steady(leaves), "falling needs the short steps")
	for p in [mist, brief, moths, leaves]:
		p.free()


func test_doors_know_the_room_ahead():
	var was = Game.state
	Game.state = GameStateData.new()
	var passage := MapPassage.new()
	for label in MapPassage.DOORS:
		var way: Array = passage._leads_to(MapPassage.DOORS[label])
		T.eq(way, [MapPassage.DOORS[label][0], false], label)
		T.ok(ResourceLoader.exists(Game.map_path(way[0])), label)
	Game.state.set_flag("prologue_pending")
	Game.state.map = LongOpening.BUS
	T.eq(passage._leads_to(MapPassage.DOORS["bus_out"]), ["churchyard", true])
	passage.free()
	Game.state = was
