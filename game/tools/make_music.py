"""Renders the game's music into game/assets/audio/music/*.ogg.

Our own compositions, played by real recorded instruments (CC0 libraries, see
audio_lib.py for the one-time setup and docs/AUDIO_CREDITS.md for the sources).

    python game/tools/make_music.py            # every track, about a minute
    python game/tools/make_music.py mansion    # just one ("mansion" = base + 8 layers)
    godot --path game --headless --import      # then import; new files need loop=true

Each track is a seamless loop: notes and reverb tails that run past the end wrap
around to the start. The hub music grows with the house: "mansion" is only the
base (a lonely music box over soft strings) and mansion_layer1 ... 8 each add one
freed ghost's instrument, in room order. All nine share one scale, so they add up
to the full mix; core/audio.gd plays them in sync and fades layers in.

Mixing is by measured loudness: every part has a target relative to the lead.
"""
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
import soundfile as sf
from scipy.ndimage import maximum_filter1d, uniform_filter1d

from audio_lib import (ASSETS, PC, RATE, Instrument, db, load, lufs, midi, pan, reverb, tone_shape, true_peak_db)

OUT = os.path.join(ASSETS, "music")
LOUDNESS = -18.0                 # LUFS of a finished track (docs/AUDIO.md section 5)
CEILING = -3.0                   # dBTP

STRUCK = "vcsl/Idiophones/Struck Idiophones/"
INSTRUMENTS = {                  # name: (folder, which files, options)
    "glock": (STRUCK + "Glockenspiel", "soft", dict(release=0.4)),
    "handchime": (STRUCK + "Hand Chimes", "", dict(release=0.9)),
    "vibes": (STRUCK + "Vibraphone/Soft Mallets", "v1", dict(release=0.6)),
    "bowed_vibes": (STRUCK + "Vibraphone/Bowed", "", dict(attack=0.3, release=1.4, sustain=True)),
    "marimba": (STRUCK + "Marimba", "med", dict(release=0.3)),
    "xylophone": (STRUCK + "Xylophone/Medium Mallets", "", dict(release=0.2)),
    "toy": (STRUCK + "Tubular Glockenspiel", "medium", dict(release=0.3)),
    "glasses": ("vcsl/Idiophones/Friction Idiophones/Wine Glasses/Sustains/Slow", "", dict(attack=0.5, release=1.6, sustain=True)),
    "harp": ("vcsl/Chordophones/Composite Chordophones/Concert Harp", "mf|mp|p1", dict(release=0.8)),
    "harpsichord": ("vcsl/Chordophones/Zithers/Harpsichord, French/Sustains", "", dict(release=0.15)),
    "harmonica": ("vcsl/Aerophones/Free Aerophones/Harmonica-Hohner-Super64/Sustains/Normal", "", dict(attack=0.12, release=0.3, sustain=True)),
    "ocarina": ("vcsl/Aerophones/Edge-blown Aerophones/Ocarina, Typical/Sustains/SusVib", "", dict(attack=0.04, release=0.2, sustain=True)),
    "recorder": ("vcsl/Aerophones/Edge-blown Aerophones/Baroque Tenor Recorder/SusVib", "", dict(attack=0.25, release=0.6, sustain=True)),
    "cellos": ("vsco2/Strings/Cello Section/susvib", "v1", dict(attack=0.35, release=0.9, sustain=True)),
    "violas": ("vsco2/Strings/Viola Section/susvib", "v1", dict(attack=0.35, release=0.9, sustain=True)),
    "violins": ("vsco2/Strings/Violin Section/susVib", "v1", dict(attack=0.3, release=0.9, sustain=True)),
    "violin": ("vsco2/Strings/Solo Violin/Arco Vib", "_p", dict(attack=0.1, release=0.35, sustain=True)),
    "violin_pizz": ("vsco2/Strings/Violin Section/Pizz", "v1", dict(release=0.2)),
    "viola_pizz": ("vsco2/Strings/Viola Section/pizz", "v1", dict(release=0.2)),
    "cello_pizz": ("vsco2/Strings/Cello Section/pizzT", "v1", dict(release=0.3)),
    "bass_pizz": ("vsco2/Strings/Solo Contrabass/Pizz", "v1", dict(release=0.3)),
    "bass": ("vsco2/Strings/Solo Contrabass/SusVib", "v1", dict(attack=0.6, release=1.2, sustain=True)),
    "horn": ("vsco2/Brass/F Horn/sus", "v1", dict(attack=0.06, release=0.35, sustain=True)),
    "flute": ("vsco2/Woodwinds/Flute/susvib", "", dict(attack=0.05, release=0.3, sustain=True)),
    "clarinet": ("vsco2/Woodwinds/Clarinet/stac", "v1", dict(release=0.1)),
    "bassoon": ("vsco2/Woodwinds/Bassoon/stac", "v1", dict(release=0.1)),
}
_band = {}


