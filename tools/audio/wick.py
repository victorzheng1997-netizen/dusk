"""Original orchestral MIDI compositions for Wick's Theme and Battle Arrangement.

API contract:
    wick(score)   -- Playful, lilting 3/4 D-major / B-minor theme for puppy feeding.
    battle(score) -- Energetic 4/4 B-minor / D-major orchestral battle arrangement.

Each function calls score.setup(bpm, total_beats) once, then emits notes with
score.note(program, start, duration, pitch, velocity), using 0-based General MIDI
programs (128 for percussion), float quarter-note timing, integer MIDI pitches
(C4 = 60), integer velocities (1..127), and at most 8 unique programs per track.
"""

from __future__ import annotations

import math
import random

# 0-based General MIDI program numbers (GeneralUser GS).
MARIMBA = 12
VIOLIN = 40
PIZZICATO = 45
HARP = 46
TIMPANI = 47
STRINGS = 48
TRUMPET = 56
FRENCH_HORN = 60
BASSOON = 70
CLARINET = 71
FLUTE = 73
PERCUSSION = 128

# GM percussion pitches (channel 10 / program 128).
KICK = 36
SNARE = 38
LOW_TOM = 41
CLOSED_HAT = 42
MID_TOM = 45
OPEN_HAT = 46
HI_TOM = 48
CRASH = 49
TAMBOURINE = 54
CABASA = 69
MARACAS = 70
HI_WOOD = 76
LO_WOOD = 77
MUTE_TRIANGLE = 80
OPEN_TRIANGLE = 81

# Family motif in D major / B minor: F#4, A4, E4, D4.
FAMILY_MOTIF = (66, 69, 64, 62)


class _Writer:
    """Thin expressive wrapper for human micro-timing, dynamics and safe bounds."""

    def __init__(self, score: object, bpm: float, total_beats: float, seed: int) -> None:
        self._score = score
        self.bpm = float(bpm)
        self.total_beats = float(total_beats)
        self._rng = random.Random(seed)
        self._score.setup(self.bpm, self.total_beats)

    def note(
        self,
        program: int,
        start: float,
        duration: float,
        pitch: int,
        velocity: int,
        jitter: float = 0.012,
        vel_jitter: int = 3,
    ) -> None:
        if duration <= 0.0 or start >= self.total_beats:
            return
        t = float(start)
        if jitter > 0.0 and t > 0.0:
            t += self._rng.uniform(-jitter, jitter)
        t = max(0.0, min(t, self.total_beats - 0.05))
        dur = min(float(duration), self.total_beats - 0.02 - t)
        if dur <= 0.005:
            return
        v = int(round(velocity))
        if vel_jitter > 0:
            v += self._rng.randint(-vel_jitter, vel_jitter)
        v = max(1, min(127, v))
        self._score.note(int(program), round(t, 5), round(dur, 5), int(pitch), v)

    def chord(
        self,
        program: int,
        start: float,
        duration: float,
        pitches: tuple[int, ...] | list[int],
        velocity: int,
        roll: float = 0.0,
        jitter: float = 0.010,
    ) -> None:
        for i, p in enumerate(pitches):
            offset = i * roll
            self.note(
                program,
                start + offset,
                max(0.05, duration - offset),
                p,
                velocity - min(6, i),
                jitter=jitter,
            )


def _phrase_vel(base: int, bar_in_phrase: int, phrase_len: int = 8, swell: int = 10) -> int:
    """Gentle sinusoidal phrasing arch over a multi-bar phrase."""
    phase = (bar_in_phrase + 0.5) / float(phrase_len)
    return int(round(base + swell * math.sin(math.pi * phase)))


def _emit_melody(
    w: _Writer,
    program: int,
    bar_start: float,
    events: list[tuple[float, float, int | None, float]],
    base_vel: int,
    gate: float = 0.90,
    jitter: float = 0.014,
    octave_shift: int = 0,
) -> None:
    """Emit (offset_beats, duration_beats, midi_pitch_or_None, accent_scale) tuples."""
    for offset, dur, pitch, accent in events:
        if pitch is None:
            continue
        vel = int(round(base_vel * accent))
        w.note(program, bar_start + offset, dur * gate, pitch + octave_shift, vel, jitter=jitter)


# ---------------------------------------------------------------------------
# 1. WICK'S THEME (Puppy Feeding) -- 3/4, 126 BPM, 48 bars (144 beats, 68.57 s)
# ---------------------------------------------------------------------------

