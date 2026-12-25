<img src="assets/icon.svg" width="64" height="64" alt="">

# Dusk

**Play the beta:** [for Mac](https://github.com/victorzheng1997-netizen/dusk/releases/latest/download/Dusk-Mac.zip) or
[for Windows](https://github.com/victorzheng1997-netizen/dusk/releases/latest/download/Dusk-Windows.zip) (64-bit Windows 10 or 11).
Unzip it and read START HERE. Your computer will ask before opening it the
first time, and START HERE shows what to click. The rest of this repository,
including the files in `docs`, gives away the whole story.

The [master design guide](docs/DESIGN.md) sets the direction for every chapter. See the [art and camera guide](docs/art/hd2d-style-guide.md#camera-direction) for Chapter 2’s camera angles and when to use them.

Dusk is the working title of a story-driven creature RPG set in Greyhallow.
The game runs in Godot 4.7.2. Choose New Game for the full prologue.
Pick one of three save slots. Dusk saves as you go. Continue opens the
last game you played. Load lets you pick a different slot.

See [how to play](tools/friend/playing.txt) for controls and
[hints](tools/friend/hints.txt) if you get stuck. The hints follow the
story in order and give away a little of what happens.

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
| Claude Opus 5.5 | 244 | 80% |
| GPT-6.3 Astra (OpenAI Codex) | 74 | 24% |
| Gemini 4 Neon (Google Antigravity) | 50 | 16% |
| Claude Opus 5.6 | 32 | 10% |
| GPT-6.2 Sol (OpenAI Codex) | 25 | 8% |
| Codex Image Generation (OpenAI) | 4 | 1% |
| Nano Banana (Google Antigravity) | 1 | 0% |

_306 commits in total. A commit can credit more than one model. Updated automatically from the Co-Authored-By lines._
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
