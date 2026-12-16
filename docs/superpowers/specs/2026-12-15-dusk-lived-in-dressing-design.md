# Lived-in dressing and the flat's window | 15 December 2026

## Why

Vic played the Desktop build and found parts of the game still empty: the
grass terraces above the harbour, the grass strip between the prologue street
and the bus stop, and the climb to the chapel. The window in Rook's flat
shows a flat colour. The town should feel lived in, not like a stage with
a few props.

## Goals

- The flat's window shows a view: rooftops across the street against the sky,
  with the moon at night. It keeps changing colour through the flat's hours
  (evening, night, blue dawn, grey Sunday) as the plain pane does now.
- The harbour's three terraces read as the back gardens of the houses above:
  washing lines, gorse, a crooked tree, rocks, a fence run, crates near the
  stairs, tufts and flowers.
- The street's grass strip gets flower beds, tufts and a puddle.
- The chapel climb gets wind-bent trees, gorse and rocks along the walls.
- Plants sway in the wind. Lamps and paths stay readable.

## Non-goals

- No new art in this pass. Neon's image quota resets around 19 December and
  Sol is nearly out. After that, brief Neon for a bench, a shed or vegetable
  plot, a cat and gulls, and one or two house fronts for the terraces.
- No new walkable areas or story beats.

## Anti-goals

- Clutter that blocks a path, a door, a stair or a trigger.
- Mush: props in even rows or a repeated stamp. Group in clumps with gaps.
- Haze or glow to fake fullness. Crisp pixels only.

## Constraints

- Existing art only (`game/art/world/props`, `backdrops`). Never plot sprites
  from code. Scripts may only place art.
- Generated maps change only through their builders: `harbour_layout.gd` for
  the harbour and the chapel hill, `build_city.gd` for the street, and
  `build_flat.gd` for the flat.
- The telephone part and the director tint `World/Pane` by its material's
  `albedo_color`. The view must keep that working.
- Frame cost stays near today's: the slowest benchmark view is 2.02 ms.

## Approaches

1. **Existing art now, new art later.** Picked. It fixes most of the empty
   feel today and leaves a short brief for Neon.
2. **Wait for Neon and paint new set pieces first.** Fuller, but nothing
   changes for four days and Google's limits allow few images.
3. **Fill with more particles and light.** Cheap, but it would hide
   emptiness behind haze, which Vic has ruled out.

## Left to the builder

Exact positions, counts and which props go where, within the rules above.
Check every changed spot in game stills, at the camera's real angle.
