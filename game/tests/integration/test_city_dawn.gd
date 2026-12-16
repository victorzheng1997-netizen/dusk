extends RefCounted
## Part 5 is half past five in the morning: Dunmore is early for the ten to
## six and the café is shut. The baker is up.


func _walk() -> Node3D:
	var room: Node3D = load("res://prologue/city_walk.tscn").instantiate()
	CityDawn.apply(room)
	return room


func _luma(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


func test_dawn_warms_the_sun_and_pales_the_sky():
	var room := _walk()
	var sun := room.get_node("Lights/Moon") as DirectionalLight3D
	T.ok(sun.light_energy >= 1.5, "a low sun, not the moon: %s" % sun.light_energy)
	T.ok(sun.light_color.r > sun.light_color.b, "the sun is warm: %s" % sun.light_color)
	var env := (room.get_node("Environment") as WorldEnvironment).environment
	T.ok(_luma(env.background_color) > _luma(Color("#59627F")), "the sky is paler than the night street")
	room.free()


func test_dawn_fades_the_lamps_and_keeps_the_oven():
	var room := _walk()
	var lamps := 0
	for light in room.get_node("Lights").get_children():
		if light.name.begins_with("Lamp"):
			lamps += 1
			T.ok(light.visible and (light as FlickerLight).base_energy < 1.0, "%s is still on but fading" % light.name)
	T.ok(lamps >= 4, "the street keeps its lamps")
	T.eq((room.get_node("Lights/BakeryWindow") as FlickerLight).base_energy, 1.6)
	room.free()


func test_dawn_has_no_moths():
	var room := _walk()
	for drift in room.get_node("Air").get_children():
		if drift.name.begins_with("Moths"):
			T.ok(not drift.visible, "%s is gone at dawn" % drift.name)
	T.ok(room.get_node("Air/BakerySteam").visible, "the oven still steams")
	room.free()


## A restarted part 5 must not dim the street twice.
func test_dawn_applied_twice_looks_the_same():
	var room := _walk()
	CityDawn.apply(room)
	var street := room.get_node("World/Street") as MeshInstance3D
	T.eq(street.material_override.get_shader_parameter("strength"), CityDawn.WET)
	T.eq((room.get_node("Lights").get_children().filter(func(l): return l.name.begins_with("Lamp"))[0] as FlickerLight).base_energy, CityDawn.LAMP)
	room.free()

