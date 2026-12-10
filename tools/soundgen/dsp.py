"""A small DSP toolkit for the sound recipes. numpy only, everything offline.

Signals are float arrays at SR: shape (n,) for mono, (2, n) for stereo.

Filtering is done in the frequency domain. That is circular, which suits loops: a looped
sound built only from circular operations (FFT filters, events placed modulo the length,
modulations with a whole number of cycles) wraps round with no seam at all. One-shots pass
loop=False, and are zero-padded first so nothing wraps.
"""

from __future__ import annotations

import numpy as np

SR = 44100


def n_of(seconds: float) -> int:
    return int(round(seconds * SR))


def tvec(n: int) -> np.ndarray:
    return np.arange(n) / SR


def midi(note: float) -> float:
    return 440.0 * 2 ** ((note - 69) / 12)


def fit(freq: float, length: float) -> float:
    """The nearest frequency with a whole number of cycles in `length` seconds (for loops)."""
    return max(1, round(freq * length)) / length


def rms(x: np.ndarray) -> float:
    return float(np.sqrt(np.mean(np.square(x)) + 1e-12))


# Noise -------------------------------------------------------------------------------------


def white(r: np.random.Generator, n: int) -> np.ndarray:
    return r.standard_normal(n)


def colored(r: np.random.Generator, n: int, slope_db: float) -> np.ndarray:
    """Noise with a spectral slope in dB per octave (-3 pink, -6 brown), unit RMS. Circular."""
    x = shape(white(r, n), tilt(slope_db), loop=True)
    return x / rms(x)


def smooth(r: np.random.Generator, n: int, rate: float) -> np.ndarray:
    """A slow random control signal, unit RMS, wandering at about `rate` Hz. Circular."""
    x = shape(white(r, n), lowpass_gain(rate, 4), loop=True)
    return x / rms(x)


# Frequency-domain filters -------------------------------------------------------------------


def _freqs(n: int) -> np.ndarray:
    return np.fft.rfftfreq(n, 1 / SR)


def shape(x: np.ndarray, gain, loop: bool = False) -> np.ndarray:
    """Applies a magnitude response gain(f) (zero phase)."""
    if x.ndim == 2:
        return np.stack([shape(c, gain, loop) for c in x])
    n = len(x)
    pad = 0 if loop else max(2048, n // 8)
    if pad:
        x = np.concatenate([np.zeros(pad), x, np.zeros(pad)])
    y = np.fft.irfft(np.fft.rfft(x) * gain(_freqs(len(x))), len(x))
    return y[pad : pad + n] if pad else y


def lowpass_gain(fc: float, order: int = 2):
    return lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order))


def highpass_gain(fc: float, order: int = 2):
    return lambda f: 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-6)) ** (2 * order))


def tilt(slope_db: float, ref: float = 1000.0):
    return lambda f: (np.maximum(f, 20.0) / ref) ** (slope_db / 6.0206)


def peaks_gain(peaks, floor: float = 0.0):
    """Resonances [(centre Hz, bandwidth Hz, amplitude)], like a formant filter."""

    def g(f):
        f = np.maximum(f, 1e-3)
        out = np.full_like(f, floor)
        for fc, bw, a in peaks:
            q = fc / bw
            out += a / np.sqrt(1 + q * q * (f / fc - fc / f) ** 2)
        return out

    return g


def lowpass(x, fc, order=2, loop=False):
    return shape(x, lowpass_gain(fc, order), loop)


def highpass(x, fc, order=2, loop=False):
    return shape(x, highpass_gain(fc, order), loop)


def bandpass(x, lo, hi, order=2, loop=False):
    lp, hp = lowpass_gain(hi, order), highpass_gain(lo, order)
    return shape(x, lambda f: lp(f) * hp(f), loop)


def resonate(x, peaks, floor=0.0, loop=False):
    return shape(x, peaks_gain(peaks, floor), loop)