def play(name):
    if name not in _band:
        folder, match, opts = INSTRUMENTS[name]
        _band[name] = Instrument(folder, match, **opts)
    return _band[name]


def chord(text):
    """'Am' 'F#m' 'B7' 'Gm6' 'Dm9' 'Bbmaj7' -> note names, root first."""
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "Bb", "B"]
    root = text[:2] if text[1:2] in ("#", "b") else text[:1]
    kind = text[len(root):]
    steps = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m6": (0, 3, 7, 9),
             "m9": (0, 3, 7, 14), "maj7": (0, 4, 7, 11)}[kind]
    return [names[(PC[root] + s) % 12] for s in steps]


def voice(names, lo):
    """Chord notes inside the octave that starts at MIDI note lo."""
    return sorted(lo + (PC[p] - lo) % 12 for p in names)


def root(names, lo):
    return lo + (PC[names[0]] - lo) % 12


class Part:
    """One instrument's line, on a loop-long stereo buffer."""

    def __init__(self, song, seed):
        self.song = song
        self.buf = np.zeros((song.n, 2))
        self.rng = np.random.default_rng(seed)
        self.count = 0

    def add(self, bar, beat, sound, vol=1.0, where=0.0, loose=0.008):
        """Put a sound on the grid; `loose` is how human the timing is (seconds)."""
        t = (bar * self.song.meter + beat) * self.song.beat + self.rng.uniform(-loose, loose)
        x = pan(sound, where) * vol * self.rng.uniform(0.86, 1.0)
        pos = int(round(t * RATE)) % self.song.n
        while len(x):
            k = min(len(x), self.song.n - pos)
            self.buf[pos:pos + k] += x[:k]
            x, pos = x[k:], 0

    def note(self, inst, bar, beat, m, beats, vol=1.0, where=0.0, loose=0.008):
        self.count += 1
        self.add(bar, beat, play(inst).note(m, beats * self.song.beat, self.count), vol, where, loose)

    def melody(self, inst, bars, where=0.0, shift=0, hold=1.0, first=0, swell=0.25):
        """Bars of 'E5:1 r:.5 C6:1.5'. Phrases breathe: 4 bars rise and fall."""
        for b, text in enumerate(bars, first):
            beat = 0.0
            for tok in text.split():
                name, dur = tok.split(":")
                dur = float(dur)
                if name != "r":
                    where_in_phrase = ((b % 4) + beat / self.song.meter) / 4
                    v = 1 - swell + swell * np.sin(np.pi * where_in_phrase)
                    v *= 1.0 if beat == 0 else 0.88
                    self.note(inst, b, beat, midi(name) + shift, dur * hold, v, where)
                beat += dur
            assert abs(beat - self.song.meter) < 1e-6, "bar %d lasts %s beats: %s" % (b + 1, beat, text)


class Song:
    def __init__(self, bpm, meter, chords):
        self.beat = 60.0 / bpm
        self.meter = meter
        self.chords = [chord(c) for c in chords.split()]
        self.bars = len(self.chords)
        self.n = int(round(self.bars * meter * self.beat * RATE))
        self.parts = []

    def part(self, level, wet=0.3, low=None, high=None):
        """A new part. level: loudness against the lead (LU); wet: room amount."""
        p = Part(self, seed=len(self.parts) + 11)
        p.level, p.wet, p.low, p.high = level, wet, low, high
        self.parts.append(p)
        return p

    def pad(self, inst, lo, level, where=0.0, wet=0.45, high=None, notes=None):
        p = self.part(level, wet, high=high)
        for b, ch in enumerate(self.chords):
            for k, m in enumerate(voice(ch, lo)[:notes]):
                p.note(inst, b, 0, m, self.meter * 1.02, 1.0, where + 0.15 * (k - 1), loose=0.02)
        return p

    def mix(self):
        out = np.zeros((self.n, 2))
        for p in self.parts:
            x = tone_shape(p.buf, p.low, p.high, loop=True)
            x *= db(p.level - loudness(x))
            out += reverb(x, p.wet, loop=True)
        return tone_shape(out, low=35, loop=True)


