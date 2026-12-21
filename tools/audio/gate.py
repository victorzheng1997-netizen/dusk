"""Behind the Gate. The harbour accordion keeps getting cut short."""


def gate(s):
    s.setup(108, 128)
    # Each pair of bars is a single breath. The third knock comes early.
    hook = [(0, 66, .68), (.75, 67, .23), (1, 66, .38), (1.5, 62, 1.24),
            (3, 61, .45), (3.5, 59, 1.78)]
    phrases = [
        hook + [(6, 59, .42), (6.5, 62, .41), (7, 64, .77)],
        hook[:-1] + [(3.5, 64, 1.26), (5, 62, .48), (5.5, 61, 1.83)],
        hook + [(5.5, 62, .81), (6.5, 66, .41), (7, 69, .84)],
        [(0, 71, 1.38), (1.5, 69, .46), (2, 67, .82), (3, 66, 1.4),
         (4.5, 64, .41), (5, 62, .43), (5.5, 61, 1.12), (7, 58, .62)],
        # Ada's four notes, finally allowed to finish.
        [(0, 66, 1.4), (1.5, 69, 1.2), (3, 64, 1.8), (5, 62, 2.35)],
        [(0, 67, 1.32), (1.5, 71, 1.15), (3, 66, 1.86),
         (5, 64, .43), (5.5, 62, .86), (6.5, 61, 1.25)],
        [(0, 71, .68), (.75, 73, .23), (1, 71, .39), (1.5, 69, 1.2),
         (3, 66, .4), (3.5, 67, 1.72), (5.5, 66, .88), (6.5, 62, 1.24)],
        hook[:4] + [(3, 64, .78), (4, 61, 1.28), (5.5, 58, 1.26),
                    (7, 61, .38), (7.5, 64, .36)],
        # The reply starts in the gap after the first knock.
        [(.5, 62, .38), (1, 64, .4), (1.5, 66, 1.23), (3, 62, .64),
         (4, 61, .77), (5, 62, .38), (5.5, 64, 1.74)],
        [(0, 67, .68), (.75, 69, .23), (1, 67, .38), (1.5, 64, 1.26),
         (3, 62, .42), (3.5, 59, 1.42), (5.5, 62, .67), (6.5, 66, .87)],
        hook[:4] + [(3, 59, .82), (4, 64, 1.2), (5.5, 67, .84), (6.5, 64, .91)],
        [(0, 62, 1.27), (1.5, 66, .68), (2.5, 62, .38), (3, 61, 1.65),
         (5.5, 58, .86), (7, 61, .67)],
        # Piano answers in reverse, then lets the last note hang.
        [(0, 62, 1.28), (1.5, 64, 1.12), (3, 69, 1.73), (5, 66, 2.44)],
        [(.5, 64, .85), (1.5, 67, 1.28), (3, 62, 1.56), (5.5, 61, 1.77)],
        hook + [(6, 62, .37), (6.5, 64, .42), (7, 67, .84)],
        [(0, 66, .68), (.75, 67, .23), (1, 66, .38), (1.5, 64, 1.23),
         (3, 62, .72), (4, 61, 1.21), (5.5, 58, 1.35), (7.5, 61, .42)],
    ]
    for i, phrase in enumerate(phrases):
        quiet = i in (4, 5, 12, 13)
        for offset, pitch, length in phrase:
            v = 79 if quiet else 119 if i in (6, 7, 11, 14) else 113
            s.note(0 if quiet else 21, 8*i+offset, length, pitch,
                   v - (10 if length < .5 else 0))

    # Low piano and plucked strings mark 3 + 3 + 2 eighths.
    changes = {
        'b': (35, 50, 54), 'g': (31, 47, 50), 'e': (40, 47, 55),
        'f': (30, 46, 52), 'd': (38, 45, 54), 'a': (33, 49, 52),
    }
    for bar, chord in enumerate('bgef bgef gdef bgef daeb gebf gdef bgef'.replace(' ', '')):
        t = bar * 4
        root, low, high = changes[chord]
        quiet = 8 <= bar % 16 < 12
        lift = 4 if bar in (6, 12, 29) else 0
        s.note(32, t, 2.78 if quiet else 1.26, root, 21 if bar in (16, 19, 21) else 33+lift)
        if bar not in (16, 19, 21):
            s.note(0, t, 1.36, root+12, 26 if 16 <= bar <= 22 else 32+lift)
        if quiet:
            if bar < 24 or bar == 27:
                s.note(42, t+.04, 3.76, low, 28)
            s.note(46, t+1.5, 1.45, high, 34)
            s.note(46, t+3, .92, low+12, 32)
            if bar % 16 < 11:
                continue
        else:
            if 16 <= bar < 20:
                s.note(46, t+.75, .69, high, 29)
                s.note(45, t+1.5, .5, low, 42)
                if bar == 18:
                    continue
                s.note(32, t+3, .39, root, 26)
                s.note(128, t+3, .28, 41, 37)
                continue
            s.note(128, t, .28, 36, 42+lift)
            s.note(45, t+.51, .34, high, 29)
            for key in ((low,) if bar in (5, 21, 22, 28) else (low, high)):
                s.note(0, t+1.5, .44, key, 33+lift)
            s.note(128, t+1.5, .21, 37, 38)
            if lift:
                s.note(42, t+.03, 2.76, low, 26)
                s.note(45, t+2.51, .34, high, 32)
        if bar % 4 == 3:
            for j, drum in enumerate((45, 43, 41)):
                s.note(128, t+3+j*.25, .22, drum, (35, 24, 40)[j])
        else:
            s.note(32, t+3, .58, root+7, 31+lift)
            s.note(45, t+3, .5, low, 37)
            s.note(128, t+3, .28, 41, 36+lift)