def convolve(x: np.ndarray, h: np.ndarray, loop: bool = False) -> np.ndarray:
    if x.ndim == 2:
        return np.stack([convolve(c, h, loop) for c in x])
    if loop:
        n = len(x)
        folded = np.zeros(n)
        for i in range(0, len(h), n):
            seg = h[i : i + n]
            folded[: len(seg)] += seg
        return np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(folded), n)
    m = len(x) + len(h) - 1
    nfft = 1 << (m - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(h, nfft), nfft)[:m]


# Oscillators ---------------------------------------------------------------------------------


def as_curve(v, n: int) -> np.ndarray:
    return np.full(n, float(v)) if np.isscalar(v) else np.asarray(v, dtype=float)


def phase(freq, n: int) -> np.ndarray:
    return 2 * np.pi * np.cumsum(as_curve(freq, n)) / SR


def additive(freq, n: int, amp, harmonics: int = 40, ph0: float = 0.0) -> np.ndarray:
    """Sum of harmonics k = 1.. with amplitude amp(k), dropping any above Nyquist."""
    f = as_curve(freq, n)
    ph = phase(f, n) + ph0
    top = float(np.max(f))
    out = np.zeros(n)
    for k in range(1, harmonics + 1):
        if k * top > SR * 0.45:
            break
        out += amp(k) * np.sin(k * ph)
    return out


def sine(freq, n, ph0=0.0):
    return np.sin(phase(freq, n) + ph0)


def saw(freq, n, harmonics=40, ph0=0.0):
    return additive(freq, n, lambda k: 1 / k, harmonics, ph0) * 0.6


def square(freq, n, harmonics=40):
    return additive(freq, n, lambda k: (1 / k) if k % 2 else 0.0, harmonics) * 0.8


def glottal(freq, n, tilt_power=1.3, harmonics=70):
    """A voice-like buzz: every harmonic, rolling off by k^-tilt."""
    return additive(freq, n, lambda k: k ** -tilt_power, harmonics)


# Envelopes and contours ----------------------------------------------------------------------


def curve(n: int, points) -> np.ndarray:
    """Piecewise-linear curve through [(seconds, value), ...]."""
    ts, vs = zip(*points)
    return np.interp(tvec(n), ts, vs)


def decay(n: int, tau: float, attack: float = 0.001) -> np.ndarray:
    t = tvec(n)
    e = np.exp(-t / tau)
    a = n_of(attack)
    if a > 1:
        e[:a] *= np.linspace(0, 1, a)
    return e


def fade(x: np.ndarray, fin: float = 0.003, fout: float = 0.02) -> np.ndarray:
    x = x.copy()
    a, b = n_of(fin), n_of(fout)
    if a:
        x[..., :a] *= np.linspace(0, 1, a)
    if b:
        x[..., -b:] *= np.linspace(1, 0, b)
    return x


# Modal (struck-object) synthesis --------------------------------------------------------------


