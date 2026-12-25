class_name LongOpening
extends RefCounted
## Each city scene restarts at its opening mark on Continue.

const FLAG := "long_opening"
const FED := "fed_litter"
const LAUNDRY := "laundry_row"
const ROOM := "res://prologue/laundry_row.tscn"
const WORDS := "res://prologue/opening.dlg"
const CITY := "city_walk"
const FLAT := "city_flat"
const BUS := "last_bus"
const MAPS := {
	LAUNDRY: ROOM,
	CITY: "res://prologue/city_walk.tscn",
	FLAT: "res://prologue/city_flat.tscn",
	BUS: "res://prologue/last_bus.tscn",
}


## Skip to the funeral with the chosen goodbye.
static func finish(state: GameStateData) -> void:
	for flag: String in state.flags.keys():
		if flag.begins_with("d_"):
			state.set_flag(flag, false)
	state.set_flag("prologue_pending", false)
	state.set_flag("prologue_done")
	state.set_flag("funeral_pending")
	state.map = "churchyard"
	state.position = Vector3.INF
	state.facing = Vector2.DOWN
