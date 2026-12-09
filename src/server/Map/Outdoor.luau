--!strict
-- Everything outside the farmhouse: terrain, driveway, porch, vehicles, barn and hay loft,
-- chicken coop, woodpile, fences and the treeline.

local ServerStorage = game:GetService("ServerStorage")

local Build = require(script.Parent.Build)
local Vehicles = require(script.Parent.Vehicles)
local Doors = require(script.Parent.Parent.Doors)

local Outdoor = {}

local BARN_RED = Color3.fromRGB(116, 40, 34)
local WOOD = Color3.fromRGB(108, 80, 54)

local terrainBuilt = false

function Outdoor.BuildTerrain()
	if terrainBuilt then
		return
	end
	terrainBuilt = true
	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:FillBlock(CFrame.new(20, -4, -40), Vector3.new(720, 8, 720), Enum.Material.Grass)
	-- Driveway and parking area.
	terrain:FillBlock(CFrame.new(-12, -4, -92), Vector3.new(9, 8.2, 128), Enum.Material.Ground)
	terrain:FillBlock(CFrame.new(-19, -4, -44), Vector3.new(24, 8.2, 32), Enum.Material.Ground)
	-- Worn path from the side door to the barn.
	local from, to = Vector3.new(34, -4, -8), Vector3.new(58, -4, 30)
	terrain:FillBlock(CFrame.lookAt((from + to) / 2, to), Vector3.new(5, 8.2, (to - from).Magnitude), Enum.Material.Ground)
	-- County road.
	terrain:FillBlock(CFrame.new(20, -4, -160), Vector3.new(720, 8.3, 13), Enum.Material.Asphalt)
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(78, 92, 56))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(92, 76, 60))
	terrain:SetMaterialColor(Enum.Material.Asphalt, Color3.fromRGB(54, 54, 56))
	pcall(function()
		terrain.Decoration = true
	end)
end

local function inRect(p: Vector2, x1: number, z1: number, x2: number, z2: number): boolean
	return p.X >= x1 and p.X <= x2 and p.Y >= z1 and p.Y <= z2
end

