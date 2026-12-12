# Tinclaw battle poses

Built-in imagegen used [Tinclaw's original design sheet](../../../tinclaw/sheet.png) for [six battle poses](poses.png). Read across each row for idle and windup, attack and cast, then hurt and faint. Guard uses the original [withdrawn pose](../../../../game/art/world/battle/placeholder/tinclaw/hurt.png) flipped in PhotoCraft.

The reduced frames use the original thirteen battle colours. PhotoCraft edits sharpened the eye stalks and pincer separation. In breathe, the shell and eyes lift one pixel while the legs stay planted. All frames have their lowest contact on row 59.

## Generation prompt

```text
Use case: identity-preserve. Single transparent reference sheet for battle animation of the exact Tinclaw in the attached design sheet. Restrict to the three large crab sprites top left, mirror them to face RIGHT, and animate that individual. No other characters. A hermit crab occupying a hollow rusty blue-grey tin can, its distinctive torn cream paper label on the left side, dark round mouth of the can pointing right and slightly toward viewer, brown small watchful eye stalks, six thin pointed walking legs, one tiny claw and one oversized warm russet pincer on viewer's right. Keep the same round cylindrical rolled metal rim, proportions, count of pincers, simple two eyes and materials in every frame. Very chunky hard-edged limited colour pixel art, about 46 by 31 logical pixels per sprite. Near-black indigo contour, flat clusters, subdued slate blues and weathered russet, light from upper left.
Square sheet 2 columns by 3 rows. EXACTLY six fully separate whole crabs with clear transparent gutters and margins, all right-facing. Same size can throughout.
Top left: ready, standing, big claw resting open in front to the right. Top right: load for a snap, crouching, big claw cocked up at forehead height, pincer open wide.
Middle left: lunging attack with elbow straight and giant claw stretched out FAR to the right horizontally, pincers snapping shut around empty space. Middle right: casting, body rears up, raised open claw reaching vertically high above the can, tiny claw raised.
Bottom left: being hit, thrown back on its heels with the can tipped backwards to the left, legs flung upwards, big pincer hanging open. Bottom right: collapsed on its side, can resting horizontally on ground with limbs and one slack open claw spilled out flat on ground to right, eyes closed. Clear changes of gesture.
Transparent alpha background. No shadows on ground, no text, no labels except the blank cream paper on the can, no grid lines, no effects, no props, no water, no other characters or scenery.
```
