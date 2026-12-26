"""Renders the game's sound effects into game/assets/audio/sfx/*.wav.

Built from real recordings (CC0 libraries; one-time setup in audio_lib.py,
sources in docs/AUDIO_CREDITS.md) layered and trimmed to the briefs in
docs/AUDIO.md section 4. Only breath and air (whooshes, a sneeze, a puff) are
made from shaped noise.

    python game/tools/make_sfx.py              # all of them, a few seconds
    python game/tools/make_sfx.py tap coin     # just these

LEVELS sets how loud each one feels in the mix; change it there, not in the code
that plays them.
"""
import os
import sys

import numpy as np
import soundfile as sf
import soxr
from scipy import signal

from audio_lib import ASSETS, RATE, db, load, reverb, tone_shape
from make_music import STRUCK, play

OUT = os.path.join(ASSETS, "sfx")
RPG = "kenney_rpg/addons/kenney rpg audio/"
IMPACT = "kenney_impact/addons/kenney impact sounds/"
rng = np.random.default_rng(7)

# Loudest 50 ms of each sound, in dBFS (RMS). Peaks never pass -1 dBFS.
LEVELS = {
    "tap": -16, "page": -24, "tick": -17, "knock": -15, "shutter": -18, "creak": -19,
    "rustle": -21, "swish": -19, "pour": -15, "blop": -14, "error": -14, "note": -14,
    "coin": -15, "chime": -14, "tinkle": -18, "sparkle": -17, "daily": -13, "reward": -15,
    "win": -13, "fanfare": -12, "unlock": -14, "ghost": -14, "bong": -12,
    "boing": -14, "giggle": -17, "sneeze": -18, "crunch": -16, "hum": -16, "poof": -17, "flutter": -19,
}


# ---------------------------------------------------------------- building blocks

def mix(*layers):
    """(start seconds, sound, volume) layers added together."""
    n = max(int(t * RATE) + len(x) for t, x, _ in layers)
    out = np.zeros((n, 2))
    for t, x, v in layers:
        i = int(t * RATE)
        out[i:i + len(x)] += x * v
    return out


def unit(x):
    """Scale a recording so layers can be balanced by ear-friendly numbers."""
    return x / (np.abs(x).max() + 1e-9)


def rec(path, pitch=1.0, start=0.0, length=None, low=None, high=None):
    """A piece of a recording, played faster (pitch > 1) or slower."""
    x = load(path)[int(start * RATE):]
    if pitch != 1.0:
        x = soxr.resample(x, RATE * pitch, RATE)
    if length:
        x = x[:int(length * RATE)]
    if low or high:
        x = tone_shape(x, low, high)
    return unit(fade(x))


def fade(x, out=0.02, into=0.001):
    x = x.copy()
    a, r = max(1, int(into * RATE)), max(1, min(len(x), int(out * RATE)))
    x[:a] *= np.linspace(0, 1, a)[:, None][: len(x)]
    x[-r:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, r)))[:, None]
    return x


def tone(inst, m, seconds):
    return unit(play(inst).note(m, seconds))


def bend(x, curve):
    """Play x with a changing pitch; curve(t) gives the speed at each moment."""
    t = np.arange(int(len(x) * 1.5)) / RATE
    pos = np.concatenate([[0], np.cumsum(curve(t))[:-1]])
    pos = pos[pos < len(x) - 1]
    return np.stack([np.interp(pos, np.arange(len(x)), x[:, c]) for c in (0, 1)], axis=1)


def air(seconds, f0, f1, shape, width=0.8):
    """A breath of air: noise whose colour moves from f0 to f1 Hz. shape(0..1) is its loudness."""
    n = int(seconds * RATE)
    noise = rng.standard_normal((n + 4096, 2)) * 0.6
    noise += rng.standard_normal((n + 4096, 1)) * 0.6
    steps = 24
    out = np.zeros((n, 2))
    win = np.zeros(n)
    for k in range(steps):
        f = f0 * (f1 / f0) ** (k / (steps - 1))
        sos = signal.butter(1, (f / 2 ** (width / 2), min(f * 2 ** (width / 2), 20000)), "bandpass", fs=RATE, output="sos")
        g = np.clip(1 - np.abs(np.linspace(0, steps - 1, n) - k), 0, 1)
        out += signal.sosfilt(sos, noise, axis=0)[4096:] * g[:, None]
        win += g
    return unit(out * shape(np.linspace(0, 1, n))[:, None])


