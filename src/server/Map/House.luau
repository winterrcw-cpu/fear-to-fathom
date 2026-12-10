--!strict
-- The farmhouse: one storey, front door facing the driveway (-Z).
--
--   z=20  +----------------+-------+------------------+
--         |  Guest room    | Bath  |  Gran's room     |
--   z=6   +-----D----------+--D----+-------D----------+
--         |                  Hallway                   |
--   z=0   +------arch--------------+---doorway---------+
--         |  Living room           |   Kitchen        side
--         |  (fireplace on west)   |                  door
--   z=-20 +-------FRONT DOOR-------+------------------+
--        x=-30                    x=2                x=30

local Build = require(script.Parent.Build)
local Wardrobe = require(script.Parent.Wardrobe)
local Doors = require(script.Parent.Parent.Doors)

local FLOOR = 1
local WALL_H = 11
local CEIL = FLOOR + WALL_H

local C = {
	Floor = Color3.fromRGB(112, 80, 56),
	Siding = Color3.fromRGB(150, 162, 150),
	OuterWall = Color3.fromRGB(196, 184, 160),
	InnerWall = Color3.fromRGB(184, 168, 140),
	Ceiling = Color3.fromRGB(214, 208, 194),
	Roof = Color3.fromRGB(64, 58, 56),
	Trim = Color3.fromRGB(232, 228, 216),
	Wood = Color3.fromRGB(120, 88, 60),
	DarkWood = Color3.fromRGB(78, 56, 40),
	Brick = Color3.fromRGB(126, 72, 58),
	Fabric = Color3.fromRGB(92, 64, 56),
	Warm = Color3.fromRGB(255, 212, 166),
}

local House = {}

