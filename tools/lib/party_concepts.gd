extends SceneTree
## Local design comparison for the Party and Moves pages. Two concepts on a
## throwaway party of four. No production scene or save is changed.
##   A  Open Journal:     a bound spread, like the Field Guide and Case File.
##   B  Midnight Journal: the pause menu's navy panel, with the friend's big
##                        painted bust standing over the world on the left.
## Tab or Triangle switches concepts. The page itself is party_concepts_page.gd,
## loaded at run time because the menu scripts need the game's autoloads.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var capture := "--stills" in args
	var game := root.get_node("Game")
	game.new_game()
	game.options.resolution = "720p"
	game.options.apply(self)
	var party := [Creature.create("wick", 15), Creature.create("gull", 14), Creature.create("tinclaw", 13), Creature.create("haarmoth", 13)]
	for f in party:
		f.unseen.clear()
	party[0].teach("behind_me")
	party[0].unseen.clear()
	party[0].hp -= 9
	party[2].hp = 5
	party[3].hp -= 12
	party[1].xp += 900
	party[1].unseen.append(party[1].spare()[0])
	game.state.party.assign(party)
	var pier = load("res://ui/title_harbour.gd").new()
	root.add_child(pier)
	if capture:
		pier.stop_audio()
	var layer := CanvasLayer.new()
	layer.layer = 35
	root.add_child(layer)
	var page = load(get_script().resource_path.get_base_dir().path_join("party_concepts_page.gd")).new()
	page.capture = capture
	layer.add_child(page)
	page.setup(party)
	if "--audit" in args:
		await create_timer(0.5).timeout
		for action in ["move_down", "confirm", "move_down", "move_down", "confirm", "confirm", "cancel", "move_right", "case_file", "move_down", "confirm", "move_down", "move_down", "move_down", "move_down", "confirm", "cancel", "cancel"]:
			var event := InputEventAction.new()
			event.action = action
			event.pressed = true
			Input.parse_input_event(event)
			await process_frame
			await process_frame
			event.pressed = false
			Input.parse_input_event(event)
			await process_frame
			print(action, "  ", [page.mode, page.screen, page.sel, page.leaving, page.bringing, page.note, party[page.sel].moves, party[page.sel].trait_id])
		quit()
		return
	if not capture:
		return
	await create_timer(1.1).timeout
	var folder: String = args[args.find("--stills") + 1]
	root.get_node("Controls").use(int(args[args.find("--device") + 1]) if "--device" in args else 0)
	for m in 2:
		page.mode = m
		for shot in [["party", 0, 0, -1], ["party", 2, 0, -1], ["moves", 0, 2, -1], ["moves", 0, 2, 0], ["moves", 0, 4, -1], ["moves", 1, 0, -1]]:
			page.screen = shot[0]
			page.sel = shot[1]
			page.leaving = shot[2]
			page.bringing = shot[3]
			page.note = ""
			page._draw()
			await process_frame
			await RenderingServer.frame_post_draw
			var name := "%s_%s_%d_%d%s.png" % ["ab"[m], page.screen, page.sel, page.leaving, "_in" if page.bringing >= 0 else ""]
			root.get_texture().get_image().save_png(folder.path_join(name))
	quit()
