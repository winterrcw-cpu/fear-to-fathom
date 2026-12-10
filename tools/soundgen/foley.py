"""One-shots for things being touched, hit, opened and broken; the car and the generator."""

from __future__ import annotations

import numpy as np

from dsp import (
    SR,
    bandpass,
    colored,
    convolve,
    curve,
    decay,
    drive,
    highpass,
    lowpass,
    modes,
    n_of,
    place,
    pulse_train,
    resonate,
    saw,
    smooth,
    tvec,
    white,
)
from kit import exhaust_kernel, grains, metal_click, room, sound, stick_slip, unit, wood_hit

HINGE = [(520, 60, 1.0), (1040, 80, 0.8), (1580, 100, 0.6), (2300, 150, 0.4), (3300, 250, 0.2)]
BOARD = [(240, 40, 1.0), (480, 60, 0.7), (760, 80, 0.5), (1250, 120, 0.3)]


# Doors ---------------------------------------------------------------------------------------


@sound("Knock")
def knock(r):
    """Three slow knocks on a wooden door."""
    out = np.zeros(n_of(1.4))
    for at, g in ((0.0, 1.0), (0.27, 0.9), (0.52, 1.05)):
        place(out, wood_hit(r, 0.45, pitch=r.uniform(0.97, 1.03), tau=1.1, bright=0.9, thump=0.6), at, g)
    return room(out, r, rt=0.7, mix=0.25)


@sound("Bang")
def bang(r):
    """A fist pounding on a door hard enough to rattle it in its frame."""
    n = n_of(1.0)
    hit = wood_hit(r, 0.9, pitch=0.5, tau=2.2, bright=0.8, thump=1.6)
    hit += 0.9 * lowpass(white(r, n_of(0.9)) * decay(n_of(0.9), 0.03), 220)
    out = np.zeros(n)
    place(out, hit, 0.0)
    for _ in range(6):
        place(out, metal_click(r, 0.08, pitch=r.uniform(0.6, 0.9), tau=0.6), r.uniform(0.03, 0.22), r.uniform(0.08, 0.18))
        place(out, wood_hit(r, 0.12, pitch=r.uniform(2.0, 3.0), tau=0.4, bright=0.6, thump=0.1), r.uniform(0.04, 0.25), 0.12)
    return room(drive(out, 1.6), r, rt=0.9, mix=0.25)


@sound("DoorOpen")
def door_open(r):
    """The latch, then a long slow hinge creak."""
    n = n_of(1.6)
    out = np.zeros(n)
    place(out, metal_click(r, 0.1, 1.0, 1.0), 0.0, 0.5)
    rate = curve(n, [(0, 50), (0.25, 70), (0.6, 170), (0.95, 130), (1.4, 80), (1.6, 60)])
    creak = stick_slip(r, n, rate, HINGE, jitter=0.12, amp_jitter=0.4)
    env = curve(n, [(0, 0), (0.08, 0), (0.2, 0.5), (0.7, 1.0), (1.2, 0.6), (1.45, 0.0), (1.6, 0)])
    out += unit(creak) * env * 0.35
    return room(out, r, rt=0.8, mix=0.2)


@sound("DoorClose")
def door_close(r):
    """A short creak, the door meeting its frame, the latch catching."""
    n = n_of(1.0)
    out = np.zeros(n)
    rate = curve(n, [(0, 120), (0.25, 60)])
    env = curve(n, [(0, 0), (0.04, 0.5), (0.22, 0.4), (0.27, 0), (1.0, 0)])
    out += unit(stick_slip(r, n, rate, HINGE)) * env * 0.25
    place(out, wood_hit(r, 0.6, pitch=0.6, tau=1.8, bright=0.7, thump=1.2), 0.28, 1.0)
    place(out, metal_click(r, 0.1, 1.1), 0.295, 0.45)
    return room(out, r, rt=0.8, mix=0.22)


@sound("DoorLocked")
def door_locked(r):
    """Trying a locked door: the handle rattling, the bolt knocking against the strike."""
    out = np.zeros(n_of(1.0))
    for at in (0.0, 0.26, 0.5):
        place(out, metal_click(r, 0.1, pitch=r.uniform(0.85, 1.0), tau=1.4), at, 0.8)
        place(out, metal_click(r, 0.08, pitch=r.uniform(1.0, 1.2), tau=1.0), at + 0.018, 0.5)
        place(out, wood_hit(r, 0.3, pitch=0.7, tau=1.0, bright=0.5, thump=0.8), at + 0.01, 0.5)
    return room(out, r, rt=0.6, mix=0.2)


