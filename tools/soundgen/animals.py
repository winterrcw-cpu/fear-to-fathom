"""Farm animals and the wildlife round the farm, built from a buzzing source and formants."""

from __future__ import annotations

import numpy as np

from dsp import SR, bandpass, curve, highpass, lowpass, n_of, place, resonate, smooth, tvec, white
from kit import far, sound, unit, voice

# Formant sets: (centre Hz, bandwidth Hz, amplitude).
MM = [(260, 80, 1.0), (1000, 200, 0.08), (2200, 300, 0.03)]
OO = [(330, 90, 1.0), (780, 120, 0.5), (2300, 300, 0.08)]
OH = [(450, 100, 1.0), (850, 130, 0.6), (2400, 300, 0.1)]
AA = [(800, 150, 1.0), (1250, 170, 0.7), (2600, 300, 0.25)]
EE = [(500, 150, 1.0), (1900, 250, 0.7), (2900, 300, 0.35)]
NASAL = [(400, 120, 1.0), (1200, 200, 0.5), (2400, 300, 0.2)]
HEN = [(900, 250, 1.0), (2100, 350, 0.5), (3300, 400, 0.2)]


def outdoors(x, r, mix=0.15):
    return far(x, r, cutoff=7000, rt=1.4, mix=mix)


@sound("Moo")
def moo(r):
    """A cow lowing across the pasture."""
    n = n_of(2.1)
    f0 = curve(n, [(0, 88), (0.35, 118), (1.2, 112), (1.8, 92), (2.1, 78)])
    x = voice(r, n, f0, [(0.0, MM), (0.35, OO), (1.3, OH), (2.1, OO)], jitter=0.02, breath=0.08, tilt_power=1.0)
    x *= curve(n, [(0, 0), (0.3, 1), (1.5, 0.9), (2.05, 0)])
    return outdoors(x, r)


@sound("Whinny")
def whinny(r):
    """A horse's whinny, quavering down, ending in a snort."""
    n = n_of(1.9)
    trill = curve(n, [(0, 12), (1.5, 8)])
    wob = np.sin(2 * np.pi * np.cumsum(trill) / SR)
    f0 = curve(n, [(0, 700), (0.15, 1050), (0.9, 800), (1.4, 560), (1.6, 420)]) * (1 + 0.1 * wob)
    x = voice(r, n, f0, [(0, EE)], jitter=0.02, breath=0.15, tilt_power=1.6)
    x *= curve(n, [(0, 0), (0.05, 1), (1.3, 0.8), (1.6, 0), (1.9, 0)]) * (0.75 + 0.25 * wob)
    m = n_of(0.35)
    snort = bandpass(white(r, m), 200, 2500) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 30 * tvec(m)))) * np.hanning(m)
    place(x, unit(snort) * 0.25 * np.abs(x).max(), 1.52)
    return outdoors(x, r)


@sound("PigGrunt")
def pig_grunt(r):
    """A pig grunting as it roots about."""
    out = np.zeros(n_of(1.0))
    for at, dur in ((0.0, 0.18), (0.28, 0.16), (0.55, 0.24)):
        m = n_of(dur)
        f0 = curve(m, [(0, 95), (dur * 0.4, 135 * r.uniform(0.9, 1.1)), (dur, 100)])
        g = voice(r, m, f0, [(0, NASAL)], jitter=0.08, breath=0.3, tilt_power=0.9, rough=0.6)
        g *= curve(m, [(0, 0), (0.02, 1), (dur * 0.7, 0.7), (dur, 0)])
        place(out, g, at, r.uniform(0.8, 1.0))
    return outdoors(out, r, 0.1)


@sound("Bleat")
def bleat(r):
    """A sheep's tremulous baa."""
    n = n_of(1.15)
    wob = np.sin(2 * np.pi * 6.5 * tvec(n))
    f0 = curve(n, [(0, 300), (0.15, 340), (0.8, 320), (1.15, 280)]) * (1 + 0.06 * wob)
    x = voice(r, n, f0, [(0, MM), (0.12, AA), (1.15, [(700, 150, 1), (1150, 170, 0.6), (2500, 300, 0.2)])], jitter=0.03, breath=0.12)
    x *= curve(n, [(0, 0), (0.1, 1), (0.85, 0.8), (1.1, 0)]) * (0.6 + 0.4 * wob)
    return outdoors(x, r)


def _cluck(r, dur, f_start, f_end, f_mid=None):
    m = n_of(dur)
    pts = [(0, f_start), (dur, f_end)] if f_mid is None else [(0, f_start), (dur * 0.35, f_mid), (dur, f_end)]
    g = voice(r, m, curve(m, pts), [(0, HEN)], jitter=0.06, breath=0.2, tilt_power=1.1)
    return g * curve(m, [(0, 0), (0.008, 1), (dur * 0.6, 0.6), (dur, 0)])