def hump(peak):
    """Loudness that rises to its top at `peak` (0..1) and falls away."""
    return lambda x: np.where(x < peak, np.sin(np.pi / 2 * x / peak) ** 2, np.cos(np.pi / 2 * (x - peak) / (1 - peak)) ** 2)


# ---------------------------------------------------------------- the sounds

def tap():
    return mix((0, rec(STRUCK + "Woodblock/wood_click_pp_rr1.wav", 0.8, length=0.09), 0.8),
               (0, rec(IMPACT + "impact_wood_light_000.ogg", 1.5, length=0.07), 0.6))


def pour():
    x = rec("vsco2/Miscellania Raw/Misc 1/bubbles2.wav", 2.4, start=0.5, length=0.5, low=250)
    x = bend(x, lambda t: 1.15 - 0.5 * t)
    return x * hump(0.2)(np.linspace(0, 1, len(x)))[:, None]


def chime():
    return reverb(mix((0, tone("handchime", 84, 0.5), 0.8), (0.1, tone("handchime", 91, 0.7), 1.0),
                      (0.1, tone("glock", 91, 0.6), 0.35)), 0.25)


def error():
    return mix((0, tone("marimba", 55, 0.12), 0.9), (0.09, tone("marimba", 50, 0.25), 1.0),
               (0.09, tone("bassoon", 50, 0.12), 0.3))


def swish():
    leaves = rec(STRUCK + "Cabasa/Cabasa1_Rub_v2_rr1_Mid.wav", 0.8, length=0.22, high=6500)
    return mix((0, air(0.24, 900, 4200, hump(0.55)), 0.9), (0.03, leaves, 0.4))


def coin():
    return mix((0, rec(RPG + "handle_coins_2.ogg", 1.1, start=0.1, high=9000), 0.35),
               (0, tone("glock", 88, 0.12), 0.8), (0.07, tone("glock", 93, 0.35), 1.0))


def win():
    run = (72, 76, 79, 84, 88)
    layers = [(0.11 * i, tone(inst, m, 0.9), v) for i, m in enumerate(run)
              for inst, v in (("marimba", 0.8), ("harp", 0.8), ("glock", 0.35))]
    layers += [(0.55, tone("violin_pizz", m, 0.6), 0.6) for m in (60, 67, 72, 76)]
    layers += [(0.55, tone("glock", 96, 0.8), 0.4)]
    return reverb(mix(*layers), 0.3)


def sparkle():
    run = [(0.045 * i, tone("glock", m, 0.35), 0.9 - 0.08 * i) for i, m in enumerate((91, 96, 98, 103, 108))]
    chimes = rec(STRUCK + "Mark Trees/Legacy/windchimes_fastAsc1.wav", length=0.9)
    return reverb(mix(*run, (0, fade(chimes, 0.6), 0.35)), 0.3)


def ghost():
    sigh = air(1.7, 450, 1600, hump(0.4), 1.2)
    layers = [(0, sigh, 0.45)]
    for t, m, v in ((0.0, 69, 0.6), (0.28, 76, 0.7), (0.56, 81, 0.8)):
        x = tone("bowed_vibes", m, 0.8)
        layers.append((t, bend(x, lambda s: 1 + 0.006 * np.sin(2 * np.pi * 5 * s)), v))
    return reverb(mix(*layers), 0.6)


def fanfare():
    layers = [(0.06 * i, tone("harp", m, 1.4), 0.6) for i, m in enumerate((60, 64, 67, 72, 76, 79, 84))]
    for t, m, d in ((0, 67, 0.16), (0.2, 67, 0.12), (0.36, 72, 1.0)):
        layers.append((t, tone("horn", m - 12, d), 0.8))
        layers.append((t, tone("horn", m - 8 if m == 72 else m - 12, d), 0.5))
    layers += [(0.36, tone("violins", m, 1.1), 0.5) for m in (72, 76, 79)]
    layers += [(0.36 + 0.09 * i, tone("glock", m, 0.9), 0.45) for i, m in enumerate((84, 88, 91, 96))]
    return reverb(mix(*layers), 0.4)