@sound("Lock")
def deadbolt(r):
    """A deadbolt thrown home."""
    out = np.zeros(n_of(0.5))
    place(out, grains(r, 0.12, 30, 1500, 6000, (0.002, 0.01)), 0.0, 0.35)
    place(out, metal_click(r, 0.2, pitch=0.85, tau=2.0), 0.13, 1.0)
    place(out, wood_hit(r, 0.25, pitch=1.6, tau=0.6, bright=0.5, thump=0.5), 0.13, 0.5)
    return room(out, r, rt=0.5, mix=0.18)


@sound("Creak")
def house_creak(r):
    """The old house settling: a floorboard or a joist giving a slow groan."""
    n = n_of(1.3)
    rate = curve(n, [(0, 12), (0.4, 30), (0.9, 20), (1.3, 14)])
    env = curve(n, [(0, 0), (0.15, 0.8), (0.6, 1), (1.0, 0.5), (1.2, 0)])
    out = unit(stick_slip(r, n, rate, BOARD, jitter=0.25, amp_jitter=0.5)) * env * 0.4
    place(out, wood_hit(r, 0.15, pitch=3.0, tau=0.4, bright=0.6, thump=0.0), 1.05, 0.15)
    return room(lowpass(out, 3500), r, rt=1.0, mix=0.35)


@sound("LanternCreak")
def lantern_creak(r):
    """A lantern's wire bail squeaking as it swings."""
    n = n_of(0.45)
    rate = curve(n, [(0, 220), (0.15, 380), (0.32, 300), (0.45, 260)])
    env = curve(n, [(0, 0), (0.05, 1), (0.3, 0.7), (0.4, 0)])
    out = unit(stick_slip(r, n, rate, [(1800, 80, 1.0), (3100, 120, 0.6), (4500, 200, 0.3)], jitter=0.08)) * env * 0.3
    for _ in range(2):
        m = n_of(0.08)
        place(out, modes(m, [(r.uniform(5000, 7000), 0.015, 0.15)], r), r.uniform(0.05, 0.3))
    return out


@sound("Footsteps")
def boot_step(r):
    """One heavy work boot coming down on packed dirt and old boards."""
    out = np.zeros(n_of(0.5))
    heel = lowpass(white(r, n_of(0.12)) * decay(n_of(0.12), 0.025), 260) + 0.7 * np.sin(2 * np.pi * 70 * tvec(n_of(0.12))) * decay(n_of(0.12), 0.03)
    place(out, heel, 0.0, 1.0)
    place(out, wood_hit(r, 0.2, pitch=0.9, tau=0.5, bright=0.4, thump=0.3), 0.0, 0.25)
    place(out, heel * 0.6, 0.085, 0.6)
    scuff = grains(r, 0.22, 70, 1000, 6000, (0.002, 0.012), density=lambda g: g.exponential(0.06))
    place(out, scuff, 0.01, 0.4)
    return room(out, r, rt=0.4, mix=0.12)


@sound("GlassBreak")
def glass_break(r):
    """A window pane smashing in and the shards landing."""
    n = n_of(2.2)
    out = np.zeros(n)
    m = n_of(0.03)
    place(out, white(r, m) * decay(m, 0.006), 0.0, 1.0)
    crack = modes(n_of(0.4), [(r.uniform(2000, 10000), r.uniform(0.03, 0.08), r.uniform(0.2, 0.5)) for _ in range(20)], r)
    place(out, crack, 0.0, 0.8)
    for _ in range(70):
        at = min(1.6, 0.01 + r.exponential(0.25))
        shard = modes(n_of(0.25), [(r.uniform(1800, 9000), r.uniform(0.015, 0.09), r.uniform(0.3, 1.0)) for _ in range(4)], r)
        place(out, shard, at, 0.35 * np.exp(-at * 1.2) + 0.05)
    for _ in range(25):
        at = r.uniform(0.3, 1.0)
        place(out, wood_hit(r, 0.08, pitch=4.0, tau=0.3, bright=0.6, thump=0.0), at, 0.08)
    return room(highpass(out, 200), r, rt=0.8, mix=0.2)


@sound("PickUp")
def pick_up(r):
    """Picking something up: a soft grab and a little knock."""
    out = np.zeros(n_of(0.35))
    place(out, grains(r, 0.14, 25, 800, 5000, (0.004, 0.02)), 0.0, 0.6)
    place(out, wood_hit(r, 0.12, pitch=2.2, tau=0.4, bright=0.5, thump=0.2), 0.02, 0.35)
    return out


@sound("ClothRustle")
def cloth_rustle(r):
    """Clothes rustling as you squeeze in among them."""
    n = n_of(0.9)
    g = grains(r, 0.9, 60, 900, 7000, (0.005, 0.04), density=lambda q: q.uniform(0.03, 0.7))
    swish = lowpass(white(r, n), 1200) * curve(n, [(0, 0), (0.15, 1), (0.6, 0.6), (0.9, 0)])
    return g + 0.25 * swish


