# Traits | design

14 December 2026. By Claude, from Astra's trait proposal. See the [current traits](../../battle/progression.md#traits). Vic chose two traits to pick from in Chapter 1, over one fixed trait.

## Why

Choosing four moves made the time between fights matter. A trait is one more choice of the same kind: a small, always-on habit that changes how a friend is best used.

## Approaches

| Way | For | Against |
|---|---|---|
| **Two to choose from now (Vic's pick)** | A real choice in Chapter 1, on the page players already use for moves | Eight traits to build and balance |
| One fixed trait now, a choice from level 20 (Astra's draft) | Simpler | Nothing to decide until a later chapter |

Astra's third trait at level 30 and traits for opponents stay for later.

## The eight

Astra's ideas, brought up to date with the current fight rules.

| Friend | Trait | What it does | Shows its name |
|---|---|---|---|
| Wick | Low Light | Hits 15% harder at half health or less | No |
| Wick | Faithful | Takes 15% less from hits meant for her partner, after Braced or Cover | No |
| Gull | Lookout | Hits 20% harder on an enemy winding up a big move | No |
| Gull | Sea Legs | Shakes off the first condition put on it each fight | Yes |
| Crumb | Hard Shell | The first hit it takes each fight does 20% less | Yes |
| Crumb | Salvager | The first time an enemy's guard breaks each fight, +1 effort, if there's room | Yes |
| Brim | Soft Wings | Takes 15% less from physical hits while above half health | No |
| Brim | Dust | Its first move each fight that weakens enemies lasts a round longer on all of them | Yes |

## Astra's review

Astra reviewed the first draft. Changes taken: Sea Legs covers any condition, as soaking alone never comes up against Haarmoth or Ferris. Wick starts with Low Light, since she fights alone in the first fight. Faithful only cuts hits redirected to her. Dust covers everyone its move weakens, not whichever enemy came first. Salvager waits if effort is full. Hard Shell only counts direct hits, not burns.

Testing changed one more. Astra's Lookout took an extra guard from an enemy winding up. Even once a fight, spamming Ember Flick and Squall then beat Pike 76% of the time, against 62% without it, so it became a damage bonus, which leaves that at 58%.

## Rules

- Every friend has two. The first is chosen when they join. Swap freely outside fights.
- A trait works while its friend is on the field. Called friends from Ada's don't use theirs.
- Damage traits are in every preview, so the number shown is the number dealt. They don't announce themselves, because they'd go off on every hit.
- A once-a-fight or once-a-round trait pops its name over the friend when it goes off, in gold, like a level up.
- Astra's limits: no randomness, nothing above 20%, one sentence each.

## The page

The moves page gets a fifth row under the four moves: **Trait**. Choosing it switches to the other one. The panel beside it says what the highlighted trait does.

## Saves

`trait` is a new optional field on each friend. Old saves get the first trait. The save version stays at 2.

## Win rates

Casual player, first try, resting, 500 runs a row. Ferris, Pike and Drownbell.

| Set | Wick and Gull | All four |
|---|---|---|
| First traits (the default) | 85%, 99%, 91% | 91%, 100%, 97% |
| No traits | 83%, 99%, 91% | 87%, 100%, 98% |
| Second traits | 89%, 99%, 94% | 94%, 100%, 99% |

No change is above 4 points, inside Astra's 8. Run them again with `tools/balance.sh --traits=gull:sea_legs` (or `none`).

## Checks

- A test for each trait, including its limit, and that the preview matches.
- Thousands of random fights with random traits never get stuck or lie.
- Before and after win rates for all six fights, with each trait on its own.
