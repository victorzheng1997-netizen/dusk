class_name Place
extends RefCounted
## What makes one location different. Harbour runs every map the same way
## and asks its Place at the moments below. A new map gets a script here and
## a line in Harbour.PLACES. Override only what the location needs.

var room: Harbour
## What Wick talks about here.
var wick_chat := "wick_away"


func _init(harbour: Harbour) -> void:
	room = harbour


## The map has loaded. Nothing has been restored from the save yet.
func open() -> void:
	pass


## Everyone is in position. Also runs on the title and in the benchmark,
## where there is no dialogue.
func furnish() -> void:
	pass


func tune(_sound: HarbourSound) -> void:
	pass


## The dialogue box, sound and acting are ready. Add scene scripts here.
func begin() -> void:
	pass


## The game opened on this map, with no door to come through.
func start() -> void:
	room.arrive()


## Rook has just come in.
func arrive() -> void:
	pass


## Match the scenery to the story. Runs after every conversation.
func refresh() -> void:
	pass


func is_here(npc: Npc) -> bool:
	return npc.is_present(Game.state) and not npc.get_meta("resting", false)


## Some conversations read differently here.
func scene_for(label: String) -> String:
	return wick_chat if label == "wick_idle" else label


## The scene to play when Rook works something out here.
func deduction_for(label: String) -> String:
	return label


func before_dialogue(_label: String) -> void:
	pass


## Harbour waits for this before it saves.
func after_dialogue(_label: String) -> void:
	pass


## True when the pose was handled here.
func pose(_actor: String, _pose: String) -> bool:
	return false


func before_battle(_battle_id: String) -> void:
	pass


func after_battle(_battle_id: String, _result: String) -> void:
	pass
