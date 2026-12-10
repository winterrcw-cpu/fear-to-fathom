"""Looping beds: the night outside, wind, the house, the fire, the TV, rain, machines."""

from __future__ import annotations

import numpy as np

from dsp import (
    bandpass,
    colored,
    convolve,
    decay,
    fit,
    glottal,
    highpass,
    lowpass,
    n_of,
    pan_stereo,
    place,
    resonate,
    reverb,
    saw,
    sine,
    smooth,
    tvec,
    white,
)
from kit import exhaust_kernel, firing, sound, unit


@sound("NightAmbience", loop=True, level=-24)
def night_ambience(r):
    """Crickets all round in the grass, a breath of air, frogs way off by the pond."""
    L = 30.0
    n = n_of(L)
    t = np.arange(n) / n
    out = np.zeros((2, n))
    for c in range(2):
        bed = unit(bandpass(white(r, n), 50, 420, 2, loop=True))
        out[c] += bed * (0.75 + 0.25 * np.sin(2 * np.pi * (2 * t + 0.3 * c))) * 0.12
    for _ in range(9):
        carrier = r.uniform(3900, 5400)
        count = int(r.integers(30, 75))
        period = L / count
        syllables = int(r.integers(2, 5))
        srate = r.uniform(22, 42)
        sn = n_of(0.55 / srate)
        st = tvec(sn)
        tone = (np.sin(2 * np.pi * carrier * st) + 0.15 * np.sin(4 * np.pi * carrier * st)) * np.hanning(sn)
        chirp = np.zeros(n_of(syllables / srate) + sn)
        for s in range(syllables):
            place(chirp, tone, s / srate, 1 - 0.15 * s)
        lane = np.zeros(n)
        offset = r.uniform(0, period)
        for k in range(count):
            at = (offset + k * period + r.normal(0, period * 0.03)) % L
            place(lane, chirp, at, r.uniform(0.8, 1.0), loop=True)
        # Each cricket drops out for a while now and then.
        lane *= np.clip(smooth(r, n, 0.08) * 0.8 + r.uniform(0.2, 0.9), 0, 1)
        dist = r.uniform(0.15, 1.0)
        if dist < 0.5:
            lane = lowpass(lane, 6000, 1, loop=True)
        out += pan_stereo(lane * dist, r.uniform(-0.9, 0.9))
    for _ in range(5):
        m = n_of(r.uniform(0.3, 0.5))
        gate = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * r.uniform(14, 20) * tvec(m)))
        frog = resonate(glottal(r.uniform(180, 260), m, 1.4, 20) * gate * np.hanning(m), [(520, 200, 1), (1300, 300, 0.4)])
        for _ in range(int(r.integers(2, 5))):
            place(out, frog / (np.abs(frog).max() + 1e-9), r.uniform(0, L), 0.05, loop=True, pan=r.uniform(-0.7, 0.7))
    return reverb(out, r, rt=1.6, mix=0.18, damp=3500, loop=True)


@sound("WindAmbience", loop=True, level=-22)
def wind_ambience(r):
    """Low wind over open fields, swelling in gusts that whistle a little at the top."""
    L = 20.0
    n = n_of(L)
    t = np.arange(n) / n
    out = np.zeros((2, n))
    for c in range(2):
        ph = r.uniform(0, 2 * np.pi, 3)
        g = 0.55 + 0.22 * np.sin(2 * np.pi * t + ph[0]) + 0.14 * np.sin(6 * np.pi * t + ph[1]) + 0.09 * np.sin(14 * np.pi * t + ph[2])
        g = np.clip(g, 0.15, 1.2)
        w = white(r, n)
        low = unit(bandpass(w, 40, 380, 2, loop=True))
        mid = unit(bandpass(w, 250, 1500, 2, loop=True))
        howl = unit(resonate(white(r, n), [(520, 25, 1), (790, 35, 0.7), (1150, 50, 0.4)], loop=True))
        out[c] = low * g + mid * g**2 * 0.35 + howl * np.clip(g - 0.6, 0, None) ** 1.5 * 0.9
    return out


