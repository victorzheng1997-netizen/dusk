# Dusk Shot Files

Event-driven JSON scripts for `ShotDirector` (`game/dev/shot_director.gd`) and `tools/shoot.sh`.
Runs deterministically under `--fixed-fps 60` without guessed tick timings or `--quit-after`.

## Running

```sh
# Single shot -> mp4, lossless still PNGs, contact_sheet.png, report.json
tools/shoot.sh tools/shots/example_tobias.json build/tobias

# Multiple shots in one Godot launch (pays start-up once)
tools/shoot.sh shot_a.json shot_b.json build/batch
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
- `steps` (array): ordered list of step objects. A bare JSON array `[ ... ]` is also accepted.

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
| `{"walk_to": [x, z]}` | `stop_distance` (default `0.2`, or `1.0` for names), `run` (`false`), `timeout` (`15.0`), `stuck_timeout` (`0.5`), `stop_on_busy` (`true`) | Steers Rook via `Walker.input_override` until within `stop_distance`, stuck, busy, or timed out. Target may also be `[x, y, z]` or an actor/trigger name (e.g. `"tobias"`, `"ada_door"`). |
| `{"face": [x, z]}` | none | Turns Rook toward `[x, z]`, `[x, y, z]`, a direction (`"up"`, `"down"`, `"left"`, `"right"`), or an actor/trigger name. |
| `{"press": "<action>"}` | `repeat` (`1`), `gap` (`0.12`) | Presses an InputMap action (`"confirm"`, `"cancel"`, `"case_file"`, `"pause"`, `"move_up"`, `"move_down"`, `"move_left"`, `"move_right"`) cleanly for one process frame. |
| `{"talk": true}` | `beat` (`1.2`), `lines` (`0` = all), `stills` (`{"name": line_num}`), `timeout` (`2.0`) | If dialogue is closed, presses `"confirm"` and waits for it to open. Advances each line after typing finishes + `beat`. Stops cleanly on a choice menu, on dialogue close, or after `lines` lines (leaving that line open for a standalone `still`, after which another `{"talk": true}` finishes the rest). Options may sit on the step object or inside `{"talk": { ... }}`. |
| `{"choose": 1}` | `beat` (`0.25`), `timeout` (`2.0`) | Waits for a pending dialogue choice, moves the highlight down to 0-based index `1`, and selects it deterministically. |
| `{"wait": 0.5}` | none | Waits `0.5` seconds in fixed physics ticks (60 Hz). |
| `{"still": "name"}` | none | Marks the current rendered frame as a named still in the report and saves a lossless PNG when recording. |
| `{"open": "case_file"}` | `timeout` (`2.0`) | Opens `"case_file"` or `"pause"` via its real input action. |
| `{"close": "any"}` | none | Closes `"case_file"`, `"pause"`, or `"any"` open UI. |
| `{"set_flags": [...]}` | none | Sets story flags on `Game.state` and refreshes NPC visibility. |
| `{"clear_flags": [...]}` | none | Clears story flags on `Game.state` and refreshes NPC visibility. |
| `{"add_clues": [...]}` | none | Adds clue IDs to `Game.state.case_file`. |
| `{"teleport": [x, z]}` | `snap_camera` (`true`) | Moves Rook to `[x, z]` (or `[x, y, z]`), places Wick beside Rook with cleared trail, and optionally snaps `CameraRig`. |
| `{"dialogue": "label"}` | none | Directly starts a dialogue label via `Harbour.dialogue_requested`. |

## Report Output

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
