--!strict
-- The game's passes. To switch one on for real players:
--   1. Creator Dashboard > your experience > Monetization > Passes > Create a Pass.
--   2. Put its ID (the number in the pass's web address) in `Id` below, then publish.
-- A pass whose Id is 0 doesn't show up in a live game. In Studio every pass counts as owned
-- while StudioTestMode is on, so you can play with them before they exist.

export type Pass = {
	Key: string,
	Id: number,
	Name: string,
	Description: string,
}

local GamePasses = {}

GamePasses.StudioTestMode = true

-- Get back up where he caught you, instead of starting the section over.
GamePasses.Revive = {
	Key = "Revive",
	Id = 0,
	Name = "Second Wind",
	Description = "When he catches you, get back up right where you fell instead of starting over. Three times a night.",
	PerNight = 3,
	GraceSeconds = 6, -- after getting up, he can't see you for this long
}

-- One minute where he can't see you at all.
GamePasses.Vanish = {
	Key = "Vanish",
	Id = 0,
	Name = "Unseen",
	Description = "Press G to turn invisible to him for 60 seconds. Recharges after three minutes.",
	Duration = 60,
	Cooldown = 180, -- seconds from one use to the next
	KeyCode = Enum.KeyCode.G,
}

-- In the order they're listed in the store.
GamePasses.List = { GamePasses.Revive, GamePasses.Vanish } :: { Pass }

GamePasses.ByKey = {} :: { [string]: Pass }
for _, pass in GamePasses.List do
	GamePasses.ByKey[pass.Key] = pass
end

return GamePasses
