class_name BattleScene
extends CanvasLayer
## Runs a fight: asks the player, asks the rules, plays the answer on the stage
## and the screen. Call prepare(), then start() once the stage is set. The
## caller owns stage entry and exit.

signal cue(sound: String)
## The fight is settled. `piece` is the music for it, or "" for quiet.
signal settled(piece: String)

## The first fight explains itself, one thing a round and only once it's true.
const LESSONS := {
	"plans": ["It's going for Wick. The number is how much that will hurt.",
		"Rook and Wick each get one go before it does. Try Study with Rook first."],
	"read": ["Study shows what it's weak to."],
	"guard": ["It's weak to Water and Nature. Lunge is a Nature move, and every hit like that takes blue diamonds off its guard.",
		"With none left, it loses its move and takes far more damage."],
	"effort": ["Plain moves build effort, the gold diamonds. There's enough now for Black Flame."],
}
const PAIR_HINT := "Two can fight at once now. With Cover, one of them takes the hits meant for the other."
const SWITCH_HINT := "The rest wait in reserve. Switch takes a turn. After a faint, the next one comes in for free."
const WILD_HINT := "Get it to half its health, or break its guard, and Rook can try to Befriend it."

const ROOK_POSE := {"read": "study", "steady": "encourage", "taps": "tap", "call": "cover", "patch": "patch", "whistle": "whistle", "confront": "confront", "befriend": "offer"}
const FRIEND_LINES := {
	"offer": "Rook holds out some food.",
	"wait": "Rook sits very still.",
	"wick": "Rook brings Wick forward.",
}
const FRIEND_REPLIES := {
	"": "%s settles, then follows.",
	"wrong": "%s takes no interest.",
	"wary": "%s looks over, but it's still too wary.",
	"owned": "Rook already travels with a %s.",
}

## Set before prepare() to repeat a fight.
var battle_seed := -1
## Plays by itself: "win" plays well, "lose" lets every turn go by.
var autoplay := ""
## Wick says at most this many lines a fight, besides answering Two Taps.
const WICK_MOST := 2
## What she has said this fight.
var wick_said: Array[String] = []
var _voiced_round := 0
## The line each moment used last, so the next time picks another.
static var _last_line := {}
## How long words stay up. 0 doesn't wait.
var text_time := 1.0:
	set(value):
		text_time = value
		if hud:
			hud.text_time = value

var hud: BattleHud
var rules: BattleRules
var stage: BattleStage
var _battle := {}
var _battle_id := ""
var _taught := {}
var _planned: Array = []
var _planned_round := 0
var _remarks: Array = []    # what's left to be said in passing
var _orders := 0
var _caught: Array = []     # thrown back already by the blow being told
var _reading := false       # a lesson is up and waits to be read


func _ready() -> void:
	layer = 30
	hud = BattleHud.new()
	add_child(hud)
	hud.text_time = text_time


## Rounds play out at the speed in Options, faster while Run is held.
## Choosing, and anything waiting to be read, runs at normal speed.
func pace() -> float:
	if not stage or _reading or hud.choosing() or hud.replacing():
		return 1.0
	return Game.options.battle_scale(Input.is_action_pressed("run"))


func _process(_delta: float) -> void:
	if stage:
		Engine.time_scale = pace()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func visible_now() -> bool:
	return hud.visible


## Works out who's fighting. False if nobody with Rook can.
func prepare(battle_id: String) -> bool:
	_battle_id = battle_id
	_battle = GameData.battle(battle_id)
	rules = BattleRules.create(_battle, Game.state.party, battle_seed if battle_seed >= 0 else (7 if autoplay != "" else randi()), Game.state.resting)
	rules.can_confront = not _way().is_empty()
	rules.owned = rules.wild and Game.state.knows(_battle.enemies[0].species)
	return rules.result == ""


## {id: species} for one side, as they line up.
func lineup(foes: bool) -> Dictionary:
	var out := {}
	for u in (rules.foes() if foes else rules.friends()):
		out[u.id] = u.c.species_id
	return out


