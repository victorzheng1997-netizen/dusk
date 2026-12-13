"""Ada's Theme for the cottage, and the same tune at her funeral.

Each function writes one seamless loop into a score:

    score.setup(bpm, total_beats)
    score.note(program, start, duration, pitch, velocity)

Programs are 0-based General MIDI. Times are in quarter notes, C4 is 60.

ada       D major, a slow waltz. Piano has the tune, the cello takes the
          middle, flute and clarinet answer, and the whole room joins once
          before it goes back to the piano.
farewell  The same opening phrase over B minor, in four and much slower.
          The cello can't finish it, the clarinet tries, and the piano ends
          it alone.

The family motif (F#4 A4 E4 D4) is heard once in each, as the last thing the
tune says before it comes round again.
"""

import math
import random

PIANO, GUITAR = 0, 24
CELLO, BASS, STRINGS = 42, 43, 48
OBOE, CLARINET, FLUTE = 68, 71, 73

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def _pitch(name):
    return STEPS[name[0]] + name.count("#") + 12 * (int(name[-1]) + 1)


class _Players:
    """Collects the parts, lets them breathe together, then writes them out."""

    def __init__(self, total, bar, phrase, sway, seed):
        self.total = total
        self.bar = bar
        self.phrase = phrase
        self.sway = sway
        self.rng = random.Random(seed)
        self.notes = []

    def _time(self, beat):
        # Everyone leans on the joins between phrases and moves on through
        # the middle. It comes back to the click at every join.
        return beat + self.sway * math.sin(math.tau * beat / self.phrase)

    def add(self, program, start, length, pitch, velocity, loose=0.014):
        # Phrases swell to a point past the middle, and bars lean on the one.
        at = (start % self.phrase) / self.phrase
        swell = 7 * math.sin(math.pi * min(1.0, at ** 1.25)) - 2
        lean = 3 if start % self.bar < 0.01 else 0
        loud = velocity + swell + lean + self.rng.uniform(-2.5, 2.5)
        slip = max(-2 * loose, min(2 * loose, self.rng.gauss(0, loose)))
        self.notes.append([program, self._time(start) + slip,
                           self._time(start + length), pitch, loud])

    def line(self, program, first_bar, text, velocity, legato=0.0, loose=0.014):
        """A tune, bar by bar: "A4:1.5 B4:.5 A4 | -:3". No number is a beat."""
        for i, bar in enumerate(text.split("|")):
            beat = (first_bar - 1 + i) * self.bar
            end = beat + self.bar
            for word in bar.split():
                name, _, length = word.partition(":")
                length = float(length or 1)
                if name != "-":
                    self.add(program, beat, length + legato, _pitch(name), velocity, loose)
                beat += length
            if abs(beat - end) > 1e-6:
                raise ValueError("bar %d of %r is %g beats long"
                                 % (first_bar + i, text, beat - end + self.bar))

    def chord(self, program, start, length, names, velocity, roll=0.0):
        for i, name in enumerate(names.split()):
            self.add(program, start + i * roll, length - i * roll, _pitch(name), velocity - i)

    def perform(self, score, bpm):
        score.setup(bpm, self.total)
        # One string or key can't sound twice at once. The later note wins,
        # and two players' worth of the same attack becomes one.
        last = {}
        kept = []
        for note in sorted(self.notes, key=lambda n: (n[1], n[0], n[3])):
            note[1] = max(0.0, note[1])
            note[2] = min(self.total - 0.01, note[2])
            before = last.get((note[0], note[3]))
            if before and note[1] - before[1] < 0.12:
                before[2] = max(before[2], note[2])
                before[4] = max(before[4], note[4])
                continue
            if before and before[2] > note[1] - 0.02:
                before[2] = note[1] - 0.02
            last[(note[0], note[3])] = note
            kept.append(note)
        for program, start, end, pitch, loud in kept:
            score.note(program, round(start, 4), round(end - start, 4), pitch,
                       max(1, min(127, round(loud))))


# ----------------------------------------------------------------- the cottage

# Left hand, low to high, and the same harmony held by the strings.
ADA_CHORDS = {
    "D": ("D2 A2 D3 F#3", "A3 D4 F#4"),
    "D/F#": ("F#2 A2 D3 A3", "A3 D4 F#4"),
    "D/A": ("A2 D3 F#3 A3", "A3 D4 F#4"),
    "G": ("G2 D3 G3 B3", "B3 D4 G4"),
    "A": ("A2 E3 A3 C#4", "A3 C#4 E4"),
    "A/G": ("G2 E3 A3 C#4", "A3 C#4 E4"),
    "Asus": ("A2 E3 G3 D4", "G3 B3 E4"),
    "Bm": ("B2 F#3 B3 D4", "B3 D4 F#4"),
    "Bm/D": ("D2 B2 F#3 B3", "B3 D4 F#4"),
    "Em": ("E2 B2 E3 G3", "G3 B3 E4"),
    "Em/A": ("A2 E3 G3 B3", "G3 B3 E4"),
    "F#m": ("F#2 C#3 F#3 A3", "A3 C#4 F#4"),
}

