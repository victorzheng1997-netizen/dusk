# New art list | 15 December 2026

Art Dusk needs next, for Neon or Astra when their image limits reset
(Google's resets around 19 December). Google's limits are low, so each
numbered item is one image: put several pieces on one sheet and make one
attempt. The list is in priority order. Take the top item that is still open.

Before drawing, read `AGENTS.md` (Art) and `docs/art/hd2d-style-guide.md`.
World art follows the usual method: an image-generation reference first,
then reduce, palette-map and hand-clean in PhotoCraft. Colours come from
`art/palette/master_palette.txt`, with hard pixels at 64 texels per metre.
Compare every human or animal beside Rook in game. Busts are the exception:
smooth paintings with soft edges, matched to the existing busts (style
references: the Wick and Tinclaw busts, less detail rather than more).

Mark an item done here when it is in the game.

## 1. Lettie: defensive and fond (busts)

- **Why:** her snapping and her one warm memory are carried by a neutral face.
- **Lines:** `inn.dlg` 100, 154 and 167 become `lettie(defensive)`, and 115
  becomes `lettie(fond)` ("start laughing before we got home").
- **Spec:** one sheet with both faces, aligned to `lettie_neutral.png`.
  Same crop, size and lighting. Save as `game/art/busts/lettie_defensive.png`
  and `lettie_fond.png`, then run `tools/dev.sh` so Godot imports them.

## 2. Puppy Wick: shy (bust)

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

## 3. Stone cottage fronts for the harbour terraces (facades)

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
  each with its `_glow`. Claude blocks out the houses with stand-in fronts
  first, then swaps these in.

## 4. Hanging shop signs for the prologue street (props)

- **Why:** the painted fascia boards read better now, but a real street hangs
  signs out on brackets, like the Drowned Lantern's.
- **Spec:** one sheet of three bracket signs, each about 96 by 80 px: a loaf
  for Alder's Bread, a cup for the café, and a folded paper for the
  newsagent. Paint them, weather them, and use few words or none.
- **Goes:** `game/art/world/props/sign_alder.png`, `sign_cafe.png` and
  `sign_news.png`.

## 5. Lived-in pieces (props)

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

## 6. A harbour cat (world sprite)

- **Why:** Vic asked for small animals. A cat on a wall or a doorstep makes
  the quay feel lived in.
- **Spec:** one sheet with a sitting idle (2 frames, tail flick), a walk cycle
  (4 frames, facing right), and a curled sleep pose. Size it against Wick: a
  cat is smaller. Use frame sizes like `world/chars/puppy_wick`.
- **Goes:** `game/art/world/chars/cat/`.

## 7. Gulls (world sprites)

- **Why:** the terns fly overhead, but nothing lives on the quay itself.
- **Spec:** one sheet with a standing idle (2 frames), a peck (2 frames), and
  a take-off and flap (4 frames). They are small, like the boats' scale.
- **Goes:** `game/art/world/chars/gull_bird/`. Our friend `gull` is a
  creature, and this is the ordinary bird.

## 8. More faces (busts, later)

Each speaker below has only one or two faces for a range of lines. Paint them
one sheet per person, aligned to their neutral, when there is spare quota.

- **Ferris:** stern.
- **Mr Dunmore:** confused.
- **Grace:** troubled.
- **The keeper:** fond.

Claude retags the lines once each face is in.
