"""Small mesh-building kit: triangle meshes with normals and atlas UVs, and the primitive shapes
every Wrenfield model is made from (tapered tubes, leaf ribbons, lumpy spheres, lathed shapes).

Conventions (match Roblox): Y is up, the front of a model faces -Z, one unit is one stud.
Triangles wind counter-clockwise seen from outside.
"""

from __future__ import annotations

import numpy as np

# Texture atlas ----------------------------------------------------------------------------------

ATLAS = 1024
TILE = 256
PAD = 8


class Region:
    """A rectangle of the texture atlas, in pixels from the top-left."""

    def __init__(self, x0: int, y0: int, w: int, h: int):
        self.x0, self.y0, self.w, self.h = x0, y0, w, h

    def map(self, u, v):
        """Map local (u, v) in [0, 1] (v = 0 at the region's top) to atlas UVs (v up, OBJ style)."""
        u = np.clip(np.asarray(u, float), 0.0, 1.0)
        v = np.clip(np.asarray(v, float), 0.0, 1.0)
        x = self.x0 + PAD + u * (self.w - 2 * PAD)
        y = self.y0 + PAD + v * (self.h - 2 * PAD)
        return np.stack([x / ATLAS, 1.0 - y / ATLAS], axis=-1)


def tile(col: int, row: int, sub: int | None = None) -> Region:
    if sub is None:
        return Region(col * TILE, row * TILE, TILE, TILE)
    half = TILE // 2
    return Region(col * TILE + (sub % 2) * half, row * TILE + (sub // 2) * half, half, half)


# The atlas layout. textures.py paints these.
REG = {
    "bark": tile(0, 0),
    "deadbark": tile(1, 0),
    "pine_dark": tile(2, 0),
    "pine_light": tile(3, 0),
    "leaf_orange": tile(0, 1),
    "leaf_red": tile(1, 1),
    "leaf_gold": tile(2, 1),
    "bush": tile(3, 1),
    "rock": tile(0, 2),
    "moss": tile(1, 2),
    "pumpkin": tile(2, 2),
    "stem": tile(3, 2),
    "corn": tile(0, 3),
    "husk": tile(1, 3),
    "burlap": tile(2, 3),
    "flannel": tile(3, 3, 0),
    "denim": tile(3, 3, 1),
    "straw": tile(3, 3, 2),
    "felt": tile(3, 3, 3),
}


# Mesh -------------------------------------------------------------------------------------------


def normalize(a):
    a = np.asarray(a, float)
    n = np.linalg.norm(a, axis=-1, keepdims=True)
    return a / np.where(n < 1e-12, 1.0, n)


class Mesh:
    def __init__(self, v=None, n=None, uv=None, f=None):
        self.v = np.zeros((0, 3)) if v is None else np.asarray(v, float).reshape(-1, 3)
        self.n = np.zeros((0, 3)) if n is None else np.asarray(n, float).reshape(-1, 3)
        self.uv = np.zeros((0, 2)) if uv is None else np.asarray(uv, float).reshape(-1, 2)
        self.f = np.zeros((0, 3), np.int64) if f is None else np.asarray(f, np.int64).reshape(-1, 3)
        assert len(self.v) == len(self.n) == len(self.uv), "v/n/uv length mismatch"

    @staticmethod
    def merge(parts: list["Mesh"]) -> "Mesh":
        parts = [p for p in parts if len(p.f)]
        if not parts:
            return Mesh()
        offsets = np.cumsum([0] + [len(p.v) for p in parts[:-1]])
        return Mesh(
            np.concatenate([p.v for p in parts]),
            np.concatenate([p.n for p in parts]),
            np.concatenate([p.uv for p in parts]),
            np.concatenate([p.f + o for p, o in zip(parts, offsets)]),
        )

    def transformed(self, rot=None, offset=(0, 0, 0)) -> "Mesh":
        r = np.eye(3) if rot is None else np.asarray(rot, float)
        return Mesh(self.v @ r.T + np.asarray(offset, float), self.n @ r.T, self.uv.copy(), self.f.copy())

    def bounds(self):
        return self.v.min(axis=0), self.v.max(axis=0)

    def clean(self) -> "Mesh":
        """Drop degenerate (zero-area) triangles."""
        a, b, c = self.v[self.f[:, 0]], self.v[self.f[:, 1]], self.v[self.f[:, 2]]
        area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
        return Mesh(self.v, self.n, self.uv, self.f[area > 1e-9])


def rot_y(a: float):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_x(a: float):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_z(a: float):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def face_normals(v, f):
    return np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])