def modes(n: int, specs, r: np.random.Generator | None = None) -> np.ndarray:
    """Damped sinusoids [(freq, tau, amp)]: wood, metal, glass and bells are all made of these."""
    t = tvec(n)
    out = np.zeros(n)
    for f, tau, a in specs:
        if f >= SR * 0.45:
            continue
        ph = r.uniform(0, 2 * np.pi) if r is not None else 0.0
        out += a * np.exp(-t / tau) * np.sin(2 * np.pi * f * t + ph)
    # Let anything still ringing at the end die away instead of clicking off.
    tail = min(n_of(0.15), n // 3)
    if tail > 1:
        out[-tail:] *= np.linspace(1, 0, tail) ** 2
    return out


def click(r: np.random.Generator, n: int, lo=800, hi=6000, tau=0.0015) -> np.ndarray:
    return bandpass(white(r, n) * decay(n, tau), lo, hi)


# Mixing --------------------------------------------------------------------------------------


def place(dst: np.ndarray, src: np.ndarray, at: float, gain: float = 1.0, loop: bool = False, pan: float | None = None):
    """Adds src into dst starting at `at` seconds. With loop=True it wraps round the end."""
    if dst.ndim == 2 and src.ndim == 1:
        p = 0.0 if pan is None else pan
        angle = (p + 1) * np.pi / 4
        place(dst[0], src, at, gain * np.cos(angle), loop)
        place(dst[1], src, at, gain * np.sin(angle), loop)
        return
    n = dst.shape[-1]
    i = n_of(at)
    m = src.shape[-1]
    if loop:
        idx = (np.arange(m) + i) % n
        if dst.ndim == 1:
            np.add.at(dst, idx, src * gain)
        else:
            for c in range(dst.shape[0]):
                np.add.at(dst[c], idx, src[c] * gain)
        return
    if i >= n:
        return
    end = min(n, i + m)
    dst[..., i:end] += src[..., : end - i] * gain


def impulses(n: int, times, amps=None) -> np.ndarray:
    out = np.zeros(n)
    for k, t in enumerate(times):
        i = n_of(t) % n
        out[i] += 1.0 if amps is None else amps[k]
    return out


def pulse_train(r: np.random.Generator, rate, n: int, jitter: float = 0.0, amp_jitter: float = 0.0) -> np.ndarray:
    """Impulses at a varying rate (Hz per sample): the stick-slip behind creaks and squeaks."""
    f = as_curve(rate, n) * (1 + jitter * smooth(r, n, 40)) if jitter else as_curve(rate, n)
    # Starting half a cycle in keeps every hit off the loop boundary.
    ph = 0.5 + np.cumsum(np.maximum(f, 0)) / SR
    hits = np.nonzero(np.diff(np.floor(ph)) > 0)[0] + 1
    out = np.zeros(n)
    out[hits] = 1 + amp_jitter * r.standard_normal(len(hits))
    return out


def pan_stereo(x: np.ndarray, pan: float) -> np.ndarray:
    angle = (pan + 1) * np.pi / 4
    return np.stack([x * np.cos(angle), x * np.sin(angle)])


def reverb(
    x: np.ndarray,
    r: np.random.Generator,
    rt: float = 1.2,
    mix: float = 0.25,
    damp: float = 5000.0,
    predelay: float = 0.012,
    loop: bool = False,
) -> np.ndarray:
    """Convolution with a decaying-noise impulse response; the tail darkens as it decays."""

    def ir() -> np.ndarray:
        m = n_of(rt * 1.1)
        t = tvec(m)
        h = r.standard_normal(m) * 10 ** (-3 * t / rt)
        dark = lowpass(h, damp, 1, loop=True)
        w = np.clip(t / (rt * 0.5), 0, 1)
        h = h * (1 - w) * 0.5 + dark * (0.5 + 0.5 * w)
        h[: n_of(predelay)] = 0
        return h / np.sqrt(np.sum(h * h))

    if x.ndim == 2:
        wet = np.stack([convolve(c, ir(), loop) for c in x])
    else:
        wet = convolve(x, ir(), loop)
    if not loop:
        x = np.concatenate([x, np.zeros(x.shape[:-1] + (wet.shape[-1] - x.shape[-1],))], axis=-1)
    return x + wet * mix


def drive(x: np.ndarray, amount: float) -> np.ndarray:
    """Soft saturation, gain-compensated."""
    return np.tanh(x * amount) / np.tanh(amount)


def finish(x: np.ndarray, loop: bool, level: float | None = None, peak: float | None = None) -> np.ndarray:
    """Trims, fades and normalizes. One-shots go to a peak; loops to an RMS `level` (dBFS).

    Peaks stay well under full scale: the encoder overshoots a little on dense material."""
    x = highpass(np.nan_to_num(x), 22, 2, loop)  # no DC, no subsonic rumble
    if not loop:
        mono = np.abs(x).max(axis=0) if x.ndim == 2 else np.abs(x)
        top = mono.max() + 1e-12
        live = np.nonzero(mono > top * 10 ** (-62 / 20))[0]
        if len(live):
            x = x[..., : live[-1] + 1]
        x = fade(x, 0.001, min(0.03, x.shape[-1] / SR * 0.2))
        return x * ((peak or 0.8) / (np.abs(x).max() + 1e-12))
    target = 10 ** ((level if level is not None else -18) / 20)
    x = x * (target / rms(x))
    ceiling = peak or 0.8
    top = np.abs(x).max()
    if top > ceiling:
        x = x * (ceiling / top)
    return x
