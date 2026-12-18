# Max graphics preset

Vic approved this direction on 18 December 2026. Schedule a dedicated pass across the game once more locations and weather conditions are in place. Max is planned. High stays the default alongside Balanced and Low.

Keep the [HD-2D look](hd2d-style-guide.md), the 640 by 360 pixel grid and the existing character art. Spend the extra rendering time on the world around the cast. Players should be able to spot the same clues and read the same expressions on every preset.

## First comparisons

Capture the same camera move on High and Max at the same resolution and time of day. Start with these scenes and keep effects that make a visible difference in motion.

- **Greyhallow Harbour at night.** Let lantern reflections break across the water. Try shoreline foam, ripples and glints on wet stone. Keep the far buildings visible through layers of drifting mist.
- **Ada's cottage at dawn.** Try soft light bouncing from the hearth, dust in the window light and smoother depth of field. Watch the focus shift between faces with the dialogue box up.
- **Marsh Road in wet weather.** Move the reeds with the wind. Let low fog settle between the banks and raindrops disturb puddles. Follow Rook through the scene to check that paths stay clear.
- **A battle with a fire attack.** Light nearby surfaces briefly on impact. Let embers and smoke fade before the next action. Check at normal speed and on fast forward.

## Rendering experiments

Test 4096 shadow maps, softer shadow edges and contact shadows under characters. Compare higher quality volumetric fog and depth of field with High. Try additional local lights and scene-specific particles such as leaves and insects. Test supersampling on the 3D scenery only if sprites, text and menus stay crisp. Keep resolution and frame limit under player control.

## Performance and sign-off

Aim for 4K at 60 fps on Vic's M5 Max, a budget of 16.67 ms per frame. The December baseline of 2.24 ms for the slowest of 35 views was measured at 1080p High. Max at 4K still needs measurement.

Extend the [benchmark](../../tools/bench.sh) to compare High and Max at 1080p and 4K. Record frame times and 1% lows, including the busiest weather and battle effects. Check camera movement, dialogue skips and preset changes in both directions. Returning to High should restore its original appearance and performance. Review matching clips with Vic before rolling out the effects across the game.
