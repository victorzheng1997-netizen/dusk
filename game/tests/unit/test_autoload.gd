extends RefCounted
func test_autoload():
	var root = (Engine.get_main_loop() as SceneTree).root
	T.ok(root.has_node("Game"), "Game autoload in script mode")
