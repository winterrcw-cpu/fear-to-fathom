"""The Wrenfield model set. Every model is built in studs, standing on y = 0, front facing -Z.

Each Model carries what the game needs to place it (see src/server/Map/Meshes.luau):
  anchor     the model-space point that goes on the ground spot,
  colliders  simple invisible shapes the game adds for collisions (the meshes never collide),
  material   the Roblox material the game sets on the MeshPart.
"""

from __future__ import annotations

from dataclasses import dataclass, field

import numpy as np

from meshlib import (
    REG,
    Mesh,
    Noise3,
    blob,
    flat_shaded,
    icosphere,
    lathe,
    normalize,
    orient_outward,
    ribbon,
    rot_x,
    rot_y,
    rot_z,
    smooth_normals,
    tube,
)


@dataclass
class Model:
    name: str
    kind: str
    mesh: Mesh
    anchor: tuple = (0.0, 0.0, 0.0)
    colliders: list = field(default_factory=list)
    material: str = "Fabric"


def collider(shape: str, size, centre) -> dict:
    return {"shape": shape, "size": tuple(float(x) for x in size), "centre": tuple(float(x) for x in centre)}


# Curves ------------------------------------------------------------------------------------------


def spline(ctrl, per_seg: int = 4):
    """Catmull-Rom through the control points."""
    p = np.asarray(ctrl, float)
    if len(p) < 3:
        return np.linspace(p[0], p[-1], per_seg + 1)
    ext = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for t in np.linspace(0, 1, per_seg, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(p[-1])
    return np.array(out)


def along(path, f: float):
    """Point a fraction `f` of the way along a polyline."""
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)])
    target = f * s[-1]
    i = int(np.clip(np.searchsorted(s, target) - 1, 0, len(seg) - 1))
    t = (target - s[i]) / max(seg[i], 1e-9)
    return path[i] + (path[i + 1] - path[i]) * t


def lerp(a, b, t):
    return a + (b - a) * t


UP = np.array([0.0, 1.0, 0.0])


# Generic loft (shirts, sleeves, trousers, hat crowns) ------------------------------------------------


def loft(centres, ax, bx, ra, rb, sides, region, jag=None, double=False, cap_end=False):
    centres = np.asarray(centres, float)
    n = len(centres)
    ra = np.broadcast_to(np.asarray(ra, float), (n,))
    rb = np.broadcast_to(np.asarray(rb, float), (n,))
    ax, bx = normalize(ax), normalize(bx)
    t = normalize(np.gradient(centres, axis=0))
    ang = np.linspace(0, 2 * np.pi, sides + 1)
    verts, norms, uvs = [], [], []
    for i in range(n):
        radial = np.cos(ang)[:, None] * ax + np.sin(ang)[:, None] * bx
        p = centres[i] + np.cos(ang)[:, None] * ax * ra[i] + np.sin(ang)[:, None] * bx * rb[i]
        if jag is not None and jag[i] is not None:
            off = np.asarray(jag[i], float)
            off[-1] = off[0]
            p = p + t[i] * off[:, None]
        verts.append(p)
        norms.append(radial)
        uvs.append(region.map(ang / (2 * np.pi), np.full(sides + 1, i / max(n - 1, 1))))
    v, nrm, uv = np.concatenate(verts), np.concatenate(norms), np.concatenate(uvs)
    w = sides + 1
    faces = []
    for i in range(n - 1):
        for j in range(sides):
            a, b, c, d = i * w + j, i * w + j + 1, (i + 1) * w + j, (i + 1) * w + j + 1
            faces += [(a, b, c), (b, d, c)]
    faces = np.array(faces)
    if np.dot(np.cross(bx, t[0]), ax) < 0:
        faces = faces[:, ::-1]
    m = Mesh(v, nrm, uv, faces)
    if cap_end:
        k = len(m.v)
        tip = centres[-1] + t[-1] * 0.02
        last = (n - 1) * w
        cap = [(last + j, last + j + 1, k) for j in range(sides)]
        cap = np.array(cap)
        if np.dot(np.cross(bx, t[-1]), ax) < 0:
            cap = cap[:, ::-1]
        m = Mesh(np.vstack([m.v, tip]), np.vstack([m.n, t[-1]]), np.vstack([m.uv, region.map(0.5, 1.0)]), np.vstack([m.f, cap]))
    if double:
        back = Mesh(m.v.copy(), -m.n, m.uv.copy(), m.f[:, ::-1])
        m = Mesh.merge([m, back])
    return m.clean()


# Trees ---------------------------------------------------------------------------------------------


