# Wick in fights and in growth

**In the playable campaign:** Two Taps keeps its original effect through Home. The later growth below was dropped on 24 December 2026. See [current moves and lessons](../../battle/progression.md).

Short design, approved by Vic on 15 December 2026 ("sounds right, run with it").

## Why

Wick is Rook's partner and the centre of the story. In fights she plays like any other friend. Vic wants her to feel special in battle and in how she grows, so players feel she is their partner, not only their strongest creature: the one who notices things, and the one Rook relies on.

## Goals

1. **Her voice in fights.** Wick says short lines during a fight, the way she talks to Rook everywhere else.
2. **Two Taps.** One action only Rook and Wick share.
3. **Growth of her own.** Her signature moves and Two Taps grow through story moments, not only levels.

## Non-goals and anti-goals

- No friendship meter, and no power locked behind kind choices. Canon: "Affection never requires an optimal choice."
- No evolution or new forms. Wick stays Wick (Astra's progression proposal).
- Her lines must not turn into chatter. At most two a fight.
- Chapter 1 stays a little easy (Vic, 15 December). Two Taps must not make the finale a walkover.

## Approaches considered

- **Chosen: build on what fights already have.** Her lines use the passing remarks that opponents already use, with new moments. Two Taps is one more of Rook's actions. Story moments teach moves through the dialogue script.
- A separate Wick bar or resource (flame meter) to spend. Rejected: more to learn in a chapter meant to teach the basics, and it drifts toward a meter.
- Make Two Taps a stronger Encourage. Rejected: Encourage already makes the next attack 50% stronger, so it would be the same action with a new name.

## Design

### Her voice

- Lines appear in the remark bubble over Wick, one at a time, at most two a fight. An opponent's line already showing takes precedence.
- Moments (my call): the fight starts, an enemy plans something big (Deep Breath, a charge), a guard breaks, Study finds a weakness, the friend beside her drops below a third of their health, and the fight is won.
- In Chapter 1 the lines quietly teach: "It's breathing in. Something big's coming." Later chapters can lean on the story.
- Lines live in a data file with several per moment. A fight can add its own in `battles.json` remarks with `"by": "wick"`. They follow the battle speed and text settings like other remarks.
- Writing follows the [dialogue guide](../../story/dialogue-and-text.md) and the [Rook and Wick canon](../../story/rook-and-wick.md): short, familiar, plain facts, varied shapes.

### Two Taps

- Rook's action, named Two Taps. Costs no effort, once a fight, opens from round two, only while Wick is on the field and standing.
- Wick comes back to Rook's side. Any condition on her ends (Burned, Soaked, Shaken, Asleep), and she acts again this round: if she has acted, she gets another turn; if not, she gets two.
- It takes Rook's action for the round, so the choice is when, not whether.
- On stage: Rook's knee-tap pose and the existing two-taps sound, then Wick's flame flares. Reuse art and sound from the quay scene (my call). New art only if the stage needs it.
- Simulated players and the battle pilot learn to use it, so `tools/balance.sh` measures it.

### Growth

- Ordinary moves still come by level.
- **Behind Me** leaves her level list and is taught by a story moment in Chapter 1 (my call): in Pike's scene, as his voice hardens, Wick puts herself between him and Rook. Every route passes that scene. Saves already past it get the move. Saves that learned it by level keep it.
- **Two Taps grows with the story.** Chapter 1 has the version above. Each later chapter or two adds one step from a scene with Rook, for example it also steadies the friend beside her. Steps are written with each chapter, never tied to a choice.
- Astra owns levels and traits, so the growth part gets Astra's review before it ships (my call).

## Left to the builder

- Exact lines, drafted for Vic to read in game.
- How often each moment may fire, and how lines avoid repeating.
- The staging timings and the flame flare.
- Balance numbers before and after Two Taps, shown to Vic before tuning.
