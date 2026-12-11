extends RefCounted


func _lights(n: Node) -> Array:
	var out := []
	if n is LampLight:
		out.append(n)
	for c in n.get_children():
		out.append_array(_lights(c))
	return out


func test_harbour_loads():
	Game.new_game()
	var h: Node = load("res://maps/harbour.tscn").instantiate()
	h.run_dialogue = false
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	T.ok(h.has_node("Atmosphere"))
	T.ok(_lights(h).size() >= 4, "lamp lights: %d" % _lights(h).size())
	var flickering := _lights(h).filter(func(l): return l.flicker > 0.0)
	T.ok(flickering.size() >= 2, "keeper's lantern and Wick's flame flicker")
	h.free()


func test_atmosphere_loads():
	var a: Node = load("res://world/atmosphere.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	var cm: CanvasModulate = a.get_node("Grade")
	T.eq(cm.color, Color(0.40, 0.45, 0.60))
	T.eq(a.fog_density, 0.55)
	a.free()


func test_lamp_light_mirrors_with_actor():
	var actor := Actor.new()
	var l := LampLight.new()
	l.position = Vector2(-7, -6)
	l.mirror_with_actor = true
	actor.add_child(l)
	(Engine.get_main_loop() as SceneTree).root.add_child(actor)
	actor.facing = Vector2i.RIGHT
	l._process(0.0)
	var right_x := l.position.x
	actor.facing = Vector2i.LEFT
	l._process(0.0)
	T.eq(l.position.x, -right_x)
	actor.free()
