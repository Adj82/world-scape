"""Generates the placeholder music loops in game/assets/audio/music/.

Run from the repo root:  python game/tools/make_music.py   (about a minute)
Then run  godot --path game --headless --import  so Godot picks them up.

Pure synthesis (no samples), so there are no licensing questions. Each track is
a seamless loop: notes, echoes and reverb tails that run past the end wrap
around to the start, so the last sample flows straight into the first. The
loop flag itself lives in each file's .import (edit/loop_mode=2, Forward) and
core/audio.gd also forces looping at runtime. Replace these with real music
later by keeping the same names (see docs/AUDIO.md).

Format: mono, 22050 Hz, 16-bit WAV, peak about -6 dBFS (sits under the SFX).

The hub music grows with the house: "mansion" is only the base (a lonely
music box over a soft pad), and mansion_layer1 ... mansion_layer8 each add
one freed ghost's instrument, in room order (LAYERS below). The stems share
one scale, so all nine together peak at -6 dBFS; core/audio.gd plays them in
sync and fades layers in. Run  python game/tools/make_music.py mansion  to
rebuild just the stems (a few minutes).
"""
import math
import os
import random
import struct
import wave
from functools import lru_cache

RATE = 22050
PEAK = 0.5                      # -6 dBFS
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "music")

# ---------------------------------------------------------------- notes

PC = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
      "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def midi(name):
    """'C#5' -> 73."""
    return 12 * (int(name[-1]) + 1) + PC[name[:-1]]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def voice(pcs, lo):
    """Pitch classes (note names without octave) -> MIDI notes in [lo, lo+12)."""
    out = []
    for p in pcs:
        m = lo + (PC[p] - lo) % 12
        out.append(m)
    return sorted(out)


def parse_bar(text):
    """'E5:1 r:.5 C6:1.5' -> ([(beat, beats, midi)], total_beats)."""
    notes, t = [], 0.0
    for tok in text.split():
        name, dur = tok.split(":")
        dur = float(dur)
        if name != "r":
            notes.append((t, dur, midi(name)))
        t += dur
    return notes, t


# ---------------------------------------------------------------- instruments
# Every instrument returns a tuple of samples (cached: the same note at the
# same length is rendered once).

def _edges(out, attack, release=0.03):
    n = len(out)
    a = max(1, int(attack * RATE))
    for i in range(min(a, n)):
        out[i] *= i / a
    r = min(n, int(release * RATE))
    for i in range(r):
        out[n - 1 - i] *= i / r
    return out


@lru_cache(maxsize=None)
def decaying(freq, length, parts, attack=0.003):
    """Struck/plucked tone: partials (ratio, amp, decay seconds) fading out."""
    n = int(length * RATE)
    out = [0.0] * n
    for ratio, amp, tau in parts:
        f = freq * ratio
        if f >= RATE * 0.45:
            continue
        w = 2 * math.pi * f / RATE
        k = math.exp(-1.0 / (tau * RATE))
        e = amp
        for i in range(n):
            out[i] += math.sin(w * i) * e
            e *= k
    return tuple(_edges(out, attack))


@lru_cache(maxsize=None)
def sustained(freq, length, parts, attack, release, vib=0.0, vib_rate=5.0, detune=0.0):
    """Held tone (pad, flute, voice): partials (ratio, amp), smooth attack and
    release, optional delayed vibrato and a detuned chorus pair."""
    n = int((length + release) * RATE)
    out = [0.0] * n
    pairs = (-detune, detune) if detune else (0.0,)
    for ratio, amp in parts:
        for dt in pairs:
            f = freq * ratio * (1 + dt)
            if f >= RATE * 0.45:
                continue
            w = 2 * math.pi * f / RATE
            a = amp / len(pairs)
            if vib:
                ph, vw, ramp = ratio * 1.3, 2 * math.pi * vib_rate / RATE, 0.35 * RATE
                for i in range(n):
                    ph += w * (1 + vib * min(1.0, i / ramp) * math.sin(vw * i))
                    out[i] += math.sin(ph) * a
            else:
                p0 = ratio * 1.3 + dt * 500
                for i in range(n):
                    out[i] += math.sin(w * i + p0) * a
    A, S, R = max(1, int(attack * RATE)), int(length * RATE), max(1, int(release * RATE))
    for i in range(n):
        if i < A:
            out[i] *= 0.5 - 0.5 * math.cos(math.pi * i / A)
        if i >= S:
            out[i] *= 0.5 + 0.5 * math.cos(math.pi * min(1.0, (i - S) / R))
    return tuple(out)