def wick(score: object) -> None:
    """Compose Wick's Theme: lilting 3/4 D-major / B-minor chamber piece."""
    bpm = 126.0
    bars = 48
    beats_per_bar = 3.0
    total_beats = bars * beats_per_bar
    w = _Writer(score, bpm, total_beats, seed=4062)

    # Chord table per bar: (bass_root, triad/seventh_voicing) in D major / B minor.
    chords: list[tuple[int, tuple[int, ...]]] = [
        # Bars 0..7 (A1: Playful D-major puppy waltz)
        (50, (57, 62, 66)),  # D
        (50, (59, 62, 67)),  # G/D
        (52, (59, 64, 67)),  # Em
        (45, (57, 61, 67)),  # A7
        (50, (57, 62, 66)),  # D
        (47, (59, 62, 66)),  # Bm
        (43, (59, 62, 67)),  # G
        (45, (57, 61, 64)),  # A
        # Bars 8..15 (A2: Full woodwind bloom into B minor)
        (50, (57, 62, 66)),  # D
        (49, (57, 61, 64)),  # A/C#
        (47, (59, 62, 66)),  # Bm
        (45, (57, 62, 66)),  # D/A
        (43, (59, 62, 67)),  # G
        (42, (57, 62, 66)),  # D/F#
        (40, (55, 59, 64)),  # Em
        (42, (58, 61, 66)),  # F#7 -> Bm
        # Bars 16..23 (B: Warm hearth & ONE statement of the family motif)
        (47, (59, 62, 66)),  # Bm
        (45, (57, 62, 66)),  # D/A
        (43, (59, 62, 66)),  # Gmaj7
        (42, (57, 61, 66)),  # F#m
        (50, (57, 61, 66)),  # Dmaj7 (Family motif bar 1: F#4 -> A4)
        (47, (57, 62, 66)),  # Bm7   (Family motif bar 2: E4 -> D4)
        (40, (55, 59, 62)),  # Em7
        (45, (57, 61, 67)),  # A7
        # Bars 24..31 (C: Cheeky puppy-paws chase & hemiola interplay)
        (43, (59, 62, 67)),  # G
        (45, (57, 61, 64)),  # A
        (42, (57, 61, 66)),  # F#m
        (47, (59, 62, 66)),  # Bm
        (40, (55, 59, 64)),  # Em
        (45, (57, 61, 67)),  # A7
        (43, (59, 62, 67)),  # G
        (45, (57, 61, 67)),  # A7
        # Bars 32..39 (A3: Joyful tutti return)
        (50, (57, 62, 66)),  # D
        (50, (59, 62, 67)),  # G/D
        (52, (59, 64, 67)),  # Em
        (45, (57, 61, 67)),  # A7
        (50, (57, 62, 66)),  # D
        (47, (59, 62, 66)),  # Bm
        (43, (59, 62, 67)),  # G
        (45, (57, 61, 67)),  # A7
        # Bars 40..47 (Codetta & seamless harmonic turnaround back to bar 0 D)
        (43, (59, 62, 67)),  # G
        (42, (57, 62, 66)),  # D/F#
        (40, (55, 59, 62)),  # Em7
        (45, (57, 61, 64)),  # A
        (47, (59, 62, 66)),  # Bm
        (43, (59, 62, 67)),  # G
        (40, (55, 59, 62)),  # Em7
        (45, (57, 61, 67)),  # A7 -> resolves to D at bar 0
    ]

    # --- Accompanying texture: Pizzicato, Bassoon, Harp, Strings, Percussion ---
    for bar in range(bars):
        t0 = bar * beats_per_bar
        root, triad = chords[bar]
        section = bar // 8
        in_sec = bar % 8
        dyn = _phrase_vel(74 if section != 2 else 60, in_sec, 8, 10)

        # 1) Pizzicato strings: lilting waltz pulse (oom-pah-pah) with playful skips.
        if section == 2:
            # Tender hearth B section: sparse gentle heartbeats.
            w.note(PIZZICATO, t0, 0.55, root, dyn - 10, jitter=0.010)
            w.note(PIZZICATO, t0 + 2.0, 0.45, triad[1], dyn - 16, jitter=0.014)
        elif section == 3 and in_sec in (0, 2, 4):
            # Cheeky hemiola bounce across 3/4 in section C.
            w.note(PIZZICATO, t0, 0.45, root, dyn + 6, jitter=0.008)
            w.chord(PIZZICATO, t0 + 1.5, 0.40, triad, dyn - 2, roll=0.015)
            w.note(PIZZICATO, t0 + 2.5, 0.35, triad[2], dyn - 6, jitter=0.012)
        else:
            w.note(PIZZICATO, t0, 0.55, root, dyn + 4, jitter=0.008)
            w.chord(PIZZICATO, t0 + 1.0, 0.42, triad[:2], dyn - 6, roll=0.012)
            w.chord(PIZZICATO, t0 + 2.0, 0.40, triad[1:], dyn - 9, roll=0.012)
            if in_sec in (3, 7) and bar < bars - 1:
                # Playful pickup pluck leading into the next phrase half.
                w.note(PIZZICATO, t0 + 2.5, 0.32, root + 7, dyn - 8, jitter=0.012)

        # 2) Bassoon: warm wooden bass anchor + occasional cheeky staccato hops.
        bass_p = root - 12 if root >= 48 else root
        if section == 2:
            w.note(BASSOON, t0, 2.55, bass_p, dyn - 6, jitter=0.012)
        elif section == 3:
            # Playful staccato bassoon stepping line.
            w.note(BASSOON, t0, 0.65, bass_p, dyn + 4, jitter=0.010)
            w.note(BASSOON, t0 + 1.0, 0.50, bass_p + 7, dyn - 2, jitter=0.012)
            w.note(BASSOON, t0 + 2.0, 0.55, bass_p + 12, dyn - 4, jitter=0.012)
        else:
            w.note(BASSOON, t0, 1.45, bass_p, dyn + 2, jitter=0.010)
            if in_sec % 2 == 1:
                w.note(BASSOON, t0 + 2.0, 0.60, bass_p + 7, dyn - 8, jitter=0.012)
            if bar == bars - 1:
                # Crisp turnaround walk A2 -> B2 -> C#3 leading cleanly into D3 on bar 0.
                w.note(BASSOON, t0, 0.90, 45, 76, jitter=0.008)
                w.note(BASSOON, t0 + 1.0, 0.90, 47, 78, jitter=0.008)
                w.note(BASSOON, t0 + 2.0, 0.85, 49, 82, jitter=0.008)

        # 3) Orchestral Harp: shimmering arpeggiated warm swells.
        if section in (1, 2, 4, 5):
            arp = [root + 12, triad[0], triad[1], triad[2], triad[0] + 12, triad[1] + 12]
            harp_vel = dyn - 6 if section != 2 else dyn - 2
            for step in range(6):
                w.note(HARP, t0 + step * 0.5, 0.95, arp[step], harp_vel - (step % 2) * 5, jitter=0.014)
        elif section == 0 and in_sec in (0, 4):
            w.chord(HARP, t0, 2.2, [root + 12, triad[0], triad[1], triad[2]], dyn - 10, roll=0.055)

        # 4) Warm bowed Strings: blossom in B, A3, and soft ending cadence.
        if section == 2:
            s_vel = 62 if in_sec in (4, 5) else 54
            w.chord(STRINGS, t0, 2.85, [triad[0], triad[1], triad[2]], s_vel, roll=0.020)
        elif section == 4:
            w.chord(STRINGS, t0, 2.75, [triad[0], triad[1], triad[2]], dyn - 12, roll=0.018)
        elif section == 5 and in_sec < 6:
            w.chord(STRINGS, t0, 2.70, [triad[0], triad[1], triad[2]], max(42, 60 - in_sec * 3), roll=0.020)

        # 5) Marimba: tactile wooden sparkles on off-beats & playful rhythmic accents.
        if section in (0, 1, 4):
            m_vel = dyn - 4
            w.note(MARIMBA, t0 + 1.0, 0.35, triad[2] + 12, m_vel, jitter=0.010)
            w.note(MARIMBA, t0 + 1.5, 0.30, triad[1] + 12, m_vel - 8, jitter=0.012)
            w.note(MARIMBA, t0 + 2.5, 0.32, triad[0] + 12, m_vel - 6, jitter=0.012)
        elif section == 3:
            # Playful marimba syncopation in the chase section.
            for idx, (off, p_i) in enumerate(((0.5, 0), (1.0, 1), (2.0, 2), (2.5, 1))):
                w.note(MARIMBA, t0 + off, 0.32, triad[p_i] + 12, dyn + 2 - idx * 3, jitter=0.010)
        elif section == 5 and in_sec < 7:
            w.note(MARIMBA, t0 + 2.0, 0.42, triad[2] + 12, max(44, 68 - in_sec * 3), jitter=0.012)

        # 6) Tactile chamber percussion (woodblocks, maracas, tambourine, triangle).
        if section == 2:
            # Soft breathing shaker & occasional triangle chime.
            w.note(PERCUSSION, t0 + 1.0, 0.25, CABASA, 34, jitter=0.012)
            w.note(PERCUSSION, t0 + 2.0, 0.25, CABASA, 30, jitter=0.012)
            if in_sec in (0, 4):
                w.note(PERCUSSION, t0, 0.90, OPEN_TRIANGLE, 46, jitter=0.008)
        else:
            # Light paw-tap woodblock + maracas lilt.
            w.note(PERCUSSION, t0, 0.22, MARACAS, 48, jitter=0.010)
            w.note(PERCUSSION, t0 + 1.0, 0.20, MARACAS, 38, jitter=0.012)
            w.note(PERCUSSION, t0 + 2.0, 0.20, MARACAS, 42, jitter=0.012)
            w.note(PERCUSSION, t0 + 1.0, 0.18, LO_WOOD, 56 if section != 5 else 46, jitter=0.009)
            w.note(PERCUSSION, t0 + 2.5, 0.18, HI_WOOD, 62 if section != 5 else 48, jitter=0.010)
            if section in (1, 3, 4):
                w.note(PERCUSSION, t0 + 2.0, 0.28, TAMBOURINE, 54, jitter=0.011)
            if in_sec == 0 and section in (1, 4):
                w.note(PERCUSSION, t0, 0.85, OPEN_TRIANGLE, 58, jitter=0.008)
            if section == 3 and in_sec % 2 == 1:
                w.note(PERCUSSION, t0 + 0.5, 0.16, HI_WOOD, 66, jitter=0.008)
                w.note(PERCUSSION, t0 + 1.5, 0.16, LO_WOOD, 60, jitter=0.009)
            if bar == bars - 1:
                # Crisp playful 3-tap turnaround cue before looping back to bar 0.
                w.note(PERCUSSION, t0 + 1.5, 0.16, LO_WOOD, 58, jitter=0.008)
                w.note(PERCUSSION, t0 + 2.0, 0.16, HI_WOOD, 64, jitter=0.008)
                w.note(PERCUSSION, t0 + 2.5, 0.18, MUTE_TRIANGLE, 56, jitter=0.008)

    # --- Original Hummable Melodies ---
    # A1 Theme (Bars 0..7): Clarinet sings the skipping puppy-feeding theme, Flute echoes.
    mel_a1: list[tuple[float, float, int | None, float]] = [
        # Bar 0 (D): A4 F#4 G4 A4 B4
        (0.0, 1.0, 69, 1.05), (1.0, 0.5, 66, 0.92), (1.5, 0.5, 67, 0.95),
        (2.0, 0.5, 69, 1.00), (2.5, 0.5, 71, 1.04),
        # Bar 1 (G/D): D5.. B4 A4
        (3.0, 1.5, 74, 1.12), (4.5, 0.5, 71, 0.96), (5.0, 1.0, 69, 0.92),
        # Bar 2 (Em): G4 E4 F#4 G4 B4
        (6.0, 1.0, 67, 1.02), (7.0, 0.5, 64, 0.90), (7.5, 0.5, 66, 0.94),
        (8.0, 0.5, 67, 0.98), (8.5, 0.5, 71, 1.05),
        # Bar 3 (A7): A4.. E4
        (9.0, 2.0, 69, 1.00), (11.0, 1.0, 64, 0.88),
        # Bar 4 (D): F#4 A4 B4 D5 E5 (curious upward hop!)
        (12.0, 1.0, 66, 1.04), (13.0, 0.5, 69, 0.96), (13.5, 0.5, 71, 1.00),
        (14.0, 0.5, 74, 1.06), (14.5, 0.5, 76, 1.10),
        # Bar 5 (Bm): F#5.. D5 B4
        (15.0, 1.5, 78, 1.14), (16.5, 0.5, 74, 0.98), (17.0, 1.0, 71, 0.95),
        # Bar 6 (G): E5 D5 B4 G4
        (18.0, 1.0, 76, 1.08), (19.0, 0.5, 74, 0.98), (19.5, 0.5, 71, 0.94),
        (20.0, 1.0, 67, 0.92),
        # Bar 7 (A): A4.. (bright half-cadence lift)
        (21.0, 2.25, 69, 1.02),
    ]
    _emit_melody(w, CLARINET, 0.0, mel_a1, base_vel=86, gate=0.88)

    # Playful Flute answer sparkles in bars 3 and 7.
    flute_ans_a1: list[tuple[float, float, int | None, float]] = [
        (10.0, 0.5, 76, 0.86), (10.5, 0.5, 79, 0.94), (11.0, 1.0, 81, 0.98),
        (22.5, 0.5, 73, 0.90), (23.0, 0.5, 76, 0.96), (23.5, 0.5, 79, 1.02),
    ]
    _emit_melody(w, FLUTE, 0.0, flute_ans_a1, base_vel=80, gate=0.84)

    # A2 Theme (Bars 8..15): Flute takes the joyful lead an octave higher, Clarinet harmonizes.
    mel_a2: list[tuple[float, float, int | None, float]] = [
        # Bar 8 (D)
        (0.0, 1.0, 81, 1.08), (1.0, 0.5, 78, 0.96), (1.5, 0.5, 79, 0.98),
        (2.0, 0.5, 81, 1.02), (2.5, 0.5, 83, 1.06),
        # Bar 9 (A/C#)
        (3.0, 1.5, 85, 1.12), (4.5, 0.5, 81, 0.98), (5.0, 1.0, 76, 0.94),
        # Bar 10 (Bm)
        (6.0, 1.0, 78, 1.04), (7.0, 0.5, 74, 0.92), (7.5, 0.5, 76, 0.96),
        (8.0, 0.5, 78, 1.00), (8.5, 0.5, 81, 1.05),
        # Bar 11 (D/A)
        (9.0, 2.0, 78, 1.02), (11.0, 1.0, 74, 0.92),
        # Bar 12 (G)
        (12.0, 1.0, 79, 1.08), (13.0, 0.5, 78, 0.98), (13.5, 0.5, 79, 1.00),
        (14.0, 0.5, 83, 1.08), (14.5, 0.5, 86, 1.14),
        # Bar 13 (D/F#)
        (15.0, 1.5, 81, 1.10), (16.5, 0.5, 78, 0.98), (17.0, 1.0, 74, 0.94),
        # Bar 14 (Em)
        (18.0, 1.0, 76, 1.04), (19.0, 0.5, 74, 0.96), (19.5, 0.5, 71, 0.94),
        (20.0, 1.0, 76, 1.00),
        # Bar 15 (F#7 -> Bm)
        (21.0, 1.5, 73, 0.98), (22.5, 0.5, 70, 0.92), (23.0, 1.0, 73, 0.96),
    ]
    _emit_melody(w, FLUTE, 8 * beats_per_bar, mel_a2, base_vel=90, gate=0.90)

    harm_a2: list[tuple[float, float, int | None, float]] = [
        (0.0, 1.5, 74, 0.90), (1.5, 1.5, 73, 0.88),
        (3.0, 1.5, 73, 0.92), (4.5, 1.5, 69, 0.86),
        (6.0, 2.0, 71, 0.90), (8.0, 1.0, 74, 0.92),
        (9.0, 2.0, 74, 0.88), (11.0, 1.0, 69, 0.85),
        (12.0, 2.0, 71, 0.94), (14.0, 1.0, 74, 0.96),
        (15.0, 2.0, 74, 0.92), (17.0, 1.0, 69, 0.88),
        (18.0, 2.0, 71, 0.90), (20.0, 1.0, 67, 0.86),
        (21.0, 2.5, 66, 0.88),
    ]
    _emit_melody(w, CLARINET, 8 * beats_per_bar, harm_a2, base_vel=72, gate=0.92)

    # B Section (Bars 16..23): Warm lyrical B minor -> THE ONE FAMILY MOTIF (bars 20..21).
    mel_b_open: list[tuple[float, float, int | None, float]] = [
        # Bar 16 (Bm): B4.. C#5 D5
        (0.0, 1.5, 71, 1.00), (1.5, 0.5, 73, 0.96), (2.0, 1.0, 74, 1.04),
        # Bar 17 (D/A): A4.. B4 A4
        (3.0, 1.5, 69, 0.96), (4.5, 0.5, 71, 0.94), (5.0, 1.0, 69, 0.90),
        # Bar 18 (Gmaj7): G4 B4 D5 F#5
        (6.0, 1.0, 67, 0.98), (7.0, 0.5, 71, 0.96), (7.5, 0.5, 74, 1.02), (8.0, 1.0, 78, 1.08),
        # Bar 19 (F#m): E5.. C#5 A4
        (9.0, 1.5, 76, 1.02), (10.5, 0.5, 73, 0.94), (11.0, 1.0, 69, 0.90),
    ]
    _emit_melody(w, FLUTE, 16 * beats_per_bar, mel_b_open, base_vel=78, gate=0.95)

    # Bars 20..21: Family Motif F#4 A4 E4 D4 (66, 69, 64, 62) sung warmly ONCE by Clarinet!
    motif_t0 = 20 * beats_per_bar
    motif_notes = [
        (0.0, 1.5, FAMILY_MOTIF[0], 1.02),  # F#4 (66)
        (1.5, 1.5, FAMILY_MOTIF[1], 1.10),  # A4  (69)
        (3.0, 1.5, FAMILY_MOTIF[2], 1.04),  # E4  (64)
        (4.5, 1.5, FAMILY_MOTIF[3], 0.96),  # D4  (62)
    ]
    _emit_melody(w, CLARINET, motif_t0, motif_notes, base_vel=84, gate=0.96)
    # Flute floats a gentle halo a third/sixth above on bars 20..21 without repeating the motif pitch class.
    flute_halo = [
        (0.0, 3.0, 73, 0.78),  # C#5
        (3.0, 1.5, 74, 0.82),  # D5
        (4.5, 1.5, 78, 0.86),  # F#5
    ]
    _emit_melody(w, FLUTE, motif_t0, flute_halo, base_vel=68, gate=0.96)

    # Bars 22..23 (Em7 -> A7): Playful lifting run back into the chase!
    mel_b_lift: list[tuple[float, float, int | None, float]] = [
        (0.0, 1.0, 67, 0.96), (1.0, 0.5, 71, 1.00), (1.5, 0.5, 74, 1.04), (2.0, 1.0, 76, 1.08),
        (3.0, 1.0, 73, 1.02), (4.0, 0.5, 76, 1.04), (4.5, 0.5, 79, 1.08), (5.0, 0.5, 81, 1.12), (5.5, 0.5, 83, 1.14),
    ]
    _emit_melody(w, FLUTE, 22 * beats_per_bar, mel_b_lift, base_vel=82, gate=0.88)

    # C Section (Bars 24..31): Playful chase dialogue between Flute & Clarinet!
    mel_c_flute: list[tuple[float, float, int | None, float]] = [
        # Bars 24..25 (G -> A)
        (0.0, 0.5, 86, 1.08), (0.5, 0.5, 83, 0.98), (1.0, 0.5, 79, 0.96), (1.5, 0.5, 83, 1.02), (2.0, 1.0, 86, 1.10),
        (3.0, 1.0, 85, 1.06), (4.0, 0.5, 81, 0.96), (4.5, 0.5, 85, 1.02), (5.0, 1.0, 88, 1.12),
        # Bars 28..31 (Em -> A7 -> G -> A7)
        (12.0, 0.5, 79, 1.02), (12.5, 0.5, 83, 1.06), (13.0, 0.5, 86, 1.10), (13.5, 0.5, 83, 1.02), (14.0, 1.0, 79, 0.98),
        (15.0, 1.0, 81, 1.06), (16.0, 0.5, 79, 0.98), (16.5, 0.5, 76, 0.94), (17.0, 1.0, 73, 0.96),
        (18.0, 1.0, 79, 1.04), (19.0, 0.5, 81, 1.06), (19.5, 0.5, 83, 1.08), (20.0, 1.0, 86, 1.12),
        (21.0, 1.5, 85, 1.10), (22.5, 0.5, 83, 1.04), (23.0, 1.0, 81, 1.06),
    ]
    _emit_melody(w, FLUTE, 24 * beats_per_bar, mel_c_flute, base_vel=86, gate=0.80)

    mel_c_clar: list[tuple[float, float, int | None, float]] = [
        # Bars 26..27 (F#m -> Bm): Clarinet cheeky answer
        (6.0, 0.5, 73, 1.04), (6.5, 0.5, 76, 1.00), (7.0, 0.5, 78, 1.08), (7.5, 0.5, 76, 0.98), (8.0, 1.0, 73, 0.96),
        (9.0, 1.0, 74, 1.06), (10.0, 0.5, 71, 0.96), (10.5, 0.5, 74, 1.02), (11.0, 1.0, 78, 1.10),
        # Harmony support on bars 30..31
        (18.0, 1.5, 71, 0.92), (19.5, 1.5, 74, 0.96),
        (21.0, 2.0, 73, 0.98), (23.0, 1.0, 76, 1.00),
    ]
    _emit_melody(w, CLARINET, 24 * beats_per_bar, mel_c_clar, base_vel=84, gate=0.82)

    # A3 Tutti Return (Bars 32..39): Soaring joyful variation of A in Flute + Clarinet duet!
    mel_a3: list[tuple[float, float, int | None, float]] = [
        # Bar 32 (D)
        (0.0, 1.0, 81, 1.10), (1.0, 0.5, 78, 0.98), (1.5, 0.5, 79, 1.00),
        (2.0, 0.5, 81, 1.04), (2.5, 0.5, 83, 1.08),
        # Bar 33 (G/D)
        (3.0, 1.5, 86, 1.15), (4.5, 0.5, 83, 1.02), (5.0, 1.0, 81, 0.98),
        # Bar 34 (Em)
        (6.0, 1.0, 79, 1.06), (7.0, 0.5, 76, 0.96), (7.5, 0.5, 78, 0.98),
        (8.0, 0.5, 79, 1.02), (8.5, 0.5, 83, 1.08),
        # Bar 35 (A7)
        (9.0, 1.5, 81, 1.04), (10.5, 0.5, 79, 0.96), (11.0, 1.0, 76, 0.94),
        # Bar 36 (D)
        (12.0, 1.0, 78, 1.08), (13.0, 0.5, 81, 1.02), (13.5, 0.5, 83, 1.06),
        (14.0, 0.5, 86, 1.12), (14.5, 0.5, 88, 1.16),
        # Bar 37 (Bm)
        (15.0, 1.5, 90, 1.16), (16.5, 0.5, 86, 1.04), (17.0, 1.0, 83, 1.00),
        # Bar 38 (G)
        (18.0, 1.0, 88, 1.12), (19.0, 0.5, 86, 1.04), (19.5, 0.5, 83, 1.00), (20.0, 1.0, 79, 0.98),
        # Bar 39 (A7)
        (21.0, 1.5, 81, 1.06), (22.5, 0.5, 83, 1.02), (23.0, 1.0, 85, 1.08),
    ]
    _emit_melody(w, FLUTE, 32 * beats_per_bar, mel_a3, base_vel=92, gate=0.90)
    _emit_melody(w, CLARINET, 32 * beats_per_bar, mel_a1, base_vel=78, gate=0.88)

    # Codetta & Seamless Turnaround (Bars 40..47): Warm playful wind-down -> A7 -> Bar 0 D!
    mel_coda: list[tuple[float, float, int | None, float]] = [
        # Bar 40 (G)
        (0.0, 1.5, 83, 1.04), (1.5, 0.5, 79, 0.96), (2.0, 1.0, 74, 0.94),
        # Bar 41 (D/F#)
        (3.0, 1.5, 78, 1.02), (4.5, 0.5, 74, 0.94), (5.0, 1.0, 69, 0.90),
        # Bar 42 (Em7)
        (6.0, 1.0, 71, 0.98), (7.0, 0.5, 74, 0.96), (7.5, 0.5, 76, 1.00), (8.0, 1.0, 79, 1.02),
        # Bar 43 (A)
        (9.0, 2.0, 76, 0.96), (11.0, 1.0, 73, 0.90),
        # Bar 44 (Bm)
        (12.0, 1.5, 74, 0.98), (13.5, 0.5, 71, 0.92), (14.0, 1.0, 69, 0.90),
        # Bar 45 (G)
        (15.0, 1.5, 71, 0.96), (16.5, 0.5, 74, 0.96), (17.0, 1.0, 71, 0.92),
        # Bar 46 (Em7)
        (18.0, 1.5, 67, 0.92), (19.5, 0.5, 69, 0.92), (20.0, 1.0, 71, 0.96),
        # Bar 47 (A7 -> leads gently into Bar 0 A4 / D major)
        (21.0, 1.5, 73, 0.98), (22.5, 0.5, 69, 0.92), (23.0, 0.75, 67, 0.94),
    ]
    _emit_melody(w, CLARINET, 40 * beats_per_bar, mel_coda, base_vel=80, gate=0.90)
    # Soft flute echo on bars 44..47 settling seamlessly back to start.
    flute_coda = [
        (12.0, 2.5, 78, 0.80),
        (15.0, 2.5, 79, 0.82),
        (18.0, 2.5, 76, 0.78),
        (21.0, 2.5, 73, 0.82),
    ]
    _emit_melody(w, FLUTE, 40 * beats_per_bar, flute_coda, base_vel=68, gate=0.94)


