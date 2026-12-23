<img src="assets/icon.svg" width="64" height="64" alt="">

# Dusk

**Play the beta:** [for Mac](https://github.com/victorzheng1997-netizen/dusk/releases/latest/download/Dusk-Mac.zip) or
[for Windows](https://github.com/victorzheng1997-netizen/dusk/releases/latest/download/Dusk-Windows.zip) (64-bit Windows 10 or 11).
Unzip it and read START HERE. Your computer will ask before opening it the
first time, and START HERE shows what to click. The rest of this repository,
including the files in `docs`, gives away the whole story.

The [master design guide](docs/DESIGN.md) sets the direction for every chapter. See the [art and camera guide](docs/art/hd2d-style-guide.md#camera-direction) for Chapter 2’s camera angles and when to use them.

Dusk is the working title of a story-driven creature RPG set in Greyhallow.
The game runs in Godot 4.7.2. Choose New Game for the full
seven-part prologue. After the pier, six-year-old Rook comes downstairs
during a storm. Walk to the star by Ada and press J. Later, explore
Greyhallow, help Grace with the search and tell Ada about the move.
After the five o'clock feed, find the bus ticket and use the front door
by the boots. Follow Rook and Wick through their years in the city.

Continue keeps the opening your save started with. Once you've finished
the full prologue, press K during the first part of a new run to choose
a goodbye and skip to the funeral.

Nine years later, Rook and Wick return for Ada's funeral. From the bus
stop walk right, then up the path to the chapel. Face the doors and press J.
After the service, leave by the centre aisle. Ada's grave is east of
the chapel. The two lamps mark the way down to the quay.

From an earlier save you can visit the
quiet churchyard at the top of the harbour steps. Kit waits to the
right of Ada's cottage. Face a doorway, stairs or a front mat and press
J to change rooms.

West of the pier, the Drowned Lantern is open. Talk to Bryony at the
bar for the key to Room Three. Both Bryony and Lettie remember the
night Ada died. Press I and use left and right to switch between
Evidence, People, Places and Deductions. On Evidence, mark two clues
with J, then press J again to connect them. K undoes the last mark.
You can review a deduction without replaying the conversation.

Visit Kit and search Ada's downstairs desk. Once Gull recovers the
boards and you have Ada's note, follow the planks east from the quay.
Face the path and press J to enter the salt marsh. You can walk around
the wild creatures. If you approach one, watch how it reacts to Rook.

Beyond the marsh gate, head east to the cannery. Pike wants to see
what you found on the pier. The tea under the awning restores your
party between fights. Check the ledger in the office to finish Chapter 1.
Examine the ledger again and choose **Chapter 2 · The Paper Trail**.
Walk home, then use the west end of the quay to reach County Records.
Ada's kennels are through the gate beside the cottage. The northern
boardwalk in the salt marsh leads to Marsh Road. Follow the case file
for the next stop. Continue resumes on the map where you saved.

When a chapter ends, talk to Wick to start the next one. Chapters 3 to 8
follow the case through West Road, the city, the kennels, the cannery and
the pier. In Chapter 7 you choose one of two rescues, and both lead to the
last chapter and *Home*. For Chapters 6 and 7, find Wick at the kennels.

The board west of the inn lists three optional jobs. Trade tickets at
the striped stall for lunch or a lesson, or ask for a practice bout.
Reedveil, Roseshore and Maplebur live along the verge. You can pass
all three and resolve the driver's stop without a fight.

In battle, press Up from the top row of moves for Switch, Befriend or
Leave. Switching costs a turn unless a companion has fainted. Befriend
works at half health or less with the right approach. Leave ends a wild
encounter immediately. Check the party with Esc and rest at the inn
to bring everyone back to full health.

Use the arrows or WASD to move and hold Shift to run. Face a person or
object and press J to interact. I opens the case file, K goes back and
Esc opens the pause menu. Choose Options there to change graphics,
sound, text, display settings and what each button does, or Quit game to save and close.
The game saves as the story advances.

New installations start in a 1080p window. Earlier settings carry over.
In Options, use left and right to choose 720p, 1080p, 1440p, 4K or Native.
The fixed presets scale the 640 x 360 interface in whole steps. Native
uses the largest 16:9 area available, including fractional steps.
For a 4K display, use Fullscreen and 4K at 100% render scale.

World art uses 64 texels per metre at every resolution. The camera
shows the same area at each preset.

The Options panel shows the 3D render size and the visible output.
A large preset on a smaller screen renders extra detail and scales it
down, up to twice the output width and height. Lowering render scale
reduces the cost of the 3D world while keeping text at output resolution.
The frame limit and VSync can both cap the frame rate.

Performance stats, under Display, shows the frame rate, the average and
peak frame time of the last second, and CPU and GPU use at the top of the
screen. The two percentages cover the whole Mac and need macOS.
Recordings and benchmarks leave the strip out.

For local development, run `tools/dev.sh`. With matching export
templates installed, `tools/export_mac.sh` creates an ad-hoc signed
`build/Dusk/Dusk.app` and a shareable `build/Dusk-Mac.zip`, and
`tools/export_windows.sh` creates `build/Dusk-Windows.zip`. Run
`tools/bench.sh --app` to measure the exported game. See the
[handoff](docs/HANDOFF.md) for controls, captures and testing details.

## Credits

Dusk is made by one person working with AI models.

| Who | Role |
|---|---|
| **Vic (Victor Zheng)** | Creator and director. The idea, story, characters and world, and every key design decision. |
| **GPT-6.3 Astra** (OpenAI) | Co-lead developer. Story, scenes, battles, world art, lighting and sound editing from the prologue through Home. |
| **Claude Opus 5.5 and 5.6** (Anthropic) | Co-lead developer. Design docs, the first game code, art tools, lighting, saves, battles and balance, music, tests, story and reviews. |
| **GPT-6.2 Sol** (OpenAI) | Artist and first-draft writer. Characters, creatures, portraits, textures, props and the first harbour script. |
| **Gemini 4 Neon** (Google) | Capture and setup tools, encounters, staging, some art and music, and story reviews. |
| **Codex image generation** (OpenAI) | Reference paintings that Sol and Astra worked from. |

**Commits by model**

<!-- commit-tally:start -->

| Model | Commits | Share |
|---|---:|---:|
| Claude Opus 5.5 | 244 | 81% |
| GPT-6.3 Astra (OpenAI Codex) | 74 | 24% |
| Gemini 4 Neon (Google Antigravity) | 50 | 17% |
| Claude Opus 5.6 | 29 | 10% |
| GPT-6.2 Sol (OpenAI Codex) | 25 | 8% |
| Codex Image Generation (OpenAI) | 4 | 1% |
| Nano Banana (Google Antigravity) | 1 | 0% |

_303 commits in total. A commit can credit more than one model. Updated automatically from the Co-Authored-By lines._
<!-- commit-tally:end -->

**Music and sound**

The [score](music/README.md) combines eleven original themes and three short
victory pieces with recordings by Scott Buckley, Ruskerdax and RandomMind.
Piano excerpts from Wolfgang_'s "Regret" accompany story moments. See the
[music licenses](music/recordings.txt) and [full credits](CREDITS.md) for
sources and edits.

**Fonts:** Jersey 10 and Pixelify Sans, both under the SIL Open Font License.

**Made with:** [Godot](https://godotengine.org), PhotoCraft and
[T3 Code](https://t3.codes).

See [CREDITS.md](CREDITS.md) for each model's full contribution, every sound
artist by name, and licenses. Commits also name the models whose work they contain.
