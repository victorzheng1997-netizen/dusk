# Creature calls

Every species has a call in `game/audio/calls`, played by `BattleFoley` as `call_<species>`. All come from CC0 1.0 recordings, checked on each page on 21 December 2026. The Freesound edits use the high quality MP3 previews.

- **As a fight opens**, the other side calls, 0.55 s apart, and Rook's first friend answers (`greet` in `battle_stage.gd`).
- **A friend** calls as it comes in, when a helper arrives from Ada's and, 3 dB softer, when it gets back up.
- **Anyone who goes down** calls once more, lower (84%) and 5 dB softer.

| Species | Recording | Edit | Length |
| --- | --- | --- | ---: |
| Wick | Mrthenoronha, [Barking 2](https://freesound.org/people/Mrthenoronha/sounds/420449/) | One bark, 94% speed | 0.62 s |
| Tinclaw | SecureSubset, [Insect Animal Growl Chitter](https://freesound.org/people/SecureSubset/sounds/800277/) | A chitter, then `pinch` for the claw | 0.66 s |
| Drownbell | craigsmith, [G12-28-Seal Bark](https://freesound.org/people/craigsmith/sounds/437960/) | A seal at 84% speed with the funeral bell far under it | 1.25 s |
| Haarmoth | TurboFool, [Light Wing Flap](https://freesound.org/people/TurboFool/sounds/561009/) | Wingbeats at 130%, with a faint chirp from Bellfry's bat | 0.64 s |
| Greywing | Rango Mango, [Seagull Ambient 7](https://opengameart.org/content/solo-seagull-sound-effects) | One cry at its own pitch. Mourning Cry uses the same bird, slower | 0.66 s |
| Kilnback | iwanPlays, [Tiny Croc Chirp](https://freesound.org/people/iwanPlays/sounds/511430/) | A young crocodile at 62%, over `banked_coal` | 0.74 s |
| Fenlure | D.jones, [Alligator Growls 02](https://freesound.org/people/D.jones/sounds/527844/) | A growl at 120% and `burble_01` from rubberduck's [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) | 0.78 s |
| Cairnram | saha213131, [goat2](https://freesound.org/people/saha213131/sounds/691476/) | One bleat at 88% | 0.82 s |
| Thistlehop | RICHERlandTV, [Guineapig](https://freesound.org/people/RICHERlandTV/sounds/435748/) | Two rising squeaks at 92% | 0.76 s |
| Bellfry | Garuda1982, [bat echolocation at 0.07 times speed](https://freesound.org/people/Garuda1982/sounds/755272/) | Bat calls at 170% and a stone step | 0.56 s |
| Rivetusk | JarredGibb, [Pig - Grunt and Squeal 4](https://freesound.org/people/JarredGibb/sounds/233177/) | One grunt at 82% | 0.90 s |
| Briarhound | v23, [Angry big dog barking](https://freesound.org/people/v23/sounds/440866/) | One deep bark at 88% | 0.42 s |
| Sootmouse | egomassive, [Rat](https://freesound.org/people/egomassive/sounds/536753/), from shyguy014's [Mouse Squeaks](https://freesound.org/people/shyguy014/sounds/463789/) | One squeak at 108% | 0.50 s |
| Cindermoor | ffdown, [Hedgehog smell and run](https://freesound.org/people/ffdown/sounds/570301/) | Two huffs at 74% | 0.92 s |
| Steamussel | rubberduck, [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) | `shell_up`, `burble_02` and a hiss from `gust` | 0.80 s |
| Reedveil | inspire153, [Haigur-1](https://freesound.org/people/inspire153/sounds/825293/) | One heron's croak at 97% | 0.50 s |
| Roseshore | craigsmith, [G12-28-Seal Bark](https://freesound.org/people/craigsmith/sounds/437960/) | Another seal, raised to 142% for a pup | 0.62 s |
| Maplebur | fthgurdy, [Angry hedgehog sniffing 1](https://freesound.org/people/fthgurdy/sounds/528183/) | Quick sniffs at 125% with a very quiet squeak | 0.60 s |
| Breakwater | Diim_1, [Growling Sea Lion](https://freesound.org/people/Diim_1/sounds/849186/) | One growl at 78% | 0.84 s |

Each is mono 44.1 kHz 16-bit PCM, filtered and faded at both ends, with its loudest 50 ms at -31 dBFS RMS, level with the softer moves. Sample peaks stay under -15 dBFS and the players add 8 dB, as for the [moves](battle.md).