@sound("PourFood")
def pour_food(r):
    """Dry food pouring into a metal bowl."""
    n = n_of(1.8)
    out = np.zeros(n)
    for _ in range(380):
        at = r.uniform(0.08, 1.5) if r.random() < 0.5 else min(1.5, 0.08 + abs(r.normal(0.6, 0.35)))
        m = n_of(0.03)
        k = modes(m, [(r.uniform(2000, 6000), r.uniform(0.003, 0.008), 1.0), (r.uniform(900, 1600), 0.006, 0.4)], r)
        place(out, k, at, r.uniform(0.2, 1.0) * 0.4)
    bowl = modes(n_of(0.6), [(1900, 0.25, 1.0), (4400, 0.12, 0.5)], r)
    out += 0.06 * convolve(out, bowl)[:n]
    rush = bandpass(white(r, n), 2000, 8000) * curve(n, [(0, 0), (0.15, 1), (1.4, 0.8), (1.6, 0)])
    return room(out + 0.04 * rush, r, rt=0.5, mix=0.15)


@sound("Match")
def match_strike(r):
    """A match struck on the box, flaring, then burning."""
    n = n_of(1.6)
    out = np.zeros(n)
    place(out, grains(r, 0.15, 60, 1500, 8000, (0.002, 0.01)), 0.0, 1.0)
    flare = bandpass(white(r, n_of(0.6)), 300, 4000) * decay(n_of(0.6), 0.15, attack=0.02)
    flare += 0.8 * lowpass(white(r, n_of(0.6)), 200) * decay(n_of(0.6), 0.08, attack=0.01)
    place(out, flare, 0.12, 0.7)
    burn = lowpass(white(r, n_of(1.1)), 3000) * curve(n_of(1.1), [(0, 0.3), (0.8, 0.15), (1.1, 0)])
    place(out, burn, 0.5, 0.15)
    return out


@sound("Hazards")
def hazard_tick(r):
    """The hazard-light relay clicking under the dash."""
    return metal_click(r, 0.06, pitch=1.4, tau=0.5) + 0.4 * wood_hit(r, 0.06, pitch=2.5, tau=0.3, bright=0.3, thump=0.1)


# Power ---------------------------------------------------------------------------------------


@sound("PowerDown")
def power_down(r):
    """The breaker going: a clunk, every hum in the house winding down, then nothing."""
    n = n_of(2.6)
    t = tvec(n)
    out = np.zeros(n)
    place(out, wood_hit(r, 0.5, pitch=0.6, tau=1.5, bright=0.5, thump=1.2), 0.0, 1.0)
    place(out, metal_click(r, 0.15, 0.7, 1.5), 0.0, 0.6)
    f = 60 * np.exp(-t / 0.9) + 8
    hum = saw(f, n, 20) * np.exp(-t / 0.7)
    whine = np.sin(2 * np.pi * np.cumsum(1200 * np.exp(-t / 0.5) + 120) / SR) * np.exp(-t / 0.6)
    out += lowpass(hum, 1200) * 0.5 + whine * 0.08
    for _ in range(4):
        place(out, wood_hit(r, 0.1, pitch=1.4, tau=0.3, bright=0.4, thump=0.3), r.uniform(0.35, 0.6), 0.15)
    return room(out, r, rt=1.2, mix=0.3)


@sound("PowerUp")
def power_up(r):
    """The lights coming back: a clunk, fluorescent tubes flickering on, then a steady buzz."""
    n = n_of(2.2)
    t = tvec(n)
    out = np.zeros(n)
    place(out, wood_hit(r, 0.4, pitch=0.7, tau=1.2, bright=0.5, thump=1.0), 0.0, 0.8)
    gate = np.zeros(n)
    at = 0.12
    while at < 0.95:
        on = r.uniform(0.02, 0.12)
        gate[n_of(at) : n_of(at + on)] = 1
        place(out, metal_click(r, 0.03, 1.6, 0.5), at, 0.15)
        at += on + r.uniform(0.03, 0.15)
    gate[n_of(1.0) :] = np.exp(-(t[n_of(1.0) :] - 1.0) / 1.2) * 0.8 + 0.2
    buzz = highpass(saw(120, n, 30), 300) * lowpass(gate, 200)
    return room(out + 0.35 * buzz, r, rt=0.9, mix=0.2)


# The generator and the car ---------------------------------------------------------------------