def pine_tier(yb: float, h: float, R: float, rng, region, N=14) -> Mesh:
    twist = rng.uniform(0, 2 * np.pi)
    ang = twist + 2 * np.pi * np.arange(N) / N
    ang_mid = ang + np.pi / N
    jitter = lambda s: rng.normal(0, s, N)  # noqa: E731
    apex = np.array([rng.normal(0, R * 0.04), yb + h, rng.normal(0, R * 0.04)])
    tip = np.where(np.arange(N) % 2 == 0, 1.0 + jitter(0.08), 0.68 + jitter(0.05))
    droop = np.where(np.arange(N) % 2 == 0, -0.14 * h, 0.05 * h) + jitter(0.03 * h)
    upper_r = R * (0.45 + jitter(0.04))
    rings = [
        np.stack([np.cos(ang_mid) * upper_r, np.full(N, yb + h * 0.52), np.sin(ang_mid) * upper_r], -1),
        np.stack([np.cos(ang) * R * tip, yb + droop, np.sin(ang) * R * tip], -1),
        np.stack([np.cos(ang_mid) * R * 0.3, np.full(N, yb + h * 0.12), np.sin(ang_mid) * R * 0.3], -1),
    ]
    bottom = np.array([0, yb + h * 0.3, 0])
    v = np.vstack([apex, *rings, bottom])
    faces = []
    up_i, lo_i, un_i = 1, 1 + N, 1 + 2 * N
    bot = 1 + 3 * N
    for k in range(N):
        k1 = (k + 1) % N
        faces.append((0, up_i + k1, up_i + k))
        for A, B in ((up_i, lo_i), (lo_i, un_i)):
            faces += [(A + k, A + k1, B + k1), (A + k, B + k1, B + k)]
        faces.append((un_i + k, un_i + k1, bot))
    m = Mesh(v, np.zeros_like(v), region.map(0.5 + 0.5 * v[:, 0] / (R * 1.2), (yb + h - v[:, 1]) / (h * 1.3)), np.array(faces))
    m = orient_outward(m, (0, yb + h * 0.35, 0))
    m.n = smooth_normals(m.v, m.f)
    return m.clean()


def pine(name: str, seed: int, H: float, needles: str, tiers=7, width=1.0, stubs=0) -> Model:
    rng = np.random.default_rng(seed)
    lean = rng.normal(0, 0.25, 2)
    trunk_path = spline([(0, -1.5, 0), (lean[0] * 0.3, H * 0.3, lean[1] * 0.3), (lean[0], H * 0.8, lean[1])], 3)
    parts = [tube(trunk_path, np.linspace(0.75, 0.12, len(trunk_path)) * H / 28, 7, REG["bark"], roughness=0.12, seed=seed)]
    y0 = H * rng.uniform(0.16, 0.22)
    step = (H - y0) / (tiers + 0.9)
    max_r = H * 0.2 * width
    for i in range(tiers):
        f = i / (tiers - 1)
        yb = y0 + i * step
        R = max_r * (1 - 0.8 * f) * rng.uniform(0.9, 1.08)
        tier = pine_tier(yb, step * 1.9, R, rng, REG[needles])
        parts.append(tier.transformed(offset=(lean[0] * (yb / H), 0, lean[1] * (yb / H))))
    for _ in range(stubs):
        # Dead lower branches poking out under the needles.
        y = rng.uniform(H * 0.08, y0 * 0.95)
        a = rng.uniform(0, 2 * np.pi)
        d = np.array([np.cos(a), rng.uniform(-0.2, 0.15), np.sin(a)])
        start = np.array([lean[0] * y / H, y, lean[1] * y / H])
        parts.append(tube(spline([start, start + d * 1.2 + (0, 0.1, 0), start + d * 2.4]), np.linspace(0.12, 0.03, 9), 4, REG["deadbark"]))
    mesh = Mesh.merge(parts)
    return Model(name, "Pine", mesh, (0, 0, 0), [collider("Cylinder", (1.4 * H / 28, H * 0.45, 1.4 * H / 28), (0, H * 0.45 / 2 - 1.5, 0))])


def roots(rng, radius: float, count: int, region) -> list[Mesh]:
    out = []
    for k in range(count):
        a = 2 * np.pi * k / count + rng.uniform(-0.3, 0.3)
        d = np.array([np.cos(a), 0, np.sin(a)])
        path = spline([(0, radius * 0.8, 0) + d * radius * 0.5, (0, 0.15, 0) + d * radius * 1.3, (0, -0.4, 0) + d * radius * 2.1])
        out.append(tube(path, np.linspace(radius * 0.45, radius * 0.12, len(path)), 5, region))
    return out