def loudness(x):
    """LUFS of a loop (measured over the seam too)."""
    return lufs(np.concatenate([x, x[: RATE * 3]]))


def shaker(kind, take):
    return load("vcsl/Idiophones/Struck Idiophones/Shaker, Small/Mid_ShakerHighFaster_%s_rr%d.wav" % (kind, 1 + take % 2))


# ---------------------------------------------------------------- the mansion waltz

WALTZ = ("Am Am Dm E Am F Dm E  C G Am F C G F E "
         "F C Dm Am F C Dm E  Am Am Dm E F Dm E Am")
WALTZ_TUNE = [
    "E5:1 A5:1 C6:1", "B5:2 A5:1", "F5:1 A5:1 D6:1", "C6:1 B5:1 G#5:1",
    "A5:2 E5:1", "F5:1 A5:1 C6:1", "D6:1.5 C6:.5 A5:1", "B5:2 G#5:1",
    "E6:1 D6:1 C6:1", "D6:2 B5:1", "C6:1 A5:1 E5:1", "A5:1 C6:1 F6:1",
    "G5:1 C6:1 E6:1", "D6:1.5 B5:.5 G5:1", "A5:1 C6:1 A5:1", "G#5:2 B5:1",
    "A5:1.5 C6:.5 F6:1", "E6:2 G5:1", "F5:1.5 A5:.5 D6:1", "C6:2 E5:1",
    "A5:1 G5:1 F5:1", "G5:1 E5:1 G5:1", "F5:1 E5:1 D5:1", "E5:2 G#5:1",
    "E5:1 A5:1 C6:1", "E6:2 C6:1", "D6:1 F6:1 D6:1", "C6:1 B5:1 G#5:1",
    "A5:1 C6:1 F5:1", "A5:1.5 G5:.5 F5:1", "E5:1 G#5:1 B5:1", "A5:3",
]


def waltz():
    return Song(72, 3, WALTZ)


def mansion_base():
    """The lonely house: a music box over soft strings."""
    s = waltz()
    s.part(0, 0.4).melody("harp", WALTZ_TUNE, hold=1.6)      # the pluck of the comb ...
    s.part(-4, 0.4).melody("glock", WALTZ_TUNE, hold=1.6)    # ... and its steel ring
    low = s.part(-7, 0.4)        # the music box's own slow left hand
    for b, ch in enumerate(s.chords):
        low.note("harp", b, 0, root(ch, 50), 3, 1.0, -0.2)
        if b % 2:
            low.note("harp", b, 2, voice(ch, 57)[1], 1.5, 0.7, -0.1)
    s.pad("violas", 55, -9, 0.25, high=3500)
    s.pad("cellos", 43, -10, -0.25, high=2500, notes=1)
    return s


def layer_doorkeeper():
    """Foyer: a warm, dignified horn."""
    s = waltz()
    s.part(-4, 0.45, high=3500).melody("horn", [
        "A3:3", "E3:2 A3:1", "D4:2 A3:1", "B3:3", "C4:2 A3:1", "A3:2 C4:1", "D4:2 A3:1", "G#3:3",
        "E3:2 G3:1", "D4:2 B3:1", "C4:2 A3:1", "A3:2 F3:1", "G3:3", "B3:2 G3:1", "A3:2 F3:1", "E3:3",
        "F3:2 A3:1", "G3:2 E3:1", "A3:2 F3:1", "E3:2 A3:1", "C4:2 A3:1", "G3:2 E3:1", "F3:2 D3:1", "E3:3",
        "A3:3", "C4:2 A3:1", "A3:2 D4:1", "B3:2 E3:1", "C4:2 A3:1", "A3:2 F3:1", "G#3:2 B3:1", "A3:3"], -0.3)
    return s


