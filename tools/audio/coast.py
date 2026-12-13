"""The quay at three distances, and a street waltz for Jean and Mr Dunmore."""
from random import Random

# Bass followed by open voicings for the two hands.
CHORDS = {
    'D': (38, 57, 62, 66, 69), 'G': (43, 55, 59, 62, 69),
    'B': (35, 54, 59, 62, 69), 'A': (33, 52, 57, 61, 69),
    'E': (40, 55, 59, 64, 66), 'F': (42, 54, 57, 61, 64),
    'C': (37, 52, 57, 61, 64), 'H': (42, 54, 58, 61, 64),
}


def line(s, instrument, t, phrase, velocity, shift=0):
    for pitch, beats in phrase:
        if pitch:
            s.note(instrument, t, beats * .93, pitch + shift, velocity)
        t += beats
        velocity = max(41, velocity - 3)


def dusk(s):
    # A horn across the water. In the middle eight the melody changes hands
    # halfway through each question. The last answer stops on the dominant.
    s.setup(72, 96)
    phrases = [
        [(66, 1.5), (69, .5), (64, 1), (62, 1)],
        [(0, .5), (59, .5), (62, 1.5), (64, .5), (66, 1)],
        [(61, 1), (62, .5), (64, .5), (66, 1.5), (69, .5)],
        [(64, 2.5), (0, .5), (61, .5), (62, .5)],
        [(64, 1.5), (67, .5), (71, 1), (69, 1)],
        [(66, 2), (64, .5), (62, .5), (61, 1)],
        [(59, 1), (62, 1), (66, .5), (64, 1.5)],
        [(61, 2), (57, 1), (0, 1)],
        [(71, 1.5), (73, .5), (74, 2)],
        [(73, 1), (69, .5), (66, .5), (64, 2)],
        [(67, 1), (69, 1), (71, 1.5), (74, .5)],
        [(76, 1.5), (73, .5), (69, 1), (0, 1)],
        [(71, 1), (74, .5), (78, 1.5), (76, 1)],
        [(73, 1.5), (69, .5), (66, 2)],
        [(67, 1), (71, 1), (69, .5), (67, .5), (64, 1)],
        [(69, 3), (0, 1)],
    ]
    rng = Random(17)
    for i, key in enumerate('DGB AEFGA BG EA BFEA DGBA EFGA'.replace(' ', '')):
        t = i * 4
        bass, *ch = CHORDS[key]
        strength = [65, 73, 78, 72, 82, 60][i//4]
        lead = 60 if i < 8 else (71 if i % 2 else 73) if i < 16 else 40
        line(s, lead, t, phrases[i if i < 16 else i-16], strength, 12 if i >= 16 else 0)
        s.note(42, t, 3.82, bass+12, strength-14)
        if 4 <= i < 22:
            for j in [0, 2]:
                s.note(48, t+.06, 3.88, ch[j], strength-32)
        for n, j in enumerate([0, 1, 2, 3, 1, 2, 0, 1]):
            if n == 6 or (i % 4 == 3 and n > 4):
                continue
            s.note(46, t+n*.5+rng.uniform(.004, .026), min(1.31, 3.94-n*.5),
                   ch[j], strength - (9 if n == 0 else 19) + rng.randint(-4, 4))
        if i in [3, 7, 15, 19]:
            line(s, 0, t+2, [(76,.5), (74,.5), (69,1)], 53)
        if 16 <= i < 22:
            line(s, 60, t, [(ch[0], 2.5), (ch[1], 1.5)], 53)


def harbour(s):
    # Two dotted beats per bar. Concertina calls, a wooden flute answers.
    s.setup(78, 96)
    tune = [
        [66,69,64,62], [59,62,64], [66,69,71,73], [69],
        [67,71,74], [73,69,66,64], [62,59,64,67], [64,61],
        [74,73,71,69], [67,66,62], [64,66,69], [64,61,57],
        [59,62,67,71], [69,66,62], [64,61,57,61], [62],
    ]
    for i, key in enumerate('DGBA GFEA BGDA GDA D'.replace(' ', '') * 2):
        t = 3*i
        bass, *ch = CHORDS[key]
        phrase = tune[i%16]
        lengths = {1:[2.3], 2:[1.5,1], 3:[1,.5,1.5], 4:[1,.5,.5,1]}
        inst = 21 if (i//4)%2 == 0 else 73
        if i >= 16:
            inst = 71 if inst == 21 else 40
        line(s, inst, t, zip(phrase, lengths[len(phrase)]), 61 if inst == 21 else 69)
        for beat, pitch in [(0,bass), (1.5,bass+7 if key not in 'C' else 45)]:
            s.note(32,t+beat,1.17,pitch,56 if beat == 0 else 47)
        for j, k in enumerate([0,1,2,0,3,2]):
            if i%4 != 3 or j < 4:
                s.note(24,t+j*.5+.012,.69,ch[k], [65,46,53,61,49,42][j])
        if i%4 == 3:
            line(s, 46, t+1.5, [(ch[k]+12,.5) for k in [2,1,0]], 59)
        if 8 <= i < 28:
            s.note(48,t+.06,2.8,ch[1],39)
            s.note(45,t+1.53,.32,ch[2],52)


def inquiry(s):
    # The cannery. A regular plucked bass under an uneven 3 + 3 + 2 figure.
    s.setup(84,96)
    calls = [[66,62,61,59], [0,59,64,66], [67,66,62,59], [61,58,0,0],
             [64,67,71,69], [66,64,61,0], [62,59,57,55], [54,58,61,0]]
    for i, key in enumerate('BEGHEFGH' * 3):
        t = i*4
        bass, *ch = CHORDS[key]
        for k, beat in enumerate([0,1.5,3]):
            s.note(45,t+beat,.42,[bass+12,ch[1],ch[0]][k],[68,53,60][k])
        if i%4 != 3:
            s.note(48,t+.11,3.72,ch[1],39)
        if i%2 == 0 or 8 <= i < 20:
            line(s, 71 if i<8 or i>=16 else 42, t, zip(calls[i%8],[1.5,.5,1,1]), 64, -12 if 8<=i<16 else 0)
        else:
            line(s, 11, t+.5, zip(calls[i%8],[.5,1,.5,1]), 48,12)
        if 8<=i<20:
            for j in range(4):
                s.note(0,t+j+.52,.42,ch[(i+j)%4]+12,39+j*2)
    line(s, 73, 92, [(66,1),(69,.5),(64,1),(62,1)], 53)


def city(s):
    # A slightly late second beat, like the pair finding a shared step.
    s.setup(94,96)
    tune = [[66,69,64,62], [64,61], [62,66,71], [69,66,64],
            [67,71,69,67], [66,62], [59,64,66,67], [64,61],
            [66,69,74], [73,71,69,67], [66,64,62], [61],
            [59,62,66,67], [69,66,62], [64,61,57], [62]]
    for i,key in enumerate('DCBFGFEA DABFE DAD'.replace(' ','')*2):
        t = 3*i
        bass, *ch = CHORDS[key]
        s.note(32,t,1.34,bass,66)
        if i%2 == 0:
            s.note(32,t+2,.77,bass+12,50)
        for b in [1.055,2.02]:
            for j,k in enumerate([0,1,2]):
                s.note(24,t+b+.014*j,.53,ch[k],55 if b<2 else 44)
        notes = tune[i%16]
        lengths = {1:[2.5], 2:[2,1], 3:[1.5,.5,1], 4:[.5,.5,1,1]}
        line(s, [71,0,68,71][i//8], t, zip(notes,lengths[len(notes)]), 69)
        if 8<=i<28:
            line(s, 11,t+1.5,[(ch[3]+12,.5),(ch[2]+12,1)],42)
        if i%4 == 3:
            line(s, 0,t+2,[(ch[1],.33),(ch[2],.33),(ch[3],.33)],49)
