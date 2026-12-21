class_name CityDawn
extends RefCounted
## Part 5 starts at half past five: Dunmore is early for the ten to six and
## the café is shut. The street is built at night, so part 5 turns it to
## dawn as it opens (`_slippers` in the director): a low gold sun from the east, a pale sky, lamps still
## on but fading, no moths. Alder's oven is already lit.

const SUN := Color("#FFC98F")
const SKY := Color("#C9B9C4")
const AMBIENT := Color("#E8D6CC")
## The lamps are on a timer that hasn't caught up with the sunrise.
const LAMP := 0.6
## The sun, not the lamps, catches the wet cobbles now (the night is 1).
const WET := 0.45


static func apply(room: Node3D) -> void:
	var world := room.get_node("Environment") as WorldEnvironment
	world.environment = world.environment.duplicate()
	var env := world.environment
	env.background_color = SKY
	env.ambient_light_color = AMBIENT
	env.ambient_light_energy = 1.0
	var sun := room.get_node("Lights/Moon") as DirectionalLight3D
	sun.light_color = SUN
	sun.light_energy = 1.85
	env.glow_intensity = 0.76
	# Low in the south east, behind the viewer: it lights the shop fronts gold
	# and throws everyone's shadow up the street.
	sun.basis = Basis.looking_at(Vector3(-0.62, -0.34, -0.75).normalized())
	for light in room.get_node("Lights").get_children():
		if light is FlickerLight and light.name.begins_with("Lamp"):
			# The pool on the cobbles fades with its lamp.
			var pool := light.get_node_or_null("Pool") as SpotLight3D
			if pool:
				pool.light_energy *= LAMP / light.base_energy
			light.base_energy = LAMP
			light.light_energy = LAMP
	for drift: Node3D in room.get_node("Air").get_children():
		if drift.name.begins_with("Moths"):
			drift.hide()
	for id in ["Street", "Lane", "Road"]:
		var wet := room.get_node_or_null("World/" + id) as MeshInstance3D
		if wet and wet.material_override is ShaderMaterial:
			wet.material_override = wet.material_override.duplicate()
			wet.material_override.set_shader_parameter("strength", WET)
