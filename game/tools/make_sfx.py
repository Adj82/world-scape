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


def save(name, samples, target=0.9):
    """Normalise to `target` peak (0.9 is about -1 dBFS) and write a mono WAV."""
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = min(1.0, target / peak)
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s * scale * 32767)) for s in samples))


def note(n):  # MIDI note -> Hz
    return 440.0 * 2 ** ((n - 69) / 12)


def at(offset, samples):
    """Delay `samples` by `offset` seconds (for layering with mix)."""
    return [0.0] * int(RATE * offset) + samples


def noise_sweep(length, f0, f1, vol, rng):
    """Low-passed noise whose cutoff glides f0 -> f1 Hz: whooshes, paper."""
    out, lp, n = [], 0.0, int(RATE * length)
    for i in range(n):
        x = i / n
        a = 1 - math.exp(-2 * math.pi * f0 * (f1 / f0) ** x / RATE)
        lp += a * (rng.uniform(-1, 1) - lp)
        out.append(lp * vol * math.sin(math.pi * x))
    return out


def bell(freq, length, vol):
    """Soft bell: sine plus a quiet inharmonic partial, long exponential decay."""
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        e = math.exp(-t * 4.0 / length) * min(1.0, t / 0.003)
        out.append(vol * e * (math.sin(2 * math.pi * freq * t)
                              + 0.2 * math.sin(2 * math.pi * freq * 2.76 * t) * math.exp(-t * 6)))
    return out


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

# ---- Added with the music system (M4). Separate RNG so the sounds above never change.
rng = random.Random(11)

# Room completed: bright rising arpeggio landing on a ringing major chord (~1.5 s).
arp = seq(*[tone(note(n), 0.1, 0.32, "tri") for n in [72, 76, 79, 84]])
chord = mix(*[tone(note(n), 1.0, 0.2, "tri", attack=0.01) for n in [84, 88, 91, 96]],
            tone(note(60), 1.0, 0.3, "sine", attack=0.01))
save("fanfare", mix(arp + chord,
                    at(0.45, mix(*[at(0.06 * i, bell(note(n), 0.6, 0.07))
                                   for i, n in enumerate([96, 100, 103, 108])]))))

# Room unlocked / new map area: soft magical whoosh into a two-note chime.
save("unlock", mix(noise_sweep(0.7, 250, 3500, 0.9, rng),
                   glide(300, 900, 0.7, 0.08),
                   at(0.35, bell(note(86), 0.5, 0.35)),
                   at(0.5, bell(note(93), 0.9, 0.35))), target=0.8)

# Dialogue line: a very soft paper flick plus a tiny wooden blip. Plays often,
# so it is mastered quieter than the rest.
save("page", mix(noise_sweep(0.08, 3000, 900, 0.8, rng),
                 at(0.01, tone(note(79), 0.05, 0.25, "sine"))), target=0.45)

# Daily gift opened: a pop, a quick jingle, then a little sparkly trill.
jingle = seq(*[tone(note(n), 0.07, 0.3, "tri") for n in [79, 84, 88, 91]])
trill = seq(*[tone(note(n), 0.05, 0.22, "tri") for n in [96, 100] * 3])
save("daily", mix(glide(180, 720, 0.07, 0.5),
                  at(0.08, jingle + trill + bell(note(103), 0.5, 0.25))))

# Ad reward granted: a shower of coin blips that thins out (~1 s).
shower = []
for k in range(16):
    t0 = 0.9 * (k / 16) ** 1.3 + rng.uniform(0, 0.03)
    n = rng.choice([88, 91, 93, 96, 98])
    vol = 0.3 * (1 - k / 22)
    shower.append(at(t0, seq(tone(note(n), 0.04, vol, "tri"), tone(note(n + 5), 0.08, vol, "tri"))))
save("reward", mix(*shower))

# ---- Added with the living house (tap a restored item; before/after photos;
# the stopped clock). Their own RNG again, so nothing above changes.
rng = random.Random(23)


def click(freq, length, vol, rng):
    """A short woody click: a noise tick plus a fast-decaying tone."""
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        e = math.exp(-t * 60.0)
        n = rng.uniform(-1, 1) * math.exp(-t * 400.0)
        out.append(vol * (e * math.sin(2 * math.pi * freq * t) + 0.5 * n))
    return out


def chime_note(freq, length, vol):
    """Celesta-like: fundamental, a soft octave and a glassy 4th partial."""
    out = []
    for i in range(int(RATE * length)):
        t = i / RATE
        e = math.exp(-t * 3.2 / length) * min(1.0, t / 0.004)
        out.append(vol * e * (math.sin(2 * math.pi * freq * t)
                              + 0.3 * math.sin(2 * math.pi * freq * 2 * t) * math.exp(-t * 3)
                              + 0.08 * math.sin(2 * math.pi * freq * 4 * t) * math.exp(-t * 8)))
    return out


# Grandfather clock poked: tick ... tock.
save("tick", mix(click(2100, 0.12, 0.6, rng), at(0.32, click(1350, 0.16, 0.6, rng))), target=0.7)

# One soft celesta note on C4. Code plays it at other pitches: the rising
# restore notes (C major pentatonic, two octaves) and instruments playing themselves.
save("note", chime_note(note(60), 1.6, 0.5), target=0.75)

