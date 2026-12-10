--!strict
-- Every sound the game plays, in one place.
--
-- Roblox only plays audio you (or Roblox) own or that is public in the Creator Store,
-- so most entries are left blank for you to fill in. A blank Id is silently skipped,
-- so the game runs fine before you add any audio.
--
-- To fill one in: Studio > View > Toolbox > Audio, search for the hint, right-click a
-- result > "Copy Asset ID", and paste it as "rbxassetid://<number>".
-- "rbxasset://" ids are sounds that ship with the Roblox client and always work.

export type SoundDef = {
	Id: string,
	Volume: number,
	Looped: boolean?,
	Speed: number?,
	Hint: string?,
}

local Sounds: { [string]: SoundDef } = {
	-- Ambience (looped)
	NightAmbience = { Id = "", Volume = 0.35, Looped = true, Hint = "night crickets field ambience" },
	WindAmbience = { Id = "", Volume = 0.25, Looped = true, Hint = "low wind outside" },
	HouseHum = { Id = "", Volume = 0.15, Looped = true, Hint = "fridge hum / room tone" },
	FireCrackle = { Id = "", Volume = 0.4, Looped = true, Hint = "fireplace crackle" },
	TVStatic = { Id = "", Volume = 0.2, Looped = true, Hint = "tv static / quiet tv" },
	Generator = { Id = "", Volume = 0.5, Looped = true, Hint = "generator running loop" },
	DreadDrone = { Id = "", Volume = 0.3, Looped = true, Hint = "dark ambient drone" },
	ChaseMusic = { Id = "", Volume = 0.5, Looped = true, Hint = "tense chase music" },
	Heartbeat = { Id = "", Volume = 0.6, Looped = true, Hint = "heartbeat loop" },
	Rain = { Id = "", Volume = 0.3, Looped = true, Hint = "light rain loop" },

	-- One-shots
	DoorOpen = { Id = "", Volume = 0.5, Hint = "wooden door open creak" },
	DoorClose = { Id = "", Volume = 0.5, Hint = "door close" },
	DoorLocked = { Id = "", Volume = 0.5, Hint = "locked door handle rattle" },
	Lock = { Id = "rbxasset://sounds/clickfast.wav", Volume = 0.6, Hint = "deadbolt lock click" },
	Knock = { Id = "", Volume = 0.9, Hint = "three knocks on wooden door" },
	Bang = { Id = "", Volume = 1, Hint = "banging on door" },
	GlassBreak = { Id = "", Volume = 0.9, Hint = "window glass break" },
	PickUp = { Id = "rbxasset://sounds/button.wav", Volume = 0.25, Hint = "cloth / item pickup" },
	PhoneBuzz = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, Hint = "phone vibrate" },
	PhoneRing = { Id = "", Volume = 0.6, Hint = "cell phone ringtone" },
	LandlineRing = { Id = "", Volume = 0.7, Hint = "old telephone ring" },
	DialTone = { Id = "", Volume = 0.4, Hint = "phone dial tone" },
	Microwave = { Id = "", Volume = 0.5, Hint = "microwave running" },
	MicrowaveDing = { Id = "", Volume = 0.6, Hint = "microwave ding" },
	PowerDown = { Id = "", Volume = 0.8, Hint = "power outage / electricity shut down" },
	PowerUp = { Id = "", Volume = 0.6, Hint = "lights turning on buzz" },
	PullCord = { Id = "", Volume = 0.7, Hint = "engine pull start" },
	Match = { Id = "", Volume = 0.6, Hint = "match strike" },
	Footsteps = { Id = "rbxasset://sounds/action_footsteps_plastic.mp3", Volume = 0.5, Hint = "boots walking" },
	Stinger = { Id = "", Volume = 0.8, Hint = "horror stinger / jumpscare hit" },
	Gasp = { Id = "", Volume = 0.7, Hint = "person gasping for air" },
	Siren = { Id = "", Volume = 0.6, Hint = "distant police siren" },
	TruckIdle = { Id = "", Volume = 0.4, Looped = true, Hint = "old truck idling" },
	Owl = { Id = "", Volume = 0.4, Hint = "owl hoot" },
	Hens = { Id = "", Volume = 0.4, Hint = "chickens clucking" },
	-- The drive in.
	CarEngine = { Id = "", Volume = 0.45, Looped = true, Hint = "car interior engine hum / road noise" },
	CarRadio = { Id = "", Volume = 0.25, Looped = true, Hint = "quiet country song on an old car radio" },
	TireBlowout = { Id = "", Volume = 1, Hint = "tire blowout bang" },
	EngineCrank = { Id = "", Volume = 0.6, Hint = "car engine cranking but not starting" },
	Hazards = { Id = "rbxasset://sounds/clickfast.wav", Volume = 0.15, Hint = "car hazard light ticking" },
	Doorbell = { Id = "", Volume = 0.7, Hint = "old two-tone doorbell" },
	MachineBeep = { Id = "", Volume = 0.6, Hint = "answering machine beep" },
	-- Farm animals, played out in the world by client/Livestock.
	Moo = { Id = "", Volume = 0.7, Hint = "cow moo" },
	Whinny = { Id = "", Volume = 0.6, Hint = "horse whinny / nicker" },
	PigGrunt = { Id = "", Volume = 0.5, Hint = "pig grunt / oink" },
	Bleat = { Id = "", Volume = 0.5, Hint = "sheep bleat" },
	Cluck = { Id = "", Volume = 0.45, Hint = "single chicken cluck" },
	ClothRustle = { Id = "", Volume = 0.4, Hint = "clothes rustle" },
	PourFood = { Id = "", Volume = 0.5, Hint = "pouring dry food in bowl" },
	Typewriter = { Id = "rbxasset://sounds/clickfast.wav", Volume = 0.08, Hint = "typewriter key" },
	UIClick = { Id = "rbxasset://sounds/button.wav", Volume = 0.3 },
}

return Sounds
