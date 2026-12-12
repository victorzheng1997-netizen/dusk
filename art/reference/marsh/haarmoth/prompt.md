# Haarmoth A

Vic chose the upper left of the [marsh casting sheet](../cast/choices.png). [The original casting prompt](../cast/prompt.md) covers the painted reference. [Portrait source](portrait.png) is the upper left 627 by 627 square, with the A removed using PhotoCraft content-aware fill. The neutral portrait uses the original painting reduced to 160 by 160 and mapped to the master palette.

Built-in imagegen used the casting sheet as the reference for [the pose sheet](poses.png). The table gives PhotoCraft crops from the upper left, reduced sizes before mounting, and placement on each 64 by 64 canvas. Coordinates start at zero.

| Pose | Crop x, y, width, height | Reduced size | Paste x, y |
| --- | --- | --- | --- |
| idle | 40, 33, 348, 390 | 42 by 44 | 10, 16 |
| breathe | 464, 95, 407, 332 | 47 by 41 | 11, 19 |
| windup | 980, 21, 270, 399 | 42 by 53 | 11, 7 |
| attack | 1339, 137, 412, 204 | 47 by 24 | 9, 36 |
| cast | 16, 483, 414, 380 | 47 by 44 | 8, 16 |
| guard | 524, 497, 274, 346 | 42 by 46 | 11, 14 |
| hurt | 913, 468, 347, 375 | 43 by 45 | 10, 15 |
| faint | 1297, 669, 462, 169 | 47 by 18 | 8, 44 |

The faint crop uses a PhotoCraft angle of -3 degrees to bring the head down to the ground. All poses end on row 59. Nearest-neighbour reduction and master palette mapping keep the pale edging and dark outlines. PhotoCraft cleanup included the eye highlights, the smaller amber wing marks and the closed eye in faint. Idle supplies the head and thorax for breathe. Both keep the eye glint at (46, 29) while the wings change position.

## Pose sheet prompt

```text
Use case: identity-preserve. Create one wide 2:1 production pixel-art pose sheet of ONLY the UPPER LEFT creature A in the reference. Ignore all other cells, no labels. The same original wild luna moth, Haarmoth, exactly eight times in an evenly spaced grid of four columns and two rows. Transparent alpha, no lines, no text, no shadows, no particles or scenery. Each pose isolated and fully visible with generous margins in its own square. All eight face RIGHT as in A. Match A's pale dusty seafoam wings edged with scalloped ivory, one small amber lantern marking with gold centre on each forewing, long flowing pair of tapering curl-tipped swallowtail ribbons from hindwings, short fluffy ivory body and pearl ruff, dark glossy eye with spark, and twin feathery antennae. Three-quarter side view, head on right. Same anatomy, proportions and scale in every cel.
Extremely low-resolution classic RPG battle pixel sprites designed for 45 pixels across, CLEAR BIG CHUNKY SQUARE PIXELS, crisp stepped indigo dark outline, large clean flat colour clusters, simple two-tone teal-grey shading, bright cream trim lit from upper left. No gradients, no dithering, no painterly texture. Make the ribbons thick and readable even at tiny scale.
Top row left to right:
1. Hover upstroke in reference A pose, tall wings spread UP high above head, ribbons stream curling below left.
2. Hover downstroke, SAME head and body position as first, both wings swept DOWN below head and extended wide like a butterfly, ribbons stream curling below left to same depth.
3. Windup, leaning back coiled, wings swept straight up tight together, curling tails forward.
4. Attack, flying fast horizontally to right, head thrust forward, wings swept sharply backwards, ribbons trail left.
Bottom row left to right:
1. Cast, rearing up facing right, both wings opened wide displaying bright amber lantern spots, ribbons unfurled.
2. Guard, folded wings wrapped down over body like a shield, one eye peeking out right, tails curled under.
3. Hurt, knocked backwards left, recoiling with face up to right, eye squeezed closed and wings flung askew, ribbons tossed forward.
4. Fainted on ground, completely flat horizontal pose, wings crumpled low over back, ribbons lying along ground to left, face resting down to right, eye closed, drooping antennae.
Keep each complete moth inside its own cell, no clipping, no overlap.
```

## Original casting prompt

```text
Make a square casting sheet, four refined painted dialogue portraits for the original sombre coastal mystery RPG Greyhallow. Match the three supplied references' textured palette knife portraits and blue-black plain #1B1E2F background. Two by two equal cells, no dividing lines or decoration. Only text is a small gold A or B in TOP LEFT corner of each cell. Row one two very different creature designs for Haarmoth, a ghostly wild moth that guides lost people out of a foggy salt marsh. Full body airborne in three-quarter view facing right, wings uncropped, dark expressive eyes, tiny feet, distinctive readable silhouette. A pale seafoam and ivory luna moth with long streaming swallowtail ribbons, fluffy pearl ruff, two small warm amber lantern marks on wings. B rounded deep indigo and rust chunky silkmoth with glowing gold eyespots like two little lighthouse beams on wings, comb antennae and fluffy collar. No accessories. Bottom row two head and upper chest painted portraits facing right of a second adult male cannery dockworker on gate duty for Coyle, tired and nervous, underpaid, a different man from the flat cap in the reference. A a tall wiry red-haired freckled man of 30 with ginger sideburns, faded yellow wool watch cap, thick blue pea coat and striped gansey. B a stocky brown-skinned man of 35 with close-cropped curls, stubble, a nick through one brow, dark teal work jacket with a rust collar and brass poppers. Moody late dusk lighting, warm edge, real faces, unified painterly style with genuine economy of mark. Must be a four equal cell sheet: A B across top row, A B across bottom.

```
