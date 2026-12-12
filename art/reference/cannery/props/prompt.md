# Cannery props

The [reference sheet](sheet.png) came from built-in imagegen with transparency enabled. PhotoCraft cropped each prop, reduced it with Lanczos to three times world resolution and sampled to the final size with nearest neighbour. The sprites use the Dusk master palette without dithering and a hard alpha threshold of 128. PhotoCraft pencil cleanup clarified the labels, ironwork, gauge, page ruling, bookmark and drawer details. The ledger uses russet #9E6950 and dark leather shadows for the red binding within the master palette.

| Prop | Sheet origin | Crop | Final pixels |
| --- | --- | --- | --- |
| Gate | 26, 15 | 410 x 419 | 112 x 96 |
| Window | 486, 117 | 451 x 272 | 96 x 64 |
| Pulley | 1058, 17 | 196 x 425 | 44 x 58 |
| Tins | 1335, 121 | 419 x 277 | 48 x 36 |
| Boiler | 31, 451 | 368 x 423 | 84 x 100 |
| Desk | 449, 480 | 507 x 361 | 104 x 54 |
| Ledger | 989, 535 | 350 x 270 | 32 x 20 |
| Cabinet | 1401, 476 | 334 x 390 | 56 x 78 |

PhotoCraft stretched the desk crop's top surface from rows 80 through 148 to rows 0 through 148 before reduction. On the [finished desk](../../../../game/art/world/props/cannery_desk.png), the top occupies rows 0 through 21 and the front lip starts at row 22. The [ledger](../../../../game/art/world/props/cannery_ledger.png) fits with its upper left corner at (36, 1) measured from the upper left of the desk. Its centre is (52, 11), 43 pixels above the desk base.

The [window emission map](../../../../game/art/world/props/cannery_window_glow.png) retains the finished glass colours #BF815A, #EEA964, #F8C786 and #F5D4AC at their original positions. Iron, grime and empty pixels map to opaque black.

## Generation prompt

```text
Use case: stylized-concept
One single landscape 2:1 production pixel art reference sheet for Dusk, a grounded HD-2D mystery RPG in a Victorian coastal fish packing works. Exactly EIGHT separate cutout props in a strict 4 column by 2 row grid with clear transparent gutters. Genuine transparent background. Every object entirely visible, centered in its own square cell with narrow clear margin. No captions, no grid lines, no scenery, floor, external shadows or glows. No people, signs, numbers or readable text.
Beautiful authentic low-resolution 16-bit sprite art, visibly chunky square pixel steps, clean ink-indigo #171D2C contours, bold clusters of 2 to 6 pixels, 3 to 4 flat values per material. Atmospheric salt and steam wear expressed as a few large shapes, no noise, gradients or dithering. Mid-light local colours, illumination upper left. Restrained colour harmony of slate blues, sea-teal iron #314655 #5F7880, dusty lavender grey #9C9297, russet wood #6D5960 #9E6950 #C79E84, tarnished brass, warm linen #F3E5CC. No pure white or black. All objects perfectly STRAIGHT ON, front elevation, level, no angle or side faces, orthographic. Slight view of horizontal tops on furniture and cans.
TOP row, left to right:
1. Nearly square 112x96 SHUT heavy sliding industrial iron gate, two solid weathered blue-teal steel leaves touching at center, matching riveted diagonal braces, little patches of red rust, two brass handles and exposed overhead roller track. No masonry, bars or gaps.
2. Wide 96x64 rectangular factory window. Grimy warm amber glass, five columns of three large panes of muted honey and apricot with streaks of soot, one conspicuously bent slender iron mullion. Dark blue steel frame and narrow sill. No surrounding wall.
3. Tall 44x58 HOOKLESS suspended Victorian cargo pulley block. Thick rope loop at top, wood cheeks, large single brass sheave, axle and rope. Bottom rounded and completely hookless.
4. Compact pyramid stack of six squat oval sardine tins, 48x36, silver-grey rolled rims, faded red and cream paper labels with tiny dark blue fish silhouettes, no lettering.
BOTTOM row, left to right:
1. Tall 84x100 cylindrical industrial steam boiler on short feet, curved rust copper pipes on sides, sea-teal steel body with rivet bands, one bold cream round pressure gauge with needle and iron firebox hatch. No steam.
2. Wide low 104x54 Victorian wooden office desk with twin drawer pedestals, brass pulls and open knee space. Elevated front view so a broad bare tabletop occupies the upper 40 percent of the height. A few loose cream papers at far LEFT end only. Keep middle completely empty. No ledger, lamp, book, inkpot or chair.
3. One 32x20 open red leather ledger lying flat, viewed directly from ABOVE, spine vertical, cream lined pages with a folded paper bookmark peeking out at top right. Large chunky pixels and very simple marks, distinct oxblood red border, no other props.
4. Tall 56x78 old warm oak filing cabinet with open pigeonholes above, a few folded envelopes peeking out, two columns of shallow file drawers below with tarnished brass label pulls.
```
