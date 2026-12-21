extends Node
## Two musical layers. A map can keep its place under a battle or a short
## story cue. A scene change frees both players along with the ambience.
const TITLE := preload("res://audio/music/dusk.ogg")
const ADA := preload("res://audio/music/ada.ogg")
const WICK := preload("res://audio/music/wick.ogg")
const FAREWELL := preload("res://audio/music/farewell.ogg")
const CITY := preload("res://audio/music/city.ogg")
const HARBOUR := preload("res://audio/music/harbour.ogg")
const INQUIRY := preload("res://audio/music/inquiry.ogg")
## The case from Chapter 5 on, when it stops being about paperwork.
const DEEP := preload("res://audio/music/deep.ogg")
const BATTLE := preload("res://audio/music/battle.ogg")
## Fights with their own music name it in battles.json ("music"). Gate is for
## the people in Rook's way, Tide for the two who end Chapter 7.
const FIGHTS := {"gate": preload("res://audio/music/gate.ogg"), "tide": preload("res://audio/music/tide.ogg")}
## Played once when a fight is settled.
const ENDINGS := {"win": preload("res://audio/music/win.ogg"), "win_big": preload("res://audio/music/win_big.ogg"),
	"friend": preload("res://audio/music/friend.ogg")}
# Recordings by other composers. See CREDITS.md.
const HOME := preload("res://audio/music/home_was_you.ogg")
const CANNERY := preload("res://audio/music/katabasis.ogg")
const OFFICE := preload("res://audio/music/moil.ogg")
const TAPROOM := preload("res://audio/music/bards_tale.ogg")

var bed := AudioStreamPlayer.new()
var fight := AudioStreamPlayer.new()
var ending := AudioStreamPlayer.new()
## What the fight plays. "" is the everyday battle tune.
var fight_music := ""
var in_battle := false:
	set(value):
		in_battle = value
		_settled = false
var _settled := false
var _fighting: AudioStreamOggVorbis
## Places that want the score out from under them for a while, such as the
## lower ward. Runtime only: whoever holds it sets it again on setup.
var _holds := {}
## The bed is coming back from a hold. Let it return more slowly than it left.
var _returning := false
var leaving := false
var _dialogue: DialogueBox
var _phrase: AudioStreamPlayer
var _current: AudioStreamOggVorbis
var _next: AudioStreamOggVorbis


## What a room plays, from the save alone, so Continue brings back the
## same piece as walking in.
static func theme(id: String, state: GameStateData) -> AudioStreamOggVorbis:
	var morning := state.has_flag("prologue_pending")
	match id:
		"cottage", "bedroom": return ADA if morning else _house(state)
		"city_flat", "fire_flat": return ADA
		"churchyard": return TITLE if morning else FAREWELL
		"chapel", "last_bus": return FAREWELL
		"city_walk", "fire_city": return CITY
		"inn": return TAPROOM
		"marsh", "marsh_road", "west_road", "practice", "records": return _case(state)
		"kennels": return ADA
		"marsh_pen", "feed_room": return WICK
		"barney_home", "kit_home", "vale_home": return HOME
		"cannery": return CANNERY
		"office": return OFFICE
		"laundry_row", "inn_room", "fire_room": return null # Let the room settle first.
		"grace_home": return null # Grace hears it in her own front room.
		"harbour": return _quay(state)
		_: return HARBOUR


## Ada's house without Ada. Only the clock and Wick's paws while she looks
## for her, then the homecoming until the case takes them out to the marsh.
## Anyone who comes back after that gets Ada's own tune.
static func _house(state: GameStateData) -> AudioStreamOggVorbis:
	if state.has_flag("marsh_arrived"):
		return ADA
	return HOME if state.has_flag("homecoming") else null


static func _case(state: GameStateData) -> AudioStreamOggVorbis:
	return DEEP if state.has_flag("chapter_four_done") else INQUIRY


## The last chapter on the quay. The case until the council votes, then the
## funeral's tune for Grace and Nell's bench. The walk home is the homecoming
## again, this time with someone to come home to.
static func _quay(state: GameStateData) -> AudioStreamOggVorbis:
	if state.has_flag("home_walk") and not state.has_flag("home_done"):
		return HOME
	if state.has_flag("home_kit") and not state.has_flag("home_memorial"):
		return FAREWELL
	if state.has_flag("light_started") and not state.has_flag("light_vote"):
		return _case(state)
	return HARBOUR


