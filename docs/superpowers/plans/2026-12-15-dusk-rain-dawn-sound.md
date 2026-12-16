# Rain, dawn and sound Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rain through Laundry Row's window, dawn on the city walk, and a sound pass (rain, city street, wind and gulls).

**Architecture:** Rain is baked into the Laundry Row room by its builder with the existing particle helper and fx art. Dawn is applied at runtime when `city_walk` loads, like the bus memory's daylight. Sound adds one extra looped layer (`air`) and gull one-shots to `HarbourSound`, chosen by the flags each `Place.tune` sets.

**Tech Stack:** Godot 4.7.2 GDScript, the project's builders and test runner, `tools/.venv/bin/ffmpeg` for audio editing.

**Spec:** `docs/superpowers/specs/2026-12-15-dusk-rain-dawn-sound-design.md`

## Global Constraints

- No haze or bloom: crisp pixel particles, energy may go above 1 (Vic: "loud but crisp").
- No new sprite art and nothing drawn from code. Rain uses `fx/rain_streak`, `fx/splash_0..2`.
- "A brick wall, close enough to touch." stays true: rain falls in front of the bricks.
- Never hand-edit generated scenes. Rebuild with `tools/prologue_maps.sh --force laundry|city`.
- Beds duck under dialogue like the quay (`Game.busy`).
- Every new recording gets a line in `CREDITS.md` and a note in `docs/audio/weather.md`. Downloads go to their own empty scratch folder and are deleted after encoding.
- No em or en dashes in docs, code comments or commits.

## Review Focus

- A save or Continue inside Laundry Row restarts the night: the rain bed must start again, not stack two players. Test: rain player count is one after `begin()` runs twice.
- Leaving a map must stop the air layer and any pending gull (scene change frees `HarbourSound`). Test: `_exit_tree` stops `air`.
- Dawn must not leak to the night street or other parts: only `city_walk` changes. Test: loading `last_bus` keeps its own sky.
- The prologue skip (K) and the masher bot pass through Laundry Row and the city walk quickly; nothing may wait on the rain or dawn. Covered by `tools/playthrough.sh`.
- Frame cost: `tools/bench.sh --suite=world --only=city_walk` stays a PASS.

---

### Task 1: Rain through Laundry Row's window

**Files:**
- Modify: `game/tools/draft/build_laundry.gd` (`_brick_view`, new `_rain()`)
- Test: `game/tests/integration/test_window_view.gd`

**Interfaces:**
- Produces: nodes `RainFall` (GPUParticles3D, `rain_streak`) and `RainSplash` (GPUParticles3D, `splash_0..2`) under the room root of `res://prologue/laundry.tscn`. Do not name anything `Rain` under `Lights` (that name is in `LightAir.PANES`).

- [ ] **Step 1: Write the failing test** `test_laundry_row_rain_falls_in_front_of_the_bricks`: load `res://prologue/laundry.tscn`; find `RainFall` and `RainSplash`; assert each is a `GPUParticles3D`; assert `RainFall` global x within -0.35 ± 0.1, its z between the brick front (-2.68) and the frame's back (-2.69 + 0.18 = -2.51), and its emission box half width at most 0.62 (inside the 1.3 m opening); assert `RainSplash` y within 0.15 of the opening's bottom (1.95 - 0.65 = 1.30).
- [ ] **Step 2: Run** `tools/test.sh --only=test_window_view`. Expected: FAIL, node not found.
- [ ] **Step 3: Implement `_rain() -> void`** in `build_laundry.gd`, called from `_brick_view()`. Use `b._particles({...})` with `frames ["rain_streak"]`, `dir Vector3.DOWN`, speed about 5 m/s, life to cross the 1.3 m opening, `billboard 0` facing the room, about 40 drops; and a splash emitter of about 8 at the opening's bottom, `frames ["splash_0","splash_1","splash_2"]`, `by_age true`. Cool the `Window` light slightly (towards #86A4E8) so the room reads wet.
- [ ] **Step 4: Rebuild and run** `tools/prologue_maps.sh --force laundry && tools/test.sh --only=test_window_view`. Expected: PASS.
- [ ] **Step 5: Look.** Stills of part 4 with the text box up (`tools/play_prologue_draft.sh --part=4 --through=4 --auto --stills=<scratch>`). The rain must read through the window at gameplay distance and not hide the brick or washing.

### Task 2: Dawn on the city walk

**Files:**
- Create: `game/world/city_dawn.gd`
- Modify: `game/world/places/city_years.gd` (call it in `open()` when `room.map_id == LongOpening.CITY`)
- Test: `game/tests/integration/test_city_dawn.gd`

**Interfaces:**
- Produces: `class_name CityDawn`, `static func apply(room: Node3D) -> void`. Touches only the room it is given.

