# The cannery doorway

[Original painting](source.png) and [finished still](../../../../game/art/title/doorway.png) for Chapter 1.

## Approved portrait references in input order

1. [Harrow](../../../../game/art/portraits/harrow/harrow_neutral.png)
2. [Rook](../../../../game/art/portraits/rook/rook_wary.png)
3. [Wick](../../../../game/art/portraits/wick/wick_growl.png)

## Built-in imagegen prompt

```text
Use case: illustration-story
Paint a single finished 16:9 widescreen narrative painting, 2048 x 1152, full bleed and opaque. Dusk, an adult mystery in a British fishing town. Adapt the three supplied original portrait designs faithfully into one coherent action and shared lighting. First reference is Mayor Harrow, second is detective Rook, third is Wick, the hound. Use their precise likenesses, colours and costumes. Paint at high detail in textured opaque gouache and oil with broken dry brush, distinct planes of colour and strong graphic silhouettes, like a beautiful vintage literary crime novel illustration.

Night in a cramped old timber cannery office. An interruption just as Rook finds the ledger. Look across the heavy desk over Rook's shoulder towards a half-open door. Intimate medium close shot. At the upper right third, the clear focal point, Mayor Harrow stands framed by the door, waist up, looking directly toward Rook on our left. His face is very clearly visible and catches warm light, both eyes alive, a genuinely warm and disarming closed-mouth smile, stocky older man with full jowls, broad nose, swept wavy silver hair, clean shaven as in reference 1, heavy near-black wool coat and one small ruffled ivory carnation on lapel. A sliver of cold misty blue harbour night backlights his hair and outlines his shoulders. Dark panelled door leaf at far right.

In the left foreground Rook, an androgynous young adult, seen from behind with head turned right towards Harrow, just a sliver of cheek in profile, dark hair at the nape, umber fedora with deep navy band, navy scarf and ochre brown belted trench coat with raised collar. Below Rook's shoulder at left centre is Wick in striking right-facing profile, her head lifted toward Harrow in a low warning growl, lip just raised to show teeth. Faithfully match the mature, tall lean shaggy slate blue hound in image 3 with long pendant ears, swept back crest, narrow amber eye, long cream muzzle and cream chest. Only her head, long neck and shoulders in shot. Keep her muzzle clearly silhouetted.

Between Wick and Harrow at the centre of the picture, a small shaded brass desk lamp casts a pool of honey light on a thick OPEN oxblood red leather ledger with exposed red cover edges, cream pages ruled with faint rows and columns, a few loose papers on the worn wooden desk. Show the pages in perspective above the bottom quarter. Behind, deep indigo shadow with a suggestion of shelves of unlabelled tins. Quiet tension. Restrained dusk blues, muted sea teal, weathered umber, amber and cream. Crisp edges and expressive brush marks in the light, broad lost edges in the shadows. Preserve readable darks.
Keep ALL story information within the top 74 percent including the hound's muzzle and open book. Bottom quarter is unlit shadow across the desk front and coats, very dark and low detail, naturally continuous. No bars, borders or overlays. Exactly two humans and one hound. No writing, letters, numbers, signage, logos, watermarks, titles or UI anywhere, even on the pages. No photographic rendering, pixel grid, glossy 3D or bloom.
```

## PhotoCraft finish

The generator returned a 1672 x 941 opaque PNG. PhotoCraft reduced the entire frame to 1280 x 720 with Lanczos, then indexed it with an adaptive 256 colour table, no forced colours, no transparency and no dithering. The custom table below maps those entries to the [master palette](../../../palette/master_palette.txt). Warm timber shades preserve the leather and skin tones. The final RGB export uses 38 colours. The lowest 180 pixels can sit behind dialogue.

Each pair of hex digits gives the zero-based master colour number for the corresponding adaptive entry, in sequence from 0 to 255. Count only colour lines.

```text
1b281829181f1b18061a01282419000f1a2b19281b2801281e181800011b0118
03192a292c1f181a0f00191a261e28001e281e0009001a1929290028002b2918
02292e180a18180f191e2000290209040100271b191a19091d192c060b1f212e
2528182a0005011829022919282b190a0c290c2629200e1918001a28032b1b1a
011a28291c19272a202a1d1b282803060522002a291e18201106041c011c1e21
29290a010f251a2c2028182b0e281b182b0f241c010919190e0f29010218101b
27272a2f2a2a292b201a1b1a1b280b1d000019002805281a281b1b281b2f2425
2829181a29071a1a19001e282a01190400000119192800181903070019291818
```
