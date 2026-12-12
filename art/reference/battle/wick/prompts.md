# Wick B battle frames

Both sheets use built-in image generation with a transparent background. The model is the right idle from `art/reference/overworld/frames_b/wick_b_reference.png`, cropped in PhotoCraft at (15, 346) to 304 by 295. The guard uses the existing `game/art/world/chars/wick/pose_growl.png` with the eye matched to the battle poses. Its original prompt is under `emotion.png` in `art/reference/acting/wick/prompts.md`.

The final sprites live in `game/art/world/battle/wick/`. All coordinates are zero-based from the top left. Each 64 by 64 frame ends on row 59. Each flame anchor is an opaque #F8C786 texel.

| Frame | Sheet | Crop x, y, width, height | Reduced size | Paste x, y | Flame x, y |
| --- | --- | --- | --- | --- | --- |
| idle | stance | 58, 75, 836, 769 | 44 by 41 | 10, 19 | 11, 45 |
| breathe | idle | Same as idle | Same as idle | 10, 19 | 11, 45 |
| windup | action | 43, 186, 488, 307 | 46 by 29 | 8, 31 | 13, 35 |
| attack | action | 599, 144, 628, 308 | 61 by 30 | 2, 30 | 5, 41 |
| cast | action | 35, 673, 481, 452 | 46 by 43 | 11, 17 | 14, 33 |
| guard | pose_growl | Full frame | 48 by 48 | 7, 16 | 9, 37 |
| hurt | stance | 1016, 27, 579, 817 | 31 by 44 | 12, 16 | 14, 49 |
| faint | action | 603, 939, 608, 186 | 56 by 17 | 4, 43 | 6, 54 |

PhotoCraft crops were reduced with Lanczos, mapped to the master palette without dithering and given an alpha threshold of 128. PhotoCraft cleanup restored eye and muzzle details and flame highlights. For the exhale, the head and shoulder selection from (26, 17) through (56, 44) moves down one pixel with nearest sampling. The feet and tail stay fixed.

## stance.png

```text
Create one transparent, wide 2 by 1 pixel art animation model sheet for this exact adult hound Wick. EXACTLY TWO full body sprites side by side, both facing RIGHT in strict flat profile like the input image, both at the same scale. The input is the approved idle pose. Match precisely the mature slim leggy build, long cream muzzle and black nose, tiny serious amber eye with dark vertical stripe, swept lavender hair, very long drooping floppy ear, purple legs and paws, muted lavender-purple coat, cream chest and cream belly stripe, curved thin tail with a tiny bright orange and gold candle flame physically attached at its tip. Keep the flame lit on both. Crisp retro pixel art with chunky pixel clusters, dark navy outlines and flat simple shading. Transparent space all around and between poses. No shadow, glow, ground, lines, effects, letters, background or props.
LEFT: IDEAL BATTLE IDLE. Copy the exact reference standing pose but a little more tense and forward, gazing straight to right, mouth shut, all four legs straight and planted apart, tail with flame curled low behind.
RIGHT: FLINCH. A dramatic recoil from a hit. Weight rocked back onto her two planted hind paws, back curved, both front paws pulled up loosely folded in front of her chest, neck snapped back, ears flying forwards, muzzle tilted up to the right, eyes squeezed tight shut and teeth clenched in pain. Tail low. Freeze the instant of the recoil. No impact marks.
```

## action.png

```text
Create ONE clean square 2 by 2 transparent production pixel art animation sheet. The input image is the EXACT character model reference. Animate this same adult hound Wick. Four fully drawn, distinct battle keyframes. Flat side view, strictly facing RIGHT in every drawing, tail on left. Reproduce her lean build, long, slim legs with purple paws, narrow waist, long cream muzzle, black nose, small serious amber eye with stripe beneath, swept lavender forelock, very long floppy ear, muted blue-violet fur, cream chest and cream belly stripe. Solid dark navy outlines. Thin curving tail with tiny orange and gold candle flame attached to its tip, ALWAYS lit, even when down. Big, clear pixel clusters and flat 16-bit RPG sprite shading exactly like the reference. Consistent scale. Give each full animal breathing space, generous transparent gaps at center and around all edges. No glow, shadows, effects, props, ground, panels, lettering, separators or scenery at all.
TOP LEFT: LOAD. She coils back on her folded haunches ready to spring, forelegs bent, head low and eyes fixed straight ahead, tense raised tail.
TOP RIGHT: POUNCE. She flies swiftly to the right horizontal in mid-leap, streamlined, jaws open, front legs extended far forward to right, hind legs trailing out back to the left, ear streaming back, flaming tail extended behind. Dynamic stretched silhouette, all paws off ground.
BOTTOM LEFT: BARK. Standing with her chest thrust up, all four paws planted apart, head thrown up to the right at 45 degrees, mouth wide open giving a powerful howl. Ear hangs down.
BOTTOM RIGHT: FAINT. Lying collapsed flat on the ground on her side, limp, legs folded, eyes shut, chin resting directly on the ground to the right. Flame still small and lit on curled tail to the left.
```
