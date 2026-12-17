# The Paper Trail | Full chapter review

**16 December 2026 · Writers only · Spoilers through Chapter 8**

[Rehearsal](latch-and-breakfast.html) · [Production plan](chapter-2-preproduction.md) · [Approved choices](chapter-2-options.md)

## Friday sale revision | 16 December

Opus reviewed the kennel scene and planned ending at high reasoning. The earlier scene gave away K72’s fate and made Ada aware of a part of the ward she never saw. The revision reserves the photograph for Kit, lets Kit identify the front pens and gives her the call to the former driver. The ward cards explain why Ada stopped seeing injuries. The two reports, the missed pickup and the financial claims remain separate.

The revised HTML dialogue passed 64 scripted kennel runs covering both card orders, both recollection choices, asking or sitting, both incorrect findings and all four trust presets. In Godot the revised book and dialogue were checked together on the shoulder-first route through the Marsh Road objective. Earlier reviews and timings below refer to prior drafts.

## Rescue fund revision | 16 December

Opus reviewed the revised mystery. The gate establishes Coyle’s rescue, the missing month gives Rook a reason to ask for the date of bill 906, and the county treasurer holds the transfer records independently of Sam. The manifest identifies animals. Silas’s separate finding blames Pike for ordering the sabotage.

A headless run of the rehearsal dialogue covered 64 paths from the latch, varying cottage history, Grace’s request, the seal encounter and choices. Each finished with one private disclosure of the duplicate entry to Kit. This exercised the dialogue logic only. The review and timings below describe the earlier draft.

During the next blind read, ask what would establish that Coyle received the money twice. Check whether the player can keep the bill separate from W42’s missed collection and Pike’s payment.

## Editorial verdict

Ready for a blind read of the [revised rehearsal](latch-and-breakfast.html). Opus and Neon read the whole chapter independently. Both remembered the washhouse towels, the readback, the blanket, the cups and the light in the ward. Both stopped at County Records. Neon suspected Sam early while Opus wanted Rook to notice him sooner. Keep the clues available and let Rook notice what the player has actually checked.

## What the rehearsal asks of the player

The strongest question arrives twice. When Kit trusts Rook, the player has to write down what she actually told Coyle. At the kennel desk the player has to offer Ada the same care, with less comfort in the answer. Kit asking to hear it read back is the payoff. Keep that line exclusive to the private account. On a distant route the washhouse bed and the towels still give Kit a reason to stay at the table.

## Route audit

These are measurements of the incoming HTML draft. The lead writer already knew the solution. The checks used the rehearsal controls in headless Chrome, with selected battle outcomes. They measure script length and opportunities for input. They cannot measure acting, navigation, battle balance or how long a player needs to read.

| Sample | Route | Text advances | Choice menus |
| --- | --- | ---: | ---: |
| Direct | Payment first, no midnight conversation or Grace request, postpone A17, show the driver the dates | 299 | 27 |
| Curious | Report first, breakfast, tell Mum together, compare immediately, ask about the pipe, both cottage pauses, call Grace | 383 | 33 |
| Disrupted | Ask without confiding, wrong bill and finding, return for A17, lose the battle, follow the van, defer Grace | 346 | 35 |

Each displayed line counts once, including lines carrying choices. Summary buttons are separate. The three patterns ran with four cottage histories and both chapel histories. All 24 reached the practice objective. A separate branch check covered every node that displays text, including retry loops and the later visit to Sam. Repeated states were counted once. No game saves were loaded.

## What needs a human read

1. At the latch, record the first suspect before mentioning either brother. At the counter ask what changed. Which part did Sam admit to?
2. Close the papers at the kennel desk. Ask what Ada did on Friday and which animal needs help today. Listen for a claim that she knew about the fraud, or a mix-up between K72 and W42.
3. Before showing the road choices, ask what might happen if the driver signs. If the answer is only that the form is wrong, the urgency still needs work.
4. After the will, ask what Rook actually promised and whether Kit can turn down breeding. Leave the player to find the phone.
5. At the end, ask who knows about the collar and whose name is on the collection request. The vet knows about the collar. The message identifies only the council. The clerk's billing entry is a separate record.

