extends RefCounted
## The save holds observations only. Rebuild the pages from them and the
## story whenever the notebook opens, including for pre-guide saves.

const HABITAT := {
	"briarhound": "Sleeps in the bottom of farm hedges. If a bush full of rose hips yawns, leave it be.",
	"fenlure": "Lies along the bottom of marsh pools. If you see one small light above the water, keep to the path.",
	"rivetusk": "Quarry crews used to follow its nose to find iron. The lumps above its eyes are iron ore.",
	"breakwater": "The Friday fish barrow brings him up onto the quay below the kennels.",
	"cairnram": "Stands on the bank by the marsh gate. Watch for a patch of moss moving against the wind.",
	"thistlehop": "Raids vegetable patches at first light. Leaves the stalks and takes the leaves.",
	"reedveil": "Stands among the reeds with its crest turned into the wind. Look for the gold tip of the beak.",
	"roseshore": "Hauls out on warm stones at low tide. The pink plates dry first.",
	"maplebur": "Sleeps under the hedge. A patch of autumn leaves in spring is a good clue.",
	"wick": "A warm spot by the door. From there she can see both the kitchen and whoever comes up the path.",
	"gull": "Greywings perch on overturned boats. From the keel they can watch both sides of the quay.",
	"tinclaw": "Searches the shallows for scraps. A bait pot makes a good shelter once the bait is gone.",
	"haarmoth": "Rests among reed heads. In a breeze the wings sway at exactly the same pace as the reeds.",
	"bellfry": "Roosts under roofs and bridges. With its wings folded it's easy to mistake for a piece of slate.",
	"sootmouse": "Sleeps in warm flues and behind bread ovens. Follow the black pawprints and you'll find where the crusts went.",
	"cindermoor": "Beds down in heather and in gaps in old walls. Always check a bonfire before you light it.",
	"steamussel": "Clings to rocks around the low tide mark. If one of them is steaming, put your foot somewhere else.",
	"drownbell": "Hauls out on low steps by the water. Watch the rim of the shell rise and fall with each breath.",
}
const TRAITS := {
	"briarhound": "Its thorns leave a friend exposed. Its growl takes the strength out of the whole party's hits.",
	"fenlure": "Its snare leaves a friend exposed. Brace them before the next hit lands.",
	"rivetusk": "Pry leaves a friend exposed. Two stamps mean a charge is coming. Brace or break its guard.",
	"breakwater": "Frost on his shoulders means Breaker Wall is coming. Brace or break his guard.",
	"cairnram": "Stamps twice before Slate Charge. Brace for the hit or break its guard.",
	"thistlehop": "Very quick. It's usually moved before anything can catch it, and a brace won't stop its grab.",
	"reedveil": "Its call exposes an opponent. Watch for the next hit.",
	"roseshore": "Tucks its flippers under the crystals to soften a blow.",
	"maplebur": "Rolls into a ball to brace itself. Watch for the thorns when it uncurls.",
	"wick": "Her flame burns low when she's tired. She can still put a lot of heat behind a single hit.",
	"gull": "A Greywing can put an opponent to sleep with its cry. A hit wakes it up.",
	"tinclaw": "Pulls inside its shell to halve incoming damage. An opposing Tinclaw can also recover guard.",
	"haarmoth": "A beat of its wings can fan a burn. Wind hits harder when the target is burning.",
	"bellfry": "Gains height before a heavy strike. Breaking its guard can stop the follow-up.",
	"sootmouse": "Small and very quick. A faceful of its cinders takes the strength out of the next hit.",
	"cindermoor": "In no hurry. It heats its coat and sits out the worst of a round.",
	"steamussel": "Shuts its shell to halve a hit and recover guard. The jet of hot water comes after.",
	"drownbell": "A deep breath gives away a coming attack that reaches the whole party.",
}
const FRIEND := {
	"breakwater": "He checked my knot before he took the fish. I tied it twice.",
	"cairnram": "Wick took a step. Moss took a step. They kept it up all the way home.",
	"thistlehop": "Ada left one row without a net. I've left it that way.",
	"reedveil": "It followed me as long as I walked slowly. Wick had to come back for us twice.",
	"roseshore": "Wick showed it how to shake the water off. I was standing between them.",
	"maplebur": "It kept the biscuit. I got a leaf in exchange.",
	"wick": "She leans against my leg when she wants me to stay put. I'm getting better at listening.",
	"gull": "I sat down on the quay. Gull came straight over to Wick. I suppose I was in the way.",
	"tinclaw": "Crumb put half a biscuit away for later. Wick watched the lid go on with real concern.",
	"haarmoth": "Brim weighs about as much as an eyelash. I keep reaching up to check my hat.",
}
const MOVE_NOTES := {
	"stamp_twice": "Prepares Slate Charge for the next turn.",
	"climb": "Gains height to prepare a diving strike.",
	"dive": "A heavy diving strike against one target.",
	"deep_breath": "Draws breath for a call that reaches the whole party.",
	"toll": "A powerful call that hits every opponent.",
}
const SIGHTINGS := {
	"trust_lad_met": ["rivetusk", "cannery"],
	"saw_breakwater": ["breakwater", "harbour"],
	"saw_cairnram": ["cairnram", "marsh"],
	"saw_thistlehop": ["thistlehop", "harbour"],
	"saw_maplebur": ["maplebur", "marsh_road"],
	"saw_reedveil": ["reedveil", "marsh_road"],
	"saw_roseshore": ["roseshore", "marsh_road"],
	"recognised_gull": ["gull", "harbour"],
	"gull_befriended": ["gull", "harbour"],
	"lad_quay_won": ["tinclaw", "harbour"],
	"lad_gone": ["tinclaw", "harbour"],
	"saw_tinclaw": ["tinclaw", "marsh"],
	"wild_tinclaw_won": ["tinclaw", "marsh"],
	"tinclaw_befriended": ["tinclaw", "marsh"],
	"saw_haarmoth": ["haarmoth", "marsh"],
	"wild_haarmoth_won": ["haarmoth", "marsh"],
	"haarmoth_befriended": ["haarmoth", "marsh"],
	"marsh_gate_won": ["haarmoth", "marsh"],
	"saw_drownbell": ["drownbell", "cannery"],
	"ring_won": ["drownbell", "cannery"],
}

