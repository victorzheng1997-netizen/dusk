# Save hardening | design | 15 December 2026

Vic approved this on 15 December ("yeah run with it").

## Why

Saves already survive a crash mid-write, unreadable files and old versions,
and a probe of 138 real saves damaged 13 ways found nothing that breaks the
game. Three gaps remain: a damaged save loses all progress, a failed
autosave is silent, and damaged saves load with impossible parties.

## Goals

1. **One earlier copy.** Each save keeps the previous good one beside it
   (`save.json.prev`). If the current file can't be opened, Continue, Load
   and the slot list use the earlier copy, and the game says once, when it
   opens: "Your last save was damaged, so this is the one before it."
2. **Say when saving fails.** A failed autosave shows "Couldn't save. Your
   disk may be full." once, and not again until a save succeeds. The pause
   menu's Save shows the same plain words instead of the engine's.
3. **Tidy damaged saves on load.** Wick is always in the party (moved back
   from Ada's, or rejoining at the party's highest level, at least 12). Each
   friend appears once. The party never exceeds four; extras rest at Ada's.

## Non-goals and anti-goals

- No cloud saves, no more than one earlier copy, no new save version.
- Never overwrite a good earlier copy with a broken current file.
- Tests never touch the player's real saves.

## Approaches

- **Earlier copy:** copy the current good save aside before swapping in the
  new one (chosen in the build; the save itself is never missing, so
  recovery only applies to a file that is there but damaged, and a save
  the player deleted stays deleted), versus moving it aside (one rename, but
  a moment with no save, and deleted saves would come back), versus several
  generations (more files for little gain).
- **Tidying:** in `SaveSystem.load_state`, after the existing checks
  (chosen; one place every loader passes), versus in each caller.

## Left to the builder

Exact message placement (the dialogue toast), and test details.