@lru_cache(maxsize=None)
def bubble(f0, f1, length):
    """Little rising 'bloop'."""
    n = int(length * RATE)
    out, ph = [], 0.0
    for i in range(n):
        x = i / n
        ph += 2 * math.pi * f0 * (f1 / f0) ** x / RATE
        out.append(math.sin(ph) * math.sin(math.pi * x))
    return tuple(out)


@lru_cache(maxsize=None)
def tick(seed, length=0.025):
    """Soft high-passed noise tick (a gentle shaker)."""
    rng = random.Random(seed)
    n = int(length * RATE)
    out, prev = [], 0.0
    for i in range(n):
        w = rng.uniform(-1, 1)
        out.append((w - prev) * 0.5 * (1 - i / n) ** 3)
        prev = w
    return tuple(out)


HARPSICHORD = ((1, 1.0, 0.5), (2, 0.7, 0.35), (3, 0.5, 0.25), (4, 0.35, 0.18), (5, 0.25, 0.12), (6, 0.15, 0.08))
TOY_PIANO = ((1, 1.0, 0.45), (3.9, 0.3, 0.15), (6.1, 0.1, 0.08))
HARP = ((1, 1.0, 0.9), (2, 0.4, 0.45), (3, 0.12, 0.25))
HORN = ((1, 1.0), (2, 0.5), (3, 0.25), (4, 0.1))
STRING = ((1, 1.0), (2, 0.5), (3, 0.33), (4, 0.2), (5, 0.12))
REED = ((1, 1.0), (2, 0.6), (3, 0.45), (4, 0.3), (5, 0.2), (6, 0.12))
GLASS_HARMONICA = ((1, 1.0), (2, 0.08))
MUSICBOX = ((1, 1.0, 1.1), (2, 0.35, 0.5), (3, 0.12, 0.25), (4.2, 0.06, 0.12))
CELESTA = ((1, 1.0, 0.7), (2, 0.25, 0.35), (3, 0.07, 0.18))
GLASS = ((1, 1.0, 2.2), (2.76, 0.22, 0.9), (5.4, 0.07, 0.4))
PLUCK = ((1, 1.0, 0.32), (2, 0.5, 0.16), (3, 0.22, 0.09), (4, 0.1, 0.06), (5, 0.05, 0.04))
STACCATO = ((1, 1.0, 0.16), (2, 0.45, 0.08), (3, 0.2, 0.05), (4, 0.08, 0.03))
BASS = ((1, 1.0, 0.7), (2, 0.28, 0.3), (3, 0.07, 0.15))
PLUCK_BASS = ((1, 1.0, 0.28), (2, 0.4, 0.12), (3, 0.12, 0.07))
PAD = ((1, 1.0), (2, 0.28), (3, 0.08))
FLUTE = ((1, 1.0), (2, 0.22), (3, 0.07))
OOH = ((1, 1.0), (2, 0.12), (3, 0.03))


def musicbox(f, _dur):
    return decaying(f, 2.0, MUSICBOX)


def celesta(f, _dur):
    return decaying(f, 1.3, CELESTA)


def glass(f, _dur):
    return decaying(f, 3.5, GLASS, 0.004)


def pluck(f, _dur):
    return decaying(f, 0.7, PLUCK)


def staccato(f, _dur):
    return decaying(f, 0.35, STACCATO)


