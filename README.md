# TOLD IN THE DARK — Episode 1: Wrenfield Farm

A short, single-player, first-person horror story game for Roblox.

You play Casey, a seventeen-year-old driving to their gran's for the weekend in October 2006. Gran's shortcut takes Casey down County Road 9, where a tire blows out beside an old farm just after sunset. There's no signal and nobody answers the door, but the side door's open and the phone works, so Casey stays the night. Most of the evening is ordinary: feeding the animals, a microwave dinner, locking up. But the Wrens have been gone a week, their hired man still sleeps in the barn, and the house is full of things that don't add up. Then, at 1:17 AM, someone knocks on the front door.

The game is built like a "based on a true story" slow-burn horror game: a long calm build-up, a few choices that matter, and a short, tense final act.

## Features

- **Locked first-person camera** with head bob, crouching and a stamina-limited sprint.
- **A grainy VHS look**: color grading, bloom, blur, scanlines, film grain and a vignette.
- **An opening drive.** The game starts behind the wheel at sunset, until the tire blows and the car limps onto the shoulder.
- **Everyday chores** that move the story forward: feeding the cat, shutting in the hens, carrying firewood, lighting the fire and heating dinner.
- **Clues to find.** A newspaper, a note on the fridge, a calendar, a farm journal and, later, the padlocked room in the barn. None are required, but they tell you who Dale is before he knocks.
- **A phone** (press TAB) with texts, plus the Wrens' landline in the kitchen for calling Gran or the sheriff. It rings once, too.
- **Subtitles** for all dialogue and inner thoughts.
- **Timed dialogue choices.** What you say through the door changes what happens next.
- **Hiding spots.** You can hide in two wardrobes and the pantry, and look out through the slats.
- **Holding your breath.** When he stands right outside your hiding spot, hold Space until he leaves.
- **A stalker AI**: Dale, the hired man, a tall farmer in a straw hat and overalls carrying a lantern and a hay hook. He walks routes through the house, opens doors, checks hiding spots, and chases you if he sees you. Your flashlight makes you easier to spot.
- **Living animals.** Cows and a calf in the pasture, pigs in the sty, sheep in the paddock, a horse and a cow in the barn stalls, and hens in the run. They graze, wander, keep together, step out of your way and turn their heads to watch you. At night they go to their sheds. When Dale comes near, they bolt. Each client animates them itself, so they cost no network traffic.
- **Four endings**, saved per player and shown on the main menu.
- **A second chance when he catches you.** A "He caught you." screen lets you:
  - get back up where you fell (with the Second Wind game pass);
  - try again from the last checkpoint;
  - give up and take the Caught ending.