@sound("Cluck")
def cluck(r):
    """A hen: buk, buk, buh-GAWK."""
    out = np.zeros(n_of(0.8))
    place(out, _cluck(r, 0.09, 620, 430), 0.0)
    place(out, _cluck(r, 0.09, 600, 420), 0.17, 0.9)
    place(out, _cluck(r, 0.34, 520, 620, 820), 0.33, 0.8)
    return outdoors(out, r, 0.1)


@sound("Hens", loop=True, level=-22)
def hens(r):
    """The coop at dusk: a dozen hens muttering and settling on the roost."""
    L = 6.0
    n = n_of(L)
    out = np.zeros(n)
    for _ in range(24):
        if r.random() < 0.8:
            c = _cluck(r, r.uniform(0.07, 0.11), r.uniform(560, 700), r.uniform(380, 470))
        else:
            c = _cluck(r, r.uniform(0.25, 0.36), r.uniform(480, 560), r.uniform(560, 640), r.uniform(760, 880))
        place(out, c, r.uniform(0, L), r.uniform(0.3, 1.0), loop=True)
    for _ in range(6):
        d = r.uniform(0.3, 0.6)
        m = n_of(d)
        flutter = 0.55 + 0.45 * np.sin(2 * np.pi * 22 * tvec(m))
        b = voice(r, m, 330 * r.uniform(0.9, 1.1), [(0, [(700, 200, 1), (1800, 300, 0.4)])], jitter=0.05, breath=0.2) * flutter * np.hanning(m)
        place(out, b, r.uniform(0, L), 0.5, loop=True)
    straw = unit(bandpass(white(r, n), 1500, 7000, 2, loop=True)) * np.clip(smooth(r, n, 3), 0, None) * 0.05
    return out / (np.abs(out).max() + 1e-9) + straw


@sound("Owl", peak=0.7)
def owl(r):
    """A great horned owl somewhere in the trees: hoo, h'hoo, hoo, hoo."""
    out = np.zeros(n_of(2.4))
    base = r.uniform(320, 350)
    for at, dur in ((0.0, 0.25), (0.55, 0.12), (0.72, 0.25), (1.22, 0.35), (1.72, 0.35)):
        m = n_of(dur)
        f0 = curve(m, [(0, base * 1.03), (dur, base * 0.97)])
        ph = 2 * np.pi * np.cumsum(f0) / SR
        hoot = np.sin(ph) + 0.15 * np.sin(2 * ph) + 0.06 * unit(bandpass(white(r, m), base * 0.8, base * 1.3))
        hoot *= curve(m, [(0, 0), (0.04, 1), (dur - 0.08, 0.85), (dur, 0)])
        place(out, hoot, at)
    return far(out, r, cutoff=1500, rt=2.0, mix=0.35)


@sound("Crow")
def crow(r):
    """A crow on a fence post: three harsh caws."""
    out = np.zeros(n_of(1.6))
    for at in (0.0, 0.45, 0.9):
        m = n_of(0.28)
        f0 = curve(m, [(0, 500), (0.08, 560), (0.28, 420)]) * r.uniform(0.95, 1.05)
        c = voice(r, m, f0, [(0, [(1100, 300, 1), (1800, 350, 0.7), (3000, 400, 0.3)])], jitter=0.12, breath=0.5, tilt_power=0.8, rough=0.7)
        place(out, c * curve(m, [(0, 0), (0.02, 1), (0.2, 0.8), (0.28, 0)]), at)
    return far(out, r, cutoff=5000, rt=1.6, mix=0.25)


@sound("Rooster")
def rooster(r):
    """A rooster on a farm down the road, crowing at first light."""
    out = np.zeros(n_of(2.4))
    syllables = [
        (0.0, 0.16, [(0, 560), (0.16, 600)], AA),
        (0.2, 0.18, [(0, 640), (0.18, 700)], OO),
        (0.42, 0.55, [(0, 700), (0.2, 900), (0.55, 860)], AA),
        (1.0, 0.9, [(0, 860), (0.4, 700), (0.9, 520)], OO),
    ]
    for at, dur, pts, formant in syllables:
        m = n_of(dur)
        s = voice(r, m, curve(m, pts), [(0, formant)], jitter=0.04, breath=0.25, tilt_power=1.2)
        place(out, s * curve(m, [(0, 0), (0.02, 1), (dur - 0.05, 0.8), (dur, 0)]), at)
    return far(out, r, cutoff=3000, rt=2.2, mix=0.4)


