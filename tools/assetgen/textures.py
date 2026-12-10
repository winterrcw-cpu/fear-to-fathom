"""Paints the shared texture atlas (WrenfieldAtlas.png): one 256 px tile per surface, laid out as
meshlib.REG describes. Everything is procedural noise, so it regenerates identically."""

from __future__ import annotations

import numpy as np
from PIL import Image, ImageFilter

from meshlib import ATLAS, REG, Region

S = 256


def smooth(w: int, h: int, cells_x: int, cells_y: int, rng) -> np.ndarray:
    """Bicubic-upsampled random grid in [0, 1]."""
    g = rng.random((cells_y + 1, cells_x + 1)).astype(np.float32)
    img = Image.fromarray(g, mode="F").resize((w, h), Image.BICUBIC)
    return np.clip(np.asarray(img), 0, 1)


def fbm(w: int, h: int, cells, octaves: int, rng, gain=0.5) -> np.ndarray:
    cx, cy = cells
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        out += amp * smooth(w, h, max(1, int(cx * 2**o)), max(1, int(cy * 2**o)), rng)
        total += amp
        amp *= gain
    out /= total
    lo, hi = np.percentile(out, 1), np.percentile(out, 99)
    return np.clip((out - lo) / max(hi - lo, 1e-6), 0, 1)


def speckle(w: int, h: int, rng, blur=0.6) -> np.ndarray:
    a = (rng.random((h, w)) * 255).astype(np.uint8)
    img = Image.fromarray(a).filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(img).astype(np.float32) / 255


def rgb(c) -> np.ndarray:
    return np.asarray(c, np.float32).reshape(1, 1, 3)


def mix(a, b, t):
    t = np.asarray(t, np.float32)[..., None]
    return a * (1 - t) + b * t


def bark(rng, base=(70, 54, 42), crevice=(30, 22, 18)):
    streak = fbm(S, S, (22, 2), 3, rng)
    fine = fbm(S, S, (60, 12), 2, rng)
    plates = fbm(S, S, (8, 3), 3, rng)
    col = rgb(base) * (0.72 + 0.5 * streak[..., None]) * (0.9 + 0.2 * plates[..., None])
    deep = np.clip((0.38 - streak) / 0.18, 0, 1)
    col = mix(col, rgb(crevice), deep * 0.85)
    col += (fine[..., None] - 0.5) * 18
    return col


def needles(rng, base, tip):
    clump = fbm(S, S, (7, 7), 4, rng)
    sp = speckle(S, S, rng, 0.7)
    col = mix(rgb(base), rgb(tip), np.clip(clump * 0.8 + (sp - 0.5) * 0.9, 0, 1))
    gaps = np.clip((0.25 - clump) / 0.2, 0, 1)
    col = mix(col, rgb((14, 22, 16)), gaps * 0.7)
    return col


def leaves(rng, colours):
    hue = fbm(S, S, (3, 3), 3, rng)
    clump = fbm(S, S, (12, 12), 3, rng)
    sp = speckle(S, S, rng, 0.9)
    c0, c1, c2 = (rgb(c) for c in colours)
    # Low contrast on purpose: the blobs are UV-projected, so strong spots would smear into streaks.
    col = mix(mix(c0, c1, np.clip(hue * 1.4, 0, 1)), c2, np.clip((hue - 0.6) * 2.5, 0, 1) * 0.8)
    col *= 0.86 + 0.22 * clump[..., None]
    col += (sp[..., None] - 0.5) * 18
    return col


def rock(rng):
    big = fbm(S, S, (5, 5), 4, rng)
    fine = fbm(S, S, (40, 40), 2, rng)
    col = rgb((112, 110, 104)) * (0.7 + 0.45 * big[..., None])
    col += (fine[..., None] - 0.5) * 26
    crack = np.clip(1 - np.abs(fbm(S, S, (6, 6), 3, rng) - 0.5) / 0.025, 0, 1)
    col = mix(col, rgb((40, 38, 36)), crack * 0.7)
    lichen = np.clip((speckle(S, S, rng, 1.6) - 0.62) / 0.08, 0, 1) * np.clip((big - 0.4) * 3, 0, 1)
    col = mix(col, rgb((150, 152, 112)), lichen * 0.75)
    return col


def moss(rng):
    base = rock(rng)
    cover = fbm(S, S, (6, 6), 4, rng)
    sp = speckle(S, S, rng, 0.8)
    green = mix(rgb((58, 72, 38)), rgb((92, 104, 52)), sp)
    return mix(base, green, np.clip((cover - 0.25) * 2.2, 0, 1))


def pumpkin(rng):
    x = np.linspace(0, 1, S)[None, :]
    y = np.linspace(0, 1, S)[:, None]
    mott = fbm(S, S, (10, 6), 3, rng)
    col = mix(rgb((200, 96, 26)), rgb((232, 128, 40)), mott)
    groove = np.exp(-((((x * 10) % 1.0) - 0.0) / 0.07) ** 2) + np.exp(-((((x * 10) % 1.0) - 1.0) / 0.07) ** 2)
    col *= (1 - 0.28 * groove)[..., None]
    ends = np.clip(1 - np.minimum(y, 1 - y) / 0.18, 0, 1)
    col = mix(col, rgb((120, 92, 36)), ends * 0.55)
    col += (speckle(S, S, rng, 0.5)[..., None] - 0.5) * 12
    return np.broadcast_to(col, (S, S, 3)).copy()


