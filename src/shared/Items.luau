--!strict
-- Items the player can carry. Each one is drawn in the lower right of the screen
-- (a first-person "viewmodel") built from simple parts, so no meshes are required.

export type PartDef = {
	Size: Vector3,
	Color: Color3,
	Material: Enum.Material?,
	Offset: CFrame, -- relative to the item's root
	Shape: Enum.PartType?,
}

export type ItemDef = {
	DisplayName: string,
	Hold: CFrame, -- relative to the camera
	Parts: { PartDef },
}

local Items: { [string]: ItemDef } = {
	Key = {
		DisplayName = "Spare key",
		Hold = CFrame.new(0.9, -0.8, -1.8) * CFrame.Angles(0, math.rad(-20), math.rad(80)),
		Parts = {
			{ Size = Vector3.new(0.08, 0.35, 0.04), Color = Color3.fromRGB(196, 168, 92), Material = Enum.Material.Metal, Offset = CFrame.new() },
			{ Size = Vector3.new(0.25, 0.25, 0.04), Color = Color3.fromRGB(196, 168, 92), Material = Enum.Material.Metal, Offset = CFrame.new(0, 0.28, 0) },
		},
	},
	Bag = {
		DisplayName = "Duffel bag",
		Hold = CFrame.new(1.4, -1.5, -2.4) * CFrame.Angles(0, math.rad(-15), 0),
		Parts = {
			{ Size = Vector3.new(1.6, 0.9, 0.9), Color = Color3.fromRGB(42, 58, 82), Material = Enum.Material.Fabric, Offset = CFrame.new() },
			{ Size = Vector3.new(0.15, 0.6, 0.15), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.Fabric, Offset = CFrame.new(0, 0.6, 0) },
		},
	},
	CatFood = {
		DisplayName = "Cat food",
		Hold = CFrame.new(1.1, -1.1, -2) * CFrame.Angles(0, math.rad(-25), 0),
		Parts = {
			{ Size = Vector3.new(0.7, 1, 0.3), Color = Color3.fromRGB(176, 52, 44), Material = Enum.Material.SmoothPlastic, Offset = CFrame.new() },
			{ Size = Vector3.new(0.5, 0.3, 0.31), Color = Color3.fromRGB(235, 210, 120), Material = Enum.Material.SmoothPlastic, Offset = CFrame.new(0, 0.1, 0) },
		},
	},
	Firewood = {
		DisplayName = "Firewood",
		Hold = CFrame.new(0.6, -1.4, -2.2) * CFrame.Angles(0, math.rad(80), 0),
		Parts = {
			{ Size = Vector3.new(2, 0.35, 0.35), Color = Color3.fromRGB(105, 74, 48), Material = Enum.Material.Wood, Offset = CFrame.new(0, 0, 0), Shape = Enum.PartType.Cylinder },
			{ Size = Vector3.new(2, 0.32, 0.32), Color = Color3.fromRGB(92, 64, 40), Material = Enum.Material.Wood, Offset = CFrame.new(0.1, 0.3, 0.15), Shape = Enum.PartType.Cylinder },
			{ Size = Vector3.new(2, 0.3, 0.3), Color = Color3.fromRGB(120, 84, 54), Material = Enum.Material.Wood, Offset = CFrame.new(-0.1, 0.05, 0.35), Shape = Enum.PartType.Cylinder },
		},
	},
	Matches = {
		DisplayName = "Matches",
		Hold = CFrame.new(0.9, -0.9, -1.8) * CFrame.Angles(0, math.rad(-20), 0),
		Parts = {
			{ Size = Vector3.new(0.4, 0.12, 0.25), Color = Color3.fromRGB(190, 40, 40), Material = Enum.Material.SmoothPlastic, Offset = CFrame.new() },
		},
	},
	TVDinner = {
		DisplayName = "TV dinner",
		Hold = CFrame.new(0.9, -1.2, -2) * CFrame.Angles(math.rad(10), math.rad(-10), 0),
		Parts = {
			{ Size = Vector3.new(1.1, 0.15, 0.8), Color = Color3.fromRGB(70, 70, 75), Material = Enum.Material.Metal, Offset = CFrame.new() },
			{ Size = Vector3.new(1, 0.05, 0.7), Color = Color3.fromRGB(200, 200, 205), Material = Enum.Material.Plastic, Offset = CFrame.new(0, 0.09, 0) },
		},
	},
	GasCan = {
		DisplayName = "Gas can",
		Hold = CFrame.new(1.3, -1.6, -2.3) * CFrame.Angles(0, math.rad(-10), 0),
		Parts = {
			{ Size = Vector3.new(0.6, 1.1, 1), Color = Color3.fromRGB(170, 30, 25), Material = Enum.Material.SmoothPlastic, Offset = CFrame.new() },
			{ Size = Vector3.new(0.15, 0.4, 0.15), Color = Color3.fromRGB(220, 190, 40), Material = Enum.Material.SmoothPlastic, Offset = CFrame.new(0, 0.7, -0.3) },
		},
	},
	Photo = {
		DisplayName = "Polaroid",
		Hold = CFrame.new(0, -0.3, -1.4) * CFrame.Angles(math.rad(-5), 0, 0),
		Parts = {
			{ Size = Vector3.new(0.9, 1.05, 0.02), Color = Color3.fromRGB(235, 232, 222), Material = Enum.Material.SmoothPlastic, Offset = CFrame.new() },
			{ Size = Vector3.new(0.78, 0.75, 0.025), Color = Color3.fromRGB(38, 44, 40), Material = Enum.Material.SmoothPlastic, Offset = CFrame.new(0, 0.09, 0) },
		},
	},
}

return Items