@sound("PullCord")
def pull_cord(r):
    """Yanking a generator's starter rope; the engine coughs and doesn't catch."""
    n = n_of(1.6)
    out = np.zeros(n)
    m = n_of(0.45)
    zip_ = np.zeros(m)
    for k, (lo, hi) in enumerate(((600, 1200), (900, 1800), (1300, 2600), (1800, 3500))):
        w = np.clip(1 - abs(np.linspace(0, 3, m) - k), 0, 1)
        zip_ += bandpass(white(r, m), lo, hi) * w
    zip_ *= curve(m, [(0, 0), (0.05, 1), (0.38, 0.8), (0.45, 0)])
    ratchet = convolve(pulse_train(r, curve(m, [(0, 25), (0.45, 70)]), m), modes(n_of(0.01), [(3200, 0.002, 1)]))[:m]
    place(out, zip_ * 0.6 + ratchet * 0.5, 0.0)
    for at, g in ((0.45, 1.0), (0.6, 0.8), (0.8, 0.6), (1.08, 0.35)):
        k = exhaust_kernel(r, 0.12, 0.02, 45)
        place(out, lowpass(k, 900), at, g)
    return room(out, r, rt=0.8, mix=0.2)


@sound("TireBlowout")
def tire_blowout(r):
    """A front tyre blowing at speed, the rubber flapping, the car slewing onto the gravel."""
    n = n_of(4.6)
    out = np.zeros(n)
    m = n_of(0.4)
    bang = white(r, m) * decay(m, 0.012) + 1.5 * np.sin(2 * np.pi * 50 * tvec(m)) * decay(m, 0.12)
    place(out, bang, 0.0, 1.0)
    rate = curve(n, [(0, 14), (1.5, 9), (3.5, 3.5), (4.6, 1.0)])
    flaps = pulse_train(r, rate, n, jitter=0.05, amp_jitter=0.2)
    flaps[: n_of(0.08)] = 0
    flaps *= curve(n, [(0, 1), (3.6, 0.8), (4.3, 0)])
    k = n_of(0.08)
    slap = lowpass(white(r, k) * decay(k, 0.012), 800) + 0.8 * np.sin(2 * np.pi * 70 * tvec(k)) * decay(k, 0.025)
    out += convolve(flaps, slap)[:n] * 0.6
    gravel = grains(r, 4.6, 900, 900, 5000, (0.002, 0.012), density=lambda q: q.uniform(1.2, 4.0))
    gravel *= curve(n, [(0, 0), (1.2, 0), (1.8, 1), (3.2, 0.8), (4.2, 0)])
    out += gravel * 0.5
    rumble = lowpass(colored(r, n, -6), 300) * curve(n, [(0, 1), (2.5, 0.8), (4.0, 0)])
    out += rumble * 0.15
    body = resonate(out, [(90, 30, 1), (140, 40, 0.8), (600, 400, 0.6)], floor=0.4)
    return room(lowpass(body, 3500) * 0.8 + 0.2 * out, r, rt=0.4, mix=0.15)


@sound("EngineCrank")
def engine_crank(r):
    """Turning the key: the starter grinding the engine over, again and again, and nothing."""
    n = n_of(1.9)
    t = tvec(n)
    cycle = np.sin(np.pi * 5.5 * t) ** 4
    f = 165 * (1 - 0.28 * cycle) * curve(n, [(0, 0.7), (0.15, 1), (1.6, 0.95), (1.75, 0.5), (1.9, 0.4)])
    whine = bandpass(saw(f, n, 25), 100, 3000) * (0.7 - 0.4 * cycle)
    grind = highpass(white(r, n), 2000) * (0.3 + 0.7 * cycle) * 0.15
    chug = lowpass(white(r, n), 180) * cycle * 1.2
    env = curve(n, [(0, 0), (0.05, 1), (1.65, 1), (1.85, 0)])
    out = (unit(whine) * 0.5 + grind + unit(chug) * 0.5) * env
    place(out, metal_click(r, 0.1, 0.8, 1.2), 0.0, 1.5)
    place(out, wood_hit(r, 0.3, pitch=0.5, tau=1.0, bright=0.3, thump=1.0), 1.75, 0.6)
    return room(lowpass(out, 2500), r, rt=0.4, mix=0.12)


@sound("RadioStatic")
def radio_static(r):
    """The car radio losing the station in a burst of static."""
    n = n_of(0.9)
    hiss = bandpass(white(r, n), 300, 5000) * (0.6 + 0.4 * smooth(r, n, 18))
    squeal = np.sin(2 * np.pi * np.cumsum(curve(n, [(0, 3200), (0.5, 900), (0.9, 1400)])) / SR) * 0.25
    crackle = np.zeros(n)
    for _ in range(40):
        m = n_of(0.004)
        place(crackle, white(r, m), r.uniform(0, 0.85), r.uniform(0.5, 1.5))
    out = drive(unit(hiss) * 0.5 + squeal + crackle * 0.4, 2.0) * curve(n, [(0, 0), (0.02, 1), (0.6, 0.8), (0.9, 0)])
    return bandpass(out, 300, 4000)


__all__: list[str] = []
