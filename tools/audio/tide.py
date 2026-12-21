"""The town turned against Rook. The family motif is F# A E D, and it opens
Harbour. Here its first note is flattened, on the harbour's reeds, over boots on
planks. The horns answer with the true one and get dragged under. The second
time they are cut off halfway. 12/8, D minor."""

PIANO, REED_ORGAN, ACCORDION, HARMONICA = 0, 20, 21, 22
CELLO, BASS, TREMOLO, TIMPANI = 42, 43, 44, 47
STRINGS, TROMBONE, HORN, CLARINET, TAIKO, KIT = 48, 57, 60, 71, 116, 128
KICK, STICK, LOW_TOM, CRASH = 36, 37, 41, 49
BAR = 6  # Quarters. Four dotted beats of 1.5.

# Bass, then a three-note voicing kept under the tune.
CH = {'Dm': (38, (50, 57, 62)), 'Bb': (34, (50, 53, 58)), 'A': (33, (49, 55, 57)),
      'Gm': (31, (50, 55, 58)), 'D': (38, (50, 57, 62)), 'G': (31, (50, 55, 59)),
      'C': (36, (48, 55, 60)), 'Eb': (27, (51, 55, 58)), 'D7': (38, (54, 57, 60))}

# Two chords to a bar where a pair is given.
FORM = ['Dm', 'Dm',
        'Dm', 'Dm', 'Bb', 'A', 'Dm', 'Gm', ('Bb', 'A'), 'Dm',
        'Bb', 'Gm', 'Dm', 'A',
        'D', 'G', 'Gm', 'A',
        ('Dm', 'C'), ('Bb', 'A'),
        'Gm', 'Gm', 'Eb', 'D7', 'Dm', 'Gm', ('Bb', 'A'), 'Dm',
        'D', 'G', ('Gm', 'C'), 'A']

TUNE = [
    [(65, 1.5), (69, 1), (67, .5), (64, 1.5), (62, 1.5)],
    [(62, 1), (64, .5), (65, 1.5), (64, 1), (62, .5), (61, 1.5)],
    [(65, 1.5), (70, 1), (69, .5), (67, 1.5), (65, 1.5)],
    [(64, 3), (61, 1), (64, .5), (69, 1.5)],
    [(74, 1.5), (72, 1), (69, .5), (65, 1.5), (69, 1.5)],
    [(70, 1.5), (67, 1), (65, .5), (62, 1.5), (67, 1.5)],
    [(65, 1), (64, .5), (62, 1.5), (61, 1), (64, .5), (69, 1.5)],
    [(62, 4.5), (0, 1.5)],
]


def _line(s, program, t, phrase, velocity, shift=0, gate=.93):
    for pitch, beats in phrase:
        if pitch:
            # Lean on the dotted beats.
            s.note(program, t, beats * gate, pitch + shift, velocity + (5 if t % 1.5 == 0 else -4))
        t += beats


def _reeds(s, t, phrase, velocity):
    # The accordion alone is too soft for a fight, so two more reeds carry it.
    _line(s, HARMONICA, t, phrase, velocity)
    _line(s, REED_ORGAN, t, phrase, velocity - 4)
    _line(s, ACCORDION, t, phrase, 120)


def _halves(bar):
    c = FORM[bar]
    return (c, c) if isinstance(c, str) else c