def flute(f, dur):
    return sustained(f, round(dur, 3), FLUTE, 0.07, 0.3, vib=0.004)


# ---------------------------------------------------------------- effects
# Filters with memory run over the last few seconds first (warm-up), so their
# state at the loop start is the same as at the loop end: no seam.

def circular(fn, x, warm):
    k = min(len(x), int(warm * RATE))
    return fn(x[-k:] + x)[k:]


def _echo(x, delay, fb):
    d = int(delay * RATE)
    y = list(x)
    for i in range(d, len(y)):
        y[i] += y[i - d] * fb
    return y


COMBS = ((0.0297, 0.84), (0.0371, 0.83), (0.0411, 0.82), (0.0437, 0.81))
ALLPASS = ((0.0050, 0.6), (0.0017, 0.6))
DAMP = 0.4


def _reverb(x):
    out = [0.0] * len(x)
    for d, fb in COMBS:
        L = int(d * RATE)
        buf, idx, lp = [0.0] * L, 0, 0.0
        for i, v in enumerate(x):
            y = buf[idx]
            lp = y * (1 - DAMP) + lp * DAMP
            buf[idx] = v + lp * fb
            idx = idx + 1 if idx + 1 < L else 0
            out[i] += y
    for d, g in ALLPASS:
        L = int(d * RATE)
        buf, idx = [0.0] * L, 0
        for i, v in enumerate(out):
            b = buf[idx]
            y = -g * v + b
            buf[idx] = v + g * y
            idx = idx + 1 if idx + 1 < L else 0
            out[i] = y
    return [v * 0.25 for v in out]


def _lowpass(x, cutoff):
    a = 1 - math.exp(-2 * math.pi * cutoff / RATE)
    y, s = [], 0.0
    for v in x:
        s += a * (v - s)
        y.append(s)
    return y


# ---------------------------------------------------------------- song

class Song:
    def __init__(self, bpm, meter, chords, seed):
        self.beat = 60.0 / bpm
        self.meter = meter
        self.chords = chords                       # one chord (list of note names) per bar
        self.bars = len(chords)
        self.n = int(round(self.bars * meter * self.beat * RATE))
        self.dry = [0.0] * self.n
        self.send = [0.0] * self.n                 # goes to echo + reverb
        self.rng = random.Random(seed)

    @property
    def bar_len(self):
        return self.meter * self.beat

    def t(self, bar, beat=0.0):
        return (bar * self.meter + beat) * self.beat

    def add(self, sec, samples, vol, send=0.25, jitter=0.004):
        if jitter:
            sec += self.rng.uniform(-jitter, jitter)
        n, dry, snd = self.n, self.dry, self.send
        j = int(round(sec * RATE)) % n
        for v in samples:
            v *= vol
            dry[j] += v
            snd[j] += v * send
            j += 1
            if j == n:
                j = 0

    def melody(self, bars, inst, vol, send, vel=0.15):
        assert len(bars) == self.bars, "one melody bar per chord"
        for b, text in enumerate(bars):
            notes, total = parse_bar(text)
            assert abs(total - self.meter) < 1e-6, "bar %d has %s beats: %s" % (b + 1, total, text)
            for beat, dur, m in notes:
                v = vol * (1 - self.rng.uniform(0, vel))
                self.add(self.t(b, beat), inst(hz(m), dur * self.beat), v, send)

    def pad(self, lo, vol, send, attack=0.8, release=1.2, detune=0.003):
        for b, chord in enumerate(self.chords):
            for m in voice(chord, lo):
                s = sustained(hz(m), round(self.bar_len, 3), PAD, attack, release, detune=detune)
                self.add(self.t(b), s, vol, send, jitter=0)

    def render(self, wet=0.6, echo=None, cutoff=6500, normalize=True):
        send = self.send
        if echo:
            send = circular(lambda x: _echo(x, *echo), send, 6.0)
        verb = circular(_reverb, send, 4.0)
        mixed = [d + w * wet for d, w in zip(self.dry, verb)]
        mixed = circular(lambda x: _lowpass(x, cutoff), mixed, 0.05)
        mean = sum(mixed) / len(mixed)             # remove any DC
        mixed = [v - mean for v in mixed]
        if not normalize:
            return mixed
        peak = max(1e-9, max(abs(v) for v in mixed))
        return [v * PEAK / peak for v in mixed]


