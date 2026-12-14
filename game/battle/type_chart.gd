class_name TypeChart
extends RefCounted
## Dusk's eight types. There is no chart: each creature lists what it's weak to
## and the one thing it resists, in species.json.

const TYPES := ["Water", "Fire", "Rock", "Wind", "Nature", "Dark", "Ice", "Electric"]
const WEAKNESS := 1.5
const RESISTED := 0.6


## What a hit of this type is multiplied by against `c`.
static func against(type: String, c: Creature) -> float:
	if type in c.data().get("weak", []):
		return WEAKNESS
	return RESISTED if type in c.data().get("resists", []) else 1.0
