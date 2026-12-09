--!strict
-- Getting in and out of wardrobes. While hidden the player's character is anchored inside,
-- the "Hidden" attribute is set (the stalker can't see them) and the client camera peeks
-- out through the slats.

local Director = require(script.Parent.Director)
local Interaction = require(script.Parent.Interaction)
local Audio = require(script.Parent.Audio)

local Hiding = {}

type HideSpot = {
	Name: string,
	Model: Model,
	Inside: CFrame,
	View: CFrame,
	Exit: CFrame,
	SearchPoint: Vector3,
}

local function setAnchored(player: Player, anchored: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = anchored
	end
end

function Hiding.Enter(player: Player, spot: HideSpot)
	local character = player.Character
	if not character then
		return
	end
	Audio.Play("ClothRustle", spot.Inside.Position)
	character:PivotTo(spot.Inside)
	setAnchored(player, true)
	player:SetAttribute("Hidden", spot.Name)
	player:SetAttribute("HeldItemBeforeHide", nil)
	Interaction.SetPrompt(spot.Model, "Leave")
	Director.Send(player, "Hide", { View = spot.View })
end

function Hiding.Exit(player: Player, spot: HideSpot)
	local character = player.Character
	if not character then
		return
	end
	Audio.Play("ClothRustle", spot.Inside.Position)
	player:SetAttribute("Hidden", nil)
	setAnchored(player, false)
	character:PivotTo(spot.Exit)
	Interaction.SetPrompt(spot.Model, "Hide")
	local _, yaw = spot.Exit:ToOrientation()
	Director.Send(player, "Hide", nil)
	Director.Send(player, "SetView", { Yaw = yaw, Pitch = 0 })
end

-- Makes every wardrobe usable. `canUse` can block it (e.g. during a cutscene).
function Hiding.Register(player: Player, spots: { [string]: HideSpot }, canUse: () -> boolean)
	for _, spot in spots do
		Interaction.Register(spot.Model, "Hide", function(p)
			if p ~= player or not canUse() then
				return
			end
			if player:GetAttribute("Hidden") == spot.Name then
				Hiding.Exit(player, spot)
			elseif not player:GetAttribute("Hidden") then
				Hiding.Enter(player, spot)
			end
		end)
	end
end

function Hiding.SpotFor(player: Player, spots: { [string]: HideSpot }): (string?, HideSpot?)
	local name = player:GetAttribute("Hidden")
	if not name then
		return nil, nil
	end
	for key, spot in spots do
		if spot.Name == name then
			return key, spot
		end
	end
	return nil, nil
end

-- Pulls the player out (used when they're caught or a scene needs them back).
function Hiding.Force(player: Player, spots: { [string]: HideSpot })
	local _, spot = Hiding.SpotFor(player, spots)
	if spot then
		Hiding.Exit(player, spot)
	end
end

return Hiding
