class_name BattleRules
extends RefCounted
## The rules of a fight, with no knowledge of the screen. Rook and up to two
## creatures each act once a round in any order, against enemies that show what
## they're about to do. Nothing misses and no damage is rolled. `rng` only picks
## the enemies' plans.
##
##   act(who, command, target) -> events   who is "rook" or a friend's id
##   end_round() -> events                 the enemies' half, then new plans
##   send_in(id) -> events                 fill a fainted friend's place, free
##   commands(who), targets(who, command)  what can be chosen now
##   preview(...), forecast()              exactly what would happen
##
## Friends are "p0", "p1"... by party order, enemies "e0", "e1". `field` holds
## the friends on the field by place. Every event carries `now`, the numbers to
## show once it has played. `result` ends as "won", "lost", "befriended" or
## "left".

const MAX_EFFORT := 5
const AFFINITY := 1.25
const OPEN := 1.5
const STEADY := 1.5
const SHAKEN := 0.65
const BRACED := 0.5
const EXPOSED := 1.25
const COVERED := 0.65       # for hits meant for the other one
const NIMBLE := 0.85        # from anything slower
const COMBO := 1.8
const PATCHES := 2
const PATCH_SHARE := 0.45
const REVIVE_SHARE := 0.4
const BURN_SHARE := 0.07
## A story fight is built for two. Each friend in reserve who can fight makes
## its enemies this much healthier and hit this much harder.
const CROWD_HEALTH := 0.05
const CROWD_MIGHT := 0.25
const SPAR_HEALTH := 1.45
const SPAR_MIGHT := 1.3
const LOW_LIGHT := 1.15
const LOOKOUT := 1.2
const FAITHFUL := 0.85
const SOFT_WINGS := 0.85
const HARD_SHELL := 0.8
const SKITTISH := 0.85
const FIRST_BITE := 1.2
const BREATHER := 0.3       # health everyone gets back after a win
## Only one of these at a time. Braced and Exposed sit beside them.
const LASTS := {"Burned": 3, "Soaked": 3, "Shaken": 2, "Asleep": 1}
const EXPOSED_LASTS := 2

## cost is effort, aim is who it can point at.
const ROOK := {
	"read": {"name": "Study", "note": "Learn what one enemy is weak to. The next hit on it takes 1 more guard."},
	"steady": {"name": "Encourage", "cost": 1, "note": "Their next attack is 50% stronger. If they were weakened, that ends."},
	"taps": {"name": "Two Taps", "note": "Wick comes back to Rook's side. Anything wrong with her ends, and she acts again this round. Once a fight."},
	"call": {"name": "Cover", "cost": 1, "note": "One takes the hits meant for the other this round. Those hits do 35% less."},
	"patch": {"name": "Patch up", "cost": 2, "note": "Heals, and clears burns and soaking. Gets a fainted friend back up."},
	"whistle": {"name": "Call", "cost": 2, "note": "Whistle for a friend who's staying at Ada's. They help once, then run home."},
	"confront": {"name": "Confront", "note": "Takes 1 guard from every enemy."},
	"befriend": {"name": "Befriend", "note": "Works at half health, or once its guard is broken."},
}
## Two Taps first shows up in this round.
const TAPS_OPENS := 2
## Befriending: the right one is the fight's friend_action.
const KINDNESS := ["offer", "wait", "wick"]


