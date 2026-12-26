"""Shared engine for make_music.py and make_sfx.py: a small sampler that plays
real recorded instruments, plus reverb, mixing, loudness and export.

Setup (once):
    pip install numpy scipy soundfile soxr pyloudnorm
    python game/tools/audio_lib.py fetch      # ~3.5 GB of recordings into audio_samples/

Every recording comes from a CC0 (public domain) library, so the rendered music
and sounds can ship in a commercial game with no fee and no required credit.
docs/AUDIO_CREDITS.md lists the libraries. Do not add a source here that is not
CC0 without updating that file. The recordings themselves never go in the repo.
"""
import functools
import os
import re
import subprocess
import sys

import numpy as np
import soundfile as sf
import soxr
from scipy import signal

RATE = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAMPLES = os.environ.get("AUDIO_SAMPLES", os.path.join(ROOT, "audio_samples"))
ASSETS = os.path.join(ROOT, "game", "assets", "audio")

# folder -> (repository, the parts of it we use; [] means everything)
LIBRARIES = {
    "vcsl": ("https://github.com/sgossner/VCSL", [
        "/Chordophones/Composite Chordophones/Concert Harp/",
        "/Chordophones/Zithers/Harpsichord, French/Sustains/",
        "/Idiophones/Friction Idiophones/Wine Glasses/Sustains/",
        "/Idiophones/Struck Idiophones/",
        "/Aerophones/Free Aerophones/Harmonica-Hohner-Super64/Sustains/",
        "/Aerophones/Edge-blown Aerophones/Ocarina, Typical/Sustains/",
        "/Aerophones/Edge-blown Aerophones/Baroque Tenor Recorder/"]),
    "vsco2": ("https://github.com/sgossner/VSCO-2-CE", [
        "/Strings/", "/Brass/F Horn/sus/", "/Woodwinds/", "/Miscellania Raw/Misc 1/"]),
    "kenney_rpg": ("https://github.com/Boyquotes/kenney-rpg-audio-for-godot", []),
    "kenney_impact": ("https://github.com/Boyquotes/kenney-impact-sounds-for-godot", []),
}


def fetch():
    os.makedirs(SAMPLES, exist_ok=True)
    for folder, (url, parts) in LIBRARIES.items():
        dest = os.path.join(SAMPLES, folder)
        if os.path.exists(dest):
            print("have", folder)
            continue
        subprocess.run(["git", "clone", "--depth", "1", "--filter=blob:none", "--no-checkout", url, dest], check=True)
        if parts:
            subprocess.run(["git", "-C", dest, "sparse-checkout", "set", "--no-cone", "--stdin"],
                           input="\n".join(["/LICENSE*"] + parts), text=True, check=True)
        subprocess.run(["git", "-C", dest, "checkout"], check=True)


# ---------------------------------------------------------------- notes

PC = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
      "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def midi(name):
    """'C#5' -> 73."""
    return 12 * (int(name[-1]) + 1) + PC[name[:-1]]


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def db(x):
    return 10 ** (x / 20)


# ---------------------------------------------------------------- recordings

def load(path):
    """A recording as float stereo (n, 2) at RATE, with the silence before it cut."""
    x, sr = sf.read(path if os.path.isabs(path) else os.path.join(SAMPLES, path), dtype="float32", always_2d=True)
    x = x[:, :2] if x.shape[1] > 1 else np.repeat(x, 2, axis=1)
    if sr != RATE:
        x = soxr.resample(x, sr, RATE)
    loud = np.abs(x).max(axis=1)
    peak = loud.max()
    if peak <= 0:
        return x
    start = max(0, int(np.argmax(loud > peak * 0.02)) - int(0.002 * RATE))
    return x[start:]


def _f0_near(x, m, cents):
    """The strongest partial of x within `cents` of MIDI note m -> (hz, strength)."""
    seg = x[int(0.05 * RATE):int(1.55 * RATE)].mean(axis=1)
    if len(seg) < 2048:
        seg = x.mean(axis=1)
    n = 1 << 18
    spec = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), n))
    lo, hi = (int(hz(m) * 2 ** (s * cents / 1200) * n / RATE) for s in (-1, 1))
    k = lo + int(np.argmax(spec[lo:hi + 1]))
    return k * RATE / n, float(spec[k]), float(spec.max())


def _octave(x, pc):
    """Real octave of a recording of pitch class pc: the lowest strong partial."""
    for m in range(24 + pc, 109, 12):
        _, strength, top = _f0_near(x, m, 60)
        if strength > 0.12 * top:
            return m
    return None


