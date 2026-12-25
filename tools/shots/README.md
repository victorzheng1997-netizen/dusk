# Dusk Shot Files

Event-driven JSON scripts for `ShotDirector` (`game/dev/shot_director.gd`) and `tools/shoot.sh`.
Runs deterministically under `--fixed-fps 60` without guessed tick timings or `--quit-after`.

## Running

```sh
# Single shot -> mp4, lossless still PNGs, contact_sheet.png, report.json
tools/shoot.sh tools/shots/example_tobias.json build/tobias

# The entire harbour from the intro through the ending, and a separate retry
tools/shoot.sh tools/shots/harbour_ending.json build/gull/ending
tools/shoot.sh tools/shots/gull_retry.json build/gull/retry

# Chapter 1 finale from the marsh through the office, including spoilers
# Inspect ring, lunge, spray and gull for a clear view of both fighters.
tools/shoot.sh tools/shots/cannery.json build/cannery

# These lists include the story flags and starting positions they need.
tools/shoot.sh tools/shots/kennel_visitor.json build/kennel-visitor
tools/shoot.sh tools/shots/skip_scene.json build/skip-scene
tools/shoot.sh tools/shots/people_pages.json build/people-pages

# Chapter 7. Let each visit place its cast before opening the dialogue.
SHOOT_ARGS="--dev-flags=gull_befriended,lad_gone,chapter_six_done,cost_started" tools/shoot.sh tools/shots/cost_joss.json build/cost-joss
SHOOT_ARGS="--dev-flags=gull_befriended,lad_gone,chapter_six_done,cost_started,cost_testimony,cost_timber,cost_told,cost_manifest,cost_finding,cost_pike,cost_decided,cost_van" tools/shoot.sh tools/shots/cost_slip.json build/cost-slip
tools/shoot.sh tools/shots/cost_loft.json tools/shots/cost_practice.json build/cost-endings

# Everyone the story walks across a scene, then the Chapter 7 fights
tools/shoot.sh tools/shots/walks.json build/walks
tools/shoot.sh tools/shots/phones.json build/phones
SHOOT_ARGS="--dev-flags=gull_befriended,lad_gone,gate_open,marsh_arrived,chapter_six_done,cost_started,cost_testimony,cost_timber,cost_told,cost_manifest,cost_finding,cost_pike,cost_decided" tools/shoot.sh tools/shots/walks_cost.json build/walks-cost
SHOOT_ARGS="--dev-flags=gull_befriended,lad_gone,gate_open,marsh_arrived,chapter_six_done,cost_started,cost_testimony,cost_timber,cost_told,cost_manifest,cost_finding,cost_pike,cost_decided,cost_van" tools/shoot.sh tools/shots/walks_slip.json build/walks-slip

# Chapter 8. Council table, time cards and testimony.
SHOOT_ARGS="--dev-flags=fund_request,chapter_two_done,chapter_three_done,chapter_four_done,chapter_five_done,chapter_six_done,chapter_seven_done,trust_signed,fire_started,gull_befriended,lad_gone,cost_started,cost_crew,cost_escaped,light_started,service_done,homecoming,ada_key" tools/shoot.sh tools/shots/last_light.json build/last-light

# Multiple shots in one Godot launch (pays start-up once)
tools/shoot.sh shot_a.json shot_b.json build/batch

# Several shot lists side by side, each into its own folder. About twice as
# fast as one after another.
tools/shoot.sh --together tools/shots/cost_loft.json tools/shots/cost_practice.json build/check
```

You can also run Godot directly in debug builds:

```sh
godot --path game --fixed-fps 60 -- --dev-shot=tools/shots/example_tobias.json \
  --dev-shot-report=build/report.json
```

## Top-Level Format

Single shot object:

```json
{
  "name": "example_tobias",
  "beat": 1.2,
  "timeout": 15.0,
  "steps": [ ... ]
}
```

