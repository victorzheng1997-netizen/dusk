# Dusk score

The MIDI files here are editable arrangements. The game plays stereo Vorbis
loops in [game/audio/music](../game/audio/music). All fifteen loops share the
Music volume control. A short piano cue takes the foreground for the bus
memory and skyline. The flat falls quiet before the late call.

| Preview start | MIDI | Scene | Lead colours |
| --- | --- | --- | --- |
| 0:00 | [Dusk](dusk.mid) | Title and the first bus stop | Horn, harp, strings |
| 0:12 | [Ada](ada.mid) | Kitchen and first night | Piano and cello |
| 0:24 | [Wick](wick.mid) | Five bottles and a missing puppy | Pizzicato and winds |
| 0:36 | [City](city.mid) | The walk home | Clarinet, guitar and bass |
| 0:48 | [Harbour](harbour.mid) | Greyhallow quay | Accordion and flute |
| 1:00 | [Inquiry](inquiry.mid) | Marsh | Plucked strings and clarinet |
| | [What We Knew](deep.mid) | The case from Chapter 5 on: the marsh, the roads, the practice, County Records and the council | Inquiry's first question on a low bassoon, twice as slow, with Ada's motif in the middle |
| 1:12 | [Battle](battle.mid) | Wild creatures, sparring and everyday fights | Wick's melody in a faster arrangement |
| 1:24 | [Farewell](farewell.mid) | Return, churchyard and chapel | Ada's theme in B minor |

Two more play in serious fights. A fight names its piece with `music` in
`game/data/battles.json`, and Battle plays when it doesn't.

| MIDI | Fights | Built on |
| --- | --- | --- |
| [Behind the Gate](gate.mid) | Pike, the Marsh Road driver and the Chapter 7 handlers | Harbour's accordion over 3 + 3 + 2, cut short each time. A piano finishes the family motif in the quiet middle |
| [Against the Tide](tide.mid) | The foreman and Coyle | Harbour's opening with its first note flattened, over a 12/8 stomp. The horns answer with the true motif, F# A E D |

Three short pieces play once when a fight is settled:

| MIDI | When | Built on |
| --- | --- | --- |
| [Win](win.mid) | Most fights | The family motif, F# A E D, at a trot |
| [Big win](win_big.mid) | Pike and Coyle | The same motif on the horn, slower, with the strings under it |
| [New friend](friend.mid) | After befriending | The first two bars of Wick's waltz |

## Rebuilding

The Python arrangements in [tools/audio](../tools/audio) are the source.
Run from the project root after `tools/setup.sh`. The renderer only calls the
offline synthesis API, so it can skip the live playback dependency. Use
[GeneralUser GS 2.0.3](https://github.com/mrbumpy409/GeneralUser-GS/tree/684543d5e5efaef08d02be50dcda8d552478fa60).
The bank is only needed for rendering. See the
[license and sample provenance note](https://github.com/mrbumpy409/GeneralUser-GS/blob/684543d5e5efaef08d02be50dcda8d552478fa60/documentation/LICENSE.txt).

```sh
uv pip install --python tools/.venv/bin/python mido==1.3.3 numpy==2.5.5
uv pip install --python tools/.venv/bin/python --no-deps tinysoundfont==0.3.7
tools/.venv/bin/python -B tools/audio/score.py /path/to/GeneralUser-GS.sf2
tools/dev.sh --only=harbour_audio
```

Append track names such as `ada farewell` to render a subset. The renderer
reads the MIDI back, wraps the instrument and room tails into the next bar,
and sets a fixed gain per track to preserve phrase dynamics.

## Additional recordings

| Recording | Where it plays |
| --- | --- |
| Home Was You | After Wick searches Ada's cottage, until the first marsh visit |
| The Bard's Tale | The Drowned Lantern taproom |
| Katabasis I | Cannery yard |
| Moil | Cannery office |

The [recording credits](recordings.txt) include source links, edits and
license details. These four tracks ship as Ogg files and are independent
of the MIDI renderer. The eleven original themes remain in the game.
