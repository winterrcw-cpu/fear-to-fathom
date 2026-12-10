"""Score: the heartbeat, the stinger, the dread drone, the chase, and the song on the car radio.

All of it is original. Loops are built bar-exact so they repeat without a seam."""

from __future__ import annotations

import numpy as np

from dsp import (
    SR,
    bandpass,
    colored,
    curve,
    decay,
    drive,
    fit,
    highpass,
    lowpass,
    midi,
    n_of,
    place,
    resonate,
    reverb,
    saw,
    smooth,
    tvec,
    white,
)
from kit import sound, unit


def pluck(r: np.random.Generator, f: float, dur: float, keep: float = 0.996, bright: float = 3000.0) -> np.ndarray:
    """A plucked string (Karplus-Strong), computed a period at a time."""
    period = max(2, int(round(SR / f - 0.5)))
    n = n_of(dur)
    y = np.zeros(n + period + 1)
    y[1 : period + 1] = lowpass(r.uniform(-1, 1, period), bright)
    i = period + 1
    while i < len(y):
        j = min(i + period, len(y))
        y[i:j] = keep * 0.5 * (y[i - period : j - period] + y[i - period - 1 : j - period - 1])
        i = j
    return y[1 : n + 1]


def legato(notes, n: int, glide: float = 0.06, vibrato: float = 0.006, attack: float = 0.04):
    """Frequency and amplitude curves for a sliding melody [(midi, start s, length s)]."""
    f = np.full(n, midi(notes[0][0]))
    amp = np.zeros(n)
    last = None
    for note, at, d in notes:
        i0, i1 = n_of(at), min(n, n_of(at + d))
        hz = midi(note)
        seg = np.full(i1 - i0, hz)
        if last is not None:
            g = min(n_of(glide), len(seg))
            seg[:g] = np.linspace(last, hz, g)
        k = np.arange(len(seg))
        seg *= 1 + vibrato * np.sin(2 * np.pi * 5 * k / SR) * np.clip((k - n_of(0.15)) / SR * 4, 0, 1)
        f[i0:i1] = seg
        amp[i0:i1] = curve(i1 - i0, [(0, 0.1), (attack, 1), (max(attack + 0.01, d - 0.05), 0.75), (d, 0.2)])
        last = hz
    return f, lowpass(amp, 40)


@sound("Heartbeat", loop=True, level=-14)
def heartbeat(r):
    """A heart pounding in your ears, fast."""
    beat = 0.75
    L = beat * 4
    n = n_of(L)
    out = np.zeros(n)
    for k in range(4):
        for offset, base, tau, g in ((0.0, 45, 0.07, 1.0), (0.17, 60, 0.05, 0.7)):
            m = n_of(0.3)
            t = tvec(m)
            f = base + 20 * np.exp(-t / 0.02)
            thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * decay(m, tau, 0.004)
            thump += 0.4 * lowpass(white(r, m) * decay(m, 0.03), 120)
            place(out, thump, k * beat + offset, g * r.uniform(0.92, 1.0), loop=True)
    # A little saturation so it still reads on laptop and phone speakers.
    return lowpass(drive(out / np.abs(out).max(), 2.2), 500, 2, loop=True)


@sound("Stinger")
def stinger(r):
    """The scare hit: a low slam under a screech of strings, ringing off into the dark."""
    n = n_of(3.5)
    t = tvec(n)
    boom = np.sin(2 * np.pi * np.cumsum(35 + 35 * np.exp(-t / 0.15)) / SR) * decay(n, 0.6, 0.003)
    boom += lowpass(white(r, n) * decay(n, 0.08), 400) * 0.8
    boom += bandpass(white(r, n) * decay(n, 0.03), 1000, 5000) * 0.4
    out = np.zeros((2, n))
    for c in range(2):
        strings = np.zeros(n)
        for f in (1046.5, 1108.7, 1480.0, 1568.0, 2217.5):
            fv = f * r.uniform(0.997, 1.003) * (1 + 0.01 * np.sin(2 * np.pi * 7 * t + r.uniform(0, 6)))
            strings += saw(fv, n, 8)
        strings += 0.3 * highpass(white(r, n), 3000)
        strings *= curve(n, [(0, 0), (0.01, 1), (0.4, 0.6), (3.5, 0)]) * np.exp(-t / 1.2)
        low = (saw(65.4, n, 20) + saw(69.3, n, 20)) * np.exp(-t / 0.9)
        out[c] = unit(boom) * 0.9 + unit(lowpass(strings, 9000)) * 0.35 + unit(lowpass(low, 600)) * 0.3
    return reverb(out, r, rt=3.0, mix=0.35, damp=4000)