def layer_cook():
    """Kitchen: plucked strings, a bustling oom-pah-pah."""
    s = waltz()
    oom, pah = s.part(-3, 0.25), s.part(-4, 0.3)
    for b, ch in enumerate(s.chords):
        oom.note("cello_pizz", b, 0, root(ch, 41) if b % 2 == 0 else root(ch, 41) + 7, 1.4, 1.0, -0.35)
        for beat in (1, 2):
            for m in voice(ch, 58):
                pah.note("viola_pizz", b, beat, m, 0.8, 0.9 if beat == 1 else 0.7, 0.35)
        if b % 4 == 3:           # a little flourish at the end of each phrase
            for k, m in enumerate(voice(ch, 67)):
                pah.note("violin_pizz", b, 1.5 + 0.5 * k, m, 0.5, 0.8, 0.4)
    return s


def layer_scholar():
    """Library: a fussy harpsichord, broken chords with a turn at each phrase end."""
    s = waltz()
    p = s.part(-5, 0.25, high=7000)
    for b, ch in enumerate(s.chords):
        up = voice(ch, 57) + voice(ch, 69)
        order = (0, 1, 2, 3, 2, 1) if b % 2 == 0 else (3, 2, 1, 2, 3, 4)
        for k, i in enumerate(order):
            p.note("harpsichord", b, k * 0.5, up[i], 0.55, 1.0 if k == 0 else 0.75, 0.3, loose=0.004)
        if b % 4 == 3:
            for k, i in enumerate((4, 3, 4)):
                p.note("harpsichord", b, 2.5 + k / 6, up[i], 0.3, 0.6, 0.3, loose=0.0)
    return s


def layer_musician():
    """Music Room: the violin's own song, under the tune."""
    s = waltz()
    s.part(-3, 0.5, high=7000).melody("violin", [
        "C5:3", "E5:2 C5:1", "D5:2 F5:1", "E5:1 D5:1 B4:1", "C5:3", "A4:2 C5:1", "F5:2 D5:1", "D5:1 C5:1 B4:1",
        "G4:2 C5:1", "B4:3", "C5:2 E5:1", "F5:2 C5:1", "E5:3", "D5:2 B4:1", "C5:2 A4:1", "B4:3",
        "C5:3", "C5:2 E5:1", "D5:3", "E5:2 C5:1", "C5:1 D5:1 F5:1", "E5:3", "D5:2 A4:1", "B4:3",
        "A4:1 C5:1 E5:1", "C5:3", "F5:2 A4:1", "G#4:2 B4:1", "C5:2 A4:1", "D5:2 F5:1", "E5:1 D5:1 B4:1", "C5:2 A4:1"],
        -0.35, hold=1.03)
    return s


def layer_pip():
    """Nursery: a toy piano answering the tune, high and giggly."""
    s = waltz()
    p = s.part(-6, 0.35, low=500)
    for b, ch in enumerate(s.chords):
        n = voice(ch, 81)
        if b % 2 == 1:
            for beat, i, v in ((0.5, 0, 0.7), (1, 1, 0.8), (1.5, 2, 1.0), (2, 1, 0.8)):
                p.note("toy", b, beat, n[i], 0.8, v, 0.5)
        elif b % 4 == 2:
            p.note("toy", b, 2, n[2], 1.0, 0.8, 0.5)
            p.note("toy", b, 2.5, n[1], 1.0, 0.7, 0.5)
    return s


def layer_gardener():
    """Garden: a reedy squeezebox breathing the chords, with a small tune on top."""
    s = waltz()
    p = s.part(-5, 0.35, high=4500)
    for b, ch in enumerate(s.chords):
        for m in voice(ch, 55)[:2]:
            p.note("harmonica", b, 0, m, 1.7, 0.7, -0.45)
            p.note("harmonica", b, 2, m, 0.8, 0.5, -0.45)
        top = voice(ch, 64)
        p.note("harmonica", b, 0, top[b % len(top)], 1.8, 0.8, -0.45)
        p.note("harmonica", b, 2, top[(b + 1) % len(top)], 0.9, 0.7, -0.45)
    return s


def layer_lady_attic():
    """Attic: singing wine glasses, one long note after another."""
    s = waltz()
    p = s.part(-7, 0.7)
    for b, name in enumerate(["E5", "C5", "D5", "B4", "C5", "C5", "D5", "E5", "G5", "G5", "E5", "F5", "E5", "D5", "C5", "B4",
                              "C5", "E5", "F5", "E5", "F5", "G5", "F5", "E5", "E5", "C5", "D5", "E5", "F5", "F5", "E5", "C5"]):
        p.note("glasses", b, 0, midi(name) + 12, 2.9, 1.0, 0.2, loose=0.03)
    return s


