# Rain, dawn and sound | design | 15 December 2026

Vic approved this on 15 December ("run with it, rain on laundry row"). It
follows the outdoor air and lived-in dressing passes and picks up the ideas
those left open.

## Why

The outdoor maps now move, but the opening still has the same weather and
light everywhere, and the city plays the harbour's sea. Each place should
feel like its own time and place: a wet, lonely first night in the city, a
cold gold dawn three years later, and a city that sounds like a city.

## Goals

1. **Rain on Laundry Row (part 4).** It rains all through the first night.
   It shows through the one window: rain falling in the gap between the
   brick wall and the glass, drops on the sill outside, and a colder, wetter
   window light. A soft rain loop on the glass sits under the machines and
   the phone call and comes up in the quiet beats.
2. **Dawn on the city walk (part 5).** Dunmore is early for "the ten to
   six" and the café is still shut, so it is about half past five, just
   after sunrise. Bakers are up: Alder's oven glows. A low gold sun rakes
   across the shop fronts with long shadows, the sky is pale, and the
   street lamps are still on but fading. No moths at dawn; the wet cobbles
   catch the sun more than the lamps.
3. **Sound pass.**
   - The city walk gets a street bed (a far-off traffic hush and the odd
     voice) in place of the sea.
   - The harbour quay and the churchyard hill get wind and a distant gull
     now and then, mixed under the water.
   - Laundry Row gets the rain loop.

## Non-goals

- Indoor light beams. They already exist (`LightAir` in
  `world/light_air.gd`, on every interior window light), so this item is
  dropped.
- Rain anywhere else. Vic chose Laundry Row; other maps stay dry.
- New sprite art. The rain uses the existing `fx/rain_streak`, `splash_*`
  and `ripple_*` frames. Nothing is drawn from code.

## Anti-goals

- Haze or bloom. Vic wants it loud but crisp, as with the air pass.
- Breaking the brick wall line. "A brick wall, close enough to touch." stays
  true: the rain falls in front of the bricks.
- Sound that talks over dialogue. Beds duck under lines as the quay does.
- Frame cost. Every changed view stays within `tools/bench.sh --suite=world`.

## Approaches

- **Rain:** particles inside the window gap (chosen), versus a scrolling
  rain texture on the pane (cheaper, but reads as a flat decal and needs a
  new tiling texture), versus rain over the whole map exterior (the room is
  interior, so nothing would see it). Particles reuse the existing helper
  and art.
- **Dawn:** set at runtime when the city walk loads, the way the bus
  memory turns the churchyard to daylight (`_bus_stop` in
  `world/prologue.gd`), versus a second baked city scene. Runtime keeps one
  builder and one scene.
- **Sound:** CC0 or CC-BY recordings from OpenGameArt or Freesound, edited
  into seamless Ogg loops and credited (chosen; the sea and footsteps came
  this way), versus synthesising them in `tools/audio` (the coast tool can
  make wind but not a believable city). The ambient gull reuses Rango
  Mango's seagull clips already in the battle sounds.

## What's left to the builder

Particle counts, exact colours, volumes and loop sources, within the goals
above. Show Vic stills and a short clip of each place before committing.
