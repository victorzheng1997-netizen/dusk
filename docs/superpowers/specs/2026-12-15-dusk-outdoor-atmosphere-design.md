# Outdoor atmosphere pass

Vic, 15 December 2026: some outside maps look plain. Approved: add moving air (particles, low mist) to the plain outdoor maps, reusing what the harbour already has.

## Why

The harbour feels alive because things move in the air: smoke, mist over the water, leaves, terns, moths and dust at every lamp. The prologue street, the churchyard and parts of the marsh have none of that, so they read as still pictures.

## Goals

- **Prologue street** (Laundry Row, the bakery street, the bus shelter; `game/tools/draft/build_city.gd`): moths and dust at every lamp, steam from the laundry yard and Alder's open bakery, low mist along the gutter, a few leaves blowing down the street.
- **Churchyard** (funeral, part 3 memory in daylight, part 7; `game/tools/build_chapel.gd`): low mist between the graves, leaves from the yews, embers rising from the votive candles, moths at the gate lamps.
- **Marsh** (`game/tools/build_marsh.gd`): low mist over the near water as well as the back, leaves drifting from the willows.
- A before and after still of each map and a short clip, shown to Vic before committing.

## Non-goals and anti-goals

- No soft volumetric fog, full-frame haze or bloom. Look pass 3 rule: crisp, mist only low.
- No new art. Particles use existing frames in `game/art/world/fx` (dust, ember, leaf, mist wisp, moth).
- Nothing that drifts over faces or the dialogue text area for long.
- No frame-rate cost that threatens 60 fps on an M1 Air: keep each map's particle count near the harbour's.

## Approaches

1. **Reuse the harbour's emitter builder and data (picked).** Every builder already calls `build_harbour.gd` `_particles(dict)`. Add entries in the same dictionary shape, beside each map's builder. Matches the look exactly and is cheap.
2. Volumetric fog volumes with light shafts. Rejected: conflicts with the crisp rule Vic set.
3. New painted effects (steam frames, fireflies). Rejected for now: no image budget, and existing frames cover it.

## Calls left to the builder

- Steam reuses `mist_wisp` rising slowly with low energy.
- Daylight in part 3: moths are harmless in daylight but should not glow; check the part 3 still and drop moths there if they read wrong.
- Exact amounts and placement, judged from stills at gameplay speed.
