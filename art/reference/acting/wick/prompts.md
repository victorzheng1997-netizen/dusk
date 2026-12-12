# Wick acting frames

All three sheets use the same right idle from the approved Wick B sheet in `art/reference/overworld/frames_b/wick_b_reference.png`. The PhotoCraft reference crop starts at (15, 346) and measures 304 by 295 pixels. Each prompt used built-in image generation with transparency. The Happy frame has the motion marks by the tail removed in PhotoCraft before reduction.

In PhotoCraft, the flame cores on the lower, alert and search frames were
matched to #F8C786. The uneasy frame uses a single #EEA964 highlight.
These palette colours give the tail a visible glow in the game shader.

## Pixel anchors

Coordinates run from (0, 0) at upper left to (47, 47) at lower right. The last foot row is 43. The chin, one paw and two paw holds share (44, 28) on the knee. The far paw overlaps the near paw in the two paw hold.

| Frame | Nose | Leading forepaw | Other forepaw | Flame |
| --- | --- | --- | --- | --- |
| pose_lower.png | (46, 24) | (31, 43) | (29, 43) | (5, 33) |
| pose_chin.png | (47, 25) | (29, 43) | (26, 43) | (4, 31) |
| pose_paw_lift.png | (42, 16) | (39, 31) | (28, 43) | (4, 31) |
| pose_paw_one.png | (41, 15) | (44, 28) | (28, 43) | (5, 31) |
| pose_paws.png | (43, 11) | (44, 28) | (46, 25) | (6, 33) |
| pose_sniff.png | (46, 13) | (38, 42) | (25, 43) | (4, 22) |
| pose_happy.png | (44, 11) | (34, 43) | (30, 43) | (8, 14) |
| pose_uneasy.png | (44, 21) | (31, 40) | (28, 43) | (5, 41) |
| pose_growl.png | (46, 25) | (41, 43) | (32, 43) | (2, 21) |
| pose_alert.png | (43, 10) | (35, 43) | (32, 43) | (10, 15) |
| pose_listen.png | (46, 19) | (35, 37) | (30, 43) | (3, 23) |
| pose_search.png | (45, 41) | (34, 43) | (30, 43) | (8, 16) |

## Source sheets and final prompts

Frames are listed in reading order.

### contact.png

`pose_chin`, `pose_paw_lift`, `pose_paw_one`, `pose_paws`

```text
Create ONE clean square production pixel art animation sprite sheet, exactly 2 columns x 2 rows, four full body drawings of THIS IDENTICAL adult hound Wick in four different poses. Use this reference as the exact model sheet. All four strict flat side profile, facing RIGHT, tail on LEFT, NO perspective turns. Precisely match long slim legs, slender waist, cream chest, cream belly stripe, long cream muzzle, black nose, serious tiny amber eye, swept lavender forelock, very long hanging floppy ear, periwinkle-purple fur, dark navy outline. Thin long low curved tail with a tiny bright yellow-orange candle flame attached to tip, no glow. Crisp low resolution 16-bit video game sprite pixel art with chunky pixels, broad simple cel shading like reference, no gradients or antialiasing. Careful true dog anatomy. Keep same scale and align rear feet along common baseline within each row. Leave clear transparent gaps and margin around every dog. Completely transparent background. Only the dogs. No props, people, floor, shadow, surface, lettering, frames or grid lines.
A sequence of a dog progressively reaching onto an INVISIBLE knee on the right, at height halfway between floor and top of head. Show contact with empty air, NEVER draw the support.
TOP LEFT: All four paws planted. She stretches neck FORWARD AND DOWN to the right, ears hanging, eyes gently closed, head lowered to shoulder level so the bottom of her horizontal chin rests about halfway up her standing height. Chin projects far forward with tenderness.
TOP RIGHT: She raises ONE forepaw, held bent at wrist halfway up in front of chest, other three feet on floor. Head comes up.
BOTTOM LEFT: Reaches ONE straight front leg well out to right horizontally, paw resting on imaginary support at mid chest height, other front leg straight down standing on floor. Both rear feet planted.
BOTTOM RIGHT: Both hind feet stay on ground, torso slanted upward, leans forward with BOTH front legs raised and stretched to right, two offset separate paws resting next to each other at same elevated height, about halfway up, both clearly HIGH off floor. Head up looking affectionately upward.
```

### emotion.png

`pose_sniff`, `pose_happy`, `pose_uneasy`, `pose_growl`

```text
Create ONE clean square production pixel art animation sprite sheet, exactly 2 columns x 2 rows, four full body drawings of THIS IDENTICAL adult hound Wick in four different poses. Use this reference as the exact model sheet. All four strict flat side profile, facing RIGHT, tail on LEFT, NO perspective turns. Precisely match long slim legs, slender waist, cream chest, cream belly stripe, long cream muzzle, black nose, serious tiny amber eye, swept lavender forelock, very long hanging floppy ear, periwinkle-purple fur, dark navy outline. Thin long low curved tail with a tiny bright yellow-orange candle flame attached to tip, no glow. Crisp low resolution 16-bit video game sprite pixel art with chunky pixels, broad simple cel shading like reference, no gradients or antialiasing. Careful true dog anatomy. Keep same scale and align rear feet along common baseline within each row. Leave clear transparent gaps and margin around every dog. Completely transparent background. Only the dogs. No props, people, floor, shadow, surface, lettering, frames or grid lines.
TOP LEFT: SNIFF. Stands leaning forward eagerly, neck outstretched, head reaching far out right, nose tipped up sniffing a scent at shoulder height, one front foot stepping forward.
TOP RIGHT: HAPPY. Stands with head tilted upward, soft closed happy eyes, open mouth little pink tongue panting, raised wagging tail.
BOTTOM LEFT: UNEASY. Stands slightly hunched, head drawn back and lowered, worried upward eye, ears pressed backward, tail droops nearly to ground, one front foot slightly raised timidly.
BOTTOM RIGHT: GROWL. Fierce low defensive braced stance, front legs spread wide, head lowered and thrust forward, ears swept back, angry eye, lip curled with white teeth bared, tail extended.
```

### reaction.png

`pose_alert`, `pose_listen`, `pose_lower`, `pose_search`

```text
Create one square production pixel art animation sprite sheet of the exact same mature female hound shown in the input. Exactly 2 columns and 2 rows on transparent background, one full animal per cell. Only four poses, all strictly RIGHT-facing flat side profile like the reference. Keep the exact long thin legs, slender long muzzle, small amber eye, windswept lavender tuft behind the head, very long down-hanging floppy ear, muted purple coat, pale cream muzzle, chest and belly stripe, very thin low curving tail with a tiny orange lit candle flame attached to the very tip. Crisp 16-bit JRPG pixel art like the reference. Simple flat shading and solid dark navy outline. Separate cells with generous clear transparent gutters. All paws fully visible, consistent scale and common ground line per row. No shadow, no glow, no background, no people, no supporting objects, no lines, no words.
TOP LEFT. ALERT. Head held high, muzzle raised, amber eye open, long drooping ear lifts back at the root, rigid stance, all four paws planted, tail held straight up at an angle.
TOP RIGHT. LISTEN. One tentative forward step, one front paw just off ground, gazing intensely straight ahead with neck stretched ahead, ear cocked, tail almost level.
BOTTOM LEFT. LOWER. All paws planted, neck stretches forward to right and head lowers to shoulder height, muzzle parallel with ground, sad gaze, ears hanging low, tail relaxed.
BOTTOM RIGHT. SEARCH. Head down with nose sniffing almost against floor, long ear dangling, weight over front paws, hindquarters up, tail gently raised.
```
