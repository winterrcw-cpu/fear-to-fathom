# Wrenfield Farm assets

This folder holds the 3D models and the landscape that the game is built to use. All of it is made by the scripts in `tools/assetgen/`, so nothing here is hand-made or downloaded.

You don't have to import any of it. If the models or the landscape are missing, the game falls back to its part-built trees and props and to its built-in code terrain. It's still playable, it just looks plainer.

```
models/WrenfieldMeshes.obj + .mtl + WrenfieldAtlas.png   the 22 models, one texture atlas
models/WrenfieldMeshes.glb                               the same models as one glTF file
models/models.json                                       size, triangle count and kind of each
terrain/heightmap.png, colormap.png                      the landscape, for the Terrain Editor
terrain/flipped/                                         the same two images upside down (see below)
terrain/terrain_preview.png                              a labelled top-down map of the landscape
previews/                                                renders of every model and two test scenes
```

## The models

| Kind | Models | Used for |
| --- | --- | --- |
| Pine | Pine1–3 | The woods and the far treeline |
| Autumn | Autumn1–3, AutumnBare1 | Red, orange and yellow trees, some with no leaves left |
| FrontOak | FrontOak | The big oak in the front yard (the tire swing hangs from it) |
| Dead | Dead1–2 | Dead trees round the edge of the woods |
| Bush | Bush1, Bush2, BushRed | Undergrowth |
| Rock | Rock1–3 | Rocks in the woods, round the pond and past the fences |
| Pumpkin | Pumpkin1–2 | Pumpkins on the porch and in the patch (carved faces are added by the game) |
| CornRow | CornRow1–3 | The cornfield, laid out in rows |
| Scarecrow | Scarecrow | The scarecrow in the cornfield |

They're low-poly (33,000 triangles in all, no model over 4,000) and share one 1024×1024 texture.

### Importing the models

1. In Studio, open the place and go to **File → Import 3D**. (On older Studio versions it's in the **Avatar** tab as **Import 3D**.)
2. Pick `assets/models/WrenfieldMeshes.glb`. If that doesn't work, pick `WrenfieldMeshes.obj` instead. The `.mtl` file and `WrenfieldAtlas.png` must be in the same folder.
3. In the import window:
   - leave the scale at 1 (the models are already in studs);
   - leave **Y is up** (the default);
   - leave the importer's options to merge or anchor meshes off, so each model stays its own MeshPart.
4. Click **Import**. You get one Model called `WrenfieldMeshes` with a MeshPart (or a small Model) for each object, named `Pine1`, `Rock2` and so on.
5. Move `WrenfieldMeshes` into **ServerStorage**. Don't rename it or the parts inside.
6. Save the place.

When the server starts, the game looks for `WrenfieldMeshes` in ServerStorage, Workspace or ReplicatedStorage. If it's not in ServerStorage, the game moves it there. Then it places copies of the models round the farm.

Check the **Output** window for these messages:

- **No `[Meshes]` warning.** Every model was found.
- **"WrenfieldMeshes isn't in the place".** Nothing was imported, so the game uses its part-built scenery.
- **"Not found in WrenfieldMeshes".** The models listed weren't found. The game uses its part-built versions for those.
- **"wrong proportions".** The importer rotated or squashed those models, so they aren't used. Re-import with scale 1 and Y up.

The game gets each model's size and pivot from `src/server/Map/MeshManifest.luau`, which `build.py` writes. It scales the meshes itself. A mesh is only rejected if its proportions are off by more than about 8%.

## The landscape

The heightmap and colormap cover **1024 × 1024 studs** at 512 pixels, with the farm in the middle.

- The yard, house, barn, cornfield, driveway and road are flat.
- Rolling hills rise behind the woods.
- A ridge stands to the north-west, behind the house.
- The pond is a hollow that the game fills with water.

`terrain/terrain_preview.png` is a labelled map of it.

### Importing the landscape

1. Open **Terrain Editor** (Home tab → Editor), go to the **Import** tab.
2. Set **Position** to `30, 13.5, 0` and **Size** to `1024, 51, 1024`.
3. Choose `assets/terrain/heightmap.png` as the heightmap and `assets/terrain/colormap.png` as the colour map.
4. Click **Generate** (or **Import**) and wait for it to finish.
5. Save the place.

When the server starts, the game checks the imported terrain using the ridge as a landmark:

- **Found where expected.** The Output prints "Using the imported Wrenfield landscape". The game keeps your terrain. It then flattens the farm area, paints the yard, tracks, road and pond on top, and re-colours the materials for autumn.
- **Found in a mirrored spot.** Studio read the image upside down, and the Output warns that the landscape is flipped. For that test the game swaps in its built-in terrain. To fix it, clear the terrain in Studio and import the two images from `assets/terrain/flipped/` instead.
- **No terrain, or terrain without the ridge.** The game builds its own simpler terrain, as before.

The game only changes terrain while the game is running. Your saved place keeps whatever you imported.

### Colormap legend

The colormap uses Roblox's default terrain material colours:

| Colour (RGB) | Material | Where |
| --- | --- | --- |
| 106, 127, 63 | Grass | Fields, yard, hills |
| 115, 132, 74 | LeafyGrass | Leaf litter under the woods (tinted orange-brown in game) |
| 102, 92, 59 | Ground | Bare earth, the cornfield |
| 58, 46, 36 | Mud | Tracks and the pond bank |
| 102, 108, 111 | Rock | Steep slopes and the ridge |
| 115, 123, 107 | Asphalt | The county road |

## Making changes

Install the Python packages once:

```sh
pip install -r tools/assetgen/requirements.txt
```

Then rebuild everything:

```sh
python3 tools/assetgen/build.py
```

This rewrites everything in `assets/models/` and `assets/terrain/`, plus `src/server/Map/MeshManifest.luau`. Re-import the changed files into Studio afterwards.

- **Models.** Each model is a Python function in `tools/assetgen/models.py`. Shapes are built from the helpers in `meshlib.py`, and the textures are painted in `textures.py`. Every model has a fixed random seed, so a rebuild gives the same result unless you change something.
- **Landscape.** The landscape is made in `tools/assetgen/terrain.py`. If you move the ridge or the flat areas, update the `IMPORT` table at the top of `src/server/Map/Terrain.luau` to match.