var observations := {}
var read := {}


func _record(id: String) -> Dictionary:
	if not observations.has(id):
		observations[id] = {"places": [], "moves": [], "studied": false}
	return observations[id]


func encounter(id: String, place: String) -> void:
	var entry := _record(id)
	if place in PlaceNames.ALL and place not in entry.places:
		entry.places.append(place)


func study(id: String) -> void:
	_record(id).studied = true


func witness(id: String, move: String) -> void:
	var entry := _record(id)
	if move not in entry.moves and not GameData.move(move).is_empty():
		entry.moves.append(move)


func to_dict() -> Dictionary:
	return {"observations": observations.duplicate(true), "read": read.duplicate()}


func restore(data: Variant) -> void:
	if not data is Dictionary:
		return
	var saved = data.get("observations")
	if saved is Dictionary:
		for id in saved:
			if not id is String or GameData.species(id).is_empty() or not saved[id] is Dictionary:
				continue
			var row: Dictionary = saved[id]
			if row.get("studied") is bool and row.studied:
				study(id)
			if row.get("places") is Array:
				for place in row.places:
					if place is String and place in PlaceNames.ALL:
						encounter(id, place)
			if row.get("moves") is Array:
				for move in row.moves:
					if move is String and not GameData.move(move).is_empty():
						witness(id, move)
	var marks = data.get("read")
	if marks is Dictionary:
		for id in marks:
			if id is String and marks[id] is String and not GameData.species(id).is_empty():
				read[id] = marks[id]