def broadleaf(name: str, seed: int, H: float, leaves: list[str], bare=False, branches=4) -> Model:
    rng = np.random.default_rng(seed)
    s = H / 22
    top = np.array([rng.normal(0, 0.4), H * 0.48, rng.normal(0, 0.4)])
    trunk = spline([(0, -1.5, 0), (rng.normal(0, 0.3), H * 0.2, rng.normal(0, 0.3)), top], 3)
    parts = [tube(trunk, np.linspace(1.0, 0.55, len(trunk)) * s, 8, REG["bark"], roughness=0.1, seed=seed)]
    parts += roots(rng, 1.0 * s, 4, REG["bark"])
    tips = []
    for i in range(branches):
        start = along(trunk, rng.uniform(0.62, 0.98))
        az = 2 * np.pi * i / branches + rng.uniform(-0.4, 0.4)
        out = np.array([np.cos(az), 0, np.sin(az)])
        L = H * rng.uniform(0.28, 0.38)
        rise = rng.uniform(0.55, 0.95)
        path = spline([start, start + out * L * 0.45 + UP * L * rise * 0.55, start + out * L * 0.85 + UP * L * rise], 4)
        parts.append(tube(path, np.linspace(0.5, 0.16, len(path)) * s, 6, REG["bark"]))
        tips.append(path[-1])
        for _ in range(rng.integers(1, 3)):
            from_ = along(path, rng.uniform(0.45, 0.75))
            az2 = az + rng.uniform(-1.1, 1.1)
            d2 = np.array([np.cos(az2), rng.uniform(0.2, 0.7), np.sin(az2)])
            sub = spline([from_, from_ + d2 * L * 0.25, from_ + d2 * L * 0.45 + UP * 0.6 * s])
            parts.append(tube(sub, np.linspace(0.2, 0.06, len(sub)) * s, 4, REG["bark"]))
            tips.append(sub[-1])
    if bare:
        # Mostly twigs, with a few clumps of leaves hanging on.
        for k, t in enumerate(tips):
            for _ in range(2):
                d = normalize(rng.normal(0, 1, 3) + UP * 1.2)
                twig = spline([t, t + d * 1.4 * s, t + d * 2.6 * s + rng.normal(0, 0.3, 3)])
                parts.append(tube(twig, np.linspace(0.08, 0.02, len(twig)) * s, 3, REG["bark"]))
            if k % 3 == 0:
                parts.append(blob(t + UP * 0.6 * s, H * 0.09, REG[leaves[k % len(leaves)]], (1, 0.8, 1), 0.35, seed + k, 1))
    else:
        crown = top + UP * H * 0.3
        parts.append(blob(crown, H * 0.21, REG[leaves[0]], (1.1, 0.8, 1.1), 0.28, seed + 99, 2))
        for k, t in enumerate(tips):
            r = H * rng.uniform(0.14, 0.19)
            region = REG[leaves[0] if rng.random() > 0.3 else leaves[k % len(leaves)]]
            parts.append(blob(t + UP * r * 0.2, r, region, (1, 0.78, 1), 0.3, seed + k, 2 if k < 4 else 1))
    mesh = Mesh.merge(parts)
    return Model(name, "Autumn" if not bare else "AutumnBare", mesh, (0, 0, 0), [collider("Cylinder", (2 * s, H * 0.48, 2 * s), (0, H * 0.48 / 2 - 1.5, 0))])


def front_oak() -> Model:
    """The big oak in the front yard. Its branches match the tire swing the game hangs off it:
    the rope's top, (6.3, 13.85, 0.7), lies on the straight swing branch."""
    rng = np.random.default_rng(31)
    trunk = spline([(0, -1.5, 0), (0.2, 7, 0.1), (0.3, 14, 0.2)], 3)
    parts = [tube(trunk, np.linspace(1.75, 1.05, len(trunk)), 10, REG["bark"], roughness=0.12, seed=31)]
    parts += roots(rng, 1.7, 5, REG["bark"])
    branches = [
        (10, (9, 15.5, 1), 0.65, True),  # the swing branch, kept straight
        (11, (-7, 17, 3), 0.6, False),
        (12, (2, 18, -7), 0.55, False),
        (13, (-1, 21, 0), 0.65, False),
        (9, (-4, 13.5, -6), 0.5, False),
    ]
    blobs = [(np.array([1.0, 19.0, -1.0]), 5.5)]
    for k, (y, tip, r, straight) in enumerate(branches):
        a = np.array([0, y, 0], float)
        b = np.array(tip, float)
        if straight:
            path = np.linspace(a, b, 6)
        else:
            mid = lerp(a, b, 0.5) + UP * 1.2 + rng.normal(0, 0.4, 3)
            path = spline([a, mid, b], 4)
        parts.append(tube(path, np.linspace(r, r * 0.45, len(path)), 7, REG["bark"]))
        blobs.append((b + UP * 1.5, rng.uniform(4.5, 5.75)))
        for _ in range(2):
            from_ = along(path, rng.uniform(0.5, 0.85))
            d = normalize(b - a + rng.normal(0, 3, 3) + UP * 2)
            sub = spline([from_, from_ + d * 2.2, from_ + d * 3.8])
            parts.append(tube(sub, np.linspace(r * 0.4, 0.08, len(sub)), 4, REG["bark"]))
    for k, (c, r) in enumerate(blobs):
        region = REG["leaf_orange"] if k % 2 == 0 else REG["leaf_red"]
        parts.append(blob(c, r, region, (1, 0.82, 1), 0.3, 310 + k, 2))
    return Model("FrontOak", "FrontOak", Mesh.merge(parts), (0, 0, 0), [collider("Cylinder", (3.3, 16, 3.3), (0, 6.5, 0))])