ADA_HARMONY = """
    D  D/F#  G     D/A   Bm  G     Em    A
    D  D/F#  G     D/A   Bm  G     Em/A  D
    Bm F#m   G     D/F#  Em  Bm/D  G     A
    G  A/G   F#m   Bm    G   D/F#  Em    A
    D  D/F#  G     A     Bm  D/F#  Asus  D
"""


def ada(score):
    """Forty bars of three, about 78 seconds."""
    band = _Players(total=120, bar=3, phrase=24, sway=0.2, seed=1961)
    harmony = ADA_HARMONY.split()

    # The left hand rocks under everything. It thins out for the cello.
    for n, name in enumerate(harmony):
        low, inner = (part.split() for part in ADA_CHORDS[name])
        at = n * 3
        part = n // 8
        if n == 39:
            # Home for two beats, then the A that tips it back to the top.
            for i, key in enumerate(["D2", "A2", "D3", "F#3"]):
                band.add(PIANO, at + i * 0.5, 2 - i * 0.5, _pitch(key), 46 - i)
            for i, key in enumerate(["A2", "G3"]):
                band.add(PIANO, at + 2 + i * 0.5, 1 - i * 0.5, _pitch(key), 40)
            continue
        figure = [0, 1, 2, 3, 2, 1] if n % 2 == 0 else [0, 2, 1, 3, 2, 1]
        if part == 2:
            figure = [0, None, 2, 3, None, 2]
        for i, key in enumerate(figure):
            if key is not None:
                # Half pedal: each key rings to the end of its bar.
                band.add(PIANO, at + i * 0.5, 3 - i * 0.5, _pitch(low[key]),
                         (48 if i == 0 else 38) + (4 if part == 3 else 0))
        # A guitar in the corner, from the second time round.
        if part in (1, 3) or (part == 2 and n % 2):
            for beat in (1, 2):
                band.chord(GUITAR, at + beat, 0.9, " ".join(inner),
                           38 if beat == 1 else 33, roll=0.035)
        # Strings only breathe in for the cello's tune and the full verse.
        if part in (2, 3):
            band.chord(STRINGS, at, 3.04, " ".join(inner), 30 if part == 2 else 44)

    # First verse: piano alone, then the cello finds a floor for it.
    band.line(PIANO, 1, """
        A4:1.5 B4:.5 A4 | F#4:2 E4 | D4 G4 B4 | A4:3 |
        D5:1.5 C#5:.5 B4 | B4 A4 G4 | E4 G4 F#4 | E4:3""", 66, 0.06)
    band.line(CELLO, 5, "F#3:3 | D3:2 B2 | G2:2 B2 | C#3:2 A2", 46, 0.05, 0.02)

    # Second verse gets its ending. The clarinet walks under it.
    band.line(PIANO, 9, """
        A4:1.5 B4:.5 A4 | F#4:2 E4 | D4 G4 B4 | A4:2 D5 |
        F#5:1.5 E5:.5 D5 | B4:1.5 C#5:.5 D5 | B4 A4 E4 | D4:3""", 69, 0.06)
    band.line(CLARINET, 9, """
        -:2 F#4 | D4:3 | B3:2 D4 | F#4:2 A4 |
        F#4:2 A4 | D4:2 G4 | G4 E4 C#4 | A3:2.5 -:.5""", 50, 0.03, 0.02)
    band.line(CELLO, 9, """
        D3:3 | F#3:2 E3 | D3:2 B2 | A2:3 |
        B2:2 D3 | G3:3 | E3:2 A2 | D3:3""", 47, 0.05, 0.02)

    # The cello's turn, in the minor. The flute answers in its long notes.
    band.line(CELLO, 17, """
        B3:2 D4 | C#4:2 A3 | G3 B3 D4 | F#4:2 E4 |
        G4:1.5 F#4:.5 E4 | D4:2 B3 | B3 A3 G3 | A3:3""", 70, 0.08, 0.02)
    band.line(FLUTE, 17, """
        -:3 | -:1 A4 C#5 | D5:3 | -:1 D5 A4 |
        B4:3 | -:1 F#5:1.5 E5:.5 | D5:2 B4 | C#5:1.5 D5:.5 E5""", 51, 0.04, 0.02)

    # Everyone at the table. Flute and piano share the tune.
    everyone = """
        B4 D5 G5 | F#5:1.5 E5:.5 C#5 | E5 C#5:2 | D5:3 |
        B4:1.5 A4:.5 G4 | D4 F#4 A4 | G4:1.5 F#4:.5 E4 | E4 C#4 E4"""
    band.line(FLUTE, 25, everyone, 66, 0.05, 0.018)
    band.line(PIANO, 25, everyone, 64, 0.04)
    band.line(CLARINET, 25, """
        G4:2 B4 | A4:2 G4 | A4:2 F#4 | F#4:1.5 E4:.5 D4 |
        D4:2 E4 | A3:2 D4 | E4:2 B3 | C#4:2 -""", 53, 0.04, 0.02)
    band.line(CELLO, 25, """
        D4:2 B3 | C#4:3 | A3:2 C#4 | B3:2 F#3 |
        G3:2 B3 | A3:2 D3 | E3:2 G3 | A3:2 G3""", 60, 0.06, 0.02)

    band.line(BASS, 25, "G2:3 | G2:3 | F#2:3 | B1:3 | G2:3 | F#2:3 | E2:3 | A1:3", 50, -0.3)

    # The table empties. The last line is the family's.
    band.line(PIANO, 33, """
        A4:1.5 B4:.5 A4 | F#4:2 E4 | D4 G4 B4 | C#5:2 B4 |
        D5:1.5 C#5:.5 B4 | -:3 | -:3 | -:3""", 62, 0.06)
    band.line(CLARINET, 33, "-:3 | D4:2 C#4 | B3:2 D4 | E4:3 | F#4:2 -", 46, 0.03, 0.02)
    band.line(CELLO, 33, """
        F#3:3 | D3:3 | B2:2 D3 | E3:2 C#3 | B2:3 | A2:3 | A2:3 | D3:1.95 C#3:1.05""", 48, 0.03, 0.02)
    band.line(OBOE, 38, "F#4 A4:2 | E4:3 | D4:2.6 -:.4", 58, 0.04, 0.012)
    band.chord(STRINGS, 111, 3.04, "A3 D4", 28)
    band.chord(STRINGS, 114, 3.04, "G3 B3", 28)
    band.chord(STRINGS, 117, 2.0, "F#3 A3", 27)
    band.chord(STRINGS, 119, 1.0, "G3 A3", 25)

    band.perform(score, 92)


