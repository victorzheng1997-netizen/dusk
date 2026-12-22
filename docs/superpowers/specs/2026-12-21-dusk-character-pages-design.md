# Character pages in Rook's notebook

Approved by Vic, 21 December 2026. First batch: Ada, Bryony, Pike, Kit and Wick. Rook, Pip and Grace, the stories, the new layout and twelve more people were added the same day.

**Why.** Rook is a detective, so the notebook should say who people are as well as what they did. It is there for fun and world building. Nothing in the story, no reward and no score depends on reading it.

**What the player sees.** On the People tab, confirm opens a full page for anyone who has one. The left page stays put: name, taped photo, quick facts, small objects and the faces of people they know. The right page turns through sections (Before, What they're like, Stories, Lately) with tabs on top. Stories and corrections sit on taped cards, and remarks have a face and a speech bubble. Left and right turn the pages, up and down go to the next person, back returns to the list.

**Who gets the most.** The people closest to Rook: Rook, Wick, Ada, Kit, Pip and Grace. Each has four facts and at least three stories. Gull and Jean come next. Everyone else gets a shorter page, with a story or two where one fits. Stories are spread over the chapters so there is something new to read late in the game.

**Pip never speaks and Rook never guesses his thoughts.** His page says what he does.

**Rules**

- Notes come from what happened on screen or from Rook's own memories and the approved histories. If Rook couldn't have written it down, it stays out. Writers' secrets stay out.
- A page grows. New notes join the old ones. When Rook was wrong, the old line is crossed out and stays readable, and the correction follows it.
- A NEW tag marks a person whose page has changed, with a small dot on the People tab. It clears once the player has turned to the new notes. No pop-up.
- Old saves fill in from the flags they already have.
- People without a page keep their short note. Creatures stay in the Field Guide and Party pages.

**Approaches.** (1) On-screen facts only: safe, but a recap. (2) Those plus Rook's memories: new lore with no new scenes. (3) Both, plus things to find in the world: needs new scenes and art. Vic picked 2. 3 can follow.

**Build calls.** Notes live in `game/data/profiles.json` so writing never touches code. The short lead on the People tab stays in `case_pages.gd`. The page uses the painted busts and the notebook's own paper and hand. Ada joins the People tab from the arrival in Chapter 1.

**No page.** Coyle's lad, the dispatch clerk, Mrs Vale and the Marsh Road driver keep a short note.

**Left for later.** Lore to find in the world.
