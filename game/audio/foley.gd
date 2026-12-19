class_name HarbourFoley
extends Node
## Short, dry one-shots. Levels and the spacing of Rook's two taps are baked in.

const VOICES := 6
const CLIPS := {
	"creak": [preload("res://audio/foley/creak.wav")],
	"page": [preload("res://audio/foley/page.wav")],
	"step_marsh": [preload("res://audio/foley/marsh_a.wav"), preload("res://audio/foley/marsh_b.wav")],
	"glass": [preload("res://audio/foley/glass.wav")],
	"bedding": [preload("res://audio/foley/bedding.wav")],
	"bus": [preload("res://audio/foley/bus.wav")],
	"bell": [preload("res://audio/foley/bell.wav")],
	"whistle": [preload("res://audio/foley/whistle.wav")],
	"timber": [preload("res://audio/foley/timber.wav")],
	"warning": [preload("res://audio/foley/warning.wav")],
	"step_stone": [
		preload("res://audio/foley/step_stone_1.wav"),
		preload("res://audio/foley/step_stone_2.wav"),
		preload("res://audio/foley/step_stone_3.wav"),
		preload("res://audio/foley/step_stone_4.wav"),
	],
	"step_wood": [
		preload("res://audio/foley/step_wood_1.wav"),
		preload("res://audio/foley/step_wood_2.wav"),
		preload("res://audio/foley/step_wood_3.wav"),
		preload("res://audio/foley/step_wood_4.wav"),
	],
	"paw": [
		preload("res://audio/foley/paw_1.wav"),
		preload("res://audio/foley/paw_2.wav"),
		preload("res://audio/foley/paw_3.wav"),
	],
	"clock_wind": [preload("res://audio/foley/clock_wind.wav")],
	# The dish is heard down the phone. Only two_taps triggers Rook’s kneeling gesture.
	"dish_knocks": [preload("res://audio/foley/two_taps.wav")],
	"two_taps": [preload("res://audio/foley/two_taps.wav")],
	"chain": [preload("res://audio/foley/chain.wav")],
	"paper": [preload("res://audio/foley/paper.wav")],
	"confirm": [preload("res://audio/foley/confirm.wav")],
}

var _players: Array[AudioStreamPlayer] = []
var _next := {}
var _generated := {}


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		player.volume_db = 8.0
		add_child(player)
		_players.append(player)


## Reuse the opening's handsets and pencil. Generate each cue only when needed.
func clips_for(cue: String) -> Array:
	if CLIPS.has(cue):
		return CLIPS[cue]
	if not _generated.has(cue):
		const Calls := preload("res://prologue/call_sounds.gd")
		match cue:
			"ada_whistle": _generated[cue] = [Calls.whistle()]
			"telephone": _generated[cue] = [Calls.ring()]
			"pen": _generated[cue] = [Calls.pen()]
			_: return []
	return _generated[cue]


func is_playing() -> bool:
	return _players.any(func(p: AudioStreamPlayer) -> bool: return p.playing)


func play_cue(cue: String) -> void:
	var clips := clips_for(cue)
	if clips.is_empty():
		return
	# Skip overflow so a burst of inputs cannot cut off a playing story cue.
	for player in _players:
		if not player.playing:
			var index: int = _next.get(cue, 0)
			player.stream = clips[index]
			_next[cue] = (index + 1) % clips.size()
			player.play()
			return