class Unit:
	var id := ""
	var c: Creature
	var foe := false
	var hp := 1
	var top := 1
	var guard := 0
	var full_guard := 0
	var open := 0           # rounds left with a broken guard
	var status := ""
	var left := 0           # rounds of it left
	var fresh := false      # came on in the enemies' half, so this round doesn't count
	var steady := false
	var marked := false
	var known := false      # its weaknesses have been seen
	var braced := false
	var exposed := 0
	var might := 1.0
	var acts := 1           # moves it makes each round
	var kit := {}           # an enemy's moves and how often it plans each
	var charge := ""        # what it has wound up for
	var habits: Array = []  # how an enemy fights beyond its plans (BattlePlans)
	var plans: Array = []   # [{move, place, stopped}], stopped is "", "open" or "asleep"
	var was_stopped := false
	var alert := false      # stopped last round, so it keeps its moves this one
	var struck := false     # a friend has hit it since it last planned
	var trait_id := ""      # a friend's trait
	var spent := {}         # traits that have gone off as often as they may
	var atk := 0
	var def := 0
	var foc := 0
	var res := 0
	var spd := 0
	var types: Array = []
	var weak: Array = []
	var resists: Array = []

	func up() -> bool:
		return hp > 0

	func cache_stats() -> void:
		atk = c.stat("atk")
		def = maxi(c.stat("def"), 1)
		foc = c.stat("foc")
		res = maxi(c.stat("res"), 1)
		spd = c.stat("spd")
		var d := c.data()
		types = d.get("types", [])
		weak = d.get("weak", [])
		resists = d.get("resists", [])

	func copy() -> Unit:
		var u := Unit.new()
		u.id = id
		u.c = c
		u.foe = foe
		u.hp = hp
		u.top = top
		u.guard = guard
		u.full_guard = full_guard
		u.open = open
		u.status = status
		u.left = left
		u.fresh = fresh
		u.steady = steady
		u.marked = marked
		u.known = known
		u.braced = braced
		u.exposed = exposed
		u.might = might
		u.acts = acts
		u.kit = kit
		u.charge = charge
		u.habits = habits
		u.was_stopped = was_stopped
		u.alert = alert
		u.struck = struck
		u.trait_id = trait_id
		u.atk = atk
		u.def = def
		u.foc = foc
		u.res = res
		u.spd = spd
		u.types = types
		u.weak = weak
		u.resists = resists
		if not plans.is_empty():
			var copied: Array = []
			copied.resize(plans.size())
			for i in plans.size():
				copied[i] = plans[i].duplicate()
			u.plans = copied
		if not spent.is_empty():
			u.spent = spent.duplicate()
		return u


var units := {}
var field: Array = []
## Places to fill before anyone can act. Only ever at the start of a round, so
## somebody patched up in reserve waits for the next one.
var empty_places: Array = []
var effort := 1
var patches := PATCHES
var round_no := 0
var acted := {}
var cover := ""             # whoever is stepping in this round
var result := ""
var wild := false
var spar := false           # a game with nothing at stake
var withdraw := false       # a story fight Rook may call off
var friend_action := ""
var owned := false          # Rook already travels with one
var can_confront := false
var confronted := false
var helper := {}            # {every, bonus}: what the enemies' owner does for them
var helping := false        # this round
var at_home := {}           # id -> Unit: friends staying at Ada's
var called := {}            # those who have already been
var opens := {}             # {Rook's command: the round it first shows up}
var tapped := false         # Two Taps, once a fight
var again := {}             # friends with another turn coming this round
var events_on := true       # the balance tool turns the snapshots off
var _quiet := false         # internal AI trials skip event dictionary construction
var rng := RandomNumberGenerator.new()


## `battle` is an entry of battles.json, `party` the creatures with Rook.
## `resting` are the friends at Ada's: "h0", "h1" and so on.
static func create(battle: Dictionary, party: Array, rng_seed: int, resting := []) -> BattleRules:
	var r := BattleRules.new()
	r.rng.seed = rng_seed
	r.wild = battle.get("wild", false)
	r.spar = battle.get("spar", false)
	r.withdraw = battle.get("withdraw", false)
	r.friend_action = battle.get("friend_action", "")
	r.helper = battle.get("helper", {})
	r.opens = battle.get("opens", {})
	r.effort = int(battle.get("effort", 1))
	for i in party.size():
		var u := Unit.new()
		u.id = "p%d" % i
		u.c = party[i]
		u.top = u.c.max_hp()
		u.hp = clampi(u.c.hp, 0, u.top)
		u.trait_id = u.c.trait_id
		u.cache_stats()
		r.units[u.id] = u
		if u.up() and r.field.size() < 2:
			r.field.append(u.id)
	for i in resting.size():
		var u := Unit.new()
		u.id = "h%d" % i
		u.c = resting[i]
		u.top = u.c.max_hp()
		u.hp = u.top
		u.cache_stats()
		r.at_home[u.id] = u
	var crowd := r.reserves().size() if battle.has("opponent") else 0
	var pressure := 1.0 + CROWD_MIGHT * crowd
	var endurance := 1.0 + CROWD_HEALTH * crowd
	# After the long investigation, soften the return to combat
	# for a pair, and put less of the reserve challenge into incoming hits.
	if battle.get("chapter", 0) == 7:
		# A low-HP reserve can absorb fewer hits. Give it a smaller share
		# of the increase, reaching the full share at Moss's level 14 HP.
		# Most of the extra might comes with the first reserve, since Tug
		# always joins before this chapter.
		var support := 0.0
		for reserve in r.reserves():
			support += clampf((reserve.top - 33.0) / 12.0, 0.65, 1.0)
		pressure = 0.80 + 0.24 * minf(support, 1.0) + 0.08 * maxf(support - 1.0, 0.0)
		endurance = 1.0 + 0.16 * support
	var foes: Array = battle.get("enemies", [])
	# A visitor on its own puts up more of a fight against two.
	var outnumbered := r.spar and r.field.size() > foes.size()
	for i in foes.size():
		var d: Dictionary = foes[i]
		var u := Unit.new()
		u.id = "e%d" % i
		u.foe = true
		u.c = Creature.create(d.species, _wicks_level(party) if r.spar else _keeping_up(d, party))
		u.top = roundi(u.c.max_hp() * float(d.get("health", 1.0)) * endurance * (SPAR_HEALTH if outnumbered else 1.0))
		u.hp = u.top
		u.full_guard = int(d.get("guard", 3))
		u.guard = u.full_guard
		u.acts = int(d.get("acts", 1))
		u.might = float(d.get("might", 1.0)) * pressure * (SPAR_MIGHT if outnumbered else 1.0)
		u.kit = d.get("plans", {})
		u.habits = d.get("habits", [])
		u.cache_stats()
		r.units[u.id] = u
	if r.field.is_empty():
		r.result = "lost"
	else:
		r._new_round([])
	return r


