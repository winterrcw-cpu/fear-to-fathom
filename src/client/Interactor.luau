--!strict
-- Looks at whatever is in the centre of the screen. If it's interactable and close enough,
-- shows "[E] <prompt>" and sends the use to the server on E / left click.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Interactor = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local interactRemote = Remotes.Get("Interact")

local target: Instance? = nil
local lastUse = 0

Interactor.Blocked = false
Interactor.OnTargetChanged = nil :: ((prompt: string?) -> ())?

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function findInteractable(inst: Instance?): Instance?
	local depth = 0
	while inst and depth < 4 do
		if CollectionService:HasTag(inst, Config.InteractTag) then
			return inst
		end
		inst = inst.Parent
		depth += 1
	end
	return nil
end

local lastPrompt: string? = nil
local function setPrompt(prompt: string?)
	if prompt ~= lastPrompt then
		lastPrompt = prompt
		if Interactor.OnTargetChanged then
			Interactor.OnTargetChanged(prompt)
		end
	end
end

RunService.RenderStepped:Connect(function()
	local character = player.Character
	if Interactor.Blocked or player:GetAttribute("Frozen") == true or not character then
		target = nil
		setPrompt(nil)
		return
	end
	local ignore: { Instance } = { character, camera }
	params.FilterDescendantsInstances = ignore
	local origin = camera.CFrame.Position
	local result = workspace:Raycast(origin, camera.CFrame.LookVector * Config.InteractDistance, params)
	local found = result and findInteractable(result.Instance)
	if found and found:GetAttribute("Enabled") ~= false and found:GetAttribute("Prompt") then
		target = found
		setPrompt(found:GetAttribute("Prompt") :: string)
	else
		target = nil
		setPrompt(nil)
	end
end)

local function use()
	if not target then
		return
	end
	local now = os.clock()
	if now - lastUse < 0.3 then
		return
	end
	lastUse = now
	interactRemote:FireServer(target)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.UserInputType == Enum.UserInputType.MouseButton1 then
		use()
	end
end)

function Interactor.Use()
	use()
end

return Interactor