- `name` (optional string): output clip filename stem (defaults to the JSON filename).
- `beat` (optional float, default `1.2`): seconds to hold each fully typed dialogue line before advancing.
- `timeout` (optional float, default `15.0`): default timeout in seconds for `walk_to`.
- `max_seconds` (optional int, default `240`): how long `tools/shoot.sh` lets Godot record this shot, in real seconds, before it stops a stall. A batch adds up its shots. `marsh.json` and `cannery.json` run about four and a half minutes, so they ask for 480. The 6 GB limit on the raw movie still applies, so record long shots on their own.
- `steps` (array): ordered list of step objects. Put them in an object with a `steps` key.

Multi-shot batch object (runs all shots in one Godot process, reloading Harbour cleanly between shots):

```json
{
  "shots": [
    { "name": "shot_a", "steps": [ ... ] },
    { "name": "shot_b", "steps": [ ... ] }
  ]
}
```

## Step Vocabulary

| Step | Options | Behaviour |
| --- | --- | --- |
| `{"walk_to": [x, z]}` | `stop_distance` (default `0.2`, or `1.0` for names), `run` (`false`), `timeout` (`15.0`), `stuck_timeout` (`0.5`) | Steers Rook via `Walker.input_override` until within `stop_distance`, stuck, busy, or timed out. Target may also be `[x, y, z]` or an actor/trigger name (e.g. `"tobias"`, `"ada_door"`). |
| `{"face": [x, z]}` | none | Turns Rook toward `[x, z]`, `[x, y, z]`, a direction (`"up"`, `"down"`, `"left"`, `"right"`), or an actor/trigger name. |
| `{"press": "<action>"}` | `repeat` (`1`) | Presses an InputMap action (`"confirm"`, `"cancel"`, `"case_file"`, `"pause"`, `"move_up"`, `"move_down"`, `"move_left"`, `"move_right"`) cleanly for one process frame. |
| `{"talk": true}` | `beat` (`1.2`), `lines` (`0` = all), `stills` (`{"name": line_num}`), `timeout` (`2.0`) | If dialogue is closed, presses `"confirm"` and waits for it to open. Advances each line after typing finishes + `beat`. Stops cleanly on a choice menu, on dialogue close, or after `lines` lines (leaving that line open for a standalone `still`, after which another `{"talk": true}` finishes the rest). Options may sit on the step object or inside `{"talk": { ... }}`. |
| `{"choose": 1}` | `beat` (`0.25`), `timeout` (`2.0`) | Waits for a pending dialogue choice, moves the highlight down to 0-based index `1`, and selects it deterministically. |
| `{"wait": 0.5}` | none | Waits `0.5` seconds in fixed physics ticks (60 Hz). |
| `{"still": "name"}` | none | Marks the current rendered frame as a named still in the report and saves a lossless PNG when recording. |
| `{"open": "case_file"}` | `timeout` (`2.0`) | Opens `"case_file"` or `"pause"` via its real input action. |
| `{"close": "any"}` | none | Closes `"case_file"`, `"pause"`, or `"any"` open UI. |
| `{"party": ["wick", "gull"]}` | `resting` (list), `xp` (0), `ask` (false) | Replaces both groups with level 12 friends, then adds the given experience to each. Set `ask` to show the last resting friend as a newcomer. |
| `{"controls": "playstation"}` | none | Shows PlayStation prompts. Use `"gamepad"` for other pads or `"keys"` for keyboard prompts. |
| `{"options": {"battle_speed": "fast"}}` | none | Sets options for the recording without saving. Graphics changes apply immediately. |
| `{"recap": true}` | none | Shows the note seen when loading a save. |
| `{"read": ["kit"]}` | none | Marks the lines in these scenes as read so Run can skip them. |
| `{"hold": "run"}` | none | Keeps an action pressed until released. |
| `{"release": "run"}` | none | Lets go of the named action. |
| `{"weather": "rain"}` | none | Turns rain on where the map supports it. Use `"dry"` to turn it off. |
| `{"set_flags": [...]}` | none | Sets story flags on `Game.state` and refreshes NPC visibility. |
| `{"clear_flags": [...]}` | none | Clears story flags on `Game.state` and refreshes NPC visibility. |
| `{"add_clues": [...]}` | none | Adds clue IDs to `Game.state.case_file`. |
| `{"teleport": [x, z]}` | none | Moves Rook to `[x, z]` (or `[x, y, z]`), places Wick beside Rook with cleared trail, and snaps `CameraRig`. |
| `{"dialogue": "label"}` | none | Directly starts a dialogue label via `Harbour.dialogue_requested`. |
| `{"battle": ["rook read e0", "p0 lunge e0"]}` | `then` (`"win"`, `"lose"` or `"befriend"`), `beat` (0.45), `text_time` (1 is normal, 0 is instant), `seed` (7), `timeout` (120), `stills` | Follows a `talk` step that reached a battle. Makes each choice in order, then plays well until the follow-up dialogue. Continue with `talk`. |
| `{"rehearse": "gull", "moves": ["gust", "pinch", "peck"]}` | `friends`, `foes` (lists of species), `at` (a battle id on this map, default `lad_quay`), `conditions` (for example `{"e1": "Burned"}`), `impacts` (false) | Plays the requested moves with nothing at stake. The lead faces a Tinclaw unless the lists say otherwise. A move goes to whoever knows it, or write `"e0 dive p0"`. Sets starting conditions by fighter ID. Captures a still per move. With `impacts` on, also captures the first target getting hurt. Uses temporary actors and skips damage calculations, rewards and story flags. |