def root(chord, lo):
    return lo + (PC[chord[0]] - lo) % 12


def fifth(chord, lo):
    return root(chord, lo) + 7


# ---------------------------------------------------------------- tracks

def _mansion_song(seed):
    Am, Dm, E, F, C, G = ["A", "C", "E"], ["D", "F", "A"], ["E", "G#", "B"], \
        ["F", "A", "C"], ["C", "E", "G"], ["G", "B", "D"]
    return Song(72, 3, [Am, Am, Dm, E, Am, F, Dm, E, C, G, Am, F, C, G, F, E], seed=seed)


MANSION_MELODY = [
    "E5:1 A5:1 C6:1", "B5:2 A5:1", "F5:1 A5:1 D6:1", "C6:1 B5:1 G#5:1",
    "A5:2 E5:1", "F5:1 A5:1 C6:1", "D6:1.5 C6:.5 A5:1", "B5:2 G#5:1",
    "E6:1 D6:1 C6:1", "D6:2 B5:1", "C6:1 A5:1 E5:1", "A5:1 C6:1 F6:1",
    "G5:1 C6:1 E6:1", "D6:1.5 B5:.5 G5:1", "A5:1 C6:1 A5:1", "G#5:2 B5:1",
]
# The violin's slow line under the melody: one chord tone per bar.
MANSION_VIOLIN = ["C5", "E5", "D5", "B4", "C5", "C5", "A4", "G#4", "E5", "D5", "C5", "A4", "E5", "D5", "C5", "B4"]


def mansion_base(s):
    """The lonely house: the music box alone over a soft pad."""
    s.pad(55, 0.07, 0.5)
    s.melody(MANSION_MELODY, musicbox, 0.26, 0.45)


def layer_doorkeeper(s):
    """Foyer: a low, warm horn holding each bar's root."""
    for b, ch in enumerate(s.chords):
        s.add(s.t(b), sustained(hz(root(ch, 40)), round(s.bar_len * 0.92, 3), HORN, 0.09, 0.5), 0.075, 0.15, jitter=0)


def layer_cook(s):
    """Kitchen: plucked strings on the waltz's 'pah-pah'."""
    for b, ch in enumerate(s.chords):
        for beat in (1, 2):
            for m in voice(ch, 60):
                s.add(s.t(b, beat), pluck(hz(m), 0), 0.08, 0.3)


def layer_scholar(s):
    """Library: a fussy harpsichord, broken chords on the off-beats."""
    for b, ch in enumerate(s.chords):
        notes = voice(ch, 64)
        for k, beat in enumerate((0.5, 1.5, 2.5)):
            s.add(s.t(b, beat), decaying(hz(notes[k % len(notes)]), 0.8, HARPSICHORD), 0.07, 0.3)


def layer_musician(s):
    """Music Room: a violin's slow countermelody under the music box."""
    for b, name in enumerate(MANSION_VIOLIN):
        s.add(s.t(b), sustained(hz(midi(name)), round(s.bar_len * 0.95, 3), STRING, 0.28, 0.6,
                                vib=0.006, vib_rate=5.5), 0.055, 0.45, jitter=0)


def layer_pip(s):
    """Nursery: a toy piano echoing the tune an octave up, now and then."""
    for b, text in enumerate(MANSION_MELODY):
        notes, _ = parse_bar(text)
        beat, _dur, m = notes[0] if b % 2 == 0 else notes[-1]
        s.add(s.t(b, beat), decaying(hz(m + 12), 0.9, TOY_PIANO), 0.12, 0.5)