local function box(parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
	local props: any = {
		Name = name,
		Size = size,
		Position = pos,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	}
	if extra then
		for k, v in extra do
			props[k] = v
		end
	end
	return Build.Part(props)
end

local DOOR = function(at: number): Build.Opening
	return { At = at, Width = 4.2, Bottom = FLOOR, Top = FLOOR + 7.5 }
end
local WINDOW = function(at: number, name: string, width: number?): Build.Opening
	return { At = at, Width = width or 5, Bottom = FLOOR + 3, Top = FLOOR + 8, Glass = true, Name = name }
end

function House.Build(map: Instance, refs: { [string]: any })
	local house = Build.Folder("House", map)
	local walls = Build.Folder("Walls", house)
	local furniture = Build.Folder("Furniture", house)
	local glass: { [string]: BasePart } = {}

	local function addGlass(t: { [string]: BasePart })
		for k, v in t do
			glass[k] = v
		end
	end

	-- Floor, ceiling, roof -----------------------------------------------------------------
	box(house, "Foundation", Vector3.new(61, 3, 41), Vector3.new(0, FLOOR - 1.5, 0), Color3.fromRGB(110, 106, 100), Enum.Material.Concrete)
	box(house, "Floor", Vector3.new(60, 0.1, 40), Vector3.new(0, FLOOR - 0.04, 0), C.Floor, Enum.Material.WoodPlanks)
	box(house, "KitchenFloor", Vector3.new(28, 0.1, 20), Vector3.new(16, FLOOR - 0.02, -10), Color3.fromRGB(176, 166, 136), Enum.Material.Slate)
	box(house, "BathFloor", Vector3.new(12, 0.1, 14), Vector3.new(-2, FLOOR - 0.02, 13), Color3.fromRGB(190, 200, 205), Enum.Material.Slate)
	box(house, "Ceiling", Vector3.new(61, 0.6, 41), Vector3.new(0, CEIL + 0.3, 0), C.Ceiling)

	local rise, run = 8.5, 22
	local slope = math.atan2(rise, run)
	local len = math.sqrt(rise * rise + run * run)
	for _, side in { -1, 1 } do
		Build.Part({
			Name = "Roof",
			Size = Vector3.new(64, 0.8, len),
			CFrame = CFrame.new(0, CEIL + 0.4 + rise / 2, side * run / 2) * CFrame.Angles(side * slope, 0, 0),
			Color = C.Roof,
			Material = Enum.Material.Slate,
			Parent = house,
		})
	end
	for _, x in { -30.5, 30.5 } do
		Build.Wedge({ Name = "Gable", Size = Vector3.new(0.8, rise, 20), CFrame = CFrame.new(x, CEIL + 0.6 + rise / 2, -10), Color = C.Siding, Material = Enum.Material.WoodPlanks, Parent = house })
		Build.Wedge({ Name = "Gable", Size = Vector3.new(0.8, rise, 20), CFrame = CFrame.new(x, CEIL + 0.6 + rise / 2, 10) * CFrame.Angles(0, math.pi, 0), Color = C.Siding, Material = Enum.Material.WoodPlanks, Parent = house })
	end
	-- Chimney on the west wall.
	box(house, "Chimney", Vector3.new(3, 26, 6), Vector3.new(-32, 13, -8), C.Brick, Enum.Material.Brick)

	-- Exterior walls (with a thin siding skin outside) --------------------------------------
	local function exterior(x1: number, z1: number, x2: number, z2: number, openings: { Build.Opening }, outward: Vector3)
		addGlass(Build.Wall(x1, z1, x2, z2, { Base = FLOOR, Height = WALL_H, Color = C.OuterWall, Openings = openings, Parent = walls, Name = "ExteriorWall" }))
		local o = outward * 0.6
		local skin = {}
		for _, op in openings do
			local c = table.clone(op)
			c.Glass = nil
			table.insert(skin, c)
		end
		Build.Wall(x1 + o.X, z1 + o.Z, x2 + o.X, z2 + o.Z, { Base = FLOOR - 1, Height = WALL_H + 1, Thickness = 0.2, Color = C.Siding, Material = Enum.Material.WoodPlanks, Openings = skin, Parent = walls, Name = "Siding" })
	end

	exterior(-30, -20, 30, -20, { DOOR(18), WINDOW(6, "LivingWindow"), WINDOW(46, "KitchenWindow") }, Vector3.new(0, 0, -1))
	exterior(-30, 20, 30, 20, {
		WINDOW(8, "GuestWindow"),
		{ At = 28, Width = 2.5, Bottom = FLOOR + 5.5, Top = FLOOR + 8, Glass = true, Name = "BathWindow" },
		WINDOW(42, "GranWindow"),
	}, Vector3.new(0, 0, 1))
	exterior(-30, -20, -30, 20, { WINDOW(23, "HallWindowW", 3) }, Vector3.new(-1, 0, 0))
	exterior(30, -20, 30, 20, { DOOR(12), WINDOW(33, "GranWindowE", 4), WINDOW(23, "HallWindowE", 3) }, Vector3.new(1, 0, 0))

	-- Interior walls ---------------------------------------------------------------------
	local function interior(x1: number, z1: number, x2: number, z2: number, openings: { Build.Opening })
		Build.Wall(x1, z1, x2, z2, { Base = FLOOR, Height = WALL_H, Thickness = 0.5, Color = C.InnerWall, Openings = openings, Parent = walls, Name = "InteriorWall" })
	end
	interior(-29.5, 0, 29.5, 0, {
		{ At = 14.5, Width = 6, Bottom = FLOOR, Top = FLOOR + 8 }, -- living room arch
		{ At = 39.5, Width = 4.2, Bottom = FLOOR, Top = FLOOR + 7.5 }, -- kitchen doorway
	})
	interior(-29.5, 6, 29.5, 6, { DOOR(15.5), DOOR(27.5), DOOR(45.5) })
	interior(2, -19.5, 2, -0.25, { { At = 13.5, Width = 5, Bottom = FLOOR, Top = FLOOR + 8 } })
	interior(-8, 6.25, -8, 19.5, {})
	interior(4, 6.25, 4, 19.5, {})

	-- Baseboards / trim along the hallway so it doesn't look flat.
	box(walls, "Trim", Vector3.new(59, 0.5, 0.15), Vector3.new(0, FLOOR + 0.25, 0.33), C.Trim)
	box(walls, "Trim", Vector3.new(59, 0.5, 0.15), Vector3.new(0, FLOOR + 0.25, 5.67), C.Trim)

	-- Doors ------------------------------------------------------------------------------
	Doors.Create({ Id = "Front", Parent = house, Hinge = Vector3.new(-14.05, FLOOR, -20), Direction = Vector3.xAxis, Width = 4.1, Height = 7.5, OpenAngle = -95, Lockable = true, Locked = true, Peephole = true, Color = Color3.fromRGB(96, 46, 40) })
	Doors.Create({ Id = "Side", Parent = house, Hinge = Vector3.new(30, FLOOR, -10.05), Direction = Vector3.zAxis, Width = 4.1, Height = 7.5, OpenAngle = -95, Lockable = true, Locked = true, Color = Color3.fromRGB(64, 84, 74) })
	local white = Color3.fromRGB(206, 200, 188)
	Doors.Create({ Id = "Guest", Parent = house, Hinge = Vector3.new(-16.05, FLOOR, 6), Direction = Vector3.xAxis, Width = 4.1, Height = 7.5, OpenAngle = -95, Color = white, StartOpen = true })
	Doors.Create({ Id = "Bath", Parent = house, Hinge = Vector3.new(-4.05, FLOOR, 6), Direction = Vector3.xAxis, Width = 4.1, Height = 7.5, OpenAngle = -95, Color = white })
	Doors.Create({ Id = "Gran", Parent = house, Hinge = Vector3.new(13.95, FLOOR, 6), Direction = Vector3.xAxis, Width = 4.1, Height = 7.5, OpenAngle = -95, Color = white })

	-- Ceiling lights -----------------------------------------------------------------------
	local lights = {}
	local function ceilingLight(name: string, x: number, z: number, range: number)
		local fixture = box(house, name, Vector3.new(2, 0.35, 2), Vector3.new(x, CEIL - 0.2, z), Color3.fromRGB(255, 236, 200), Enum.Material.Neon, { CastShadow = false })
		local light = Build.PointLight(fixture, range, 0.9, C.Warm, true)
		table.insert(lights, { Part = fixture, Light = light })
	end
	ceilingLight("LivingLight", -14, -10, 26)
	ceilingLight("KitchenLight", 16, -10, 26)
	ceilingLight("HallLightW", -15, 3, 16)
	ceilingLight("HallLightE", 15, 3, 16)
	ceilingLight("GuestLight", -19, 13, 20)
	ceilingLight("BathLight", -2, 13, 14)
	ceilingLight("GranLight", 17, 13, 22)
	refs.HouseLights = lights

	-- Living room ----------------------------------------------------------------------------
	box(furniture, "Hearth", Vector3.new(4, 0.4, 7), Vector3.new(-28, FLOOR + 0.2, -8), C.Brick, Enum.Material.Brick)
	box(furniture, "FireplaceSide", Vector3.new(3, 8.1, 1), Vector3.new(-28, FLOOR + 0.4 + 4.05, -10.5), C.Brick, Enum.Material.Brick)
	box(furniture, "FireplaceSide", Vector3.new(3, 8.1, 1), Vector3.new(-28, FLOOR + 0.4 + 4.05, -5.5), C.Brick, Enum.Material.Brick)
	box(furniture, "FireplaceTop", Vector3.new(3, 3.5, 4), Vector3.new(-28, FLOOR + 6.75, -8), C.Brick, Enum.Material.Brick)
	box(furniture, "ChimneyBreast", Vector3.new(3, 2.6, 6), Vector3.new(-28, FLOOR + 9.8, -8), C.Brick, Enum.Material.Brick)
	box(furniture, "Mantel", Vector3.new(3.7, 0.35, 7.4), Vector3.new(-27.65, FLOOR + 8.6, -8), C.DarkWood, Enum.Material.Wood)
	box(furniture, "Soot", Vector3.new(0.2, 4.6, 4), Vector3.new(-29.4, FLOOR + 2.7, -8), Color3.fromRGB(20, 18, 18), Enum.Material.Slate)
	-- On the mantel's front ledge: behind x = -26.5 is the chimney breast, where the ray can't reach.
	refs.Matches = box(furniture, "Matches", Vector3.new(0.3, 0.18, 0.5), Vector3.new(-26.15, FLOOR + 8.865, -6), Color3.fromRGB(190, 40, 40))

	local fireLogs = box(furniture, "FireLogs", Vector3.new(2, 0.5, 2.6), Vector3.new(-28.4, FLOOR + 0.65, -8), Color3.fromRGB(70, 48, 32), Enum.Material.Wood, { Transparency = 1, CanCollide = false })
	local fire = Instance.new("Fire")
	fire.Enabled = false
	fire.Size = 4
	fire.Heat = 6
	fire.Color = Color3.fromRGB(255, 140, 50)
	fire.SecondaryColor = Color3.fromRGB(255, 60, 20)
	fire.Parent = fireLogs
	local fireLight = Build.PointLight(fireLogs, 24, 2.2, Color3.fromRGB(255, 140, 70), true)
	fireLight.Enabled = false
	refs.FireLogs = fireLogs
	refs.Fire = fire
	refs.FireLight = fireLight
	refs.FireplaceOpening = box(furniture, "FireplaceOpening", Vector3.new(0.3, 4.4, 4), Vector3.new(-26.6, FLOOR + 2.6, -8), Color3.new(), nil, { Transparency = 1, CanCollide = false })

	refs.FirewoodBin = box(furniture, "FirewoodBin", Vector3.new(2.6, 1.6, 2.2), Vector3.new(-28, FLOOR + 0.8, -2.6), C.DarkWood, Enum.Material.Wood)
	refs.BinLogs = {}
	for i = 1, 2 do
		local log = box(furniture, "BinLog", Vector3.new(2.2, 0.5, 1.6), Vector3.new(-28, FLOOR + 1.4 + i * 0.4, -2.6), Color3.fromRGB(100, 72, 46), Enum.Material.Wood, { Transparency = 1, CanCollide = false, CanQuery = false })
		table.insert(refs.BinLogs, log)
	end

	box(furniture, "Rug", Vector3.new(9, 0.05, 11), Vector3.new(-21.5, FLOOR + 0.03, -8), Color3.fromRGB(110, 42, 40), Enum.Material.Fabric)
	box(furniture, "CouchBase", Vector3.new(3, 1.6, 7), Vector3.new(-20.5, FLOOR + 0.8, -8), C.Fabric, Enum.Material.Fabric)
	box(furniture, "CouchBack", Vector3.new(1, 3, 7), Vector3.new(-18.5, FLOOR + 1.5, -8), C.Fabric, Enum.Material.Fabric)
	box(furniture, "CouchArm", Vector3.new(4, 2.2, 0.8), Vector3.new(-20, FLOOR + 1.1, -11.9), C.Fabric, Enum.Material.Fabric)
	box(furniture, "CouchArm", Vector3.new(4, 2.2, 0.8), Vector3.new(-20, FLOOR + 1.1, -4.1), C.Fabric, Enum.Material.Fabric)
	box(furniture, "Blanket", Vector3.new(2.6, 0.2, 2.4), Vector3.new(-20.6, FLOOR + 2.08, -6), Color3.fromRGB(160, 120, 60), Enum.Material.Fabric)

	box(furniture, "TVStand", Vector3.new(4, 2, 1.8), Vector3.new(-25, FLOOR + 1, -18.6), C.DarkWood, Enum.Material.Wood)
	box(furniture, "TV", Vector3.new(3.6, 2.8, 2), Vector3.new(-25, FLOOR + 3.4, -18.6), Color3.fromRGB(40, 36, 34))
	local screen = box(furniture, "TVScreen", Vector3.new(3, 2.2, 0.05), Vector3.new(-25, FLOOR + 3.45, -17.58), Color3.fromRGB(18, 20, 22), Enum.Material.Glass)
	local tvLight = Build.PointLight(screen, 16, 0, Color3.fromRGB(150, 180, 255), false)
	refs.TVScreen = screen
	refs.TVLight = tvLight

	box(furniture, "ArmchairSeat", Vector3.new(3, 1.6, 3), Vector3.new(-7.5, FLOOR + 0.8, -15), C.Fabric, Enum.Material.Fabric)
	box(furniture, "ArmchairBack", Vector3.new(3, 2.4, 0.8), Vector3.new(-7.5, FLOOR + 2.8, -16.6), C.Fabric, Enum.Material.Fabric)
	box(furniture, "Bookshelf", Vector3.new(5, 8, 1.4), Vector3.new(-3, FLOOR + 4, -19.2), C.DarkWood, Enum.Material.Wood)
	local bookColors = { Color3.fromRGB(120, 40, 40), Color3.fromRGB(40, 60, 100), Color3.fromRGB(60, 90, 50), Color3.fromRGB(150, 130, 80) }
	for shelf = 0, 3 do
		for i = 0, 6 do
			box(furniture, "Book", Vector3.new(0.5, 1.3, 0.3), Vector3.new(-5 + i * 0.62, FLOOR + 1.2 + shelf * 1.9, -18.4), bookColors[(i + shelf) % 4 + 1], nil, { CanCollide = false })
		end
	end

	-- Curtains (open by default; the story closes them).
	refs.CurtainL = box(furniture, "Curtain", Vector3.new(0.9, 6.8, 0.2), Vector3.new(-27, FLOOR + 5.4, -19.3), Color3.fromRGB(130, 52, 46), Enum.Material.Fabric, { CanCollide = false })
	refs.CurtainR = box(furniture, "Curtain", Vector3.new(0.9, 6.8, 0.2), Vector3.new(-21, FLOOR + 5.4, -19.3), Color3.fromRGB(130, 52, 46), Enum.Material.Fabric, { CanCollide = false })

	-- Kitchen --------------------------------------------------------------------------------
	box(furniture, "Counter", Vector3.new(21, 3.4, 2.6), Vector3.new(13.5, FLOOR + 1.7, -18.7), Color3.fromRGB(150, 118, 84), Enum.Material.Wood)
	box(furniture, "Countertop", Vector3.new(21.2, 0.25, 2.8), Vector3.new(13.5, FLOOR + 3.52, -18.6), Color3.fromRGB(204, 198, 182), Enum.Material.Marble)
	box(furniture, "Sink", Vector3.new(3, 0.08, 1.8), Vector3.new(16, FLOOR + 3.66, -18.7), Color3.fromRGB(150, 155, 160), Enum.Material.Metal)
	box(furniture, "Stove", Vector3.new(3, 3.66, 2.7), Vector3.new(9, FLOOR + 1.83, -18.65), Color3.fromRGB(222, 220, 212))
	for _, offset in { Vector3.new(-0.7, 0, -0.5), Vector3.new(0.7, 0, -0.5), Vector3.new(-0.7, 0, 0.5), Vector3.new(0.7, 0, 0.5) } do
		box(furniture, "Burner", Vector3.new(0.9, 0.06, 0.9), Vector3.new(9, FLOOR + 3.69, -18.65) + offset, Color3.fromRGB(30, 30, 30))
	end
	local microwave = box(furniture, "Microwave", Vector3.new(2.4, 1.4, 1.7), Vector3.new(5, FLOOR + 4.35, -18.9), Color3.fromRGB(60, 60, 62))
	box(furniture, "MicrowaveWindow", Vector3.new(1.4, 0.9, 0.05), Vector3.new(4.7, FLOOR + 4.35, -18.03), Color3.fromRGB(20, 22, 20), Enum.Material.Glass, { CanQuery = false })
	local mwLight = Build.PointLight(microwave, 6, 1.5, Color3.fromRGB(255, 220, 140), false)
	mwLight.Enabled = false
	refs.Microwave = microwave
	refs.MicrowaveLight = mwLight

	refs.Fridge = box(furniture, "Fridge", Vector3.new(3, 7, 3.4), Vector3.new(28.2, FLOOR + 3.5, -18.2), Color3.fromRGB(226, 222, 210))
	box(furniture, "FridgeSeam", Vector3.new(3.02, 0.08, 0.05), Vector3.new(28.2, FLOOR + 4.8, -16.48), Color3.fromRGB(90, 90, 90), nil, { CanQuery = false })
	box(furniture, "FridgeHandle", Vector3.new(0.15, 1.2, 0.2), Vector3.new(27.1, FLOOR + 5.8, -16.4), Color3.fromRGB(180, 180, 180), Enum.Material.Metal, { CanQuery = false })
	refs.Drawer = box(furniture, "Drawer", Vector3.new(2, 0.7, 0.12), Vector3.new(13, FLOOR + 2.9, -17.38), Color3.fromRGB(134, 102, 72), Enum.Material.Wood)
	refs.CatFood = box(furniture, "CatFood", Vector3.new(1, 1.4, 0.5), Vector3.new(21, FLOOR + 4.35, -18.8), Color3.fromRGB(176, 52, 44))

	box(furniture, "TableTop", Vector3.new(5, 0.3, 4), Vector3.new(16, FLOOR + 2.85, -10), C.Wood, Enum.Material.Wood)
	for _, o in { Vector3.new(-2.2, 0, -1.7), Vector3.new(2.2, 0, -1.7), Vector3.new(-2.2, 0, 1.7), Vector3.new(2.2, 0, 1.7) } do
		box(furniture, "TableLeg", Vector3.new(0.3, 2.7, 0.3), Vector3.new(16, FLOOR + 1.35, -10) + o, C.Wood, Enum.Material.Wood)
	end
	refs.Table = furniture:FindFirstChild("TableTop")
	for _, side in { -1, 1 } do
		box(furniture, "ChairSeat", Vector3.new(1.8, 0.3, 1.8), Vector3.new(16 + side * 3.4, FLOOR + 1.9, -10), C.Wood, Enum.Material.Wood)
		box(furniture, "ChairBack", Vector3.new(0.3, 2.4, 1.8), Vector3.new(16 + side * 4.2, FLOOR + 3.2, -10), C.Wood, Enum.Material.Wood)
		box(furniture, "ChairLegs", Vector3.new(1.6, 1.75, 1.6), Vector3.new(16 + side * 3.4, FLOOR + 0.875, -10), C.Wood, Enum.Material.Wood, { Transparency = 1 })
	end
	refs.DinnerPlate = box(furniture, "Dinner", Vector3.new(1.1, 0.12, 0.8), Vector3.new(16, FLOOR + 3.06, -10), Color3.fromRGB(80, 80, 84), Enum.Material.Metal, { Transparency = 1, CanCollide = false, CanQuery = false })

	refs.Landline = box(furniture, "Landline", Vector3.new(0.9, 1.6, 0.4), Vector3.new(5, FLOOR + 4.6, -0.45), Color3.fromRGB(214, 200, 170))
	box(furniture, "LandlineCord", Vector3.new(0.08, 1.4, 0.08), Vector3.new(5.3, FLOOR + 3.3, -0.55), Color3.fromRGB(214, 200, 170), nil, { CanQuery = false })

	local bowl = Build.Cylinder({ Name = "CatBowl", Size = Vector3.new(1.3, 0.35, 1.3), Base = Vector3.new(26.5, FLOOR, -3.5), Color = Color3.fromRGB(70, 110, 160), Parent = furniture })
	refs.CatBowl = bowl
	refs.CatBowlFood = Build.Cylinder({ Name = "CatBowlFood", Size = Vector3.new(1.0, 0.1, 1.0), Base = Vector3.new(26.5, FLOOR + 0.3, -3.5), Color = Color3.fromRGB(130, 90, 50), Material = Enum.Material.Pebble, Transparency = 1, CanCollide = false, CanQuery = false, Parent = furniture })

	-- Hallway --------------------------------------------------------------------------------
	box(furniture, "HallTable", Vector3.new(1.6, 2.6, 4), Vector3.new(-28.6, FLOOR + 1.3, 3), C.DarkWood, Enum.Material.Wood)
	box(furniture, "HallClock", Vector3.new(1.4, 1.4, 0.2), Vector3.new(6, FLOOR + 7, 5.65), Color3.fromRGB(230, 225, 210))
	for i, x in { -6, -1, 20 } do
		box(furniture, "PhotoFrame", Vector3.new(1.4, 1.8, 0.12), Vector3.new(x, FLOOR + 5.5 + (i % 2) * 0.5, 0.33), C.DarkWood, Enum.Material.Wood)
		box(furniture, "Photo", Vector3.new(1.1, 1.4, 0.05), Vector3.new(x, FLOOR + 5.5 + (i % 2) * 0.5, 0.41), Color3.fromRGB(150 - i * 20, 140, 120), nil, { CanQuery = false })
	end

	-- Guest room -----------------------------------------------------------------------------
	local function bed(name: string, x: number, width: number, blanket: Color3): Part
		box(furniture, name .. "Frame", Vector3.new(width, 1.6, 7), Vector3.new(x, FLOOR + 0.8, 16.5), C.DarkWood, Enum.Material.Wood)
		local mattress = box(furniture, name .. "Mattress", Vector3.new(width - 0.2, 0.8, 6.6), Vector3.new(x, FLOOR + 2, 16.6), Color3.fromRGB(226, 226, 232), Enum.Material.Fabric)
		box(furniture, name .. "Pillow", Vector3.new(width - 2, 0.5, 1.2), Vector3.new(x, FLOOR + 2.6, 19.2), Color3.fromRGB(240, 240, 240), Enum.Material.Fabric)
		box(furniture, name .. "Blanket", Vector3.new(width - 0.1, 0.3, 4.6), Vector3.new(x, FLOOR + 2.45, 15.1), blanket, Enum.Material.Fabric)
		box(furniture, name .. "Headboard", Vector3.new(width + 0.2, 4.4, 0.5), Vector3.new(x, FLOOR + 2.2, 19.6), C.DarkWood, Enum.Material.Wood)
		return mattress
	end
	refs.GuestBed = bed("GuestBed", -12.5, 5, Color3.fromRGB(64, 86, 118))
	refs.BagOnBed = box(furniture, "BagOnBed", Vector3.new(1.8, 0.9, 1), Vector3.new(-12.5, FLOOR + 3.05, 14), Color3.fromRGB(42, 58, 82), Enum.Material.Fabric, { Transparency = 1, CanCollide = false, CanQuery = false })
	box(furniture, "Nightstand", Vector3.new(2, 2.2, 2), Vector3.new(-17, FLOOR + 1.1, 18.6), C.Wood, Enum.Material.Wood)
	local lamp = box(furniture, "LampShade", Vector3.new(1.1, 1, 1.1), Vector3.new(-17, FLOOR + 3, 18.6), Color3.fromRGB(240, 220, 180), Enum.Material.Fabric, { CanCollide = false })
	local lampLight = Build.PointLight(lamp, 12, 0.6, C.Warm, true)
	table.insert(lights, { Part = lamp, Light = lampLight })
	box(furniture, "GuestRug", Vector3.new(6, 0.05, 4), Vector3.new(-19, FLOOR + 0.03, 11), Color3.fromRGB(70, 80, 60), Enum.Material.Fabric)

	-- Bathroom -------------------------------------------------------------------------------
	box(furniture, "Tub", Vector3.new(3.6, 2.2, 7), Vector3.new(-5.9, FLOOR + 1.1, 16.4), Color3.fromRGB(236, 236, 232))
	box(furniture, "Toilet", Vector3.new(1.6, 1.8, 2.2), Vector3.new(2.6, FLOOR + 0.9, 18.6), Color3.fromRGB(236, 236, 232))
	box(furniture, "BathSink", Vector3.new(2.4, 3, 1.6), Vector3.new(-0.5, FLOOR + 1.5, 19), Color3.fromRGB(236, 236, 232))
	box(furniture, "Mirror", Vector3.new(2.2, 2.6, 0.1), Vector3.new(-0.5, FLOOR + 5.4, 19.42), Color3.fromRGB(180, 190, 195), Enum.Material.Glass, { Reflectance = 0.4 })

	-- Gran's room ----------------------------------------------------------------------------
	bed("GranBed", 22, 6, Color3.fromRGB(150, 110, 120))
	box(furniture, "Dresser", Vector3.new(5, 3.5, 2), Vector3.new(22, FLOOR + 1.75, 7.3), C.Wood, Enum.Material.Wood)
	refs.GranPhoto = box(furniture, "FramedPhoto", Vector3.new(1, 1.3, 0.2), Vector3.new(21, FLOOR + 4.15, 7.4), C.DarkWood, Enum.Material.Wood)
	box(furniture, "GranRug", Vector3.new(8, 0.05, 5), Vector3.new(17, FLOOR + 0.03, 11), Color3.fromRGB(120, 100, 70), Enum.Material.Fabric)

	-- Hiding spots ---------------------------------------------------------------------------
	refs.HideSpots = {
		Guest = Wardrobe.Create("GuestWardrobe", furniture, CFrame.lookAt(Vector3.new(-26.6, FLOOR, 12), Vector3.new(-20, FLOOR, 12)), Color3.fromRGB(122, 92, 64)),
		Gran = Wardrobe.Create("GranWardrobe", furniture, CFrame.lookAt(Vector3.new(7.4, FLOOR, 13), Vector3.new(14, FLOOR, 13)), Color3.fromRGB(104, 76, 54)),
		Pantry = Wardrobe.Create("Pantry", furniture, CFrame.lookAt(Vector3.new(22, FLOOR, -3.4), Vector3.new(22, FLOOR, -10)), Color3.fromRGB(150, 118, 84)),
	}

	refs.Glass = glass
	refs.Floor = FLOOR
	refs.HouseBounds = { Min = Vector3.new(-30, -2, -20), Max = Vector3.new(30, 20, 20) }
end

return House
