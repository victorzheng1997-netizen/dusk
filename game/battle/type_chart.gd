class_name TypeChart
extends RefCounted
## Dusk's eight-type chart. Anything not listed is x1. The reasons are in
## docs/battle/ice-electric.md and the battle bible.

const TYPES := ["Water", "Fire", "Rock", "Wind", "Nature", "Dark", "Ice", "Electric"]
## Nothing has these yet, so the screen doesn't mention them. Take one out when
## its first creature goes in: Electric in Chapter 4, Ice in Chapter 5.
const NOT_MET := ["Ice", "Electric"]

const STRONG := {
	"Water": ["Fire", "Rock", "Ice"],
	"Fire": ["Nature", "Dark", "Ice"],
	"Rock": ["Fire", "Wind", "Electric"],
	"Wind": ["Nature", "Dark"],
	"Nature": ["Water", "Rock"],
	"Dark": ["Dark", "Wind", "Electric"],
	"Ice": ["Rock", "Nature"],
	"Electric": ["Water", "Wind"],
}

const WEAK := {
	"Water": ["Water", "Nature"],
	"Fire": ["Water", "Rock", "Fire"],
	"Rock": ["Nature"],
	"Wind": ["Rock", "Electric"],
	"Nature": ["Fire", "Wind", "Ice"],
	"Dark": ["Fire"],
	"Ice": ["Water", "Fire", "Ice"],
	"Electric": ["Rock", "Dark", "Electric"],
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
