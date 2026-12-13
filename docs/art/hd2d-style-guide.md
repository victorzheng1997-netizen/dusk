# Dusk HD-2D style guide

How Dusk's 2.5D world is drawn and built, from what Square Enix has said about Octopath Traveler and Triangle Strategy, plus what we learned building the harbour. Every art brief for the world should point here.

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

**Method (Vic's rule)**
- Sprites are never plotted from code. Sol paints image-generation references first, then reduces, palette-maps and hand-cleans them. Scripts may only downscale, palette-map, assemble sheets and check.
- Key designs (characters, creatures) need Vic's pick before they are turned into game frames.
- Check art with: python3 tools/art/check_world_art.py --root game/art/world --palette art/palette/master_palette.txt --require all

**Dialogue busts are painted**
- Vic approved smooth, full-colour paintings for the large dialogue portraits
  in `game/art/busts`. They do not follow the pixel grid, hard alpha or the
  master palette. Everything in the world still does.
- Match the balanced brushwork of Ada and both ages of Rook (option C).
  See the [approved portrait direction and workflow](../../art/reference/portraits/busts.md).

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

For a working example, see [the two taps on the quay](../superpowers/plans/2026-12-11-dusk-hd2d-slice.md#overworld-story-animations).

Pip's [world pose sheet](../../art/reference/pip/poses.png) uses a larger
face and broader fin than his [painted design](../../art/reference/pip/brindlefin-c.png).
Read the poses from left to right as idle, show and hide. Each source
crop is 724 px square at x = 0, 720 or 1440. Reduce to 64 px square,
palette map and center on 96 px with the soles at row 87. Keep the
idle tail and feet registered in PhotoCraft across all three frames.
Check him next to Kit and Wick with `tools/shots/kit_and_pip.json`.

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
