--!strict
-- Game pass ownership, purchases, and what the passes do during a night: how many revives
-- are left and the invisibility timer. The pass IDs live in shared/GamePasses.
--
-- Invisibility is two player attributes the rest of the game reads:
--   Invisible  true while the stalker can't see the player (the Unseen pass, or the few
--              seconds of grace after a revive)
--   Vanished   true only while the Unseen pass is running (the client shows its timer)

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GamePasses = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GamePasses"))
local Director = require(script.Parent.Director)

local Passes = {}

type State = {
	Owned: { [string]: boolean },
	RevivesLeft: number,
	VanishReadyAt: number,
	InvisibleUntil: number,
	VanishUntil: number,
}

local states: { [Player]: State } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function testMode(): boolean
	return RunService:IsStudio() and GamePasses.StudioTestMode
end

-- Can players see and buy this pass at all?
function Passes.Enabled(key: string): boolean
	local pass = GamePasses.ByKey[key]
	return pass ~= nil and (pass.Id ~= 0 or testMode())
end

function Passes.Owns(player: Player, key: string): boolean
	if not Passes.Enabled(key) then
		return false
	end
	if testMode() then
		return true
	end
	local state = states[player]
	return state ~= nil and state.Owned[key] == true
end

-- Sends the client everything its pass UI needs.
function Passes.Push(player: Player)
	local state = states[player]
	if not state then
		return
	end
	local list = {}
	for _, pass in GamePasses.List do
		if Passes.Enabled(pass.Key) then
			table.insert(list, { Key = pass.Key, Id = pass.Id, Owned = Passes.Owns(player, pass.Key) })
		end
	end
	Director.Send(player, "Passes", {
		Passes = list,
		RevivesLeft = state.RevivesLeft,
		VanishReadyAt = state.VanishReadyAt,
	})
end

-- Invisibility -------------------------------------------------------------------------------

local function refreshAttributes(player: Player, state: State)
	local t = now()
	local invisible = t < state.InvisibleUntil
	player:SetAttribute("Invisible", if invisible then true else nil)
	player:SetAttribute("InvisibleUntil", if invisible then state.InvisibleUntil else nil)
	player:SetAttribute("Vanished", if t < state.VanishUntil then true else nil)
	player:SetAttribute("VanishUntil", if t < state.VanishUntil then state.VanishUntil else nil)
end

-- Makes the stalker unable to see the player for `seconds`. `fromPass` marks the Unseen pass
-- (rather than a revive's grace period).
function Passes.MakeInvisible(player: Player, seconds: number, fromPass: boolean)
	local state = states[player]
	if not state then
		return
	end
	local untilTime = now() + seconds
	state.InvisibleUntil = math.max(state.InvisibleUntil, untilTime)
	if fromPass then
		state.VanishUntil = math.max(state.VanishUntil, untilTime)
	end
	refreshAttributes(player, state)
end

function Passes.ClearInvisible(player: Player)
	local state = states[player]
	if not state then
		return
	end
	state.InvisibleUntil = 0
	state.VanishUntil = 0
	refreshAttributes(player, state)
end

RunService.Heartbeat:Connect(function()
	local t = now()
	for player, state in states do
		local stale = (player:GetAttribute("Invisible") and t >= state.InvisibleUntil) or (player:GetAttribute("Vanished") and t >= state.VanishUntil)
		if stale then
			refreshAttributes(player, state)
		end
	end
end)

-- The Unseen pass. Returns whether it started, and why not.
function Passes.TryVanish(player: Player): (boolean, string?)
	local state = states[player]
	if not state then
		return false, "NoState"
	end
	if not Passes.Owns(player, "Vanish") then
		return false, "NotOwned"
	end
	local t = now()
	if t < state.VanishReadyAt then
		return false, "Cooldown"
	end
	state.VanishReadyAt = t + GamePasses.Vanish.Cooldown
	Passes.MakeInvisible(player, GamePasses.Vanish.Duration, true)
	Passes.Push(player)
	return true, nil
end

-- Revives -------------------------------------------------------------------------------------

function Passes.RevivesLeft(player: Player): number
	local state = states[player]
	return if state and Passes.Owns(player, "Revive") then state.RevivesLeft else 0
end

-- Spends one revive. False if the player doesn't own the pass or has none left tonight.
function Passes.UseRevive(player: Player): boolean
	local state = states[player]
	if not state or not Passes.Owns(player, "Revive") or state.RevivesLeft <= 0 then
		return false
	end
	state.RevivesLeft -= 1
	Passes.Push(player)
	return true
end

-- Players ---------------------------------------------------------------------------------------

-- Fresh revives and recharged Unseen for a new playthrough.
function Passes.ResetNight(player: Player)
	local state = states[player]
	if not state then
		return
	end
	state.RevivesLeft = GamePasses.Revive.PerNight
	state.VanishReadyAt = 0
	Passes.ClearInvisible(player)
	Passes.Push(player)
end

function Passes.Load(player: Player)
	local state: State = { Owned = {}, RevivesLeft = GamePasses.Revive.PerNight, VanishReadyAt = 0, InvisibleUntil = 0, VanishUntil = 0 }
	states[player] = state
	for _, pass in GamePasses.List do
		if pass.Id ~= 0 then
			task.spawn(function()
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
				end)
				if ok and owns == true and states[player] == state then
					state.Owned[pass.Key] = true
					Passes.Push(player)
				end
			end)
		end
	end
	Passes.Push(player)
end

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
	local state = states[player]
	if not purchased or not state then
		return
	end
	for _, pass in GamePasses.List do
		if pass.Id == passId then
			state.Owned[pass.Key] = true
		end
	end
	Passes.Push(player)
end)

return Passes
