class_name Encounters
extends RefCounted
## Fights in the world: starting one where Rook stands, picking up the story
## afterwards, and the people who leave once it's settled.

## Who goes when their part is over, and whether they only step aside.
const LEAVERS := {"lad": false, "ferris": true, "pike": true}

var room: Harbour


func _init(harbour: Harbour) -> void:
	room = harbour


func fight(battle_id: String) -> void:
	var data := GameData.battle(battle_id)
	var result := "lost"
	for c: Creature in Game.state.party:
		if not c.fainted() and not c.moves.is_empty():
			room.place.before_battle(battle_id)
			var sound := room.get_node("HarbourSound") as HarbourSound
			sound.score.in_battle = true
			# A creature standing in the yard becomes the fighter itself.
			var animal := room.find_npc(battle_id) if battle_id == "ring" or data.get("wild", false) else null
			if animal:
				animal.hide()
			await room.stage.enter(battle_id, c.species_id, data.get("enemy", {}).get("species", ""))
			result = await room.battle.start(battle_id, room.stage)
			sound.score.in_battle = false
			await room.stage.exit()
			if animal and (battle_id == "ring" or result in ["left", "lost"]):
				animal.show()
			break
	var label := Game.handle_battle_end(battle_id, result)
	if result == "lost":
		place_after_loss(battle_id)
	room.place.after_battle(battle_id, result)
	if room.dialogue.is_open():
		# The original run owns the autosave, including the follow-up.
		room.dialogue.resume(label)
	else:
		# --dev-battle skipped the opening conversation.
		print("dev battle: ", result, " -> ", label)
		if label != "":
			room.play_scene(label)
		else:
			Game.busy = false


## Rook back in front of the opponent, close enough to try again.
func place_after_loss(battle_id: String) -> void:
	var npc := room.find_npc(GameData.battle(battle_id).get("opponent", ""))
	if not npc or not HarbourLayout.ARENAS.has(battle_id):
		return
	var centre: Vector3 = HarbourLayout.ARENAS[battle_id].centre
	var offset := npc.global_position.direction_to(centre)
	var at := npc.global_position
	for who: Walker in [room.rook, room.wick]:
		at += offset
		who.velocity = Vector3.ZERO
		who.global_position = at
		who.face_toward(npc.global_position)
		who.reset_physics_interpolation()
	npc.face_toward(room.rook.global_position)


## Anyone the story has finished with walks off.
func see_off() -> void:
	for id: String in LEAVERS:
		var npc := room.find_npc(id)
		if npc and npc.visible and not npc.is_present(Game.state):
			_walk_off(npc, LEAVERS[id])


## Lets a guard leave mid-conversation and opens their gate at once.
func depart(guard: Npc, dir := Vector2.UP) -> void:
	if not guard or not guard.visible:
		return
	_walk_off(guard, true, dir)
	guard.set_present(false)


## Open the gate immediately. A separate walker takes the path around
## the barrels so the lad's blocking body never travels down the quay.
func _walk_off(npc: Npc, step_aside: bool, dir := Vector2.UP) -> void:
	var walker := Walker.new()
	walker.name = npc.name + "WalkOff"
	walker.player_controlled = false
	walker.frames_dir = npc.frames_dir
	walker.foot_inset_px = npc.foot_inset_px
	walker.collision_layer = 0
	walker.collision_mask = 1
	walker.add_child(npc.get_node("Shape").duplicate())
	walker.add_child(npc.get_node("Shadow").duplicate())
	room.add_child(walker)
	walker.global_position = npc.global_position
	walker.reset_physics_interpolation()
	walker.input_override = dir if step_aside else Vector2.RIGHT
	walker.face_toward(npc.global_position + Vector3(walker.input_override.x, 0, walker.input_override.y))
	var walk := walker.create_tween()
	if step_aside:
		walk.tween_interval(0.28 if dir != Vector2.UP else 0.18)
	else:
		walk.tween_interval(0.65)
		walk.tween_callback(func(): walker.input_override = Vector2.UP)
		walk.tween_interval(1.25)
	walk.tween_property(walker.get_node("Sprite"), "transparency", 1.0, 0.45)
	walk.parallel().tween_property(walker.get_node("Shadow"), "transparency", 1.0, 0.45)
	walk.tween_callback(walker.queue_free)
