"""The Wrenfield landscape as two images for Studio's terrain importer (Terrain Editor > Import):

  heightmap.png  8-bit greyscale, black = the bottom of the import region, white = the top
  colormap.png   one flat colour per terrain material (Roblox's colormap legend)

Import region (type these into the importer):  Position (30, 13.5, 0)   Size (1024, 51, 1024)
So each grey level is exactly 0.2 studs, grey 60 is y = 0, and the farm sits on grey 61 (y = 0.2);
the game shaves that last 0.2 off (Terrain.luau) so the yard is exactly level with the buildings.

Image orientation: column 0 is the west edge (x = -482), row 0 the edge at z = -512 (the road
side). If the hills come in mirrored, the game prints a warning in the Output window.

The farmyard, fields and road are flat; the woods inside the fence roll gently; outside the fence
the ground climbs into wooded hills, with the road running out through a valley east and west and
a tall ridge to the north-west.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

SIZE = 1024
RES = 512
CENTRE = (30.0, 0.0)
Y_BOTTOM, Y_SIZE = -12.0, 51.0
FLAT = 0.2
STEP = Y_SIZE / 255.0  # 0.2 studs per grey level

# Must match Terrain.luau ------------------------------------------------------------------------
BOUNDS = ((-110, -170), (170, 168))
FLAT_RECTS = [
    ((-110, -170), (170, -66)),  # fields, pasture, driveway, cornfield
    ((-72, -66), (128, 76)),  # the farmyard
    ((28, 36), (64, 98)),  # coop to where the figure stands
    ((-112, 10), (-62, 66)),  # round the pond
    ((-500, -178), (560, -140)),  # the county road
]
WOODS = [((-108, 76), (168, 166)), ((-108, -66), (-72, 74)), ((128, -58), (168, 74))]
ROAD_Z = -160
POND = ((-88, 38), 12)
# Landmark used by the game to check the import isn't mirrored (see Terrain.luau).
RIDGE_PEAK = (-160, 285)

# Roblox's terrain colormap legend (the default material colours).
LEGEND = {
    "Grass": (106, 127, 63),
    "LeafyGrass": (115, 132, 74),
    "Ground": (102, 92, 59),
    "Mud": (58, 46, 36),
    "Rock": (102, 108, 111),
    "Asphalt": (115, 123, 107),
}
# What they look like in game (Terrain.luau tints them for autumn); used for the preview only.
TINT = {
    "Grass": (88, 96, 56),
    "LeafyGrass": (116, 86, 52),
    "Ground": (92, 76, 60),
    "Mud": (70, 58, 46),
    "Rock": (102, 104, 100),
    "Asphalt": (54, 54, 56),
}


def grid():
    s = SIZE / RES
    x = CENTRE[0] - SIZE / 2 + (np.arange(RES) + 0.5) * s
    z = CENTRE[1] - SIZE / 2 + (np.arange(RES) + 0.5) * s
    return np.meshgrid(x, z)  # X[row, col], Z[row, col]: rows run along z


def rect_distance(X, Z, rect):
    (x0, z0), (x1, z1) = rect
    dx = np.maximum(np.maximum(x0 - X, 0), X - x1)
    dz = np.maximum(np.maximum(z0 - Z, 0), Z - z1)
    return np.hypot(dx, dz)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def value_noise(X, Z, cell: float, seed: int):
    """Smooth value noise on a world-space lattice."""
    rng = np.random.default_rng(seed)
    gx = (X - X.min()) / cell
    gz = (Z - Z.min()) / cell
    nx, nz = int(gx.max()) + 3, int(gz.max()) + 3
    lattice = rng.random((nz, nx))
    ix, iz = np.floor(gx).astype(int), np.floor(gz).astype(int)
    fx, fz = gx - ix, gz - iz
    fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    a = lattice[iz, ix]
    b = lattice[iz, ix + 1]
    c = lattice[iz + 1, ix]
    d = lattice[iz + 1, ix + 1]
    return (a * (1 - fx) + b * fx) * (1 - fz) + (c * (1 - fx) + d * fx) * fz


def fbm(X, Z, cell, octaves, seed, gain=0.5):
    total, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        total = total + amp * value_noise(X, Z, cell / 2**o, seed + o * 31)
        norm += amp
        amp *= gain
    return total / norm


def heights(X, Z):
    flat_d = np.min([rect_distance(X, Z, r) for r in FLAT_RECTS], axis=0)
    flat_mask = 1 - smoothstep(4, 24, flat_d)

    # Inside the fence: low rolling ground under the trees.
    woods = 4.5 * np.clip(fbm(X, Z, 46, 3, 7) - 0.3, 0, None) / 0.7

    # Outside the fence: hills that climb away from the farm.
    out_d = rect_distance(X, Z, BOUNDS)
    ramp = smoothstep(0, 150, out_d)
    hills = 4 + 26 * fbm(X, Z, 230, 3, 21) + 5 * fbm(X, Z, 60, 2, 44)
    # The north-west ridge: a long rise behind the woods, tallest at RIDGE_PEAK.
    px, pz = RIDGE_PEAK
    ridge = 22 * np.exp(-(((X - px) / 170) ** 2) - ((Z - pz) / 70) ** 2)
    ridge += 10 * np.exp(-(((X - (px + 150)) / 120) ** 2) - ((Z - (pz - 30)) / 60) ** 2)
    hills = hills + ridge
    # Lower, gentler country south of the road.
    hills = np.where(Z < ROAD_Z, hills * (0.45 + 0.25 * smoothstep(-500, -260, Z)), hills)
    # The road runs out through a valley.
    valley = smoothstep(20, 110, np.abs(Z - ROAD_Z))
    outer = hills * ramp * valley

    relief = np.where(out_d > 0, woods * (1 - ramp) + outer, woods)
    h = FLAT + (1 - flat_mask) * relief
    return np.clip(h, FLAT, Y_BOTTOM + Y_SIZE - 0.2)


def materials(X, Z, h):
    names = np.full(X.shape, "Grass", dtype=object)
    leaf_noise = fbm(X, Z, 24, 3, 91)
    edge_noise = fbm(X, Z, 60, 3, 92)
    woods_d = np.min([rect_distance(X, Z, r) for r in WOODS], axis=0)
    out_d = rect_distance(X, Z, BOUNDS)
    # Leaf litter under the woods and the treeline beyond the fence, fading out ragged.
    leafy = (woods_d < 2 + 10 * leaf_noise) | ((out_d > 0) & (out_d < 40 + 70 * edge_noise + 20 * leaf_noise))
    names[leafy] = "LeafyGrass"
    # Scattered drifts of leaves further out, under the hillside trees.
    names[(fbm(X, Z, 40, 3, 93) > 0.66) & (out_d > 0)] = "LeafyGrass"
    # Rock breaks through only where it's steep, and patchily.
    gz, gx = np.gradient(h, SIZE / RES)
    slope = np.hypot(gx, gz)
    names[(slope > 0.3 + 0.25 * fbm(X, Z, 20, 2, 57)) & (out_d > 0)] = "Rock"
    names[(fbm(X, Z, 30, 2, 55) > 0.8) & (out_d > 30)] = "Ground"
    return names


def paint_paths(img: Image.Image):
    """Driveway, footpaths, the farm track, mud and the road, drawn onto the colormap (these
    match the strips Terrain.luau lays; the game redraws them on the flat ground either way)."""
    d = ImageDraw.Draw(img)
    s = RES / SIZE

    def px(x, z):
        return ((x - (CENTRE[0] - SIZE / 2)) * s, (z - (CENTRE[1] - SIZE / 2)) * s)

    def rect(x0, z0, x1, z1, colour):
        d.rectangle([px(x0, z0), px(x1, z1)], fill=colour)

    def strip(a, b, width, colour):
        d.line([px(*a), px(*b)], fill=colour, width=max(1, int(round(width * s))))

    def disc(x, z, r, colour):
        (cx, cz), rr = px(x, z), r * s
        d.ellipse([cx - rr, cz - rr, cx + rr, cz + rr], fill=colour)

    G, M, A = LEGEND["Ground"], LEGEND["Mud"], LEGEND["Asphalt"]
    rect(-482, ROAD_Z - 9, 542, ROAD_Z + 9, G)
    rect(-482, ROAD_Z - 6.5, 542, ROAD_Z + 6.5, A)
    rect(-16.5, -156, -7.5, -28, G)  # driveway
    rect(-31, -60, -7, -28, G)  # parking
    strip((34, -8), (58, 30), 5, G)
    strip((34, -8), (48, -2), 3, G)
    strip((42, 28), (38, 41), 3, G)
    strip((58, 2), (94, -64), 6, G)
    strip((94, -64), (94, -140), 5, G)
    for x, z, r in [(48, -2, 6), (38, 38, 5), (56, 30, 7), (32, -8, 4), (-50, -56, 5), (-6, 66, 4), (-58, -6, 4)]:
        disc(x, z, r, G)
    disc(56, 30, 6, M)
    (cx, cz), r = POND
    disc(cx, cz, r + 4, M)


def to_grey(h):
    return np.clip(np.round((h - Y_BOTTOM) / STEP), 0, 255).astype(np.uint8)


def sample(h, x, z):
    s = SIZE / RES
    col = int((x - (CENTRE[0] - SIZE / 2)) / s)
    row = int((z - (CENTRE[1] - SIZE / 2)) / s)
    return float(h[row, col])


def preview(h, names_img: Image.Image) -> Image.Image:
    """Shaded relief in game colours, with the farm's buildings and fence outlined."""
    legend_to_tint = {LEGEND[k]: TINT[k] for k in LEGEND}
    cm = np.asarray(names_img).reshape(-1, 3)
    tinted = np.array([legend_to_tint.get(tuple(c), (88, 96, 56)) for c in map(tuple, cm)], np.float32).reshape(RES, RES, 3)
    gz, gx = np.gradient(h, SIZE / RES)
    n = np.dstack([-gx * 3, np.ones_like(h), -gz * 3])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    light = np.array([-0.6, 0.7, -0.4])
    light /= np.linalg.norm(light)
    shade = np.clip(n @ light, 0, 1) * 0.75 + 0.35
    img = Image.fromarray(np.clip(tinted * shade[..., None], 0, 255).astype(np.uint8)).resize((RES * 2, RES * 2), Image.BICUBIC)
    # Shown with +Z (the woods) at the top and the road along the bottom, like a map.
    d = ImageDraw.Draw(img)
    s = 2 * RES / SIZE

    def px(x, z):
        return ((x - (CENTRE[0] - SIZE / 2)) * s, (z - (CENTRE[1] - SIZE / 2)) * s)

    for (x0, z0), (x1, z1), colour in [((-30, -20), (30, 20), (230, 226, 210)), ((56, 18), (92, 42), (150, 50, 40)), ((34, 44), (42, 50), (200, 190, 160)), ((106, 34), (118, 46), (180, 180, 176))]:
        d.rectangle([px(x0, z0), px(x1, z1)], outline=colour, width=2)
    d.rectangle([px(*BOUNDS[0]), px(*BOUNDS[1])], outline=(255, 255, 255), width=1)
    (cx, cz), r = POND
    d.ellipse([px(cx - r, cz - r), px(cx + r, cz + r)], fill=(34, 44, 38))
    img = img.transpose(Image.FLIP_TOP_BOTTOM)
    d = ImageDraw.Draw(img)
    for text, xy in [("+Z (woods behind the house)", (430, 8)), ("-Z", (505, 1004)), ("county road", (24, 648)), ("ridge", (300, 212)), ("pond", (366, 444))]:
        d.text(xy, text, fill=(255, 255, 255))
    return img


