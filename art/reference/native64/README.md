# Native world art at 64 texels per metre

The first conversion used 138 temporary enlargements to test world scale.
This pass replaces them while keeping the same resource paths and canvas
sizes. The [15 reference sheets](prompts.md) use the previous sprites and
walls as guides for identity, pose and placement. The art in the game
comes from reductions of larger paintings and maps derived from them.

| Outputs in `game/art/world` | Count | Source |
| --- | ---: | --- |
| Tobias, lad and Gull | 47 | `keeper`, `worker` and `gulls` each supply down, right and up rows, with an idle and four steps per row. `regret` adds Tobias's dip and regret. |
| Tinclaw | 4 | `shell` supplies the three placeholder battle poses and the guard pose. |
| Harbour props | 25 | `wharf` supplies eleven props including boats and cargo. `rigging` supplies fourteen including the sign, lamp, nets, laundry, lanterns, smoke, puddles and terns. |
| Effects and shadows | 19 | `particles` and the middle bank of `cloud` for mist. |
| Backdrops | 9 | `hills` supplies six skyline sprites. `clear` and `weather` supply the two skies. The outer banks of `cloud` supply the moving cloud layer. |
| Facades | 4 | `inn` and `cottage`, front and side elevations. |
| Surface textures | 11 | First eleven cells of `stone`, read across four columns. |
| Height maps | 11 | Seven materials from `stone` and four from the [original ground kit](../../world/ground-kit/textures_reference.png). |
| Emission maps | 8 | Inn front and side, cottage front, distant chapel and lighthouse, chapel rose and window, cannery window. |

The [Rook and Tobias study](../overworld/rook-tobias-study/prompts.md#production-decision)
supersedes `keeper` and `regret` for Tobias. Keep the original Rook as the
benchmark for future human sprites.

## Production notes

- Reduce each sprite within its own cell. Preserve the grounded foot line,
  map colours to the [master palette](../../palette/master_palette.txt)
  without dithering and threshold alpha. For walls, split the source at the
  posts and lintels to match the 3D trim. Keep mask colours only inside the
  lit glass. Use opaque black elsewhere on the emission layers.
- Each 3200 by 960 sky uses three horizontal copies of a reduced sky tile,
  1066, 1068 and 1066 pixels wide. The drifting clouds remain a separate card.
- Reduce the material samples to 128 by 128 with the ground kit's paired
  margins. Use PhotoCraft desaturation and levels on the material samples
  to match the previous relief range. Grass v2, step tread, step riser and
  terrace wall use the original ground kit. The normal generator adjusts
  for sample spacing internally.
- Rebuild the eleven normals separately with
  `tools/.venv/bin/python tools/art/height_to_normal.py --strength 2`.
  They are additional to the 138 replacements.

Run the world checks from the project root.

```sh
python3 tools/art/check_world_art.py --root game/art/world --palette art/palette/master_palette.txt --require all
tools/dev.sh
```
