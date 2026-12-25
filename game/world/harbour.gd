class_name Harbour
extends Node3D
## What every Greyhallow map shares: talking, examining, step triggers, the
## dialogue box, case file and pause menu, and autosaves. What makes one
## location different lives in world/places, fights in Encounters, launch
## flags in DevStart and movement in Walker.

signal dialogue_requested(label: String)

const ChapterThree := preload("res://world/chapter_three.gd")
const DialogueBoxScene := preload("res://dialogue/dialogue_box.tscn")
const BattleSceneRes := preload("res://battle/battle_scene.tscn")
const CaseFileScene := preload("res://case/case_file_ui.tscn")
const PauseScene := preload("res://ui/pause_menu.tscn")
## The script for each map id. Upstairs and downstairs share one.
const PLACES := {
	"fire_city": preload("res://world/places/fire_city.gd"),
	"fire_room": preload("res://world/places/fire_city.gd"),
	"fire_flat": preload("res://world/places/fire_city.gd"),
	"barney_home": preload("res://world/places/barney_home.gd"),
	"grace_home": preload("res://world/places/paper_place.gd"),
	"vale_home": preload("res://world/places/paper_place.gd"),
	"harbour": preload("res://world/places/quay.gd"),
	"churchyard": preload("res://world/places/churchyard.gd"),
	"chapel": preload("res://world/places/chapel.gd"),
	"cottage": preload("res://world/places/cottage.gd"),
	"bedroom": preload("res://world/places/cottage.gd"),
	"inn": preload("res://world/places/inn.gd"),
	"inn_room": preload("res://world/places/inn.gd"),
	"marsh": preload("res://world/places/marsh.gd"),
	"cannery": preload("res://world/places/cannery.gd"),
	"office": preload("res://world/places/cannery.gd"),
	"city_walk": preload("res://world/places/city_years.gd"),
	"city_flat": preload("res://world/places/city_years.gd"),
	"last_bus": preload("res://world/places/city_years.gd"),
	"laundry_row": preload("res://world/places/laundry_row.gd"),
	"practice": preload("res://world/places/paper_place.gd"),
	"west_road": preload("res://world/places/paper_place.gd"),
	"records": preload("res://world/places/paper_place.gd"),
	"kennels": preload("res://world/places/paper_place.gd"),
	"marsh_road": preload("res://world/places/paper_place.gd"),
	"marsh_pen": preload("res://world/places/paper_place.gd"),
	"feed_room": preload("res://world/places/paper_place.gd"),
	"kit_home": preload("res://world/places/paper_place.gd"),
}
## Notices stay up longer than a clue's toast: they matter more.
const NOTICE_TIME := 6.0
## Steady walking before the game mentions running, in seconds.
const RUN_HINT_AFTER := 2.0
const RUN_HINT := "Hold {run} to run"
## How far Rook can reach (feet to feet, or feet to a trigger box), metres.
const REACH := 1.3
const RecapNote := preload("res://ui/recap_note.gd")
## Half-angle off Rook's facing that still counts as "in front".
const FACE_CONE_DEG := 55.0
## Feet inside the boundary walls and no higher than the top terrace. The
## ground runs on past the walls, so a save out there must not count.
const WALKABLE := AABB(Vector3(-24, -0.5, -20), Vector3(48, 4.9, 34))

## Off for anything that only needs the world (tests, the benchmark): no
## dialogue box, no intro, no autosave.
@export var run_dialogue := true
## Dev start-up flags; empty means read them from the command line.
var dev_args := PackedStringArray()

var place: Place
## Chapter 2 on this map. Asked before the Place.
const Eight := preload("res://world/chapter_eight.gd")
const CostStage := preload("res://world/cost_stage.gd")
const KnewStage := preload("res://world/knew_stage.gd")

var chapter_two: ChapterTwo
var encounters: Encounters
## Kit's otter, on the quay.
var pip: Sprite3D
## The funeral party is here. Decided on arrival, so nobody leaves the pews
## until Rook leaves the room.
var congregation := false
var cues: ExamineCues
var acting: HarbourActing
var dialogue: DialogueBox
var battle: BattleScene
var case_ui: CaseFileUI
var pause_menu: PauseMenu
var _walked := 0.0
## The way the camera faced when the walkers' shadows were last drawn, and when
## to stop drawing them again: the camera eases between physics ticks.
const TURN_SETTLES := 200
var _heading := Vector3.INF
var _turned_until := 0

