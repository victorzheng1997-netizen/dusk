# Chapel architecture

Built-in imagegen produced four transparent references. The approved [chapel skyline](../../../../game/art/world/backdrops/chapel.png) and [harbour stone](../../../../game/art/world/textures/stone_wall.png) guided the proportions and colours. Each reference used the shared prompt first, followed by the individual request below.

PhotoCraft cropped the references and reduced them with Lanczos to three times game size, then nearest neighbour to 32 pixels per metre. Palette mapping used the master colours without dithering and a 128 alpha threshold. PhotoCraft pencil work clarified the ironwork, brass pulls, yoke, lead lines and small panes.

| Reference | Crop origin | Crop size | Game size |
| --- | --- | --- | --- |
| [door](chapel_door.png) | 8, 8 | 1044 x 1467 | [80 x 112](../../../../game/art/world/props/chapel_door.png) |
| [window](chapel_window.png) | 19, 16 | 831 x 1778 | [48 x 100](../../../../game/art/world/props/chapel_window.png) |
| [rose](chapel_rose.png) | 10, 9 | 1235 x 1235 | [96 x 96](../../../../game/art/world/props/chapel_rose.png) |
| [bell](chapel_bell.png) | 71, 48 | 1113 x 1179 | [48 x 48](../../../../game/art/world/props/chapel_bell.png) |

The [lancet](../../../../game/art/world/props/chapel_window_glow.png) and [rose](../../../../game/art/world/props/chapel_rose_glow.png) emission textures retain the finished glass pixels at their original positions. Glass uses #BF815A, #EEA964, #F8C786, #273949, #3C5561 and #5F7880. Everything else maps to opaque black as in the skyline mask.

## Shared prompt

```text
Use case: stylized-concept
Asset type: one isolated pixel art architectural prop for Dusk, an original HD-2D mystery RPG. A modest medieval chapel above a coastal English fishing village.
Style: hand-crafted 16-bit pixel art, bold crisp stair-stepped edges, chunky clusters of 2 to 6 logical pixels, very limited flat colours. Designed to read at 32 pixels per metre. Fine ink-indigo contours, deep inset shadows, light from upper left, mid-light local values, neutral daylight. The local stone is weathered muted lavender-grey and slate (#51526A, #6B6880, #90808A, #9C9297), deep blue-violet shadows (#242638, #35364A). No white or black. No gradients, speckle, dithering, halos, bloom, atmosphere or cast shadow outside silhouette.
Composition: strict flat FRONT ELEVATION, centered, both sides symmetrical and level, orthographic, no perspective or visible side faces. Whole single object nearly fills frame with clear narrow margin, genuinely transparent background. No surrounding wall, setting, ground, characters, letters, watermark, symbols or extra objects.
```

## Door

```text
Portrait. A single imposing CLOSED pointed-arch double oak door complete with its own deeply recessed Gothic carved stone portal. Total outer shape width to height 80:112, like a small 80 by 112 pixel RPG sprite enlarged. Broad salt-weathered lavender ashlar voussoirs form the outer pointed arch. Two slim concentric carved stone mouldings descend into engaged colonnettes with simple leaf capitals, resting on low squared plinths at the same baseline as a narrow threshold. Deep indigo recess clearly separates door from portal. Two equal leaves of heavy, warm tobacco-brown oak vertical planks, a strong straight central seam, two pairs of long dark forged strap hinges with curled tips, two matching aged brass ring pulls just below mid-height of the wood. Readable old-world craftsmanship, austere and sturdy. No stairs, window, cross, vines, lights, spires or surrounding masonry.
```

## Window

```text
Tall narrow portrait. A SINGLE two-light lancet stained-glass chapel window with its own slender pointed Gothic stone arch frame and a modest flat projecting stone sill. Width 48% of height, like a tiny 48 by 100 pixel RPG sprite enlarged. Outer ring of bevelled lavender-grey cut stone arch blocks, one fine inner moulding, deep indigo reveal. A thin central mullion splits the glass in two tall equal lights topped by little pointed arches with a small quatrefoil tucked into the peak above them. Rich translucent honey amber and pale candle gold glass fills most of the opening, a few jewel marine teal diamonds set into the amber. Restrained bold geometric leading, dark crisp lead lines, large unbroken panes legible in miniature, amber dominant. Glass opaque to the background. No ornamental spire, cross, vines or saints.
```

## Rose

```text
Square. One perfectly CIRCULAR ornate Gothic rose window with a slim carved stone surround. Like a tiny 96 by 96 pixel game sprite enlarged. Round rim of bevelled lavender-grey wedge stones, dark inner reveal, slender stone tracery with EIGHT evenly spaced lobed petals radiating from a single warm honey-gold central roundel. An eight-petalled flower of glowing honey amber and pale candle gold stained glass, with jewel marine blue and sea teal glass between the petals and along the perimeter. Bold dark lead outlines, generous luminous unbroken panes, legible in miniature. Glass opaque to the background. Radial symmetry, rich yet restrained craftsmanship. No square corners, lettering, crests, stars, saints or cross.
```

## Bell

```text
Square. One heavy, motionless medieval brass church bell hanging from a short level weathered oak headstock yoke. Entire silhouette nearly square, like a very small 48 by 48 pixel RPG sprite enlarged. Broad horizontal timber across the top, sturdy square ends and dark iron retaining bands at both sides, a central iron suspension loop, bell with high rounded shoulders, narrowing waist, flared thick lower lip, clapper visible underneath. Bold and simple at miniature scale. Restrained antique brass with warm ochre, worn gold ridges, rich brown shadow and a little blue-green patina. Plain metal, two raised horizontal bands. No stone, no uprights, no frame, no additional beam, no lettering or relief, no ropes or ribbons.
```
