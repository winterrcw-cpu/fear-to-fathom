# Sounds

Every sound in the game, made from scratch for TOLD IN THE DARK by
[`tools/soundgen`](../../tools/soundgen). Nothing here is sampled or downloaded, so it's yours
to upload and use. Loops repeat without a seam.

Roblox only plays audio that the game's owner uploaded (or that is public), so these files
do nothing until you upload them. Until then each entry in `src/shared/Sounds.luau` is
blank and silently skipped.

## Uploading them (one command)

1. Make an Open Cloud API key: [create.roblox.com](https://create.roblox.com) → **Open Cloud → API Keys → Create API Key**.
   - Add the **Assets** API with the `asset:read` and `asset:write` permissions.
   - If a group owns the game, create the key for that group.
2. Find your Roblox user ID: the number in your profile's URL. For a group game, use the group's ID instead.
3. From the project folder, run:

   ```sh
   export ROBLOX_API_KEY=...        # keep this out of the repo
   python3 tools/soundgen/upload.py --user-id 12345678      # or --group-id ...
   ```

   The script:
   - uploads each `.ogg` file;
   - writes its `rbxassetid://` into `src/shared/Sounds.luau`;
   - records it in `assets/sounds/uploaded.json`.

   Running it again only uploads sounds that are new or were rebuilt. If Roblox's monthly
   audio upload limit stops it partway, a later run picks up where it left off.
4. Rebuild or re-sync the place (`rojo build` / `rojo serve`). Commit `Sounds.luau` and `uploaded.json`.

New audio passes through Roblox moderation first, so a sound can stay silent for a few minutes
after upload. Options:

- `--dry-run` lists what would be uploaded.
- `--apply-only` rewrites `Sounds.luau` from `uploaded.json` without uploading.
- Name sounds to upload only those: `upload.py --user-id 1 Knock Owl`.

## Uploading them by hand

1. In Studio, open **Window → Asset Manager** (or **Home tab → Asset Manager**), click **Import** and pick the `.ogg` files.
2. Right-click each one → **Copy Asset ID**. (In list view you can also select them all and copy the table of names and IDs.)
3. Paste it into the matching entry in `src/shared/Sounds.luau`, as `Id = "rbxassetid://<number>"`.

## Changing or adding a sound

Each sound is a short Python recipe in `tools/soundgen/`:

| File | What's in it |
| --- | --- |
| `ambience.py` | loops: night, wind, house, fire, TV, rain, engines |
| `foley.py` | doors, glass, the car, power, footsteps |
| `animals.py` | the animals, the coyotes, the gasp, Dale's whistle |
| `signals.py` | bells and beeps: phones, doorbell, microwave, siren |
| `music.py` | heartbeat, stinger, drone, chase music, the car radio song |

Edit a recipe and rebuild just that sound. You need Python 3 with numpy, plus ffmpeg:

```sh
python3 tools/soundgen/build.py Knock
python3 tools/soundgen/build.py Knock --preview /tmp/listen   # also writes an MP3 to play
```

Then run the uploader again; it re-uploads only what changed. A new recipe also needs an entry
with the same name in `Sounds.luau`.

## The sounds

| Sound | Length | What it is |
| --- | --- | --- |
| `Bang` | 1.1 s | A fist pounding on a door hard enough to rattle it in its frame. |
| `Bleat` | 2.1 s | A sheep's tremulous baa. |
| `CarEngine` | 8.0 s loop | Inside a moving car: engine drone, road roar, tyre hiss and the seams in the road. |
| `CarRadio` | 21.3 s loop | A slow country song on a crackly AM station: guitar, bass, brushes and a steel-guitar line. |
| `ChaseMusic` | 12.8 s loop | Run. Low pounding strings and drums at 150 bpm, high strings shrieking over the top. |
| `ClothRustle` | 0.9 s | Clothes rustling as you squeeze in among them. |
| `Cluck` | 1.8 s | A hen: buk, buk, buh-GAWK. |
| `Coyote` | 6.8 s | Coyotes way off past the fields: a couple of howls, then the yipping. |
| `Creak` | 2.1 s | The old house settling: a floorboard or a joist giving a slow groan. |
| `Crow` | 2.9 s | A crow on a fence post: three harsh caws. |
| `DialTone` | 5.0 s | A landline dial tone, through the earpiece. |
| `DoorClose` | 1.2 s | A short creak, the door meeting its frame, the latch catching. |
| `DoorLocked` | 1.2 s | Trying a locked door: the handle rattling, the bolt knocking against the strike. |
| `DoorOpen` | 2.1 s | The latch, then a long slow hinge creak. |
| `Doorbell` | 3.5 s | An old two-tone chime, heard ringing inside an empty house. |
| `DreadDrone` | 24.0 s loop | A dark bed of sound under the worst parts of the night. |
| `EngineCrank` | 2.0 s | Turning the key: the starter grinding the engine over, again and again, and nothing. |
| `FireCrackle` | 12.0 s loop | A wood fire: the low roar, crackles, pops and the odd hiss of sap. |
| `Footsteps` | 0.4 s | One heavy work boot coming down on packed dirt and old boards. |
| `Gasp` | 1.4 s | Gasping for air after holding your breath too long. |
| `Generator` | 4.0 s loop | A small petrol generator thumping away in the barn. |
| `GlassBreak` | 1.5 s | A window pane smashing in and the shards landing. |
| `Hazards` | 0.1 s | The hazard-light relay clicking under the dash. |
| `Heartbeat` | 3.0 s loop | A heart pounding in your ears, fast. |
| `Hens` | 6.0 s loop | The coop at dusk: a dozen hens muttering and settling on the roost. |
| `HouseHum` | 6.0 s loop | Room tone in an old farmhouse: the fridge, the wiring, the quiet. |
| `Knock` | 1.1 s | Three slow knocks on a wooden door. |
| `LandlineRing` | 3.1 s | An old rotary phone's bells: one long double-bell ring. |
| `LanternCreak` | 0.4 s | A lantern's wire bail squeaking as it swings. |
| `Lock` | 0.6 s | A deadbolt thrown home. |
| `MachineBeep` | 0.8 s | The answering machine's beep, from its little speaker. |
| `Match` | 1.6 s | A match struck on the box, flaring, then burning. |
| `Microwave` | 4.0 s loop | A microwave running: transformer hum, the fan, the turntable rumbling round. |
| `MicrowaveDing` | 2.0 s | The microwave's bell: ding. |
| `Moo` | 2.9 s | A cow lowing across the pasture. |
| `NightAmbience` | 30.0 s loop | Crickets all round in the grass, a breath of air, frogs way off by the pond. |
| `Owl` | 4.2 s | A great horned owl somewhere in the trees: hoo, h'hoo, hoo, hoo. |
| `PhoneBuzz` | 1.0 s | A phone on vibrate: bzzz, bzzz. |
| `PhoneRing` | 2.7 s | A cheerful marimba ringtone, played through a little phone speaker. |
| `PickUp` | 0.1 s | Picking something up: a soft grab and a little knock. |
| `PigGrunt` | 1.7 s | A pig grunting as it roots about. |
| `PourFood` | 2.1 s | Dry food pouring into a metal bowl. |
| `PowerDown` | 2.7 s | The breaker going: a clunk, every hum in the house winding down, then nothing. |
| `PowerUp` | 2.7 s | The lights coming back: a clunk, fluorescent tubes flickering on, then a steady buzz. |
| `PullCord` | 1.6 s | Yanking a generator's starter rope; the engine coughs and doesn't catch. |
| `RadioStatic` | 0.9 s | The car radio losing the station in a burst of static. |
| `Rain` | 10.0 s loop | Light rain on a tin roof and the yard. |
| `Rooster` | 3.7 s | A rooster on a farm down the road, crowing at first light. |
| `Siren` | 9.9 s | A police siren wailing up the county road, still a way off. |
| `Stinger` | 4.2 s | The scare hit: a low slam under a screech of strings, ringing off into the dark. |
| `TVStatic` | 4.0 s loop | An old set tuned to nothing: hiss, a little mains buzz, the faint CRT whine. |
| `TireBlowout` | 4.3 s | A front tyre blowing at speed, the rubber flapping, the car slewing onto the gravel. |
| `TruckIdle` | 4.0 s loop | An old V8 pickup idling rough, out on the drive. |
| `Whinny` | 2.8 s | A horse's whinny, quavering down, ending in a snort. |
| `Whistle` | 8.7 s | Dale, whistling a slow, wandering tune to himself as he walks the yard. |
| `WindAmbience` | 20.0 s loop | Low wind over open fields, swelling in gusts that whistle a little at the top. |