func start(on: BattleStage) -> String:
	stage = on
	_taught = {}
	_planned_round = 0
	_orders = 0
	_remarks = _battle.get("remarks", []).duplicate()
	wick_said = []
	_voiced_round = 0
	if not rules.spar:
		_remarks.append({"when": "wick_down", "by": "rook", "say": "Stay down, love. I've got you."})
	for foe in rules.foes():
		Game.state.guide.encounter(foe.c.species_id, Game.state.map)
	hud.open(rules, _battle, stage)
	await _introduce()
	_remark("start")
	while rules.result == "":
		while not rules.empty_places.is_empty():
			await _show(rules.send_in((await _replacement()).send))
		if _voiced_round != rules.round_no:
			_voiced_round = rules.round_no
			_on_round()
		if _battle.get("tutorial", false):
			await _teach()
		while rules.result == "" and not hud.ready_to_act().is_empty():
			var c: Dictionary = await _choice()
			if c.has("leave"):
				rules.leave()
				await hud.say("Rook claps twice and the game stops." if rules.spar else "Rook backs away and leaves it be.", "rook")
			if c.has("leave") or c.has("end"):
				break
			await _show(rules.act(c.who, c.id, c.target))
		if rules.result == "":
			await _show(rules.end_round())
	rules.settle()
	if rules.result in ["won", "befriended"]:
		await _win()
	else:
		settled.emit("")
	hud.close()
	stage = null
	Engine.time_scale = 1.0
	return rules.result


func _win() -> void:
	var piece: String = "friend" if rules.result == "befriended" else _battle.get("win", "win")
	settled.emit(piece)
	stage.pose_rook("win")
	_wick("won")
	# The bell that started the fight has the last word.
	if rules.helper.has("sound") and not rules.confronted:
		cue.emit(rules.helper.sound)
	if rules.spar:
		await hud.say("That's the game.", "glad", "", 1.4)
		return
	var before := Game.state.party.map(func(c): return [c.level, c.progress()])
	var lines := Game.state.encounter_reward(_battle_id)
	if rules.wild and lines.is_empty():
		lines.append("Already earned experience here.")
	else:
		hud.grow(Game.state.party, before)
	if rules.units.values().any(func(u): return not u.foe and u.hp < u.top):
		lines.append("Everyone gets some of their strength back.")
	for line in lines:
		await hud.say(line, "glad" if piece != "" else "rook", "", 1.9)


## Someone says something in passing, once each, and the fight carries on.
func _remark(moment: String, species := "") -> void:
	for r: Dictionary in _remarks:
		if r.when != moment or r.get("of", species) != species:
			continue
		if (_wick_line(r.say) if r.get("by", "") == "wick" else hud.remark(r.get("by", "owner"), r.say)):
			_remarks.erase(r)
			if r.has("reply"):
				_remarks.append({"when": "reply", "by": "rook", "say": r.reply})
				get_tree().create_timer(2.6 + r.say.length() * 0.045).timeout.connect(func(): if stage: _remark("reply"))
		return


## A new round: Wick notices an enemy winding up, or sizes up the first one.
func _on_round() -> void:
	for u: BattleRules.Unit in rules.foes():
		for p: Dictionary in u.plans:
			if GameData.move(p.move).has("then"):
				_wick("windup")
				return
	if rules.round_no == 1:
		_wick("start")


## One of her lines for `moment`, a different one from last time. `name` fills
## in {name}.
func _wick(moment: String, name := "") -> void:
	var lines := GameData.wick_lines(moment)
	if lines.is_empty():
		return
	var i := (int(_last_line.get(moment, -1)) + 1) % lines.size()
	if _wick_line(str(lines[i]).replace("{name}", name)):
		_last_line[moment] = i


## Over her head, if she's fighting, the bubble is free and she has a line left.
func _wick_line(t: String) -> bool:
	if wick_said.size() >= WICK_MOST or not _wick_says(t):
		return false
	wick_said.append(t)
	return true


## Over her head whatever the count, as when she answers Two Taps.
func _wick_says(t: String) -> bool:
	return rules.wick() != "" and hud.remark(rules.wick(), t)