# ---------------------------------------------------------------------------
# 2. BATTLE ARRANGEMENT -- 4/4, 154 BPM, 48 bars (192 beats, 74.81 s)
# ---------------------------------------------------------------------------

def battle(score: object) -> None:
    """Compose an energetic B-minor / D-major orchestral battle development of Wick's Theme."""
    bpm = 154.0
    bars = 48
    beats_per_bar = 4.0
    total_beats = bars * beats_per_bar
    w = _Writer(score, bpm, total_beats, seed=8154)

    # Chord progression per bar: (bass_root, harmony_voicing).
    chords: list[tuple[int, tuple[int, ...]]] = [
        # Bars 0..7 (Intro / Kinetic B-minor Ostinato)
        (47, (59, 62, 66)),  # Bm
        (47, (59, 62, 66)),  # Bm
        (43, (55, 59, 62)),  # G
        (45, (57, 61, 64)),  # A
        (47, (59, 62, 66)),  # Bm
        (40, (55, 59, 64)),  # Em
        (43, (55, 59, 62)),  # G
        (42, (58, 61, 66)),  # F#7
        # Bars 8..15 (Battle A1: Fierce B-minor transformation of Wick's Theme)
        (47, (59, 62, 66)),  # Bm
        (43, (55, 59, 62)),  # G
        (47, (59, 62, 66)),  # Bm
        (42, (58, 61, 66)),  # F#7
        (40, (55, 59, 64)),  # Em
        (50, (59, 62, 66)),  # Bm/D
        (49, (55, 59, 64)),  # C#m7b5
        (42, (58, 61, 66)),  # F#7
        # Bars 16..23 (Battle A2: Heroic D-major surge echoing Wick's playful motif!)
        (50, (57, 62, 66)),  # D
        (49, (57, 61, 64)),  # A/C#
        (47, (59, 62, 66)),  # Bm
        (43, (55, 59, 62)),  # G
        (40, (55, 59, 64)),  # Em
        (45, (57, 61, 67)),  # A7
        (50, (57, 62, 66)),  # D
        (45, (57, 61, 64)),  # A
        # Bars 24..31 (B Section: Heroic Stakes & ONE statement of Family Motif)
        (43, (59, 62, 66)),  # Gmaj7
        (45, (57, 61, 64)),  # A
        (50, (57, 61, 66)),  # Dmaj7 (Family motif bar 1: F#4 -> A4)
        (47, (57, 62, 66)),  # Bm7   (Family motif bar 2: E4 -> D4)
        (40, (55, 59, 64)),  # Em
        (42, (57, 61, 66)),  # F#m
        (43, (59, 62, 67)),  # G
        (42, (58, 61, 66)),  # F#7
        # Bars 32..39 (C Section: High-stakes duel & syncopated counterpoint)
        (40, (55, 59, 64)),  # Em
        (49, (55, 59, 64)),  # C#m7b5
        (42, (58, 61, 66)),  # F#7
        (47, (59, 62, 66)),  # Bm
        (43, (55, 59, 62)),  # G
        (40, (55, 59, 64)),  # Em
        (49, (57, 61, 65)),  # C#7
        (42, (58, 61, 66)),  # F#7
        # Bars 40..47 (Climax Recap & Seamless Turnaround into Bar 0 Bm)
        (47, (59, 62, 66)),  # Bm
        (43, (55, 59, 62)),  # G
        (45, (57, 61, 64)),  # A
        (50, (57, 62, 66)),  # D
        (43, (55, 59, 62)),  # G
        (40, (55, 59, 64)),  # Em
        (42, (59, 61, 66)),  # F#7sus4
        (42, (58, 61, 66)),  # F#7 -> resolves to Bm at bar 0
    ]

    # --- Rhythmic Engine: Pizzicato motor, Timpani, Strings, Brass punches, Percussion ---
    for bar in range(bars):
        t0 = bar * beats_per_bar
        root, triad = chords[bar]
        section = bar // 8
        in_sec = bar % 8
        dyn = _phrase_vel(96 if section != 3 else 82, in_sec, 8, 10)
        if section == 5:
            dyn = min(116, dyn + 8)

        # 1) Pizzicato Strings: kinetic 8th-note rhythmic motor connecting back to Wick's Theme!
        if section == 3 and in_sec < 6:
            # Breath during heroic B section: quarter-note pulse.
            for b in range(4):
                p = root if b == 0 else triad[b % 3]
                w.note(PIZZICATO, t0 + b, 0.36, p, dyn - 14 + (6 if b == 0 else 0), jitter=0.008)
        elif section == 4:
            # Syncopated 3+3+2 battle pulse in section C.
            for off, idx, acc in ((0.0, 0, 10), (0.5, 1, -6), (1.5, 2, 8), (2.0, 0, -4), (3.0, 2, 10), (3.5, 1, -6)):
                p = root if idx == 0 else triad[idx]
                w.note(PIZZICATO, t0 + off, 0.30, p, dyn - 6 + acc, jitter=0.007)
        else:
            # Relentless driving 8th-note ostinato pattern.
            pat = (root, triad[0], triad[1], triad[0], triad[2], triad[1], triad[0], triad[1])
            for step, p in enumerate(pat):
                acc = 8 if step in (0, 3, 6) else -6
                w.note(PIZZICATO, t0 + step * 0.5, 0.28, p, dyn - 8 + acc, jitter=0.007)

        # 2) Timpani: thunderous orchestral bass & dramatic cadential rolls.
        timp_p = root if root <= 52 else root - 12
        if section == 3 and in_sec in (2, 3):
            # Heartbeat timpani under the family motif.
            w.note(TIMPANI, t0, 0.85, timp_p, 82, jitter=0.008)
            w.note(TIMPANI, t0 + 2.0, 0.85, timp_p, 76, jitter=0.008)
        elif in_sec == 7:
            # Exciting 8th-note crescendo roll into the next section!
            for s in range(8):
                w.note(TIMPANI, t0 + s * 0.5, 0.38, timp_p, 76 + s * 6, jitter=0.006)
        else:
            w.note(TIMPANI, t0, 0.70, timp_p, dyn + 4, jitter=0.006)
            w.note(TIMPANI, t0 + 1.5, 0.45, timp_p, dyn - 8, jitter=0.008)
            w.note(TIMPANI, t0 + 2.5, 0.45, timp_p, dyn - 4, jitter=0.008)
            if in_sec % 2 == 1:
                w.note(TIMPANI, t0 + 3.5, 0.38, timp_p + 7 if timp_p <= 47 else timp_p - 5, dyn - 2, jitter=0.008)

        # 3) Bowed String Ensemble: driving harmonic weight & soaring pads.
        if section == 3:
            # Lush, wide bowed chords in the heroic B section.
            w.chord(STRINGS, t0, 3.85, [root, triad[0], triad[1], triad[2]], dyn - 4, roll=0.015)
        elif section == 0 and in_sec < 4:
            # Crisp downbeat marcato stabs during intro build.
            w.chord(STRINGS, t0, 0.70, [triad[0], triad[1], triad[2]], dyn - 2, roll=0.010)
            w.chord(STRINGS, t0 + 2.5, 0.55, [triad[0], triad[1], triad[2]], dyn - 6, roll=0.010)
        else:
            # Energetic rhythmic string backing.
            w.chord(STRINGS, t0, 1.35, [triad[0], triad[1], triad[2]], dyn - 10, roll=0.012)
            w.chord(STRINGS, t0 + 1.5, 0.90, [triad[0], triad[1], triad[2]], dyn - 14, roll=0.012)
            w.chord(STRINGS, t0 + 2.5, 1.30, [triad[0], triad[1], triad[2]], dyn - 8, roll=0.012)

        # 4) French Horn rhythmic warmth & counter-stabs (except bars 24..27 where Horn takes lead).
        if section in (1, 2, 4, 5):
            h_vel = dyn - 4
            if in_sec % 2 == 0:
                w.note(FRENCH_HORN, t0, 1.40, triad[0], h_vel, jitter=0.010)
                w.note(FRENCH_HORN, t0 + 1.5, 0.90, triad[1], h_vel + 4, jitter=0.010)
                w.note(FRENCH_HORN, t0 + 2.5, 1.25, triad[2], h_vel + 6, jitter=0.010)
            else:
                w.note(FRENCH_HORN, t0, 0.85, triad[2], h_vel + 2, jitter=0.010)
                w.note(FRENCH_HORN, t0 + 1.0, 0.85, triad[1], h_vel - 2, jitter=0.010)
                w.note(FRENCH_HORN, t0 + 2.0, 1.65, triad[0], h_vel + 4, jitter=0.010)

        # 5) Orchestral Battle Percussion (Kick, Snare, Toms, Hats, Crash, Tambourine/Woodblock).
        if in_sec == 0 and section in (0, 1, 2, 4, 5):
            w.note(PERCUSSION, t0, 1.80, CRASH, min(118, dyn + 6), jitter=0.005)
        if section == 3 and in_sec < 6:
            # Dramatic cinematic pulse during B section.
            w.note(PERCUSSION, t0, 0.35, KICK, 88, jitter=0.006)
            w.note(PERCUSSION, t0 + 2.0, 0.30, LOW_TOM, 76, jitter=0.008)
            w.note(PERCUSSION, t0 + 3.0, 0.25, TAMBOURINE, 66, jitter=0.010)
        elif in_sec == 7:
            # Snare + tom fill into the next section downbeat!
            w.note(PERCUSSION, t0, 0.30, KICK, 104, jitter=0.005)
            w.note(PERCUSSION, t0 + 1.0, 0.25, SNARE, 98, jitter=0.006)
            w.note(PERCUSSION, t0 + 2.0, 0.22, SNARE, 102, jitter=0.006)
            w.note(PERCUSSION, t0 + 2.5, 0.20, HI_TOM, 96, jitter=0.006)
            w.note(PERCUSSION, t0 + 3.0, 0.20, MID_TOM, 102, jitter=0.006)
            w.note(PERCUSSION, t0 + 3.5, 0.20, SNARE, 112, jitter=0.006)
            w.note(PERCUSSION, t0 + 3.75, 0.18, SNARE, 116, jitter=0.005)
        else:
            # Driving JRPG battle drum kit groove.
            w.note(PERCUSSION, t0, 0.32, KICK, dyn + 4, jitter=0.005)
            w.note(PERCUSSION, t0 + 1.0, 0.26, SNARE, dyn + 2, jitter=0.006)
            w.note(PERCUSSION, t0 + 1.5, 0.26, KICK, dyn - 6, jitter=0.007)
            w.note(PERCUSSION, t0 + 2.5, 0.28, KICK, dyn, jitter=0.006)
            w.note(PERCUSSION, t0 + 3.0, 0.26, SNARE, dyn + 4, jitter=0.006)
            for h_step in range(8):
                hat = OPEN_HAT if (h_step == 7 and in_sec % 2 == 1) else CLOSED_HAT
                w.note(PERCUSSION, t0 + h_step * 0.5, 0.18, hat, 64 if h_step % 2 == 0 else 50, jitter=0.008)
            if section == 2:
                # Playful tactile woodblock & tambourine callback to Wick's Theme during the D-major chorus!
                w.note(PERCUSSION, t0 + 0.5, 0.16, HI_WOOD, 74, jitter=0.008)
                w.note(PERCUSSION, t0 + 2.0, 0.24, TAMBOURINE, 76, jitter=0.009)
            if section in (4, 5) and in_sec % 2 == 1:
                w.note(PERCUSSION, t0 + 3.5, 0.20, SNARE, dyn - 4, jitter=0.007)

    # --- Heroic Intro Call (Bars 0..7): Horn & Trumpet fanfare over the kinetic ostinato ---
    intro_horn: list[tuple[float, float, int | None, float]] = [
        (0.0, 1.5, 59, 1.06), (1.5, 0.5, 62, 1.00), (2.0, 1.0, 66, 1.10), (3.0, 1.0, 64, 1.02),
        (4.0, 2.0, 62, 1.04), (6.0, 1.0, 61, 0.98), (7.0, 1.0, 59, 1.00),
        (8.0, 1.5, 67, 1.08), (9.5, 0.5, 66, 1.02), (10.0, 2.0, 62, 1.00),
        (12.0, 1.5, 64, 1.06), (13.5, 0.5, 66, 1.04), (14.0, 2.0, 69, 1.12),
        (16.0, 1.5, 71, 1.12), (17.5, 0.5, 69, 1.04), (18.0, 2.0, 66, 1.06),
        (20.0, 1.5, 64, 1.04), (21.5, 0.5, 67, 1.06), (22.0, 2.0, 71, 1.10),
        (24.0, 2.0, 67, 1.08), (26.0, 2.0, 71, 1.12),
        (28.0, 2.5, 73, 1.15), (30.5, 0.5, 70, 1.08), (31.0, 1.0, 73, 1.16),
    ]
    _emit_melody(w, FRENCH_HORN, 0.0, intro_horn, base_vel=96, gate=0.88)

    intro_tpt: list[tuple[float, float, int | None, float]] = [
        (16.0, 1.5, 71, 1.06), (17.5, 0.5, 74, 1.04), (18.0, 2.0, 78, 1.14),
        (24.0, 1.5, 79, 1.12), (25.5, 0.5, 78, 1.06), (26.0, 2.0, 74, 1.08),
        (28.0, 2.5, 73, 1.14), (30.5, 0.5, 76, 1.10), (31.0, 1.0, 78, 1.18),
    ]
    _emit_melody(w, TRUMPET, 0.0, intro_tpt, base_vel=94, gate=0.86)

    # --- Battle A1 (Bars 8..15): Fiery Solo Violin + Flute transformation of Wick's Theme ---
    mel_battle_a1: list[tuple[float, float, int | None, float]] = [
        # Bar 8 (Bm): F#5 D5 E5 F#5 G5 F#5 D5 B4
        (0.0, 0.75, 78, 1.12), (0.75, 0.25, 74, 0.98), (1.0, 0.5, 76, 1.02), (1.5, 0.5, 78, 1.06),
        (2.0, 0.5, 79, 1.08), (2.5, 0.5, 78, 1.04), (3.0, 0.5, 74, 1.00), (3.5, 0.5, 71, 0.96),
        # Bar 9 (G): G5.. F#5 E5 D5
        (4.0, 1.5, 79, 1.14), (5.5, 0.5, 78, 1.04), (6.0, 1.0, 76, 1.02), (7.0, 1.0, 74, 0.98),
        # Bar 10 (Bm): D5 B4 C#5 D5 F#5 E5 D5
        (8.0, 0.75, 74, 1.08), (8.75, 0.25, 71, 0.96), (9.0, 0.5, 73, 1.00), (9.5, 0.5, 74, 1.04),
        (10.0, 1.0, 78, 1.12), (11.0, 0.5, 76, 1.04), (11.5, 0.5, 74, 1.00),
        # Bar 11 (F#7): C#5.. A#4 C#5
        (12.0, 2.0, 73, 1.08), (14.0, 1.0, 70, 1.00), (15.0, 1.0, 73, 1.06),
        # Bar 12 (Em): E5 G5 A5 B5
        (16.0, 1.0, 76, 1.10), (17.0, 0.5, 79, 1.04), (17.5, 0.5, 81, 1.08), (18.0, 1.5, 83, 1.16), (19.5, 0.5, 79, 1.02),
        # Bar 13 (Bm/D): F#5.. D5 F#5
        (20.0, 1.5, 78, 1.12), (21.5, 0.5, 74, 1.00), (22.0, 1.0, 78, 1.08), (23.0, 1.0, 81, 1.12),
        # Bar 14 (C#m7b5): G5 F#5 E5 D5 C#5
        (24.0, 1.0, 79, 1.12), (25.0, 0.5, 78, 1.04), (25.5, 0.5, 76, 1.02), (26.0, 1.0, 74, 1.00), (27.0, 1.0, 73, 1.04),
        # Bar 15 (F#7): C#5.. F#5 A5 (launches into D major!)
        (28.0, 2.0, 73, 1.10), (30.0, 1.0, 78, 1.12), (31.0, 1.0, 81, 1.16),
    ]
    _emit_melody(w, VIOLIN, 8 * beats_per_bar, mel_battle_a1, base_vel=104, gate=0.88)
    _emit_melody(w, FLUTE, 8 * beats_per_bar, mel_battle_a1, base_vel=86, gate=0.84, octave_shift=0)

    # --- Battle A2 (Bars 16..23): Exhilarating D-major Chorus directly echoing Wick's Theme! ---
    mel_battle_a2: list[tuple[float, float, int | None, float]] = [
        # Bar 16 (D): A5 F#5 G5 A5 B5
        (0.0, 1.0, 81, 1.14), (1.0, 0.5, 78, 1.02), (1.5, 0.5, 79, 1.04),
        (2.0, 1.0, 81, 1.10), (3.0, 1.0, 83, 1.12),
        # Bar 17 (A/C#): D6.. B5 A5
        (4.0, 1.5, 86, 1.18), (5.5, 0.5, 83, 1.06), (6.0, 1.0, 81, 1.04), (7.0, 1.0, 76, 1.00),
        # Bar 18 (Bm): F#5 D5 E5 F#5 B5
        (8.0, 1.0, 78, 1.10), (9.0, 0.5, 74, 1.00), (9.5, 0.5, 76, 1.02),
        (10.0, 1.0, 78, 1.08), (11.0, 1.0, 83, 1.14),
        # Bar 19 (G): G5.. A5 B5
        (12.0, 2.0, 79, 1.10), (14.0, 1.0, 81, 1.06), (15.0, 1.0, 83, 1.10),
        # Bar 20 (Em): E5 G5 B5 D6
        (16.0, 1.0, 76, 1.08), (17.0, 0.5, 79, 1.04), (17.5, 0.5, 83, 1.10), (18.0, 2.0, 86, 1.16),
        # Bar 21 (A7): C#6.. A5 E5
        (20.0, 1.5, 85, 1.14), (21.5, 0.5, 81, 1.04), (22.0, 1.0, 76, 1.02), (23.0, 1.0, 81, 1.08),
        # Bar 22 (D): D6.. A5 F#5
        (24.0, 2.0, 86, 1.18), (26.0, 1.0, 81, 1.08), (27.0, 1.0, 78, 1.04),
        # Bar 23 (A): E5.. F#5 G5
        (28.0, 2.0, 76, 1.06), (30.0, 1.0, 78, 1.04), (31.0, 1.0, 79, 1.08),
    ]
    _emit_melody(w, VIOLIN, 16 * beats_per_bar, mel_battle_a2, base_vel=106, gate=0.90)
    _emit_melody(w, FLUTE, 16 * beats_per_bar, mel_battle_a2, base_vel=92, gate=0.86)
    # Triumphant Trumpet fanfare punctuation on strong chorus bars.
    tpt_a2 = [
        (0.0, 1.5, 74, 1.06), (2.0, 2.0, 78, 1.12),
        (4.0, 2.0, 81, 1.14), (6.0, 2.0, 76, 1.04),
        (16.0, 2.0, 76, 1.08), (20.0, 2.0, 73, 1.06),
        (24.0, 2.5, 74, 1.14), (28.0, 3.0, 76, 1.08),
    ]
    _emit_melody(w, TRUMPET, 16 * beats_per_bar, tpt_a2, base_vel=90, gate=0.84)

    # --- B Section (Bars 24..31): Noble Stakes & THE ONE FAMILY MOTIF (bars 26..27) ---
    b_lead_open = [
        # Bar 24 (Gmaj7): B4.. D5 F#5
        (0.0, 2.0, 71, 1.04), (2.0, 1.0, 74, 1.06), (3.0, 1.0, 78, 1.10),
        # Bar 25 (A): E5.. C#5 A4
        (4.0, 2.0, 76, 1.06), (6.0, 1.0, 73, 1.00), (7.0, 1.0, 69, 0.96),
    ]
    _emit_melody(w, FRENCH_HORN, 24 * beats_per_bar, b_lead_open, base_vel=94, gate=0.94)
    _emit_melody(w, VIOLIN, 24 * beats_per_bar, b_lead_open, base_vel=86, gate=0.95)

    # Bars 26..27: Noble Family Motif F#4 A4 E4 D4 (66, 69, 64, 62) in French Horn + Solo Violin ONCE!
    motif_t0 = 26 * beats_per_bar
    battle_motif = [
        (0.0, 2.0, FAMILY_MOTIF[0], 1.06),  # F#4 (66)
        (2.0, 2.0, FAMILY_MOTIF[1], 1.14),  # A4  (69)
        (4.0, 2.0, FAMILY_MOTIF[2], 1.08),  # E4  (64)
        (6.0, 2.0, FAMILY_MOTIF[3], 1.04),  # D4  (62)
    ]
    _emit_melody(w, FRENCH_HORN, motif_t0, battle_motif, base_vel=100, gate=0.95)
    _emit_melody(w, VIOLIN, motif_t0, battle_motif, base_vel=92, gate=0.96)
    # Sparkling Flute counter-arpeggio floating high above the family motif.
    flute_b_counter = [
        (0.5, 0.5, 81, 0.88), (1.0, 0.5, 85, 0.92), (1.5, 0.5, 86, 0.96), (2.0, 2.0, 90, 1.02),
        (4.5, 0.5, 79, 0.88), (5.0, 0.5, 83, 0.94), (5.5, 0.5, 86, 0.98), (6.0, 2.0, 88, 1.04),
    ]
    _emit_melody(w, FLUTE, motif_t0, flute_b_counter, base_vel=82, gate=0.90)

    # Bars 28..31 (Em -> F#m -> G -> F#7): Coiling dramatic climb into the duel!
    b_climb = [
        (0.0, 1.5, 76, 1.04), (1.5, 0.5, 74, 0.98), (2.0, 2.0, 71, 1.02),
        (4.0, 1.5, 78, 1.08), (5.5, 0.5, 76, 1.02), (6.0, 2.0, 73, 1.06),
        (8.0, 1.5, 79, 1.12), (9.5, 0.5, 81, 1.10), (10.0, 2.0, 83, 1.16),
        (12.0, 2.5, 85, 1.18), (14.5, 0.5, 83, 1.12), (15.0, 1.0, 82, 1.16),
    ]
    _emit_melody(w, VIOLIN, 28 * beats_per_bar, b_climb, base_vel=98, gate=0.90)
    tpt_b_climb = [
        (8.0, 1.5, 74, 1.08), (9.5, 0.5, 76, 1.06), (10.0, 2.0, 79, 1.12),
        (12.0, 2.5, 78, 1.14), (14.5, 0.5, 76, 1.10), (15.0, 1.0, 78, 1.14),
    ]
    _emit_melody(w, TRUMPET, 28 * beats_per_bar, tpt_b_climb, base_vel=92, gate=0.86)

    # --- C Section (Bars 32..39): High-stakes Violin / Flute duel + Brass punches ---
    duel_vln = [
        # Bar 32 (Em): rapid agile figure
        (0.0, 0.5, 79, 1.10), (0.5, 0.5, 83, 1.06), (1.0, 0.5, 88, 1.14), (1.5, 0.5, 86, 1.06),
        (2.0, 0.5, 83, 1.04), (2.5, 0.5, 79, 1.00), (3.0, 1.0, 76, 1.06),
        # Bar 33 (C#m7b5)
        (4.0, 0.5, 79, 1.08), (4.5, 0.5, 83, 1.04), (5.0, 0.5, 85, 1.12), (5.5, 0.5, 83, 1.04),
        (6.0, 1.0, 79, 1.02), (7.0, 1.0, 76, 1.00),
        # Bar 34 (F#7)
        (8.0, 1.0, 78, 1.12), (9.0, 0.5, 82, 1.08), (9.5, 0.5, 85, 1.14), (10.0, 2.0, 88, 1.18),
        # Bar 35 (Bm)
        (12.0, 1.5, 86, 1.16), (13.5, 0.5, 83, 1.06), (14.0, 1.0, 78, 1.04), (15.0, 1.0, 74, 1.00),
        # Bars 36..39 (G -> Em -> C#7 -> F#7): soaring sprint to the climax!
        (16.0, 0.5, 79, 1.10), (16.5, 0.5, 83, 1.08), (17.0, 0.5, 86, 1.14), (17.5, 0.5, 83, 1.06),
        (18.0, 1.0, 79, 1.04), (19.0, 1.0, 83, 1.08),
        (20.0, 0.5, 88, 1.16), (20.5, 0.5, 86, 1.08), (21.0, 0.5, 83, 1.06), (21.5, 0.5, 79, 1.02),
        (22.0, 1.0, 83, 1.10), (23.0, 1.0, 86, 1.14),
        (24.0, 1.5, 85, 1.16), (25.5, 0.5, 83, 1.08), (26.0, 1.0, 80, 1.06), (27.0, 1.0, 85, 1.12),
        (28.0, 1.5, 82, 1.14), (29.5, 0.5, 85, 1.12), (30.0, 1.0, 88, 1.18), (31.0, 1.0, 90, 1.20),
    ]
    _emit_melody(w, VIOLIN, 32 * beats_per_bar, duel_vln, base_vel=104, gate=0.84)

    duel_flute = [
        (2.0, 0.5, 83, 1.06), (2.5, 0.5, 86, 1.10), (3.0, 1.0, 88, 1.12),
        (6.0, 0.5, 83, 1.04), (6.5, 0.5, 85, 1.08), (7.0, 1.0, 88, 1.10),
        (10.0, 0.5, 85, 1.08), (10.5, 0.5, 88, 1.10), (11.0, 1.0, 90, 1.14),
        (14.0, 0.5, 83, 1.04), (14.5, 0.5, 86, 1.08), (15.0, 1.0, 90, 1.12),
        (24.0, 1.5, 85, 1.08), (26.0, 2.0, 89, 1.12),
        (28.0, 1.5, 90, 1.14), (29.5, 0.5, 88, 1.10), (30.0, 2.0, 85, 1.16),
    ]
    _emit_melody(w, FLUTE, 32 * beats_per_bar, duel_flute, base_vel=92, gate=0.82)

    duel_tpt = [
        (0.0, 0.75, 76, 1.08), (1.5, 0.75, 79, 1.10), (3.0, 0.75, 76, 1.06),
        (8.0, 0.75, 78, 1.10), (9.5, 0.75, 73, 1.06), (11.0, 0.75, 78, 1.12),
        (16.0, 0.75, 79, 1.10), (17.5, 0.75, 74, 1.06), (19.0, 0.75, 79, 1.12),
        (24.0, 1.5, 73, 1.10), (26.0, 1.5, 77, 1.12),
        (28.0, 2.0, 78, 1.14), (30.0, 1.8, 82, 1.18),
    ]
    _emit_melody(w, TRUMPET, 32 * beats_per_bar, duel_tpt, base_vel=96, gate=0.80)

    # --- Climax Recap & Seamless Turnaround (Bars 40..47): Full Tutti -> F#7 -> Bar 0 Bm ---
    mel_climax: list[tuple[float, float, int | None, float]] = [
        # Bar 40 (Bm): triumphant high octave callback of A1
        (0.0, 0.75, 90, 1.16), (0.75, 0.25, 86, 1.04), (1.0, 0.5, 88, 1.08), (1.5, 0.5, 90, 1.12),
        (2.0, 0.5, 91, 1.14), (2.5, 0.5, 90, 1.10), (3.0, 0.5, 86, 1.06), (3.5, 0.5, 83, 1.04),
        # Bar 41 (G)
        (4.0, 1.5, 91, 1.18), (5.5, 0.5, 90, 1.08), (6.0, 1.0, 88, 1.06), (7.0, 1.0, 86, 1.04),
        # Bar 42 (A)
        (8.0, 1.5, 85, 1.14), (9.5, 0.5, 88, 1.10), (10.0, 1.0, 86, 1.08), (11.0, 1.0, 85, 1.06),
        # Bar 43 (D)
        (12.0, 2.0, 86, 1.18), (14.0, 1.0, 81, 1.08), (15.0, 1.0, 78, 1.04),
        # Bar 44 (G)
        (16.0, 1.0, 79, 1.12), (17.0, 0.5, 83, 1.08), (17.5, 0.5, 86, 1.14), (18.0, 2.0, 83, 1.12),
        # Bar 45 (Em)
        (20.0, 1.0, 76, 1.10), (21.0, 0.5, 79, 1.08), (21.5, 0.5, 83, 1.12), (22.0, 2.0, 79, 1.10),
        # Bar 46 (F#7sus4)
        (24.0, 1.5, 78, 1.14), (25.5, 0.5, 81, 1.10), (26.0, 2.0, 83, 1.14),
        # Bar 47 (F#7 -> charged dominant turnaround into Bar 0 Bm!)
        (28.0, 1.5, 82, 1.16), (29.5, 0.5, 85, 1.14), (30.0, 1.0, 82, 1.14), (31.0, 0.85, 78, 1.18),
    ]
    _emit_melody(w, FLUTE, 40 * beats_per_bar, mel_climax, base_vel=98, gate=0.88)
    _emit_melody(w, VIOLIN, 40 * beats_per_bar, mel_climax, base_vel=108, gate=0.90, octave_shift=-12)
    tpt_climax = [
        (0.0, 2.0, 78, 1.14), (2.0, 2.0, 74, 1.08),
        (4.0, 2.0, 79, 1.14), (6.0, 2.0, 74, 1.08),
        (8.0, 2.0, 76, 1.12), (10.0, 2.0, 73, 1.08),
        (12.0, 2.5, 74, 1.16), (16.0, 2.0, 79, 1.12),
        (20.0, 2.0, 76, 1.10), (24.0, 2.0, 78, 1.14),
        (28.0, 1.5, 73, 1.14), (29.5, 0.5, 76, 1.12), (30.0, 1.85, 78, 1.18),
    ]
    _emit_melody(w, TRUMPET, 40 * beats_per_bar, tpt_climax, base_vel=102, gate=0.86)
