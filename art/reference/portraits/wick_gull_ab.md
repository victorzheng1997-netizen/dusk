# Creature portrait study

Vic approved Wick B (upper right) and Gull A (lower left) in `wick_gull_ab.png` for dialogue. Their original crops supply Wick's neutral portrait and Gull's wary portrait. The overworld designs are unchanged.

## Original inputs in order, before the portrait update

- `art/reference/overworld/wick_b.png`
- `art/reference/overworld/gull_b.png`
- `game/art/portraits/rook/rook_neutral.png`
- `game/art/portraits/wick/wick_neutral.png`
- `game/art/portraits/gull/gull_trusting.png`

## Generation prompt

```text
Create ONE square art-direction comparison plate for the original RPG Dusk. Two character designs, two illustrated portrait interpretations, in a precise 2x2 grid of four equal square bust portraits. NO text, letters, dividers, frames, icons, or gutters. Use one flat midnight indigo background (#1B1E2F) throughout. Each square is a separate finished dialogue portrait with generous air above the head, the top of the head 9% below its own cell's top, the bottom of the chest cropped at its own cell's bottom, no crossing boundaries. Faces and upper chest fill each square, all characters looking RIGHT. No bodies below the shoulders.
Images 1 and 2 are the exact character models for the TOP ROW (Wick the hound) and BOTTOM ROW (Gull the Mourngull), respectively. Use the contours of their right-facing sprites. Image 3, Rook, shows the game's beautiful hand-painted gouache portrait style and framing. Do NOT draw Rook. Images 4 and 5 are the outdated portraits being replaced. Retain their soulful color and warmth but correct the anatomy to follow the sprites strictly. These are mature creatures with quiet, observant intelligence. Aim for simplicity and beautiful purposeful shapes which read immediately at 160x160. Elegant atmospheric JRPG character illustration, opaque layered gouache, distinct planar brush marks, soft moonlit edges, upper left lighting, deep inky contact shadows, warm cream highlights. Crisp outer silhouettes, restrained color, no outline stickers, no photorealism, no glossy 3D.
TOP LEFT: Wick, a tall lean adult sighthound, in clean right-facing near profile, faithful to middle pose of Image 1. Long slim straight wedge muzzle, little black nose, narrow cheekbones, calm almond amber eye with one pinlight, gentle attentive expression. Low wind-swept crown with three distinctive pointed tufts at rear, slightly scruffy. One extremely long flat hanging ear, narrow, ending in a sharp tapered point well below jaw, a tall slim neck. Muted periwinkle-slate blue coat, a buttercream angular cheek patch under eye separated from cream muzzle by a narrow dark blue vertical slash, long pointed cream throat bib. No puppy dome, no huge round eyes, no wolves' ears, no angry brow, no whiskers. No flame or accessories.
TOP RIGHT: same adult Wick, matching proportions, signature angular markings, swept tufts, ear length, palette. A warmer expression and softer hand-painted edge treatment, slightly turned towards viewer in three-quarter view, both long ears visible, patient and kind. Keep elongated muzzle and alert, level gaze.
BOTTOM LEFT: Gull, small adult storm-dwelling sea bird from image 2 in clean right profile, wiry and elegant. Compact dark midnight blue feather hood, swept back pointed crest over nape, one tiny glossy bead eye under hood, distinct slender nearly straight tapered bill projecting far right, muted tan with dark tip, pale cream cheek and continuous narrow S-shaped bib on curved throat, a clearly separate folded dove-slate blue wing with overlapping scalloped feathers on shoulder. Alert raised head, wary, unmistakable seabird, no hair, no floppy ears, no mammal face, no bird of prey hook, no human anatomy.
BOTTOM RIGHT: the SAME Gull, head lifted a little higher, delicate trusting eye, three-quarter view facing right, with softer layered feathers, a windswept dark crest framing one side of the face like a veil, as in image 5, but keep the prominent long bill, pale S-shaped breast, slate shoulder feathers and small bird's tidy neck of sprite B. Make the wing a distinct silhouette. Keep both birds blue-slate, not brown. Keep the four images equally important, each centered in its own square quadrant.
```