def layer_gardener(s):
    """Garden: an accordion breathing the chords, slightly out of tune (musette)."""
    for b, ch in enumerate(s.chords):
        for m in voice(ch, 57):
            s.add(s.t(b), sustained(hz(m), round(s.bar_len * 0.85, 3), REED, 0.18, 0.4, detune=0.004), 0.03, 0.3, jitter=0)


def layer_lady_attic(s):
    """Attic: a glass harmonica, one high sustained note per bar."""
    for b, ch in enumerate(s.chords):
        top = voice(ch, 76)[-1]
        s.add(s.t(b), sustained(hz(top), round(s.bar_len, 3), GLASS_HARMONICA, 0.6, 1.4), 0.04, 0.7, jitter=0)


def layer_ball(s):
    """Ballroom: a harp sweeping up each bar, so the house can dance."""
    for b, ch in enumerate(s.chords):
        notes = voice(ch, 55) + voice(ch, 67)
        for k, m in enumerate(notes):
            s.add(s.t(b, k * 0.5), decaying(hz(m), 1.6, HARP), 0.045, 0.35)


## In room order: layer N plays once N rooms are restored.
LAYERS = [layer_doorkeeper, layer_cook, layer_scholar, layer_musician,
          layer_pip, layer_gardener, layer_lady_attic, layer_ball]


def mansion_stems():
    """[(name, samples)] for the base and every layer, sharing one scale."""
    stems = []
    for k, part in enumerate([mansion_base] + LAYERS):
        s = _mansion_song(seed=1 + 100 * k)
        part(s)
        stems.append(s.render(wet=0.7, echo=(s.beat * 1.5, 0.28), normalize=False))
        print("  rendered", "mansion" if k == 0 else "mansion_layer%d" % k)
    full = [sum(v) for v in zip(*stems)]
    scale = PEAK / max(1e-9, max(abs(v) for v in full))
    names = ["mansion"] + ["mansion_layer%d" % (k + 1) for k in range(len(LAYERS))]
    return [(n, [v * scale for v in st]) for n, st in zip(names, stems)]


def potion_sort():
    """Playful 4/4 pizzicato in C major with bubbling potions."""
    C, Am, F, G, Dm, Em = ["C", "E", "G"], ["A", "C", "E"], ["F", "A", "C"], \
        ["G", "B", "D"], ["D", "F", "A"], ["E", "G", "B"]
    s = Song(120, 4, [C, Am, F, G, C, Am, Dm, G, F, G, Em, Am, F, G, C, G], seed=2)
    s.pad(55, 0.03, 0.4)
    for b, ch in enumerate(s.chords):
        s.add(s.t(b, 0), decaying(hz(root(ch, 36)), 0.6, PLUCK_BASS, 0.004), 0.34, 0.1)
        s.add(s.t(b, 2), decaying(hz(fifth(ch, 36)), 0.6, PLUCK_BASS, 0.004), 0.28, 0.1)
        for beat in (1, 3):
            for m in voice(ch, 60):
                s.add(s.t(b, beat), staccato(hz(m), 0), 0.05, 0.2)
        for beat in s.rng.sample([0.5, 1.5, 2.5, 3.5, 3.75], 2):
            f0 = s.rng.uniform(320, 620)
            s.add(s.t(b, beat), bubble(round(f0), round(f0 * 2.6), round(s.rng.uniform(0.06, 0.1), 3)),
                  0.07, 0.5)
    s.melody([
        "E5:.5 G5:.5 C6:.5 G5:.5 E5:1 r:1", "A5:.5 C6:.5 E6:.5 C6:.5 A5:1 r:1",
        "F5:.5 A5:.5 C6:.5 A5:.5 G5:.5 F5:.5 E5:1", "D5:.5 G5:.5 B5:.5 D6:.5 B5:1 r:1",
        "E6:.5 D6:.5 C6:.5 G5:.5 E5:.5 G5:.5 C6:1", "C6:.5 B5:.5 A5:.5 E5:.5 C5:.5 E5:.5 A5:1",
        "D5:.5 F5:.5 A5:.5 D6:.5 C6:.5 A5:.5 F5:1", "G5:1.5 A5:.5 B5:1 r:1",
        "A5:1 C6:.5 A5:.5 F5:1 r:1", "B5:1 D6:.5 B5:.5 G5:1 r:1",
        "E5:.5 G5:.5 B5:.5 E6:.5 D6:.5 B5:.5 G5:1", "A5:.5 C6:.5 E6:.5 C6:.5 A5:1 r:1",
        "F5:.5 A5:.5 C6:.5 F6:.5 E6:.5 C6:.5 A5:1", "G5:.5 B5:.5 D6:.5 G6:.5 F6:.5 D6:.5 B5:1",
        "C6:1 G5:.5 E5:.5 C5:1 r:1", "D5:.5 E5:.5 F5:.5 G5:.5 B5:.5 D6:.5 r:1",
    ], pluck, 0.24, 0.2)
    return s.render(wet=0.45)


