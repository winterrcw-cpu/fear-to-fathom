"""Bells, beeps and rings: phones, the doorbell, the microwave, the siren."""

from __future__ import annotations

import numpy as np

from dsp import SR, bandpass, convolve, curve, decay, drive, lowpass, midi, n_of, place, smooth, tvec, white
from kit import bell, far, metal_click, room, sound, unit


@sound("PhoneBuzz", peak=0.5)
def phone_buzz(r):
    """A phone on vibrate: bzzz, bzzz."""
    out = np.zeros(n_of(1.1))
    for at in (0.0, 0.6):
        m = n_of(0.4)
        t = tvec(m)
        motor = np.sign(np.sin(2 * np.pi * 165 * t)) * 0.5 + np.sin(2 * np.pi * 330 * t) * 0.3
        rattle = bandpass(white(r, m), 1000, 4000) * (0.5 + 0.5 * np.sin(2 * np.pi * 165 * t))
        env = curve(m, [(0, 0), (0.02, 1), (0.38, 1), (0.4, 0)])
        place(out, (lowpass(motor, 2500) + 0.09 * unit(rattle)) * env, at)
    return out


def marimba(r, f, dur=0.5):
    return bell(r, f, dur, (1.0, 3.9, 9.2), (1.0, 0.25, 0.08), (0.35, 0.08, 0.03))


@sound("PhoneRing", peak=0.45)
def phone_ring(r):
    """A cheerful marimba ringtone, played through a little phone speaker."""
    phrase = [76, 81, 83, 88, 86, 83, 81, 83, 76, 81, 83, 88, 91, 88, 86, 88]
    step = 0.15
    out = np.zeros(n_of(len(phrase) * step + 0.6))
    for i, note in enumerate(phrase):
        place(out, marimba(r, midi(note)), i * step, 1.0 if i % 4 == 0 else 0.8)
    return drive(bandpass(out, 500, 6000), 1.5)


@sound("LandlineRing", peak=0.65)
def landline_ring(r):
    """An old rotary phone's bells: one long double-bell ring."""
    n = n_of(3.0)
    excite_a = np.zeros(n)
    excite_b = np.zeros(n)
    hits = np.arange(0.0, 1.9, 1 / 20)
    for k, at in enumerate(hits):
        target = excite_a if k % 2 == 0 else excite_b
        target[n_of(at)] = r.uniform(0.85, 1.0)
    ratios, amps, taus = (1.0, 2.02, 2.71, 3.9, 5.4), (1.0, 0.5, 0.45, 0.25, 0.15), (0.7, 0.45, 0.35, 0.2, 0.12)
    ir_a = bell(r, 1180, 1.0, ratios, amps, taus)
    ir_b = bell(r, 1180 * 1.12, 1.0, ratios, amps, taus)
    x = convolve(excite_a, ir_a)[:n] + convolve(excite_b, ir_b)[:n]
    clatter = bandpass(white(r, n), 2000, 8000) * np.clip(convolve(excite_a + excite_b, decay(n_of(0.01), 0.002))[:n], 0, 1)
    return room(x + 0.3 * clatter, r, rt=0.7, mix=0.22)


@sound("DialTone", peak=0.3)
def dial_tone(r):
    """A landline dial tone, through the earpiece."""
    n = n_of(5.0)
    t = tvec(n)
    tone = np.sin(2 * np.pi * 350 * t) + np.sin(2 * np.pi * 440 * t)
    line = 0.01 * unit(bandpass(white(r, n), 300, 3400)) + 0.02 * np.sin(2 * np.pi * 60 * t)
    x = bandpass(tone * 0.5 + line, 300, 3400)
    return x * curve(n, [(0, 0), (0.01, 1), (4.7, 1), (5.0, 0)])


@sound("MachineBeep", peak=0.3)
def machine_beep(r):
    """The answering machine's beep, from its little speaker."""
    n = n_of(0.8)
    out = np.zeros(n)
    m = n_of(0.5)
    t = tvec(m)
    beep = (np.sin(2 * np.pi * 1000 * t) + 0.12 * np.sin(2 * np.pi * 3000 * t)) * curve(m, [(0, 0), (0.005, 1), (0.49, 1), (0.5, 0)])
    place(out, beep, 0.1)
    out += 0.01 * bandpass(white(r, n), 1000, 6000)
    return drive(bandpass(out, 400, 4000), 1.4)


@sound("MicrowaveDing")
def microwave_ding(r):
    """The microwave's bell: ding."""
    x = bell(r, 2050, 1.8, (1.0, 2.32, 4.25), (1.0, 0.4, 0.15), (0.9, 0.4, 0.15))
    x[: n_of(0.12)] += metal_click(r, 0.12, 1.2, 0.6) * 0.4
    return room(x, r, rt=0.6, mix=0.2)


@sound("Doorbell")
def doorbell(r):
    """An old two-tone chime, heard ringing inside an empty house."""
    out = np.zeros(n_of(2.8))
    bar = ((1.0, 2.76, 5.4), (1.0, 0.35, 0.12), (1.3, 0.5, 0.2))
    place(out, bell(r, midi(76), 2.2, *bar), 0.0, 1.0)
    place(out, bell(r, midi(72), 2.2, *bar), 0.55, 0.95)
    return room(lowpass(out, 3000), r, rt=1.4, mix=0.35)


@sound("Siren", peak=0.6)
def siren(r):
    """A police siren wailing up the county road, still a way off."""
    n = n_of(8.0)
    t = tvec(n)
    f = 750 + 550 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 3.2))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + np.sin(3 * ph) / 3 + np.sin(5 * ph) / 5
    x = bandpass(tone, 500, 4000) * curve(n, [(0, 0), (2.0, 0.7), (7.0, 1.0), (7.6, 0.9), (8.0, 0)])
    x *= 1 + 0.05 * smooth(r, n, 3)
    return far(x, r, cutoff=2000, rt=2.0, mix=0.4)


__all__: list[str] = []
