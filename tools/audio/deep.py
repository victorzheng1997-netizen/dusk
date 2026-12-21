"""What We Knew. Inquiry's first question takes twice as long to ask."""


def deep(s):
    s.setup(64, 96)
    # Bassoon, an octave below the old clarinet. The answer always comes late.
    question = [(0, 54, 2.74), (3, 50, .85), (4, 49, 1.76), (6, 47, 1.37)]
    lines = [
        question,
        [(1, 52, 1.41), (2.5, 54, .44), (3, 55, 2.26), (6, 54, 1.26)],
        [(.5, 55, 1.84), (2.5, 54, .46), (3, 50, 1.71), (5, 47, 1.62)],
        [(1.5, 49, 1.38), (3, 52, 1.72), (5, 49, 1.18)],
        # The clarinet picks up the unfinished answer.
        [(1, 59, 1.84), (3, 64, 1.26), (4.5, 66, 1.17), (6, 62, 1.77)],
        [(.5, 61, 1.38), (2, 59, 2.23), (5.5, 57, 1.47)],
        [(0, 52, 2.31), (2.5, 55, .43), (3, 59, 2.32), (6, 57, 1.22)],
        [(.5, 54, 1.84), (2.5, 52, .44), (3, 49, 2.82)],
        # For Ada. Keep the opening rhythm, let the falling third turn up.
        [(0, 66, 2.71), (3, 69, .93), (4, 64, 1.91), (6, 62, 1.86)],
        [(1, 59, 1.92), (3, 57, 1.19), (4.5, 55, 2.34)],
        question[:2] + [(4, 52, 1.72), (6, 50, 1.29)],
        [(1, 47, 1.85), (3, 50, .89), (4, 49, 2.52)],
    ]
    for i, phrase in enumerate(lines):
        reed = 71 if i in (4, 5, 8, 9) else 70
        for beat, key, span in phrase:
            # Settle the louder bassoon replies and keep the low clarinet audible.
            if reed == 71:
                velocity = 61 if key <= 61 else 54
            else:
                velocity = 52 if i in (6, 10) or (i == 1 and beat >= 3) else 56
            s.note(reed, i*8+beat, span, key, velocity - (5 if span < 1 else 0))

    # A soft electric piano and harp share the three plucks. The strings
    # hold common tones across the bar line while the bass moves underneath.
    chords = [
        (35, 57, 62), (33, 54, 61), (31, 59, 62), (40, 59, 67),
        (35, 57, 62), (31, 55, 62), (40, 59, 64), (30, 57, 61),
        (31, 50, 54), (38, 57, 54), (33, 52, 57), (35, 50, 54),
        (40, 55, 62), (38, 54, 62), (33, 57, 64), (30, 52, 61),
        (38, 54, 57), (37, 52, 57), (35, 50, 54), (31, 50, 59),
        (35, 57, 62), (31, 59, 62), (40, 55, 59), (30, 52, 59),
    ]
    for bar, (root, inner, outer) in enumerate(chords):
        t = bar*4
        s.note(4, t, 3.84, root, 54)
        if bar not in (3, 9, 15, 17, 21):
            s.note(46, t+1.5, 2.3, inner, 40)
        if bar not in (1, 5, 10, 14, 16, 20):
            s.note(4, t+3, 1, outer, 43)
    for pair, key in enumerate([66, 62, 59, 64, 50, 52, 66, 64, 57, 50, 59, 54]):
        s.note(49, pair*8+.16, 7.56, key, 30)
