class_name Residents
extends RefCounted
## The friends who aren't travelling, about the house at Ada's. Walk up to one
## to see how they are and take them along.

const LABEL := "home_"
## Clear of the doors, the stairs and the things Rook can look at.
const SPOTS := [Vector3(1.35, 0, -0.85), Vector3(-2.35, 0, 1.75), Vector3(2.95, 0, 0.85),
	Vector3(-3.1, 0, -1.45), Vector3(2.3, 0, 2.35), Vector3(-0.5, 0, -1.65)]

var room: Harbour


func _init(harbour: Harbour) -> void:
	room = harbour


static func species_at(label: String) -> String:
	return label.trim_prefix(LABEL) if label.begins_with(LABEL) else ""


## Matches who's here to who's resting. Anyone still here keeps their spot.
func settle_in() -> void:
	var home: Array = Game.state.resting.map(func(c): return c.species_id)
	var here := {}
	for n: Npc in room.npcs():
		var species := species_at(n.dlg_label)
		if species == "":
			continue
		if species in home:
			here[species] = n.get_meta("spot")
		else:
			n.hide()
			n.queue_free()
	for species: String in home:
		if here.has(species):
			continue
		for i in SPOTS.size():
			if not i in here.values():
				here[species] = i
				_add(species, i)
				break


func _add(species: String, spot: int) -> void:
	var friend := Npc.new()
	friend.name = "Home" + species.capitalize()
	friend.dlg_label = LABEL + species
	friend.start_facing = "right" if SPOTS[spot].x < 0 else "left"
	# The foot line of the battle paintings.
	friend.foot_inset_px = BattleFighter.FOOT_INSET
	# Nobody gets stuck behind a moth.
	friend.collision_layer = 0
	friend.collision_mask = 0
	friend.set_meta("spot", spot)
	for part in ["Shape", "Shadow"]:
		friend.add_child(room.wick.get_node(part).duplicate())
	room.get_node("Npcs").add_child(friend)
	friend.global_position = SPOTS[spot]
	friend.reset_physics_interpolation()
