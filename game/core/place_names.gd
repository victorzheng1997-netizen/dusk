class_name PlaceNames
extends RefCounted
## What the player sees each map called. On its own because the map builder
## loads it, and that can't compile anything that uses an autoload.

const ALL := {
	"fire_city": "The city", "fire_room": "Interview room 2", "fire_flat": "Rook's flat",
	"barney_home": "Barney’s home",
	"grace_home": "Grace’s house",
	"vale_home": "Mrs Vale’s house",
	"cottage": "Ada's cottage", "bedroom": "Rook's old room",
	"laundry_row": "Laundry Row", "city_walk": "The city",
	"city_flat": "The flat", "last_bus": "The last bus",
	"churchyard": "Churchyard", "chapel": "Chapel", "harbour": "Greyhallow quay",
	"inn": "The Drowned Lantern", "inn_room": "Room Three", "marsh": "Salt marsh",
	"cannery": "Coyle's cannery", "office": "Weigh office",
	"west_road": "West Road", "practice": "Veterinary practice",
	"records": "County Records", "kennels": "Ada's kennels", "marsh_road": "Marsh Road",
	"marsh_pen": "The holding pen", "feed_room": "Feed room", "kit_home": "Kit's kitchen",
}