## Whoever comes for a game is about as strong as she is.
static func _wicks_level(party: Array) -> int:
	for c: Creature in party:
		if c.species_id == "wick":
			return c.level
	return party[0].level


## Some creatures gain a level for each one Wick has past the story's, up to a
## limit, so doing every other fight helps in a finale without settling it.
static func _keeping_up(d: Dictionary, party: Array) -> int:
	if not d.has("keeps_up"):
		return int(d.level)
	return int(d.level) + clampi(_wicks_level(party) - int(d.keeps_up.past), 0, int(d.keeps_up.most))


## What a fight pays everyone travelling with Rook, however many were in it.
static func reward(battle: Dictionary) -> int:
	if battle.get("spar", false):
		return 0
	if battle.has("reward"):
		return int(battle.reward)
	var best := 0
	for d: Dictionary in battle.get("enemies", []):
		var base := floori(int(GameData.species(d.species).get("xp_yield", 0)) * int(d.level) / 7.0)
		best = maxi(best, base if battle.get("wild", false) else base * 3)
	return best


func copy() -> BattleRules:
	var r := BattleRules.new()
	r.effort = effort
	r.patches = patches
	r.round_no = round_no
	r.cover = cover
	r.result = result
	r.wild = wild
	r.spar = spar
	r.withdraw = withdraw
	r.friend_action = friend_action
	r.owned = owned
	r.can_confront = can_confront
	r.confronted = confronted
	r.helper = helper
	r.helping = helping
	r.opens = opens
	r.tapped = tapped
	r.field = field.duplicate()
	r.acted = acted.duplicate()
	r.again = again.duplicate()
	r.empty_places = empty_places.duplicate()
	r.events_on = false
	r.rng.state = rng.state
	for id in units:
		r.units[id] = units[id].copy()
	r.at_home = at_home
	r.called = called.duplicate()
	r._uses = _uses
	return r


## Anyone in the fight, or a friend who could be called to it.
func who_is(id: String) -> Unit:
	return units.get(id, at_home.get(id))


## The one move a friend runs in to make: the one their kind is known for, or
## the strongest they have.
static func favour(c: Creature) -> String:
	var known: String = GameData.species(c.species_id).get("favour", "")
	if known != "":
		return known
	var best: String = c.moves[0]
	for id: String in c.moves:
		if int(GameData.move(id).get("power", 0)) > int(GameData.move(best).get("power", 0)):
			best = id
	return best


## Leaves the party as the fight left it. Conditions end with the fight.
## Leaves everyone's health as the fight did, and a little better for a win.
func settle() -> void:
	for u: Unit in units.values():
		if not u.foe:
			u.c.hp = mini(u.hp + ceili(u.top * BREATHER), u.top) if result in ["won", "befriended"] else u.hp


# Who is where ----------------------------------------------------------------

func foes() -> Array:
	var out: Array = []
	for u: Unit in units.values():
		if u.foe and u.hp > 0:
			out.append(u)
	return out


## Friends on the field and standing.
func friends() -> Array:
	var out: Array = []
	for id: String in field:
		var u: Unit = units[id]
		if u.hp > 0:
			out.append(u)
	return out


func reserves() -> Array:
	var out: Array = []
	for u: Unit in units.values():
		if not u.foe and u.hp > 0 and not u.id in field:
			out.append(u)
	return out


## The other friend on the field, if it's standing.
func partner(id: String) -> String:
	for other: String in field:
		if other != id and units[other].hp > 0:
			return other
	return ""


