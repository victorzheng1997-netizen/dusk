"""Build editable MIDI and looped Ogg files. See music/README.md."""
import importlib
import re
import subprocess
import sys
from pathlib import Path

import mido
import numpy as np
import tinysoundfont

ROOT = Path(__file__).resolve().parents[2]
FF = ROOT / 'tools/.venv/bin/ffmpeg'
RATE = 44100
PPQ = 480
TRACKS = dict(dusk='coast', harbour='coast', inquiry='coast', city='coast',
              ada='ada', farewell='ada', wick='wick', battle='wick',
              gate='gate', tide='tide', deep='deep',
              win='jingles', win_big='jingles', friend='jingles')
ONCE = ('win', 'win_big', 'friend')  # These end. Everything else loops.


class Score:
    def setup(self, bpm, total_beats):
        self.bpm = bpm
        self.end = round(total_beats * PPQ)
        self.parts = {}

    def note(self, program, start, duration, pitch, velocity):
        a, b = round(start * PPQ), round((start + duration) * PPQ)
        assert 0 <= a < b <= self.end and 0 <= pitch <= 127 and 1 <= velocity <= 127, (program, start, duration, pitch, velocity)
        self.parts.setdefault(program, []).append((a, b, pitch, velocity))

    def write(self, name):
        midi = mido.MidiFile(ticks_per_beat=PPQ)
        header = midi.add_track(name)
        meter = (6, 8) if name == 'harbour' else (12, 8) if name == 'tide' else (3, 4) if name in ('city', 'wick', 'ada', 'friend') else (4, 4)
        header.append(mido.MetaMessage('time_signature', numerator=meter[0], denominator=meter[1]))
        header.append(mido.MetaMessage('key_signature', key='Dm' if name == 'tide' else 'Bm' if name in ('battle', 'inquiry', 'farewell', 'gate', 'deep') else 'D'))
        header.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(self.bpm)))
        header.append(mido.MetaMessage('end_of_track', time=self.end))
        channels = iter(i for i in range(16) if i != 9)
        for program, notes in self.parts.items():
            ch = 9 if program == 128 else next(channels)
            track = midi.add_track('Drums' if ch == 9 else f'GM {program + 1}')
            track.append(mido.Message('program_change', channel=ch, program=program % 128))
            events = []
            # Trim an overlapping release before the same key is struck again.
            following = {}
            for a, b, key, v in sorted(notes, reverse=True):
                b = min(b, following.get(key, b))
                if a == b:
                    continue
                following[key] = a
                events.extend([(a, v, key), (b, 0, key)])
            last = 0
            for t, v, key in sorted(events):
                track.append(mido.Message('note_on' if v else 'note_off', channel=ch,
                                          note=key, velocity=v, time=t-last))
                last = t
        path = ROOT / 'music' / (name + '.mid')
        path.parent.mkdir(exist_ok=True)
        midi.save(path)
        return mido.MidiFile(path)


def render(midi, bank, once=False):
    synth = tinysoundfont.Synth(samplerate=RATE)
    sf = synth.sfload(bank)
    t = 0
    cursor = 0
    end = round(midi.length * RATE)
    audio = np.zeros((end + RATE * 5, 2), dtype=np.float32)

    def advance(stop):
        nonlocal cursor
        if stop > cursor:
            audio[cursor:stop] = np.frombuffer(synth.generate_simple(stop-cursor), np.float32).reshape(-1, 2)
            cursor = stop

    for msg in midi:
        t += msg.time
        advance(round(t * RATE))
        if msg.type == 'program_change':
            drum = msg.channel == 9
            synth.program_select(msg.channel, sf, 128 if drum else 0, msg.program, drum)
            pan = {24:49, 46:79, 71:70, 73:53, 42:57, 45:75, 40:50, 48:68}
            synth.control_change(msg.channel, 10, pan.get(msg.program, 64))
        elif msg.type == 'note_on':
            synth.noteon(msg.channel, msg.note, msg.velocity)
        elif msg.type == 'note_off':
            synth.noteoff(msg.channel, msg.note)
    advance(len(audio))
    # Fold both the instrument releases and the room reflections around the loop.
    # A piece that ends rings on for a moment instead.
    if once:
        end += RATE * 2
    else:
        audio[:len(audio)-end] += audio[end:]
    audio = audio[:end]
    rng = np.random.default_rng(124)
    mono = np.fft.rfft(audio.mean(axis=1))
    for side in range(2):
        impulse = rng.normal(size=RATE*2) * np.exp(-np.arange(RATE*2) / (RATE * .24))
        impulse[:int(RATE * .026)] = 0
        impulse *= .21 / np.linalg.norm(impulse)
        audio[:, side] += np.fft.irfft(mono * np.fft.rfft(impulse, n=end), n=end)
    if once:
        audio[-RATE:] *= np.linspace(1, 0, RATE, dtype=np.float32)[:, None] ** 2
    return audio


def encode(name, audio):
    dest = ROOT / 'game/audio/music' / (name + '.ogg')
    dest.parent.mkdir(exist_ok=True)
    cmd = [FF, '-hide_banner', '-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', '-']
    data = audio.tobytes()
    stats = subprocess.run(cmd + ['-af', 'ebur128=peak=true', '-f', 'null', '-'],
                           input=data, stderr=subprocess.PIPE, check=True).stderr.decode()
    level = float(re.findall(r'I:\s+([-\d.]+) LUFS', stats)[-1])
    peak = float(re.findall(r'Peak:\s+([-\d.]+) dBFS', stats)[-1])
    gain = min(-19-level, -2-peak)
    print(name, round(len(audio)/RATE, 1), 's', round(level+gain, 1), 'LUFS', flush=True)
    subprocess.run(cmd + ['-loglevel', 'error', '-af', f'volume={gain}dB', '-c:a', 'libvorbis',
                          '-q:a', '5', '-y', dest], input=data, check=True)


if __name__ == '__main__':
    for track in sys.argv[2:] or TRACKS:
        score = Score()
        getattr(importlib.import_module(TRACKS[track]), track)(score)
        encode(track, render(score.write(track), sys.argv[1], track in ONCE))
