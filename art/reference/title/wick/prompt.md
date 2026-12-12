# Wick B at the harbour

The built-in image generator used the right idle from [Wick B](../../overworld/frames_b/wick_b_reference.png), cropped in PhotoCraft at (15, 346) to 304 by 295. The transparent [seated reference](source.png) supplied the base for all three frames.

PhotoCraft cropped (102, 68) at 1050 by 1085 and reduced it to 38 by 39 with Lanczos. The sprite sits at (5, 5) on a 48 by 48 canvas. Palette mapping used the colours from the overworld right idle, alert and listen frames without dithering, with an alpha threshold of 128. PhotoCraft cleanup lifted the muzzle tip and defined the eye, ear fold, paws and flame.

All three poses share the flame core #F8C786 at (7, 36) from the upper left. The last paw row is 43. The inhale lifts the head and chest one pixel. The blink changes only the eye on the resting pose. Return to rest between gestures.

## Source prompt

```text
Use case: identity-preserve
Make one transparent pixel art game sprite. Use this exact original adult hound Wick B as the model. Change only the pose. Strict flat side profile facing RIGHT. She sits quietly, hindquarters fully resting on the ground, long forelegs straight and slim, visible haunch and hind paw tucked beside the near foreleg. Poised, lean, mature. She gently lifts her long muzzle just slightly to gaze toward the far horizon at right. Calm, alert, tender, tiny open amber eye, mouth closed. Keep the reference's head size, long cream muzzle with dark nose, swept lavender forelock and nape tufts, long folded drooping ear hanging down over the shoulder, creamy chest bib, exact slate periwinkle coat, dark navy outline. Her long slender tail comes from behind the rump and curls low to the LEFT with its tapered tip turning up and a single tiny upright golden orange candle flame attached right on the end, clearly separated from her body. No glow or sparks.
Match the original chunky low resolution 16-bit JRPG pixel art with large simple flat colour clusters, crisp one pixel outline and upper left light. Aim for about 38 pixels tall at native scale. One square frame with one whole dog centered, feet and flame fully visible, transparent margin all around. No other objects, ground, shadows, text, borders, accessories, scenery, gradients or effects.
```