def unlock():
    return reverb(mix((0, air(0.8, 300, 3000, hump(0.75)), 0.4),
                      (0.1, fade(rec(STRUCK + "Mark Trees/Legacy/windchimes_fastAsc1.wav", length=1.3), 0.8), 0.35),
                      (0.55, tone("handchime", 79, 0.6), 0.9), (0.75, tone("handchime", 84, 0.8), 1.0)), 0.4)


def page():
    return mix((0, rec(RPG + "book_flip_3.ogg", 1.1, high=8000), 1.0))


def daily():
    layers = [(0, tone("cello_pizz", 60, 0.2), 0.9)]
    layers += [(0.1 + 0.09 * i, tone("marimba", m, 0.3), 0.8) for i, m in enumerate((72, 76, 79, 84))]
    layers += [(0.46 + 0.06 * i, tone("glock", m, 0.4), 0.55) for i, m in enumerate((91, 96, 91, 96, 100))]
    return reverb(mix(*layers), 0.3)


def reward():
    layers = [(0, rec(RPG + "handle_coins.ogg", 1.0, high=9000), 0.6), (0.3, rec(RPG + "handle_coins_2.ogg", 1.15, high=9000), 0.35)]
    t = 0.0
    for i in range(9):
        layers.append((t, tone("glock", int(rng.choice([84, 88, 91, 93, 96])), 0.3), 0.8 - 0.06 * i))
        t += 0.05 + 0.012 * i
    return reverb(mix(*layers), 0.2)


def tick():
    return mix((0, rec(STRUCK + "Woodblock/wood_click_mp.wav", 1.0, length=0.15), 1.0),
               (0.34, rec(STRUCK + "Woodblock/wood_click_mp.wav", 0.72, length=0.2), 0.9))


def note():
    """Exactly C4: the code pitches it up two octaves (make sure it stays in tune)."""
    return fade(mix((0, tone("handchime", 60, 1.4), 0.7), (0, tone("harp", 60, 1.4), 0.9)), 0.6)


def creak():
    return rec(RPG + "creak_2.ogg", 0.95, high=6000)


def tinkle():
    glass = [(0.07 * i, rec(IMPACT + "impact_glass_light_00%d.ogg" % i, 1.6), 0.4) for i in range(3)]
    bells = [(0.06 * i, tone("glock", m, 0.3), v) for i, (m, v) in enumerate(((103, 0.8), (98, 0.6), (105, 0.7), (101, 0.4)))]
    return reverb(mix(*glass, *bells), 0.2)


def rustle():
    x = [(0.10 * i, rec(STRUCK + "Cabasa/Cabasa1_Rub_v1_rr%d_Mid.wav" % (1 + i % 2), 0.55 + 0.08 * i, length=0.2, high=5000), 0.8 - 0.15 * i)
         for i in range(3)]
    return mix(*x, (0.02, rec(RPG + "cloth_4.ogg", 1.4, low=300, high=6000), 0.5))


def knock():
    return mix((0, rec(IMPACT + "impact_wood_medium_000.ogg", 1.5, length=0.14), 0.8),
               (0, rec(IMPACT + "impact_wood_light_001.ogg", 1.0, length=0.12), 0.7))


def boing():
    """A plucked string whose pitch springs up and down as it settles."""
    x = tone("cello_pizz", 55, 1.2)
    y = bend(x, lambda t: 1.25 + 0.35 * np.exp(-3 * t) * np.sin(2 * np.pi * 9 * t) + 0.25 * np.minimum(t, 0.6))
    n = min(len(y), int(0.7 * RATE))
    return fade(y[:n] * np.exp(-1.0 * np.arange(n) / RATE)[:, None], 0.2)


def shutter():
    return mix((0, rec(RPG + "metal_latch.ogg", 1.2, length=0.1, high=9000), 0.8),
               (0.05, rec(STRUCK + "Ratchet/Ratchet1_Fast_rr1_Mid.wav", 1.6, start=1.0, length=0.09, high=7000), 0.25),
               (0.13, rec(RPG + "metal_latch.ogg", 0.95, length=0.12, high=9000), 0.7))


def bong():
    bell = load(STRUCK + "Tubular Bells 1/chimes_C4_p_rr1.wav")
    deep = unit(soxr.resample(bell, RATE * 0.5, RATE)[: int(2.8 * RATE)])
    warm = unit(soxr.resample(bell, RATE * 0.25, RATE)[: int(2.8 * RATE)])
    return fade(mix((0, deep, 0.9), (0, warm, 0.5)), 1.2)