@sound("HouseHum", loop=True, level=-27)
def house_hum(r):
    """Room tone in an old farmhouse: the fridge, the wiring, the quiet."""
    L = 6.0
    n = n_of(L)
    tt = tvec(n)
    t = np.arange(n) / n
    hum = sum(a * np.sin(2 * np.pi * f * tt + r.uniform(0, 6)) for f, a in [(60, 0.5), (120, 0.35), (180, 0.15), (240, 0.08), (300, 0.04)])
    compressor = lowpass(saw(fit(58.5, L), n, 12), 400, 2, loop=True)
    roomtone = lowpass(colored(r, n, -4.5), 1800, 2, loop=True)
    buzz = highpass(saw(120, n, 40), 1500, 2, loop=True)
    x = unit(hum) * 0.5 * (1 + 0.03 * np.sin(2 * np.pi * t)) + unit(compressor) * 0.25 + roomtone * 0.35 + unit(buzz) * 0.03
    return x


@sound("FireCrackle", loop=True, level=-20)
def fire_crackle(r):
    """A wood fire: the low roar, crackles, pops and the odd hiss of sap."""
    L = 12.0
    n = n_of(L)
    roar = unit(bandpass(colored(r, n, -6), 50, 700, 2, loop=True))
    x = roar * np.clip(0.7 + 0.3 * smooth(r, n, 2.5), 0.2, None) * 0.35
    for _ in range(int(L * 16)):
        m = n_of(r.uniform(0.003, 0.012))
        b = highpass(white(r, m) * decay(m, r.uniform(0.0008, 0.003)), r.uniform(1200, 3000))
        place(x, b, r.uniform(0, L), r.lognormal(-1.2, 0.7), loop=True)
    for _ in range(int(L * 1.3)):
        m = n_of(0.06)
        b = bandpass(white(r, m) * decay(m, 0.006), 300, 6000) + 0.6 * lowpass(white(r, m) * decay(m, 0.015), 250)
        place(x, b, r.uniform(0, L), r.uniform(0.6, 1.4), loop=True)
    for _ in range(int(L * 0.4)):
        m = n_of(r.uniform(0.2, 0.6))
        b = bandpass(white(r, m), 2500, 8000) * np.hanning(m)
        place(x, b, r.uniform(0, L), 0.08, loop=True)
    return reverb(x, r, rt=0.6, mix=0.12, loop=True)


@sound("TVStatic", loop=True, level=-24)
def tv_static(r):
    """An old set tuned to nothing: hiss, a little mains buzz, the faint CRT whine."""
    L = 4.0
    n = n_of(L)
    tt = tvec(n)
    x = unit(bandpass(white(r, n), 180, 9000, 2, loop=True)) * (1 + 0.12 * smooth(r, n, 8))
    x += 0.15 * (np.sin(2 * np.pi * 60 * tt) + 0.5 * np.sin(2 * np.pi * 120 * tt))
    x += 0.015 * np.sin(2 * np.pi * fit(15734, L) * tt)
    return x


@sound("Rain", loop=True, level=-22)
def rain(r):
    """Light rain on a tin roof and the yard."""
    L = 10.0
    n = n_of(L)
    out = np.zeros((2, n))
    for c in range(2):
        out[c] = unit(bandpass(colored(r, n, -2), 400, 9000, 2, loop=True)) * 0.4
        drops = np.zeros(n)
        for _ in range(int(L * 260)):
            m = n_of(0.02)
            d = highpass(white(r, m) * decay(m, r.uniform(0.0008, 0.004)), 2000)
            place(drops, d, r.uniform(0, L), r.lognormal(-1.0, 0.6), loop=True)
        for _ in range(int(L * 6)):
            m = n_of(0.08)
            ping = np.sin(2 * np.pi * r.uniform(1800, 3600) * tvec(m)) * decay(m, 0.02)
            place(drops, ping, r.uniform(0, L), 0.3, loop=True)
        out[c] += drops * 0.6
    return reverb(out, r, rt=0.9, mix=0.15, loop=True)


