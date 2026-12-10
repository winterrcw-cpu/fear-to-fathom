--!strict
-- The client half of the game passes: what the player owns (as the server reports it),
-- buying, the G key for Unseen, the HUD line that shows its timer and the "unseen" look.

local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GamePasses = require(Shared:WaitForChild("GamePasses"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Kit = require(script.Parent.UI.Kit)
local Hud = require(script.Parent.UI.Hud)

local PassesClient = {}

local player = Players.LocalPlayer
local passRemote = Remotes.Get("PassAction")

type Entry = { Key: string, Id: number, Owned: boolean }

local entries: { [string]: Entry } = {}
local revivesLeft = 0
local vanishReadyAt = 0

local changed = Instance.new("BindableEvent")
PassesClient.Changed = changed.Event

-- Called with the server's "Passes" payload.
function PassesClient.Update(payload: any)
	table.clear(entries)
	if typeof(payload) ~= "table" then
		return
	end
	for _, e in payload.Passes or {} do
		entries[e.Key] = { Key = e.Key, Id = e.Id, Owned = e.Owned == true }
	end
	revivesLeft = tonumber(payload.RevivesLeft) or 0
	vanishReadyAt = tonumber(payload.VanishReadyAt) or 0
	changed:Fire()
end

-- Can this pass be seen and bought in this game?
function PassesClient.Enabled(key: string): boolean
	return entries[key] ~= nil
end

function PassesClient.Owns(key: string): boolean
	local e = entries[key]
	return e ~= nil and e.Owned
end

function PassesClient.RevivesLeft(): number
	return revivesLeft
end

-- Opens Roblox's purchase prompt for a pass (does nothing for test-mode passes without an ID).
function PassesClient.Prompt(key: string)
	local e = entries[key]
	if not e or e.Owned or e.Id == 0 then
		return
	end
	pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, e.Id)
	end)
end

-- Unseen ------------------------------------------------------------------------------------

PassesClient.CanUseKeys = function(): boolean
	return true
end

function PassesClient.UseVanish()
	if not PassesClient.Enabled("Vanish") then
		return
	end
	if PassesClient.Owns("Vanish") then
		passRemote:FireServer("Vanish")
	else
		PassesClient.Prompt("Vanish")
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= GamePasses.Vanish.KeyCode then
		return
	end
	if PassesClient.CanUseKeys() then
		PassesClient.UseVanish()
	end
end)

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- The pass line in the top-right corner: "[G]  Unseen  ·  ready".
local function vanishStatus(): string?
	if not PassesClient.Enabled("Vanish") then
		return nil
	end
	local name = GamePasses.Vanish.Name
	local key = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "" else "[G]  "
	if not PassesClient.Owns("Vanish") then
		return string.format("%s%s  ·  Game Pass", key, name)
	end
	local now = workspace:GetServerTimeNow()
	local untilTime = player:GetAttribute("VanishUntil")
	if player:GetAttribute("Vanished") and typeof(untilTime) == "number" then
		return string.format("%s  ·  %s", string.upper(name), clock(untilTime - now))
	end
	if now < vanishReadyAt then
		return string.format("%s%s  ·  ready in %s", key, name, clock(vanishReadyAt - now))
	end
	return string.format("%s%s  ·  ready", key, name)
end

-- The look while Unseen: cold, washed out, a little dim.
local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "UnseenTint"
tint.Enabled = false
tint.Parent = Lighting

local function setUnseenLook(on: boolean)
	if on then
		tint.Enabled = true
		tint.TintColor = Color3.new(1, 1, 1)
		tint.Saturation = 0
		Kit.Tween(tint, 0.8, { TintColor = Color3.fromRGB(196, 214, 255), Saturation = -0.55, Contrast = 0.08, Brightness = -0.03 })
	else
		local t = Kit.Tween(tint, 0.8, { TintColor = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0, Brightness = 0 })
		t.Completed:Once(function()
			if not player:GetAttribute("Vanished") then
				tint.Enabled = false
			end
		end)
	end
end

player:GetAttributeChangedSignal("Vanished"):Connect(function()
	setUnseenLook(player:GetAttribute("Vanished") == true)
end)

local lastText: string? = nil
RunService.Heartbeat:Connect(function()
	local text = vanishStatus()
	if text ~= lastText then
		lastText = text
		Hud.SetPassStatus(text, player:GetAttribute("Vanished") == true)
	end
end)

return PassesClient