## Wick, if she's on the field and standing, or "".
func wick() -> String:
	for id: String in field:
		var u: Unit = units[id]
		if u.c.species_id == "wick" and u.hp > 0:
			return id
	return ""


func left_to_act() -> Array:
	if result != "" or not empty_places.is_empty():
		return []
	var out: Array = []
	if not acted.has("rook"):
		out.append("rook")
	for id: String in field:
		var u: Unit = units[id]
		if u.hp > 0 and not acted.has(id) and u.status != "Asleep":
			out.append(id)
	return out


# Choosing --------------------------------------------------------------------

func _command_ids(who: String) -> Array:
	var ids: Array = []
	if who == "rook":
		var base := ["read", "steady", "taps", "call", "patch", "befriend" if wild else "confront"]
		if spar:
			base.erase("confront")
		if field.size() < 2:
			base.erase("call")
		if not at_home.is_empty():
			base.append("whistle")
		for id: String in base:
			if round_no >= int(opens.get(id, TAPS_OPENS if id == "taps" else 0)):
				ids.append(id)
	else:
		ids = units[who].c.moves.duplicate()
		for u: Unit in units.values():
			if not u.foe and not u.id in field:
				ids.append("switch")
				break
	return ids


## Everything on their menu, usable or not: the command's data plus id and ok.
func commands(who: String) -> Array:
	var ids := _command_ids(who)
	var out := []
	var ready := who in left_to_act()
	for id: String in ids:
		var d := command(who, id).duplicate()
		d.id = id
		d.ok = ready and not targets(who, id).is_empty()
		out.append(d)
	return out


func command(who: String, id: String) -> Dictionary:
	if who == "rook":
		return ROOK.get(id, {})
	return {"name": "Switch", "note": "Uses the turn. Whoever comes in takes the hits meant for this one."} if id == "switch" else GameData.move(id)


## Who it can point at. ["all"], ["self"] or ["none"] when there's no choice.
func targets(who: String, id: String) -> Array:
	var d := command(who, id)
	if d.is_empty() or int(d.get("cost", 0)) > effort:
		return []
	if who == "rook" and round_no < int(opens.get(id, 0)):
		return []
	if who != "rook":
		if id == "switch":
			if cover == who:
				return []
			var out: Array = []
			for u: Unit in units.values():
				if not u.foe and u.hp > 0 and not u.id in field:
					out.append(u.id)
			return out
		if d.get("covers", false) and (cover != "" or partner(who) == ""):
			return []
		if d.get("category", "") == "status" and (d.has("self") or d.has("gain") or d.has("team")):
			return ["self"]
		if d.get("all", false):
			return ["all"]
		var out: Array = []
		for u: Unit in units.values():
			if u.foe and u.hp > 0:
				out.append(u.id)
		return out
	match id:
		"whistle":
			var out: Array = []
			for h: String in at_home:
				if not called.has(h):
					out.append(h)
			return out
		"read":
			var out: Array = []
			for u: Unit in units.values():
				if u.foe and u.hp > 0 and not u.marked:
					out.append(u.id)
			return out
		"taps":
			if tapped or round_no < TAPS_OPENS:
				return []
			var w := wick()
			return [w] if w != "" else []
		"steady":
			var out: Array = []
			for fid: String in field:
				var u: Unit = units[fid]
				if u.hp > 0 and not u.steady and (not acted.has(fid) or u.status == "Shaken"):
					out.append(fid)
			return out
		"call":
			if cover != "":
				return []
			var out: Array = []
			for fid: String in field:
				if units[fid].hp > 0:
					out.append(fid)
			return out if out.size() > 1 else []
		"patch":
			if patches <= 0:
				return []
			var out: Array = []
			for u: Unit in units.values():
				if not u.foe and (u.hp < u.top or u.status == "Burned" or u.status == "Soaked"):
					out.append(u.id)
			return out
		"confront":
			return ["none"] if can_confront and not confronted else []
		"befriend":
			return KINDNESS.duplicate()
	return []


## What a choice would do, as the events it would cause.
func preview(who: String, id: String, target: String) -> Array:
	var r := copy()
	return r.act(who, id, target)


## What the enemies' half would do as things stand:
## {enemy id: [per plan: [{target, amount}]]}.
func forecast() -> Dictionary:
	var r := copy()
	var ev := r._enemies_act()
	var out := {}
	for u: Unit in units.values():
		if u.foe:
			out[u.id] = u.plans.map(func(_p): return [])
	for e in ev:
		if e.t == "hit":
			out[e.who][e.plan].append({"target": e.target, "amount": e.amount})
	return out


# Acting ----------------------------------------------------------------------

