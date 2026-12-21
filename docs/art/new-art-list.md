# New art list | 15 December 2026

Items 1 to 13 were completed on 16 December 2026 and item 14 on 21 December.
See the [history](../history.md) for the art sheets and in-game checks.
Nothing is open.

Before drawing, read `AGENTS.md` (Art) and `docs/art/hd2d-style-guide.md`.
World art follows the usual method: an image-generation reference first,
then reduce, palette-map and hand-clean in PhotoCraft. Colours come from
`art/palette/master_palette.txt`, with hard pixels at 64 texels per metre.
Compare every human or animal beside Rook in game. Busts are the exception:
smooth paintings with soft edges, matched to the existing busts (style
references: the Wick and Tinclaw busts, less detail rather than more).

Mark an item done here when it is in the game.

## 1. Lettie: defensive and fond (busts) | Done

- **Why:** her snapping and her one warm memory are carried by a neutral face.
- **Lines:** `inn.dlg` 100, 154 and 167 become `lettie(defensive)`, and 115
  becomes `lettie(fond)` ("start laughing before we got home").
- **Spec:** one sheet with both faces, aligned to `lettie_neutral.png`.
  Same crop, size and lighting. Save as `game/art/busts/lettie_defensive.png`
  and `lettie_fond.png`, then run `tools/dev.sh` so Godot imports them.

## 2. Puppy Wick: shy (bust) | Done

- **Why:** in the opening, young Rook talks to the puppy while she hides
  under Ada's table and while the laundry machines frighten her. Her
  neutral face stands in, but it reads calm rather than scared.
- **Lines:** `prologue/opening.dlg`, the `@listen puppy_wick neutral` tags in
  `d1_reach` ("Okay. Sorry."), `d4_machines` ("It's only the laundry.") and
  `d4_lean` ("I don't like it much either.") become `shy`.
- **Spec:** one face, aligned to `puppy_wick_neutral.png`. Same crop, size,
  lighting and collar. Ears back and low, head tucked, eyes up at Rook. Wary,
  not sad: she is about to trust Rook. Save as
  `game/art/busts/puppy_wick_shy.png`, then run `tools/dev.sh`.

## 3. Stone cottage fronts for the harbour terraces (facades) | Done

- **Why:** the terraces above the quay read as empty lawn. Vic wants houses
  there, and the only house fronts we have are the city's timber house and
  Ada's boarded cottage. Greyhallow needs its own.
- **Spec:** two or three one-storey fishermen's cottages on one sheet, each
  about 448 by 288 px (7 by 4.5 m, like `cottage_front.png`). Use whitewashed
  or grey stone, small deep windows, a door and a step, and some moss or wear.
  Each front needs a matching `_glow` image with its lit windows. Light most
  windows warm and leave one cottage dark. Keep them low, so the chapel stays
  in view from the quay.
- **Goes:** `game/art/world/facades/harbour_cottage_a.png` (and `_b`, `_c`),
  each with its `_glow`. The three fronts are on the upper terrace.

## 4. Hanging shop signs for the prologue street (props) | Done

- **Why:** the painted fascia boards read better now, but a real street hangs
  signs out on brackets, like the Drowned Lantern's.
- **Spec:** one sheet of three bracket signs, each about 96 by 80 px: a loaf
  for Alder's Bread, a cup for the café, and a folded paper for the
  newsagent. Paint them, weather them, and use few words or none.
- **Goes:** `game/art/world/props/sign_alder.png`, `sign_cafe.png` and
  `sign_news.png`.

## 5. Lived-in pieces (props) | Done

- **Why:** to give the terrace yards and the street signs of the people who
  live there.
