# Dusk | Creature roster ideas

The first two sections describe the game. The design reviews and proposed additions below record earlier ideas.

## Companions

Wick, Gull and Tug join through the story. Seven other friends can join. Reed, Hob and Sparks do not join (decided 24 December 2026).

| Chapter | Name | Species | Types | Joins | Who they are |
|---|---|---|---|---|---|
| 1 | Wick | Wick | Fire / Dark | Story | Rook's partner |
| 1 | Gull | Greywing | Wind | Story | Ada's companion |
| 1 | Crumb | Tinclaw | Rock | Can be missed | The bait pot thief who saves half a biscuit |
| 1 | Brim | Haarmoth | Wind / Dark | Can be missed | The moth that lands on Rook's hat |
| 2 | Reedveil | Reedveil | Wind / Nature | Can be missed | Wait on Marsh Road |
| 2 | Roseshore | Roseshore | Water / Rock | Can be missed | Copies Wick on Marsh Road |
| 2 | Maplebur | Maplebur | Nature | Can be missed | Follows the biscuit tin on Marsh Road |
| 3 | Moss | Cairnram | Nature / Rock | Can be missed | Met while retracing the old search |
| 5 | Tug | Breakwater | Ice | Story | A former working animal the harbour crews know |
| 6 | Clover | Thistlehop | Nature / Wind | Can be missed | The vegetable thief from Ada's garden. Built: `garden_clover` in Chapter 6, no fight |

See [Marsh Road](../game/story/road_wildlife.dlg) and the [encounter data](../game/data/battles.json) for the wild friends.

## Scope

The planned roster has 28 battle species including Wick. Count a species once regardless of how often it appears. Exclude overworld-only creatures such as Pip and the littermates. A battle species can join without being fought.

