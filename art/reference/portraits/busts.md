# Large dialogue portraits

The busts in `game/art/busts` are the original full-size paintings by Sol and
Astra with the background removed in PhotoCraft. Nothing was repainted.

| Who | Source |
| --- | --- |
| Rook | `art/rook/portraits/` |
| Rook at eighteen, Ada | B and A on the sheets in `art/reference/prologue/portraits/` |
| Wick | `art/portraits/wick/` |
| Gull, the lad, Tobias | `art/gull/`, `art/lad/`, `art/tobias/` |
| Kit | `art/reference/kit/kit_neutral.png` |
| Bryony, Lettie | `art/reference/inn/` |
| Harrow, Grace | `art/reference/funeral/`. Harrow neutral is A on `cast/choices.png` |
| Ferris, Haarmoth, Tinclaw | `art/reference/marsh/`. Ferris neutral is bottom left on `cast/choices.png` |
| Pike, Drownbell | `art/reference/cannery/` |

Kit has no large `worried` painting, so the game shows `neutral`.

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
