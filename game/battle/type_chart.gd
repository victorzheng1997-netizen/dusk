class_name TypeChart
extends RefCounted
## Dusk's six-type chart. Anything not listed is x1.

const TYPES := ["Water", "Fire", "Rock", "Wind", "Nature", "Dark"]

const STRONG := {
	"Water": ["Fire", "Rock"],
	"Fire": ["Nature", "Dark"],
	"Rock": ["Fire", "Wind"],
	"Wind": ["Nature", "Dark"],
	"Nature": ["Water", "Rock"],
	"Dark": ["Dark", "Wind"],
}

const WEAK := {
	"Water": ["Water", "Nature"],
	"Fire": ["Water", "Rock", "Fire"],
	"Rock": ["Nature"],
	"Wind": ["Rock"],
	"Nature": ["Fire", "Wind"],
	"Dark": ["Fire"],
}


static func multiplier(atk: String, def: String) -> float:
	if STRONG.get(atk, []).has(def):
		return 2.0
	if WEAK.get(atk, []).has(def):
		return 0.5
	return 1.0


## Product across all of the defender's types (one or two).
static func multiplier_vs(atk: String, def_types: Array) -> float:
	var m := 1.0
	for t in def_types:
		m *= multiplier(atk, t)
	return m