def seance():
    """Slow, airy D minor: long pads, glass bells and a soft 'ooh' voice."""
    Dm9, Bbmaj7, Gm6, A = ["D", "F", "A", "E"], ["Bb", "D", "F", "A"], \
        ["G", "Bb", "D", "E"], ["A", "C#", "E"]
    s = Song(54, 4, [Dm9, Bbmaj7, Gm6, A] * 2, seed=3)
    s.pad(50, 0.075, 0.7, attack=1.6, release=2.2, detune=0.004)
    for b, ch in enumerate(s.chords):
        s.add(s.t(b), sustained(hz(root(ch, 38)), round(s.bar_len, 3), ((1, 1.0), (2, 0.15)), 0.8, 1.5),
              0.13, 0.2, jitter=0)
    for b, name in enumerate(["F4", "F4", "G4", "E4", "F4", "D4", "D4", "C#4"]):
        s.add(s.t(b), sustained(hz(midi(name)), round(s.bar_len * 0.95, 3), OOH, 0.9, 1.4,
                                vib=0.006, vib_rate=5.2), 0.075, 0.7, jitter=0)
    s.melody([
        "r:1 A5:1 D6:2", "r:1 F5:1 D6:1 C6:1", "Bb5:3 A5:1", "E5:2 C#6:2",
        "r:1 F6:1 E6:1 D6:1", "D6:2 F5:2", "G5:1 Bb5:1 D6:1 E6:1", "C#6:3 r:1",
    ], glass, 0.2, 0.75, vel=0.2)
    return s.render(wet=0.9, echo=(s.beat * 0.75, 0.38), cutoff=5500)


def cursed_vines():
    """Light, bouncy E minor with a little tension (B7 turnarounds)."""
    Em, C, Am, B7, D, Bm = ["E", "G", "B"], ["C", "E", "G"], ["A", "C", "E"], \
        ["B", "D#", "F#", "A"], ["D", "F#", "A"], ["B", "D", "F#"]
    s = Song(104, 4, [Em, C, Am, B7, Em, C, Am, B7, C, D, Bm, Em, C, D, Am, B7], seed=4)
    s.pad(52, 0.035, 0.4)
    for b, ch in enumerate(s.chords):
        for beat in range(4):
            m = root(ch, 40) if beat % 2 == 0 else fifth(ch, 40)
            s.add(s.t(b, beat), decaying(hz(m), 0.4, PLUCK_BASS, 0.004), 0.3, 0.08)
            s.add(s.t(b, beat + 0.5), tick(b * 4 + beat), 0.05, 0.1)
    s.melody([
        "E5:.5 r:.5 G5:.5 r:.5 B5:.5 A5:.5 G5:1", "E5:.5 r:.5 G5:.5 r:.5 C6:.5 B5:.5 G5:1",
        "A5:.5 r:.5 C6:.5 r:.5 E6:.5 D6:.5 C6:1", "B5:.5 A5:.5 G5:.5 F#5:.5 D#5:1 r:1",
        "E5:.5 r:.5 G5:.5 r:.5 B5:.5 A5:.5 G5:1", "E5:.5 r:.5 G5:.5 r:.5 C6:.5 B5:.5 G5:1",
        "A5:.5 B5:.5 C6:.5 D6:.5 E6:1 C6:1", "B5:1.5 A5:.5 F#5:1 D#5:1",
        "G5:.5 G5:.5 E5:.5 G5:.5 C6:1 r:1", "F#5:.5 F#5:.5 D5:.5 F#5:.5 A5:1 r:1",
        "B5:.5 A5:.5 F#5:.5 D5:.5 B4:1 r:1", "E5:.5 F#5:.5 G5:.5 A5:.5 B5:1 r:1",
        "C6:.5 B5:.5 G5:.5 E5:.5 G5:1 C6:1", "D6:.5 C6:.5 A5:.5 F#5:.5 A5:1 D6:1",
        "C6:.5 B5:.5 A5:.5 E5:.5 C5:.5 E5:.5 A5:1", "B5:.5 r:.5 A5:.5 r:.5 F#5:.5 r:.5 D#5:1",
    ], staccato, 0.27, 0.25)
    return s.render(wet=0.4)


