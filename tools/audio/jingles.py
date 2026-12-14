"""Three short pieces for the end of a fight. Two wins on the family motif
(F# A E D), and Wick's waltz for a new friend. All of them finish at rest."""

FLUTE, CLARINET, HORN, HARP, PIZZICATO, STRINGS, CELLO, TIMPANI, TRIANGLE = 73, 71, 60, 46, 45, 48, 42, 47, 81


def _roll(s, t, chord, length, velocity, gap=.07):
    for i, pitch in enumerate(chord):
        s.note(HARP, t + i * gap, length - i * gap, pitch, velocity - 2 * i)


def win(s):
    # The motif at a trot, with a plucked bass under it.
    s.setup(126, 10)
    for i, pitch in enumerate([69, 74, 76]):
        s.note(CLARINET, i / 3, .3, pitch, 60 + i * 6)
    tune = [(78, 1, 1), (81, 2, .5), (76, 2.5, .5), (74, 3, 3)]
    for pitch, t, beats in tune:
        s.note(FLUTE, t, beats * .95, pitch, 84 if pitch != 74 else 76)
        s.note(CLARINET, t, beats * .95, pitch - 12, 66)
    for t, bass, chord in [(1, 50, (57, 62, 66)), (2, 45, (57, 61, 67)), (3, 50, (57, 62, 66))]:
        s.note(PIZZICATO, t, .5, bass, 82)
        for pitch in chord:
            s.note(PIZZICATO, t + .5, .4, pitch, 58)
    for pitch in (57, 62, 66):
        s.note(STRINGS, 3, 3.6, pitch, 50)
        s.note(HORN, 3, 2.6, pitch - 12 if pitch == 62 else pitch, 46)
    _roll(s, 3, (50, 57, 62, 66, 69, 74, 78), 4, 72, .11)
    s.note(PIZZICATO, 4.5, .5, 50, 70)
    s.note(128, 3, 1, TRIANGLE, 46)


def win_big(s):
    # A horn lets its breath out. The strings come up under the answer.
    s.setup(84, 14)
    harmony = [(0, 2, 47, (59, 62, 66)), (2, 2, 43, (59, 62, 67)), (4, 2, 45, (57, 61, 64)), (6, 5, 38, (57, 62, 66, 69))]
    for t, length, bass, chord in harmony:
        strong = 48 + round(t * 3)
        s.note(CELLO, t, length * .98, bass, strong + 10)
        for pitch in chord:
            s.note(STRINGS, t + .03, length * .99, pitch, strong)
        if t < 6:
            for i, pitch in enumerate((bass + 12, *chord)):
                s.note(HARP, t + i * .5, 1.2, pitch, strong + 12)
    s.note(TIMPANI, 0, 1, 47, 62)
    for i in range(4):
        s.note(TIMPANI, 5 + i * .25, .24, 45, 44 + i * 7)
    s.note(TIMPANI, 6, 2, 38, 78)
    for pitch, t, beats in [(66, 0, 1.5), (69, 1.5, .5), (64, 2, 1), (62, 3, 1), (64, 4, .5), (66, 4.5, .5), (69, 5, 1), (74, 6, 4)]:
        s.note(HORN, t, beats * .96, pitch, 80 if t < 6 else 74)
        if t >= 4:
            s.note(FLUTE, t, beats * .96, pitch + 12, 62)
    _roll(s, 6, (50, 57, 62, 66, 69, 74, 78, 81), 5, 74, .12)
    s.note(128, 6, 2, TRIANGLE, 44)


def friend(s):
    # The first two bars of Wick's waltz on the clarinet. A flute joins in and
    # they finish it together.
    s.setup(112, 15)
    for pitch, t, beats in [(69, 0, 1), (66, 1, .5), (67, 1.5, .5), (69, 2, .5), (71, 2.5, .5), (74, 3, 1.5), (71, 4.5, .5), (69, 5, 1)]:
        s.note(CLARINET, t, beats * .93, pitch, 76)
    for pitch, under, t, beats in [(79, 67, 6, 1), (78, 66, 7, .5), (76, 64, 7.5, .5), (73, 64, 8, 1), (74, 66, 9, 3.5)]:
        s.note(FLUTE, t, beats * .95, pitch, 72)
        s.note(CLARINET, t, beats * .95, under, 60)
    for t, bass, chord in [(0, 50, (57, 62, 66)), (3, 43, (59, 62, 67)), (6, 45, (57, 61, 67))]:
        s.note(PIZZICATO, t, .6, bass, 70)
        for i, pitch in enumerate(chord):
            s.note(HARP, t + .5 + i * .5, 1.2, pitch, 56)
        s.note(STRINGS, t + .05, 2.9, chord[0], 40)
    _roll(s, 9, (50, 57, 62, 66, 69, 74), 5, 62, .13)
    for pitch in (57, 62, 66):
        s.note(STRINGS, 9, 4, pitch, 42)