def dead(name: str, seed: int, H: float) -> Model:
    rng = np.random.default_rng(seed)
    ctrl = [(0, -1.5, 0)]
    for i in range(1, 6):
        f = i / 5
        ctrl.append((rng.normal(0, 0.7) * f, H * 0.85 * f, rng.normal(0, 0.7) * f))
    trunk = spline(ctrl, 3)
    parts = [tube(trunk, np.linspace(0.85, 0.16, len(trunk)) * H / 20, 7, REG["deadbark"], roughness=0.15, seed=seed)]
    parts += roots(rng, 0.8 * H / 20, 3, REG["deadbark"])
    for _ in range(rng.integers(4, 7)):
        start = along(trunk, rng.uniform(0.35, 0.9))
        az = rng.uniform(0, 2 * np.pi)
        L = H * rng.uniform(0.2, 0.34)
        d = np.array([np.cos(az), rng.uniform(0.25, 0.8), np.sin(az)])
        ctrl = [start]
        for k in range(1, 4):
            ctrl.append(start + d * L * k / 3 + rng.normal(0, 0.35, 3))
        path = spline(ctrl, 3)
        parts.append(tube(path, np.linspace(0.3, 0.04, len(path)) * H / 20, 5, REG["deadbark"]))
        for _ in range(rng.integers(0, 3)):
            from_ = along(path, rng.uniform(0.4, 0.8))
            d2 = normalize(d + rng.normal(0, 0.8, 3))
            twig = spline([from_, from_ + d2 * L * 0.22 + rng.normal(0, 0.2, 3), from_ + d2 * L * 0.42])
            parts.append(tube(twig, np.linspace(0.12, 0.02, len(twig)) * H / 20, 4, REG["deadbark"]))
    return Model(name, "Dead", Mesh.merge(parts), (0, 0, 0), [collider("Cylinder", (1.5 * H / 20, H * 0.6, 1.5 * H / 20), (0, H * 0.6 / 2 - 1.5, 0))])


def bush(name: str, seed: int, region: str) -> Model:
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(rng.integers(3, 5)):
        r = rng.uniform(1.1, 1.7)
        c = np.array([rng.uniform(-1.1, 1.1), r * 0.45, rng.uniform(-1.1, 1.1)])
        parts.append(blob(c, r, REG[region], (1, 0.78, 1), 0.32, seed * 7 + k, 2 if k < 2 else 1))
    m = Mesh.merge(parts)
    m.v[:, 1] -= 0.25
    return Model(name, "Bush", m, (0, 0, 0), [])


# Rocks -----------------------------------------------------------------------------------------------


def rock_core(seed: int, scale, chips=5) -> Mesh:
    rng = np.random.default_rng(seed)
    dirs, f = icosphere(2)
    n1, n2 = Noise3(seed, 8, 1.1), Noise3(seed + 1, 8, 3.0)
    p = dirs * (1 + 0.22 * n1(dirs) + 0.06 * n2(dirs))[:, None]
    # Knock flat faces off it so it reads as stone rather than a potato.
    for _ in range(chips):
        d = normalize(rng.normal(0, 1, 3))
        c = rng.uniform(0.6, 0.85)
        depth = p @ d
        over = depth > c
        p[over] -= np.outer(depth[over] - c, d)
    p *= np.asarray(scale, float)
    p[:, 1] = np.maximum(p[:, 1], -0.55 * scale[1])
    m = Mesh(p, np.zeros_like(p), np.zeros((len(p), 2)), f)
    return orient_outward(m, (0, 0, 0))


