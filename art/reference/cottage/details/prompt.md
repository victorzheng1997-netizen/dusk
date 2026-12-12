# Ada's cottage details

Built-in imagegen produced the [transparent reference sheet](props.png). The floor textiles use a direct overhead view. The three upright props face forward. The sizes assume 32 texels per metre.

PhotoCraft cropped each object and reduced it with Lanczos to the sampling size below. A nearest-neighbour pass took the larger samples to game size. Each prop uses a subset of the master palette with no dithering and an alpha threshold of 128. The madder wool uses the same rust shades as the quilt. PhotoCraft pencil cleanup restored the fringe, medallion stitches, bound straw edges, wool, clock markings and crossed laces. A transparent gap separates the two boots.

| Prop | Crop origin (x, y) | Crop size | Sampling size | Game size |
| --- | --- | --- | --- | --- |
| [rug](../../../../game/art/world/props/cottage_rug.png) | 20, 181 | 865 x 559 | 560 x 360 | 112 x 72 |
| [mat](../../../../game/art/world/props/cottage_mat.png) | 125, 897 | 595 x 315 | 56 x 32 | 56 x 32 |
| [basket](../../../../game/art/world/props/cottage_basket.png) | 900, 609 | 335 x 275 | 120 x 72 | 40 x 24 |
| [clock](../../../../game/art/world/props/cottage_clock.png) | 913, 46 | 318 x 522 | 84 x 126 | 28 x 42 |
| [boots](../../../../game/art/world/props/cottage_boots.png) | 872, 959 | 319 x 246 | 72 x 48 | 24 x 16 |

## Prompt

```text
Use case: stylized-concept
Asset type: ONE square transparent pixel art atlas for Dusk, a detective RPG in a Victorian fishing village. Exactly five separate cottage props, on an empty fully TRANSPARENT canvas. Match exquisite hand-placed low resolution pixel art, visibly chunky square pixel clusters, crisp dark indigo contours, flat 3-tone shading, midlight colors, restrained upper left highlights. No cast shadows, floor, scenery, grid, labels, lettering, gradients or blur. Clear transparent gutters around every item, entire silhouettes visible, nothing touching or overlapping between groups.
LEFT upper two thirds: one large perfectly rectangular traditional wool RUG, width 1.56 times height, EXACTLY overhead flat plan, absolutely no perspective. Faded deep petrol teal field, broad stepped madder rust central diamond medallion and two smaller flanking diamonds, warm ivory star motifs, simple repeating border in madder rust, teal and oatmeal, short uneven cream fringe along left and right edges only. Softened by decades of wear, a few subtle flat worn patches. Bold spacious design legible at 112x72, no tiny detail or busy textures.
LEFT bottom row: one smaller golden wheat straw rectangular DOORMAT, width 1.75 times height, EXACTLY overhead, square corners. Thick plaited straw with bold dark petrol stripe near each short end, bound edges, readable at 56x32.
RIGHT column, three objects stacked vertically with wide empty space between them. These three in perfectly straight-on front elevation.
Top right: an old chestnut wooden hanging pendulum WALL CLOCK, width two thirds its height. Stepped crown, broad round ivory face with dark hour marks and bold hands at ten past ten, brass bezel, short glazed lower case showing a single bright swinging brass disc. Bold and simple at 28x42 pixels.
Middle right: a squat honey wicker KNITTING BASKET, wide oval front profile, no handle, large ball of madder red wool, smaller ball of cream wool, two short knitting needles, a little red knit draped over one edge. Width 1.67 times its height. Readable at 40x24.
Bottom right: one PAIR of worn brown lace up leather work BOOTS standing side by side facing viewer, slightly splayed scuffed toes, thick dark soles, empty cuffs. Tiny, iconic, 24x16 pixels for the whole pair.
All five harmonious, homely, well used. No isometric angles.
```