def smooth_normals(v, f, weld=True):
    """Area-weighted vertex normals. `weld` averages vertices sharing a position (UV seams)."""
    fn = face_normals(v, f)
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, f[:, k], fn)
    if weld and len(v):
        _, inv = np.unique(np.round(v, 5), axis=0, return_inverse=True)
        inv = np.asarray(inv).reshape(-1)
        acc = np.zeros((inv.max() + 1, 3))
        np.add.at(acc, inv, n)
        n = acc[inv]
    return normalize(n)


def orient_outward(m: Mesh, centre) -> Mesh:
    """Flip all triangles if, on average, they face towards `centre` (for closed blobby shapes)."""
    fn = face_normals(m.v, m.f)
    mid = m.v[m.f].mean(axis=1)
    if np.sum(np.einsum("ij,ij->i", fn, mid - np.asarray(centre, float))) < 0:
        return Mesh(m.v, -m.n, m.uv, m.f[:, ::-1])
    return m


# Smooth 3D noise: a sum of random plane waves. Cheap, smooth and good enough for lumps.


class Noise3:
    def __init__(self, seed: int, waves: int = 10, base: float = 1.0):
        rng = np.random.default_rng(seed)
        self.dirs = normalize(rng.normal(size=(waves, 3)))
        self.freq = base * (1.6 ** (np.arange(waves) / 2.0))
        self.amp = 1.0 / (1.0 + np.arange(waves) * 0.6)
        self.phase = rng.uniform(0, 2 * np.pi, waves)
        self.norm = 1.0 / np.sqrt(np.sum(self.amp**2) / 2)

    def __call__(self, p):
        p = np.asarray(p, float)
        w = np.sin((p @ self.dirs.T) * self.freq + self.phase) * self.amp
        return np.clip(w.sum(axis=-1) * self.norm / 2.2, -1.5, 1.5)


# Primitives -------------------------------------------------------------------------------------


def _frames(path):
    t = np.gradient(path, axis=0)
    t = normalize(t)
    ref = np.array([1.0, 0, 0]) if abs(t[0, 0]) < 0.9 else np.array([0, 0, 1.0])
    n = [normalize(np.cross(t[0], ref))]
    for i in range(1, len(path)):
        prev = n[-1]
        cand = prev - t[i] * np.dot(prev, t[i])
        if np.linalg.norm(cand) < 1e-6:
            cand = normalize(np.cross(t[i], ref))
        n.append(normalize(cand))
    n = np.array(n)
    b = np.cross(t, n)
    return t, n, b