- **Two game passes**: Second Wind (revive) and Unseen (60 seconds of invisibility). See [Game passes](#game-passes).
- **Phone and tablet controls**: drag to look, Roblox's thumbstick to move, and on-screen buttons for everything else.
- **The whole map is built by code** when the server starts, so it works with nothing imported. That covers:
  - the farmhouse (shutters, gutters, chimney smoke, a furnished interior);
  - the barn, with horse stalls, a feed room, a hay loft and Dale's padlocked tack room;
  - a chicken coop and run, a smokehouse, a pig sty, a sheep paddock and shed, and a cattle shed with a stock tank;
  - rolling terrain with a pond, dirt tracks and the county road;
  - a pine and autumn woods with a far treeline, and a cornfield with a scarecrow;
  - a windmill, grain silo, old tractor, stone well, clothesline, hay bales, fences, power lines and a mailbox;
  - detailed cars and pickups.
- **Optional 3D models and landscape.** Real tree, rock, corn, pumpkin and scarecrow meshes, plus a heightmap landscape with hills and a ridge, are in `assets/`. When you import them, the game uses them in place of the part-built versions. See [`assets/README.md`](assets/README.md).
- **Ambient motion.** The windmill turns, swings drift, washing flaps in the wind and the hall clock's pendulum swings. Each client animates these itself, so it costs no network traffic.
- **Original sound design.** All 56 sounds were made from scratch for this game and are in `assets/sounds/`, ready to upload. They include:
  - the night and the wind, the fire, the house humming and settling;
  - the doors, the knocks, the breaking glass and the deadbolt;
  - the car, the generator, the phones and the doorbell;
  - every animal;
  - the heartbeat, the scare stinger, the dread drone and the chase music;
  - an original country song on the car radio.
- **A soundscape that reacts.** Crows call by day. After dark there are owls in the trees and coyotes far off. Under a roof, the old boards creak around you. You can hear Dale before you see him: his boots, the squeak of his lantern, and the slow tune he whistles as he walks. He never whistles in a chase, and he breaks off mid-tune when he stops.

## Running it

### Quickest: open the prebuilt place

Open `build/TOLD_IN_THE_DARK.rbxlx` in Roblox Studio (File → Open from File) and press **Play**. This file is built from `src/` and only updates when someone rebuilds it (see Option B).

To change the code, use Rojo ([rojo.space](https://rojo.space), version 7.x) so your edits in `src/` reach Studio:

### Option A: Live sync (recommended while editing)

1. Install the Rojo plugin in Studio (Plugins → Manage Plugins, or from the Rojo website).
2. In this folder, run:
   ```sh
   rojo serve
   ```
3. In Studio, open a new **Baseplate** place, open the Rojo plugin and click **Connect**.
4. Delete the default `Baseplate` part and `SpawnLocation` from Workspace. The game builds its own map and ignores them, but they get in the way.
5. Press **Play**.

### Option B: Build a place file

```sh
rojo build -o build/TOLD_IN_THE_DARK.rbxlx
```

Open `build/TOLD_IN_THE_DARK.rbxlx` in Studio and press **Play**.

### Settings to change in Studio

- **Server size: 1 player.** This is a single-player story. Any extra player who joins a server is kicked with a message. To stop that from happening, set the server size to 1 in the experience's place settings once the game is published.
- **Optional: Studio access to API services.** Endings are saved with a DataStore. To test saving inside Studio, turn on *Game Settings → Security → Enable Studio Access to API Services*. Without it, endings are only remembered until the server closes. Nothing breaks.
- The lighting technology (Future) and `StreamingEnabled = false` are already set in `default.project.json`.

### Importing the 3D models and landscape (optional)

[`assets/README.md`](assets/README.md) has the steps. In short:

- **Models.** Use File → Import 3D with `assets/models/WrenfieldMeshes.glb`, and put the `WrenfieldMeshes` model in ServerStorage.
- **Landscape.** In the Terrain Editor's Import tab, load `heightmap.png` and `colormap.png` at Position `30, 13.5, 0` and Size `1024, 51, 1024`.
- **Then save the place.**

Skip either one and the game uses its built-in version. The previews in `assets/previews/` show what the models look like.

## Game passes

There are two passes:

| Pass | What it does |
| --- | --- |
| **Second Wind** | When he catches you, get back up right where you fell instead of going back to a checkpoint. 3 uses per night. You can't be seen for 6 seconds after getting up, and he's sent to the far side of the house or yard. |
| **Unseen** | Press **G** (or the UNSEEN button on a phone) to become invisible to him for 60 seconds. He can't see you, chases break off, and he walks right past a hiding spot you're in. It recharges after 3 minutes, and a timer shows in the top-right corner. |

Anyone who doesn't own a pass sees a buy button for it, in the main menu's **Game passes** panel, on the caught screen, and when they press G.

### Setting them up

1. Publish the game, then open the [Creator Dashboard](https://create.roblox.com/dashboard/creations) → your experience → **Monetization → Passes → Create a Pass**. Make one for each pass, give it an image and a price, and put it on sale.
2. Copy each pass's ID. It's the number in the pass's web address.
3. Paste the IDs into `src/shared/GamePasses.luau`:
   ```lua
   GamePasses.Revive = { Key = "Revive", Id = 123456789, ... }
   GamePasses.Vanish = { Key = "Vanish", Id = 987654321, ... }
   ```
4. Rebuild or re-sync, then publish again.

Things to know:

- **A pass with `Id = 0` is switched off in the live game.** It doesn't show anywhere.
- **In Studio, `StudioTestMode = true` makes every pass count as owned**, even before it exists, so you can test them. Set it to `false` to see what a player who hasn't bought anything sees. Purchases can't be finished in Studio.
- **To change the numbers**, edit the same file: revives per night, grace seconds, Unseen's length and recharge time, and its key.

## Checkpoints

When he catches you, the caught screen offers a retry from the last checkpoint:

- **Outside, after the power goes out (chapter 3).** You start again just inside the barn doors, and he starts back out by the woods.
- **Inside the house (chapter 4).** You start again in a bedroom away from where he got in, and he starts again just inside. His search starts over too.

Opening the door to him is an ending with no retry.

## Adding sounds (important)

Every sound has an original file in `assets/sounds/`. Roblox only plays audio that the game's owner uploaded (or that is public in the Creator Store), though, so the entries in `src/shared/Sounds.luau` stay **blank** until you upload them. A blank sound is skipped, so the game runs without errors before then, but it feels much flatter: knocks, creaks, the chase music and the heartbeat are a big part of the horror.

One command uploads them all and fills in `Sounds.luau`. You need an Open Cloud API key with the Assets API and your Roblox user ID:

```sh
export ROBLOX_API_KEY=...     # never commit this
python3 tools/soundgen/upload.py --user-id 12345678    # or --group-id for a group game
```

[`assets/sounds/README.md`](assets/sounds/README.md) has the steps for getting a key, the way to upload by hand in Studio instead, and a list of every sound. To use a Creator Store sound in place of one, paste its `rbxassetid://...` over the `Id`; the `Hint` says what to search for.

## Controls

| Key | Action |
| --- | --- |
| WASD / mouse | Move / look |
| Shift | Sprint (limited stamina) |
| Ctrl (hold) or C (toggle) | Crouch |
| E or left click | Interact (look at an object and use it) |
| TAB | Phone (texts, calls, objectives) |
| F | Flashlight (once you have it) |
| 1–4 / click | Choose a dialogue option |
| Space (hold) | Hold your breath while hiding |
| G | Unseen (game pass) |

The main menu also has a camera filter toggle and a mouse sensitivity setting.

**On a phone or tablet:**

- **Moving and looking.** Move with the thumbstick in the bottom-left. Drag anywhere else on the screen to look around.
- **Buttons.** The buttons on the right are USE, RUN (hold), CROUCH, LIGHT, PHONE and UNSEEN. Each appears only when it can be used.
- **Story screens.** Tap to move narration on. Hold the HOLD button to hold your breath.

## Story and endings (light spoilers)

<details>
<summary>Chapters</summary>

1. **Breakdown (sunset).** A blowout on County Road 9, full of roofing nails. No signal. Walk up to Wrenfield Farm for help. Nobody answers the bell, but the side door's open. Call Gran from the kitchen, then feed the animals and settle in. A man in a straw hat watches from the trees, and every animal on the farm turns to look at him.
2. **Evening.** The phone rings: Ed Pruitt from the next farm, asking after Walt and June and their hired man, Dale. A pickup pulls up behind your car with its lights on and just sits there. Lock up, close the curtains and go to bed.
3. **1:17 AM.** Knocking. Dale is on the porch. He saw your little red car. Then the power goes out, the generator in the barn is dry, and the gas is in the room he keeps padlocked.
4. **Inside.** If he gets in, hide, keep your flashlight off and hold your breath.

</details>

<details>
<summary>Endings</summary>

- **Blue Lights.** You called the sheriff when you had the chance and survived until help came.
- **The Long Night.** You survived, but nobody was coming.
- **Wrong Door.** You opened the door.
- **Caught.** He found you.

</details>

## Project layout

```
default.project.json   Rojo project: maps src/ into the place, sets Lighting/Workspace
src/shared/            ReplicatedStorage.Shared: Config, Remotes, Sounds, Items, Endings,
                       GamePasses (pass IDs and settings)
src/server/            ServerScriptService.Server
  init.server.luau     Startup, menu, start/restart, the Unseen key
  Map/                 Builds the farm + AI waypoint graph:
    Meshes, MeshManifest Finds the imported WrenfieldMeshes and places copies of them
    House, HouseDetail   Farmhouse shell, rooms, furniture; trim, roof detail, clutter
    Outdoor, BarnRooms   Porch, barn and its rooms, coop, smokehouse, woodpile, story
                         vehicles (rebuilt each restart)
    Farmyard, Livestock  Pens, sheds and troughs; the animal rigs (built once, into
                         workspace.Scenery)
    Terrain              Uses the imported landscape, or builds ground, hills, pond,
                         tracks and road itself (once per server)
    Nature, Props        Trees, corn, reeds; windmill, silo, fences, poles (built once,
                         into workspace.Scenery)
    Vehicles, Wardrobe   Car/pickup builders; the hiding-spot wardrobes
    Build                Part helpers, plus Build.Animate to tag a model to Spin or Sway
  Story/               Chapter1–4, Telephone, Props, Caught (the catch, caught screen,
                       revive and checkpoint resume)
  Passes.luau          Game pass ownership, purchases, revives left, invisibility timers
  Stalker.luau         Dale: his look, pathing on the waypoint graph, sight, chase
  Director.luau        Server → client commands (subtitles, choices, fades, camera)
  Session.luau         One playthrough's state and story helpers
  Doors, Hiding, Interaction, Atmosphere, Audio, Progress
src/client/            StarterPlayerScripts.Client
  CameraController     First-person camera, head bob, cutscene overrides, hide view
  Movement, Interactor, ViewModel (held items + flashlight), Effects (VHS), Audio
  Ambient              Animates models tagged Spin/Sway (windmill, swings, clock)
  Livestock            Animates the farm animals (models tagged Livestock)
  Soundscape           Crows, owls, coyotes and creaks round the player; Dale's boots,
                       lantern and whistling
  DriveIn              The opening drive: moves the car and rides the camera in it
  PassesClient         Pass ownership, buy prompts, the G key, Unseen's timer and tint
  TouchControls        Phone/tablet look-drag and on-screen buttons
  InputState           Sprint, breath and look input shared by keyboard and touch
  UI/                  HUD, phone, choice/narration/breath/caught screens, menu + pass
                       store, endings
assets/                3D models, landscape images and previews (see assets/README.md);
                       sounds/ has every sound, ready to upload (assets/sounds/README.md)
tools/assetgen/        Python scripts that generate the models, textures and landscape
tools/soundgen/        Python scripts that synthesize every sound (build.py), and upload
                       them and write their IDs into Sounds.luau (upload.py)
```

Most gameplay numbers (speeds, stamina, the stalker's sight range and chase speed, breath timing) are in `src/shared/Config.luau`.

### Tweaking the landscape

- Anything the story touches is rebuilt into `workspace.Map` on every restart.
- Static scenery is built once per server into `workspace.Scenery` and the Terrain.
- To look around without playing, press Play in Studio, then switch to the server view and fly the camera.
- To move things around:
  - **Woods.** `Terrain.Woods` sets where the woods are. The tree count is the `scatter(..., 250, ...)` call in `Nature.luau`.
  - **Cornfield.** `Nature.Cornfield` sets where the corn grows.
  - **Pond.** `Terrain.Pond` sets the pond's centre and size.
- Keep big props out of the stalker's walking routes. These are the outdoor edges in `Map/init.luau`.
- Keep the windows' view down the driveway to the road clear. The story uses it.
- **Making something move.** Give a model a `PrimaryPart` at its axis and call `Build.Animate(model, "Spin" | "Sway", speed, amount)`.
- **Animals.** Pens, herd sizes and coats are set in `Map/Farmyard.luau`. Each herd has a pen box, circles to walk round (`Avoid`) and a shed to go to at night. The story steers them with three `workspace` attributes:
  - `FarmMood` ("Day" or "Night");
  - `FarmStare` (a position every animal stops and stares at);
  - `HensIn` (sends the hens up the ramp into the coop).

## Status

The code passes `selene` linting and `rojo build`, but it **has not been play-tested in Studio yet**. That includes the opening drive, the animals, the game passes, the caught screen, the checkpoints, the phone controls, the imported models and landscape, and the soundscape. The sounds were checked by their waveforms and spectrograms, not yet heard in the game, so expect to adjust some `Volume`s in `Sounds.luau`.

Expect to adjust some positions, timings and AI tuning on a first run. If something errors, the Output window will show which script and line.
