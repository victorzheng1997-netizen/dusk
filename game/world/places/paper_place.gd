extends Place
## Chapter 2's own maps: County Records, the kennels, Marsh Road, the
## holding pen and its feed room, and Kit's kitchen. Their story lives in
## ChapterTwo, which every map asks first. This sets the sound and what
## Wick talks about, and handles the fights.

const INDOORS := ["practice", "records", "feed_room", "kit_home", "grace_home", "vale_home"]


func _init(harbour: Harbour) -> void:
	super(harbour)
	wick_chat = {"kennels": "wick_home", "marsh_road": "wick_reeds", "marsh_pen": "wick_reeds"}.get(room.map_id, "wick_away")


func tune(sound: HarbourSound) -> void:
	sound.terrain = room.map_id
	sound.indoors = room.map_id in INDOORS
	sound.marsh = room.map_id in ["marsh_road", "marsh_pen"]
	sound.has_clock = room.map_id == "records"


func before_battle(battle_id: String) -> void:
	room.chapter_two.before_battle(battle_id)


func after_battle(battle_id: String, result: String) -> void:
	room.chapter_two.after_battle(battle_id, result)