- **Spec:** one sheet with:
  - a weathered bench, about 128 by 64 px
  - a small garden shed with a door, about 160 by 160 px
  - a vegetable patch or cold frame, about 160 by 64 px
  - a small moon, 32 by 32 px, that fits inside a window at true pixel size
    (the backdrop moon is too big for the flat's window)
- **Goes:** `game/art/world/props/bench.png`, `shed.png`, `veg_patch.png`,
  and `game/art/world/backdrops/moon_small.png`.

## 6. A harbour cat (world sprite) | Done

- **Why:** Vic asked for small animals. A cat on a wall or a doorstep makes
  the quay feel lived in.
- **Spec:** one sheet with a sitting idle (2 frames, tail flick), a walk cycle
  (4 frames, facing right), and a curled sleep pose. Size it against Wick: a
  cat is smaller. Use frame sizes like `world/chars/puppy_wick`.
- **Goes:** `game/art/world/chars/cat/`.

## 7. Gulls (world sprites) | Done

- **Why:** the terns fly overhead, but nothing lives on the quay itself.
- **Spec:** one sheet with a standing idle (2 frames), a peck (2 frames), and
  a take-off and flap (4 frames). They are small, like the boats' scale.
- **Goes:** `game/art/world/chars/gull_bird/`. Our friend `gull` is a
  creature, and this is the ordinary bird.

## 8. More faces (busts, later) | Done

Each speaker below has only one or two faces for a range of lines. Paint them
one sheet per person, aligned to their neutral, when there is spare quota.

- **Ferris:** stern.
- **Mr Dunmore:** confused.
- **Grace:** troubled.
- **The keeper:** fond.

The new expressions are in the marsh, prologue and funeral dialogue.

## Interiors (after everything above)

Vic, 15 December: leave the interiors for now and take these after the
items above. They come from comparing the rooms with Octopath's interiors.
The lighting and window views are done (4429a78, f5b99d1), so check new
pieces in the darker rooms, not against the old stills. Compare every room
at gameplay distance, with a lamp pool and a dark corner in frame.

## 9. Each building its own walls and floor (textures) | Done

- **Why:** the inn, cottage, bedroom, inn room and office all use the same
  wallpaper and the same plank floor, so they read as one room with the
  furniture moved. At this size the wallpaper's blotches look like damp
  stains, and the plank floor's repeating mark is louder than the people
  standing on it.
- **Spec:** one sheet of four seamless 128 by 128 textures at 64 texels per
  metre, mid values with no night shading (the lights do the darkening):
  - a quieter plank floor, lower in contrast than Rook's coat, with no
    repeating mark
  - whitewashed plaster with light wear, for the cottage
  - dark painted tongue-and-groove panelling, for the inn
  - plain painted boards with a dado line, for the weigh office
- **Goes:** `game/art/world/textures/planks_quiet.png`, `whitewash.png`,
  `inn_panelling.png` and `office_boards.png`, each with a height map in
  `game/art/world/heights/` for the normals. The shared room builder selects the finishes by map.

## 10. Clutter for the room edges (props) | Done

- **Why:** the rooms are sparse. The bottom right half of the inn is bare
  floor. Octopath fills the edges of a room with the things people keep, so
  it reads as lived in.
- **Spec:** one sheet of small upright sprites, sized against Rook:
  - two barrels and a sack, for the inn
  - a crate stack with a coil of rope, for the office
  - pans and a bunch of drying herbs that hang from a beam, for the cottage
  - a potted plant and a stool
  - a shelf of jars
- **Goes:** `game/art/world/props/room_barrel.png`, `room_sack.png`,
  `room_crates.png`, `room_pans.png`, `room_herbs.png`, `room_plant.png`,
  `room_stool.png` and `room_jars.png`.

## 11. A different kit for each room (props) | Done

- **Why:** every room has the same rug, armchair, oil lamp and wall clock.
- **Spec:** one sheet with a second version of each, so no two rooms
  repeat: a plain rag rug, a wooden settle or a ladder-back chair, a brass
  wall sconce with a candle, a hanging lantern for a beam, and a small
  mantel clock. Keep the lamp glass and flames light, so they glow like the
  current lamp.
- **Goes:** `game/art/world/props/rug_rag.png`, `settle.png`,
  `chair_ladder.png`, `sconce.png`, `lantern_hanging.png` and
  `clock_mantel.png`.

## 12. Chapel pews (textures) | Done

- **Why:** the pews are plain boxes, and from the camera they read as wooden
  steps.
- **Spec:** one sheet with a carved pew end, about 72 by 66 px, and a
  seamless pew-back strip, 128 by 34 px, with a moulded top rail. Dark oak
  to match the chapel. These go on the existing pew blocks, since a pew is
  about Rook's size.
- **Goes:** `game/art/world/textures/pew_end.png` and `pew_back.png`.

## 13. Soft edges for the marsh banks (texture and props) | Done

- **Why:** each grassy bank in the marsh is a flat slab with a straight,
  square side, so from the camera it reads as a raised tile, not ground
  that runs into the water. Octopath breaks those edges with mud, roots
  and turf that hangs over the waterline. The lamp pools (23b8611) now
  light the banks, which makes the hard edge easier to see.
- **Spec:** one sheet with:
  - a seamless bank side, 128 by 14 px (the banks stand 0.21 m high at
    64 texels per metre): wet mud and roots under a thin lip of turf,
    darker towards the water
  - four edge pieces to sit over the straight sides, each about 96 by
    40 px: a turf lip hanging over the water, a mud shelf with stones, a
    tangle of roots, and a slumped bit of bank
  - two outside corners, about 64 by 48 px, that round off a bank's
    square corners
  Mid values with no night shading, light from the upper left, matched to
  the existing marsh reeds and sedge.
- **Goes:** `game/art/world/textures/marsh_bank_side.png` (with a height map
  in `game/art/world/heights/`), and `game/art/world/props/bank_lip.png`,
  `bank_shelf.png`, `bank_roots.png`, `bank_slump.png` and
  `bank_corner_a.png` and `_b`. `build_marsh.gd` places the corners in
  `_surface` and the other pieces among the reeds in `_edge`.

## 14. Rook kneeling with the notebook (world sprite) | Done, 21 December 2026

- **Why:** at Grace's star on the marsh, Wick nudges the hand holding
  Rook's notebook and Rook moves it to the other hand so the free one can
  rest on her head. It sets up a later scene with Kit, where Rook closes
  the notebook. `pose_kneel` has no notebook, so for now the line reads
  "Wick leans into Rook's hand." (`marsh.dlg`, `staff_stay`).
- **Spec:** two frames that match `rook/pose_kneel.png` exactly (canvas,
  feet, hat, coat and the knee Wick rests against), with a small dark
  notebook, about 6 by 8 px at gameplay scale:
  - `pose_kneel_book`: the notebook open in the near hand, held low over
    the knee, other hand on the far knee
  - `pose_kneel_book_pass`: the notebook now in the far hand, the near hand
    resting where Wick's head goes in `pose_kneel`
  Compare beside `pose_kneel` and Wick's `pose_chin` in game. Image limits
  on Google are tight, so brief Neon tightly: one attempt.
- **Goes:** `game/art/world/chars/rook/pose_kneel_book.png` and
  `pose_kneel_book_pass.png`. Then in `staff_stay` use `@pose rook
  kneel_book` in place of `@pose rook kneel`, add `@pose rook kneel_book_pass`
  and a short `@beat` before the narration, and restore "Wick nudges Rook's
  wrist. The notebook changes hands." Check it with `tools/shoot.sh
  tools/shots/marsh.json` (the `pocket` still).