@onready var rook: Walker = $Rook
@onready var wick: Walker = $Wick
@onready var rig: CameraRig = $CameraRig
@onready var stage := get_node_or_null("BattleStage") as BattleStage
@onready var map_id: String = get_meta("map_id", "harbour")


func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(_turn_shadows)
	preload("res://world/greyhallow_art.gd").dress(self)
	Game.options.apply_graphics(self)
	LongOpening.tell()
	place = PLACES[map_id].new(self)
	chapter_two = ChapterTwo.new(self)
	encounters = Encounters.new(self)
	if not get_tree().root.has_node("MapPassage"):
		# Launch flags first, so the map is set out for that point in the story.
		DevStart.set_flags(self)
	congregation = Game.state.has_flag("funeral_pending") and not Game.state.has_flag("service_done")
	place.open()
	chapter_two.open()
	for t in triggers():
		t.body_entered.connect(step_on.bind(t))
	if run_dialogue:
		refresh()  # the lad's gate is only solid while he's there
		_restore_rook()
		Game.saving.connect(_record_rook)
	var crossing := get_tree().root.has_node("MapPassage")
	var dev := DevStart.new()
	if not crossing:
		dev.apply(self)
	add_child(dev)
	refresh()
	place.furnish()
	chapter_two.furnish()
	if run_dialogue:
		ChapterThree.setup(self)
		KnewStage.setup(self)
		CostStage.setup(self)
		Eight.setup(self)
	preload("res://world/light_air.gd").dress(self)
	preload("res://world/particle_warmup.gd").hurry(self)
	if not run_dialogue:
		return
	_add_screens()
	Game.notice_posted.connect(_show_notice)
	_show_notice()
	place.begin()
	if Game.state.has_flag("prologue_pending") and map_id in ["cottage", "churchyard"]:
		var memory := preload("res://world/prologue.gd").new()
		memory.name = "Prologue"
		add_child(memory)
	if not Game.state.has_flag("prologue_pending") and map_id in Game.MAPS:
		Game.state.visited[map_id] = true
	Game.autosave()
	if crossing:
		return # MapPassage calls arrive once the curtain has lifted.
	if not dev.play(self) and (not dev.active or map_id == "churchyard" or has_node("Prologue")):
		place.start()
	_recap()
	dev.record(self)


## Upright sprites turn with the camera, and so do their shadows. Lamps only
## notice what moves, so tell them while a staged camera swings round.
func _turn_shadows() -> void:
	if not is_inside_tree():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var heading := camera.global_basis.x
	if not heading.is_equal_approx(_heading):
		_heading = heading
		_turned_until = Time.get_ticks_msec() + TURN_SETTLES
	elif Time.get_ticks_msec() > _turned_until:
		return
	for walker in find_children("*", "CharacterBody3D", true, false):
		if walker is Walker:
			walker.recast()


## Just loaded: remind the player where things stand, unless a scene is already
## doing it.
func _recap() -> void:
	var due: bool = Game.recap_due
	Game.recap_due = false
	var said := RecapNote.words(Game.state)
	if due and not Game.busy and not said.is_empty():
		add_child(RecapNote.new(said, pause_menu.map_available()))


## Something the player should hear about once: a damaged save, a full disk.
func _show_notice() -> void:
	var text := Game.take_notice()
	if text != "":
		dialogue.show_toast(text, NOTICE_TIME)


## The dialogue box, menus, sound and acting, wired to each other.
func _add_screens() -> void:
	dialogue = DialogueBoxScene.instantiate()
	add_child(dialogue)
	cues = ExamineCues.new(self)
	add_child(cues)
	dialogue_requested.connect(play_scene)
	dialogue.request_pose.connect(dialogue_pose)
	dialogue.request_icon.connect(dialogue_icon)
	if stage:
		battle = BattleSceneRes.instantiate()
		add_child(battle)
		dialogue.request_battle.connect(encounters.fight)
		battle.cue.connect(func(id): acting.sound(id))
	dialogue.request_befriend.connect(_on_befriend)
	case_ui = CaseFileScene.instantiate()
	add_child(case_ui)
	case_ui.opened.connect(dialogue.dismiss_toast)
	case_ui.deduction_dialogue.connect(_on_deduction_dialogue)
	dialogue.request_evidence.connect(case_ui.present)
	case_ui.presented.connect(dialogue.present)
	case_ui.put_away.connect(dialogue.put_away)
	pause_menu = PauseScene.instantiate()
	add_child(pause_menu)
	pause_menu.open_case_file.connect(func(): case_ui.open.call_deferred())
	pause_menu.party_changed.connect(Game.autosave)
	pause_menu.party_changed.connect(refresh)
	pause_menu.quitting.connect(_quit)
	pause_menu.open_log.connect(func(): dialogue.open_log.call_deferred())
	var sound := HarbourSound.new()
	sound.name = "HarbourSound"
	place.tune(sound)
	add_child(sound)
	sound.bind(rook, wick, dialogue, case_ui)
	acting = HarbourActing.new()
	acting.name = "Acting"
	add_child(acting)
	dialogue.request_sound.connect(acting.sound)
	dialogue.beat_finished.connect(acting.land_beat)