A battle choice is who, what and at whom. Friends are `p0`, `p1` in party
order and enemies `e0`, `e1`. Some have no one to aim at: `"p0 low_growl all"`,
`"p0 shell_up self"`, `"rook confront none"`. Others are `"p0 switch p2"`,
`"rook befriend offer"` (or `wait`, `wick`), `"end"`, `"leave"`, and plain
`"p2"` to send someone in after a faint. Still keys include `menu`, `aim`,
`replace`, `broken`, any command just before it's confirmed (`"lunge"`), and
`sent_gull` (or another species id).

For a full encounter, see `lad_win.json` and `lad_loss.json`. The battle
step uses the live move menu. Its `stills` object maps events to filenames,
for example `{"ready":"face_off","menu":"moves","player_attack":"lunge","foe_hurt":"hit"}`.
Each event is captured once. Missing events appear in the timeout report.

Use `battle_quay.json` to record Low Growl, Ember Flick and Lunge in
the live encounter. Use `battle_moves.json` for a separate rehearsal of
eleven moves, including the four Gull knows.

The harbour ending shot starts the intro explicitly because dev launches
skip it. From then on it walks the map and earns all five clues. The pair
uses the first and last clues, so the case file cursor wraps upward from
the pier boards to the plank ends. The test runs this same shot, dismisses
the deduction and checks the autosave. The separate retry shot opens the
east gate at the start to isolate Gull's encounter and the plank retrieval.

For an acting review, run
`tools/shoot.sh tools/shots/acting.json tools/shots/gull_retry.json tools/shots/two_taps.json build/acting`.
The acting montage jumps between locations and starts the loss follow-up
directly. Use `lad_loss.json` to include the fight. Two Taps plays all three
Wick visits from the intro.

## Report Output

Check `timed_out` for a step number and reason if a step fails. An unknown
step, a step that is not an object or an unknown target also appears there.
A missing still stops the recording script. It needs the original PNG.

When finished, `ShotDirector` writes a JSON report and quits the game:

```json
{
  "name": "example_tobias",
  "start_frame": 1,
  "end_frame": 1009,
  "total_frames": 1009,
  "stills": {
    "spawn": 20,
    "at_tobias": 149,
    "tobias_mid": 498,
    "after_talk": 1008
  },
  "timed_out": [],
  "stuck": []
}
```

## Departure memory

Use `tools/shoot.sh --prologue tools/shots/prologue.json build/prologue`
to follow the morning search, farewell choice and return bus. Use
`--funeral` to start at the present-day stop.

## Cottage visits

Use `{"door":"cottage"}`, `{"door":"bedroom"}` or `{"door":"harbour"}`
while facing a usable door. This presses confirm and waits for the
destination's fade. Walk to the door, earn the key and face it first.
For the initial visit use `{"talk":true,"timeout":16}` after entering
to give Wick time to search. See `homecoming.json` and `adas_note.json`.
