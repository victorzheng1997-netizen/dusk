# Ada's cottage props

Built-in imagegen produced [the transparent reference sheet](props.png). The portrait references were [Rook](../../../game/art/portraits/rook/rook_neutral.png) and [Wick](../../../game/art/portraits/wick/wick_happy.png). The small photo shows the two before leaving Greyhallow.

PhotoCraft cropped the sheet and reduced the chair and bed directly with Lanczos. The other crops went to three times their final dimensions with Lanczos, then to game size with nearest sampling. Each uses a subset of the master palette without dithering and an alpha threshold of 128. PhotoCraft pencil cleanup picked out the coat pockets, lamp flame, crockery, faces, handwriting and worn edges.

| Prop | Crop origin (x, y) | Crop size | Game size |
| --- | --- | --- | --- |
| [dresser](../../../game/art/world/props/cottage_dresser.png) | 49, 31 | 429 x 496 | 80 x 72 |
| [coat](../../../game/art/world/props/cottage_coat.png) | 520, 27 | 230 x 511 | 32 x 52 |
| [window](../../../game/art/world/props/cottage_window.png) | 790, 69 | 419 x 406 | 56 x 56 |
| [chair](../../../game/art/world/props/cottage_chair.png) | 28, 565 | 393 x 372 | 48 x 44 |
| [bed](../../../game/art/world/props/cottage_bed.png) | 469, 561 | 730 x 377 | 80 x 48 |
| [lamp](../../../game/art/world/props/cottage_lamp.png) | 38, 965 | 108 x 267 | 16 x 24 |
| [kettle](../../../game/art/world/props/cottage_kettle.png) | 169, 1025 | 259 x 181 | 32 x 16 |
| [books](../../../game/art/world/props/cottage_books.png) | 457, 1041 | 227 x 164 | 32 x 16 |
| [photo](../../../game/art/world/props/cottage_photo.png) | 719, 1024 | 246 x 184 | 24 x 20 |
| [note](../../../game/art/world/props/cottage_note.png) | 1005, 1009 | 228 x 217 | 16 x 12 |

## Prompt

```text
Create ONE beautiful production pixel art sprite atlas for Dusk, an original atmospheric Victorian fishing village mystery RPG. A single coordinated collection of ten isolated cottage objects on a TRUE TRANSPARENT background, square sheet. An English headland cottage, beloved things used daily for decades. Think handmade, intimate, understated. Pixel illustration with large, clearly visible square pixels, readable small silhouettes, dark inky indigo contour 1 logical pixel thick, 3 to 4 flat, decisive shades per material. Restrained weathered honey chestnut, blue slate, dusty teal, old brass, faded cinnamon and warm linen. Upper left highlights. No dark filter. Bright midtones. Flat orthographic front elevations. NO isometric, no perspective. No shadows outside objects, no floor, no wall, no tiles, no lettering or grid. Every object entirely visible with generous EMPTY TRANSPARENT GUTTERS on all sides. No overlap between groups. Three distinct horizontal rows.
TOP ROW, three objects from left to right:
1. Wide English pine kitchen dresser (width 1.12 times height), warm worn polished wood, broad crown rail, two open shelves displaying a few large ivory plates with blue rims, blue striped jug, stacked bowls and cups, below a worktop two drawers with brass knobs and two panelled cupboard doors, bun feet. Front view.
2. One long old brown wool coat hanging limply from a single visible round wooden peg, folded collar, brass buttons, two big slightly sagging patch pockets and one mended elbow, no person. Narrow, tall.
3. Square cottage window, cool soft blue moon through dark diamond leaded panes, parted rust gold curtains tied back with cords, full wooden sill, viewed from indoors. Moonlit sea within glass.
MIDDLE ROW, two objects:
4. On left a plump worn dusty petrol teal upholstered armchair, rolled arms, little turned feet, sagging cushion, cream lace cloth over top of back, small rust patch on one arm, straight-on. Nearly square.
5. On right a single wooden bed EXACT side profile, wide, head at left and foot at right, turned posts, one ivory pillow, lovely thick draping hand sewn patchwork quilt in large teal, terracotta and cream diamonds, 5:3 silhouette, entire bed visible.
BOTTOM ROW, five separated groups of SMALL objects evenly spaced from left to right:
6. Lit Victorian BRASS TABLE OIL LAMP, clear tall glass chimney with bright butter yellow flame, amber reservoir, brass foot, no halo.
7. One squat cream and blue teapot together with TWO little mugs, all on one baseline. No tray.
8. A short uneven horizontal stack of THREE beautiful old cloth bound books, gilt bands, teal and russet spines.
9. One small horizontal rectangular wooden photo frame seen straight on. Inside, sepia close-up of two faces nestling cheek to cheek. Gender-neutral Rook aged eighteen with tousled short dark hair on left, their floppy-eared dark puppy Wick with pale muzzle on right. The supplied portraits are appearance references ONLY for this tiny old photograph, show them younger, hatless. No other people or dogs.
10. Two loose overlapping cream handwritten note pages, lying at a slight angle, dark scribble lines, folded corner. No pen. No readable words.
Keep everything bold and clear for reduction to tiny game scale. Exactly ten separate sprites.
```