func _quit() -> void:
	var tree := get_tree()
	var dark := ColorRect.new()
	dark.color = Color(Color.BLACK, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	var over := CanvasLayer.new()
	over.layer = 100
	add_child(over)
	over.add_child(dark)
	var t := create_tween()
	t.tween_property(dark, "color:a", 1.0, 0.2)
	await t.finished
	tree.quit()


func arrive() -> void:
	if map_id == "harbour" and Eight.walking():
		if Game.state.has_flag("home_path"):
			Eight.remind_walk(self)
		else:
			play_scene("light_walk")
		return
	if has_node("Prologue"):
		$Prologue.arrive()
	elif not ChapterThree.arrive(self) and not chapter_two.arrive():
		place.arrive()


func npcs() -> Array:
	return $Npcs.get_children().filter(func(n): return n is Npc)


func triggers() -> Array:
	return $Triggers.get_children().filter(func(n): return n is Trigger)


func find_npc(label: String) -> Npc:
	for n in npcs():
		if n.dlg_label == label:
			return n
	return null


func actor_named(id: String) -> Walker:
	match id:
		"rook":
			return rook
		"wick":
			return wick
	for n in npcs():
		if n.dlg_label == id or n.name.to_lower() == id:
			return n
	return null


## Re-applies flag-driven presence. Call after any dialogue.
func refresh() -> void:
	place.refresh()
	chapter_two.refresh()
	for n in npcs():
		var here := chapter_two.presence(n)
		n.set_present(place.is_here(n) if here < 0 else here == 1)


## For Game.saving: where Rook stands goes in the save.
func _record_rook() -> void:
	Game.state.map = map_id
	Game.state.position = Vector3.INF if has_node("Feed") else rook.global_position
	Game.state.facing = rook.facing_vec


## Continue: Rook where the save left them, Wick beside them, camera already
## there. Stays at the spawn for a new game, a version 1 save, or a place
## that has since become a wall or a drop.
func _restore_rook() -> void:
	var state := Game.state
	if state.map != map_id or not state.has_position():
		return
	var at := _nearest_footing(state.position)
	if not at.is_finite():
		push_warning("saved position %s is no good, using the spawn" % state.position)
		return
	rook.face_direction(state.facing)
	# Her own place beside Rook, else in front or behind (the pier is narrow).
	# Rook's own spot always has room for her.
	var offset := Vector3.ZERO
	for side in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		var spot := _footing(wick, at + side * wick.idle_gap)
		if spot.is_finite() and absf(spot.y - at.y) < 0.7:
			offset = spot - at
			break
	wick.face_direction(state.facing)
	put_rook(at, offset)


## Place both walkers and cut straight to the walking camera.
func put_rook(at: Vector3, wick_offset := Vector3.LEFT) -> void:
	rook.velocity = Vector3.ZERO
	rook.global_position = at
	rook.reset_physics_interpolation()
	wick.velocity = Vector3.ZERO
	wick.global_position = at + wick_offset
	(wick as Follower)._trail.clear()
	wick.reset_physics_interpolation()
	rig.global_position = rig._goal()
	rig.reset_physics_interpolation()


## Where Rook can stand at `p`, or as close to it as a step away. A scene
## can leave Rook a hair inside a wall (the cottage's front door and phone),
## which play allows but a fresh drop doesn't.
func _nearest_footing(p: Vector3) -> Vector3:
	var at := _footing(rook, p)
	for reach in [0.1, 0.2, 0.3]:
		if at.is_finite():
			break
		for side in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			at = _footing(rook, p + side * reach)
			if at.is_finite():
				break
	return at


func _footing(who: Walker, p: Vector3) -> Vector3:
	var bounds: AABB = get_meta("walkable", WALKABLE)
	var at := who.footing(p) if bounds.has_point(p) else Vector3.INF
	return at if bounds.has_point(at) else Vector3.INF


## Confirm pressed: whatever Rook faces and is nearest to, within REACH and
## FACE_CONE_DEG. Wick, people and examine spots all compete on distance.
func interact() -> bool:
	if Game.busy:
		return false
	var target := _interaction_target()
	if target.is_empty():
		return false
	if MapPassage.available(target.label):
		MapPassage.cross(self, target.label)
		return true
	if target.actor:
		target.actor.face_toward(rook.global_position)
	dialogue_requested.emit(target.label)
	return true


## Use the same nearby target for the prompt and for confirming it.
func _interaction_target() -> Dictionary:
	if map_id == "harbour" and Eight.walking():
		return {}
	var best_label := ""
	var best_d := INF
	var best_actor: Walker = null
	var best_spot: Trigger = null
	var cands: Array = [[wick, "wick_idle"]] if wick.visible and not ChapterTwo.Visitor.comes_first(self) else []
	for n in npcs():
		if n.visible and n.dlg_label != "":
			cands.append([n, n.dlg_label])
	for c in cands:
		var a: Walker = c[0]
		var d := _flat(a.global_position - rook.global_position)
		if d.length() <= REACH and _in_front(d) and d.length() < best_d:
			best_d = d.length()
			best_label = c[1]
			best_actor = a
	for t in triggers():
		if t.kind != "examine" or not t.is_active(Game.state):
			continue
		var dist: float = t.distance_to_point(rook.global_position)
		var toward := _flat(t.global_position - rook.global_position)
		# The box centre must be in front even when Rook stands in the box, or
		# a door answers with Rook's back to it.
		if dist <= REACH and _in_front(toward) and dist < best_d:
			best_d = dist
			best_label = t.dlg_label
			best_actor = null
			best_spot = t
	return {} if best_label == "" else {"label": best_label, "actor": best_actor, "spot": best_spot}


## Creatures and animals in the story: Confirm walks up to them.
const APPROACH := ["gull", "ring", "paper_w42", "paper_dog", "spar_moss", "spar_tug", "garden_clover", "west_road_wall", "fire_mouse"]


## The word beside the key: what Confirm does to this target.
func action_for(target: Dictionary) -> String:
	if target.label == "west_sign" and Game.state.has_flag("fire_calls"):
		return "West Road"
	if MapPassage.available(target.label):
		return MapPassage.DOORS[target.label][3]
	var spot: Trigger = target.get("spot")
	if spot and not spot.action_text.is_empty():
		return spot.action_text
	if target.label in ["yard_rest", "inn_bed"]:
		return "Rest"
	if target.label == "inn_regulars":
		return "Listen"
	if target.label in APPROACH or target.label.begins_with("wild_") \
			or target.label.begins_with(Residents.LABEL):
		return "Approach"
	return "Talk" if target.actor else "Examine"


## Who Confirm would talk to, as Rook knows them, for the line over the
## prompt: "Kit", or "Night watchman" before Rook learns Ferris's name.
## Friends at Ada's go by their own names and wild ones by their kind, once
## it's in the Field Guide. Empty for things and anyone without a name.
func name_for(target: Dictionary) -> String:
	var who: Walker = target.get("actor")
	if who == null:
		return ""
	match action_for(target):
		"Talk":
			var id := speaker_of(who)
			return GameData.speaker_name(id, Game.state) if id != "" else ""
		"Approach":
			return _creature_name(target.label, who)
	return ""


## Their entry in speakers.json: set as meta "speaker" where someone wears
## another person's sprite, otherwise found from the sprite folder.
func speaker_of(who: Walker) -> String:
	if who == wick:
		return "wick"
	if who.has_meta("speaker"):
		return who.get_meta("speaker")
	return GameData.speaker_for_sprite(who.frames_dir.get_file())


func _creature_name(label: String, who: Walker) -> String:
	var home := Residents.species_at(label)
	if home != "":
		for c: Creature in Game.state.resting:
			if c.species_id == home:
				return c.own_name()
		return ""
	if label.begins_with("spar_"):
		var id := speaker_of(who)
		return GameData.speaker_name(id, Game.state) if id != "" else ""
	# The ring and the dogs in the pens stay unnamed: what they are is the story.
	var kind: String = who._species() if who is Npc else ""
	if label == "gull":
		kind = "gull"
	elif label in ["west_road_wall", "fire_mouse"]:
		kind = who.frames_dir.get_file()
	if kind == "" or not DlgRunner.holds(Game.state, "seen_" + kind):
		return ""
	return GameData.species(kind).get("name", kind.capitalize())


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _in_front(d: Vector2) -> bool:
	if d.length() < 0.001:
		return true
	return absf(rad_to_deg(rook.facing_vec.angle_to(d))) <= FACE_CONE_DEG


func step_on(body: Node3D, t: Trigger) -> void:
	if (map_id == "harbour" and Eight.walking()) or body != rook or t.kind != "step" or Game.busy or not t.is_active(Game.state):
		return
	dialogue_requested.emit(t.dlg_label)


func dialogue_pose(actor: String, pose: String) -> void:
	if actor == "stage":
		_story_action(pose)
		return
	if actor == "light":
		Eight.pose(self, pose)
		return
	if actor == "fire" and pose in ["barney_home", "west_road", "fire_city", "fire_room", "fire_flat"]:
		set_meta("fire_trip", pose)
		return
	if actor == "cost" and CostStage.pose(self, pose):
		return
	if actor == "knew" and KnewStage.pose(self, pose):
		return
	if actor == "trust" and pose in ["vale_home", "records"]:
		set_meta("trust_trip", pose)
		return
	if actor == "friday":
		if pose == "yard":
			var yard := preload("res://world/friday_yard.gd").new()
			yard.name = "FridayYard"
			add_child(yard)
		get_node("FridayYard").play(self, pose)
		return
	if actor == "props":
		acting.props(pose)
		return
	if actor == "missing":
		ChapterThree.pose(self, pose)
		return
	if chapter_two.pose(actor, pose) or place.pose(actor, pose):
		return
	var a := actor_named(actor)
	if a and acting:
		acting.cue(a, pose)
	elif a:
		a.set_pose(pose)


func dialogue_icon(actor: String, icon: String) -> void:
	var a := actor_named(actor)
	if a:
		a.show_icon(icon)


## Plays a conversation, then lets the world catch up with it and saves.
func play_scene(label: String) -> void:
	if dialogue.is_open():
		return
	var finished_seven := Game.state.has_flag("chapter_seven_done")
	var finished_two := Game.state.has_flag("chapter_two_done")
	var finished_three := Game.state.has_flag("chapter_three_done")
	var chapter_scene := ChapterThree.scene_for(map_id, label)
	if chapter_scene == "":
		chapter_scene = chapter_two.scene_for(label)
	label = chapter_scene if chapter_scene != "" else place.scene_for(label)
	acting.begin(label)
	place.before_dialogue(label)
	KnewStage.before_dialogue(self, label)
	CostStage.before_dialogue(self, label)
	Eight.before(self, label)
	await dialogue.run(label)
	# Hide the daytime map before returning its camera. Change maps only
	# after all post-dialogue hooks and the autosave have completed.
	var evening: MapPassage
	if not finished_seven and Game.state.has_flag("chapter_seven_done") and get_meta("paper_time", "") == "day":
		evening = MapPassage.new()
		evening.name = "MapPassage"
		get_tree().root.add_child(evening)
		evening.cover()
	acting.finish()
	if label.begins_with("knew_"):
		KnewStage.after_dialogue(self, label)
	if label.begins_with("cost_"):
		CostStage.after_dialogue(self, label)
	var trip := Eight.after(self, label) if label.begins_with("light_") else []
	if not trip.is_empty() or evening:
		# Let the destination consume the next lead after its screens exist.
		Game.notice_posted.disconnect(_show_notice)
	await place.after_dialogue(label)
	var morning := chapter_two.after_dialogue(label)
	if not morning.is_empty():
		trip = morning
	# Leave the previous checkpoint intact during the fade. The destination
	# saves the new flags together with its own map and spawn position.
	var story_trip := ChapterThree.after_dialogue(self, label)
	if not story_trip.is_empty():
		trip = story_trip
	if not trip.is_empty() and Game.notice_posted.is_connected(_show_notice):
		Game.notice_posted.disconnect(_show_notice)
	if label == "trust_close" and Game.state.has_flag("chapter_five_done"):
		Game.post_notice("Check the kennel books to start Chapter 6.")
	if not finished_two and Game.state.has_flag("chapter_two_done"):
		Game.post_notice("Talk to Wick to start Chapter 3.")
	if not finished_three and Game.state.has_flag("chapter_three_done"):
		Game.post_notice("Talk to Wick to start Chapter 4.")
	if label == "deduce_d_sabotage":
		wick.input_override = null
	encounters.see_off()
	refresh()
	cues.looked_at(label)
	if not trip.is_empty():
		var curtain := MapPassage.new()
		curtain.name = "MapPassage"
		get_tree().root.add_child(curtain)
		curtain._change(self, trip)
		return
	Game.autosave()
	if evening:
		evening._change(self, [map_id, rook.global_position, rook.facing_vec, ""])
		return
	if Game.choose_who_rests and pause_menu.open_newcomer():
		Game.choose_who_rests = false


func _on_deduction_dialogue(label: String) -> void:
	case_ui.close()
	play_scene(place.deduction_for(label))


func _on_befriend(species: String, level: int) -> void:
	var c := Creature.create(species, level)
	if c and not Game.state.knows(species):
		Game.choose_who_rests = not Game.state.welcome(c)
		dialogue.show_toast("%s joined the party" % c.own_name())


## Says once how to run, to someone who has a way to go and hasn't found it.
func _teach_running(delta: float) -> void:
	if Game.state.has_flag("run_hint_seen"):
		return
	var walking := rook.player_controlled and rook.input_override == null \
			and Vector2(rook.velocity.x, rook.velocity.z).length() > rook.walk_speed * 0.5
	if walking and rook.running:
		Game.state.set_flag("run_hint_seen")
		return
	_walked = _walked + delta if walking else 0.0
	if _walked >= RUN_HINT_AFTER and not dialogue.toast_visible():
		Game.state.set_flag("run_hint_seen")
		dialogue.show_toast(RUN_HINT, NOTICE_TIME)


func _process(_delta: float) -> void:
	if not run_dialogue or Game.busy:
		_walked = 0.0
		return
	if Eight.walking() and map_id == "harbour" and Game.state.has_flag("home_path"):
		if Eight.walk_step(self, _delta):
			return
	else:
		_teach_running(_delta)
	if Input.is_action_just_pressed("confirm"):
		interact()
	elif Input.is_action_just_pressed("town_map"):
		pause_menu.open_map()
	elif Input.is_action_just_pressed("case_file") and not has_node("Prologue"):
		case_ui.open()
	elif Input.is_action_just_pressed("log"):
		dialogue.open_log()
	elif Input.is_action_just_pressed("pause"):
		if pause_menu.open():
			Controls.click("choose")


## Blocking shared by the returning sets. HarbourActing releases these tracks
## and the camera even when a player advances during a movement.
func _story_action(cue: String) -> void:
	match cue:
		"lean":
			var kit := find_npc("paper_kit")
			if kit:
				var target := kit.position + Vector3(-0.3,0,0.46)
				acting._hold(wick, "listen")
				wick.input_override = Vector2.ZERO
				wick.face_toward(kit.position)
				var walk := acting._track(wick)
				wick.stroll(walk, target, 0.65)
				walk.tween_callback(wick.set_pose.bind("chin"))
				acting._close_up(Vector3(6.12,0.4,-1.42), 23, 12)
		"mouse_rest", "mouse_awake":
			ChapterTwo.Visitor.pose(self, cue)
		"lane":
			acting._close_up(Vector3(-4.2,0.37,-1.25), 36, 12)
		"desk":
			acting._close_up(Vector3(6.12, 0.39, -1.72), 25, 12.5)
		"hall":
			acting.props("rook_phone")
			# Off to the right, for the phone table. Centred, the edge cuts Kit in half.
			acting._close_up(rook.position + Vector3(0.7,0.45,0), 22, 11)
		"will":
			var kit := find_npc("paper_kit")
			if kit:
				acting._face(kit, "left")
				acting._hold(kit, "take")
				acting._close_up(kit.position + Vector3(-0.48,0.37,0), 25, 12)
		"pair":
			var kit := find_npc("paper_kit")
			if kit:
				acting._face(kit, "right" if kit.position.x < rook.position.x else "left")
				acting._face(rook, "left" if kit.position.x < rook.position.x else "right")
				acting.props("file_away")
				acting._close_up((kit.position + rook.position) * 0.5 + Vector3.UP * 0.45, 27, 17)
		"hall_return":
			acting._close_up(rook.position + Vector3.UP * 0.42, 27, 15)
		"study":
			acting._hold(rook, "study_0")
			acting._close_up(rook.position + Vector3(0,0.35,0), 33, 13)
		"reach":
			acting._hold(rook, "reach")
		"rest":
			rook.set_pose("")