def layer_ball():
    """Ballroom: a harp sweeping up and over each bar, so the house can dance."""
    s = waltz()
    p = s.part(-5, 0.45)
    for b, ch in enumerate(s.chords):
        run = voice(ch, 45) + voice(ch, 57) + voice(ch, 69)
        for k, i in enumerate((0, 2, 3, 5, 4, 3) if b % 4 != 3 else (0, 2, 4, 5, 6, 7)):
            p.note("harp", b, k * 0.5, run[i], 2.0, 0.75 + 0.05 * k, 0.45)
    return s


LAYERS = [mansion_base, layer_doorkeeper, layer_cook, layer_scholar, layer_musician,
          layer_pip, layer_gardener, layer_lady_attic, layer_ball]


# ---------------------------------------------------------------- mini-games and finale

def potion_sort():
    """A cheerful witch's kitchen: marimba and clarinet over plucked strings, with bubbles."""
    s = Song(120, 4, "C Am F G C Am Dm G F G Em Am F G C G "
                     "F C Dm G F C Dm G Am Em F C Dm G C G")
    a = ["E5:.5 G5:.5 C6:.5 G5:.5 E5:1 r:1", "A5:.5 C6:.5 E6:.5 C6:.5 A5:1 r:1",
         "F5:.5 A5:.5 C6:.5 A5:.5 G5:.5 F5:.5 E5:1", "D5:.5 G5:.5 B5:.5 D6:.5 B5:1 r:1",
         "E6:.5 D6:.5 C6:.5 G5:.5 E5:.5 G5:.5 C6:1", "C6:.5 B5:.5 A5:.5 E5:.5 C5:.5 E5:.5 A5:1",
         "D5:.5 F5:.5 A5:.5 D6:.5 C6:.5 A5:.5 F5:1", "G5:1.5 A5:.5 B5:1 r:1",
         "A5:1 C6:.5 A5:.5 F5:1 r:1", "B5:1 D6:.5 B5:.5 G5:1 r:1",
         "E5:.5 G5:.5 B5:.5 E6:.5 D6:.5 B5:.5 G5:1", "A5:.5 C6:.5 E6:.5 C6:.5 A5:1 r:1",
         "F5:.5 A5:.5 C6:.5 F6:.5 E6:.5 C6:.5 A5:1", "G5:.5 B5:.5 D6:.5 G6:.5 F6:.5 D6:.5 B5:1",
         "C6:1 G5:.5 E5:.5 C5:1 r:1", "D5:.5 E5:.5 F5:.5 G5:.5 B5:.5 D6:.5 r:1"]
    b_part = ["A5:1 C6:.5 A5:.5 F5:.5 G5:.5 A5:1", "G5:1 E5:.5 G5:.5 C6:1 r:1",
              "F5:.5 E5:.5 D5:.5 F5:.5 A5:1 D6:1", "B5:1.5 A5:.5 G5:1 r:1",
              "A5:.5 A5:.5 C6:.5 A5:.5 F6:1 C6:1", "E6:.5 D6:.5 C6:.5 G5:.5 E5:1 r:1",
              "D5:.5 F5:.5 A5:.5 D6:.5 C6:1 A5:1", "B5:.5 D6:.5 B5:.5 G5:.5 D5:1 r:1",
              "C6:1 B5:.5 A5:.5 E5:1 A5:1", "B5:1 A5:.5 G5:.5 E5:1 r:1",
              "A5:1 G5:.5 F5:.5 C5:1 F5:1", "G5:.5 E5:.5 G5:.5 C6:.5 E6:1 r:1",
              "D6:.5 C6:.5 A5:.5 F5:.5 D5:1 F5:1", "G5:.5 A5:.5 B5:.5 D6:.5 F6:1 D6:1",
              "E6:.5 C6:.5 G5:.5 E5:.5 C6:1 r:1", "B5:.5 A5:.5 G5:.5 F5:.5 D5:.5 G5:.5 r:1"]
    lead = s.part(0, 0.22)
    lead.melody("marimba", a, 0.1, hold=1.2)
    lead.melody("marimba", b_part[8:], 0.1, hold=1.2, first=24)
    s.part(-1, 0.3).melody("ocarina", b_part[:8], -0.15, hold=0.85, first=16)
    s.part(-7, 0.3).melody("glock", a[8:], 0.3, hold=1.2, first=8)
    low, off, bub, tick = s.part(-4, 0.15), s.part(-8, 0.25), s.part(-13, 0.3, low=200), s.part(-17, 0.2)
    for b, ch in enumerate(s.chords):
        low.note("bass_pizz", b, 0, root(ch, 33), 1.5)
        low.note("bass_pizz", b, 2, root(ch, 33) + 7 if root(ch, 33) < 40 else root(ch, 33) - 5, 1.5, 0.85)
        for beat in (1, 3):
            for m in voice(ch, 59):
                off.note("viola_pizz" if b % 16 < 8 else "clarinet", b, beat, m, 0.45, 0.8, -0.35)
        for beat in range(4):
            tick.add(b, beat + 0.5, load(STRUCK + "Woodblock/wood_click_pp_rr%d.wav" % (1 + (b + beat) % 3)), 0.7, 0.4)
    water = load("vsco2/Miscellania Raw/Misc 1/bubbles.wav")
    for b in range(1, s.bars, 2):
        at = int(bub.rng.integers(0, max(1, len(water) - RATE)))
        clip = water[at:at + RATE].copy()
        clip *= np.hanning(len(clip))[:, None]
        bub.add(b, float(bub.rng.choice([1.5, 2.5, 3])), clip, 1.0, float(bub.rng.uniform(-0.6, 0.6)))
    return s