func _introduce() -> void:
	var names := rules.foes().map(func(u): return hud.name_of(u.id))
	var boss := _boss()
	stage.greet(rules.foes().map(func(u): return u.id), "p0")
	if rules.spar:
		await hud.say("%s want%s a game." % [" and ".join(names), "s" if names.size() == 1 else ""], "e0")
	elif boss != "":
		await hud.say("%s sends out %s." % [boss, " and ".join(names.map(func(n): return "a " + n))], "boss")
	else:
		await hud.say("%s block%s the way." % [" and ".join(names), "s" if names.size() == 1 else ""], "e0")
	await _hint("pair_lesson", rules.field.size() > 1, PAIR_HINT)
	await _hint("switch_hint_seen", not rules.reserves().is_empty(), SWITCH_HINT)
	if _battle.has("befriend"):
		await _hint("lesson_" + _battle_id, true, _battle.befriend.lesson)
	else:
		await _hint("wild_lesson", rules.wild, WILD_HINT)


## Waits for a press, within reason.
func _hint(flag: String, wanted: bool, line: String) -> void:
	if wanted and not Game.state.has_flag(flag):
		Game.state.set_flag(flag)
		_reading = true
		await hud.say(line, "", "", 12.0)
		_reading = false


func _teach() -> void:
	var known: bool = rules.units.e0.known
	var ready := {"plans": Game.options.next_move, "guard": known, "read": not known, "effort": rules.effort >= 3}
	for id in ["plans", "guard", "read", "effort"]:
		if ready[id] and not _taught.has(id):
			_taught[id] = true
			_reading = true
			for line in LESSONS[id]:
				await hud.say(line, "", "", 12.0)
			_reading = false
			return


# Asking ----------------------------------------------------------------------

func _choice() -> Dictionary:
	if autoplay == "":
		return await hud.choose()
	if autoplay == "lose":
		return {"end": true}
	if autoplay == "leave":
		return {"leave": true}
	if _planned_round != rules.round_no:
		_planned_round = rules.round_no
		_planned = BattlePilot.plan(rules)
	if _planned.is_empty():
		return {"end": true}
	var c: Array = _planned.pop_front()
	return {"who": c[0], "id": c[1], "target": c[2]}


func _replacement() -> Dictionary:
	return await hud.choose_replacement() if autoplay == "" else {"send": rules.reserves()[0].id}


## Waiting for the player to pick a command, or whoever comes in next.
func pending() -> bool:
	return hud.choosing()


func replacing() -> bool:
	return hud.replacing()


## Picks without the menus. No target means the first one.
func choose(who: String, id: String, target := "") -> bool:
	var at := rules.targets(who, id) if pending() and who in rules.left_to_act() else []
	if at.is_empty() or (target != "" and not target in at):
		return false
	hud.finish({"who": who, "id": id, "target": target if target != "" else at[0]})
	return true


func end_turn() -> bool:
	if pending():
		hud.finish({"end": true})
		return true
	return false


func leave() -> bool:
	if pending() and rules.can_leave():
		hud.finish({"leave": true})
		return true
	return false


func send_in(id: String) -> bool:
	if replacing() and rules.reserves().any(func(u): return u.id == id):
		hud.finish({"send": id})
		return true
	return false


# Showing ---------------------------------------------------------------------

func _show(events: Array) -> void:
	_caught = []
	for i in events.size():
		await _play(events[i], events.slice(i + 1))
		hud.refresh(events[i].now)
	await stage.settle()