Keep the first run blind. On a second run, change the cottage history and leave the receipt comparison until after dispatch. Check whether Kit feels like the same person with a different boundary.

## Where the player needs room

**County Records.** In each sample the player advances through 25 lines from the correct W42 bill to the receipt choice. Those lines introduce Sam, get Kit on the telephone, identify the supplier, show the buy-back and tell the Wednesday story. Give the player the page when Sam tries to close it. They can check the payments or ask Kit if she remembers the animal. Either way, keep the billing entry visible and let Kit ask for the old cards. The revised rehearsal adds that choice without increasing the direct route’s line count.

**The rescue.** The curious route runs for 27 lines from freeing the blanket to the treatment card. This crosses two natural breaks. Let the player walk home after the van leaves, then open the practice envelope themselves. Keep the phone call from the vet distinct from the call Rook chooses to place after the will. Do not interrupt Kit’s account of where W42 spent the afternoon with another puzzle.

**The handoff to Chapter 3.** Preserve the practice appointment and, where promised, Grace’s place outside. On the morning feed route, Kit is coming off a night shift. Rook hands the pups back to Mum. Kit comes from work to the kennels. Check the walk time in the first build. The optional conversation about the pier needs a private place at the kennels and should remain available after the practice if the player goes there first.

## Continuity before production

