# Max graphics preset

Vic approved this direction on 18 December 2026. Max is available for review in Options under Graphics. Move left once from High. High stays the default alongside Balanced and Low.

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

Aim for 4K at 60 fps on Vic's M5 Max, a budget of 16.67 ms per frame. The December baseline of 2.24 ms for the slowest of 35 views was measured at 1080p High. Use the matched measurements below for comparisons on the current build.

Extend the [benchmark](../../tools/bench.sh) to compare High and Max at 1080p and 4K. Record frame times and 1% lows, including the busiest weather and battle effects. Check camera movement, dialogue skips and preset changes in both directions. Returning to High should restore its original appearance and performance. Review matching clips with Vic before rolling out the effects across the game.

## Second pass | 20 December 2026

Compare [High](../../build/max-review/Quay-High.png) and [Max](../../build/max-review/Quay-Max.png) at the same camera position. Look below the inn windows, at the lit pavement by the lamps and along the seawall. The older movie and measurements below cover the first pass.

- Window shafts and street lamps add a short-range bounce light that follows the fixture's colour, flicker and close-up dimming. Dust catches the light. Wick trails more embers.
- The tide breaks into foam at the quay. Lantern streaks reflect the changing swell. The title has a separate reflection around Wick's flame.
- Wet paving catches the sky and local lights. Drops disturb the pools. The rain rig adds more splashes and ripples when enabled. Regular play keeps the existing weather cues.
- A travelling gust reaches plants and hanging cloth at different times. Low mist moves across the water and outdoor banks.
- Attack lights reach farther and reflect off nearby surfaces. Fire throws rising embers, water leaves rings and wind carries leaves. The extra pieces use the battle clock and leave combat randomness alone.

The [signed build benchmark](../../build/max-review/Max-signed.json) passed all seven views at both resolutions. At 4K the rainy quay took 11.74 ms GPU p95 under load, the slowest result. No single-view frame crossed 16.67 ms at 4K. The lowest 1% figure was 76.4 fps in battle. At 1080p, occasional frames ran long, with a 49.2 fps 1% low on the quay walk. The Vulkan driver reported pipeline cache write warnings during the run. These timings cover the sampled views only.

## First review build | 20 December 2026

Max doubles the directional and local shadow atlas widths from 2048 to 4096. It uses medium soft shadow filtering, a 96 by 96 fog setting, higher quality ambient occlusion at half resolution and medium depth of field. Window shafts use 16 samples and lamp pools use 10. A second scale of ripples breaks up the long light streaks on the water. The title retains its own water treatment. The camera’s focus distances, exposure, sprite grid, text, render scale, frame limit and save format stay the same.

The first trial used full resolution ambient occlusion, a 128 setting for fog and High filtering and focus quality. Walking the quay reached 17.82 ms at 4K under load. The review build keeps the larger shadow maps and reduces those sampling costs.

### Reproduce the measurements

Run each preset on its own. The benchmark uses Vulkan for GPU timestamps. Movie captures use Metal. Each result samples 180 single-view frames and 180 frames under load. The 1% low uses the two slowest single-view frames and is sensitive to window pacing and other work on the Mac. The 16.67 ms budget applies to the slower of CPU and GPU p95 under load, per view. The benchmark includes rain on the quay and pier, dry Marsh Road, a moving camera, the cottage, a looping Ember Flick and the title.

```sh
tools/bench.sh pair --suite=all --only=quay_rain,pier_rain,walk_quay,battle_quay,cottage,marsh_road,title --graphics=high
tools/bench.sh pair --suite=all --only=quay_rain,pier_rain,walk_quay,battle_quay,cottage,marsh_road,title --graphics=max
```

### M5 Max results

Godot 4.7.2 debug build, Vulkan. GPU times are p95 in milliseconds. The 1% columns are frames per second. These are short scene samples.

| Size | View | High GPU | Max GPU | High 1% | Max 1% | Max frames over budget |
|---|---|---:|---:|---:|---:|---:|
| 1920x1080 | cottage | 1.35 | 2.12 | 55.4 | 52.0 | 3 |
| 1920x1080 | marsh road | 1.12 | 1.85 | 57.8 | 58.6 | 1 |
| 1920x1080 | quay rain | 2.17 | 3.71 | 53.6 | 50.6 | 1 |
| 1920x1080 | pier rain | 2.03 | 3.25 | 51.8 | 57.9 | 1 |
| 1920x1080 | walk quay | 2.24 | 3.81 | 56.0 | 55.1 | 1 |
| 1920x1080 | battle quay | 2.04 | 3.69 | 53.2 | 60.0 | 1 |
| 1920x1080 | title | 1.73 | 2.82 | 54.1 | 60.2 | 1 |
| 3840x2160 | cottage | 5.18 | 9.55 | 84.2 | 109.6 | 0 |
| 3840x2160 | marsh road | 4.36 | 8.29 | 72.5 | 83.1 | 0 |
| 3840x2160 | quay rain | 7.04 | 12.54 | 81.4 | 77.6 | 0 |
| 3840x2160 | pier rain | 6.51 | 11.78 | 73.1 | 90.1 | 0 |
| 3840x2160 | walk quay | 7.05 | 12.68 | 90.1 | 84.6 | 0 |
| 3840x2160 | battle quay | 6.70 | 12.26 | 66.2 | 86.9 | 0 |
| 3840x2160 | title | 5.36 | 10.22 | 62.3 | 85.8 | 0 |

The seven 4K samples stayed inside the budget. Some single-view 1080p frames crossed it on both presets despite much lower GPU cost. Window scheduling can affect those timings. This is a check of the selected views, not a frame rate guarantee for a full campaign.

### Matching footage

The [local comparison](../../build/max-review/High-and-Max.mp4) pairs two 1920 by 1080 recordings at 60 fps, High on the left and Max on the right. Both use the same camera path and cue frames. Look at the reflected lanterns beside the pier, the shadow behind Wick as Ember Flick travels, the banks on Marsh Road and the window light in the cottage. The camera and the gameplay grid stay fixed between takes. Particle positions vary.

The rehearsal uses the harbour rain rig on Marsh Road and the dawn lighting cue with a line from the opening in the cottage. These are staged lighting checks. The campaign weather, actors and dialogue were left alone. A separate run switched from Max to Low and back, played the attack at triple speed, advanced dialogue rapidly and returned to High.

The table predates one final refinement. The quay mist crossed the fighters’ feet as bright strips, so Max now shows fewer opaque pixels in those wisps. High retains the original mist. The repeated attack capture showed the stones under both fighters clearly.

The signed Mac build passed a second quay check after that refinement. At 4K the walk measured 10.91 ms GPU p95 with a 74.0 fps 1% low. The fight measured 10.47 ms and 82.8 fps. Neither run crossed 16.67 ms in the single-view pass. At 1080p the walk measured 3.62 ms and 58.7 fps, with two frames over budget. The fight measured 3.56 ms and 65.8 fps.
