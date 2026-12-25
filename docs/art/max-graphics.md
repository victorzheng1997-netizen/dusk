# Max graphics preset

Vic approved this direction on 18 December 2026. Max is available in Options under Graphics. Move left once from High. High stays the default alongside Balanced and Low.

Keep the [HD-2D look](hd2d-style-guide.md), the 640 by 360 pixel grid and the existing character art. Spend the extra rendering time on the world around the cast. Players should be able to spot the same clues and read the same expressions on every preset.

## What changes

[GraphicsQuality](../../game/world/graphics_quality.gd) increases the shadow atlas widths from 2048 to 4096. Max uses medium soft shadow filtering, a 96 by 96 fog setting, higher quality ambient occlusion and medium depth of field.

- Window shafts and street lamps add a short-range bounce light that follows the fixture's colour, flicker and close-up dimming. Dust catches the light. Wick trails more embers.
- The tide breaks into foam at the quay. Lantern streaks reflect the changing swell. The title has a separate reflection around Wick's flame.
- Wet paving catches the sky and local lights. Drops disturb the pools. The rain rig adds more splashes and ripples when enabled. Regular play keeps the existing weather cues.
- A travelling gust reaches plants and hanging cloth at different times. Low mist moves across the water and outdoor banks.
- Attack lights reach farther and reflect off nearby surfaces. Fire throws rising embers, water leaves rings and wind carries leaves. The extra pieces use the battle clock and leave combat randomness alone.

## Signed build on M5 Max | 20 December 2026

The signed build benchmark passed all seven views at both resolutions. At 4K the rainy quay took 11.74 ms GPU p95 under load, the slowest result. No single-view frame crossed 16.67 ms at 4K. The lowest 1% figure was 76.4 fps in battle. At 1080p, occasional frames ran long, with a 49.2 fps 1% low on the quay walk. The Vulkan driver reported pipeline cache write warnings during the run. These timings cover the sampled views only.

### Reproduce the measurements

Run each preset on its own. The benchmark uses Vulkan for GPU timestamps. Movie captures use Metal. Each result samples 180 single-view frames and 180 frames under load. The 1% low uses the two slowest single-view frames and is sensitive to window pacing and other work on the Mac. The 16.67 ms budget applies to the slower of CPU and GPU p95 under load, per view. The benchmark includes rain on the quay and pier, dry Marsh Road, a moving camera, the cottage, a looping Ember Flick and the title.

```sh
tools/bench.sh pair --suite=all --only=quay_rain,pier_rain,walk_quay,battle_quay,cottage,marsh_road,title --graphics=high
tools/bench.sh pair --suite=all --only=quay_rain,pier_rain,walk_quay,battle_quay,cottage,marsh_road,title --graphics=max
```