@sound("DreadDrone", loop=True, level=-20)
def dread_drone(r):
    """A dark bed of sound under the worst parts of the night."""
    L = 24.0
    n = n_of(L)
    t = np.arange(n) / n
    tt = tvec(n)
    out = np.zeros((2, n))
    for c in range(2):
        sub = np.sin(2 * np.pi * fit(36.7, L) * tt) + 0.6 * np.sin(2 * np.pi * fit(55.0, L) * tt)
        pad = np.zeros(n)
        for f in (73.4, 110.0, 155.6):
            for d in (-0.17, 0.0, 0.21):
                pad += saw(fit(f + d + c * 0.05, L), n, 24, r.uniform(0, 6))
        lfo = 0.5 + 0.5 * np.sin(2 * np.pi * 2 * t + c)
        pad = lowpass(pad, 300, 2, loop=True) * (1 - lfo) + lowpass(pad, 900, 2, loop=True) * lfo
        air = unit(bandpass(colored(r, n, -3), 200, 1200, 2, loop=True)) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * t + c * 2))
        out[c] = unit(sub) * 0.6 + unit(pad) * 0.5 + air * 0.12
    # Once a loop, something metal groans a long way off.
    m = n_of(4.0)
    groan = resonate(white(r, m), [(173, 3, 1.0), (412, 4, 0.8), (689, 5, 0.6), (1043, 6, 0.4)])
    groan *= curve(m, [(0, 0), (1.5, 1), (2.5, 0.8), (4.0, 0)])
    place(out, unit(groan) * 0.25, 14.0, loop=True, pan=0.3)
    return reverb(out, r, rt=4.0, mix=0.4, damp=2500, loop=True)


@sound("ChaseMusic", loop=True, level=-15)
def chase_music(r):
    """Run. Low pounding strings and drums at 150 bpm, high strings shrieking over the top."""
    step = 0.1  # a sixteenth at 150 bpm
    L = step * 128  # eight bars
    n = n_of(L)
    t = np.arange(n) / n
    tt = tvec(n)
    out = np.zeros((2, n))
    roots = (38, 38, 34, 34, 31, 31, 33, 33)
    accents = (1.0, 0.45, 0.65, 0.45)
    for s in range(128):
        bar, pos = divmod(s, 16)
        note = roots[bar] + (12 if pos in (6, 14) else 0)
        m = n_of(0.25)
        b = lowpass(saw(midi(note), m, 30) * decay(m, 0.07, 0.002), 1100)
        place(out, b, s * step, accents[pos % 4] * 0.5, loop=True, pan=0.0)
        if pos % 2 == 0:
            hat = highpass(white(r, n_of(0.05)) * decay(n_of(0.05), 0.015), 7000)
            place(out, hat, s * step, 0.08 if pos % 4 == 0 else 0.14, loop=True, pan=0.4)
    for bar in range(8):
        for pos, g in zip((0, 3, 6, 8, 11, 14), (1.0, 0.6, 0.8, 0.9, 0.6, 0.7)):
            m = n_of(0.6)
            mt = tvec(m)
            drum = np.sin(2 * np.pi * np.cumsum(50 + 45 * np.exp(-mt / 0.03)) / SR) * decay(m, 0.25, 0.002)
            drum += lowpass(white(r, m) * decay(m, 0.02), 500) * 0.5
            place(out, drum, (bar * 16 + pos) * step, g * 0.9, loop=True, pan=0.0)
        for pos in (4, 12):
            m = n_of(0.2)
            rim = bandpass(white(r, m) * decay(m, 0.06), 1500, 7000) + 0.5 * np.sin(2 * np.pi * 200 * tvec(m)) * decay(m, 0.03)
            place(out, rim, (bar * 16 + pos) * step, 0.35, loop=True, pan=-0.2)
    tremolo = 0.4 + 0.6 * (0.5 + 0.5 * np.sin(2 * np.pi * 128 * t))
    swell = curve(n, [(0, 0.25), (L * 0.5, 0.3), (L * 0.95, 0.65), (L, 0.25)])
    for c in range(2):
        strings = np.zeros(n)
        for f in (587.3, 622.3, 880.0):
            vib = 1 + 0.008 * np.sin(2 * np.pi * fit(6, L) * tt + r.uniform(0, 6))
            strings += saw(fit(f * (1 + (c - 0.5) * 0.003), L) * vib, n, 10, r.uniform(0, 6))
        out[c] += unit(lowpass(strings, 6000, 2, loop=True)) * tremolo * swell * 0.22
    riser = highpass(white(r, n_of(1.6)), 3000) * curve(n_of(1.6), [(0, 0), (1.55, 1), (1.6, 0)]) ** 2
    place(out, np.stack([riser, riser]) * 0.12, L - 1.6, loop=True)
    crash = highpass(white(r, n_of(1.5)) * decay(n_of(1.5), 0.5), 3000) * 0.25
    crash += np.sin(2 * np.pi * 40 * tvec(n_of(1.5))) * decay(n_of(1.5), 0.5) * 0.6
    place(out, np.stack([crash, crash]), 0.0, loop=True)
    return reverb(out, r, rt=1.4, mix=0.2, loop=True)


