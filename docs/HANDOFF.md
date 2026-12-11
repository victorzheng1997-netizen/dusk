# Handoff: Dusk, 2026-12-11

For the incoming head dev (Astra). Read `AGENTS.md` first: its rules bind
every agent. Then this page, then the plan.

## What Dusk is

Vic's original, story-first creature RPG for adults. A detective, Rook
(gender-neutral, they/them), and their partner of several years, Wick (a
fire and ghost hound), work a case in a harbour town run by a corrupt mayor.
Creatures never talk: testimony is behaviour Rook reads. Fighting shady
townsfolk shakes clues loose. Godot 4.7.2, 2.5D in the Octopath style:
block-built 3D with pixel textures, billboard sprite characters, side-on
battles. Target: 60 fps at 1080p on a base M1 MacBook Air.

- Story and cast: `docs/superpowers/specs/2026-12-10-dusk-chapter-1-design.md`
- 2.5D design: `docs/superpowers/specs/2026-12-11-dusk-hd2d-design.md`
- Art rules: `docs/art/hd2d-style-guide.md`
- Current plan: `docs/superpowers/plans/2026-12-11-dusk-hd2d-slice.md`

## Where things stand

Branch `hd2d` (pushed to origin, private repo `dusk`). `main` changes only
with Vic's OK. 207 tests pass.

- **Milestone 2, chunk 1 (talk and examine): done and reviewed.** NPCs
  (Tobias, the lad, Gull), examine and step triggers, dialogue, case file,
  the lad's crate barricade gating the east quay.
- **Look pass 3: done.** Moon glade on the water, glow and grade, wind sway,
  normal maps from Sol's height maps, the night sky over the hill, set
  dressing, pixel particles, contact shadows, rain (`--dev-weather=rain`).
- **Next: chunk 2, the lad fight, side-on.** Written out step by step in the
  plan (Tasks 2.1 to 2.4). Sol still owes side-view battle sprites for Wick
  and Tinclaw (idle, attack, hurt); a stand-in Tinclaw is specified.
- Then chunk 3 (Gull and the ending), 4 (saves v2, bot, reachability),
  5 (final art swap-in).

## Vic's decisions (don't reopen without asking)

- Befriending replaces capture. The party holds 4.
- Wick is the mature form only: tall, lean hound, feathered tail, candle
  flame tip. Never the round baby form. Portraits must read calm and kind
  at neutral; only "sad" droops.
- Approved designs: Rook B and Wick B overworld sprites, the 48-colour
  master palette, sky B (cloud banks). Tobias A, the lad B and Gull B were
  picked by Claude when Vic said to pick.
- Camera stays at a 32 degree pitch; the sky is a reveal from the hilltop.
- Look: crisp, not hazy (no full-frame bloom, faint fog). Motion and
  particles move in whole texels with hard alpha.
- Names are placeholders. No em or en dashes in game text, docs or commits.

## How the team works

- **Vic directs** and judges by eye. Report as a clip plus a few stills,
  then a short list, then questions last. Offer key designs as A and B.
- **Sol** (GPT-6.2 Sol, Codex) paints: image-generation references, then
  palette-mapped and hand-cleaned in PhotoCraft. Code never draws sprites.
  Sol's briefs must be self-contained (exact file names and sizes, the art
  checker command, "do not commit", "delete intermediates").
- **Credits:** every commit carries a `Co-Authored-By` line per model whose
  work is in it; new models get a line in `CREDITS.md`.
- **Keep Vic's Mac clean:** delete intermediates; tools clean up after
  themselves. Time-box tooling to about ten minutes, then ship and report.

## Tools

- `tools/dev.sh`: import, rebuild the harbour if its sources changed, run the
  tests (about 9 s). `tools/test.sh --only=name` for a subset.
- `game/maps/harbour.tscn` is generated from `game/world/harbour_layout.gd`
  by `game/tools/build_harbour.gd`. Never hand-edit it.
- `tools/shoot.sh shots/x.json out/`: clip and stills from a shot list
  (teleport, walk_to, wait, still, weather, dialogue). Use teleport between
  areas: walk_to stalls on blocked routes. A watchdog stops runs at 240 s.
- `tools/bench.sh`: frame cost per view against `tools/bench_baseline.json`.
- `python3 tools/art/check_world_art.py --root game/art/world --palette art/palette/master_palette.txt --require all`

## Open items

- Is 60 fps on a base M1 Air real? Unmeasured (this Mac is an M5 Max:
  slowest view 1.75 ms).
- Deferred minors from the chunk 1 review, in
  `.superpowers/sdd/2026-12-11-dusk-hd2d-slice/progress.md`: quay steps
  don't fire if Gull is befriended while Rook stands in the box (chunk 3);
  Rook slides 0.1 to 0.4 m when a dialogue opens (Vic's call).
- Unused art: chimney smoke frames (our roofs have no chimneys yet).
- Not done from look pass 3: a rim light on the characters.
- The 2D `vertical-slice` branch waits on Vic's OK to merge into main.