def tube(path, radii, sides: int, region: Region, cap_end=True, cap_start=False, v_scale=1.0, roughness=0.0, seed=0) -> Mesh:
    """A tube along `path` with a radius per point. UV u wraps around, v runs along the length."""
    path = np.asarray(path, float)
    radii = np.broadcast_to(np.asarray(radii, float), (len(path),))
    t, nrm, bin_ = _frames(path)
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)])
    total = max(s[-1], 1e-6)
    noise = Noise3(seed, 6, 2.0) if roughness else None
    ang = np.linspace(0, 2 * np.pi, sides + 1)
    ring = np.stack([np.cos(ang), np.sin(ang)], -1)
    verts, norms, uvs = [], [], []
    for i in range(len(path)):
        radial = ring[:, :1] * nrm[i] + ring[:, 1:] * bin_[i]
        r = radii[i]
        if noise is not None:
            r = r * (1 + roughness * noise(path[i] + radial * 0.7))[:, None]
        verts.append(path[i] + radial * r)
        norms.append(radial)
        uvs.append(region.map(ang / (2 * np.pi), np.full(sides + 1, min(1.0, s[i] / total * v_scale))))
    v = np.concatenate(verts)
    n = np.concatenate(norms)
    uv = np.concatenate(uvs)
    faces = []
    w = sides + 1
    for i in range(len(path) - 1):
        for j in range(sides):
            a, b, c, d = i * w + j, i * w + j + 1, (i + 1) * w + j, (i + 1) * w + j + 1
            faces += [(a, b, c), (b, d, c)]
    if cap_end:
        tip = path[-1] + t[-1] * radii[-1] * 0.6
        k = len(v)
        v = np.vstack([v, tip])
        n = np.vstack([n, t[-1]])
        uv = np.vstack([uv, region.map(0.5, min(1.0, v_scale))])
        last = (len(path) - 1) * w
        faces += [(last + j, last + j + 1, k) for j in range(sides)]
    if cap_start:
        tip = path[0] - t[0] * radii[0] * 0.6
        k = len(v)
        v = np.vstack([v, tip])
        n = np.vstack([n, -t[0]])
        uv = np.vstack([uv, region.map(0.5, 0.0)])
        faces += [(j, k, j + 1) for j in range(sides)]
    return Mesh(v, n, uv, np.array(faces)).clean()


_ICO_CACHE: dict[int, tuple[np.ndarray, np.ndarray]] = {}


def icosphere(subdiv: int):
    if subdiv in _ICO_CACHE:
        return _ICO_CACHE[subdiv]
    p = (1 + 5**0.5) / 2
    v = [(-1, p, 0), (1, p, 0), (-1, -p, 0), (1, -p, 0), (0, -1, p), (0, 1, p), (0, -1, -p), (0, 1, -p), (p, 0, -1), (p, 0, 1), (-p, 0, -1), (-p, 0, 1)]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    verts = [np.array(x, float) / np.linalg.norm(x) for x in v]
    for _ in range(subdiv):
        cache: dict[tuple[int, int], int] = {}

        def mid(a, b):
            key = (min(a, b), max(a, b))
            if key not in cache:
                m = verts[a] + verts[b]
                verts.append(m / np.linalg.norm(m))
                cache[key] = len(verts) - 1
            return cache[key]

        nf = []
        for a, b, c in f:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        f = nf
    out = (np.array(verts), np.array(f, np.int64))
    _ICO_CACHE[subdiv] = out
    return out


def blob(centre, radius: float, region: Region, scale=(1, 1, 1), amp=0.2, seed=0, subdiv=2, freq=1.4, flat_bottom=None) -> Mesh:
    """A lumpy sphere: foliage clumps, bushes, heads, rock cores."""
    dirs, f = icosphere(subdiv)
    noise = Noise3(seed, 10, freq)
    r = radius * (1 + amp * noise(dirs))
    p = dirs * r[:, None] * np.asarray(scale, float)
    if flat_bottom is not None:
        p[:, 1] = np.maximum(p[:, 1], flat_bottom)
    p = p + np.asarray(centre, float)
    uv = region.map(0.5 + 0.5 * dirs[:, 0] * 0.98, 0.5 - 0.5 * dirs[:, 1] * 0.98)
    m = Mesh(p, np.zeros_like(p), uv, f)
    m = orient_outward(m, centre)
    m.n = smooth_normals(m.v, m.f)
    return m.clean()