@sound("CarRadio", loop=True, level=-17)
def car_radio(r):
    """A slow country song on a crackly AM station: guitar, bass, brushes and a steel-guitar line."""
    beat = 60 / 90
    bar = beat * 4
    L = bar * 8
    n = n_of(L)
    t = np.arange(n) / n
    chords = [
        (43, (59, 62, 67)),  # G
        (48, (60, 64, 67)),  # C
        (43, (59, 62, 67)),  # G
        (50, (62, 66, 69)),  # D
        (40, (64, 67, 71)),  # Em
        (48, (60, 64, 67)),  # C
        (50, (62, 66, 69)),  # D
        (43, (59, 62, 67)),  # G
    ]
    band = np.zeros(n)
    for b, (root, strum) in enumerate(chords):
        at = b * bar
        place(band, pluck(r, midi(root), 1.6, 0.997, 1500), at, 0.9, loop=True)
        place(band, pluck(r, midi(root + 7), 1.6, 0.997, 1500), at + 2 * beat, 0.75, loop=True)
        for hit in (1, 3):
            for k, note in enumerate(strum):
                place(band, pluck(r, midi(note), 1.0, 0.994, 3500), at + hit * beat + k * 0.012, 0.35, loop=True)
            m = n_of(0.18)
            brush = bandpass(white(r, m), 2000, 7000) * curve(m, [(0, 0), (0.03, 1), (0.18, 0)])
            place(band, brush, at + hit * beat, 0.12, loop=True)
    melody = [
        (71, 0, 2), (74, 2, 2), (76, 4, 2), (74, 6, 1), (72, 7, 1), (71, 8, 3), (67, 11, 1), (69, 12, 4),
        (67, 16, 2), (71, 18, 2), (72, 20, 2), (76, 22, 1), (74, 23, 1), (72, 24, 1), (71, 25, 1), (69, 26, 1), (66, 27, 1), (67, 28, 4),
    ]
    notes = [(m, s * beat, d * beat) for m, s, d in melody]
    f, amp = legato(notes, n)
    ph = 2 * np.pi * np.cumsum(f) / SR
    steel = (np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph)) * amp
    mix = unit(band) * 0.6 + unit(steel) * 0.35
    radio = drive(bandpass(mix, 280, 3800, 3, loop=True), 1.8)
    hiss = unit(bandpass(colored(r, n, -3), 300, 5000, 2, loop=True)) * 0.03
    pops = np.zeros(n)
    for _ in range(int(L * 3)):
        m = n_of(0.003)
        place(pops, white(r, m), r.uniform(0, L), r.uniform(0.2, 0.8), loop=True)
    warble = 1 + 0.04 * np.sin(2 * np.pi * 2 * t) + 0.02 * smooth(r, n, 0.5)
    return unit(radio) * warble + hiss + pops * 0.15


__all__: list[str] = []
