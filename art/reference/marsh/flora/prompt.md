# Marsh flora and waterline props

[Original transparent sheet](sheet.png) from Codex built-in image generation. PhotoCraft handled cropping, Lanczos reduction, levels, colour balance and pencil cleanup. Palette mapping used subsets of the Dusk master palette without dithering. The last column gives the alpha threshold before cleanup.

| Prop | Source x, y | Crop width x height | Final width x height | Alpha |
| --- | --- | --- | --- | --- |
| marsh_reed_a | 16, 11 | 278 x 348 | 48 x 65 | 88 |
| marsh_reed_b | 338, 30 | 395 x 324 | 48 x 50 | 90 |
| marsh_sedge | 738, 149 | 418 x 206 | 40 x 25 | 110 |
| marsh_lilies | 1191, 67 | 315 x 281 | 48 x 40 | 128 |
| marsh_skiff | 628, 745 | 688 x 233 | 120 x 48 | 128 |
| marsh_marker | 1361, 393 | 166 x 594 | 24 x 76 | 128 |
| marsh_willow | 6, 382 | 695 x 624 | 154 x 170 | 110 |

The willow crop excludes the skiff bow from x 606 and y 741 onward. The lilies face directly up for a flat ground quad. The other props stand upright. Pencil cleanup brought out stems, plumes, sedge blades, the lily centre, tide marks and feather, rope, damaged planks and root contours.

## Generation prompt

Create a single landscape-format transparent PNG reference atlas for Dusk, an original atmospheric coastal mystery RPG. Precisely SEVEN separate isolated environmental sprites, composed in two loose horizontal rows. No letters, numbers, words, labels, framing, panel lines or grid. Leave clear transparent gutters between all items, transparent holes between branches and leaves, full uncut silhouettes, nothing touching the edges. Absolutely no scenery, ground, shadows cast onto ground, mist, water surface, ripples or reflections. Each is a complete reusable cutout.
Art direction: hand-drawn Japanese 32-bit era pixel art at a consistent scale. Chunky stepped clusters of square pixels, fine purposeful detail, crisp midnight ink outlines and deep blue-black interior crevices contrasted with luminous muted midtones and a few light edges facing the upper left. Dry brush-like texture built of tight pixel clusters. Quiet, windswept, late autumn, convincing natural proportions. Muted lichen and moss olive, silvery blue-green, smoky slate, mauve-brown weathered timber, small tawny and ivory accents. Clear daylight, no atmospheric wash. No soft painting, gradients, noise, stickers or cartoon cuteness. Upright objects viewed from the front with a modest view of their tops.
TOP ROW occupies upper 38 percent of sheet, four botanical icons evenly spaced from left to right:
1. One dense tall clump of mature marsh cattails, four distinct chunky umber cigar seed heads of varying heights on upright stems, long broad olive sword leaves curling out of a narrow dark wet base. Height 1.35 times width.
2. One very different loose windswept clump of common reeds with three fat feathery golden ochre plumes bending right in the wind above dark arching grass blades, roughly square silhouette.
3. One squat wide tuft of green sedge with arched thick blades springing out of the same dark centre, straw tips. Width 1.6 times height.
4. Uniquely this one is directly overhead plan view. A compact overlapping raft of five or six round, notched green lily pads, one prominent single ivory water lily blossom with golden heart. Nearly circular composition. No water.
BOTTOM ROW occupies lower 58 percent, three more items from left to right:
5. At left, taking 42 percent of canvas width, a whole grand old windswept weeping willow slightly taller than wide. A muscular gnarled forked trunk with twisting silver ridges and exposed flaring roots, dark hollow, bent right under the wind. Broad asymmetrical crown of layered silvery sage and smoky teal foliage draping down in long distinct swaying tassels. Gaps reveal angular dark spreading boughs. All the way from crown down to bare roots with no ground.
6. At centre right a decayed half-sunken empty wooden skiff shown broadside in slight three-quarter top view with the high pointed bow at left. Width 2.5 times height. Broken planks, missing boards, ribs exposed, worn ochre edges, rope loop on bow, green moss. The low stern disappears into a flat horizontal cutoff at the waterline. No surrounding water.
7. At far right a single tall slender weathered timber tide gauge stake with alternating faded brick-red and ivory painted bands, dark notch marks, rope tied near the top trapping a single curved ivory gull feather pointing up and right. Height three times width including feather. Flat base.
Ensure the willow, boat and post are distinct and separated. All seven objects fully visible against actual transparent alpha.
