--!strict
-- A tall cupboard with slatted doors you can hide in. While hidden, the camera sits just
-- behind the slats so you peek out through the gaps.

local Build = require(script.Parent.Build)

export type HideSpot = {
	Name: string,
	Model: Model,
	Front: CFrame, -- floor-level centre of the doors, looking out into the room
	Inside: CFrame, -- where the player's root part goes
	View: CFrame, -- camera while hiding
	Exit: CFrame, -- where the player steps out to
	SearchPoint: Vector3, -- where the stalker stands to check it
}

local Wardrobe = {}

function Wardrobe.Create(name: string, parent: Instance, front: CFrame, color: Color3): HideSpot
	local model = Build.Model(name, parent)
	local depth = 2.9
	local width = 4.8
	local height = 8.8
	local function at(x: number, y: number, z: number): CFrame
		return front * CFrame.new(x, y, z)
	end
	local wood = Enum.Material.Wood

	-- Local -Z points out of the doors; the body sits behind (+Z).
	Build.Part({ Name = "Back", Size = Vector3.new(width, height, 0.3), CFrame = at(0, height / 2, depth - 0.15), Color = color, Material = wood, Parent = model })
	Build.Part({ Name = "SideL", Size = Vector3.new(0.3, height, depth), CFrame = at(-width / 2 + 0.15, height / 2, depth / 2), Color = color, Material = wood, Parent = model })
	Build.Part({ Name = "SideR", Size = Vector3.new(0.3, height, depth), CFrame = at(width / 2 - 0.15, height / 2, depth / 2), Color = color, Material = wood, Parent = model })
	Build.Part({ Name = "Top", Size = Vector3.new(width + 0.3, 0.35, depth + 0.3), CFrame = at(0, height + 0.15, depth / 2), Color = color, Material = wood, Parent = model })
	Build.Part({ Name = "Bottom", Size = Vector3.new(width, 0.4, depth), CFrame = at(0, 0.2, depth / 2), Color = color, Material = wood, Parent = model })

	-- Slatted doors: thin horizontal boards with gaps between them.
	local doorColor = color:Lerp(Color3.new(0, 0, 0), 0.12)
	local y = 0.7
	while y < height - 0.3 do
		Build.Part({
			Name = "Slat",
			Size = Vector3.new(width - 0.6, 0.32, 0.1),
			CFrame = at(0, y, 0.1) * CFrame.Angles(math.rad(-25), 0, 0),
			Color = doorColor,
			Material = wood,
			CastShadow = false,
			Parent = model,
		})
		y += 0.55
	end
	-- Door stiles and a centre seam so it reads as a pair of doors.
	for _, x in { -width / 2 + 0.45, 0, width / 2 - 0.45 } do
		Build.Part({ Name = "Stile", Size = Vector3.new(0.25, height - 0.4, 0.14), CFrame = at(x, height / 2, 0.08), Color = doorColor, Material = wood, Parent = model })
	end
	-- Clothes on a rail, for flavour.
	Build.Part({ Name = "Rail", Size = Vector3.new(width - 0.7, 0.12, 0.12), CFrame = at(0, 7.4, depth / 2 + 0.4), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.Metal, CanCollide = false, Parent = model })
	local coatColors = { Color3.fromRGB(70, 60, 50), Color3.fromRGB(110, 40, 40), Color3.fromRGB(50, 60, 80) }
	for i, c in coatColors do
		Build.Part({
			Name = "Coat",
			Size = Vector3.new(0.25, 3.6, 1.8),
			CFrame = at(-1.5 + (i - 1) * 0.5 + (if i == 3 then 1.6 else 0), 5.5, depth / 2 + 0.4),
			Color = c,
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = model,
		})
	end

	model.PrimaryPart = model:FindFirstChild("Back") :: BasePart

	return {
		Name = name,
		Model = model,
		Front = front,
		Inside = at(0, 3.1, depth / 2 - 0.1) * CFrame.Angles(0, 0, 0),
		View = at(0, 4.7, 0.6),
		Exit = at(0, 3.1, -2.8),
		SearchPoint = at(0, 0, -3.2).Position,
	}
end

return Wardrobe
