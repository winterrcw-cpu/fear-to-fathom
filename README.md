# TOLD IN THE DARK — Episode 1: Wrenfield Farm

A short, single-player, first-person horror story game for Roblox.

You play Casey, a seventeen-year-old looking after their grandparents' farm for one weekend in October 2006. Most of the game is ordinary: chores, texts from Gran, a microwave dinner, locking up for the night. Then, at 1:17 AM, someone knocks on the front door.

The game is built like a "based on a true story" slow-burn horror game: a long calm build-up, a few choices that matter, and a short, tense final act.

## Features

- **Locked first-person camera** with head bob, crouching and a stamina-limited sprint.
- **A grainy VHS look**: color grading, bloom, blur, scanlines, film grain and a vignette.
- **Everyday chores** that move the story forward: feeding the cat, shutting in the hens, carrying firewood, lighting the fire and heating dinner.
- **A phone** (press TAB) with texts and calls from Gran, plus a working landline in the kitchen.
- **Subtitles** for all dialogue and inner thoughts.
- **Timed dialogue choices.** What you say through the door changes what happens next.
- **Hiding spots.** You can hide in two wardrobes and the pantry, and look out through the slats.
- **Holding your breath.** When he stands right outside your hiding spot, hold Space until he leaves.
- **A stalker AI** that walks routes through the house, opens doors, checks hiding spots, and chases you if he sees you. Your flashlight makes you easier to spot.
- **Four endings**, saved per player and shown on the main menu.
- **The whole map is built by code** when the server starts, so there are no models to import. That covers:
  - the farmhouse (shutters, gutters, chimney smoke, a furnished interior), barn and chicken coop;
  - rolling terrain with a pond, dirt tracks and the county road;
  - a pine and autumn woods with a far treeline, and a cornfield with a scarecrow;
  - a windmill, grain silo, old tractor, stone well, clothesline, hay bales, fences, power lines and a mailbox;
  - detailed cars and pickups.
- **Ambient motion.** The windmill turns, swings drift, washing flaps in the wind and the hall clock's pendulum swings. Each client animates these itself, so it costs no network traffic.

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

## Adding sounds (important)

Roblox only lets a game play audio that you own or that is public in the Creator Store. Because of that, almost every sound in `src/shared/Sounds.luau` starts **blank**. A blank sound is skipped, so the game runs without errors before you add any. It will feel much flatter, though: knocks, door creaks, the chase music and the heartbeat are a big part of the horror.

To add a sound:

1. In Studio, open **View → Toolbox → Audio**.
2. Search for the `Hint` text next to the sound (for example, "three knocks on wooden door").
3. Right-click a result → **Copy Asset ID**.
4. Paste it as the sound's `Id`, for example `Id = "rbxassetid://1234567890"`.

Start with these: `Knock`, `Bang`, `DoorOpen`, `DoorClose`, `DoorLocked`, `GlassBreak`, `Stinger`, `Heartbeat`, `ChaseMusic`, `DreadDrone`, `NightAmbience`, `PhoneRing`, `LandlineRing`, `PowerDown`, `Siren`.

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

The main menu also has a camera filter toggle and a mouse sensitivity setting.

## Story and endings (light spoilers)

<details>
<summary>Chapters</summary>

1. **Arrival (dusk).** Get into the house, settle in, do the evening chores. Something is standing out past the coop.
2. **Evening.** Gran calls. A pickup truck pulls up at the end of the drive with its lights on and just sits there. Lock up, close the curtains and go to bed.
3. **1:17 AM.** Knocking. A man on the porch says his truck went into a ditch and asks to use the phone. Then the power goes out, and the generator is in the barn.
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
src/shared/            ReplicatedStorage.Shared: Config, Remotes, Sounds, Items, Endings
src/server/            ServerScriptService.Server
  init.server.luau     Startup, menu, start/restart
  Map/                 Builds the farm + AI waypoint graph:
    House, HouseDetail   Farmhouse shell, rooms, furniture; trim, roof detail, clutter
    Outdoor              Porch, barn, coop, woodpile, story vehicles (rebuilt each restart)
    Terrain              Ground, hills, pond, tracks, road (built once per server)
    Nature, Props        Trees, corn, reeds; windmill, silo, fences, poles (built once,
                         into workspace.Scenery)
    Vehicles, Wardrobe   Car/pickup builders; the hiding-spot wardrobes
    Build                Part helpers, plus Build.Animate to tag a model to Spin or Sway
  Story/               Chapter1–4, Telephone, Props, Caught cinematic
  Stalker.luau         The man: pathing on the waypoint graph, sight, chase
  Director.luau        Server → client commands (subtitles, choices, fades, camera)
  Session.luau         One playthrough's state and story helpers
  Doors, Hiding, Interaction, Atmosphere, Audio, Progress
src/client/            StarterPlayerScripts.Client
  CameraController     First-person camera, head bob, cutscene overrides, hide view
  Movement, Interactor, ViewModel (held items + flashlight), Effects (VHS), Audio
  Ambient              Animates models tagged Spin/Sway (windmill, swings, clock)
  UI/                  HUD, phone, choice/narration/breath screens, menu, endings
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

## Status

The code passes `selene` linting and `rojo build`, but it **has not been play-tested in Studio yet**. Expect to adjust some positions, timings and AI tuning on a first run. If something errors, the Output window will show which script and line.
