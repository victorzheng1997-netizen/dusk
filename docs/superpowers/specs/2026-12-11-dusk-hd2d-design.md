# Dusk: 2.5D rebuild of the world (design)

> **Historical proposal.** The [master design guide](../../DESIGN.md) and [art and camera guide](../../art/hd2d-style-guide.md#camera-direction) supersede the scale and camera settings below. Use 64 texels per metre and choose the pitch for each map and shot.

Date: 2026-12-11. Director: Vic. Lead: Claude. Art: Sol (Codex).

Labels:
- **Decided:** Vic decided it.
- **Proposal:** Claude's call. The builder treats it as the plan unless Vic changes it.
- **Builder's call:** left to whoever plans the build.

This replaces the world presentation in the Chapter 1 design
([2026-12-10-dusk-chapter-1-design.md](2026-12-10-dusk-chapter-1-design.md)),
§5 (resolution and tiles) and §7.1 (grid movement). Story, systems, cast,
text rules and approvals in that document still stand.

## 1. Intent

Vic played the 2D slice next to the painted harbour render (bottom of the
comparison, `art/target/style_a_16bit.png`) and wants the game to look like
the render. The 2D tile world can't get there: tiles can't carry the detail,
and a flat tint can't light it. The world moves to **2.5D in the style of
Octopath Traveler**. The harbour becomes a real lit 3D space. Pixel-art
textures cover simple 3D shapes, and pixel-art sprites (characters and props)
stand in it. The screen renders at the display's own resolution.

## 2. Goals, non-goals, anti-goals

**Goals**
- The harbour, in motion, holds up next to the render: warm windows, light
  pooling on wet cobbles, lamp glints on moving water, fog at the edges, depth.
- **60 fps gameplay and movement (decided),** steady, with no hitches when
  walking, turning or entering battle.
- Full display resolution for the 3D (decided). The art stays visible pixel art (decided).
- Everything the 2D slice does still works: dialogue, case file, the lad
  fight, befriending Gull, saves, Mac build.

**Non-goals**
- A rotating or free camera.
- 3D-modelled characters or creatures.
- New story content, maps beyond the harbour, or Chapter 1 scope beyond the slice.
- Windows, Linux or web builds.

**Anti-goals** (failure even if it works)
- Blurry or smeared pixel art, or pixels that crawl and shimmer as the camera moves.
- It reads as a generic low-poly 3D game rather than lit pixel art.
- Frame drops or stutter in normal play.
- Copying Octopath's assets, UI, characters or layouts. It's a reference for feel only.
- Anything code-drawn standing in for real sprites (Vic's standing rule).

## 3. Constraints

- **60 fps floor (decided): an M1 Pro MacBook Pro at 1080p.** Tune defaults for
  the M1 Pro. The development Mac runs at native resolution with all effects on.
- Godot 4.7.2, Forward+ renderer (Metal on Mac), for real lights, shadows,
  volumetric fog, screen-space reflections and depth of field.
- macOS on Apple Silicon. Dev machine: M5 Max, 3024×1964 Retina, 120 Hz.
- No 3D modelling tool on the team. All 3D shapes are built in Godot from
  boxes, planes and wedges.
- Sol paints with image generation, then redraws by hand to the grid. No procedural sprites.
- Text rules (no dashes, warmth, gender-neutral Rook) and approvals as in the Chapter 1 design.

## 4. Approaches considered

| Option | Trade-off | Outcome |
| --- | --- | --- |
| **Block-built 2.5D:** simple 3D shapes with pixel textures, sprite characters and props, real-time lights | One texture kit builds many areas, and all the lighting is live. Buildings are boxy up close, so the painted facades carry the charm. Octopath's own method. | **Chosen (Vic took Claude's pick)** |
| Painted scene projected on rough 3D shapes | Closest to the render on day one, but every area is a full painting, the camera can barely move, and baked light fights live light | Rejected |
| Fully modelled 3D with a pixel finish | Shaped roofs and real silhouettes, but needs a 3D modelling pipeline the team doesn't have | Rejected |
| Higher-resolution 2D tiles plus lighting | Smallest change, but the tile gap stays, as the comparison showed | Rejected by Vic's "start over" |

## 5. Look

**Decided:** pixel art stays pixel art, the 3D renders at native resolution, Octopath is the target.

**Proposal**
- **Pixel density:** 32 texels per metre everywhere: textures, props and
  sprites. A 1.75 m adult sprite is about 56 px tall. Wick, a lean hound about 1.1 m to the ear tips, is about 36 px.
  Mixed densities break the look, so the scale is the same on every asset.
- **Filtering:** nearest-neighbour sampling, with mipmaps on world textures to
  stop distant shimmer. Sprites have no mipmaps.
- **Camera:** fixed pitch of about 30 to 35 degrees, narrow field of view
  (about 25 to 30 degrees) so it feels close to the flat look of the render. It
  follows the player with light smoothing and stops at area limits.
- **Depth of field:** soft blur on the far background and near foreground,
  the "tilt-shift" feel of Octopath.
- **Lighting:**
  - a cold blue night ambient
  - warm point lights for windows, lamps, Tobias's lantern and Wick's flame
  - real shadows from the brightest lights only
  - glowing window textures
  - bloom on light sources
- **Wet cobbles:** a low roughness on the quay so lamps reflect in it, using screen-space reflections.
- **Water:** a moving surface with wave normals and lamp reflections.
- **Fog:** volumetric fog that the lamps light up, plus soft fog banks at the
  scene's edges.
- **UI:** painted pixel UI (the current frames, cursor, icons and Jersey 10
  font) drawn on top at a uniform whole-number pixel scale, whatever the window
  size. Every UI pixel is the same size. Portraits stay painted and smoothly scaled.

## 6. Play

**Decided:** 60 fps gameplay and movement.

**Proposal**
- **Movement:** free movement in 8 directions on keyboard (arrows or WASD,
  Shift to run), with short acceleration so it feels weighty, not slippery.
  Sprites face 4 directions: down, up, and right mirrored for left. Walk
  cycles run at about 8 to 10 frames per second, while position updates every
  frame.
- **Frame pacing:**
  - the game logic runs at 60 ticks a second
  - physics interpolation is on, so 120 Hz displays stay smooth
  - vsync is on
- **Wick** follows the player's trail and keeps a set distance. Her flame lights the ground around her.
- **Talking and examining:** the player presses confirm facing an NPC or object within reach.
- **Triggers:** walk-in triggers and doors stay as in the slice, now as 3D areas.
- **Battles happen where you stand:** the camera swings to a battle framing in
  the same lit scene. The battle rules, AI and flow are unchanged; only the
  presentation moves into 3D.
- **Battle staging (decided): side-on, Octopath style.** The camera swings to
  the side; Wick and the foe face each other across the scene. Each creature
  needs side-view battle sprites (idle, attack, hurt) instead of front and back.

## 7. What carries over and what's deleted

**Decided:** the old 2D world and its art are deleted, not kept alongside.
The systems under the hood stay. Git history and `build/dusk-art-pack.zip`
keep the old work.

**Carries over unchanged:**
- **Code:** data JSON, the story format and runner, the battle engine and AI,
  case-file logic, game state, saves, options, text rules and the test runner.
- **Art:** painted portraits (except Wick's, repainted mature), the title painting, UI frames, cursor, type icons and the font.

**Deleted:**
- 2D overworld, actors, NPCs, triggers, camera, atmosphere shaders and harbour builder.
- The 2D battle backdrop and layout.
- All world art: tiles, props, overworld sprites and battle sprites, redrawn at 32 texels per metre.

**Changes:** the 320×180 pixel viewport and whole-number window scaling in
`project.godot` give way to native-resolution 3D with a pixel-scaled UI (§5).
`test_project_settings` changes with it.

**Rules the deleted code enforced, which the new world must keep** (each was
a review finding with a test; the tests went with the code):
- A battle started with no usable creature in the party counts as a loss, not a win.
- An HP bar moves only when the hit that caused it is shown, not at the end of the turn.
- The game autosaves when a dialogue ends and when an area loads, never in
  the middle of a fight's follow-up dialogue.
- After a lost fight the party is healed and Rook is placed facing the opponent.
- A new game plays the intro; debug start-up flags skip it.

**Tests:**
- Tests for the replaced parts get rewritten.
- The playthrough bot and reachability check must keep passing on the new world.

## 8. Art needed for the harbour

**Wick is the mature form only (decided, Vic, 2026-12-11).** That's the tall,
lean hound with the long feathered tail and candle-flame tip:
`art/reference/wick/wick_v2.png` and Sol's "evo" drawings, restored to
`art/reference/wick/mature/`. The round, floppy-eared baby form is not used
anywhere. **Proposal:** the six painted portraits are repainted in the mature
form so dialogue matches the world, keeping the moods and Vic's note that only
"sad" droops. The title painting is touched up the same way, since its Wick
is the baby form. Both happen in milestone 2.

All new art is pixel art at 32 texels per metre, in the master palette, judged
against the render. Sol drafts and Claude checks. Vic signs off the harbour
kit and each character's new sprite set.

- **Texture kit (tileable where it repeats):**
  - quay cobbles, dry and wet
  - quay wall stone with rope rings
  - stone steps
  - pier planks and posts
  - grass and rock for the hill path
  - slate roof
  - plaster and stone walls
- **Facades:** the inn (the render's Drowned Lantern, glowing windows as a separate glow layer) and
  Ada's cottage (boarded, police tape), front and side.
- **Prop sprites:** barrels, crates, nets, the inn sign, lamp post, bollards
  and chains, fence, the upturned boat, rocks and bushes.
- **Characters, 4 directions with walk cycles:** Rook, Wick (mature), Tobias, Coyle's
  lad, Gull (perched and hop), plus Wick's 5 poses and 2 emote icons.
- **Side-view battle sprites** for Wick, Tinclaw and Gull: idle, attack and hurt.

## 9. Build order

1. **Look test (go or no-go):** the harbour quay, inn and cottage built,
   textured and lit, with Rook walking and Wick following at 60 fps.
   - Sol's harbour kit and new Rook and Wick sprites come first. Placeholders
     are fine for everyone else at this stage.
   - Vic judges it in motion against the render.
   - Nothing else gets ported until Vic says go.
2. **Rebuild the slice on the new world:**
   - NPCs, triggers and dialogue on the new world
   - the case file
   - the lad fight staged in 3D
   - befriending Gull
   - saves
   - the bot and reachability tests
3. **Polish and ship:** quality settings, a timed benchmark, a Mac build and a
   friend test.

The work began on branch `hd2d`, cut from `vertical-slice`. The old 2D world
was deleted there first. The last playable 2D build is commit
`522b638`; its branch was deleted on 2026-12-12.

## 10. Quality bar and checking

- **Look:** every milestone gets captures at 1920×1080 set next to the render.
  Claude scores them before Vic sees them.
- **Speed:**
  - a scripted benchmark walks a fixed route through the harbour and a battle
    and logs frame times on real hardware (not headless)
  - pass: 60 fps on average and in the slowest 1% of frames, at native
    resolution on the dev Mac and at 1080p on an M1 Pro MacBook Pro
  - a 3D render-scale setting and quality presets (shadows, fog, reflections)
    are the levers if a machine falls short
- **Pixels:** a check that every world texture and sprite is at 32 texels per
  metre and uses the master palette.
- **Existing checks:** headless tests, the playthrough bot and the text checker stay.

## 11. Left to the builder

- Scene, node and code architecture, and how the harbour is assembled. It
  could be a Godot GridMap with a block library or a generator script. It must
  be reproducible and editable in the Godot editor.
- Shader details for water, wet ground and fog, within the 60 fps budget.
- Whether pixel textures get normal maps for richer lighting.
- How the UI keeps a whole-number pixel scale at every window size.
- Collision and walkable-area representation, and how the bot and reachability check navigate it.
- How the slice's dev flags and capture tools carry over.

## 12. Open questions for Vic

None. Resolved on 2026-12-11:
- 60 fps floor: an M1 Pro MacBook Pro at 1080p.
- Battle staging: side-on, Octopath style.
- Old 2D world and art: deleted; the systems stay.