local function distToSegment(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

local function tree(parent: Instance, x: number, z: number, rng: Random)
	local height = rng:NextNumber(18, 30)
	local trunkColor = Color3.fromRGB(62, 48, 38)
	Build.Cylinder({ Name = "Trunk", Size = Vector3.new(1.6, height * 0.62, 1.6), Base = Vector3.new(x, -0.5, z), Color = trunkColor, Material = Enum.Material.Wood, Parent = parent })
	local green = Color3.fromRGB(34, 52, 38):Lerp(Color3.fromRGB(48, 62, 40), rng:NextNumber())
	local layers = 3
	for i = 1, layers do
		local t = (i - 1) / layers
		local width = (1 - t * 0.6) * rng:NextNumber(9, 12)
		local y = height * (0.46 + t * 0.36)
		Build.Part({
			Name = "Needles",
			Size = Vector3.new(width, height * 0.24, width),
			CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
			Color = green,
			Material = Enum.Material.Grass,
			CastShadow = true,
			Parent = parent,
		})
	end
end

function Outdoor.Build(map: Instance, refs: { [string]: any })
	local outside = Build.Folder("Outside", map)
	local staging = ServerStorage:FindFirstChild("Staging") or Build.Folder("Staging", ServerStorage)
	staging:ClearAllChildren()

	-- Porch ---------------------------------------------------------------------------------
	local porch = Build.Folder("Porch", outside)
	Build.Part({ Name = "PorchFloor", Size = Vector3.new(20, 1.2, 7), Position = Vector3.new(-12, 0.4, -23.5), Color = Color3.fromRGB(120, 104, 88), Material = Enum.Material.WoodPlanks, Parent = porch })
	Build.Part({ Name = "Step", Size = Vector3.new(6, 0.6, 1.6), Position = Vector3.new(-12, 0.1, -27.8), Color = Color3.fromRGB(110, 96, 82), Material = Enum.Material.WoodPlanks, Parent = porch })
	Build.Part({ Name = "PorchRoof", Size = Vector3.new(21, 0.5, 8), Position = Vector3.new(-12, 9.5, -24), Color = Color3.fromRGB(70, 62, 60), Material = Enum.Material.Slate, Parent = porch })
	for _, x in { -21.5, -2.5 } do
		Build.Part({ Name = "Post", Size = Vector3.new(0.6, 8.5, 0.6), Position = Vector3.new(x, 5.25, -26.6), Color = Color3.fromRGB(230, 226, 214), Parent = porch })
		Build.Part({ Name = "Rail", Size = Vector3.new(0.3, 0.3, 6), Position = Vector3.new(x, 3.6, -23.6), Color = Color3.fromRGB(230, 226, 214), Parent = porch })
	end
	refs.Doormat = Build.Part({ Name = "Doormat", Size = Vector3.new(3.2, 0.12, 2), Position = Vector3.new(-12, 1.06, -21.4), Color = Color3.fromRGB(110, 84, 54), Material = Enum.Material.Fabric, Parent = porch })
	local porchLamp = Build.Part({ Name = "PorchLight", Size = Vector3.new(0.7, 1, 0.7), Position = Vector3.new(-9, 7.6, -20.9), Color = Color3.fromRGB(255, 226, 170), Material = Enum.Material.Neon, CastShadow = false, Parent = porch })
	refs.PorchLight = { Part = porchLamp, Light = Build.PointLight(porchLamp, 22, 0.9, Color3.fromRGB(255, 200, 140), true) }
	Build.Part({ Name = "PorchChair", Size = Vector3.new(2, 2, 2), Position = Vector3.new(-19, 2, -23), Color = Color3.fromRGB(80, 90, 80), Material = Enum.Material.Wood, Parent = porch })

	-- Electric meter on the east wall (he cuts the power here).
	refs.Meter = Build.Part({ Name = "ElectricMeter", Size = Vector3.new(0.6, 1.8, 1.4), Position = Vector3.new(31, 5, 1.5), Color = Color3.fromRGB(150, 156, 160), Material = Enum.Material.Metal, Parent = outside })

	-- Vehicles --------------------------------------------------------------------------------
	local car = Vehicles.Car("CaseyCar", outside, CFrame.lookAt(Vector3.new(-22, 0, -48), Vector3.new(-22, 0, 0)), Color3.fromRGB(122, 44, 40))
	refs.CarTrunk = car.Parts.Trunk
	refs.Car = car

	local grandpa = Vehicles.Truck("GrandpaTruck", outside, CFrame.lookAt(Vector3.new(48, 0, -24), Vector3.new(48, 0, -60)), Color3.fromRGB(70, 92, 112))
	refs.GrandpaTruck = grandpa

	local stranger = Vehicles.Truck("StrangerTruck", staging, CFrame.lookAt(Vector3.new(4, 0, -161), Vector3.new(-40, 0, -161)), Color3.fromRGB(58, 52, 46))
	refs.StrangerTruck = stranger

	local police = Vehicles.Car("PoliceCar", staging, CFrame.lookAt(Vector3.new(-10, 0, -44), Vector3.new(-12, 0, 0)), Color3.fromRGB(230, 230, 230))
	local barBase = police.Parts.Roof.CFrame
	local red = Build.Part({ Name = "LightRed", Size = Vector3.new(1.8, 0.5, 0.8), CFrame = barBase * CFrame.new(-1, 0.4, 0), Color = Color3.fromRGB(200, 30, 30), Material = Enum.Material.Neon, CastShadow = false, Parent = police.Model })
	local blue = Build.Part({ Name = "LightBlue", Size = Vector3.new(1.8, 0.5, 0.8), CFrame = barBase * CFrame.new(1, 0.4, 0), Color = Color3.fromRGB(40, 70, 230), Material = Enum.Material.Neon, CastShadow = false, Parent = police.Model })
	refs.PoliceCar = police
	refs.PoliceLights = {
		Red = Build.PointLight(red, 60, 3, Color3.fromRGB(255, 40, 40), false),
		Blue = Build.PointLight(blue, 60, 3, Color3.fromRGB(40, 80, 255), false),
	}

	-- Barn ------------------------------------------------------------------------------------
	local barn = Build.Folder("Barn", outside)
	Build.Part({ Name = "BarnFloor", Size = Vector3.new(40, 0.4, 40), Position = Vector3.new(80, 0, 30), Color = Color3.fromRGB(96, 80, 62), Material = Enum.Material.Ground, Parent = barn })
	local function barnWall(x1: number, z1: number, x2: number, z2: number, openings: { Build.Opening })
		Build.Wall(x1, z1, x2, z2, { Base = 0, Height = 16, Thickness = 1, Color = BARN_RED, Material = Enum.Material.WoodPlanks, Openings = openings, Parent = barn, Name = "BarnWall" })
	end
	barnWall(60, 10, 60, 50, { { At = 20, Width = 12, Bottom = 0, Top = 12 } })
	barnWall(100, 10, 100, 50, {})
	barnWall(60, 10, 100, 10, { { At = 16, Width = 3, Bottom = 8, Top = 10, Glass = true, Name = "BarnWindowS" } })
	barnWall(60, 50, 100, 50, {})
	-- Slid-open barn doors and trim.
	for _, z in { 20, 40 } do
		Build.Part({ Name = "BarnDoor", Size = Vector3.new(0.5, 12, 8), Position = Vector3.new(59.2, 6, z), Color = BARN_RED:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.WoodPlanks, Parent = barn })
	end
	Build.Part({ Name = "DoorRail", Size = Vector3.new(0.4, 0.4, 36), Position = Vector3.new(59, 12.4, 30), Color = Color3.fromRGB(40, 40, 40), Material = Enum.Material.Metal, Parent = barn })
	local rise, run = 9, 22
	local slope = math.atan2(rise, run)
	local len = math.sqrt(rise * rise + run * run)
	for _, side in { -1, 1 } do
		Build.Part({
			Name = "BarnRoof",
			Size = Vector3.new(44, 0.8, len),
			CFrame = CFrame.new(80, 16.4 + rise / 2, 30 + side * run / 2) * CFrame.Angles(side * slope, 0, 0),
			Color = Color3.fromRGB(78, 80, 84),
			Material = Enum.Material.CorrodedMetal,
			Parent = barn,
		})
	end
	for _, x in { 60, 100 } do
		Build.Wedge({ Name = "BarnGable", Size = Vector3.new(1, rise, 20), CFrame = CFrame.new(x, 16 + rise / 2, 20), Color = BARN_RED, Material = Enum.Material.WoodPlanks, Parent = barn })
		Build.Wedge({ Name = "BarnGable", Size = Vector3.new(1, rise, 20), CFrame = CFrame.new(x, 16 + rise / 2, 40) * CFrame.Angles(0, math.pi, 0), Color = BARN_RED, Material = Enum.Material.WoodPlanks, Parent = barn })
	end

	-- Loft, ladder and the things someone left up there.
	Build.Part({ Name = "Loft", Size = Vector3.new(20, 1, 40), Position = Vector3.new(90, 9.5, 30), Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = barn })
	for _, seg in { { 10.5, 38.4 }, { 41.6, 49.5 } } do
		local z1, z2 = seg[1], seg[2]
		Build.Part({ Name = "LoftRail", Size = Vector3.new(0.3, 0.3, z2 - z1), Position = Vector3.new(80.2, 12.6, (z1 + z2) / 2), Color = WOOD, Parent = barn })
		Build.Part({ Name = "LoftRailPost", Size = Vector3.new(0.3, 2.8, 0.3), Position = Vector3.new(80.2, 11.4, z1), Color = WOOD, Parent = barn })
		Build.Part({ Name = "LoftRailPost", Size = Vector3.new(0.3, 2.8, 0.3), Position = Vector3.new(80.2, 11.4, z2), Color = WOOD, Parent = barn })
	end
	Build.Truss({ Name = "Ladder", Size = Vector3.new(2, 12, 2), Position = Vector3.new(79, 6, 40), Color = WOOD, Material = Enum.Material.Wood, Parent = barn })
	refs.SleepingBag = Build.Part({ Name = "SleepingBag", Size = Vector3.new(2.6, 0.5, 6.2), Position = Vector3.new(94, 10.25, 44), Color = Color3.fromRGB(56, 74, 50), Material = Enum.Material.Fabric, Parent = barn })
	refs.Cans = Build.Folder("Cans", barn)
	for i = 0, 5 do
		Build.Cylinder({ Name = "Can", Size = Vector3.new(0.5, 0.7, 0.5), Base = Vector3.new(89 + (i % 3) * 0.7, 10, 46 + math.floor(i / 3) * 0.8), Color = Color3.fromRGB(170, 170, 160), Material = Enum.Material.Metal, Parent = refs.Cans })
	end
	refs.CoffeeCan = Build.Cylinder({ Name = "CoffeeCan", Size = Vector3.new(1, 1.2, 1), Base = Vector3.new(91.5, 10, 41.5), Color = Color3.fromRGB(150, 40, 30), Material = Enum.Material.Metal, Parent = barn })
	Build.Part({ Name = "Crate", Size = Vector3.new(2.2, 2, 2.2), Position = Vector3.new(89, 11, 40), Color = Color3.fromRGB(140, 110, 70), Material = Enum.Material.WoodPlanks, Parent = barn })
	refs.LoftPhoto = Build.Part({ Name = "Polaroid", Size = Vector3.new(0.9, 0.06, 1.05), Position = Vector3.new(89, 12.03, 40), Color = Color3.fromRGB(236, 232, 222), Parent = barn })
	local lantern = Build.Part({ Name = "Lantern", Size = Vector3.new(0.6, 0.9, 0.6), Position = Vector3.new(92, 10.45, 46.5), Color = Color3.fromRGB(60, 60, 50), Material = Enum.Material.Metal, Parent = barn })
	refs.LoftLantern = Build.PointLight(lantern, 10, 0.5, Color3.fromRGB(255, 170, 90), true)
	refs.LoftLantern.Enabled = false
	refs.LoftZone = { Min = Vector3.new(80, 9, 10), Max = Vector3.new(100, 20, 50) }

	-- Ground floor of the barn.
	local hay = Color3.fromRGB(186, 160, 90)
	for _, p in { Vector3.new(66, 1.2, 46), Vector3.new(70.5, 1.2, 46), Vector3.new(66, 3.6, 46), Vector3.new(84, 1.2, 47), Vector3.new(64, 1.2, 14), Vector3.new(97, 1.2, 46), Vector3.new(97, 3.6, 46) } do
		Build.Part({ Name = "HayBale", Size = Vector3.new(4, 2.4, 2.6), Position = p, Color = hay, Material = Enum.Material.Grass, Parent = barn })
	end
	for _, x in { 70, 78 } do
		Build.Part({ Name = "Stall", Size = Vector3.new(0.5, 5, 8), Position = Vector3.new(x, 2.5, 14.5), Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = barn })
	end
	Build.Part({ Name = "Workbench", Size = Vector3.new(2.6, 3, 8), Position = Vector3.new(98.5, 1.5, 30), Color = WOOD, Material = Enum.Material.Wood, Parent = barn })
	refs.GasCan = Build.Part({ Name = "GasCan", Size = Vector3.new(0.7, 1.2, 1.1), Position = Vector3.new(98.3, 3.6, 27), Color = Color3.fromRGB(170, 30, 25), Parent = barn })
	local generator = Build.Model("Generator", barn)
	refs.Generator = Build.Part({ Name = "GeneratorBody", Size = Vector3.new(4, 3, 2.6), Position = Vector3.new(93, 1.7, 13.4), Color = Color3.fromRGB(60, 84, 60), Material = Enum.Material.Metal, Parent = generator })
	Build.Part({ Name = "Tank", Size = Vector3.new(3, 1, 2), Position = Vector3.new(93, 3.7, 13.4), Color = Color3.fromRGB(180, 150, 40), Material = Enum.Material.Metal, Parent = generator })
	Build.Part({ Name = "Exhaust", Size = Vector3.new(0.4, 0.4, 1.2), Position = Vector3.new(95.2, 2.4, 13.4), Color = Color3.fromRGB(40, 40, 40), Material = Enum.Material.Metal, Parent = generator })
	local bulb = Build.Part({ Name = "BarnBulb", Size = Vector3.new(0.8, 0.8, 0.8), Shape = Enum.PartType.Ball, Position = Vector3.new(76, 14.5, 30), Color = Color3.fromRGB(120, 110, 90), Material = Enum.Material.Glass, CastShadow = false, Parent = barn })
	Build.Part({ Name = "BulbCord", Size = Vector3.new(0.1, 1.6, 0.1), Position = Vector3.new(76, 15.7, 30), Color = Color3.fromRGB(20, 20, 20), CanQuery = false, Parent = barn })
	local barnLight = Build.PointLight(bulb, 40, 0.8, Color3.fromRGB(255, 210, 150), true)
	barnLight.Enabled = false
	refs.BarnLight = { Part = bulb, Light = barnLight }
	refs.BarnZone = { Min = Vector3.new(60, -2, 10), Max = Vector3.new(100, 25, 50) }

	-- Chicken coop ----------------------------------------------------------------------------
	local coop = Build.Folder("Coop", outside)
	local coopColor = Color3.fromRGB(170, 150, 120)
	Build.Part({ Name = "CoopFloor", Size = Vector3.new(8, 0.5, 6), Position = Vector3.new(38, 0.25, 47), Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = coop })
	local function coopWall(x1: number, z1: number, x2: number, z2: number, openings: { Build.Opening })
		Build.Wall(x1, z1, x2, z2, { Base = 0.5, Height = 5.5, Thickness = 0.4, Color = coopColor, Material = Enum.Material.WoodPlanks, Openings = openings, Parent = coop, Name = "CoopWall" })
	end
	coopWall(34, 44, 42, 44, { { At = 4, Width = 3.1, Bottom = 0.5, Top = 4.5 } })
	coopWall(34, 50, 42, 50, {})
	coopWall(34, 44, 34, 50, {})
	coopWall(42, 44, 42, 50, {})
	Build.Part({ Name = "CoopRoof", Size = Vector3.new(9.5, 0.4, 7.5), CFrame = CFrame.new(38, 6.6, 47) * CFrame.Angles(math.rad(-12), 0, 0), Color = Color3.fromRGB(80, 70, 60), Material = Enum.Material.CorrodedMetal, Parent = coop })
	local coopDoor = Doors.Create({ Id = "Coop", Parent = coop, Hinge = Vector3.new(36.45, 0.5, 44), Direction = Vector3.xAxis, Width = 3.1, Height = 4, OpenAngle = 100, StartOpen = true, Thickness = 0.25, Color = Color3.fromRGB(140, 120, 90) })
	refs.CoopDoor = coopDoor
	refs.CoopSound = Build.Part({ Name = "Hens", Size = Vector3.one, Position = Vector3.new(38, 2, 48), Transparency = 1, CanCollide = false, CanQuery = false, Parent = coop })
	for _, p in { Vector3.new(44, 0, 44), Vector3.new(50, 0, 44), Vector3.new(50, 0, 50), Vector3.new(44, 0, 50) } do
		Build.Part({ Name = "RunPost", Size = Vector3.new(0.3, 3.5, 0.3), Position = p + Vector3.new(0, 1.75, 0), Color = WOOD, Parent = coop })
	end
	Build.Part({ Name = "RunWire", Size = Vector3.new(6, 3, 0.05), Position = Vector3.new(47, 1.5, 44), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.ForceField, Transparency = 0.5, Parent = coop })
	Build.Part({ Name = "RunWire", Size = Vector3.new(0.05, 3, 6), Position = Vector3.new(50, 1.5, 47), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.ForceField, Transparency = 0.5, Parent = coop })

	-- Woodpile ----------------------------------------------------------------------------------
	local woodpile = Build.Model("Woodpile", outside)
	local rng = Random.new(7)
	for row = 0, 2 do
		for i = 0, 4 - row do
			Build.Part({
				Name = "Log",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(3, 0.9, 0.9),
				CFrame = CFrame.new(50, 0.45 + row * 0.8, -4 + i * 0.95 + row * 0.45) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, 0),
				Color = Color3.fromRGB(110, 78, 50):Lerp(Color3.fromRGB(140, 104, 70), rng:NextNumber()),
				Material = Enum.Material.Wood,
				Parent = woodpile,
			})
		end
	end
	Build.Cylinder({ Name = "ChoppingBlock", Size = Vector3.new(2, 1.8, 2), Base = Vector3.new(46, 0, -1), Color = Color3.fromRGB(120, 92, 64), Material = Enum.Material.Wood, Parent = outside })
	refs.Woodpile = woodpile

	-- Fences, mailbox, power poles ----------------------------------------------------------
	local fences = Build.Folder("Fences", outside)
	for _, x in { -17.5, -6.5 } do
		for z = -66, -146, -10 do
			Build.Part({ Name = "FencePost", Size = Vector3.new(0.5, 4, 0.5), Position = Vector3.new(x, 1.5, z), Color = Color3.fromRGB(96, 80, 64), Material = Enum.Material.Wood, Parent = fences })
			if z > -146 then
				for _, y in { 1.6, 3 } do
					Build.Part({ Name = "FenceRail", Size = Vector3.new(0.2, 0.3, 10), Position = Vector3.new(x, y, z - 5), Color = Color3.fromRGB(110, 92, 72), Material = Enum.Material.Wood, Parent = fences })
				end
			end
		end
	end
	Build.Part({ Name = "MailboxPost", Size = Vector3.new(0.4, 3.6, 0.4), Position = Vector3.new(-4.5, 1.8, -151), Color = Color3.fromRGB(96, 80, 64), Parent = outside })
	Build.Part({ Name = "Mailbox", Size = Vector3.new(1.2, 1.2, 2), Position = Vector3.new(-4.5, 4, -151), Color = Color3.fromRGB(60, 60, 64), Material = Enum.Material.Metal, Parent = outside })
	local function pole(x: number, z: number)
		Build.Cylinder({ Name = "PowerPole", Size = Vector3.new(1, 26, 1), Base = Vector3.new(x, -1, z), Color = Color3.fromRGB(72, 60, 50), Material = Enum.Material.Wood, Parent = outside })
		Build.Part({ Name = "CrossArm", Size = Vector3.new(6, 0.4, 0.4), Position = Vector3.new(x, 23, z), Color = Color3.fromRGB(72, 60, 50), Material = Enum.Material.Wood, Parent = outside })
	end
	pole(4, -151)
	pole(18, -96)
	pole(36, -40)
	local function wire(a: Vector3, b: Vector3)
		Build.Part({ Name = "Wire", Size = Vector3.new(0.12, 0.12, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = Color3.fromRGB(20, 20, 20), CanCollide = false, CanQuery = false, CastShadow = false, Parent = outside })
	end
	wire(Vector3.new(4, 23.2, -151), Vector3.new(18, 23.2, -96))
	wire(Vector3.new(18, 23.2, -96), Vector3.new(36, 23.2, -40))
	wire(Vector3.new(36, 23.2, -40), Vector3.new(30.6, 11, 1.5))

	-- Trees ---------------------------------------------------------------------------------------
	local trees = Build.Folder("Trees", outside)
	local treeRng = Random.new(1031)
	local glimpse = Vector2.new(52, 86)
	local coopPos = Vector2.new(38, 42)
	local placed = 0
	local attempts = 0
	while placed < 240 and attempts < 4000 do
		attempts += 1
		local x = treeRng:NextNumber(-130, 190)
		local z = treeRng:NextNumber(-150, 175)
		local p = Vector2.new(x, z)
		local blocked = inRect(p, -70, -90, 125, 74) -- yard, house, barn
			or inRect(p, -32, -170, 8, -80) -- driveway corridor
			or (z > -168 and z < -152) -- road
			or distToSegment(p, coopPos, glimpse) < 8
			or (p - glimpse).Magnitude < 7
		-- Keep the south fields sparse.
		if not blocked and z < -90 and x > -70 and x < 125 then
			blocked = treeRng:NextNumber() < 0.85
		end
		if not blocked then
			tree(trees, x, z, treeRng)
			placed += 1
		end
	end
	refs.GlimpseSpot = CFrame.lookAt(Vector3.new(glimpse.X, 0, glimpse.Y), Vector3.new(coopPos.X, 0, coopPos.Y))

	-- Invisible boundary so nobody walks off into the fog ------------------------------------
	local bounds = Build.Folder("Bounds", outside)
	local function barrier(cx: number, cz: number, sx: number, sz: number)
		Build.Part({ Name = "Barrier", Size = Vector3.new(sx, 80, sz), Position = Vector3.new(cx, 40, cz), Transparency = 1, CanQuery = false, CastShadow = false, Parent = bounds })
	end
	barrier(-110, 0, 2, 350)
	barrier(170, 0, 2, 350)
	barrier(30, 168, 282, 2)
	barrier(30, -170, 282, 2)
end

return Outdoor
