# Dusk HD-2D style guide

How Dusk's 2.5D world is drawn and built, from what Square Enix has said about Octopath Traveler and Triangle Strategy, plus what we learned building the harbour. Every art brief for the world should point here.

Part of the [master design guide](../DESIGN.md). Start with [visual continuity](#visual-continuity-across-chapters) and [camera direction](#camera-direction) when blocking a new scene.

## What Octopath does (sourced)

- **Small things are sprites, big things are 3D.** Objects larger than the hero are 3D, smaller ones are 2D sprites, and ones about the same size sit in between. ([i-mezzo, Square Enix HD-2D video](https://www.i-mezzo.net/log/2023/03/02230617.html/78571/))
- **The 3D surfaces are pixel art too.** Textures on the 3D shapes are hand-drawn in pixels, not photos or painted gradients. ([Nintendo DREAM, Triangle Strategy](https://www.ndw.jp/trianglestrategy_pixelart-interview/))
- **Sprites are drawn for the lighting.** Pure white blows out under the game's lights, so whites are light grey or tinted. Outlines are near-black (about RGB 24,24,24), never pure black. Shading is painted into the sprite with the in-game lights in mind. (same source)
- **Lighting and depth carry the look.** An all-pixel version "felt fake and low-quality". Dramatic light, cast shadows, depth of field and a diorama-like tilt-shift give the depth. Moving lights (a lantern in caves) were a point of pride. ([Nintendo Everything, Octopath I interview](https://nintendoeverything.com/octopath-traveler-devs-on-character-origins-visual-style-initial-hd-rumble-plans-much-more/), [Wikipedia: HD-2D](https://en.wikipedia.org/wiki/HD-2D))
- **Taller characters for sharper worlds.** Octopath II made characters taller because higher-resolution backgrounds made short ones look strange. ([Nintendo Everything, Octopath II](https://nintendoeverything.com/octopath-traveler-ii-devs-on-the-games-evolved-use-of-hd-2d-and-more/))
- **Every frame should work as a screenshot.** The Octopath II team's goal was art that looks "picture-perfect" whenever you screenshot it. (same source)

## Dusk's rules

**Scale and pixels**
- 64 texels per metre on everything: textures, facades, props, characters. Never mix pixel sizes.
- Rook is about 112 px tall on a 128x128 canvas. Wick is about 72 px tall on 96x96. Feet sit 8 empty rows above the canvas bottom.
- Battle frames are 128x128 with the same eight clear rows. Wick's sleeping frames are 160x96. Measure the centre of her flame on each finished frame for Follower and BattleFighter.
- The world grid is independent of the 640x360 UI and the selected output resolution.
- Hard pixels only: no anti-aliasing, no blur, alpha 0 or 255.
- Every colour comes from art/palette/master_palette.txt.

**Painting**
- Mid-to-light values with no night shading baked in. The game's lights do the darkening.
- Light from the upper left.
- Outlines near-black, highlights light grey. Never pure black or pure white.
- Readable clusters of 2 to 6 pixels; no noisy single-pixel speckle.

**Human sprites**
- Vic chose the original in-game Rook as the benchmark for all human
  sprites. Use the [front](../../game/art/world/chars/rook/idle_down_0.png)
  and [profile](../../game/art/world/chars/rook/idle_right_0.png) when
  designing a character. The simplified Rook studies were experiments.
- Match Rook's level of detail while keeping each person's age, build
  and posture distinct. Use small expressive eyes, a few shapes for the
  face and broad areas of light and shadow on fabric. Aim for three or
  four tones per material. Group hair and beards into solid shapes.
- Keep the dark painted contour. Avoid bright edge pixels, individual
  hairs, fabric grain and a continuous rim of light in the shader.
- Check the idle, walk and acting poses beside Rook at gameplay distance
  and in a conversation close-up. Review existing characters individually.

**What is a sprite and what is a block**
- Buildings, walls, terraces, stairs, quay, pier: blocks with tiling pixel textures (128x128, seamless).
- Building fronts: painted facade sprites on the block's face, with a separate glow layer for lit windows.
- People, creatures, lamps, barrels, signs, tufts, flowers, pebbles, ivy: upright sprites.
- No smooth slopes or bare flat planes: a drop between levels is a wall, and open grass gets tufts and flowers.

**Light**
- Every light needs a source you can see (a window, a lamp, a flame). Tests enforce this.
- Reflections must sit where they would really fall: lamp light on water is drawn straight below the lamp.
- Moonlight is dim and cool; warm light comes only from fire and windows.

See the [art workflow](../../AGENTS.md#art) for production, approval and checks.

**Dialogue busts are painted**
- Vic approved smooth, full-colour paintings for the large dialogue portraits
  in `game/art/busts`. They do not follow the pixel grid, hard alpha or the
  master palette. Everything in the world still does.
- Match the balanced brushwork of Ada and both ages of Rook (option C).
  See the [approved portrait direction and workflow](../../art/reference/portraits/busts.md).

## Visual continuity across chapters

Use these playable moments as references when building the next location. Keep the same pixel scale, painted contours and readable silhouettes through changes of weather, age and mood.

| Reference | What to carry forward |
| --- | --- |
| Ada’s kitchen in the storm, at breakfast and after the funeral | Keep the stairs, desk and windows recognisable. Let a flash reach the glass, morning light cross the boards and lamplight leave quiet corners. Match the shadow pattern to the actual window. |
| Summer quay and the search for Nell | Use a low warm sun and cool open shade by day. At dusk bring back practical lights and their reflections. Remove a lamp’s reflection when it goes out. |
| The two bus rides | Repeat the composition across the years. Near trees pass faster than distant roofs. Keep seats and window frames fixed relative to the passengers. Let the change in Wick’s size tell the story. |
| Churchyard, chapel and inn | Separate cool outdoor light from warm candles and hearths. Reserve the brightest accents for the active part of the room. Keep a listener’s face readable beside a flame. |
| Marsh and cannery | Layer near reeds or rope, a clear path for the cast and a distant bank or building. Carry the set far enough sideways and behind the action to fill the lowest story and battle angles. |

Build a foreground, a plane for the action and a background. Leave gaps where doors open and where the party stops. Check that the visible threshold, collision opening, prompt and arrival point agree. Give rooms thickness with timber returns, sills and stair edges. Choose props that say who uses a room. A still camera should pick up small changes such as cloth moving, a boat lifting or light catching rain.

Keep the actor plane sharp. Use local glow, cool reflected light in shadow, warm highlights and soft falloff toward the edges. Check the darkest coat and the brightest window in the same frame. If the eye goes to the wrong one, adjust the source, blocking or backdrop first. Use the [early chapter lighting and scenery](../../game/world/greyhallow_art.gd), [window light](../../game/world/light_air.gd) and [memory staging](../../game/prologue/greyhallow.gd) as references. New map builders need to supply their own staging. The early chapter setup skips active Chapter 2 maps.

## Camera direction

**Use Chapter 2 as the model for the rest of the game.** Keep a stable view while the player steers. Choose the angle for each location, then change the shot when the player’s attention needs to move. The harbour street’s 32° pitch is one example. A handheld object and a van leaving the road need different amounts of space.

### Walking and orientation

These are the settings in the [Chapter 2 map builder](../../game/tools/build_paper.gd). Pitch is degrees looking down. FOV is the camera field of view in degrees. Distance is the camera radius in metres. Ahead is the signed world Z offset from Rook before the map limits are applied. Use them as starting points and test the whole route.

| Place | Pitch | FOV | Distance | Ahead | Composition |
| --- | ---: | ---: | ---: | ---: | --- |
| Marsh Road | 30° | 25° | 25.5 | -1.6 | Allow side travel and an early sightline to the van. |
| Holding pen | 30° | 25° | 24 | -1.6 | Show the bays, gate and clear path between them. |
| Kennels | 31° | 25° | 24 | -1.6 | Keep the washhouse and runs legible across the yard. |
| County Records and Kit’s home | 33° | 23.5° | 20 | -1.25 | Keep the counter or table in view. Give the larger room more lateral travel. |
| Feed room | 33° | 20° | 20 | -1.25 | Use tight travel limits so a single step barely shifts the room. |

Set both X and Z limits from the usable view at each end of the walk. Check the tallest foreground object from both directions. Rook, the follower and the next exit should remain easy to locate. Preserve the hilltop sky reveal where the climb earns it.

### Story shots

The [Chapter 2 cues](../../game/world/chapter_two.gd) select [cutaway sets](../../game/world/paper_stage.gd) at a 16 metre radius. Yaw is the signed turn around the vertical axis. Use a small turn to separate overlapping actors, show the far side of a barrier or leave room for movement. Keep the direction of travel consistent across the cut.

| Moment | Pitch | FOV | Yaw | Why the shot changes |
| --- | ---: | ---: | ---: | --- |
| Road and van departure | 23° | 23° | -13° | Show the driver, companions and space for the van to leave. |
| Kit opens the run | 21° | 16° | -4° | Keep the opening, W42 and the distance to safety in one view. |
| Blanket catches at the carrier | 22° | 13° | -4° | Tighten on the lip and paw while preserving the previous angle across both choices. |
| Light at the works gate | 17° | 17° | 0° | Raise the aim to the lit window. Give Kit’s wave a clear silhouette. |

For an ordinary conversation, frame the space between the speakers. Include the listener and leave look room. A useful first test is Rook and Kit on the quay at 22° pitch and 16.5° FOV. Let short exchanges play in the walking view when the action is already clear. Avoid recutting on every speaker change.

Use [CameraRig](../../game/world/camera_rig.gd) for a move on the map. The current `frame_story` eases in over 0.8 seconds and keeps focus on the action. `cut_story` lands immediately behind a transition. Both take aim, pitch and FOV. The signed yaw examples above use a separate camera. For a cutaway, keep the party’s saved position on the playable map, then restore the gameplay camera and remove the set. Use `release()` after moving the follow rig itself.

### Check the shot in play

- On the 640 by 360 dialogue grid, shade begins at y 180. Aim to keep feet above y 262. Check both portrait corners and the tallest choice menu. Move the aim or actors if a gesture disappears.
- Watch the approach, hold, contact, reaction and release at normal speed and on skip. Look for a focus jump, a floating foot, a flame slipping off a tail or a visible edge of the set.
- Check every branch that changes blocking. Revisit and reload. Where a fight interrupts the scene, test victory, loss and withdrawal where available. Respect the player’s Turn zoom setting.
- Compare Low and High. Keep paths, expressions and clues legible without optical effects. Check the [scene brief](../story/dialogue-and-text.md#copy-into-the-next-scene-brief) and capture the sequence with the [shot tools](../../tools/shots/README.md).

## Character animation throughout the game

Vic wants expressive overworld animation wherever it adds to the scene.
Plan the visible action when writing each encounter, including quiet
interactions, investigation, exploration and the moments after battle.
For each scene, ask what the player would expect to see if the text box
were hidden.

- Give the person listening a response. A witness can look down at their
  hands before answering. Wick can prick up at a knock before Rook turns.
- Show contact. Rook tries the old key, lifts the handle and tries again.
  Wick noses one coat pocket and then the other. Match sound to the frame
  where a hand, paw or object makes contact.
- Give important gestures a beginning, a readable hold and a way back to
  walking. Reuse the crouch for a clue, a greeting and an injury. Let the
  hands and the other character's reaction distinguish those moments.
- Let the place keep moving. An innkeeper folds a towel between customers.
  A dockhand takes up slack when the boat shifts. Give background actions
  long, irregular rests so they don't compete with the main conversation.
- Use stillness deliberately. At Ada's cottage, Wick searching the rooms
  makes the moment she stops in the doorway matter. Hold it for the player.
- Check at gameplay scale and in close shots. Anchor weight on planted
  feet, keep Wick's flame attached to her tail, and watch for shimmer.
  Test normal and rapid dialogue advance, repeat visits and changes of
  facing. Respect the player's reading speed and return control promptly.

Pip's [world pose sheet](../../art/reference/pip/poses.png) uses a larger
face and broader fin than his [painted design](../../art/reference/pip/brindlefin-c.png).
Read the poses from left to right as idle, show and hide. Each source
crop is 724 px square at x = 0, 720 or 1440. Reduce to 64 px square,
palette map and center on 96 px with the soles at row 87. Keep the
idle tail and feet registered in PhotoCraft across all three frames.
Check him next to Kit and Wick with `tools/shots/kit_and_pip.json`.

### Overworld story animations

The first harbour pass is playable. Compare Rook and Wick in the same place
on two occasions in `tools/shots/two_taps.json`.

1. Rook turns towards Wick, crouches, settles with one knee raised and taps
   twice. Match the hand contacts to the existing `two_taps` clip, 211 ms
   apart. Wick rests her chin on the knee. When the player advances the
   memory, she adds one paw, then the other.
2. After the chain knocks, Rook makes the same invitation. This time Wick
   rests only her chin. Hold the pose until the player advances.

Rook also crouches to inspect the pier boards and check on Wick after
a loss. Approaching Gull has a distinct seated silhouette. The boat
and plank retrieval use Gull's eight story poses. Review those scenes
with `tools/shots/acting.json` and `tools/shots/gull_retry.json`.

For future scenes, follow the same rules. Keep feet anchored and avoid a visible slide when characters
turn. Check both facing directions, fast text, skipped lines and the return
to walking. The player should never have to wait for a repeated gesture.
Use the approved sprites and the world art workflow.

## Look pass 3 rules (2026-12-11)

- Crisp, not hazy: no full-frame bloom (glow on lights only), faint distance
  fog, mist only low over the water. Vic found the soft version too soft.
- Motion moves in whole texels: wind sway, boat bob, cloud drift and sky
  parallax all snap to the 64 px per metre grid.
- Particles are Sol's frames on quads with hard alpha. They fade by an
  ordered dither in texels, never by soft alpha (shaders/fx.gdshader).
- The sky and far lighthouse sit on camera cards at world texel density
  (one sky texel is the size of a world texel on the crest). The sky shows
  from the top terrace; the camera pitch (32 degrees) is kept for the street.
- Normal maps come only from Sol's hand-painted height maps
  (tools/art/height_to_normal.py), at strength 2.
- Foreground pieces (posts, nets) stand in the water near the camera and
  are blurred by the tilt-shift, as in Octopath.