Vic may expand to **40 battle species** later. The [12 expansion candidates](#optional-expansion-to-40) are saved for consideration. Vic has not committed to expanding. At eight poses each, 28 species need 224 battle frames and 40 need 320, before overworld and scene-specific art.

The [species data](../game/data/species.json) includes 19 species. Each has its own [weaknesses](battle/weaknesses.md). Gutterjack remains a proposal for Electric.

| Species | Types | Friend or example use |
| --- | --- | --- |
| Wick | Fire / Dark | Partner |
| Tinclaw | Rock | Crumb |
| Drownbell | Water / Dark | Cannery |
| Haarmoth | Wind / Dark | Brim |
| Greywing | Wind | Gull |
| Kilnback | Fire / Rock | Battle data only |
| Fenlure | Nature / Water | Coyle |
| Cairnram | Nature / Rock | Moss |
| Thistlehop | Nature / Wind | Clover |
| Bellfry | Wind / Rock | Pike |
| Rivetusk | Rock | Cannery gate |
| Briarhound | Nature / Dark | Marsh Road driver |
| Sootmouse | Fire | City |
| Cindermoor | Fire / Nature | West Road wall |
| Steamussel | Water / Fire | Quay matches |
| Reedveil | Wind / Nature | Marsh Road |
| Roseshore | Water / Rock | Marsh Road |
| Maplebur | Nature | Marsh Road |
| Breakwater | Ice | Tug |

Numbers in the proposals preserve the original pitch order. They are not game IDs. Across all 28, counting both types, Nature appears 9 times, Dark 8, Rock, Water, Fire and Wind 7 each, and Ice and Electric once each.

## Chapter 1 and 2 design review

Vic approved the six designs below. Each has eight battle frames, two overworld idle frames, a gesture, prototype battle data, move effects and borrowed sound cues. See the status table above for current roles. Kilnback already has an approved design and battle frames.

Vic chose on 14 December to let Sootmouse, Cindermoor and Steamussel visit Ada's bowl for practice fights in Chapter 1. Their story debuts stay in Chapter 2.

[Review all 66 frames](../art/reference/creatures/chapters_1_2_poses.png) in table order. Each row shows idle, breathe, windup, attack, cast, guard, hurt, faint, two overworld idles and a gesture.

| Chapter | Reference | Approved design | Signature move |
|---|---|---|---|
| 1 | [Thistlehop](../art/reference/creatures/thistlehop_ab.png) | B, swept ears leave space for the jump | Springheel at level 7 braces the user after hitting |
| 1 | [Bellfry](../art/reference/creatures/bellfry_ab.png) | B, stone brow and scalloped wings for the chapel | Echo Chamber at level 8 applies Exposed |
| 2 | [Briarhound](../art/reference/creatures/briarhound_ab.png) | B, greying beard and paired rose hips | Thornbound at level 10 applies Exposed |
| 2 | [Sootmouse](../art/reference/creatures/sootmouse_ab.png) | A, glowing cheeks and match tip | Cinder Scatter at level 8 applies Weakened |
| 2 | [Cindermoor](../art/reference/creatures/cindermoor_ab.png) | A, rounded gorse silhouette for curling up | Smouldercoat at level 9 braces the user |
| 2 | [Steamussel](../art/reference/creatures/steamussel_ab.png) | A, low blue shell with a bright orange seam | Scalding Jet at level 9 applies Burned |

## The 20 proposed additions

Give each animal a recognizable silhouette and a life outside combat. Keep armour, glow and ornament restrained. Present A and B side by side for Vic before sprite production. Check the [storyboard](story/storyboard.md) and [Chapter 2 options](story/chapter-2-options.md) before assigning any animal to the case.

### Chapter 2 | The Paper Trail

**07. Briarhound** | Nature / Dark | Uncommon | Physical attacker | Thornbound

A lean wolfhound with rough brambles over the shoulders, uneven muzzle fur and pale amber eyes. Watchful until it knows someone, then deeply affectionate. An older breed Ada raised. Vic chose [Barney B](../art/reference/creatures/barney_ab.png) for the old dog in Chapter 3. Keep his tawny coat, pale paws and broad beard. He stays with his carer. See the [rug study](../art/reference/creatures/barney_rug.png).

**08. Sootmouse** | Fire | Common | Fast support | Cinder Scatter

A charcoal dormouse with huge ears, sooty paws and a thick matchstick tail. Its cheeks glow as it stores heat. Fearless enough to sleep beside a busy bakery oven. Let players spot one at a cottage hearth before they find a colony by the cannery furnaces.

### Chapter 3 | The Missing

**11. Skerrit** | Wind / Rock | Common | Fast physical attacker | Quarry Dive

A territorial coastal peregrine with dark hooked talons and pale limestone markings under slate wings. Its folded feathers overlap like roof tiles. Nests on lighthouse cliffs and quarry walls. Give it a tight, steep dive distinct from Greywing's flight.

**12. Mirehart** | Nature | Rare | Defensive support | Green Shelter

A slender reddish marsh deer with cream markings. Moss, reeds and small white flowers hang from broad antlers. Locals consider a dawn sighting lucky. A doe shielding her fawn could make a quiet optional encounter.

**13. Knotter** | Water / Nature | Common | Physical support | Tangle Toss

A muscular river otter with long whiskers, cream throat and broad tail. It steals bait and weaves discarded fishing line into its den. Let players free one caught in its own collection. Its playful physical style separates it from Fenlure.

### Chapter 4 | The Fire

**14. Fluewing** | Fire / Wind | Uncommon | Fast special attacker | Updraft

A chimney swift with sickle wings, rust-red throat and black feathers that spark on sharp turns. Flocks circling old brick chimneys outside the hearing room establish the city's skyline.

**15. Gutterjack** | Electric | Common | Disruption specialist | Cheap Shot

A hunched urban rat with long forearms, ragged ears and a pale stripe from nose to nape. Its stripe lights up just before the signal lamps do. Cautious and loyal to its colony under the railway platforms. A child feeding one behind a shop or a face-washing idle could soften its reputation.

### Chapter 5 | The People We Trust

**16. Breakwater** | Ice | Uncommon | Physical tank | Breaker Wall

A massive walrus with blunt tusks, weathered folds and barnacled shoulders crusted with frozen spray like wave-worn rock. Fishing crews relied on its strength to refloat stranded boats. One crew still brings it fish every Friday.

**17. Rivetusk** | Rock | Uncommon | Physical bruiser | Ironroot

A stocky boar with reddish bristles, iron-rich deposits across the brow and uneven metallic tusks. Stubborn and sociable. Quarry workers once used them to locate mineral deposits. A likely choice for Coyle's handlers.

Vic chose [Rivetusk A](../art/reference/creatures/rivetusk_ab.png) on 19 December 2026. The [eight battle poses](../game/art/world/battle/rivetusk/) and [idle and sniff frames](../game/art/world/chars/rivetusk/) are ready. Coyle's lad brings a level 17 Rivetusk to the optional cannery fight. It uses Pry and warns of Slate Charge with two stamps.

**18. Ashmane** | Fire / Nature | Rare | Mixed attacker | Scorching Gallop

A dark working horse with copper hair, a mane like burnt autumn grass and heat rising from its hooves. Show a well-kept cart horse on the farm road early so players recognize the condition of one they later find in a transport stable.

**19. Clattercap** | Dark / Rock | Uncommon | Status tank | Rattle Down

A shy burrowing badger with a broad skull, long claws and overlapping mineral plates. Its back clicks as it moves. Beneath the works, someone could mistake that sound for footsteps in a disused shaft.

### Chapter 6 | What Ada Knew

**20. Veilfin** | Water | Common | Fast special attacker | Mirror Current

A translucent silver fish with lace-like trailing fins and faintly visible organs. Schools gather in shallow pools at low tide and scatter as someone approaches.

**21. Bogmantle** | Nature / Dark | Rare | Special tank | Peat Sleep

A huge flattened toad with orange eyes beneath a garden of moss, mushrooms and marsh grass. Older animals may stay in one patch for decades. Walkers occasionally step on one thinking it solid ground.

**22. Keening** | Wind / Dark | Rare | Special attacker | Last Lament

A solitary grey heron with a long crest, dark legs and trailing neck feathers. Introduce its cry chapters before the bird appears. Searchers might mistake it for a distant person in distress. Keep essential evidence accessible with sound off.

**23. Undertusk** | Water / Dark | Exceptional | Physical attacker | Blackwater Bite

A powerful marine mammal with a leopard seal's outline, an ancient toothed whale's pale jaw, black eyes and scarred shoulders. Let players hear that a foster family took it home before they find an old, exhausted animal in a flooded enclosure. An optional rescue. Check its silhouette against Drownbell.

### Chapter 7 | The Cost of Truth

**24. Hearthbear** | Fire | Exceptional | Bulky physical attacker | Furnace Grasp

A brown bear with cinnamon shoulders, a golden chest patch and visible heat in its breath even in rain. Families in remote settlements once sheltered beside them in winter. One is being shipped out of Greyhallow.

**25. Saltwing** | Wind / Water | Uncommon | Fast support | Following Wind

An albatross with narrow dark blue wings, a weathered cream body and salt crystals around its beak. Dockworkers recognize individual birds that follow their boats for hundreds of miles.

**26. Cragwyrm** | Rock / Nature | Rare | Physical wall | Stonecoil

A timid, low reptile with granite scales and yellow lichen, inspired by armadillo lizards and slow worms. It curls into a nearly perfect circle to guard itself. One hides among cargo from the crumbling coast.

### Chapter 8 | The Last Light

**27. Lanternhart** | Fire / Wind | Exceptional | Special attacker | Beacon Flare

A charcoal crane with a secretary bird's stance, white face and fan of copper feathers that lights when spread. Put its silhouette on stamps and old lighthouse signs long before players see a living bird.

**28. Stillwake** | Water / Nature | Exceptional | Defensive support | Quiet Waters

A gentle giant with a basking shark's broad back, a manatee's rounded form and pale sensory tendrils. Kelp and shellfish grow along its back. Older residents remember the same visitor returning to the bay when they were children. A peaceful optional encounter near the ending or in the epilogue.

## When expanding

The original shortlist for concept work was Briarhound, Bogmantle, Ashmane, Mirehart, Keening, Stillwake, Sootmouse and Hearthbear. Introduce companions early enough to enjoy them. Before choosing any expansion candidates, check which habitats, combat roles and ordinary relationships with people are still missing.

## Optional expansion to 40

These 12 concepts would add 96 battle poses plus overworld sprites, moves, effects and encounter work. The proposed chapter numbers describe first encounters. Some species could appear in the scenery earlier. The initial design shortlist is Hushowl, Bellfry, Thistlehop, Loomwidow, Glasscoil and Crownshrimp.

### Chapter 1 | The Funeral

**29. Thistlehop** | Nature / Wind | Common | Speed specialist | Springheel

A small, long-legged hare with leaf-shaped ears, cream paws and a spherical dandelion tail. When startled, it sheds a trail of seeds before delivering a powerful kick. Nervous but curious, it raids cottage gardens along the meadow paths. Let players spot the vegetable thief before their first optional battle.

**30. Bellfry** | Wind / Rock | Uncommon | Evasive support | Echo Chamber

A sociable long-eared bat with a pale face, mineral deposits on its shoulders and wings that fold like slate. Colonies roost under bridges and church roofs. When the chapel bell rings at Ada's funeral, several stone gargoyles could unfold their wings and scatter.

### Chapter 2 | The Paper Trail

**31. Cindermoor** | Fire / Nature | Uncommon | Defensive support | Smouldercoat

A sleepy, stubborn hedgehog with a cream belly and burnt-orange tips on dark spines like scorched gorse. It curls into a ball and radiates heat when frightened. Look for it among heather and dry-stone walls. During dry summers families leave water in shallow dishes outside their gardens.

**32. Steamussel** | Water / Fire | Common | Special tank | Scalding Jet

A temperamental blue mussel with an iridescent black shell, vivid orange interior and powerful muscular foot. Steam escapes between the ridges when it stirs. It thrives in warm tidal pools and boiler channels. Cannery workers regularly clear whole colonies from the outlets.

### Chapter 3 | The Missing

**33. Loomwidow** | Nature / Dark | Rare | Status specialist | Mourning Lace

A patient orb-weaver with pale leg joints and white lace patterns on its rounded black abdomen. Fog beads on great webs stretched between reeds and old fishing posts. Locals once gathered abandoned silk to mend fine fabrics. A mother guarding her egg sac could be an optional encounter near a derelict cottage.

**34. Shalehide** | Rock / Water | Uncommon | Ambush attacker | Shale Sweep

A territorial ray with a broad back like overlapping wet shale, a cream underside, raised eyes and a narrow tail. Its flat outline disappears against the seabed in sheltered pools. A fisherman could recognize one just as Rook steps onto what looks like a rock.

### Chapter 4 | The Fire

**35. Lamplouse** | Fire / Dark | Common | Special support | False Light

A sociable beetle with amber wing covers, black legs and a steady golden glow behind plates like a lantern frame. Colonies gather near old streetlights, basements and railway tunnels. Before electric lighting, locals kept them in ventilated glass lanterns. On dark evenings a few might follow Wick's tail.

### Chapter 5 | The People We Trust

**36. Glasscoil** | Rock / Fire | Rare | Special attacker | Molten Mirror

A placid snail with a translucent smoky spiral shell threaded with amber. Each fracture regrows in a unique pattern. A trail of cooling minerals marks its passage around abandoned furnaces and glassworks. Children collect naturally shed fragments. Someone in town could wear a polished piece as a pendant.

**37. Brineveil** | Water / Wind | Rare | Fast special support | Drift Current

A translucent pale-blue drifter inspired by the Portuguese man-of-war and moon jellyfish. A crescent sail lifts its trailing ribbons above the waves, sometimes carrying it airborne in a storm. Look for it offshore and around sea caves. After storms, neighbours gather to return stranded colonies to the water.

### Chapter 6 | What Ada Knew

**38. Hushowl** | Wind / Dark | Rare | Precision attacker | Silent Descent

A silent barn owl with a heart-shaped pale face, charcoal mantle and black eyes ringed in muted gold. It watches from rafters in barns and ruined chapels. Local folklore says a Hushowl at the window means someone inside is keeping a secret. Let players glimpse one several chapters before meeting it.

**39. Whistlecrag** | Wind / Rock | Uncommon | Disruption specialist | Faultline Chorus

A competitive, angular cricket with powerful hind legs. It rubs two ridged stone wing plates together to whistle across quarry walls and cliffs. Each colony has a distinct call. Experienced workers can find their bearings in fog by listening. Give players a visible landmark too if navigation depends on it.

### Chapter 7 | The Cost of Truth

**40. Crownshrimp** | Fire / Water | Exceptional | Physical attacker | Flashboil

A bold crustacean inspired by mantis and pistol shrimp. Burgundy armour, ivory markings and a crown of antennae frame independently moving eyes. Its smooth ceramic-like forelimbs glow just before a strike. Fishermen keep outdoing one another with tales of giants in tidal caves and shipwrecks. Players could discover that some estimates were accurate.

### Roster check

With all 12 candidates, Nature, Fire and Wind appear 12 times each, Dark, Rock and Water 11 each, and Electric and Ice once each. The cumulative roster including Wick would reach 7, 12, 19, 22, 28, 34, 38 and 40 across Chapters 1 through 8. Optional encounters and recruitment choices affect who actually joins.