# Old wood creaking (chairs, doors, the rocking horse): a stick-slip pulse train.
creak, ph, n = [], 0.0, int(RATE * 0.55)
for i in range(n):
    x = i / n
    rate = 38 + 55 * math.sin(math.pi * x) + 8 * math.sin(2 * math.pi * 3 * x)
    ph += rate / RATE
    k = ph % 1.0     # time since the last slip, in cycles
    pulse = math.exp(-k * 9.0) * math.sin(2 * math.pi * 820 * k / rate)
    creak.append(0.6 * pulse * math.sin(math.pi * x) ** 0.6)
save("creak", creak, target=0.6)

# Glass and candlelight: a few tiny high bells.
save("tinkle", mix(*[at(0.055 * i + rng.uniform(0, 0.02), bell(note(n), 0.5, 0.25))
                     for i, n in enumerate([98, 103, 101, 106])]), target=0.6)

# Leaves and petals: three quick brushes of filtered noise.
save("rustle", mix(*[at(0.11 * i, noise_sweep(0.16, 1800 + 700 * i, 4200, 0.9, rng)) for i in range(3)]), target=0.55)

# Anything else: one soft wooden knock.
save("knock", mix(tone(196, 0.12, 0.5, "sine", attack=0.002), tone(392, 0.06, 0.25, "tri", attack=0.002),
                  click(900, 0.05, 0.25, rng)), target=0.65)

# The jack-in-the-box: a springy boing.
boing, ph = [], 0.0
for i in range(int(RATE * 0.6)):
    t = i / RATE
    f = 260 + 220 * t + 90 * math.sin(2 * math.pi * 11 * t) * math.exp(-t * 4)
    ph += 2 * math.pi * f / RATE
    boing.append(0.5 * math.sin(ph) * math.exp(-t * 4.5) * min(1.0, t / 0.005))
save("boing", boing, target=0.6)

# Wisp's camera for the before/after photos: click, whirr, click.
save("shutter", mix(click(3000, 0.03, 0.8, rng), at(0.02, noise_sweep(0.14, 2500, 6000, 0.35, rng)),
                    at(0.09, click(2200, 0.04, 0.8, rng))), target=0.6)

# The grandfather clock striking: one deep bell. The finale plays it twelve times.
bong = []
for i in range(int(RATE * 2.4)):
    t = i / RATE
    e = math.exp(-t * 1.9) * min(1.0, t / 0.004)
    f = note(48)   # C3, with partials so small speakers still hear it
    bong.append(e * (0.55 * math.sin(2 * math.pi * f * t)
                     + 0.5 * math.sin(2 * math.pi * f * 2 * t) * math.exp(-t * 0.8)
                     + 0.3 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-t * 2.5)
                     + 0.15 * math.sin(2 * math.pi * f * 5.4 * t) * math.exp(-t * 6)))
save("bong", bong, target=0.8)

# ---------- the Mischiefs (docs/MISCHIEFS.md): one tapped sound each ----------
# Own RNG, so the sounds above stay exactly as they were.
rng = random.Random(31)

# Dustlings: a tiny "tchoo!" (a breathy rise, then a noise burst).
save("sneeze", mix(noise_sweep(0.16, 600, 1800, 0.25, rng), at(0.14, noise_sweep(0.12, 5000, 1500, 0.9, rng)),
                   at(0.14, glide(900, 500, 0.08, 0.25))), target=0.55)

# Crumblins: a crunchy nibble, a few dry crackles.
save("crunch", mix(*[at(0.035 * i + rng.uniform(0, 0.01), click(rng.uniform(1500, 3200), 0.03, 0.7, rng)) for i in range(6)]),
     target=0.55)

# Inkmites: a glossy "blop" as one melts into a puddle.
blop, ph = [], 0.0
for i in range(int(RATE * 0.18)):
    t = i / RATE
    f = 300 + 900 * t / 0.18
    ph += 2 * math.pi * f / RATE
    blop.append(math.sin(ph) * math.exp(-t * 18) * min(1.0, t / 0.003))
save("blop", blop, target=0.6)

# Hushlings: a muffled, sleepy hum (low, soft, with a slow wobble).
save("hum", [s * min(1.0, i / (RATE * 0.08)) for i, s in enumerate(glide(196, 185, 0.7, 0.5, vibrato=0.02))], target=0.35)

# Thistlewicks: a soft poof into floating seeds. Also the poof of every Mischief turning into a Hob.
save("poof", mix(noise_sweep(0.35, 3000, 600, 0.8, rng), at(0.05, bell(note(93), 0.5, 0.15))), target=0.5)

# Mothkins: a quick flutter of wings.
flutter = noise_sweep(0.4, 2500, 2500, 0.8, rng)
save("flutter", [v * (0.5 + 0.5 * math.sin(2 * math.pi * 26 * i / RATE)) * min(1.0, (len(flutter) - i) / (RATE * 0.1))
                 for i, v in enumerate(flutter)], target=0.45)

# A giggle (tapped Mischiefs, found Hobs): three little rising chirps.
save("giggle", mix(*[at(0.09 * i, glide(note(84 + 2 * i), note(88 + 2 * i), 0.07, 0.4, vibrato=0.04)) for i in range(3)]),
     target=0.45)

print("Wrote", sorted(os.listdir(OUT)))
