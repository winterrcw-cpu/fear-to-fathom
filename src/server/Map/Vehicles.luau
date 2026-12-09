--!strict
-- Cars and pickups built from parts. `base` is a ground-level CFrame whose LookVector is the
-- direction the vehicle faces. The story finds some parts by name, so keep these:
--   Car:   Body, Cabin, Roof, Trunk
--   Truck: Chassis, Hood, Cab

local Build = require(script.Parent.Build)

export type Vehicle = {
	Model: Model,
	Headlights: { BasePart },
	Lights: { SpotLight },
	Parts: { [string]: BasePart },
}

local Vehicles = {}

local M = Enum.Material
local TIRE = Color3.fromRGB(26, 26, 26)
local CHROME = Color3.fromRGB(170, 172, 174)
local TRIM = Color3.fromRGB(40, 40, 42)
local GLASS = Color3.fromRGB(34, 40, 46)

local function part(model: Model, base: CFrame, name: string, size: Vector3, offset: CFrame, colour: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
	local t: { [string]: any } = {
		Name = name,
		Size = size,
		CFrame = base * offset,
		Color = colour,
		Material = material or M.SmoothPlastic,
		Parent = model,
	}
	if extra then
		for k, v in extra do
			t[k] = v
		end
	end
	return Build.Part(t :: any)
end

local function wedge(model: Model, base: CFrame, name: string, size: Vector3, offset: CFrame, colour: Color3, material: Enum.Material?, extra: { [string]: any }?): WedgePart
	local t: { [string]: any } = {
		Name = name,
		Size = size,
		CFrame = base * offset,
		Color = colour,
		Material = material or M.SmoothPlastic,
		Parent = model,
	}
	if extra then
		for k, v in extra do
			t[k] = v
		end
	end
	return Build.Wedge(t :: any)
end

local function wheel(model: Model, base: CFrame, x: number, z: number, diameter: number, width: number)
	local cf = CFrame.new(x, diameter / 2, z)
	part(model, base, "Wheel", Vector3.new(width, diameter, diameter), cf, TIRE, M.Rubber, { Shape = Enum.PartType.Cylinder })
	part(model, base, "Hubcap", Vector3.new(width + 0.06, diameter * 0.55, diameter * 0.55), cf, CHROME, M.Metal, { Shape = Enum.PartType.Cylinder, CanQuery = false })
end

local function headlights(model: Model, base: CFrame, frontZ: number, y: number, halfWidth: number): ({ BasePart }, { SpotLight })
	local parts, lights = {}, {}
	for _, side in { -1, 1 } do
		local lamp = part(model, base, "Headlight", Vector3.new(0.9, 0.55, 0.15), CFrame.new(side * (halfWidth - 0.8), y, frontZ - 0.05), Color3.fromRGB(200, 200, 190), M.SmoothPlastic, { CastShadow = false })
		local light = Build.SpotLight(lamp, Enum.NormalId.Front, 60, 50, 3, Color3.fromRGB(255, 240, 210))
		light.Enabled = false
		table.insert(parts, lamp)
		table.insert(lights, light)
	end
	return parts, lights
end

local function label(target: BasePart, face: Enum.NormalId, text: string, colour: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = colour
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.Parent = gui
	gui.Parent = target
end

function Vehicles.SetHeadlights(v: Vehicle, on: boolean)
	for _, lamp in v.Headlights do
		lamp.Material = if on then M.Neon else M.SmoothPlastic
		lamp.Color = if on then Color3.fromRGB(255, 246, 220) else Color3.fromRGB(200, 200, 190)
	end
	for _, light in v.Lights do
		light.Enabled = on
	end
end

-- A small 90s/2000s sedan. style "Police" adds the sheriff's livery and push bar.
function Vehicles.Car(name: string, parent: Instance?, base: CFrame, colour: Color3, style: string?): Vehicle
	local model = Build.Model(name, parent)
	local parts: { [string]: BasePart } = {}
	local glass = { Transparency = 0.25 }

	parts.Body = part(model, base, "Body", Vector3.new(6, 1.6, 12.6), CFrame.new(0, 1.75, 0), colour, M.Metal)
	part(model, base, "Hood", Vector3.new(5.8, 0.35, 3.6), CFrame.new(0, 2.62, -4.4) * CFrame.Angles(math.rad(-4), 0, 0), colour, M.Metal)
	parts.Trunk = part(model, base, "Trunk", Vector3.new(5.8, 0.35, 2.8), CFrame.new(0, 2.7, 4.85), colour:Lerp(Color3.new(), 0.06), M.Metal)
	wedge(model, base, "Windshield", Vector3.new(5.4, 1.7, 2.2), CFrame.new(0, 3.4, -2.1), GLASS, M.Glass, glass)
	wedge(model, base, "RearWindow", Vector3.new(5.4, 1.7, 1.8), CFrame.new(0, 3.4, 2.9) * CFrame.Angles(0, math.pi, 0), GLASS, M.Glass, glass)
	parts.Cabin = part(model, base, "Cabin", Vector3.new(5.3, 1.7, 3), CFrame.new(0, 3.4, 0.5), GLASS, M.Glass, { Transparency = 0.2 })
	parts.Roof = part(model, base, "Roof", Vector3.new(5.5, 0.22, 3.1), CFrame.new(0, 4.36, 0.5), colour, M.Metal)
	part(model, base, "Pillar", Vector3.new(5.42, 1.7, 0.22), CFrame.new(0, 3.4, 0.4), colour, M.Metal)
	for _, z in { -6.5, 6.5 } do
		part(model, base, "Bumper", Vector3.new(6.2, 0.55, 0.5), CFrame.new(0, 1.2, z), TRIM, M.SmoothPlastic)
	end
	part(model, base, "Grille", Vector3.new(3.2, 0.5, 0.1), CFrame.new(0, 2.05, -6.33), TRIM, M.SmoothPlastic)
	part(model, base, "Plate", Vector3.new(1.5, 0.6, 0.05), CFrame.new(0, 1.75, 6.33), Color3.fromRGB(226, 220, 200), M.SmoothPlastic, { CanQuery = false })
	for _, side in { -1, 1 } do
		part(model, base, "TailLight", Vector3.new(1.1, 0.45, 0.1), CFrame.new(side * 2.3, 2.2, 6.34), Color3.fromRGB(140, 20, 20), M.SmoothPlastic)
		part(model, base, "Mirror", Vector3.new(0.3, 0.35, 0.5), CFrame.new(side * 3.1, 3, -2.6), colour, M.Metal, { CanQuery = false })
		part(model, base, "DoorSeam", Vector3.new(0.05, 1.4, 0.06), CFrame.new(side * 3.01, 1.8, -0.6), TRIM, M.SmoothPlastic, { CanQuery = false })
		part(model, base, "DoorSeam", Vector3.new(0.05, 1.4, 0.06), CFrame.new(side * 3.01, 1.8, 2.1), TRIM, M.SmoothPlastic, { CanQuery = false })
		part(model, base, "Handle", Vector3.new(0.08, 0.12, 0.45), CFrame.new(side * 3.03, 2.2, -0.2), CHROME, M.Metal, { CanQuery = false })
		for _, z in { -4, 4 } do
			wheel(model, base, side * 2.75, z, 2.4, 0.9)
		end
	end

	if style == "Police" then
		for _, side in { -1, 1 } do
			local door = part(model, base, "Livery", Vector3.new(0.06, 1.45, 5.6), CFrame.new(side * 3.03, 1.75, 0.6), Color3.fromRGB(24, 24, 26), M.Metal, { CanQuery = false })
			label(door, if side > 0 then Enum.NormalId.Right else Enum.NormalId.Left, "SHERIFF", Color3.fromRGB(214, 180, 90))
		end
		part(model, base, "PushBar", Vector3.new(4.6, 1.2, 0.3), CFrame.new(0, 1.7, -6.95), TRIM, M.Metal)
	end

	local hp, hl = headlights(model, base, -6.35, 2.15, 3)
	return { Model = model, Headlights = hp, Lights = hl, Parts = parts }
end

-- A full-size pickup. `beat` adds rust and a toolbox for the stranger's truck.
function Vehicles.Truck(name: string, parent: Instance?, base: CFrame, colour: Color3, beat: boolean?): Vehicle
	local model = Build.Model(name, parent)
	local parts: { [string]: BasePart } = {}
	parts.Chassis = part(model, base, "Chassis", Vector3.new(6, 0.8, 14.8), CFrame.new(0, 1.5, 0), TRIM, M.Metal)
	parts.Hood = part(model, base, "Hood", Vector3.new(6.4, 1.9, 4.6), CFrame.new(0, 3.15, -5.1), colour, M.Metal)
	parts.Cab = part(model, base, "Cab", Vector3.new(6.4, 2, 4), CFrame.new(0, 3.2, -0.8), colour, M.Metal)
	part(model, base, "CabGlass", Vector3.new(6.1, 1.8, 3.6), CFrame.new(0, 5.1, -0.6), GLASS, M.Glass, { Transparency = 0.2 })
	part(model, base, "CabRoof", Vector3.new(6.3, 0.3, 3.8), CFrame.new(0, 6.15, -0.6), colour, M.Metal)
	for _, side in { -1, 1 } do
		for _, z in { -2.3, 1 } do
			part(model, base, "Pillar", Vector3.new(0.3, 1.8, 0.3), CFrame.new(side * 3, 5.1, z), colour, M.Metal)
		end
		part(model, base, "BedSide", Vector3.new(0.3, 1.9, 6.6), CFrame.new(side * 3.05, 3.3, 4.6), colour, M.Metal)
		part(model, base, "TailLight", Vector3.new(0.34, 0.8, 0.12), CFrame.new(side * 3.05, 3.4, 7.96), Color3.fromRGB(140, 20, 20), M.SmoothPlastic)
		part(model, base, "Mirror", Vector3.new(0.35, 0.5, 0.6), CFrame.new(side * 3.45, 4.6, -2.3), CHROME, M.Metal, { CanQuery = false })
		part(model, base, "Step", Vector3.new(0.6, 0.2, 3.6), CFrame.new(side * 3.3, 1.6, -0.8), TRIM, M.Metal, { CanQuery = false })
		for _, z in { -4.9, 4.9 } do
			wheel(model, base, side * 3, z, 2.8, 1)
		end
	end
	part(model, base, "BedFloor", Vector3.new(6, 0.3, 6.6), CFrame.new(0, 2.35, 4.6), TRIM, M.DiamondPlate)
	part(model, base, "BedFront", Vector3.new(6.4, 1.9, 0.3), CFrame.new(0, 3.3, 1.35), colour, M.Metal)
	part(model, base, "Tailgate", Vector3.new(6.4, 1.9, 0.3), CFrame.new(0, 3.3, 7.85), colour, M.Metal)
	part(model, base, "Grille", Vector3.new(3.4, 1.3, 0.12), CFrame.new(0, 3.1, -7.45), CHROME, M.Metal)
	part(model, base, "FrontBumper", Vector3.new(6.8, 0.6, 0.6), CFrame.new(0, 1.9, -7.6), CHROME, M.Metal)
	part(model, base, "RearBumper", Vector3.new(6.6, 0.5, 0.5), CFrame.new(0, 1.9, 8.15), CHROME, M.Metal)

	if beat then
		local rust = Color3.fromRGB(104, 58, 38)
		local rng = Random.new(#name)
		for _ = 1, 6 do
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			local size = Vector3.new(0.05, rng:NextNumber(0.4, 0.9), rng:NextNumber(0.6, 1.6))
			part(model, base, "Rust", size, CFrame.new(side * 3.22, rng:NextNumber(2.6, 3.8), rng:NextNumber(-6.5, 6.5)), rust, M.CorrodedMetal, { CanQuery = false })
		end
		part(model, base, "Toolbox", Vector3.new(5.8, 0.9, 1.2), CFrame.new(0, 4.7, 2.1), CHROME, M.DiamondPlate)
	end

	local hp, hl = headlights(model, base, -7.45, 3.3, 3.2)
	return { Model = model, Headlights = hp, Lights = hl, Parts = parts }
end

return Vehicles