func act(who: String, id: String, target := "") -> Array:
	var ev := []
	if not who in left_to_act() or not target in targets(who, id):
		return ev
	var d := command(who, id)
	acted[who] = true
	effort -= int(d.get("cost", 0))
	if id == "whistle":
		_whistle(target, ev)
	elif who == "rook":
		_rook(id, target, ev)
	elif id == "switch":
		_swap(field.find(who), target, ev)
		acted[target] = true
	else:
		_use(units[who], id, foes() if target == "all" else ([] if target == "self" else [units[target]]), ev)
		effort = mini(effort + int(d.get("gain", 0)), MAX_EFFORT)
		if again.has(who):
			again.erase(who)
			acted.erase(who)
	if events_on and not ev.is_empty():
		ev[-1].now = now()
	_check(ev)
	return ev


## Nobody walks out of a story fight unless it allows withdrawing.
func can_leave() -> bool:
	return wild or spar or withdraw


func leave() -> Array:
	var ev := []
	if can_leave() and result == "":
		result = "left"
		_tell(ev, {"t": "end", "result": result})
	return ev


## Someone fresh takes a fainted friend's place and can act this round.
func send_in(id: String) -> Array:
	var ev := []
	if not empty_places.is_empty() and reserves().any(func(u): return u.id == id):
		_swap(empty_places.pop_front(), id, ev)
	return ev


func _swap(place: int, id: String, ev: Array) -> void:
	var from: String = field[place]
	field[place] = id
	_tell(ev, {"t": "switch", "from": from, "who": id, "place": place, "fainted": not units[from].up()})


func _rook(id: String, target: String, ev: Array) -> void:
	var e := {"t": "rook", "id": id, "target": target}
	match id:
		"read":
			units[target].known = true
			units[target].marked = true
		"steady":
			units[target].steady = true
			if units[target].status == "Shaken":
				units[target].status = ""
		"call":
			cover = target
		"taps":
			tapped = true
			e.cleared = units[target].status
			units[target].status = ""
			units[target].exposed = 0
			if acted.has(target):
				acted.erase(target)
			else:
				again[target] = true
		"patch":
			var u: Unit = units[target]
			patches -= 1
			e.revived = not u.up()
			if e.revived:
				# Back on its feet, but not in time to act.
				acted[u.id] = true
			e.amount = mini(roundi(u.top * (REVIVE_SHARE if e.revived else PATCH_SHARE)), u.top - u.hp)
			u.hp += e.amount
			if u.status in ["Burned", "Soaked"]:
				u.status = ""
		"confront":
			confronted = true
			helping = false
			_tell(ev, e)
			for u: Unit in foes():
				_wear(u, 1, ev)
			return
		"befriend":
			var u: Unit = foes()[0]
			e.reason = ""
			if owned:
				e.reason = "owned"
			elif target != friend_action:
				e.reason = "wrong"
			elif u.hp * 2 > u.top and u.open == 0:
				e.reason = "wary"
			elif target == "wick" and wick() == "":
				e.reason = "absent"
			else:
				result = "befriended"
	_tell(ev, e)


## A friend runs in, makes their move and goes. One at a time, once each.
func _whistle(id: String, ev: Array) -> void:
	var u: Unit = at_home[id]
	called[id] = true
	var move := favour(u.c)
	_tell(ev, {"t": "rook", "id": "whistle", "target": id})
	_tell(ev, {"t": "arrive", "who": id, "species": u.c.species_id})
	_use(u, move, _best_for(u, move), ev)
	_tell(ev, {"t": "depart", "who": id})


## Whoever it does the most to: guard first, then damage.
func _best_for(u: Unit, move: String) -> Array:
	var m := GameData.move(move)
	if m.get("all", false):
		return foes()
	if m.has("team") or (m.category == "status" and m.get("self", "") != ""):
		return []
	var best: Unit = null
	var most := -1.0
	for f: Unit in foes():
		var h := hit(u, move, f) if m.category != "status" else {"guard": int(f.status == ""), "amount": 0}
		var worth := 100.0 * mini(h.guard, f.guard) + mini(h.amount, f.hp)
		if worth > most:
			most = worth
			best = f
	return [best]