@sound("Generator", loop=True, level=-17)
def generator(r):
    """A small petrol generator thumping away in the barn."""
    L = 4.0
    n = n_of(L)
    t = np.arange(n) / n
    p = firing(r, n, 30 * (1 + 0.02 * np.sin(4 * np.pi * t)), (1.0, 0.82), rough=0.12)
    x = convolve(p, exhaust_kernel(r, 0.05, 0.006, 55), loop=True)
    x = unit(resonate(x, [(95, 40, 1), (190, 60, 0.6), (420, 120, 0.35), (900, 300, 0.2)], floor=0.15, loop=True))
    gate = convolve(p, decay(n_of(0.012), 0.002), loop=True)
    clatter = unit(highpass(white(r, n), 2500, 2, loop=True) * gate)
    hum = unit(sine(60, n) + 0.5 * sine(120, n))
    return lowpass(x + clatter * 0.25 + hum * 0.12, 5000, 2, loop=True)


@sound("Microwave", loop=True, level=-22)
def microwave(r):
    """A microwave running: transformer hum, the fan, the turntable rumbling round."""
    L = 4.0
    n = n_of(L)
    t = np.arange(n) / n
    tt = tvec(n)
    hum = sum(a * np.sin(2 * np.pi * f * tt) for f, a in [(120, 1), (240, 0.5), (360, 0.25), (480, 0.12)])
    fan = unit(bandpass(colored(r, n, -3), 200, 3000, 2, loop=True))
    turntable = unit(lowpass(white(r, n), 120, 2, loop=True)) * (0.6 + 0.4 * np.sin(2 * np.pi * t))
    return unit(hum) * 0.6 + fan * 0.45 + turntable * 0.2


@sound("TruckIdle", loop=True, level=-17)
def truck_idle(r):
    """An old V8 pickup idling rough, out on the drive."""
    L = 4.0
    n = n_of(L)
    t = np.arange(n) / n
    pattern = (1.0, 0.7, 0.92, 0.62, 1.1, 0.74, 0.86, 0.66)
    p = firing(r, n, 45 * (1 + 0.03 * np.sin(4 * np.pi * t)), pattern, rough=0.1)
    x = convolve(p, exhaust_kernel(r, 0.07, 0.01, 42), loop=True)
    x = unit(resonate(x, [(45, 15, 1), (90, 30, 0.8), (180, 60, 0.5), (350, 120, 0.3)], floor=0.1, loop=True))
    gate = convolve(p, decay(n_of(0.01), 0.002), loop=True)
    ticks = unit(bandpass(white(r, n), 1500, 6000, 2, loop=True) * gate)
    return lowpass(x + ticks * 0.08, 1800, 2, loop=True)


@sound("CarEngine", loop=True, level=-18)
def car_engine(r):
    """Inside a moving car: engine drone, road roar, tyre hiss and the seams in the road."""
    L = 8.0
    n = n_of(L)
    t = np.arange(n) / n
    p = firing(r, n, 75 * (1 + 0.01 * np.sin(2 * np.pi * t)), (1.0, 0.95, 1.02, 0.97), rough=0.05)
    eng = convolve(p, exhaust_kernel(r, 0.03, 0.004, 75), loop=True)
    eng = unit(lowpass(resonate(eng, [(75, 25, 1), (150, 40, 0.7), (300, 80, 0.4)], floor=0.1, loop=True), 600, 2, loop=True))
    out = np.zeros((2, n))
    for c in range(2):
        road = unit(lowpass(colored(r, n, -6), 500, 2, loop=True))
        hiss = unit(bandpass(white(r, n), 800, 2500, 2, loop=True))
        out[c] = eng * 0.6 + road * 0.55 + hiss * 0.06
    # A seam in the road every two seconds: front wheels, then back.
    for k in range(4):
        for axle, delay in ((0, 0.0), (1, 0.11)):
            m = n_of(0.12)
            thump = lowpass(white(r, m) * decay(m, 0.02), 300) + 0.6 * np.sin(2 * np.pi * 65 * tvec(m)) * decay(m, 0.03)
            place(out, thump, k * 2.0 + 0.7 + delay, 0.8 if axle == 0 else 0.6, loop=True, pan=0.0)
    return out


__all__: list[str] = []
