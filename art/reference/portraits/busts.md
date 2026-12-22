# Large dialogue portraits

## Approved direction C

Use [Rook's balanced paintings](rook-study/balanced/) and Ada as the
benchmarks for human portraits. Keep the broad shapes and soft edges of
the original Rook. Add small highlights on the eyelids, hair and collar
and subtle shifts of warmth across the cheek. At eighteen Rook wears a
rust jacket and cream jumper. Nine years later the hat shades the eyes.

The [portrait study](rook-study/index.html) keeps A (detailed) and B
(original) for comparison. Pike's softer study is an alternate only.

Build the face with broad strokes of warm light and cool shadow. Put the
sharpest accents around the eyes, brows and mouth. Keep the shapes that
identify each person, like Pike's moustache and the sag under his eyes.
Let a few strokes suggest the wear on his cap and coat. Leave enough quiet
space around the face for a small change in expression to read.

Compare each mood beside Rook at 204 units speaking and 156 listening.
Switch moods in place to catch shifts in head size, gaze or costume.
Check the silhouette on both light and dark scenes after masking in PhotoCraft.

## Option C sources

For Kit at 22 and Pip, use the [cottage sheets](../pip/portraits/).
Split into 887 px squares in PhotoCraft. For Kit, crop each half to
895 px square at y = -8, with x = 0 on the left and x = -39 on the right
to keep the toggle still. For Pip, flip each half horizontally and crop
973 px square at (-43, -86). Resize to 640 square with Lanczos. Pip's
button is visible in neutral and tucked away in sly. His lines describe
what he does and have no voice or nameplate.

The original [cast sheets](cast-c/) include Kit's earlier design. Each
sheet is named after its left portrait. In PhotoCraft, crop the left
and right squares separately and resize each to 640 x 640 with Lanczos.
Keep the alpha and the painted orientation. Haarmoth, shy puppy Wick, stern Ferris, confused Dunmore, troubled Grace and fond Tobias are single squares.
Check Wick's ribbon and the lettering on her tag at both dialogue sizes.

| Left | Right |
| --- | --- |
| bryony_neutral | bryony_wary |
| drownbell_neutral | tinclaw_neutral |
| ferris_neutral | ferris_weary |
| grace_neutral | grace_soft |
| gull_wary | gull_trusting |
| harrow_neutral | harrow_solemn |
| keeper_neutral | keeper_grim |
| kit_neutral | kit_worried |
| lad_sneer | lad_rattled |
| lettie_neutral | lettie_shaken |
| lettie_defensive | lettie_fond |
| pike_neutral | pike_afraid |
| puppy_wick_neutral | puppy_wick_happy |
| wick_alert | wick_growl |
| wick_neutral | wick_happy |
| wick_sad | wick_uneasy |

For Lettie’s defensive and fond expressions, split the sheet into 887 px squares in PhotoCraft. Crop each half to 936 by 887 at (-29, 0) and resample to 640 square with Lanczos.

## Rook, Ada and earlier painting references

| Who | Source |
| --- | --- |
| Rook at both ages | `art/reference/portraits/rook-study/balanced/` |
| Ada | A on the sheets in `art/reference/prologue/portraits/` |
| Wick | `art/portraits/wick/` |
| Wick at eight weeks | `art/reference/prologue/portraits/puppy-wick-portrait-source.png`, painted by Neon |
| Gull, the lad, Tobias | `art/gull/`, `art/lad/`, `art/tobias/` |
| Kit | `art/reference/kit/` |
| Bryony, Lettie | `art/reference/inn/` |
| Harrow, Grace | `art/reference/funeral/`. Harrow neutral is A on `cast/choices.png` |
| Ferris, Haarmoth, Tinclaw | `art/reference/marsh/`. Ferris neutral is bottom left on `cast/choices.png` |
| Pike, Drownbell | `art/reference/cannery/` |
| Clover | A on [clover_ab.png](clover_ab.png), with its [prompt](clover_ab.md) |
| Tug, Reedveil, Roseshore, Maplebur | [companions](companions/README.md), one painting each |

## Creatures

Vic, 14 December: the first Sootmouse, Cindermoor and Steamussel looked "too AI, too detailed". They copied the finish of the [design sheets](../creatures/), which are glossy and paint every hair. Take only the shape from those.

- Match Wick, Tinclaw and Cindermoor. Give the generator those busts as its only style references.
- A few big shapes, matte, three or four tones a surface. Fur and spines in large clumps. Detail only around the face.
- No single hairs, gloss, veins, speckle, outlines or sparkly eyes. Muted colour, with one clear glow if the creature has fire.

## Adding one

1. Paint a square bust facing screen right on a flat dark background, 1024 px
   or larger, with the shoulders running off the bottom edge. Keep the body
   in the same place in every mood.
2. Select the background in PhotoCraft with the Magic Wand at tolerance 8
   (5 for dark hair), or use Select Subject. Smooth by 1, contract by 1,
   feather by 0.5 to 0.8, then mask.
3. Flip it to face left, unless it is Rook. Turn any lettering back the right
   way, such as the name on Wick's tag.
4. Resize to 640 x 640 and save as `game/art/busts/<speaker>_<mood>.png`.

## Expression pass

The [expression sheets](expressions/) use the Option C neutral portraits as
references. Read the mood names left to right after the speaker ID.
For example, `kit_delighted_sheepish.png` gives Kit's greeting and the
moment the rehearsed condolence slips away. A single mood is a square.
Use equal square halves on paired sheets and keep the bottom edge fixed.

For adult Rook, split the 887 px squares first, then use these PhotoCraft
crop rectangles before resizing to 640 square. The extra transparent
space above the hat keeps the brim level with the original portrait.

| Pair | x | y | Width | Height |
| --- | ---: | ---: | ---: | ---: |
| shocked, angry | -4 | -75 | 979 | 962 |
| warm, grieving | 10 | -57 | 965 | 944 |
| thinking, concerned | 10 | -37 | 947 | 924 |

For Croft and Sam, split each transparent sheet into 887 px squares in
PhotoCraft. Keep the painted leftward orientation and alpha. Crop each
half using its own (x, y, width, height), then resize to 640 square with Lanczos.

| Sheet | Left crop | Right crop |
| --- | --- | --- |
| [Croft, shaken and relieved](expressions/croft_shaken_relieved.png) | (-7, -18, 909, 900) | (-7, -18, 909, 900) |
| [Sam, uneasy and ashamed](expressions/sam_uneasy_ashamed.png) | (-11, -34, 914, 911) | (-9, -23, 914, 894) |

Use `speaker(mood)` on the line that changes the feeling. Check the
listener too, since that expression can remain visible during a reply.
Puppy Wick reacts silently through `show_listener` in the prologue.
A portrait change needs no extra pause. Reserve body movement for an
action the other character could notice, such as withdrawing a hand.

## Quay and council expressions

Lane and Mrs Vale now face left. In PhotoCraft, mirror the original neutrals
once, defringe by 3 px and contract the hair mask by 2 px with a 0.8 px feather.
Tone down the pale outer hair tips with a feathered Curves selection,
leaving the interior streaks intact. Use the same corrected Lane neutral
under both face masks.

The paired sources have 887 px halves. The singles are 1254 px square.
Measure each square crop from its own half in (x, y, side) pixels, then
resize to 640 square with Lanczos. Blend the painted expressions over the
neutral with a clipped face mask. Feather it by 18 px, or 10 px for the
driver. Keep the nose between selections for wary. Include the full brow,
nose and mouth in one mask for troubled. Keep the
neutral hair, pencils, clothes and silhouette. Soften the outer 4 px of
the coats where they meet the sides of the canvas.

| Source | First or only crop | Second crop |
| --- | --- | --- |
| [Vet](expressions/vet_amused_concerned.png) | Amused (-8, 3, 879) | Concerned (-11, 3, 882) |
| [Lane](expressions/lane_warm_shaken.png) | Warm (20, -59, 922) | Shaken (-34, -54, 933) |
| [Driver](expressions/driver_wary_troubled.png) | Wary, not used. Vic turned down the blend (21 December) | Troubled (2, 6, 887) |
| [Carer](expressions/carer_amused.png) | Amused (8, 10, 1231) | |
| [Coyle](expressions/coyle_angry.png) | Angry (19, 34, 1199) | |