def lathe(profile_r, profile_y, segments: int, region: Region, radius_fn=None) -> Mesh:
    """Spin a profile (top to bottom) round the Y axis. radius_fn(phi, row) can wobble the radius."""
    profile_r = np.asarray(profile_r, float)
    profile_y = np.asarray(profile_y, float)
    rows = len(profile_r)
    phi = np.linspace(0, 2 * np.pi, segments + 1)
    verts, uvs = [], []
    for i in range(rows):
        r = profile_r[i] * (radius_fn(phi, i) if radius_fn else 1.0)
        verts.append(np.stack([r * np.cos(phi), np.full_like(phi, profile_y[i]), r * np.sin(phi)], -1))
        uvs.append(region.map(phi / (2 * np.pi), np.full_like(phi, i / (rows - 1))))
    v = np.concatenate(verts)
    uv = np.concatenate(uvs)
    w = segments + 1
    faces = []
    for i in range(rows - 1):
        for j in range(segments):
            a, b, c, d = i * w + j, i * w + j + 1, (i + 1) * w + j, (i + 1) * w + j + 1
            faces += [(a, c, b), (b, c, d)]
    m = Mesh(v, np.zeros_like(v), uv, np.array(faces)).clean()
    m = orient_outward(m, (0, float(profile_y.mean()), 0))
    m.n = smooth_normals(m.v, m.f)
    return m


def ribbon(path, widths, side, region: Region, double=True, curl=0.0) -> Mesh:
    """A flat strip along `path` (leaves, tassels, rags). `side` gives the width direction per point.
    `curl` lifts the edges so leaves have a gutter down the middle."""
    path = np.asarray(path, float)
    side = normalize(np.broadcast_to(np.asarray(side, float), path.shape))
    widths = np.broadcast_to(np.asarray(widths, float), (len(path),))
    t = normalize(np.gradient(path, axis=0))
    up = normalize(np.cross(side, t))
    left = path - side * widths[:, None] / 2 + up * curl * widths[:, None]
    right = path + side * widths[:, None] / 2 + up * curl * widths[:, None]
    k = len(path)
    v = np.empty((2 * k, 3))
    v[0::2], v[1::2] = left, right
    vv = np.repeat(np.linspace(0, 1, k), 2)
    uu = np.tile([0.0, 1.0], k)
    uv = region.map(uu, vv)
    faces = []
    for i in range(k - 1):
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        faces += [(a, b, c), (b, d, c)]
    faces = np.array(faces)
    m = Mesh(v, np.zeros_like(v), uv, faces)
    m.n = smooth_normals(m.v, m.f, weld=False)
    if not double:
        return m.clean()
    back = Mesh(v.copy(), -m.n, uv.copy(), faces[:, ::-1])
    return Mesh.merge([m, back]).clean()


def flat_shaded(m: Mesh) -> Mesh:
    """Unweld so each triangle has its own vertices and a face normal (faceted rocks)."""
    v = m.v[m.f].reshape(-1, 3)
    uv = m.uv[m.f].reshape(-1, 2)
    fn = normalize(face_normals(m.v, m.f))
    n = np.repeat(fn, 3, axis=0)
    f = np.arange(len(v)).reshape(-1, 3)
    return Mesh(v, n, uv, f)


def box(centre, size, region: Region, rot=None) -> Mesh:
    """An axis-aligned box (then optionally rotated about its centre). Each face maps the whole region."""
    sx, sy, sz = np.asarray(size, float) / 2
    corners = np.array([[x, y, z] for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)])
    quads = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    v, n, uv, f = [], [], [], []
    for q in quads:
        p = corners[list(q)]
        k = len(v)
        v += list(p)
        nn = normalize(np.cross(p[1] - p[0], p[2] - p[0]))
        n += [nn] * 4
        uv += list(region.map([0, 0, 1, 1], [1, 0, 0, 1]))
        f += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    m = Mesh(np.array(v), np.array(n), np.array(uv), np.array(f))
    m = orient_outward(m, (0, 0, 0))
    if rot is not None:
        m = m.transformed(rot)
    return m.transformed(offset=centre)