func _play(e: Dictionary, rest: Array) -> void:
	var next: Dictionary = rest[0] if rest else {}
	var who: String = e.get("who", "")
	for id in [who, e.get("target", "")]:
		if e.now.units.has(id):
			stage.set_condition(id, e.now.units[id].hp, e.now.units[id].top, e.now.units[id].status)
	match e.t:
		"rook":
			await _rook(e)
		"arrive":
			await stage.arrive(who, e.species)
		"depart":
			await stage.depart(who)
		"move":
			Game.state.guide.witness(rules.who_is(who).c.species_id, e.move)
			hud.line("%s uses %s." % [hud.full_name(who), GameData.move(e.move).name], who)
			await stage.use(who, e.move, next.get("target", next.get("who", "")) if e.target == "all" else e.target, next.get("t", "") == "hit")
		"hit":
			hud.refresh(e.now)
			if e.combo != "":
				hud.pop_damage(e.target, e.amount, e.mult, BattleHud.COMBOS[e.combo], BattleHud.RUST)
			else:
				hud.pop_damage(e.target, e.amount, e.mult, "Weakness!" if e.mult > 1.0 else ("Resisted" if e.mult < 1.0 else ""))
			_remark_on_hit(e)
			if e.target in _caught:
				_caught.erase(e.target)
				return
			# One that reaches everybody throws them back together. The rest
			# of what it does to each is still told in turn.
			for other: Dictionary in _same_blow(e, rest):
				_caught.append(other.target)
				_throw_back(other, 0.07 * _caught.size())
			await stage.hurt(e.target, e.move, _share(e), e.mult)
		"guard":
			hud.refresh(e.now)
			await hud.hold(0.2)
		"trait":
			hud.refresh(e.now)
			hud.pop(who, GameData.trait_of(e.trait).get("name", ""), BattleHud.GOLD, 22.0)
			await hud.hold(0.3)
			stage.pose_reached.emit("trait_" + e.trait)
			await hud.hold(0.15)
		"broken":
			hud.refresh(e.now)
			_remark("broken", rules.units[who].c.species_id)
			_wick("broken")
			await stage.crack(who)
			await hud.say("%s is wide open.%s" % [hud.full_name(who), " It loses its move." if e.stopped else " It's ready this time, and keeps its move."], who)
		"status":
			if e.status == "Asleep":
				stage.come_down(who)
			await _word(e, BattleHud.shown(e.status), BattleHud.COLD)
		"wake":
			await _word(e, "Awake", BattleHud.COLD)
		"recover":
			hud.refresh(e.now)
			await hud.hold(0.2)
		"burn":
			hud.refresh(e.now)
			hud.line("%s smarts from its burn." % hud.full_name(who), who)
			hud.pop(who, str(e.amount), BattleHud.RUST)
			await stage.hurt(who, "burn")
		"faint":
			hud.refresh(e.now)
			var species: String = rules.units[who].c.species_id
			if not rules.units[who].foe:
				stage.pose_rook("worry")
				_remark("wick_down" if species == "wick" else "")
			elif not rules.foes().is_empty():
				_remark("down", species)
			await stage.faint(who)
			await hud.say(("%s has had enough." if rules.spar else "%s can't go on.") % hud.full_name(who), who, "", 0.9)
		"help":
			var words: Array = rules.helper.say
			if rules.helper.has("sound"):
				cue.emit(rules.helper.sound)
			_orders += 1
			await _speak(words[0], words[1 + (_orders - 1) % (words.size() - 1)], 1.3)
		"cover":
			hud.line("%s steps in front of %s." % [hud.name_of(who), hud.name_of(e.other)], who)
			await stage.cover(who, e.other)
		"lost":
			await hud.say("%s is %s." % [hud.full_name(who), "fast asleep" if e.why == "asleep" else "still reeling"], who, "", 0.8)
		"switch":
			hud.line("%s takes over." % hud.name_of(who) if e.fainted else "%s falls back. %s takes over." % [hud.name_of(e.from), hud.name_of(who)], who)
			await stage.send_in(e.from, who, rules.units[who].c.species_id)
			stage.set_condition(who, e.now.units[who].hp, e.now.units[who].top, e.now.units[who].status)


static func _share(e: Dictionary) -> float:
	return float(e.amount) / e.now.units[e.target].top


## The other hits of the same move, up to whatever anyone does next.
static func _same_blow(e: Dictionary, rest: Array) -> Array:
	var more := []
	for other: Dictionary in rest:
		if other.t in ["move", "burn", "recover", "lost", "rook", "switch"]:
			break
		if other.t == "hit" and other.who == e.who and other.move == e.move:
			more.append(other)
	return more


func _throw_back(e: Dictionary, after: float) -> void:
	await get_tree().create_timer(after, false, true).timeout
	if stage and stage.fighters.has(e.target):
		stage.hurt(e.target, e.move, _share(e), e.mult)