def rock_uv(m: Mesh, seed: int, moss=0.6) -> Mesh:
    """Facet the rock and give each face planar UVs; upward faces get moss."""
    flat = flat_shaded(m)
    fn = flat.n[0::3]
    centres = flat.v.reshape(-1, 3, 3).mean(axis=1)
    # Moss grows in whole patches on the tops, not face by face.
    patch = Noise3(seed + 5, 8, 0.6)(centres)
    mossy = (fn[:, 1] > 0.5) & (patch + fn[:, 1] * 0.8 > 1.4 - moss)
    out_uv = np.zeros((len(flat.v), 2))
    for i in range(len(fn)):
        tri = flat.v[3 * i : 3 * i + 3]
        axis = int(np.argmax(np.abs(fn[i])))
        a, b = [k for k in range(3) if k != axis]
        region = REG["moss"] if mossy[i] else REG["rock"]
        u = (tri[:, a] * 0.22 + 0.5) % 1.0
        v = (tri[:, b] * 0.22 + 0.5) % 1.0
        # Keep a triangle inside one tile: if it straddles the wrap, shift it back.
        if u.max() - u.min() > 0.5:
            u = np.where(u < 0.5, u + 1, u) - 0.5
        if v.max() - v.min() > 0.5:
            v = np.where(v < 0.5, v + 1, v) - 0.5
        out_uv[3 * i : 3 * i + 3] = region.map(u, v)
    flat.uv = out_uv
    return flat


def rock_model(name: str, seed: int, pieces) -> Model:
    parts = []
    for k, (offset, scale) in enumerate(pieces):
        parts.append(rock_core(seed + k * 13, scale).transformed(rot_y(seed * 0.7 + k), offset))
    m = rock_uv(Mesh.merge(parts), seed)
    lo, hi = m.bounds()
    size = hi - lo
    centre = (lo + hi) / 2
    anchor = (float(centre[0]), float(lo[1] + size[1] * 0.18), float(centre[2]))
    return Model(name, "Rock", m, anchor, [collider("Box", size * np.array([0.85, 0.8, 0.85]), centre)], "Slate")


# Pumpkins --------------------------------------------------------------------------------------------


def pumpkin(name: str, seed: int, height: float, ribs=10) -> Model:
    rng = np.random.default_rng(seed)
    rows, segs = 15, 30
    theta = np.linspace(0.03, np.pi - 0.03, rows)
    r = np.sin(theta) ** 0.85 * 0.5
    y = np.cos(theta) * height * 0.5
    y -= 0.09 * np.exp(-((theta / 0.45) ** 2))  # dimple at the top
    y += 0.06 * np.exp(-(((np.pi - theta) / 0.45) ** 2))  # and underneath
    rib_amp = 0.07 * (1 + rng.uniform(-0.3, 0.3, ribs))

    def wobble(phi, i):
        k = (phi * ribs / (2 * np.pi)).astype(int) % ribs
        groove = (1 - np.cos(phi * ribs)) / 2  # 0 on a rib, 1 in the groove between ribs
        return 1 - rib_amp[k] * groove * np.sin(theta[i])

    body = lathe(r, y, segs, REG["pumpkin"], wobble)
    top = y[0]
    stem_path = spline([(0, top - 0.04, 0), (0.02, top + 0.1, 0.01), (0.07, top + 0.2, 0.03)], 3)
    stem = tube(stem_path, np.linspace(0.065, 0.04, len(stem_path)), 6, REG["stem"], roughness=0.15, seed=seed)
    m = Mesh.merge([body, stem])
    lo, _ = m.bounds()
    m = m.transformed(offset=(0, -lo[1], 0))
    return Model(name, "Pumpkin", m, (0, 0.03, 0), [collider("Box", (0.88, height, 0.88), (0, height / 2, 0))], "SmoothPlastic")


# Corn ------------------------------------------------------------------------------------------------