def tide(s):
    s.setup(159, len(FORM) * BAR)
    for bar in range(len(FORM)):
        t = bar * BAR
        quiet = 10 <= bar < 14
        answer = 14 <= bar < 18 or 28 <= bar < 30
        for half, name in enumerate(_halves(bar)):
            bass, voicing = CH[name]
            if name == 'D' and answer:
                voicing = (50, 57, 66)
            h = t + half * 3
            if quiet:
                s.note(BASS, h, 2.7, bass + 12, 70)
                s.note(TIMPANI, h, .9, bass + 12 if bass < 36 else bass, 58 + (bar - 10) * 5)
                s.note(TIMPANI, h + .5, .8, bass + 12 if bass < 36 else bass, 44 + (bar - 10) * 5)
                for p in voicing:
                    s.note(TREMOLO, h, 2.95, p, 38 + (bar - 10) * 6)
                continue
            # Boots on planks: ONE . and-a TWO, then an answer that shifts its weight.
            steps = [(0, 0, 14), (1, 0, -2), (1.5, 0, 6), (2.5, 7, 0)] if half == 0 else [(0, 0, 8), (.5, 0, -6), (1.5, 3 if name in ('Dm', 'Gm') else 4, 4), (2.5, 0, 0)]
            for off, up, push in steps:
                s.note(CELLO, h + off, .42, bass + 12 + up, 70 + push)
                s.note(BASS, h + off, .42, bass + 12 + (up if up < 5 else -5), 66 + push)
            s.note(TIMPANI, h, 1.1, bass + 12 if bass < 36 else bass, 46 if half == 0 else 38)
            pad = 60 if answer or bar >= 24 else 52
            for p in voicing:
                s.note(STRINGS, h + .04, 2.8, p, pad if bar > 1 else 40)
        if quiet:
            s.note(KIT, t, .5, KICK, 62)
            if bar == 13:
                for i in range(6):
                    s.note(TAIKO, t + 3 + i * .5, .45, 45, 34 + i * 6)
            continue
        for off, v in ((0, 92), (3, 80)):
            s.note(KIT, t + off, .5, KICK, v)
            s.note(TAIKO, t + off, .9, 41, v - 42)
        for off, v in ((1.5, 74), (4.5, 82)):
            s.note(KIT, t + off, .3, STICK, v)
            s.note(TAIKO, t + off, .5, 48, v - 34)
        if bar % 2:
            for off, v in ((5, 66), (5.5, 80)):
                s.note(KIT, t + off, .3, LOW_TOM, v)
        if bar in (2, 14, 24, 28):
            s.note(KIT, t, 4, CRASH, 78)

    # The first breath: two notes from the accordion's low reeds.
    _reeds(s, 0, [(62, 6), (65, 3), (64, 3)], 84)

    for i, phrase in enumerate(TUNE):
        t = (2 + i) * BAR
        _reeds(s, t, phrase, 112)
        _line(s, CLARINET, t, phrase, 66, -12)
        if i >= 4:
            _line(s, HORN, t, phrase, 60, -12)
    # Short brass at the ends of the lines.
    for bar, pitches in ((3, (50, 53, 57)), (5, (49, 52, 57)), (7, (50, 55, 58)), (9, (50, 53, 57)),
                         (25, (50, 55, 58)), (27, (50, 53, 57))):
        for off in (4.5, 5.5):
            for p in pitches:
                s.note(TROMBONE, bar * BAR + off, .4, p, 62)

    # The stomp stops. Ada's shape on the cello, under a piano that won't settle.
    _line(s, CELLO, 10 * BAR, [(62, 3), (65, 3), (58, 1.5), (62, 1.5), (67, 3),
                               (65, 1.5), (69, 1.5), (64, 1.5), (62, 1.5), (61, 4.5), (57, 1.5)], 76, gate=.98)
    for bar in range(10, 14):
        top = {10: 70, 11: 70, 12: 69, 13: 69}[bar]
        for off, p in ((.5, top), (1, top + 4 if bar != 12 else top + 5), (3.5, top), (4, top - 3)):
            s.note(PIANO, bar * BAR + off, 1.2, p, 46 + (bar - 10) * 4)

    # Rook and Wick. The motif with its own first note back, once, then dragged under.
    _line(s, HORN, 14 * BAR, [(66, 3), (69, 3), (64, 3), (62, 3), (62, 1.5), (67, 1.5), (70, 3), (69, 3), (73, 3)], 118, gate=.97)
    _line(s, STRINGS, 14 * BAR, [(66, 3), (69, 3), (64, 3), (62, 3), (62, 1.5), (67, 1.5), (70, 3), (69, 3), (73, 3)], 78, 12, gate=.98)
    _line(s, TROMBONE, 14 * BAR, [(54, 3), (57, 3), (52, 3), (50, 3)], 84, gate=.95)
    _line(s, TROMBONE, 16 * BAR, [(50, 3), (55, 3), (52, 3), (57, 3)], 78, gate=.95)

    # Down the scale and back to the stomp.
    _reeds(s, 18 * BAR, [(74, 1), (72, .5), (69, 1.5), (72, 1), (70, .5), (67, 1.5),
                                   (70, 1), (69, .5), (65, 1.5), (64, 1), (61, .5), (57, 1.5)], 112)
    _line(s, HORN, 18 * BAR, [(62, 3), (60, 3), (58, 3), (57, 3)], 78)
    for i in range(6):
        s.note(TAIKO, 19 * BAR + 3 + i * .5, .45, 45, 40 + i * 6)

    # The second pass goes down a fifth to the low brass. The reeds only heckle.
    for i in range(4):
        t = (20 + i) * BAR
        _line(s, TROMBONE, t, TUNE[i], 98, -7)
        _line(s, HORN, t, TUNE[i], 92, -7)
        _line(s, CELLO, t, TUNE[i], 74, -7)
        top = CH[FORM[20 + i]][1]
        for off in (2.5, 5.5):
            for p in top[1:]:
                s.note(HARMONICA, t + off, .4, p + 12, 74)
                s.note(REED_ORGAN, t + off, .4, p + 12, 70)
    # Then everyone, with the strings above them.
    for i in range(4, 8):
        t = (20 + i) * BAR
        _reeds(s, t, TUNE[i], 116)
        _line(s, STRINGS, t, TUNE[i], 74, 12, gate=.98)
        _line(s, HORN, t, TUNE[i], 84, -12)
    # Rook tries again. This time the answer never gets its last note.
    again = [(66, 3), (69, 3), (64, 3), (67, 3), (70, 3), (67, 1.5), (64, 1.5), (69, 1.5)]
    _line(s, HORN, 28 * BAR, again, 120, gate=.97)
    _line(s, STRINGS, 28 * BAR, again, 82, 12, gate=.98)
    _line(s, TROMBONE, 28 * BAR, [(54, 3), (57, 3), (50, 3), (55, 3), (55, 3), (52, 3)], 84, gate=.95)
    _reeds(s, 31 * BAR + 1.5, [(69, 1), (67, .5), (64, 1), (61, .5), (57, 1.5)], 108)
    for i in range(6):
        s.note(TAIKO, 31 * BAR + 3 + i * .5, .45, 45, 40 + i * 6)