func _remark_on_hit(e: Dictionary) -> void:
	var on: Dictionary = e.now.units[e.target]
	if on.hp <= 0:
		return
	if rules.units[e.target].foe:
		var left := 0.0
		var full := 0.0
		for id: String in e.now.units:
			if rules.units[id].foe:
				left += e.now.units[id].hp
				full += e.now.units[id].top
		if left <= full * 0.25:
			_remark("losing")
	elif rules.units[e.target].c.species_id == "wick" and on.hp * 3 <= on.top:
		_remark("wick_hurt")
	elif on.hp * 3 <= on.top:
		_wick("friend_low", hud.name_of(e.target))


func _word(e: Dictionary, t: String, color: Color, time := 0.35) -> void:
	hud.refresh(e.now)
	hud.pop(e.who, t, color, 22.0)
	await hud.hold(time)


## Someone's line, or plain narration without a speaker.
func _speak(speaker: String, t: String, time := 2.4) -> void:
	await hud.say(t, {"rook": "rook", "": ""}.get(speaker, "boss"), GameData.speaker(speaker).get("name", ""), time)


func _rook(e: Dictionary) -> void:
	var on: String = e.target
	var name := hud.name_of(on)
	var tint := BattleEffects.WARM
	match e.id:
		"read":
			Game.state.guide.study(rules.units[on].c.species_id)
			tint = BattleEffects.VOICE
			hud.line("Rook watches how %s moves." % hud.full_name(on), "rook")
			if not hud.weaknesses(on).is_empty():
				_wick("weak")
		"steady":
			hud.line("Easy, %s. Wait for it." % name, "rook", "Rook")
		"call":
			tint = BattleEffects.SEA
			hud.line("%s, get in front." % name, "rook", "Rook")
		"patch":
			if e.revived:
				stage.rise(on)
			hud.line("Rook gets %s back up." % name if e.revived else "Rook patches %s up." % name, "rook")
		"taps":
			cue.emit("two_taps")
			hud.line("Rook taps their knee twice.", "rook")
			stage.pose_rook(ROOK_POSE.taps)
			stage.flare(on)
			_wick_says("I'm here.")
			hud.refresh(e.now)
			# Long enough for the kneel and both taps (HarbourActing.sound).
			await hud.hold(1.1)
			return
		"whistle":
			cue.emit("ada_whistle")
			hud.line("Rook whistles for %s." % name, "rook")
			stage.encourage(ROOK_POSE.whistle, "", tint)
			await hud.hold(0.75)
			return
		"confront":
			stage.encourage(ROOK_POSE.confront, "", tint)
			for words in _way().say:
				await _speak(words[0], words[1])
			return
		"befriend":
			stage.encourage(ROOK_POSE.befriend, "", tint)
			if e.reason == "absent":
				await hud.say("Rook looks round for Wick. She can't come over yet.", "rook")
				return
			await hud.say(FRIEND_LINES[on], "rook")
			var reply: String = FRIEND_REPLIES[e.reason]
			if e.reason == "":
				reply = _battle.get("befriend", {}).get("reply", reply)
			await hud.say(reply % hud.name_of("e0"), "e0")
			return
	stage.encourage(ROOK_POSE[e.id], on, tint, e.id == "patch")
	hud.refresh(e.now)
	if e.id == "patch":
		# A friend in reserve isn't standing anywhere, so it goes over Rook.
		hud.pop(on if stage.fighters.has(on) else "rook", "+%d" % e.amount, BattleHud.GOLD)
	await hud.hold(0.9)
	if e.id == "read" and _battle.has("hint"):
		await hud.say(_battle.hint, on, "", 1.8)


## What Rook has found out that fits this fight, or nothing.
func _way() -> Dictionary:
	for way: Dictionary in _battle.get("confront", {}).get("ways", []):
		if DlgRunner.holds(Game.state, way.needs):
			return way
	return {}


## The opponent, as Rook knows them: "Ferris", or "The night watchman".
func _boss() -> String:
	var id: String = _battle.get("opponent", "")
	if GameData.speaker(id).is_empty():
		return ""
	var said := GameData.speaker_phrase(id, Game.state)
	return said.left(1).to_upper() + said.substr(1)