def corn_stalk(rng, base, H: float, broken=False) -> list[Mesh]:
    parts = []
    lean = np.array([rng.normal(0, 0.35), 0, rng.normal(0, 0.35)])
    if broken:
        knee = base + UP * H * 0.42 + lean * 0.3
        fall = normalize(np.array([rng.normal(), 0, rng.normal()])) * H * 0.45
        ctrl = [base, base + UP * H * 0.25, knee, knee + fall * 0.5 + UP * 0.3, knee + fall - UP * H * 0.25]
    else:
        ctrl = [base, base + UP * H * 0.35 + lean * 0.1, base + UP * H * 0.7 + lean * 0.45, base + UP * H + lean]
    path = spline(ctrl, 2)
    parts.append(tube(path, np.linspace(0.13, 0.05, len(path)), 5, REG["corn"]))
    count = int(rng.integers(7, 10))
    az0 = rng.uniform(0, 2 * np.pi)
    for k in range(count):
        f = 0.12 + 0.68 * k / (count - 1)
        p0 = along(path, f)
        az = az0 + k * np.pi + rng.uniform(-0.6, 0.6)
        d = np.array([np.cos(az), 0, np.sin(az)])
        L = rng.uniform(2.0, 3.3) * (1 - abs(f - 0.45) * 0.6)
        s = np.linspace(0, 1, 7)
        droop = rng.uniform(0.7, 1.0) + (0.4 if broken else 0)
        pts = p0 + np.outer(s * L * 0.85, d) + np.outer(L * (0.55 * s - droop * s**2), UP)
        widths = 0.42 * np.sin(np.pi * (0.1 + 0.9 * s)) ** 0.6
        widths[-1] = 0.0
        side = np.cross(d, UP)
        parts.append(ribbon(pts, widths, side, REG["corn"], double=True, curl=0.12))
    if not broken:
        top = path[-1]
        for _ in range(5):
            d = normalize(np.array([rng.normal(0, 0.5), 1.0, rng.normal(0, 0.5)]))
            L = rng.uniform(0.7, 1.1)
            pts = np.array([top, top + d * L * 0.5, top + d * L + np.array([0, -0.15, 0])])
            parts.append(ribbon(pts, [0.07, 0.05, 0.0], np.cross(d, UP) + 1e-3, REG["husk"], double=True))
        ear_base = along(path, 0.5)
        az = az0 + np.pi / 2
        d = normalize(np.array([np.cos(az) * 0.55, 1.0, np.sin(az) * 0.55]))
        ear = np.array([ear_base, ear_base + d * 0.35, ear_base + d * 0.75, ear_base + d * 1.05])
        parts.append(tube(ear, [0.1, 0.16, 0.14, 0.05], 6, REG["husk"]))
    return parts


def corn_row(name: str, seed: int, length=9.2, stalks=4, missing=None, broken=None) -> Model:
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(stalks):
        z = -length / 2 + (k + 0.5) * length / stalks + rng.uniform(-0.35, 0.35)
        x = rng.uniform(-0.3, 0.3)
        H = rng.uniform(6.2, 8.4)
        if k == missing:
            continue
        parts += corn_stalk(rng, np.array([x, -0.3, z]), H, broken=(k == broken))
    return Model(name, "CornRow", Mesh.merge(parts), (0, 0, 0), [])


# Scarecrow -------------------------------------------------------------------------------------------


def tuft(rng, origin, direction, count, length, spread=0.5) -> list[Mesh]:
    out = []
    direction = normalize(direction)
    for _ in range(count):
        d = normalize(direction + rng.normal(0, spread, 3))
        L = length * rng.uniform(0.6, 1.1)
        o = np.asarray(origin, float) + rng.normal(0, 0.06, 3)
        pts = np.array([o, o + d * L * 0.5, o + d * L - UP * 0.06])
        side = np.cross(d, UP if abs(d[1]) < 0.9 else np.array([1.0, 0, 0]))
        out.append(ribbon(pts, [0.08, 0.06, 0.0], side, REG["straw"], double=True))
    return out


def surface_point(centre, radius, scale, amp, seed, freq, d):
    d = normalize(d)
    r = radius * (1 + amp * Noise3(seed, 10, freq)(d[None, :])[0])
    return np.asarray(centre, float) + d * r * np.asarray(scale, float)


def stitch(p, normal, along_dir, length, width=0.06) -> Mesh:
    """A short dark strip lying on a surface (eye crosses, the mouth)."""
    normal = normalize(normal)
    a = normalize(along_dir - normal * np.dot(along_dir, normal))
    side = np.cross(normal, a)
    p = np.asarray(p, float) + normal * 0.025
    pts = np.array([p - a * length / 2, p, p + a * length / 2])
    m = ribbon(pts, width, side, REG["felt"], double=False)
    if np.dot(m.n[0], normal) < 0:
        m = ribbon(pts, width, -side, REG["felt"], double=False)
    return m