* The queue route now asks about the last digit of W42, the one that distinguishes it from W49. On a wrong pickup, Kit keeps the sheet open for a second look.
* The current game still attributes the tobacco to the mayor in [the pre-service fallback](../../game/story/cannery.dlg#L474) and [the case file](../../game/case/case_pages.gd#L35). The player can smell smoke on a coat. Sam owns the pipe. Remove the ownership claim before carrying those saves into Chapter 2.
* [Kit’s second refusal](../../game/story/cottage.dlg#L73) has no separate persistent flag. A general apology works for the two histories that look identical on load. A more specific apology for pressing twice would require new state.
* On the deferred A17 route, the counter summary currently offers the return visit. Once the player opens the kennel book the reminder persists but that button disappears. Keep the investigation available in the world after leaving the desk.

## Neon’s independent read

Neon put Sam first by the end of County Records. That route included the mayor’s denial, the handwriting comparison, Sam’s admission and the pipe question. The billing index and double booking added weight. The later council message reinforced the suspicion. Neon still saw Silas as a plausible participant or protector. This was a simulated read by one reviewer with unusually complete evidence.

**My call.** Keep the comparison available immediately. The player who asks gets a real answer. Test the receipt left in the notebook against the receipt compared at once. If both groups jump straight to Sam, look at how the evidence is grouped before changing what it proves. In particular, the booking mistake is real. Neon read Kit’s demand for a copy as evidence that Sam was about to erase something. The script only establishes that Kit wants the copy first.

**Changes after verification**

* The private courtyard and corridor routes now show the return to the window. The warm choice says when Rook will leave Ada aside. Kit turns away with the handset. Sam’s cuff comes near Wick as he straightens the cord. Rook gets a beat to register who paid whom.
* The dispatch check now offers two W42 entries. The morning transfer is complete. The afternoon collection is still pending. Keep the simpler first match as the introduction to ward numbers.
* After a loss or withdrawal the driver can compare the papers outside the cab. The action no longer assumes he is still at the wheel.
* The will stays visible across the offers. Players who missed Grace still see the council message. Rook tells Grace the council asked for Ada’s things. Nobody claims the caller named the collar.
* Shortcut notes retain Kit’s disclosure. The old collection lead retires after admission. Without the gate walk, taking down Wick’s lead identifies the evening walk.

Keep Friday’s towels, the private readback, Wick facing away at the pen, the cracked cup, the pause on the stairs and the light at the works. These were the moments Neon remembered without needing the outline.

## Opus’s read and the joint decisions

Opus took breakfast, the report, Drownbell with Wick and the Grace call. The first question was why Rook would show Silas both documents. The most consequential one was why anyone would stop at the kennels before a rescue with a deadline. That was also the point the lead read found hardest to explain.

| Question | Decision in the rehearsal |
| --- | --- |
| Does Silas need a third notebook test? | Opus suggested one. Neon preferred the Kit and Ada pair. Keep the pair. Rook watches for recognition when choosing which paper to show first. On the report route they notice that Thursday supplies no hour. |
| Is Sam too obvious or is Rook too slow? | Rook spots the shared initials and the direction of payment. Only a player who has confirmed Sam’s approval hears Rook privately wonder whether he made the call. It never becomes a fact in the file. The Wednesday joke is about wages. Silas’s “Neither of us had to ask” is about dinner. Both can be true. |
| Why stop at the kennels? | It is half eleven and the kennels are on the way. The book tells Kit who bred the animal. No extra tag or invented access requirement. |
| Why intervene? | The active pickup could put W42 in another person’s care with a record that already says he went home. Kit wants someone to take responsibility for his dressing. The next handoff is known. His eventual home is unknown. |
| Why does Kit go back? | She wants to feed the others and see who is still there. Kit knows what Rook read before Rook asks about cover. |
| How does the will affect the mystery? | Rook has just inherited the personal effects. They ask who is collecting them. Only the practice record can identify the caller later. |

**Other changes.** Kit only asks to leave the pier question once. The hurt response gives the toast back quietly. The dock worker can refuse a direct question about the repairs. On routes without Kit’s private account, Rook reacts to the precision of Ada’s weighing. The older book predates Kit’s ward job. The Friday entry keeps the feeding detail without suggesting its collar is the one at the practice. The driver tries recalling his companion and Rook can back out before a battle. The vet has to check where the older dog went.

**Before the three decisions.** Godot’s dialogue parser accepted 165 nodes. A second browser pass ran 48 complete simulations across the four cottage histories and two chapel histories, plus four will shortcuts. The complete runs collectively displayed every node with player-facing lines. They checked the receipt return, wrong selections, the two pending pickups, the Grace reminder, conditional suspicion and the promises to Kit. These were scripted checks of the HTML, with no game-speed or human playtest.

## Decisions approved after review

1. **Approved D.** Rook tells Kit privately that morning if the player takes the opportunity, otherwise at the cottage after the rescue. Kit doubts the placement story. No patient is identified.
2. **Approved D.** The dog who killed Nell is fourteen and living with his foster carer. Meet him in Chapter 3. Keep K72 and W42 distinct. See [the collar and proof](chapter-2-options.md#adas-old-dog--d-approved).
3. **Approved D.** Coyle intercepts genuine returns. The driver knows the foster coordinator at East Quay. W42 needs someone to take responsibility for his dressing. See [the collection route](chapter-2-options.md#what-happens-after-collection--d-approved).

Leave the exact calendar year, Sam’s childhood acquaintance with Rook and the choice of combat companion provisional. Test the new driver exchange before deciding whether a battle still belongs there.

## Integrated rehearsal checks

Godot accepted all 171 dialogue nodes. In Chrome, 192 scripted runs reached the end from the latch. They crossed four cottage histories with eight sets of dialogue choices and six routes past the driver. Checks covered the single ledger disclosure and its timing, Kit’s private account and promise flags, the unsigned collection, East Quay, the tag check, veterinary bed, cancellation, admission and separate buy-back card.

For a blind read, ask who signed yesterday, who was expecting W42 today and who agreed to change the dressing tonight. Then ask what, if anything, ties W42 to bill 906. A player should be able to answer the first three and reject the premise of the last. Gameplay speed, blocking and skip still need an in-game check.

## Final Opus review

Opus read every branch and recommended implementation after four corrections. The apology route introduces the patient before Kit asks to wait. The bills identify litters, and only the kennel book names the breeder. Sam confirms the pen handles feeds but nobody there changes dressings. The old dog’s card shows provisional mark K03. Rook distinguishes him from K72.

The driver will notify East Quay. Kit takes her letter on both exits. The worker’s short route keeps ticket 318 visible and lets the player leave the questions for later. Check the queue pacing on a first playthrough before shortening that introduction.

After these edits Godot parsed 171 nodes without errors and all 192 browser runs passed again. The runs included all three help offers, both letter exits and checks for the dressing answer and distinct kennel marks. Opus reviewed the script before these edits. The next check is in Godot with the scene staged, at normal speed and on skip.