func bind(room: Harbour, phrase: AudioStreamPlayer) -> void:
	_dialogue = room.dialogue
	_phrase = phrase
	for player in [bed, fight, ending]:
		player.bus = &"Music"
		add_child(player)
	_dialogue.closed.connect(_after)
	_next = theme(room.map_id, Game.state)
	if _next:
		_start(bed, _next)


## Take the score out from under a scene, or let it back. Holds from
## different reasons stack, so one release never ends another's silence.
func hold(reason: StringName, on: bool) -> void:
	if on:
		_holds[reason] = true
	else:
		_holds.erase(reason)


## A held room, or a line the script has asked to hear without music. The
## script's flag only counts while dialogue is open, so a skip, an
## interrupted scene or Continue can never leave the next room silent.
func hushed() -> bool:
	return not _holds.is_empty() or (_dialogue != null and _dialogue.is_open() and Game.state.has_flag("score_hush"))


## The fight is over, though Rook is still in the arena. "" is a quiet end.
func settle(piece: String) -> void:
	_settled = true
	if ENDINGS.has(piece):
		ending.stream = ENDINGS[piece]
		ending.volume_linear = 0.72
		ending.play()


func _after(label: String) -> void:
	match label:
		"d1_bottles": _next = WICK
		"d1_asleep": _next = null # Ada's kitchen returns after the time jump.
		"d4_lean": _next = ADA
		"d6_call": _next = null # Four nights later, only the telephone.
		"d6_saturday": _next = FAREWELL
		"ada_homecoming": _next = HOME
		"light_check": _next = _quay(Game.state)
		# Only the water after the last walk, until Rook leaves or walks it again.
		"light_finish": _next = null
		"light_after": _next = HOME if Game.state.has_flag("home_walk") and not Game.state.has_flag("home_done") else null
	if label.begins_with("knew_") or label == "cost_joss":
		Game.state.set_flag("score_hush", false)
	# After Grace marks the gate, the works stay quiet until Rook leaves.
	if label == "knew_walk" and Game.state.has_flag("chapter_six_done"):
		_next = null


func _start(player: AudioStreamPlayer, piece: AudioStreamOggVorbis) -> void:
	if player == bed:
		_current = piece
	var loop := piece.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	player.stream = loop
	player.volume_linear = 0.0
	player.play()


func _process(delta: float) -> void:
	# The last card keeps its silence after the phrase under it runs out.
	# Home keeps its tune under the last card of all.
	var card: bool = _dialogue.ending.visible and not (_current == HOME and Game.state.has_flag("home_walk"))
	var cut := _phrase.playing or leaving
	var solo := cut or card
	if ending.playing:
		# The story picks up again. Let it out from under the first lines.
		if solo or (not in_battle and _dialogue.is_open()):
			ending.volume_linear = move_toward(ending.volume_linear, 0.0, 0.24 * delta)
		if ending.volume_linear < 0.0001:
			ending.stop()
		solo = true
		cut = true
	var piece: AudioStreamOggVorbis = FIGHTS.get(fight_music, BATTLE)
	# A new fight never carries on with the last one's fading tune.
	if in_battle and not _settled and (not fight.playing or _fighting != piece):
		_fighting = piece
		_start(fight, piece)
	var combat := in_battle and not solo and not _settled
	var hush := hushed()
	var gain := 0.0 if solo or in_battle or hush or not _next else (0.29 if _dialogue.is_open() else 0.45)
	if _current != _next:
		gain = 0.0
	# Chapter cards ease the tune out. Fights, phrases and doors need the room at once.
	var rate := 3.0 if cut or in_battle else 0.52
	if _current == HOME and not _next and not cut and not in_battle:
		rate = 0.09
	if hush and not solo and not in_battle:
		# Ease out so the silence reads as a choice, not a cut.
		rate = 0.3
		_returning = true
	elif _returning:
		if bed.volume_linear >= gain:
			_returning = false
		else:
			rate = 0.2
	bed.volume_linear = move_toward(bed.volume_linear, gain, rate * delta)
	if bed.volume_linear < 0.0001 and not in_battle and not solo:
		if not _next:
			if bed.playing:
				bed.stop()
			_current = null
		elif not bed.playing or _current != _next:
			_start(bed, _next)
	if fight.playing:
		fight.volume_linear = move_toward(fight.volume_linear, 0.58 if combat else 0.0, 2.4 * delta)
		if not combat and fight.volume_linear < 0.0001:
			fight.stop()