def scarecrow() -> Model:
    rng = np.random.default_rng(1013)
    parts = []
    wood = REG["deadbark"]
    parts.append(tube([(0, -1, 0), (0.02, 4, 0), (0, 8.3, 0)], 0.2, 6, wood, roughness=0.1, seed=3))
    parts.append(tube([(-2.9, 6.1, 0.06), (0, 6.16, 0.06), (2.9, 6.08, 0.06)], 0.15, 6, wood, cap_start=True))

    # Shirt: a lumpy flannel torso with a ragged hem, and drooping sleeves along the crossbar.
    sides = 14
    hem = rng.uniform(-0.28, 0.04, sides + 1)
    ys = [3.7, 4.2, 5.0, 5.8, 6.35, 6.62]
    parts.append(loft([(0, y, 0) for y in ys], (1, 0, 0), (0, 0, 1), [1.05, 1.0, 0.95, 1.02, 1.0, 0.42], [0.55, 0.52, 0.5, 0.55, 0.52, 0.3], sides, REG["flannel"], jag=[hem, None, None, None, None, None], double=True))
    for side in (-1, 1):
        cuff = rng.uniform(-0.2, 0.05, 11)
        cs = [(side * 0.85, 6.15, 0.05), (side * 1.5, 6.08, 0.05), (side * 2.1, 6.0, 0.05), (side * 2.55, 5.95, 0.05)]
        parts.append(loft(cs, (0, 1, 0), (0, 0, 1), [0.44, 0.42, 0.4, 0.38], [0.42, 0.4, 0.38, 0.37], 10, REG["flannel"], jag=[None, None, None, cuff], double=True))
        parts += tuft(rng, (side * 2.6, 5.95, 0.05), (side, -0.35, 0), 9, 0.75)
    parts += tuft(rng, (0, 6.65, 0), (0, 1, 0), 8, 0.4, 0.8)
    parts += tuft(rng, (0, 3.6, 0), (0, -1, 0), 10, 0.55, 0.9)

    # Trousers, a rope belt, straw out of the cuffs.
    parts.append(loft([(0, 4.05, 0), (0, 3.6, 0)], (1, 0, 0), (0, 0, 1), [0.95, 0.9], [0.5, 0.48], 12, REG["denim"], double=True))
    for side in (-1, 1):
        cuff = rng.uniform(-0.22, 0.04, 11)
        legs = [(side * 0.45, 3.8, 0), (side * 0.47, 2.6, 0.02), (side * 0.46, 1.4, 0)]
        parts.append(loft(legs, (1, 0, 0), (0, 0, 1), [0.42, 0.39, 0.37], [0.4, 0.38, 0.36], 10, REG["denim"], jag=[None, None, cuff], double=True))
        parts += tuft(rng, (side * 0.46, 1.4, 0), (0, -1, 0), 7, 0.5, 0.6)
    ring = np.linspace(0, 2 * np.pi, 22)
    belt = np.stack([np.cos(ring) * 1.04, 3.86 + 0.03 * np.sin(ring * 3), np.sin(ring) * 0.57], -1)
    parts.append(tube(belt, 0.055, 5, REG["straw"], cap_end=False))

    # Sack head with a stitched face, tied at the neck.
    head_c, head_r, head_s, head_amp, head_seed, head_f = (0, 7.72, 0), 0.82, (1, 1.08, 0.95), 0.07, 77, 1.4
    parts.append(blob(head_c, head_r, REG["burlap"], head_s, head_amp, head_seed, 2, head_f))
    neck = np.stack([np.cos(ring) * 0.36, 7.02 + 0.02 * np.sin(ring * 4), np.sin(ring) * 0.31], -1)
    parts.append(tube(neck, 0.075, 5, REG["straw"], cap_end=False))
    for side in (-1, 1):
        d = np.array([side * 0.36, 0.22, -0.9])
        p = surface_point(head_c, head_r, head_s, head_amp, head_seed, head_f, d)
        n = normalize(p - np.asarray(head_c))
        for tilt in (1, -1):
            parts.append(stitch(p, n, np.array([1.0, tilt, 0]), 0.34))
    mouth = []
    for k in range(9):
        x = -0.36 + 0.09 * k
        d = np.array([x, -0.2 - 0.06 * np.cos(x * 4), -0.95])
        mouth.append(surface_point(head_c, head_r, head_s, head_amp, head_seed, head_f, d))
    mouth = np.array(mouth)
    centre = np.asarray(head_c, float)
    for k in range(len(mouth) - 1):
        mid = (mouth[k] + mouth[k + 1]) / 2
        parts.append(stitch(mid, mid - centre, mouth[k + 1] - mouth[k], np.linalg.norm(mouth[k + 1] - mouth[k]) * 1.05, 0.05))
    for k in range(1, len(mouth) - 1, 2):
        parts.append(stitch(mouth[k], mouth[k] - centre, np.array([0, 1.0, 0]), 0.16, 0.04))

    # Floppy felt hat, tipped back a little.
    hat = []
    segs = 26
    phi = np.linspace(0, 2 * np.pi, segs + 1)
    rad = np.array([0.5, 0.95, 1.4])
    droop = lambda r: -0.14 * ((r - 0.5) / 0.9) ** 1.5 * (1 + 0.6 * np.sin(2 * phi + 1))  # noqa: E731
    brim_v, brim_uv = [], []
    for r in rad:
        brim_v.append(np.stack([np.cos(phi) * r, 8.42 + droop(r), np.sin(phi) * r], -1))
        brim_uv.append(REG["felt"].map(phi / (2 * np.pi), np.full(segs + 1, r / 1.4)))
    bv = np.concatenate(brim_v)
    buv = np.concatenate(brim_uv)
    w = segs + 1
    bf = []
    for i in range(len(rad) - 1):
        for j in range(segs):
            a, b, c, d = i * w + j, i * w + j + 1, (i + 1) * w + j, (i + 1) * w + j + 1
            bf += [(a, c, b), (b, c, d)]
    bf = np.array(bf)
    top_brim = Mesh(bv, np.zeros_like(bv), buv, bf)
    if smooth_normals(top_brim.v, top_brim.f, weld=False)[:, 1].mean() < 0:
        top_brim = Mesh(bv, np.zeros_like(bv), buv, bf[:, ::-1])
    top_brim.n = smooth_normals(top_brim.v, top_brim.f, weld=False)
    under = Mesh(top_brim.v - np.array([0, 0.05, 0]), -top_brim.n, top_brim.uv.copy(), top_brim.f[:, ::-1])
    hat += [top_brim, under]
    hat.append(loft([(0, 8.36, 0), (0, 8.8, 0), (0, 9.12, 0)], (1, 0, 0), (0, 0, 1), [0.64, 0.6, 0.52], [0.62, 0.58, 0.5], 16, REG["felt"], cap_end=True))
    hat_m = Mesh.merge(hat)
    pivot = np.array([0, 8.6, 0])
    hat_m = hat_m.transformed(rot_z(0.1) @ rot_x(0.14), offset=(0, 0, 0))
    hat_m.v += pivot - (rot_z(0.1) @ rot_x(0.14)) @ pivot
    parts.append(hat_m)

    # A crow on the right arm.
    crow_c = np.array([2.05, 6.66, 0.05])
    parts.append(blob(crow_c, 0.22, REG["felt"], (0.8, 0.85, 1.6), 0.05, 501, 1))
    head = crow_c + np.array([0, 0.24, -0.3])
    parts.append(blob(head, 0.14, REG["felt"], (1, 1, 1.1), 0.05, 502, 1))
    parts.append(tube([head + np.array([0, -0.02, -0.12]), head + np.array([0, -0.05, -0.32])], [0.05, 0.005], 4, REG["felt"]))
    tail = np.array([crow_c + np.array([0, 0.02, 0.3]), crow_c + np.array([0, -0.06, 0.55]), crow_c + np.array([0, -0.12, 0.72])])
    parts.append(ribbon(tail, [0.2, 0.22, 0.16], np.array([1.0, 0, 0]), REG["felt"], double=True))
    for dx in (-0.08, 0.08):
        parts.append(tube([crow_c + np.array([dx, -0.12, 0]), crow_c + np.array([dx, -0.3, -0.02])], 0.025, 3, REG["felt"], cap_end=False))

    m = Mesh.merge(parts)
    return Model("Scarecrow", "Scarecrow", m, (0, 0, 0), [collider("Box", (0.45, 9.3, 0.45), (0, 3.65, 0)), collider("Box", (2.0, 2.9, 1.0), (0, 5.1, 0))])