def _chirp(m, seconds, up):
    return fade(bend(tone("ocarina", m, 0.3), lambda t: 1 + up * np.minimum(1, t / seconds))[: int(seconds * RATE)], 0.03, 0.008)


def giggle():
    return mix(*[(0.1 * i, _chirp(80 + 2 * i, 0.075, 0.28), 0.8 + 0.1 * i) for i in range(3)])


def sneeze():
    return mix((0, air(0.16, 900, 1900, lambda x: x ** 2), 0.25), (0, _chirp(79, 0.13, 0.2), 0.25),
               (0.17, air(0.17, 5200, 1700, lambda x: np.exp(-5 * x), 1.4), 1.0), (0.17, _chirp(84, 0.08, -0.45), 0.5))


def crunch():
    bites = [(0.075 * i + rng.uniform(0, 0.012), rec(IMPACT + "footstep_snow_00%d.ogg" % i, 1.7 + 0.1 * i, length=0.1, low=300), 0.9 - 0.1 * i)
             for i in range(4)]
    crumbs = [(0.03 + 0.06 * i, rec(STRUCK + "Guiro/Guiro_Hit_rr%d_Mid.wav" % (1 + i % 2), 1.5, length=0.04), 0.25) for i in range(4)]
    return mix(*bites, *crumbs)


def blop():
    drop = bend(tone("marimba", 60, 0.4), lambda t: 0.8 + 6 * np.minimum(t, 0.16))[: int(0.17 * RATE)]
    wet = rec("vsco2/Miscellania Raw/Misc 1/bubbles4.wav", 2.0, start=0.15, length=0.16, low=250)
    return mix((0, fade(unit(drop), 0.06), 0.9), (0.02, wet, 0.4))


def hum():
    x = tone("recorder", 60, 0.75)
    x = bend(x, lambda t: 0.75 * (1 + 0.012 * np.sin(2 * np.pi * 4.5 * t) - 0.04 * t))
    return fade(tone_shape(x, 120, 900)[: int(0.9 * RATE)], 0.35, 0.08)


def poof():
    return reverb(mix((0, air(0.4, 2600, 500, lambda x: np.minimum(1, x / 0.04) * np.exp(-4.5 * x), 1.6), 1.0),
                      (0, rec(RPG + "cloth_2.ogg", 1.2, low=150), 0.4),
                      (0.08, tone("glock", 96, 0.4), 0.22), (0.15, tone("glock", 103, 0.4), 0.18)), 0.2)


def flutter():
    beats, t = [], 0.0
    for i in range(8):
        beats.append((t, rec(RPG + "book_flip_3.ogg", 0.8 + 0.06 * (i % 2), length=0.06, low=250, high=5000), 0.9 * np.sin(np.pi * (i + 1.5) / 10)))
        t += 0.048
    return mix(*beats)


SOUNDS = [tap, pour, chime, error, swish, coin, win, sparkle, ghost, fanfare, unlock, page, daily, reward, tick, note, creak,
          tinkle, rustle, knock, boing, shutter, bong, giggle, sneeze, crunch, blop, hum, poof, flutter]


def save(name, x):
    x = tone_shape(x.mean(axis=1, keepdims=True), low=60)
    loud = np.sqrt(signal.fftconvolve(x[:, 0] ** 2, np.ones(2205) / 2205).clip(0))
    last = np.nonzero(loud > loud.max() * 0.004)[0][-1]                    # cut the silent end
    x = fade(x[: min(len(x), last, int(2.9 * RATE))], min(0.25, last / RATE / 4))
    gain = min(db(LEVELS[name]) / loud.max(), db(-1) / np.abs(x).max())
    sf.write(os.path.join(OUT, name + ".wav"), x * gain, RATE, "PCM_16")
    print("%-8s %.2f s  loudest %5.1f dB  peak %5.1f dBFS" % (
        name, len(x) / RATE, 20 * np.log10(loud.max() * gain), 20 * np.log10(np.abs(x).max() * gain)))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for make in SOUNDS:
        if not sys.argv[1:] or make.__name__ in sys.argv[1:]:
            save(make.__name__, make())