class Instrument:
    """Recordings of one instrument across its range. Libraries disagree about
    octave numbers and old instruments drift, so the octave and the tuning are
    measured from the sound itself and corrected."""

    def __init__(self, folder, match="", attack=0.0, release=0.25, sustain=False, tune=True, octave=None, cents=70):
        self.attack, self.release, self.sustain, self.tune = attack, release, sustain, tune
        self.zones = []
        folder = os.path.join(SAMPLES, folder)
        files = [f for f in sorted(os.listdir(folder)) if f.endswith(".wav") and re.search(match, f)]
        found = []
        for f in files:
            name = re.search(r"(?:^|_)([A-G]#?)(-?\d)(?=[_.])", f)
            if name:
                found.append((f, PC[name.group(1)], int(name.group(2))))
        assert found, "no recordings in %s matching %r" % (folder, match)
        data = [(load(os.path.join(folder, f)), pc, o) for f, pc, o in found]
        if octave is None:       # one shift for the whole set: the most common answer
            votes = [(_octave(x, pc) - pc) // 12 - 1 - o for x, pc, o in data if _octave(x, pc) is not None]
            octave = max(set(votes), key=votes.count)
        self.shift = octave
        for x, pc, o in data:
            m = 12 * (o + octave + 1) + pc
            real = 69 + 12 * np.log2(_f0_near(x, m, cents)[0] / 440.0) if tune else float(m)
            if sustain:
                x = _prompt(x)
            body = x[:RATE]
            level = np.sqrt((body ** 2).mean()) + 1e-9
            self.zones.append((m, real, x * (0.1 / level)))
        self.notes = sorted({z[0] for z in self.zones})

    @functools.lru_cache(maxsize=None)
    def _pitched(self, m, take):
        near = min(self.notes, key=lambda n: abs(n - m))
        takes = [z for z in self.zones if z[0] == near]
        _, real, x = takes[take % len(takes)]
        ratio = 2 ** ((m - real) / 12)
        if abs(ratio - 1) < 1e-4:
            return x
        return soxr.resample(x, RATE * ratio, RATE)

    def note(self, m, seconds, take=0):
        """One note held for `seconds`, then released."""
        x = self._pitched(m, take)
        n = int((seconds + self.release) * RATE)
        if self.sustain and len(x) < n + int(0.3 * RATE):
            x = _extend(x, n)
        x = x[:n].copy()
        if self.attack:
            a = min(len(x), int(self.attack * RATE))
            x[:a] *= (0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a))[:, None]
        r = min(len(x), int(self.release * RATE))
        x[-r:] *= (0.5 + 0.5 * np.cos(np.pi * np.arange(r) / r))[:, None]
        return x


def _prompt(x):
    """Bows and glasses start slowly; skip ahead to where the note really speaks."""
    loud = np.sqrt(signal.fftconvolve((x ** 2).mean(axis=1), np.ones(2205) / 2205, "same").clip(0))
    start = int(np.argmax(loud > 0.6 * np.percentile(loud, 75)))
    return x[max(0, start - int(0.03 * RATE)):]


def _extend(x, n):
    """Hold a sustained note longer: repeat its steady middle with long crossfades."""
    end = len(x) - int(0.35 * RATE)
    loud = np.sqrt(signal.fftconvolve((x ** 2).mean(axis=1), np.ones(4410) / 4410, "same").clip(0))
    good = np.nonzero(loud > 0.5 * np.median(loud[: max(end, 1)]))[0]
    end = max(min(end, int(good[-1])), RATE // 2)
    start = int(end * 0.35)
    fade = int((end - start) * 0.4)
    out = x[:end].copy()
    ramp = np.linspace(0, np.pi / 2, fade)[:, None]
    while len(out) < n + RATE // 2:
        seg = x[start:end]
        out[-fade:] = out[-fade:] * np.cos(ramp) + seg[:fade] * np.sin(ramp)
        out = np.concatenate([out, seg[fade:]])
    return out


# ---------------------------------------------------------------- effects

@functools.lru_cache(maxsize=None)
def room(seconds=1.8, dark=5000, predelay=0.012, seed=5):
    """A stereo impulse response of a warm wooden hall: noise that fades, highs first."""
    rng = np.random.default_rng(seed)
    n = int(seconds * 1.3 * RATE)
    t = np.arange(n) / RATE
    out = np.zeros((n, 2))
    for lo, hi, length in ((120, 500, 1.0), (500, 2000, 0.85), (2000, dark, 0.5)):
        sos = signal.butter(2, (lo, hi), "bandpass", fs=RATE, output="sos")
        out += signal.sosfilt(sos, rng.standard_normal((n, 2)), axis=0) * np.exp(-6.9 * t / (seconds * length))[:, None]
    out *= np.minimum(1, t / 0.015)[:, None]
    out = np.concatenate([np.zeros((int(predelay * RATE), 2)), out])
    return out / np.sqrt((out ** 2).sum(axis=0))


def reverb(x, wet, loop=False, **kw):
    """loop=True wraps the tail onto the start, so a loop has no seam."""
    ir = room(**kw)
    if not loop:
        dry = np.concatenate([x, np.zeros((len(ir), 2))])
        return dry + wet * signal.fftconvolve(dry, ir, axes=0)[: len(dry)]
    n = len(x)
    assert len(ir) <= n
    y = np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(ir, n, axis=0), n, axis=0)
    return x + wet * y


def tone_shape(x, low=None, high=None, loop=False):
    """Gentle high-pass at `low` and low-pass at `high` (Hz)."""
    if loop:
        f = np.fft.rfftfreq(len(x), 1 / RATE)
        g = np.ones_like(f)
        if low:
            g /= np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** 4)
        if high:
            g /= np.sqrt(1 + (f / high) ** 4)
        return np.fft.irfft(np.fft.rfft(x, axis=0) * g[:, None], len(x), axis=0)
    if low:
        x = signal.sosfilt(signal.butter(2, low, "highpass", fs=RATE, output="sos"), x, axis=0)
    if high:
        x = signal.sosfilt(signal.butter(2, high, fs=RATE, output="sos"), x, axis=0)
    return x


def pan(x, p):
    """p from -1 (left) to 1 (right), equal power; keeps some of the recording's own width."""
    a = (p + 1) * np.pi / 4
    mid = x.mean(axis=1, keepdims=True)
    return (0.65 * mid + 0.35 * x) * np.array([[np.cos(a), np.sin(a)]]) * np.sqrt(2)


def lufs(x):
    import pyloudnorm
    return pyloudnorm.Meter(RATE).integrated_loudness(x)


def true_peak_db(x):
    return 20 * np.log10(np.abs(soxr.resample(x, RATE, RATE * 4)).max() + 1e-9)


if __name__ == "__main__":
    if sys.argv[1:] == ["fetch"]:
        fetch()
    else:
        print(__doc__)