@sound("Coyote")
def coyotes(r):
    """Coyotes way off past the fields: a couple of howls, then the yipping."""
    out = np.zeros(n_of(5.0))
    for at, pts in (
        (0.0, [(0, 420), (0.3, 760), (1.1, 820), (1.6, 600)]),
        (0.5, [(0, 600), (0.4, 980), (1.2, 900), (1.5, 700)]),
    ):
        dur = pts[-1][0]
        m = n_of(dur)
        f0 = curve(m, pts) * (1 + 0.02 * np.sin(2 * np.pi * 6 * tvec(m)))
        h = voice(r, m, f0, [(0, OO), (dur, [(600, 200, 1), (1500, 300, 0.4)])], jitter=0.01, breath=0.1, tilt_power=1.8)
        place(out, h * curve(m, [(0, 0), (0.15, 1), (dur - 0.3, 0.9), (dur, 0)]), at)
    for _ in range(16):
        dur = r.uniform(0.08, 0.14)
        m = n_of(dur)
        lo, hi = r.uniform(750, 900), r.uniform(1150, 1450)
        pts = [(0, lo), (dur, hi)] if r.random() < 0.6 else [(0, hi), (dur, lo)]
        y = voice(r, m, curve(m, pts), [(0, EE)], jitter=0.02, breath=0.15, tilt_power=1.6)
        place(out, y * np.hanning(m), r.uniform(1.4, 4.0), r.uniform(0.4, 0.9))
    out = far(out, r, cutoff=2500, rt=2.8, mix=0.5)
    echo = np.zeros(len(out) + n_of(0.4))
    place(echo, out, 0.0)
    place(echo, lowpass(out, 1500), 0.35, 0.25)
    return echo


# People --------------------------------------------------------------------------------------


@sound("Gasp")
def gasp(r):
    """Gasping for air after holding your breath too long."""
    n = n_of(1.5)
    out = np.zeros(n)
    m = n_of(0.5)
    inhale = resonate(highpass(white(r, m), 400), [(800, 300, 1), (1250, 300, 0.8), (2600, 400, 0.5)])
    inhale *= curve(m, [(0, 0), (0.03, 1), (0.3, 0.8), (0.5, 0)])
    fry = voice(r, n_of(0.08), 90, [(0, AA)], jitter=0.1, breath=0.3) * np.hanning(n_of(0.08))
    place(out, inhale, 0.0)
    place(out, fry * 0.3 * np.abs(inhale).max() / (np.abs(fry).max() + 1e-9), 0.0)
    m2 = n_of(0.8)
    exhale = resonate(highpass(white(r, m2), 300), [(600, 300, 1), (1700, 400, 0.6)])
    exhale *= curve(m2, [(0, 0), (0.05, 1), (0.8, 0)]) * (0.7 + 0.3 * np.sin(2 * np.pi * 7 * tvec(m2)))
    place(out, exhale, 0.65, 0.45 * np.abs(inhale).max() / (np.abs(exhale).max() + 1e-9))
    return out


@sound("Whistle", peak=0.55)
def whistle(r):
    """Dale, whistling a slow, wandering tune to himself as he walks the yard."""
    beat = 60 / 84
    tune = [(81, 0.5), (84, 0.5), (88, 1.0), (86, 0.5), (84, 0.5), (83, 1.0), (81, 0.5), (79, 0.5), (81, 2.0), (None, 0.5), (76, 0.5), (81, 0.5), (80, 1.6)]
    times, total = [], 0.0
    for note, beats in tune:
        d = beats * beat * r.uniform(0.92, 1.08)
        times.append((note, total, d))
        total += d
    n = n_of(total + 0.4)
    f = np.full(n, 880.0)
    amp = np.zeros(n)
    last = None
    for note, at, d in times:
        i0, i1 = n_of(at), min(n, n_of(at + d))
        if note is None:
            continue
        hz = 440 * 2 ** ((note - 69) / 12)
        seg = np.full(i1 - i0, hz)
        if last is not None:
            glide = min(n_of(0.05), len(seg))
            seg[:glide] = np.linspace(last, hz, glide)
        vib_start = n_of(0.15)
        k = np.arange(len(seg))
        seg *= 1 + 0.008 * np.sin(2 * np.pi * 5.5 * k / SR) * (k > vib_start)
        f[i0:i1] = seg
        a = curve(i1 - i0, [(0, 0.2), (0.03, 1), (max(0.04, d - 0.06), 0.85), (d, 0.15)])
        amp[i0:i1] = a
        last = hz
    amp = lowpass(amp, 30)
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.03 * np.sin(2 * ph)
    breath = unit(bandpass(white(r, n), 1000, 4000)) * 0.04
    x = (tone + breath) * amp
    return far(x, r, cutoff=7000, rt=1.6, mix=0.25)


__all__: list[str] = []
