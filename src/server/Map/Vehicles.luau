--!strict
-- Blocky cars and trucks built from parts. `base` is a ground-level CFrame whose
-- LookVector is the direction the vehicle faces.

local Build = require(script.Parent.Build)

export type Vehicle = {
	Model: Model,
	Headlights: { BasePart },
	Lights: { SpotLight },
	Parts: { [string]: BasePart },
}

local Vehicles = {}

local function wheel(model: Model, base: CFrame, x: number, z: number)
	Build.Part({
		Name = "Wheel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.9, 2.3, 2.3),
		CFrame = base * CFrame.new(x, 1.15, z),
		Color = Color3.fromRGB(28, 28, 28),
		Parent = model,
	})
end

local function headlights(model: Model, base: CFrame, frontZ: number, y: number, halfWidth: number): ({ BasePart }, { SpotLight })
	local parts, lights = {}, {}
	for _, side in { -1, 1 } do
		local lamp = Build.Part({
			Name = "Headlight",
			Size = Vector3.new(0.9, 0.6, 0.15),
			CFrame = base * CFrame.new(side * (halfWidth - 0.8), y, frontZ - 0.05),
			Color = Color3.fromRGB(200, 200, 190),
			Material = Enum.Material.SmoothPlastic,
			CastShadow = false,
			Parent = model,
		})
		local light = Build.SpotLight(lamp, Enum.NormalId.Front, 60, 50, 3, Color3.fromRGB(255, 240, 210))
		light.Enabled = false
		table.insert(parts, lamp)
		table.insert(lights, light)
	end
	return parts, lights
end

function Vehicles.SetHeadlights(v: Vehicle, on: boolean)
	for _, part in v.Headlights do
		part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = if on then Color3.fromRGB(255, 246, 220) else Color3.fromRGB(200, 200, 190)
	end
	for _, light in v.Lights do
		light.Enabled = on
	end
end

function Vehicles.Car(name: string, parent: Instance?, base: CFrame, color: Color3): Vehicle
	local model = Build.Model(name, parent)
	local parts = {}
	parts.Body = Build.Part({ Name = "Body", Size = Vector3.new(6, 2.2, 13), CFrame = base * CFrame.new(0, 1.9, 0), Color = color, Material = Enum.Material.Metal, Parent = model })
	parts.Cabin = Build.Part({ Name = "Cabin", Size = Vector3.new(5.4, 1.9, 6.4), CFrame = base * CFrame.new(0, 3.95, 0.6), Color = Color3.fromRGB(34, 40, 44), Material = Enum.Material.Glass, Transparency = 0.15, Parent = model })
	parts.Roof = Build.Part({ Name = "Roof", Size = Vector3.new(5.5, 0.25, 5.4), CFrame = base * CFrame.new(0, 5.0, 0.8), Color = color, Material = Enum.Material.Metal, Parent = model })
	parts.Trunk = Build.Part({ Name = "Trunk", Size = Vector3.new(5.8, 0.2, 3.2), CFrame = base * CFrame.new(0, 3.05, 4.9), Color = color:Lerp(Color3.new(0, 0, 0), 0.1), Material = Enum.Material.Metal, Parent = model })
	for _, side in { -1, 1 } do
		Build.Part({ Name = "TailLight", Size = Vector3.new(1, 0.5, 0.1), CFrame = base * CFrame.new(side * 2.3, 2.5, 6.52), Color = Color3.fromRGB(140, 20, 20), Parent = model })
	end
	for _, x in { -3, 3 } do
		for _, z in { -4.2, 4.2 } do
			wheel(model, base, x, z)
		end
	end
	local hp, hl = headlights(model, base, -6.5, 2.4, 3)
	return { Model = model, Headlights = hp, Lights = hl, Parts = parts }
end

function Vehicles.Truck(name: string, parent: Instance?, base: CFrame, color: Color3): Vehicle
	local model = Build.Model(name, parent)
	local parts = {}
	parts.Chassis = Build.Part({ Name = "Chassis", Size = Vector3.new(6.4, 1.2, 15), CFrame = base * CFrame.new(0, 1.6, 0), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal, Parent = model })
	parts.Hood = Build.Part({ Name = "Hood", Size = Vector3.new(6.4, 2, 4.4), CFrame = base * CFrame.new(0, 3.2, -5.2), Color = color, Material = Enum.Material.Metal, Parent = model })
	parts.Cab = Build.Part({ Name = "Cab", Size = Vector3.new(6.4, 4, 4), CFrame = base * CFrame.new(0, 4.2, -1), Color = color, Material = Enum.Material.Metal, Parent = model })
	parts.Windshield = Build.Part({ Name = "Windshield", Size = Vector3.new(5.8, 1.7, 0.1), CFrame = base * CFrame.new(0, 5.1, -3.05), Color = Color3.fromRGB(30, 34, 38), Material = Enum.Material.Glass, Transparency = 0.2, Parent = model })
	for _, side in { -1, 1 } do
		Build.Part({ Name = "SideWindow", Size = Vector3.new(0.1, 1.6, 2.6), CFrame = base * CFrame.new(side * 3.22, 5.1, -1), Color = Color3.fromRGB(30, 34, 38), Material = Enum.Material.Glass, Transparency = 0.2, Parent = model })
		Build.Part({ Name = "BedWall", Size = Vector3.new(0.3, 1.8, 6.4), CFrame = base * CFrame.new(side * 3.05, 3.1, 4.2), Color = color, Material = Enum.Material.Metal, Parent = model })
		Build.Part({ Name = "TailLight", Size = Vector3.new(0.8, 0.5, 0.1), CFrame = base * CFrame.new(side * 2.6, 3, 7.55), Color = Color3.fromRGB(140, 20, 20), Parent = model })
	end
	Build.Part({ Name = "Tailgate", Size = Vector3.new(6.4, 1.8, 0.3), CFrame = base * CFrame.new(0, 3.1, 7.35), Color = color, Material = Enum.Material.Metal, Parent = model })
	Build.Part({ Name = "Grille", Size = Vector3.new(5, 1.2, 0.1), CFrame = base * CFrame.new(0, 3, -7.45), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.Metal, Parent = model })
	for _, x in { -3.1, 3.1 } do
		for _, z in { -4.8, 4.6 } do
			wheel(model, base, x, z)
		end
	end
	local hp, hl = headlights(model, base, -7.4, 3.3, 3.2)
	return { Model = model, Headlights = hp, Lights = hl, Parts = parts }
end

return Vehicles
