--!strict
-- Server side of the "look at it and press E" system.
-- Anything registered here gets the Interactable tag plus a "Prompt" attribute; the client
-- raycasts from the centre of the screen, shows the prompt, and asks the server to use it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

export type Callback = (player: Player) -> ()

local Interaction = {}

local registry: { [Instance]: Callback } = {}
local lastUse: { [Player]: number } = {}

-- When true, nothing can be used (cutscenes, dialogue choices).
Interaction.Locked = false

function Interaction.Register(inst: Instance, prompt: string, callback: Callback)
	registry[inst] = callback
	inst:SetAttribute("Prompt", prompt)
	inst:SetAttribute("Enabled", true)
	CollectionService:AddTag(inst, Config.InteractTag)
end

function Interaction.SetPrompt(inst: Instance, prompt: string)
	inst:SetAttribute("Prompt", prompt)
end

function Interaction.SetEnabled(inst: Instance, enabled: boolean)
	inst:SetAttribute("Enabled", enabled)
end

function Interaction.IsRegistered(inst: Instance): boolean
	return registry[inst] ~= nil
end

function Interaction.Unregister(inst: Instance)
	registry[inst] = nil
	CollectionService:RemoveTag(inst, Config.InteractTag)
	inst:SetAttribute("Prompt", nil)
	inst:SetAttribute("Enabled", nil)
end

-- Yields the calling thread until the player uses `inst`. If `filter` is given, a use only
-- counts when it returns true (it can show its own feedback when it returns false).
function Interaction.Await(inst: Instance, prompt: string, filter: ((Player) -> boolean)?): Player
	local thread = coroutine.running()
	local done = false
	Interaction.Register(inst, prompt, function(player)
		if done then
			return
		end
		if filter and not filter(player) then
			return
		end
		done = true
		Interaction.Unregister(inst)
		task.spawn(thread, player)
	end)
	return coroutine.yield()
end

function Interaction.Clear()
	for inst in registry do
		if inst.Parent then
			CollectionService:RemoveTag(inst, Config.InteractTag)
		end
	end
	table.clear(registry)
	Interaction.Locked = false
end

local function distanceTo(inst: Instance, from: Vector3): number
	if inst:IsA("BasePart") then
		return math.max(0, (inst.Position - from).Magnitude - inst.Size.Magnitude / 2)
	elseif inst:IsA("Model") then
		local cf, size = inst:GetBoundingBox()
		return math.max(0, (cf.Position - from).Magnitude - size.Magnitude / 2)
	end
	return math.huge
end

Remotes.Get("Interact").OnServerEvent:Connect(function(player: Player, inst: any)
	if Interaction.Locked then
		return
	end
	if typeof(inst) ~= "Instance" then
		return
	end
	local callback = registry[inst]
	if not callback or inst:GetAttribute("Enabled") == false then
		return
	end
	local now = os.clock()
	if lastUse[player] and now - lastUse[player] < 0.25 then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	-- Generous range check: the client already limits the ray, this just stops abuse.
	if distanceTo(inst, root.Position) > Config.InteractDistance + 4 then
		return
	end
	lastUse[player] = now
	task.spawn(callback, player)
end)

return Interaction
