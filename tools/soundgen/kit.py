"""Building blocks the recipes share: voices, creaks, knocks, bells, engines, distance."""

from __future__ import annotations

import numpy as np

from dsp import (
    SR,
    additive,
    as_curve,
    bandpass,
    click,
    convolve,
    decay,
    glottal,
    lowpass,
    modes,
    n_of,
    pulse_train,
    resonate,
    reverb,
    rms,
    smooth,
    tvec,
    white,
)

REGISTRY: dict[str, dict] = {}


def sound(name: str, loop: bool = False, level: float | None = None, peak: float | None = None):
    """Registers a recipe. Loops are normalized to an RMS `level` in dBFS (default -18).

    `peak` lowers a one-shot that would be loud for its size: pure tones and beeps carry far
    more energy than a knock at the same peak."""

    def deco(fn):
        REGISTRY[name] = {"fn": fn, "loop": loop, "level": level, "peak": peak, "about": (fn.__doc__ or "").strip()}
        return fn

    return deco


def unit(x: np.ndarray) -> np.ndarray:
    return x / rms(x)


# Voices --------------------------------------------------------------------------------------


def voice(
    r: np.random.Generator,
    n: int,
    f0,
    keys,
    jitter: float = 0.02,
    shimmer: float = 0.06,
    breath: float = 0.08,
    tilt_power: float = 1.3,
    rough: float = 0.0,
) -> np.ndarray:
    """A buzz through formants that move between keyframes [(seconds, [(fc, bw, amp)])].

    rough adds a subharmonic growl (pigs, crows)."""
    f = as_curve(f0, n) * (1 + jitter * smooth(r, n, 25))
    src = glottal(f, n, tilt_power) * (1 + shimmer * smooth(r, n, 35))
    if rough:
        src = src + rough * glottal(f * 0.5, n, tilt_power + 0.2, 50) * (0.6 + 0.4 * smooth(r, n, 14))
    src = src + breath * white(r, n) * rms(src)
    if len(keys) == 1:
        return resonate(src, keys[0][1])
    t = tvec(n)
    times = [k[0] for k in keys]
    out = np.zeros(n)
    for i, (_, spec) in enumerate(keys):
        weight = np.interp(t, times, [1.0 if j == i else 0.0 for j in range(len(keys))])
        out += weight * resonate(src, spec)
    return out


# Friction ------------------------------------------------------------------------------------


def stick_slip(r, n, rate, peaks, jitter=0.12, amp_jitter=0.35) -> np.ndarray:
    """Hinges, floorboards and lantern bails: a train of tiny slips ringing the resonances."""
    p = pulse_train(r, rate, n, jitter, amp_jitter)
    k = decay(n_of(0.004), 0.0005)
    return resonate(convolve(p, k)[:n], peaks, floor=0.03)


# Struck things -------------------------------------------------------------------------------

WOOD = [(170, 0.05, 1.0), (395, 0.035, 0.7), (720, 0.025, 0.45), (1150, 0.018, 0.3), (1900, 0.012, 0.2), (2900, 0.008, 0.12)]
METAL = [(900, 0.015, 0.5), (1800, 0.012, 1.0), (2900, 0.009, 0.8), (4300, 0.006, 0.6), (6100, 0.004, 0.4)]


def wood_hit(r, dur=0.4, pitch=1.0, tau=1.0, bright=1.0, thump=0.4) -> np.ndarray:
    n = n_of(dur)
    specs = [(f * pitch * r.uniform(0.97, 1.03), t * tau, a * bright**i) for i, (f, t, a) in enumerate(WOOD)]
    x = modes(n, specs, r)
    x += 0.5 * bright * click(r, n, 600, 5000, 0.0012)
    x += thump * lowpass(white(r, n) * decay(n, 0.012), 400)
    return x


def metal_click(r, dur=0.12, pitch=1.0, tau=1.0) -> np.ndarray:
    n = n_of(dur)
    specs = [(f * pitch * r.uniform(0.95, 1.05), t * tau, a) for f, t, a in METAL]
    return modes(n, specs, r) + 0.4 * click(r, n, 2000, 9000, 0.0008)


def bell(r, f, dur, ratios, amps, taus) -> np.ndarray:
    n = n_of(dur)
    return modes(n, [(f * q, t, a) for q, a, t in zip(ratios, amps, taus)], r)


# Engines -------------------------------------------------------------------------------------


def firing(r, n, rate, pattern=(1.0,), rough=0.1) -> np.ndarray:
    """One impulse per cylinder firing. A loop gets a whole number of them if rate*length is whole."""
    f = as_curve(rate, n)
    ph = 0.5 + np.cumsum(f) / SR
    idx = np.nonzero(np.diff(np.floor(ph)) > 0)[0] + 1
    amps = np.array([pattern[k % len(pattern)] for k in range(len(idx))])
    amps = amps * (1 + rough * r.standard_normal(len(idx)))
    out = np.zeros(n)
    out[idx] = amps
    return out


def exhaust_kernel(r, length=0.05, tau=0.006, body_hz=55.0) -> np.ndarray:
    k = n_of(length)
    return lowpass(white(r, k) * decay(k, tau), 1500) + 0.8 * np.sin(2 * np.pi * body_hz * tvec(k)) * decay(k, tau * 2)


# Space ---------------------------------------------------------------------------------------


def far(x, r, cutoff=2500.0, rt=2.2, mix=0.4, loop=False) -> np.ndarray:
    """Something across the fields: duller, with more of the open air around it."""
    return reverb(lowpass(x, cutoff, 2, loop), r, rt=rt, mix=mix, damp=cutoff * 0.8, predelay=0.03, loop=loop)


def room(x, r, rt=0.7, mix=0.22, loop=False) -> np.ndarray:
    return reverb(x, r, rt=rt, mix=mix, damp=4500, predelay=0.008, loop=loop)


def tone_partials(freq, n, partials) -> np.ndarray:
    """A steady tone from [(harmonic number, amplitude)]."""
    table = dict(partials)
    return additive(freq, n, lambda k: table.get(k, 0.0), max(table))


def burst(r, dur, lo, hi, tau) -> np.ndarray:
    n = n_of(dur)
    return bandpass(white(r, n) * decay(n, tau), lo, hi)


def grains(r, dur, count, lo, hi, length=(0.003, 0.03), density=None) -> np.ndarray:
    """Lots of tiny noise grains: cloth, gravel, kibble, scratching."""
    n = n_of(dur)
    out = np.zeros(n)
    for _ in range(count):
        m = n_of(r.uniform(*length))
        g = white(r, m) * np.hanning(m)
        at = r.uniform(0, dur) if density is None else density(r)
        i = n_of(at)
        if i + m < n:
            out[i : i + m] += g * r.lognormal(0, 0.5)
    return bandpass(out, lo, hi)


__all__ = [
    "REGISTRY",
    "sound",
    "unit",
    "voice",
    "stick_slip",
    "wood_hit",
    "metal_click",
    "bell",
    "firing",
    "exhaust_kernel",
    "far",
    "room",
    "tone_partials",
    "burst",
    "grains",
]