## Production expressions

Codex built-in image generation used the approved crops as individual references. PhotoCraft handled cropping and Lanczos reduction to 160 x 160. The game PNGs use the master palette without dithering. Map `#171D2C` to `#1B1E2F` after quantization so the backgrounds blend into the dialogue box.

The full resolution sources live in `art/portraits/wick/` and `art/gull/portraits/`. Wick's sheet uses the original neutral crop in the first cell.

### Wick B

```text
Edit the supplied painting of Wick B into ONE landscape 3:2 production expression sheet for Dusk. Precisely THREE columns across and TWO rows down, six equal square tiles, no gaps, no borders or text. The input is the APPROVED character and the exact style. The same adult hound in the same three-quarter right-facing view is repeated in every square. Copy the source faithfully like six aligned frames. Preserve the framing in each square (crest tips 6% down, shoulders cut off at bottom edge), scale, long narrow hound muzzle, lavender-blue slash running vertically down the cream muzzle beneath the eye, amber irises, dark nose, paired small eyebrows, the very long tapering flat hanging ears, cream throat, distinctive swept-back crown silhouette, delicate gold rim light from upper left and the SAME broad faceted gouache brushwork. Do not redesign him. Keep the dark midnight indigo #1B1E2F plain unbroken background. No text, no rules, labels, accessories or scenery. Make the expressions immediately distinct even at thumbnail size.
Top row left: EXACT original calm neutral portrait, for registration.
Top row middle: HAPPY, delighted eyes closed softly in a pair of upward arches, head tipped slightly into a scratch, corners of open smiling dog mouth lifted, tiny bit of pink tongue, ears lifted slightly at the root. No hand.
Top row right: ALERT, pricked ear roots and crown lifted, neck straight, head raised slightly, open focused bright amber eyes both intently tracking something just above eye level, mouth closed. Attentive adult.
Bottom row left: SAD. Only this one droops. Head bowed downward in grief, eyes half closed looking down, ears limp, brows drawn up in the middle. No tears or symbols.
Bottom row middle: UNEASY, head held upright at normal level, anxious sideways glance back toward screen left with pupils to left, whites of eyes slightly visible on right, ears swept a little back, taut closed mouth. No drooping.
Bottom row right: protective low GROWL, strong ferocious glare right through narrowed eyes, lowered angular brows, upper lip pulled back showing small sharp ivory canine teeth, slightly wrinkled nose. No gore, no roaring. Retain the elegant slim muzzle.
Make every bust fill its own perfectly square cell and extend all the way down to the lower edge. Leave the top padding in EACH cell. Six busts exactly, aligned at one third, two thirds of width and half the height.
```

### Gull A

```text
Create a precision expression edit of the supplied original game portrait of Gull A. One square painting, same character exactly, in exactly the same right-facing profile, body position, scale, background, colors, lighting and beautiful layered opaque gouache brushwork. This is the TRUSTING pose in a pair of dialogue portraits. The bird has finally decided it feels safe with an old friend. Lift the head gently and tilt the straight bill up by about 12 degrees toward its friend, soften the brow ridge, raise the upper eyelid to reveal a gentle rounder amber eye with a warm catchlight, relax the crest, let the throat straighten a little. Clearly communicate tentative trust and relief in the raised gaze and posture. Keep the distinctive swept back pointed feather veil, the long slender ochre bill with dark point, slim cream cheek and S-shaped cream stripe down the throat, and the folded slate blue wing exactly as in the original. Maintain a completely natural avian expression with beak closed. No smile, no human face, no eyelashes, no additional elements or symbols, no lettering. One portrait only, square, exact same uniform deep indigo background, head fully visible, wing and breast cropped by bottom edge, ample space at the tip of the beak.
```