# ------------------------------------------------------------------ the funeral

# Piano bass and what is rolled above it, then the strings' close harmony.
FAREWELL_CHORDS = [
    ("B1 B2", "F#3 D4", "D4 F#4"),
    ("F#2", "D3 A3 D4", "D4 F#4"),
    ("G2", "D3 B3", "D4 G4"),
    ("A2", "D3 F#3", "D4 F#4"),
    ("B1 B2", "F#3 D4", "D4 F#4"),
    ("E2", "B2 G3", "B3 E4"),
    ("F#2", "C#3 B3", "B3 F#4"),
    ("F#2", "C#3 E3 A#3", "A#3 E4"),
    ("G2", "D3 B3", "B3 D4"),
    ("F#2", "D3 A3", "A3 D4"),
    ("E2", "B2 D3 G3", "G3 D4"),
    ("A2", "E3 C#4", "A3 E4"),
    ("B1 B2", "F#3 D4", "B3 F#4"),
    ("F#2", "D3 A3", ""),
    ("A2", "E3 G3 B3", ""),
    ("G2", "D3 B3", ""),
]


def farewell(score):
    """Sixteen bars of four, about 69 seconds."""
    room = _Players(total=64, bar=4, phrase=16, sway=0.16, seed=410)

    for n, (bass, hand, pad) in enumerate(FAREWELL_CHORDS):
        at = n * 4
        last = n == 15
        room.chord(PIANO, at, 2 if last else 3.9, bass, 43, roll=0.04)
        # The right hand comes late, and later when the tune has stopped.
        keys = hand.split()
        for i, name in enumerate(keys):
            when = 1 + i * 0.5
            room.add(PIANO, at + when, (2 if last else 3.9) - when, _pitch(name), 35 + i, 0.022)
        if pad:
            room.chord(STRINGS, at, 4.05, pad, 25 if n < 4 else (31 if n < 8 else 36))
    # An unfinished A, so the first bar answers the last.
    room.chord(PIANO, 62, 1.95, "A2 E3 G3", 36, roll=0.25)

    # Ada's tune, where a voice would be. It stops on the note that hurts.
    room.line(CELLO, 1, """
        A3:1.5 B3:.5 A3:2 | F#3:3 E3 | D3 G3 B3:2 | A3:3.6 -:.4 |
        D4:1.5 C#4:.5 B3:2 | B3 A3 G3:2 | C#4:2 B3:2 | A#3:3.5 -:.5""", 64, 0.07, 0.024)
    # Somebody takes it up for them.
    room.line(CLARINET, 9, """
        B4:1.5 D5:.5 D5:2 | A4:3 F#4 | G4:1.5 A4:.5 B4:2 | C#5:3 A4 |
        D5:1.5 C#5:.5 B4:1.8 -:.2""", 55, 0.05, 0.024)
    room.line(CELLO, 9, """
        G3:2 B3:2 | D3:3 F#3 | E3:2 G3:2 | A3:2 E3:2 |
        F#3:2 D3:2 | F#2:3.9 -:.1 | A2:3.9 -:.1 | G2:2 A2:2""", 48, 0.03, 0.024)
    # One low breath of flute under the top of the phrase.
    room.line(FLUTE, 11, "-:2 D5:2 | E5:3.5 -:.5 | F#5:3.4 -:.6", 37, 0.03, 0.024)
    # Then only the piano, and the family's four notes.
    room.line(PIANO, 14, "F#4:1.5 A4:2.5 | E4:4 | D4:3.95 -:.05", 56, 0.0, 0.016)

    room.perform(score, 56)
