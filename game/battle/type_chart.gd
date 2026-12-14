class_name TypeChart
extends RefCounted
## Dusk's eight types. There is no chart: each creature lists what it's weak to
## and the one thing it resists, in species.json.

const TYPES := ["Water", "Fire", "Rock", "Wind", "Nature", "Dark", "Ice", "Electric"]
const WEAKNESS := 1.5
const RESISTED := 0.6
## Nobody has met these types before this chapter, so they aren't listed until
## then. Damage always counts every weakness.
const MET_FROM := {"Electric": 4, "Ice": 5}


## What a hit of this type is multiplied by against `c`.
static func against(type: String, c: Creature) -> float:
	if type in c.data().get("weak", []):
		return WEAKNESS
	return RESISTED if type in c.data().get("resists", []) else 1.0


## `list` is "weak" or "resists": the types on it the player has met.
static func met(c: Creature, list: String, chapter: int) -> Array:
	return (c.data().get(list, []) as Array).filter(func(t): return chapter >= MET_FROM.get(t, 1))
