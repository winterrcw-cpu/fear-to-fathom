--!strict
-- Draws whatever you're carrying in the lower right of the screen, and handles the
-- flashlight (F) once you've found it.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Audio = require(script.Parent.Audio)
local CameraController = require(script.Parent.CameraController)

local ViewModel = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local current: Model? = nil
local currentHold = CFrame.new()
local swayX, swayY = 0, 0
local lastCamLook = camera.CFrame.LookVector

local FLASHLIGHT_HOLD = CFrame.new(1.05, -1.15, -1.9) * CFrame.Angles(0, math.rad(-6), 0)

local function buildModel(parts: { Items.PartDef }): Model
	local model = Instance.new("Model")
	model.Name = "ViewModel"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.1, 0.1, 0.1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	for _, def in parts do
		local p = Instance.new("Part")
		if def.Shape then
			p.Shape = def.Shape
		end
		p.Size = def.Size
		p.Color = def.Color
		p.Material = def.Material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = def.Offset
		p.Parent = model
	end
	return model
end

local flashlightParts: { Items.PartDef } = {
	{ Size = Vector3.new(1.4, 0.32, 0.32), Color = Color3.fromRGB(30, 30, 32), Material = Enum.Material.Metal, Offset = CFrame.Angles(0, math.rad(90), 0), Shape = Enum.PartType.Cylinder },
	{ Size = Vector3.new(0.3, 0.42, 0.42), Color = Color3.fromRGB(50, 50, 52), Material = Enum.Material.Metal, Offset = CFrame.new(0, 0, -0.75) * CFrame.Angles(0, math.rad(90), 0), Shape = Enum.PartType.Cylinder },
}

-- The flashlight beam follows the camera, not the hand, so it always points where you look.
local beamPart = Instance.new("Part")
beamPart.Name = "FlashlightBeam"
beamPart.Size = Vector3.new(0.2, 0.2, 0.2)
beamPart.Transparency = 1
beamPart.Anchored = true
beamPart.CanCollide = false
beamPart.CanQuery = false
beamPart.CanTouch = false
beamPart.CastShadow = false
beamPart.Parent = camera
local beam = Instance.new("SpotLight")
beam.Face = Enum.NormalId.Front
beam.Range = 50
beam.Angle = 52
beam.Brightness = 3.2
beam.Color = Color3.fromRGB(255, 244, 220)
beam.Shadows = true
beam.Enabled = false
beam.Parent = beamPart
local fill = Instance.new("PointLight")
fill.Range = 7
fill.Brightness = 0.35
fill.Color = Color3.fromRGB(255, 244, 220)
fill.Shadows = false
fill.Enabled = false
fill.Parent = beamPart

local flashlightOn = false

local function setFlashlight(on: boolean)
	flashlightOn = on
	beam.Enabled = on
	fill.Enabled = on
	Audio.Play("Lock", 0.6)
	Remotes.Get("MenuAction"):FireServer("Flashlight", on)
end

function ViewModel.FlashlightOn(): boolean
	return flashlightOn
end

local function refresh()
	if current then
		current:Destroy()
		current = nil
	end
	local held = player:GetAttribute("HeldItem")
	local def = if typeof(held) == "string" then Items[held] else nil
	if def then
		current = buildModel(def.Parts)
		currentHold = def.Hold
	elseif player:GetAttribute("HasFlashlight") then
		current = buildModel(flashlightParts)
		currentHold = FLASHLIGHT_HOLD
	end
	if current then
		current.Parent = camera
	end
end

player:GetAttributeChangedSignal("HeldItem"):Connect(refresh)
player:GetAttributeChangedSignal("HasFlashlight"):Connect(function()
	if not player:GetAttribute("HasFlashlight") and flashlightOn then
		setFlashlight(false)
	end
	refresh()
end)

-- F, or the LIGHT touch button.
function ViewModel.ToggleFlashlight()
	if player:GetAttribute("HasFlashlight") then
		setFlashlight(not flashlightOn)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F then
		ViewModel.ToggleFlashlight()
	end
end)

-- Rare flicker, because cheap flashlights do that.
task.spawn(function()
	while true do
		task.wait(math.random(25, 60))
		if flashlightOn then
			for _ = 1, math.random(2, 4) do
				beam.Enabled = false
				task.wait(0.04 + math.random() * 0.06)
				beam.Enabled = flashlightOn
				task.wait(0.05 + math.random() * 0.1)
			end
		end
	end
end)

RunService:BindToRenderStep("ToldViewModel", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local cf = camera.CFrame
	beamPart.CFrame = cf * CFrame.new(0.4, -0.3, -0.6)
	if not current then
		return
	end
	local hidden = CameraController.IsHiding()
	-- Lag slightly behind camera turns.
	local look = cf.LookVector
	local turn = cf:VectorToObjectSpace(lastCamLook - look)
	lastCamLook = look
	swayX = math.clamp(swayX + turn.X * 2.2, -0.25, 0.25)
	swayY = math.clamp(swayY + turn.Y * 2.2, -0.25, 0.25)
	swayX -= swayX * math.min(dt * 8, 1)
	swayY -= swayY * math.min(dt * 8, 1)
	local bob = CFrame.new(0, math.sin(os.clock() * 1.4) * 0.015, 0)
	local hold = currentHold
	if hidden then
		hold = currentHold * CFrame.new(0, -0.6, 0.3)
	end
	current:PivotTo(cf * CFrame.new(swayX, swayY, 0) * hold * bob)
end)

function ViewModel.Reset()
	if flashlightOn then
		setFlashlight(false)
	end
	refresh()
end

refresh()

return ViewModel