# The whole set -------------------------------------------------------------------------------------


def build_all() -> list[Model]:
    return [
        pine("Pine1", 11, 30, "pine_dark", tiers=7, width=0.95),
        pine("Pine2", 12, 26, "pine_light", tiers=6, width=1.08),
        pine("Pine3", 13, 33, "pine_dark", tiers=8, width=0.85, stubs=5),
        broadleaf("Autumn1", 21, 22, ["leaf_orange", "leaf_gold"]),
        broadleaf("Autumn2", 22, 24, ["leaf_red", "leaf_orange"], branches=5),
        broadleaf("Autumn3", 23, 21, ["leaf_gold", "leaf_orange"]),
        broadleaf("AutumnBare1", 24, 22, ["leaf_orange", "leaf_red"], bare=True, branches=5),
        front_oak(),
        dead("Dead1", 31, 20),
        dead("Dead2", 32, 22),
        bush("Bush1", 41, "bush"),
        bush("Bush2", 42, "bush"),
        bush("BushRed", 43, "leaf_red"),
        rock_model("Rock1", 51, [((0, 0, 0), (1.3, 0.95, 1.1))]),
        rock_model("Rock2", 52, [((0, 0, 0), (1.8, 0.55, 1.3))]),
        rock_model("Rock3", 53, [((0, 0, 0), (0.9, 0.75, 0.8)), ((1.2, -0.15, 0.5), (0.55, 0.5, 0.6)), ((-0.4, -0.2, 0.95), (0.45, 0.35, 0.4))]),
        pumpkin("Pumpkin1", 61, 0.78),
        pumpkin("Pumpkin2", 62, 0.95, ribs=9),
        corn_row("CornRow1", 71),
        corn_row("CornRow2", 72),
        corn_row("CornRow3", 73, missing=2, broken=0),
        scarecrow(),
    ]
