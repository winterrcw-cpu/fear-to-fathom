--!strict
-- The look: washed-out colour, soft blur, film grain, scanlines and a heavy vignette,
-- like a camcorder tape of something that really happened.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Effects = {}

local player = Players.LocalPlayer
local enabled = true

local color = Instance.new("ColorCorrectionEffect")
color.Name = "ToldColor"
color.Saturation = -0.28
color.Contrast = 0.14
color.Brightness = 0.01
color.TintColor = Color3.fromRGB(255, 246, 230)
color.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Name = "ToldBloom"
bloom.Intensity = 0.7
bloom.Size = 28
bloom.Threshold = 1.5
bloom.Parent = Lighting

local blur = Instance.new("BlurEffect")
blur.Name = "ToldBlur"
blur.Size = 1.5
blur.Parent = Lighting

local gui = Instance.new("ScreenGui")
gui.Name = "ToldFilter"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Vignette: four edge panels fading towards the centre.
local function edge(anchor: Vector2, pos: UDim2, size: UDim2, rotation: number)
	local f = Instance.new("Frame")
	f.AnchorPoint = anchor
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Parent = gui
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.45, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = f
	return f
end
local vignette = {
	edge(Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(0.28, 1), 0),
	edge(Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(0.28, 1), 180),
	edge(Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.3), 90),
	edge(Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.3), 270),
}

-- Scanlines.
local lines = Instance.new("Frame")
lines.Name = "Scanlines"
lines.BackgroundTransparency = 1
lines.Size = UDim2.fromScale(1, 1)
lines.Parent = gui

local function buildLines()
	lines:ClearAllChildren()
	local camera = workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else 1080
	local count = math.floor(height / 4)
	for i = 0, count do
		local l = Instance.new("Frame")
		l.BorderSizePixel = 0
		l.BackgroundColor3 = Color3.new(0, 0, 0)
		l.BackgroundTransparency = 0.88
		l.Size = UDim2.new(1, 0, 0, 1)
		l.Position = UDim2.fromOffset(0, i * 4)
		l.Parent = lines
	end
end
buildLines()
local camera = workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(buildLines)
end

-- Grain / flicker.
local grain = Instance.new("Frame")
grain.Name = "Grain"
grain.BorderSizePixel = 0
grain.Size = UDim2.fromScale(1, 1)
grain.BackgroundColor3 = Color3.new(1, 1, 1)
grain.BackgroundTransparency = 0.98
grain.Parent = gui

local tracking = Instance.new("Frame")
tracking.Name = "TrackingBar"
tracking.BorderSizePixel = 0
tracking.Size = UDim2.new(1, 0, 0, 6)
tracking.BackgroundColor3 = Color3.new(1, 1, 1)
tracking.BackgroundTransparency = 0.94
tracking.Parent = gui

local t = 0
RunService.RenderStepped:Connect(function(dt)
	if not enabled then
		return
	end
	t += dt
	grain.BackgroundTransparency = 0.965 + math.random() * 0.03
	grain.BackgroundColor3 = if math.random() < 0.5 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
	-- A faint tracking band that rolls down the screen.
	tracking.Position = UDim2.new(0, 0, (t * 0.07) % 1.2 - 0.1, 0)
end)

function Effects.SetEnabled(on: boolean)
	enabled = on
	lines.Visible = on
	grain.Visible = on
	tracking.Visible = on
	blur.Enabled = on
	color.Saturation = if on then -0.28 else -0.1
end

function Effects.IsEnabled(): boolean
	return enabled
end

-- Darker vignette when scared (0..1).
function Effects.SetFear(amount: number)
	for _, f in vignette do
		f.BackgroundTransparency = 0.25 * (1 - amount)
	end
end

return Effects