func _use(u: Unit, id: String, at: Array, ev: Array, plan := 0) -> void:
	_uses += 1
	var m := GameData.move(id)
	var attack: bool = m.category != "status"
	if not u.foe and attack and at.size() == 1 and at[0].foe:
		var blocker := _foe_cover(at[0])
		if blocker != at[0]:
			_tell(ev, {"t": "cover", "who": blocker.id, "other": at[0].id})
			at = [blocker]
	if not _quiet:
		_tell(ev, {"t": "move", "who": u.id, "move": id, "plan": plan,
			"target": at[0].id if at.size() == 1 else ("all" if at.size() > 1 else u.id)})
	for target: Unit in at:
		if not target.up():
			continue
		if not attack:
			_afflict(u, target, m.get("gives", ""), ev)
			continue
		var h := hit(u, id, target)
		for t: Array in h.traits:
			_spend(units[t[0]], t[1], ev)
		target.hp = maxi(target.hp - h.amount, 0)
		target.known = target.known or (target.foe and h.mult != 1.0)
		target.struck = true
		if not _quiet:
			_tell(ev, {"t": "hit", "who": u.id, "move": id, "target": target.id, "amount": h.amount,
				"mult": h.mult, "combo": h.combo, "plan": plan})
		target.marked = false
		if m.get("unbraces", false):
			target.braced = false
		if target.status == m.get("spends", "none"):
			target.status = ""
		if not target.up():
			_drop(target, ev)
			continue
		if target.status == "Asleep":
			_wake(target, ev)
		elif h.combo == "flare":
			target.status = ""
		_wear(target, h.guard, ev)
		if h.combo == "":
			_afflict(u, target, m.get("gives", ""), ev)
	if m.get("covers", false):
		cover = u.id
	if m.get("self", "") == "Braced":
		u.braced = true
		if u.foe and m.get("guard_back", 0) > 0 and u.open == 0:
			u.guard = mini(u.guard + int(m.guard_back), u.full_guard)
		if not _quiet:
			_tell(ev, {"t": "status", "who": u.id, "status": "Braced"})
	if m.get("team", "") == "Braced":
		for f: Unit in friends():
			f.braced = true
			if not _quiet:
				_tell(ev, {"t": "status", "who": f.id, "status": "Braced"})
	if attack:
		u.steady = false


## A braced partner with "covers_partner" intercepts single-target hits meant
## for its companion until its guard breaks, it is unbraced, or it sleeps.
func _foe_cover(target: Unit) -> Unit:
	if not target.foe or target.braced:
		return target
	for other: Unit in foes():
		if other != target and "covers_partner" in other.habits and other.braced and other.open == 0 and other.status != "Asleep":
			return other
	return target


## {amount, mult, guard, combo} of one hit as things stand. mult is
## above 1 on a weakness and below 1 if it resists, guard what it would wear
## down.
func hit(u: Unit, id: String, target: Unit) -> Dictionary:
	var m := GameData.move(id)
	var type: String = m.type
	var mult := TypeChart.WEAKNESS if type in target.weak else (TypeChart.RESISTED if type in target.resists else 1.0)
	var physical: bool = m.category == "physical"
	var atk: int = u.atk if physical else u.foc
	var def: int = target.def if physical else target.res
	var f := floorf(floorf(2.0 * u.c.level / 5.0 + 2.0) * float(m.power) * atk / def / 50.0) + 2.0
	f *= mult * u.might
	if type in u.types:
		f *= AFFINITY
	var combo := ""
	if target.status == "Burned" and type == "Wind":
		combo = "flare"
	elif target.status == "Asleep" and type == "Nature":
		combo = "pounce"
	if combo != "" or target.status == m.get("spends", "none"):
		f *= COMBO
	if target.foe and target.open > 0:
		f *= OPEN
	if target.exposed > 0:
		f *= EXPOSED
	if target.braced and not m.get("unbraces", false):
		f *= BRACED
	elif cover == target.id and _redirected:
		f *= COVERED
	if target.status != "Soaked" and (u.status == "Soaked" or u.spd < target.spd):
		f *= NIMBLE
	if u.steady:
		f *= STEADY
	if u.status == "Shaken":
		f *= SHAKEN
	if u.status == "Soaked" and type == "Fire":
		f *= 0.5
	if u.foe and helping:
		f *= float(helper.get("bonus", 1.0))
	var fired := []
	if _has(u, "low_light") and u.hp * 2 <= u.top:
		f *= LOW_LIGHT
	if _has(target, "faithful") and cover == target.id and _redirected:
		f *= FAITHFUL
	if _has(target, "soft_wings") and physical and target.hp * 2 > target.top:
		f *= SOFT_WINGS
	# Something winding up has its mind on what it's about to do.
	if _has(u, "lookout") and target.charge != "":
		f *= LOOKOUT
	# Already on the move, so harder to pin down.
	if _has(target, "skittish") and acted.has(target.id):
		f *= SKITTISH
	if _has(u, "first_bite") and round_no <= 1:
		f *= FIRST_BITE
	if _has(target, "hard_shell") and not target.spent.has("hard_shell"):
		f *= HARD_SHELL
		fired.append([target.id, "hard_shell"])
	var wear := 0
	if target.foe:
		wear = 1 + int(m.get("guard", 0)) if mult > 1.0 else 0
		wear += int(target.marked) + int(combo != "")
	return {"amount": maxi(roundi(f), 1), "mult": mult, "guard": wear, "combo": combo, "traits": fired}