def seance():
    """Candles and a crystal ball: hand chimes over singing glasses and low strings."""
    s = Song(54, 4, "Dm9 Bbmaj7 Gm6 A Dm9 Bbmaj7 Gm6 A Dm9 G Bbmaj7 F Gm6 Dm A A")
    tune = ["r:1 A5:1 D6:2", "r:1 F5:1 D6:1 C6:1", "Bb5:3 A5:1", "E5:2 C#6:2",
            "r:1 F6:1 E6:1 D6:1", "D6:2 F5:2", "G5:1 Bb5:1 D6:1 E6:1", "C#6:3 r:1",
            "A5:2 F5:1 E5:1", "D5:1 G5:1 B5:2", "A5:1 F5:1 D5:2", "C6:2 A5:1 F5:1",
            "Bb5:2 G5:1 D5:1", "F5:1 E5:1 D5:1 A5:1", "C#6:2 E5:2", "E5:1 C#5:1 r:2"]
    s.part(0, 0.75).melody("handchime", tune, 0.1, hold=2.0)
    s.part(-7, 0.8).melody("glock", tune, 0.35, hold=2.0)
    s.pad("violas", 53, -8, 0.3, wet=0.7, high=2500)
    s.pad("cellos", 43, -8, -0.3, wet=0.6, high=1800, notes=2)
    drone = s.part(-9, 0.4, high=900)
    air = s.part(-10, 0.9)
    ooh = s.part(-6, 0.85, high=2500)
    for b, name in enumerate(["F4", "F4", "G4", "E4", "F4", "D4", "D4", "C#4", "F4", "G4", "F4", "F4", "G4", "F4", "E4", "C#4"]):
        drone.note("bass", b, 0, root(s.chords[b], 33), 3.9, loose=0.02)
        air.note("glasses", b, 0, voice(s.chords[b], 76)[0], 3.6, 1.0, 0.4 if b % 2 else -0.4, loose=0.05)
        if b % 8 >= 2:
            ooh.note("recorder", b, 0.5, midi(name), 3.2, 1.0, -0.2, loose=0.03)
    shimmer = s.part(-16, 0.9)
    for b in (7, 15):
        shimmer.add(b, 2, load(STRUCK + "Mark Trees/Legacy/windchimes_slowDesc1.wav")[: RATE * 5], 1.0, 0.3)
    return s