def finale():
    """Warm, hopeful D major: string pad, flute melody, celesta arpeggios."""
    D, A, Bm, G, Em = ["D", "F#", "A"], ["A", "C#", "E"], ["B", "D", "F#"], \
        ["G", "B", "D"], ["E", "G", "B"]
    s = Song(76, 4, [D, A, Bm, G, D, A, G, A, Bm, G, Em, A], seed=5)
    s.pad(54, 0.085, 0.5, attack=0.5, release=1.0, detune=0.004)
    for b, ch in enumerate(s.chords):
        for beat in (0, 2):
            s.add(s.t(b, beat), decaying(hz(root(ch, 38)), 1.8, BASS, 0.01), 0.3, 0.12)
        arp = voice(ch, 62) + [voice(ch, 62)[0] + 12]
        order = [0, 1, 2, 3, 2, 1, 2, 3]
        for k in range(8):
            s.add(s.t(b, k * 0.5), celesta(hz(arp[order[k]]), 0), 0.055, 0.3)
        s.add(s.t(b), musicbox(hz(root(ch, 84)), 0), 0.06, 0.6)
    s.melody([
        "F#5:2 A5:1 D6:1", "C#6:3 A5:1", "B5:2 D6:1 F#6:1", "E6:2 D6:1 B5:1",
        "A5:2 F#5:1 A5:1", "E6:2 C#6:1 A5:1", "B5:1 D6:1 G6:1 F#6:1", "E6:3 r:1",
        "D6:1 C#6:1 B5:1 F#5:1", "G5:1 B5:1 D6:1 E6:1", "G6:2 F#6:1 E6:1", "E6:2 C#6:1 A5:1",
    ], flute, 0.2, 0.35)
    return s.render(wet=0.6, echo=(s.beat, 0.2))


TRACKS = {
    "mansion": mansion_stems,          # several files
    "potion_sort": potion_sort,
    "seance": seance,
    "cursed_vines": cursed_vines,
    "finale": finale,
}


def save(name, samples):
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", max(-32767, min(32767, int(round(s * 32767)))))
                               for s in samples))
    rms = math.sqrt(sum(s * s for s in samples) / len(samples))
    print("%-13s %5.1f s  peak %5.1f dBFS  rms %5.1f dBFS  seam jump %.4f  %4d KB" % (
        name, len(samples) / RATE, 20 * math.log10(max(abs(s) for s in samples)),
        20 * math.log10(rms), abs(samples[0] - samples[-1]), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    import sys
    os.makedirs(OUT, exist_ok=True)
    for track in sys.argv[1:] or TRACKS:
        result = TRACKS[track]()
        for name, samples in result if track == "mansion" else [(track, result)]:
            save(name, samples)