def build(out_dir: Path):
    X, Z = grid()
    h = heights(X, Z)
    names = materials(X, Z, h)
    colormap = np.zeros((RES, RES, 3), np.uint8)
    for name, colour in LEGEND.items():
        colormap[names == name] = colour
    cm_img = Image.fromarray(colormap, "RGB")
    paint_paths(cm_img)
    grey = to_grey(h)
    Image.fromarray(grey, "L").save(out_dir / "heightmap.png", optimize=True)
    cm_img.save(out_dir / "colormap.png", optimize=True)
    # The same pair flipped top to bottom, in case Studio's importer lays the images the other
    # way up (the game warns in the Output window if it finds the ridge in the wrong place).
    flipped = out_dir / "flipped"
    flipped.mkdir(exist_ok=True)
    Image.fromarray(grey, "L").transpose(Image.FLIP_TOP_BOTTOM).save(flipped / "heightmap.png", optimize=True)
    cm_img.transpose(Image.FLIP_TOP_BOTTOM).save(flipped / "colormap.png", optimize=True)
    preview(grey.astype(np.float32) * STEP + Y_BOTTOM, cm_img).save(out_dir / "terrain_preview.png", optimize=True)
    px, pz = RIDGE_PEAK
    checks = {
        "ridge": sample(h, px, pz),
        "mirrored_z": sample(h, px, -pz),
        "mirrored_x": sample(h, 2 * CENTRE[0] - px, pz),
        "max": float(h.max()),
        "farm": sample(h, 0, -40),
    }
    print("terrain:", {k: round(v, 2) for k, v in checks.items()})
    return checks