def cursed_vines():
    """Something rustles in the garden: sneaky bassoon, plucks and a tiptoe xylophone."""
    s = Song(104, 4, "Em C Am B7 Em C Am B7 C D Bm Em C D Am B7 "
                     "Am Em B7 Em Am Em B7 B7 G D C G Am C B7 B7")
    a = ["E5:.5 r:.5 G5:.5 r:.5 B5:.5 A5:.5 G5:1", "E5:.5 r:.5 G5:.5 r:.5 C6:.5 B5:.5 G5:1",
         "A5:.5 r:.5 C6:.5 r:.5 E6:.5 D6:.5 C6:1", "B5:.5 A5:.5 G5:.5 F#5:.5 D#5:1 r:1",
         "E5:.5 r:.5 G5:.5 r:.5 B5:.5 A5:.5 G5:1", "E5:.5 r:.5 G5:.5 r:.5 C6:.5 B5:.5 G5:1",
         "A5:.5 B5:.5 C6:.5 D6:.5 E6:1 C6:1", "B5:1.5 A5:.5 F#5:1 D#5:1",
         "G5:.5 G5:.5 E5:.5 G5:.5 C6:1 r:1", "F#5:.5 F#5:.5 D5:.5 F#5:.5 A5:1 r:1",
         "B5:.5 A5:.5 F#5:.5 D5:.5 B4:1 r:1", "E5:.5 F#5:.5 G5:.5 A5:.5 B5:1 r:1",
         "C6:.5 B5:.5 G5:.5 E5:.5 G5:1 C6:1", "D6:.5 C6:.5 A5:.5 F#5:.5 A5:1 D6:1",
         "C6:.5 B5:.5 A5:.5 E5:.5 C5:.5 E5:.5 A5:1", "B5:.5 r:.5 A5:.5 r:.5 F#5:.5 r:.5 D#5:1"]
    b_part = ["C6:1 A5:.5 C6:.5 E6:1 r:1", "B5:1 G5:.5 B5:.5 E5:1 r:1",
              "A5:.5 r:.5 F#5:.5 r:.5 D#5:.5 F#5:.5 A5:1", "G5:.5 F#5:.5 E5:.5 G5:.5 B5:1 r:1",
              "E6:.5 D6:.5 C6:.5 A5:.5 C6:1 E5:1", "G5:.5 A5:.5 B5:.5 G5:.5 E5:1 r:1",
              "F#5:.5 r:.5 A5:.5 r:.5 B5:.5 A5:.5 F#5:1", "D#5:.5 F#5:.5 B5:.5 D#6:.5 B5:1 r:1",
              "D6:.5 B5:.5 G5:.5 B5:.5 D6:1 r:1", "A5:.5 F#5:.5 D5:.5 F#5:.5 A5:1 r:1",
              "E5:.5 G5:.5 C6:.5 G5:.5 E6:1 C6:1", "B5:.5 r:.5 D6:.5 r:.5 B5:.5 A5:.5 G5:1",
              "A5:.5 C6:.5 E6:.5 C6:.5 A5:1 r:1", "G5:.5 E5:.5 G5:.5 C6:.5 B5:.5 A5:.5 G5:1",
              "F#5:.5 A5:.5 D#6:.5 A5:.5 F#5:1 B5:1", "B5:.5 r:.5 A5:.5 r:.5 F#5:.5 r:.5 D#5:1"]
    s.part(0, 0.25).melody("violin_pizz", a + b_part, 0.1)
    s.part(-4, 0.28).melody("xylophone", a[:8] + ["r:4"] * 8 + b_part, 0.3, hold=0.9)
    s.part(-3, 0.25).melody("clarinet", a[8:], -0.25, shift=-12, first=8, hold=0.8)
    low, off, shake, wood = s.part(-4, 0.18), s.part(-9, 0.25), s.part(-16, 0.2), s.part(-17, 0.25)
    for b, ch in enumerate(s.chords):
        r = root(ch, 40)
        for beat in range(4):
            m = r if beat % 2 == 0 else (r + 7 if r < 46 else r - 5)
            low.note("bassoon", b, beat, m, 0.5, 1.0 if beat == 0 else 0.8, -0.2)
            shake.add(b, beat + 0.5, shaker("Down" if beat % 2 else "Up", b + beat), 0.8, 0.45)
        for m in voice(ch, 57)[:3]:
            off.note("viola_pizz", b, 1.5, m, 0.4, 0.8, -0.4)
            off.note("viola_pizz", b, 3.5, m, 0.4, 0.6, -0.4)
        if b % 4 == 3:
            for beat in (3, 3.5):
                wood.add(b, beat, load(STRUCK + "Woodblock/wood_click_mp.wav"), 1.0, 0.5)
    return s


