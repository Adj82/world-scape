"""Generates the placeholder sound effects in game/assets/audio/sfx/.

Run from the repo root:  python game/tools/make_sfx.py
Pure synthesis (no samples), so there are no licensing questions. Replace these
with real sounds later by keeping the same file names.
"""
import math
import os
import random
import struct
import wave

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
random.seed(7)


def env(t, length, attack=0.005, release=None):
    """Quick attack, exponential-ish decay to silence at `length`."""
    if t < attack:
        return t / attack
    release = release or length
    return max(0.0, 1.0 - (t - attack) / max(1e-6, release - attack)) ** 2


def tone(freq, length, vol=0.5, shape="sine", attack=0.005):
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        ph = 2 * math.pi * freq * t
        if shape == "sine":
            v = math.sin(ph)
        elif shape == "tri":
            v = 2 / math.pi * math.asin(math.sin(ph))
        else:  # soft square
            v = math.tanh(3 * math.sin(ph))
        out.append(v * vol * env(t, length, attack))
    return out


def glide(f0, f1, length, vol=0.4, vibrato=0.0):
    out, ph = [], 0.0
    for i in range(int(RATE * length)):
        t = i / RATE
        f = f0 + (f1 - f0) * (t / length)
        f *= 1 + vibrato * math.sin(2 * math.pi * 6 * t)
        ph += 2 * math.pi * f / RATE
        out.append(math.sin(ph) * vol * env(t, length, 0.03))
    return out


def seq(*parts, gap=0.0):
    out = []
    for p in parts:
        out += p + [0.0] * int(RATE * gap)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] if i < len(t) else 0.0 for t in tracks) for i in range(n)]


def save(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = min(1.0, 0.9 / peak)
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s * scale * 32767)) for s in samples))


def note(n):  # MIDI note -> Hz
    return 440.0 * 2 ** ((n - 69) / 12)


os.makedirs(OUT, exist_ok=True)

# UI tap: tiny wooden pop.
save("tap", mix(tone(880, 0.05, 0.5, "sine"), tone(1320, 0.03, 0.2, "tri")))

# Potion pour: bubbly descending glug.
pour = []
for k in range(5):
    pour += glide(700 - k * 60, 420 - k * 50, 0.05, 0.35)
save("pour", pour)

# Bottle complete / item placed: bright two-note chime.
save("chime", seq(tone(note(84), 0.12, 0.4, "tri"), tone(note(91), 0.3, 0.4, "tri")))

# Mistake (vine blocked, bad pour): low soft buzz.
save("error", mix(tone(140, 0.18, 0.45, "square"), tone(147, 0.18, 0.3, "square")))

# Vine pulled out: quick upward swish.
save("swish", glide(300, 1200, 0.16, 0.35))

# Coins spent/earned: two quick high blips.
save("coin", seq(tone(note(88), 0.06, 0.35, "tri"), tone(note(93), 0.12, 0.35, "tri")))

# Level won: rising arpeggio.
save("win", seq(*[tone(note(n), 0.13 if i < 4 else 0.5, 0.35, "tri")
                  for i, n in enumerate([72, 76, 79, 84, 88])]))

# Task done in the mansion: shimmer.
shimmer = mix(*[([0.0] * int(RATE * 0.04 * i)) + tone(note(n), 0.35, 0.18, "sine")
                for i, n in enumerate([84, 88, 91, 96, 100])])
save("sparkle", shimmer)

# Ghost freed: airy rising whoosh with vibrato.
save("ghost", mix(glide(220, 660, 1.2, 0.3, vibrato=0.02), glide(330, 990, 1.2, 0.15, vibrato=0.03)))

print("Wrote", sorted(os.listdir(OUT)))
