--!strict
-- Every sound the game plays, in one place.
--
-- Every entry has an original sound made for it in assets/sounds/ (built by
-- tools/soundgen/build.py). Roblox only plays audio the game's owner uploaded, or public
-- audio, so upload them once and this file fills itself in:
--
--     ROBLOX_API_KEY=... python3 tools/soundgen/upload.py --user-id <your user id>
--
-- (see assets/sounds/README.md, which also covers uploading by hand in Studio). Until then a
-- blank Id is silently skipped, so the game runs fine without audio; the "rbxasset://" ids
-- are sounds that ship with Roblox and play straight away. To use a Creator Store sound
-- instead, paste its "rbxassetid://<number>" over the Id; the Hint says what to search for.

export type SoundDef = {
	Id: string,
	Volume: number,
	Looped: boolean?,
	Speed: number?,
	Hint: string?,
}

local Sounds: { [string]: SoundDef } = {
	-- Ambience (looped)
	NightAmbience = { Id = "rbxassetid://101723887267505", Volume = 0.35, Looped = true, Hint = "night crickets field ambience" },
	WindAmbience = { Id = "rbxassetid://105499008651384", Volume = 0.25, Looped = true, Hint = "low wind outside" },
	HouseHum = { Id = "rbxassetid://97682172576628", Volume = 0.15, Looped = true, Hint = "fridge hum / room tone" },
	FireCrackle = { Id = "rbxassetid://70775469272374", Volume = 0.4, Looped = true, Hint = "fireplace crackle" },
	TVStatic = { Id = "rbxassetid://100327584870492", Volume = 0.2, Looped = true, Hint = "tv static / quiet tv" },
	Generator = { Id = "rbxassetid://82319362207645", Volume = 0.5, Looped = true, Hint = "generator running loop" },
	DreadDrone = { Id = "rbxassetid://106050739536520", Volume = 0.3, Looped = true, Hint = "dark ambient drone" },
	ChaseMusic = { Id = "rbxassetid://117608641226991", Volume = 0.5, Looped = true, Hint = "tense chase music" },
	Heartbeat = { Id = "rbxassetid://114020575770530", Volume = 0.6, Looped = true, Hint = "heartbeat loop" },
	Rain = { Id = "rbxassetid://81208820715013", Volume = 0.3, Looped = true, Hint = "light rain loop" },

	-- One-shots
	DoorOpen = { Id = "rbxassetid://97116809070373", Volume = 0.5, Hint = "wooden door open creak" },
	DoorClose = { Id = "rbxassetid://74118371206702", Volume = 0.5, Hint = "door close" },
	DoorLocked = { Id = "rbxassetid://123169285898533", Volume = 0.5, Hint = "locked door handle rattle" },
	Lock = { Id = "rbxassetid://139769415029220", Volume = 0.6, Hint = "deadbolt lock click" },
	Knock = { Id = "rbxassetid://99104125390239", Volume = 0.9, Hint = "three knocks on wooden door" },
	Bang = { Id = "rbxassetid://123975727193433", Volume = 1, Hint = "banging on door" },
	GlassBreak = { Id = "rbxassetid://137097575995271", Volume = 0.9, Hint = "window glass break" },
	PickUp = { Id = "rbxassetid://120147075027151", Volume = 0.25, Hint = "cloth / item pickup" },
	PhoneBuzz = { Id = "rbxassetid://72012133059639", Volume = 0.5, Hint = "phone vibrate" },
	PhoneRing = { Id = "rbxassetid://135949736497711", Volume = 0.6, Hint = "cell phone ringtone" },
	LandlineRing = { Id = "rbxassetid://90794694575976", Volume = 0.7, Hint = "old telephone ring" },
	DialTone = { Id = "rbxassetid://110730161732846", Volume = 0.4, Hint = "phone dial tone" },
	Microwave = { Id = "rbxassetid://94721930336595", Volume = 0.5, Hint = "microwave running" },
	MicrowaveDing = { Id = "rbxassetid://112792210071105", Volume = 0.6, Hint = "microwave ding" },
	PowerDown = { Id = "rbxassetid://103657561558802", Volume = 0.8, Hint = "power outage / electricity shut down" },
	PowerUp = { Id = "rbxassetid://127763216739541", Volume = 0.6, Hint = "lights turning on buzz" },
	PullCord = { Id = "rbxassetid://99591889695413", Volume = 0.7, Hint = "engine pull start" },
	Match = { Id = "rbxassetid://91776159917884", Volume = 0.6, Hint = "match strike" },
	Footsteps = { Id = "rbxassetid://123391251384743", Volume = 0.5, Hint = "one heavy boot step on dirt" },
	Stinger = { Id = "rbxassetid://82865913537831", Volume = 0.8, Hint = "horror stinger / jumpscare hit" },
	Gasp = { Id = "rbxassetid://139067801124209", Volume = 0.7, Hint = "person gasping for air" },
	Siren = { Id = "rbxassetid://107673649974931", Volume = 0.6, Hint = "distant police siren" },
	TruckIdle = { Id = "rbxassetid://92679613226256", Volume = 0.4, Looped = true, Hint = "old truck idling" },
	Owl = { Id = "rbxassetid://75714109567308", Volume = 0.4, Hint = "owl hoot" },
	Hens = { Id = "rbxassetid://113126710178238", Volume = 0.4, Hint = "chickens clucking" },
	-- The drive in.
	CarEngine = { Id = "rbxassetid://86364881247150", Volume = 0.45, Looped = true, Hint = "car interior engine hum / road noise" },
	CarRadio = { Id = "rbxassetid://72856629891207", Volume = 0.25, Looped = true, Hint = "quiet country song on an old car radio" },
	TireBlowout = { Id = "rbxassetid://77254268798228", Volume = 1, Hint = "tire blowout bang" },
	EngineCrank = { Id = "rbxassetid://120171772060039", Volume = 0.6, Hint = "car engine cranking but not starting" },
	Hazards = { Id = "rbxassetid://139064660124679", Volume = 0.15, Hint = "car hazard light ticking" },
	RadioStatic = { Id = "rbxassetid://137796593756516", Volume = 0.45, Hint = "car radio static burst" },
	Doorbell = { Id = "rbxassetid://121032253304174", Volume = 0.7, Hint = "old two-tone doorbell" },
	MachineBeep = { Id = "rbxassetid://131644058027607", Volume = 0.6, Hint = "answering machine beep" },
	-- Farm animals, played out in the world by client/Livestock.
	Moo = { Id = "rbxassetid://115173834921761", Volume = 0.7, Hint = "cow moo" },
	Whinny = { Id = "rbxassetid://112217555807925", Volume = 0.6, Hint = "horse whinny / nicker" },
	PigGrunt = { Id = "rbxassetid://115031979271043", Volume = 0.5, Hint = "pig grunt / oink" },
	Bleat = { Id = "rbxassetid://104400735221931", Volume = 0.5, Hint = "sheep bleat" },
	Cluck = { Id = "rbxassetid://98814306212665", Volume = 0.45, Hint = "single chicken cluck" },
	-- Round the farm, played by client/Soundscape.
	Crow = { Id = "rbxassetid://71988212343924", Volume = 0.4, Hint = "crow caw" },
	Coyote = { Id = "rbxassetid://87239862496912", Volume = 0.55, Hint = "distant coyotes howling and yipping" },
	Creak = { Id = "rbxassetid://100736160439854", Volume = 0.35, Hint = "old house creak / floorboard settling" },
	Rooster = { Id = "rbxassetid://101535965882769", Volume = 0.5, Hint = "distant rooster crowing" },
	-- Dale, also client/Soundscape (Footsteps above are his boots).
	Whistle = { Id = "rbxassetid://113280740226681", Volume = 0.5, Hint = "man whistling a slow tune" },
	LanternCreak = { Id = "rbxassetid://118317748692645", Volume = 0.25, Hint = "lantern handle squeak" },
	ClothRustle = { Id = "rbxassetid://94750785482483", Volume = 0.4, Hint = "clothes rustle" },
	PourFood = { Id = "rbxassetid://125318281366038", Volume = 0.5, Hint = "pouring dry food in bowl" },
	Typewriter = { Id = "rbxasset://sounds/clickfast.wav", Volume = 0.08, Hint = "typewriter key" },
	UIClick = { Id = "rbxasset://sounds/button.wav", Volume = 0.3 },
}

return Sounds