- [ ] **Step 1: Write the failing tests:**
  - `test_dawn_warms_the_sun_and_pales_the_sky`: instantiate `res://prologue/city_walk.tscn`, `CityDawn.apply(root)`; `Lights/Moon` light_energy ≥ 1.5 and light_color.r > light_color.b; environment background_color brighter than the night `#59627F` (luminance).
  - `test_dawn_fades_lamps_and_keeps_the_oven`: every `Lights/Lamp*` FlickerLight has `base_energy` below 1.0 and stays visible; `Lights/BakeryWindow` keeps `base_energy` 1.6.
  - `test_dawn_has_no_moths`: no visible child of `Air` whose name begins with `Moths`.
  - `test_only_the_city_walk_turns_to_dawn`: instantiate `res://prologue/last_bus.tscn` without applying; its environment background_color is unchanged from the scene file.
- [ ] **Step 2: Run** `tools/test.sh --only=test_city_dawn`. Expected: FAIL, `CityDawn` not found.
- [ ] **Step 3: Implement `CityDawn.apply`.** Sun low and warm (colour near #FFC98F, energy about 2, pitched about 12 degrees above the horizon from the east so shadows run long across the street); sky and ambient pale and warm (background near #C9B9C4, ambient near #E8D6CC); lamps to about 0.6 energy; moths hidden, dust kept; hide the camera sky's moon and stars if the city has them; wet stone strength lowered so the sun, not the lamps, catches the cobbles.
- [ ] **Step 4: Run** `tools/test.sh --only=test_city_dawn`. Expected: PASS.
- [ ] **Step 5: Look.** Stills of part 5 (`--part=5 --through=5 --auto`), and `tools/bench.sh --suite=world --only=city_walk` PASS.

### Task 3: Sound pass

**Files:**
- Create: `game/audio/rain_window.ogg`, `game/audio/city_street.ogg`, `game/audio/wind.ogg`, `docs/audio/weather.md`
- Modify: `game/audio/harbour_sound.gd`, `game/world/places/laundry_row.gd`, `game/world/places/city_years.gd`, `game/world/places/quay.gd`, `game/world/places/churchyard.gd`, `CREDITS.md`
- Test: `game/tests/integration/test_harbour_audio.gd`

**Interfaces:**
- Produces: in `HarbourSound`: flags `var rain := false`, `var windy := false`, `var gulls := false`; player `var air := AudioStreamPlayer.new()` on the `Ambience` bus; `city_street` now selects `city_street.ogg` for `water` instead of the sea. Gull one-shots reuse the Rango Mango source clip, played at random 9 to 25 s intervals, -20 dB or quieter, never while `Game.busy`.

- [ ] **Step 1: Source and edit three loops** into a scratch folder: rain on a window pane (indoor, soft), a distant city street before six (traffic hush, the odd voice or door, no music), coastal wind without surf. CC0 or CC-BY from OpenGameArt or Freesound previews, as earlier beds were. Cut a clean 40 to 80 s section, roll off rumble, equal-power crossfade the ends, Vorbis q4, about -14 LUFS like `quay.ogg`. Write sources, sections and filters in `docs/audio/weather.md` and credit lines in `CREDITS.md`. Delete the downloads.
- [ ] **Step 2: Write the failing tests** in `test_harbour_audio.gd`:
  - `test_laundry_row_plays_rain_once`: `rain` true → `air.stream` is `rain_window.ogg`, loops, one `air` player after binding twice.
  - `test_city_street_plays_the_city_not_the_sea`: `city_street` → `water.stream.resource_path` ends with `city_street.ogg`.
  - `test_quay_and_hill_have_wind_and_gulls`: quay and churchyard tune `windy` and `gulls` true; the air player plays `wind.ogg`.
  - `test_air_ducks_under_dialogue_and_stops_on_exit`: with `Game.busy` the air target drops at least 4 dB; `_exit_tree` stops `air`.
- [ ] **Step 3: Run** `tools/test.sh --only=test_harbour_audio`. Expected: FAIL.
- [ ] **Step 4: Implement** the flags, the `air` player and its mix in `_process` (rain about -16 dB indoors, wind about -22 dB, both -4 dB under `Game.busy`), the gull timer, and set the flags in each `tune()`.
- [ ] **Step 5: Run** `tools/test.sh --only=audio`. Expected: PASS. Listen to a short capture of Laundry Row, the city walk and the quay.

### Task 4: Wrap up

- [ ] `tools/dev.sh` PASS, `tools/playthrough.sh` PASS 3, `python3 tools/art/check_world_art.py --root game/art/world --palette art/palette/master_palette.txt --require all` passes, `tools/bench.sh --suite=world` PASS.
- [ ] Handoff: a short "Rain, dawn and sound" section, and fix the stale Desktop build line.
- [ ] Show Vic stills and a short clip with sound. Commit only when Vic asks.