# Traits ----------------------------------------------------------------------

## True while `u` is on the field with that trait. Friends at Ada's don't bring theirs.
func _has(u: Unit, id: String) -> bool:
	return u.trait_id == id and (u.foe or u.id in field) and u.up()


## Marks a trait as used and says so.
func _spend(u: Unit, key: String, ev: Array) -> void:
	u.spent[key] = true
	_tell(ev, {"t": "trait", "who": u.id, "trait": key})


var _threats := {}          # what the plans do as things stand, for the screen
var _enemies_turn := false
var _redirected := false
var _uses := 0              # moves made so far, so a trait knows which one it went off on    # the hit being worked out was meant for the other one


func _wear(u: Unit, n: int, ev: Array) -> void:
	if n <= 0 or u.open > 0 or not u.up():
		return
	u.guard = maxi(u.guard - n, 0)
	if u.guard > 0:
		if not _quiet:
			_tell(ev, {"t": "guard", "who": u.id})
		return
	u.open = 2
	u.braced = false
	var stopped := _stop(u, "open")
	if not _quiet:
		_tell(ev, {"t": "broken", "who": u.id, "stopped": stopped})
	if u.foe:
		for f: Unit in friends():
			if _has(f, "salvager") and not f.spent.has("salvager") and effort < MAX_EFFORT:
				effort = mini(effort + 1, MAX_EFFORT)
				_spend(f, "salvager", ev)
				break


## It loses its next move, unless it lost one last round.
func _stop(u: Unit, why: String) -> bool:
	if u.alert:
		return false
	for p in u.plans:
		if p.stopped == "":
			p.stopped = why
			u.was_stopped = true
			return true
	return false


func _wake(u: Unit, ev: Array) -> void:
	u.status = ""
	for p in u.plans:
		if p.stopped == "asleep":
			p.stopped = ""
	u.was_stopped = u.plans.any(func(p): return p.stopped != "")
	_tell(ev, {"t": "wake", "who": u.id})


func _afflict(from: Unit, u: Unit, what: String, ev: Array) -> void:
	if what == "" or not u.up():
		return
	if _has(u, "sea_legs") and not u.spent.has("sea_legs"):
		_spend(u, "sea_legs", ev)
		return
	if what == "Exposed":
		u.exposed = EXPOSED_LASTS + int(from.foe)
	else:
		if u.status == "Asleep" and what != "Asleep":
			_wake(u, ev)
		u.status = what
		u.left = LASTS[what]
		u.fresh = from.foe
		# Everyone the same move weakens, not only the first.
		if what == "Shaken" and _has(from, "dust") and from.spent.get("dust", _uses) == _uses:
			u.left += 1
			if not from.spent.has("dust"):
				_spend(from, "dust", ev)
				from.spent.dust = _uses
	if _quiet:
		if what == "Asleep" and u.foe:
			_stop(u, "asleep")
		return
	var e := {"t": "status", "who": u.id, "status": what}
	if what == "Asleep" and u.foe:
		e.stopped = _stop(u, "asleep")
	_tell(ev, e)


func _drop(u: Unit, ev: Array) -> void:
	u.status = ""
	u.steady = false
	u.braced = false
	u.exposed = 0
	u.charge = ""
	u.plans = []
	if cover == u.id:
		cover = ""
	if not _quiet:
		_tell(ev, {"t": "faint", "who": u.id})


# The enemies' half -----------------------------------------------------------

func end_round() -> Array:
	var ev := []
	if result != "" or not empty_places.is_empty():
		return ev
	_enemies_turn = true
	ev = _enemies_act()
	if result == "":
		_tick(ev)
		_check(ev)
	if result == "":
		_new_round(ev)
	return ev


func _enemies_act() -> Array:
	var ev := []
	if friends().is_empty():
		return ev
	if helping and not foes().is_empty():
		_tell(ev, {"t": "help"})
	for u: Unit in foes():
		u.braced = false
		for i in u.plans.size():
			var p: Dictionary = u.plans[i]
			p.done = true
			if p.stopped != "":
				u.charge = "" if i == 0 else u.charge
				_tell(ev, {"t": "lost", "who": u.id, "why": p.stopped, "plan": i})
				if p.stopped == "asleep":
					u.status = ""
				continue
			if u.status == "Asleep":
				u.status = ""
				_tell(ev, {"t": "wake", "who": u.id})
			_carry_out(u, p, i, ev)
			_check(ev)
			# With nobody left standing on the field, whoever is in reserve gets
			# to come in before anything else lands.
			if result != "" or friends().is_empty():
				return ev
	return ev


