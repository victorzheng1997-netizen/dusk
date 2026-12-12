# Wick B upstairs at the Drowned Lantern

The built-in imagegen tool used `model.png`, a PhotoCraft crop of the approved right idle in `art/reference/overworld/frames_b/wick_b_reference.png` at (15, 346), 304 by 295 pixels. Its transparent output is `sheet.png`. The rows correspond to sleep, sleep_breathe, peek and sprawl. PhotoCraft reduced the poses and handled all cleanup after mapping to the Dusk master palette.

## Frame anchors

All coordinates are zero-based from the upper left of the 80 by 48 canvas. The belly and paws rest on row 43. The flame core stays at (10, 34) in all four frames. The open eye uses the seated pose's #D8AD59 gold at (60, 36).

| Pose | Nose tip | Rear contact | Front contact |
| --- | --- | --- | --- |
| sleep | (66, 39) | (12, 43) | (68, 43) |
| sleep_breathe | (66, 39) | (12, 43) | (68, 43) |
| peek | (66, 37) | (12, 43) | (68, 43) |
| sprawl | (65, 40) | (9, 43) | (70, 43) |

Only the ribs move during the breath. The peek holds the sleeping body still while Wick lifts her head. The last pose extends both sets of paws as she settles.

## Generation prompt

```text
Create ONE production pixel art animation sheet, a vertical stack of exactly FOUR wide horizontal rows on transparent background, ONE complete drawing per row. Use the reference as the exact model for Wick B, this mature slender female hound, in strict right facing profile. Draw the same dog LYING DOWN in all four rows, stretched out horizontally hogging an invisible bed, tiny flame at far LEFT and nose at RIGHT. Keep identical size, anatomy, colors, and markings to the supplied adult hound. Long narrow cream muzzle with black nose, swept lavender forelock, very long silky floppy ear draped over shoulder, muted periwinkle purple coat with cream chest and narrow cream underbelly, long slim legs, thin curving tail tipped with a tiny attached bright gold-orange candle flame. True low-res JRPG game sprite pixel art like the reference, chunky steps, simple large flat clusters, solid dark navy outlines, upper left lighting. No gradients, no glow, no shadows. Completely transparent clean gutters all around, no clipping. No floor, bed, props, letters, frames, lines or marks.
From top to bottom:
1. Sleep. Belly flat against the ground, hind legs stretched left behind her, long forepaws extended to right, long muzzle resting on them. Eye is a clear dark closed lid. Forelock and floppy ear relaxed. Tail arcs out behind her and curls slightly upward at left with the tiny flame.
2. Same sleep pose with only the ribcage slightly raised on an inhale. Head, paws, tail, closed eye remain identical.
3. Same body lying down, head lifted JUST a bit off paws, one amber eye peeking open sleepily, one ear slightly cocked. Everything else remains still.
4. Flopped back down completely limp, eye closed again, cheek smooshed to the ground, long front legs stretched even farther out to the right past her nose, rear paws splayed out behind to the left.
Maintain consistent proportions, flat side view facing RIGHT and exact same flame location in every row. Leave space between rows. All four drawings must be full length from flame to toes.
```