func pages(s: GameStateData) -> Array[Dictionary]:
	var known := observations.duplicate(true)
	var friends := {}
	const HOMES := {"breakwater": "harbour", "cairnram": "marsh", "thistlehop": "harbour", "gull": "harbour", "tinclaw": "marsh", "haarmoth": "marsh"}
	for c: Creature in s.party + s.resting:
		friends[c.species_id] = c
		_add(known, c.species_id, HOMES.get(c.species_id, ""))
	for flag in SIGHTINGS:
		if s.has_flag(flag):
			_add(known, SIGHTINGS[flag][0], SIGHTINGS[flag][1])
	if s.has_flag("pike_tried") or s.has_flag("pike_won"):
		_add(known, "bellfry", "cannery")
		_add(known, "tinclaw", "cannery")
	if s.case_file.has_clue("sawn_planks"):
		_add(known, "gull", "harbour")
	var out: Array[Dictionary] = []
	var ids := known.keys()
	ids.sort()
	if "wick" in ids:
		ids.erase("wick")
		ids.push_front("wick")
	for id in ids:
		var entry: Dictionary = known[id]
		entry.id = id
		entry.friend = friends.has(id)
		entry.creature = friends[id] if entry.friend else Creature.create(id, 1)
		entry.name = entry.creature.display_name()
		entry.notes = _notes(s, id, entry.friend)
		entry.places.sort()
		entry.weak = TypeChart.met(entry.creature, "weak", s.chapter()) if entry.studied or entry.friend else []
		entry.resists = TypeChart.met(entry.creature, "resists", s.chapter()) if entry.studied or entry.friend else []
		entry.stamp = JSON.stringify([entry.places, entry.moves, entry.studied, entry.friend, entry.notes.hash(), entry.weak, entry.resists])
		entry.unread = read.get(id, "") != entry.stamp
		out.append(entry)
	return out


static func _add(known: Dictionary, id: String, place := "") -> void:
	if not known.has(id):
		known[id] = {"places": [], "moves": [], "studied": false}
	if place != "" and place not in known[id].places:
		known[id].places.append(place)


static func _notes(s: GameStateData, id: String, friend: bool) -> Array[String]:
	var notes: Array[String] = []
	if friend and id in FRIEND:
		notes.append(FRIEND[id])
	match id:
		"wick":
			if s.has_flag("sat_with_wick"):
				notes.append("I whistled Ada's call for supper. Wick knew it was me. She asked me to do it again.")
			if s.has_flag("photo_seen"):
				notes.append("Ada wrote that one of us was brave about the bus. Wick was eight weeks old. It was Wick.")
			if s.has_flag("wick_bus_ride"):
				notes.append("My foot went numb before the first stop. She still thinks she fits in my lap. I let her try.")
		"gull":
			if s.has_flag("recognised_gull"):
				notes.append("I knew that bird at once. I still looked behind it for Ada.")
			if s.case_file.has_clue("sawn_planks"):
				notes.append("I was looking at the new boards. Gull went under the steps and brought me the old ones.")
		"tinclaw":
			if s.has_flag("lad_quay_won"):
				notes.append("Missed my boot by an inch. I checked the leather anyway.")
			if s.has_flag("saw_tinclaw"):
				notes.append("One rustle of a biscuit wrapper and the bait pot hit the ground.")
		"haarmoth":
			if s.has_flag("marsh_gate_won"):
				notes.append("It spread its wings across the path. I could barely see the chain behind it.")
			if s.has_flag("saw_haarmoth"):
				notes.append("Every time I stood still it came a little closer. I tried taking a step. Gone.")
		"bellfry":
			if s.has_flag("pike_tried"):
				notes.append("I checked the gate, the yard and both windows. Next time, look up.")
		"sootmouse":
			if s.has_flag("sparred_sootmouse"):
				notes.append("It sat on my boot to eat the toast. I've got two black pawprints on the leather now.")
		"cindermoor":
			if s.has_flag("sparred_cindermoor"):
				notes.append("I put the apple down. What I'd taken for a gorse bush got up and came over.")
		"steamussel":
			if s.has_flag("sparred_steamussel"):
				notes.append("I thought somebody had left a kettle on the step.")
		"drownbell":
			if s.has_flag("saw_drownbell"):
				notes.append("I thought it was a broken bell. Then she blinked. There's a scar just under the eye.")
			if s.has_flag("wick_helped_seal"):
				notes.append("Wick put her chin on the step. After a while Drownbell did the same.")
			if s.has_flag("bell_tied"):
				notes.append("I tied the rope down. Both eyes shut at once. How long had she been waiting to sleep?")
	notes.reverse()
	return notes