func _carry_out(u: Unit, p: Dictionary, i: int, ev: Array) -> void:
	var m := GameData.move(p.move)
	if u.charge == p.move:
		u.charge = ""
	if m.get("then", "") != "":
		u.charge = m.then
		_use(u, p.move, [], ev, i)
		return
	if m.get("self", "") != "" and m.category == "status":
		_use(u, p.move, [], ev, i)
		return
	if m.get("all", false):
		_use(u, p.move, friends(), ev, i)
		return
	var meant := _standing(int(p.place))
	var at := meant
	if cover != "" and cover != meant and units[cover].up():
		at = cover
		_redirected = true
		_tell(ev, {"t": "cover", "who": at, "other": meant})
	_use(u, p.move, [units[at]], ev, i)
	_redirected = false


## Whoever is in that place, or the other one if it's down.
func _standing(place: int) -> String:
	var id: String = field[mini(place, field.size() - 1)]
	return id if units[id].up() else partner(id)


## Who a plan will land on once somebody steps in. "" for the rest.
func lands_on(p: Dictionary) -> String:
	if int(p.place) < 0 or friends().is_empty():
		return ""
	return cover if cover != "" else _standing(int(p.place))


func _tick(ev: Array) -> void:
	for u: Unit in foes() + friends():
		if u.status == "Burned" and not u.fresh:
			var n := maxi(1, roundi(u.top * BURN_SHARE))
			u.hp = maxi(u.hp - n, 0)
			if not _quiet:
				_tell(ev, {"t": "burn", "who": u.id, "amount": n})
			if not u.up():
				_drop(u, ev)
				continue
		if u.status != "":
			u.left -= int(not u.fresh)
			if u.left <= 0:
				u.status = ""
		u.fresh = false
		u.exposed = maxi(u.exposed - 1, 0)
		if u.open > 0:
			u.open -= 1
			if u.open == 0:
				u.guard = u.full_guard
				if not _quiet:
					_tell(ev, {"t": "recover", "who": u.id})


func _new_round(ev: Array) -> void:
	_enemies_turn = false
	round_no += 1
	acted.clear()
	again.clear()
	cover = ""
	if round_no > 1:
		effort = mini(effort + 1, MAX_EFFORT)
	var every := int(helper.get("every", 0))
	helping = every > 0 and not confronted and round_no % every == 0
	empty_places = range(field.size()).filter(func(i): return not units[field[i]].up()).slice(0, reserves().size())
	for u: Unit in friends():
		u.braced = false
	for u: Unit in foes():
		u.alert = u.was_stopped
		u.was_stopped = false
		u.plans = BattlePlans.choose(u, self)
		u.struck = false
	_tell(ev, {"t": "round", "n": round_no})


func _check(ev: Array) -> void:
	if result == "befriended":
		if not _quiet:
			_tell(ev, {"t": "end", "result": result})
	if result != "":
		return
	var any_foe := false
	var any_friend := false
	for u: Unit in units.values():
		if u.hp > 0:
			if u.foe:
				any_foe = true
			else:
				any_friend = true
			if any_foe and any_friend:
				return
	if not any_foe:
		result = "won"
	elif not any_friend:
		result = "lost"
	if result != "" and not _quiet:
		_tell(ev, {"t": "end", "result": result})


func _tell(ev: Array, e: Dictionary) -> void:
	if _quiet:
		return
	if events_on:
		e.now = now()
	ev.append(e)


## Everything the screen shows. The numbers on the plans hold still while the
## enemies carry them out.
func now() -> Dictionary:
	if not _enemies_turn:
		_threats = forecast()
	var out := {"effort": effort, "patches": patches, "round": round_no, "helping": helping,
		"field": field.duplicate(), "cover": cover, "units": {}}
	for u: Unit in units.values():
		out.units[u.id] = {"hp": u.hp, "top": u.top, "guard": u.guard, "full": u.full_guard, "open": u.open,
			"status": u.status, "steady": u.steady, "known": u.known, "braced": u.braced,
			"exposed": u.exposed > 0, "alert": u.alert, "threats": _threats.get(u.id, []),
			"plans": u.plans.map(func(p): return p.duplicate())}
	return out