def finale():
    """Home again: flute, then violin, over strings, horn and harp."""
    s = Song(76, 4, "D A Bm G D A G A Bm G Em A G D Em Bm G A D Bm Em G A D")
    first = ["F#5:2 A5:1 D6:1", "C#6:3 A5:1", "B5:2 D6:1 F#6:1", "E6:2 D6:1 B5:1",
             "A5:2 F#5:1 A5:1", "E6:2 C#6:1 A5:1", "B5:1 D6:1 G6:1 F#6:1", "E6:3 r:1",
             "D6:1 C#6:1 B5:1 F#5:1", "G5:1 B5:1 D6:1 E6:1", "G6:2 F#6:1 E6:1", "E6:2 C#6:1 A5:1"]
    second = ["B5:1.5 A5:.5 G5:1 D6:1", "A5:3 F#5:1", "G5:1.5 F#5:.5 E5:1 B5:1", "F#5:3 r:1",
              "G5:1 A5:1 B5:1 D6:1", "C#6:2 E6:1 C#6:1", "D6:1 A5:1 F#6:2", "F#6:1 E6:1 D6:1 B5:1",
              "E6:2 D6:1 B5:1", "D6:1.5 B5:.5 G5:1 B5:1", "A5:1 B5:1 C#6:1 E6:1", "D6:3 r:1"]
    s.part(0, 0.45).melody("flute", first + ["r:4"] * 4 + second[4:], 0.1, hold=1.02)
    s.part(0, 0.45, high=7500).melody("violin", second, -0.2, hold=1.03, first=12)
    s.pad("violins", 62, -8, -0.35, wet=0.5, high=5000)
    s.pad("violas", 53, -8, 0.3, wet=0.45)
    low, arp, bells, horn = s.part(-6, 0.35), s.part(-7, 0.4), s.part(-14, 0.6), s.part(-8, 0.5, high=3500)
    for b, ch in enumerate(s.chords):
        low.note("cellos", b, 0, root(ch, 38), 4.05, 1.0, -0.1, loose=0.02)
        run = voice(ch, 50) + voice(ch, 62) + voice(ch, 74)
        for k, i in enumerate((0, 2, 3, 4, 5, 4, 3, 2)):
            arp.note("harp", b, k * 0.5, run[i], 2.0, 0.85, 0.4)
        bells.note("glock", b, 0, root(ch, 86), 3, 1.0, 0.5)
        if b >= 8:
            horn.note("horn", b, 0, voice(ch, 52)[b % 2], 3.6, 1.0, -0.4, loose=0.02)
    return s


TRACKS = {"potion_sort": potion_sort, "seance": seance, "cursed_vines": cursed_vines, "finale": finale}


# ---------------------------------------------------------------- export

def save(name, x, quality):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags", "+bitexact",
                    "-c:a", "libvorbis", "-q:a", str(quality), path], input=x.astype("<f4").tobytes(), check=True)
    back, _ = sf.read(path)
    assert len(back) == len(x), "%s changed length in the encoder" % name
    print("%-15s %5.1f s  %6.1f LUFS  %5.1f dBTP  %4d KB" % (
        name, len(x) / RATE, loudness(x), true_peak_db(x), os.path.getsize(path) // 1024), flush=True)


def master(x):
    """Bring a mix to LOUDNESS, rounding off the few peaks above CEILING."""
    x = x * db(LOUDNESS - loudness(x))
    room = db(CEILING - 0.5)
    hold = int(0.012 * RATE)
    need = np.minimum(1, room / np.maximum(maximum_filter1d(np.abs(x).max(axis=1), 2 * hold + 1, mode="wrap"), 1e-9))
    return x * uniform_filter1d(need, hold, mode="wrap")[:, None]


def _render(fn):
    return fn().mix()


def make(name):
    if name != "mansion":
        x = _render(TRACKS[name])
        return save(name, master(x), 4)
    with ProcessPoolExecutor(3) as pool:
        stems = list(pool.map(_render, LAYERS))
    # One scale for all nine: the full house lands a little above a normal track.
    gain = db(min(LOUDNESS + 2 - loudness(sum(stems)), CEILING - true_peak_db(sum(stems))))
    for k, x in enumerate(stems):
        save("mansion" if k == 0 else "mansion_layer%d" % k, x * gain, 3)


if __name__ == "__main__":
    for track in sys.argv[1:] or ["mansion"] + list(TRACKS):
        make(track)