def stem(rng):
    s = fbm(S, S, (24, 2), 3, rng)
    return mix(rgb((74, 70, 38)), rgb((128, 118, 70)), s)


def corn(rng):
    x = np.linspace(0, 1, S)[None, :]
    y = np.linspace(0, 1, S)[:, None]
    vein = 0.5 + 0.5 * np.cos(x * np.pi * 2 * 9)
    patch = fbm(S, S, (4, 8), 3, rng)
    col = mix(rgb((178, 156, 102)), rgb((138, 128, 74)), np.clip(patch * 0.9 + y * 0.25, 0, 1))
    col *= (0.92 + 0.08 * vein)[..., None]
    rust = np.clip((speckle(S, S, rng, 1.0) - 0.7) / 0.06, 0, 1)
    col = mix(col, rgb((110, 70, 40)), rust * 0.6)
    edge = np.clip(1 - np.minimum(x, 1 - x) / 0.08, 0, 1)
    col = mix(col, rgb((120, 98, 60)), edge * 0.5)
    return np.broadcast_to(col, (S, S, 3)).copy()


def husk(rng):
    s = fbm(S, S, (30, 3), 3, rng)
    return mix(rgb((214, 194, 140)), rgb((170, 140, 90)), s)


def burlap(rng):
    n = S
    x = np.arange(n)[None, :]
    y = np.arange(n)[:, None]
    weave = (np.sin(x * np.pi / 2.5) * np.sin(y * np.pi / 2.5)) * 0.5 + 0.5
    stain = fbm(n, n, (4, 4), 3, rng)
    col = mix(rgb((186, 160, 112)), rgb((140, 116, 78)), weave * 0.5 + stain * 0.5)
    col += (speckle(n, n, rng, 0.4)[..., None] - 0.5) * 20
    return col


def flannel(rng, n=S // 2):
    x = np.arange(n)[None, :]
    y = np.arange(n)[:, None]
    band = lambda a: (((a // 8) % 4) == 0).astype(np.float32)  # noqa: E731
    thin = lambda a: ((a % 32) == 20).astype(np.float32)  # noqa: E731
    dark = np.clip(band(x) + band(y), 0, 2) / 2
    col = mix(rgb((132, 40, 34)), rgb((40, 18, 18)), dark * 0.9)
    col = mix(col, rgb((190, 170, 140)), np.clip(thin(x) + thin(y), 0, 1) * 0.4)
    wear = fbm(n, n, (3, 3), 3, rng)
    col *= (0.8 + 0.3 * wear[..., None])
    return col


def denim(rng, n=S // 2):
    x = np.arange(n)[None, :]
    y = np.arange(n)[:, None]
    twill = 0.5 + 0.5 * np.sin((x + y) * np.pi / 2)
    fade = fbm(n, n, (3, 3), 3, rng)
    col = mix(rgb((48, 60, 84)), rgb((96, 112, 136)), np.clip(fade * 0.7 + twill * 0.2, 0, 1))
    return col


def straw(rng, n=S // 2):
    s = fbm(n, n, (24, 2), 3, rng)
    return mix(rgb((150, 120, 60)), rgb((226, 198, 116)), s)


def felt(rng, n=S // 2):
    s = fbm(n, n, (6, 6), 3, rng)
    return mix(rgb((26, 22, 20)), rgb((62, 50, 38)), s)


def paint(seed: int = 2006) -> Image.Image:
    rng = np.random.default_rng(seed)
    atlas = np.zeros((ATLAS, ATLAS, 3), np.float32)

    def put(region: Region, img):
        atlas[region.y0 : region.y0 + region.h, region.x0 : region.x0 + region.w] = img

    put(REG["bark"], bark(rng))
    put(REG["deadbark"], bark(rng, base=(124, 116, 106), crevice=(58, 52, 48)))
    put(REG["pine_dark"], needles(rng, (22, 36, 26), (52, 70, 44)))
    put(REG["pine_light"], needles(rng, (30, 46, 32), (70, 86, 52)))
    put(REG["leaf_orange"], leaves(rng, [(176, 74, 26), (212, 124, 36), (150, 48, 24)]))
    put(REG["leaf_red"], leaves(rng, [(140, 40, 30), (176, 60, 32), (96, 28, 24)]))
    put(REG["leaf_gold"], leaves(rng, [(190, 150, 46), (214, 176, 70), (150, 110, 36)]))
    put(REG["bush"], leaves(rng, [(66, 76, 42), (88, 90, 48), (104, 82, 44)]))
    put(REG["rock"], rock(rng))
    put(REG["moss"], moss(rng))
    put(REG["pumpkin"], pumpkin(rng))
    put(REG["stem"], stem(rng))
    put(REG["corn"], corn(rng))
    put(REG["husk"], husk(rng))
    put(REG["burlap"], burlap(rng))
    put(REG["flannel"], flannel(rng))
    put(REG["denim"], denim(rng))
    put(REG["straw"], straw(rng))
    put(REG["felt"], felt(rng))
    return Image.fromarray(np.clip(atlas, 0, 255).astype(np.uint8), "RGB")
