# Scene 1 littermates | A/B design studies

**Vic approved Option B for all five siblings on 13 December 2026.** The approved order is sable, piebald, cocoa, charcoal and biscuit. Keep Wick’s burgundy ribbon unique.

Two candidate lineups for the five eight-week-old fire-and-ghost hound siblings in Scene 1 (*The five o'clock feed*), shown beside approved Puppy Wick B for species, scale and style comparison.

All five siblings share Wick's species, eight-week-old proportions (35 to 37 px painted height on 64 by 64 cells, eight empty rows below the feet), drooping hound ears and single yellow-orange tail candle tip. Every littermate has a bare neck so Wick's burgundy ribbon (`#592D41`, `#91465A`, `#BC7279`) stays unique to her.

## Deliverables

- [ab-lineup-comparison.png](ab-lineup-comparison.png): Side-by-side comparison board showing Option A and Option B enlarged 4x (front and right profile beside approved Puppy Wick B) plus true 1x gameplay scale (64 texels per metre) on kitchen floor tones.
- [lineup-a-study.png](lineup-a-study.png): Option A at 1x gameplay scale (`384 x 128`, transparent, strict master palette, binary alpha). Columns left to right: Wick B (ref), Pup 0, Pup 1, Pup 2, Pup 3, Pup 4. Top row front, bottom row strict right profile.
- [lineup-b-study.png](lineup-b-study.png): Option B at 1x gameplay scale (`384 x 128`, same layout and contract).
- [lineup-a-source.png](lineup-a-source.png): Unreduced image-generation reference master for Option A.
- [lineup-b-source.png](lineup-b-source.png): Unreduced image-generation reference master for Option B.

## Sibling order (matching `game/world/littermates.gd` movement profiles)

| Index | Movement profile | Option A (Close-Kin Dusk Litter) | Option B (Piebald & Hearth-Tone Kennel Litter) |
| --- | --- | --- | --- |
| 0 | East Sprinter (first in from east wall, wide skid, `paw`) | Dark charcoal-indigo coat, bold pale cream forehead blaze and four cream socks, swept-back ears, low racing tail | Warm toasted-sable coat, dark charcoal drooping ears, dark snout mask and back stripe, cream paws |
| 1 | Doorway Dasher (quick cut from door mat, square `idle_down_0`) | Pale silver-lilac ash coat (lightest pup), dark slate ear tips and neat back saddle, rounded drooping ears | Cream-dominant piebald coat with bold dusk-slate patches over both ears and hip |
| 2 | Stair Tumbler (bounds down kitchen stairs, 5 px hops, `peek`) | Dusty dusk-slate coat, dark charcoal patch over one eye, spiky double crown tuft, asymmetric cocked/drooping ears | Deep smoky cocoa-plum coat, pale cream eyebrow dots, cream muzzle and front socks, messy cowlick tuft, kinked/drooping ears |
| 3 | Coat-Wall Cornerer (darts from north coat wall, tight skid, `idle_right_0`) | Deepest midnight soot-blue coat, crisp cream chest star and muzzle tip, shorter perked-base ears | Deep sea-charcoal blue-black coat, pale ivory-cream natural fur ruff and front toes, shorter forward-tilted ears |
| 4 | South-East Straggler (latecomer, longest skid, `paw`) | Roundest dumpling in smoky lavender-pewter with broad cream belly apron, tail-base spot and extra-long spaniel ears | Roundest dumpling in warm oat-biscuit/fawn with darker dusty taupe extra-long ears and cream belly |

## Design rationale

- **Option A (Close-Kin Dusk Litter)** keeps all five siblings tightly inside Wick's cool slate, smoke, silver and soot spectrum so they read instantaneously as one biological ghost-hound litter in the dim kitchen, relying on bold high-contrast markings (blaze, saddle, eye patch, chest star, belly apron) and distinct ear/tuft/tail silhouettes to stay countable at 36 px tall.
- **Option B (Piebald & Hearth-Tone Kennel Litter)** uses the full natural hound range of the master palette (toasted sable, cream piebald, smoky cocoa, blue-charcoal with cream ruff, warm oat-biscuit) for maximum instant separation while all five are skidding across wooden planks, leaving Wick's dusty slate coat and burgundy ribbon even more distinct.

## Production checks for Option B

- Finalize uniform candle-flame clusters (match Wick’s hot golds) and measure exact `PUP_FLAME` anchors per frame.
- Strengthen light-coat outer contours in PhotoCraft where bright fur meets transparent edges (Pup 1 cream piebald and Pup 4 oat-biscuit) so every silhouette carries Wick's crisp `#141725` ink weight against sunlit and pre-dawn planks.
- Polish tiny 1 px eye speculars and foot-line alignment across all six production frames (`idle_down_0`, `idle_right_0`, `pose_paw`, `pose_peek`, `pose_held`, `pose_sleep`).
