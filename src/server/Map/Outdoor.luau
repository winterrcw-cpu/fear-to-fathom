--!strict
-- The parts of the outdoors the story touches, rebuilt with the map on every restart:
-- porch, vehicles, barn and hay loft, chicken coop, woodpile and the invisible boundary.
-- Static scenery (trees, cornfield, windmill, fences...) lives in Nature/Props instead.

local ServerStorage = game:GetService("ServerStorage")

local Build = require(script.Parent.Build)
local Meshes = require(script.Parent.Meshes)
local Vehicles = require(script.Parent.Vehicles)
local Terrain = require(script.Parent.Terrain)
local Doors = require(script.Parent.Parent.Doors)
local BarnRooms = require(script.Parent.BarnRooms)

local Outdoor = {}

local M = Enum.Material
local BARN_RED = Color3.fromRGB(116, 40, 34)
local WOOD = Color3.fromRGB(108, 80, 54)
local WHITE_TRIM = Color3.fromRGB(226, 222, 210)

type P = { [string]: any }

local function box(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?, extra: P?): Part
	local t: P = { Name = name, Size = size, CFrame = cf, Color = colour, Material = material or M.SmoothPlastic, Parent = parent }
	if extra then
		for k, v in extra do
			t[k] = v
		end
	end
	return Build.Part(t :: any)
end

local function look(parent: Instance, name: string, colour: Color3, material: Enum.Material, extra: P?): P
	local t: P = { Name = name, Color = colour, Material = material, Parent = parent }
	if extra then
		for k, v in extra do
			t[k] = v
		end
	end
	return t
end

-- A run of railing: top and bottom rail plus spindles, from a to b (porch floor at y = 1).
local function railing(parent: Instance, a: Vector3, b: Vector3)
	local paint = look(parent, "Railing", WHITE_TRIM, M.Wood)
	local spindle = look(parent, "Spindle", WHITE_TRIM, M.Wood, { CanQuery = false })
	for _, y in { 1.35, 3.6 } do
		Build.Strut(Vector3.new(a.X, y, a.Z), Vector3.new(b.X, y, b.Z), 0.3, 0.25, paint)
	end
	local len = (b - a).Magnitude
	local count = math.floor(len / 0.7)
	for i = 1, count - 1 do
		local p = a:Lerp(b, i / count)
		Build.Strut(Vector3.new(p.X, 1.45, p.Z), Vector3.new(p.X, 3.5, p.Z), 0.15, 0.15, spindle)
	end
end

local GLOW = Color3.fromRGB(255, 150, 60)

-- A pumpkin from the imported meshes. Carved ones face -Z (out to the yard).
local function meshPumpkin(parent: Instance, at: Vector3, diameter: number, carved: boolean?): boolean
	local name = if carved or diameter < 1.1 then "Pumpkin1" else "Pumpkin2"
	if not Meshes.Has(name) then
		return false
	end
	local yaw = if carved then 0 else (at.X * 7.3 + at.Z * 3.1) % (math.pi * 2)
	local _, mesh = Meshes.Place(name, parent, CFrame.new(at) * CFrame.Angles(0, yaw, 0), { Scale = diameter, Name = "Pumpkin" })
	if not mesh or not carved then
		return true
	end
	-- The face sits on the rind: work out how far forward the surface is at each feature.
	local half = mesh.Size / 2
	local centre = mesh.Position
	local function onSurface(x: number, y: number): CFrame
		local k = 1 - (x / half.X) ^ 2 - (y / half.Y) ^ 2
		local depth = half.Z * math.sqrt(math.max(k, 0.05)) * 0.98
		return CFrame.new(centre) * CFrame.new(x, y, -depth)
	end
	local s = diameter / 1.2
	for _, side in { -1, 1 } do
		box(parent, "Eye", Vector3.new(0.28, 0.28, 0.06) * s, onSurface(side * 0.26 * s, 0.14 * s) * CFrame.Angles(0, 0, math.rad(45)), GLOW, M.Neon, { CanQuery = false })
	end
	box(parent, "Grin", Vector3.new(0.6, 0.13, 0.06) * s, onSurface(0, -0.16 * s), GLOW, M.Neon, { CanQuery = false })
	local candle = Build.PointLight(mesh, 7, 0.7, Color3.fromRGB(255, 150, 70), false)
	candle.Name = "Candle"
	return true
end

local function pumpkin(parent: Instance, at: Vector3, diameter: number, carved: boolean?)
	if meshPumpkin(parent, at, diameter, carved) then
		return
	end
	local ball = Build.Ball(at + Vector3.new(0, diameter / 2 - 0.05, 0), diameter, look(parent, "Pumpkin", Color3.fromRGB(214, 110, 30), M.SmoothPlastic))
	box(parent, "Stem", Vector3.new(0.15, 0.3, 0.15), CFrame.new(at + Vector3.new(0, diameter - 0.05, 0)) * CFrame.Angles(0, 0, 0.2), Color3.fromRGB(80, 90, 40), M.Wood)
	if carved then
		-- A jack-o'-lantern facing the yard, with a candle in it.
		local face = CFrame.new(ball.Position) * CFrame.new(0, 0, -diameter / 2)
		local glow = Color3.fromRGB(255, 150, 60)
		for _, side in { -1, 1 } do
			box(parent, "Eye", Vector3.new(0.28, 0.28, 0.06), face * CFrame.new(side * 0.3, 0.2, 0) * CFrame.Angles(0, 0, math.rad(45)), glow, M.Neon, { CanQuery = false })
		end
		box(parent, "Grin", Vector3.new(0.7, 0.14, 0.06), face * CFrame.new(0, -0.22, 0), glow, M.Neon, { CanQuery = false })
		local candle = Build.PointLight(ball, 7, 0.7, Color3.fromRGB(255, 150, 70), false)
		candle.Name = "Candle"
	end
end

-- Hens: little block birds that sit in the coop.
local function hen(parent: Instance, base: CFrame, colour: Color3, perched: boolean)
	local model = Build.Model("Hen", parent)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local soft = { CanQuery = false, CastShadow = false }
	if not perched then
		for _, side in { -1, 1 } do
			box(model, "Leg", Vector3.new(0.08, 0.45, 0.08), at(side * 0.15, 0.22, 0), Color3.fromRGB(210, 170, 60), nil, soft)
		end
	end
	local lift = if perched then -0.3 else 0
	box(model, "Body", Vector3.new(0.8, 0.7, 1.1), at(0, 0.75 + lift, 0.05), colour, M.Fabric, soft)
	Build.Wedge({ Name = "Tail", Size = Vector3.new(0.6, 0.55, 0.5), CFrame = at(0, 1.25 + lift, 0.5), Color = colour, Material = M.Fabric, CanQuery = false, CastShadow = false, Parent = model })
	box(model, "Head", Vector3.new(0.42, 0.45, 0.42), at(0, 1.35 + lift, -0.45), colour, M.Fabric, soft)
	box(model, "Comb", Vector3.new(0.08, 0.22, 0.3), at(0, 1.68 + lift, -0.45), Color3.fromRGB(190, 30, 30), nil, soft)
	box(model, "Wattle", Vector3.new(0.08, 0.15, 0.1), at(0, 1.08 + lift, -0.68), Color3.fromRGB(190, 30, 30), nil, soft)
	box(model, "Beak", Vector3.new(0.14, 0.1, 0.2), at(0, 1.33 + lift, -0.75), Color3.fromRGB(226, 150, 40), nil, soft)
end

-- Porch, stoop and meter -------------------------------------------------------------------------

local function buildPorch(outside: Instance, refs: { [string]: any })
	local porch = Build.Folder("Porch", outside)
	box(porch, "PorchFloor", Vector3.new(20, 1.2, 7), CFrame.new(-12, 0.4, -23.5), Color3.fromRGB(120, 104, 88), M.WoodPlanks)
	box(porch, "Step", Vector3.new(6, 0.6, 1.6), CFrame.new(-12, 0.1, -27.8), Color3.fromRGB(110, 96, 82), M.WoodPlanks)
	box(porch, "PorchRoof", Vector3.new(21, 0.5, 8), CFrame.new(-12, 9.5, -24), Color3.fromRGB(70, 62, 60), M.Slate)
	box(porch, "Fascia", Vector3.new(21.2, 0.7, 0.2), CFrame.new(-12, 9.45, -28.05), WHITE_TRIM, M.Wood)
	box(porch, "Beam", Vector3.new(20.6, 0.6, 0.6), CFrame.new(-12, 8.95, -26.6), WHITE_TRIM, M.Wood)
	for _, x in { -21.6, -15.4, -8.6, -2.4 } do
		box(porch, "Post", Vector3.new(0.6, 8.25, 0.6), CFrame.new(x, 5.125, -26.6), WHITE_TRIM, M.Wood)
	end
	railing(porch, Vector3.new(-21.3, 0, -26.6), Vector3.new(-15.7, 0, -26.6))
	railing(porch, Vector3.new(-8.3, 0, -26.6), Vector3.new(-2.7, 0, -26.6))
	railing(porch, Vector3.new(-21.6, 0, -26.3), Vector3.new(-21.6, 0, -20.9))
	railing(porch, Vector3.new(-2.4, 0, -26.3), Vector3.new(-2.4, 0, -20.9))

	-- A doorbell beside the front door, with a little lit button.
	box(porch, "DoorbellPlate", Vector3.new(0.4, 0.6, 0.08), CFrame.new(-15.2, 4.6, -20.68), Color3.fromRGB(196, 160, 70), M.Metal, { CanQuery = false })
	refs.Doorbell = box(porch, "Doorbell", Vector3.new(0.22, 0.22, 0.1), CFrame.new(-15.2, 4.6, -20.74), Color3.fromRGB(255, 220, 150), M.Neon, { CastShadow = false })
	refs.Doormat = box(porch, "Doormat", Vector3.new(3.2, 0.12, 2), CFrame.new(-12, 1.06, -21.4), Color3.fromRGB(110, 84, 54), M.Fabric)
	local porchLamp = box(porch, "PorchLight", Vector3.new(0.7, 1, 0.7), CFrame.new(-9, 7.6, -20.9), Color3.fromRGB(255, 226, 170), M.Neon, { CastShadow = false })
	box(porch, "LampBracket", Vector3.new(0.3, 0.3, 0.4), CFrame.new(-9, 8.2, -20.75), Color3.fromRGB(40, 40, 40), M.Metal)
	refs.PorchLight = { Part = porchLamp, Light = Build.PointLight(porchLamp, 22, 0.9, Color3.fromRGB(255, 200, 140), true) }

	-- Porch swing on the east end. It moves a little on its own.
	local swing = Build.Model("PorchSwing", porch)
	local top = CFrame.new(-5.2, 9.2, -22.4)
	local pivot = box(swing, "Pivot", Vector3.one * 0.2, top, Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	swing.PrimaryPart = pivot
	local slat = Color3.fromRGB(150, 128, 100)
	box(swing, "SwingSeat", Vector3.new(3.8, 0.25, 1.3), CFrame.new(-5.2, 2.6, -22.4), slat, M.WoodPlanks)
	box(swing, "SwingBack", Vector3.new(3.8, 1.3, 0.2), CFrame.new(-5.2, 3.4, -21.85) * CFrame.Angles(math.rad(-10), 0, 0), slat, M.WoodPlanks)
	for _, side in { -1, 1 } do
		box(swing, "SwingArm", Vector3.new(0.2, 0.15, 1.2), CFrame.new(-5.2 + side * 1.85, 3.25, -22.4), slat, M.Wood)
		Build.Rod(Vector3.new(-5.2 + side * 1.8, 9.2, -22.4), Vector3.new(-5.2 + side * 1.8, 2.75, -22.4), 0.08, look(swing, "Chain", Color3.fromRGB(70, 70, 70), M.Metal, { CanQuery = false }))
	end
	Build.Animate(swing, "Sway", 0.8, 0.05)

	-- Rocking chair on the west end.
	local chair = Build.Model("RockingChair", porch)
	local seat = CFrame.lookAt(Vector3.new(-19.2, 1, -22.6), Vector3.new(-14, 1, -30))
	local cw = Color3.fromRGB(96, 70, 48)
	local function at(x: number, y: number, z: number): CFrame
		return seat * CFrame.new(x, y, z)
	end
	box(chair, "Seat", Vector3.new(1.8, 0.2, 1.7), at(0, 1.6, 0), cw, M.Wood)
	for _, x in { -0.55, 0, 0.55 } do
		box(chair, "BackSlat", Vector3.new(0.3, 2.2, 0.12), at(x, 2.9, 0.85) * CFrame.Angles(math.rad(-10), 0, 0), cw, M.Wood)
	end
	box(chair, "TopRail", Vector3.new(1.9, 0.25, 0.15), at(0, 4.0, 1.05), cw, M.Wood)
	for _, side in { -1, 1 } do
		box(chair, "BackPost", Vector3.new(0.18, 3.2, 0.18), at(side * 0.88, 2.4, 0.85) * CFrame.Angles(math.rad(-10), 0, 0), cw, M.Wood)
		box(chair, "FrontLeg", Vector3.new(0.18, 1.5, 0.18), at(side * 0.85, 0.85, -0.75), cw, M.Wood)
		box(chair, "Arm", Vector3.new(0.2, 0.12, 1.8), at(side * 0.92, 2.5, 0), cw, M.Wood)
		box(chair, "Rocker", Vector3.new(0.15, 0.2, 2.8), at(side * 0.85, 0.12, 0), cw, M.Wood)
	end

	-- October: pumpkins on the porch and by the steps.
	pumpkin(porch, Vector3.new(-20.6, 1, -25.6), 1.3)
	pumpkin(porch, Vector3.new(-19.3, 1, -25.9), 0.9)
	pumpkin(porch, Vector3.new(-3.6, 1, -25.6), 1.2, true)
	pumpkin(porch, Vector3.new(-16.4, 0, -28.2), 1.4)
	pumpkin(porch, Vector3.new(-7.6, 0, -28.3), 1)

	-- Boots by the door.
	box(porch, "BootTray", Vector3.new(2.2, 0.1, 1), CFrame.new(-7.6, 1.05, -21.3), Color3.fromRGB(30, 30, 30), M.Rubber)
	for _, x in { -8.1, -7.2 } do
		box(porch, "Boot", Vector3.new(0.5, 0.9, 1), CFrame.new(x, 1.55, -21.3), Color3.fromRGB(46, 36, 28), M.Fabric, { CanQuery = false })
	end

	-- Concrete stoop outside the kitchen side door.
	box(outside, "SideStoop", Vector3.new(3.2, 0.7, 5), CFrame.new(32.3, 0.35, -8), Color3.fromRGB(150, 146, 140), M.Concrete)

	-- Electric meter on the east wall (he cuts the power here), with its conduit and mast.
	refs.Meter = box(outside, "ElectricMeter", Vector3.new(0.6, 1.8, 1.4), CFrame.new(31, 5, -1.4), Color3.fromRGB(150, 156, 160), M.Metal)
	local conduit = look(outside, "Conduit", Color3.fromRGB(120, 124, 126), M.Metal, { CanQuery = false })
	Build.Rod(Vector3.new(30.9, 4, -1.4), Vector3.new(30.9, -0.2, -1.4), 0.2, conduit)
	Build.Rod(Vector3.new(30.95, 5.9, -1.4), Vector3.new(30.95, 11.3, -1.4), 0.25, conduit)
end

-- Vehicles ----------------------------------------------------------------------------------------

local function buildVehicles(outside: Instance, staging: Instance, refs: { [string]: any })
	-- Casey's car, where it limped onto the shoulder of County Road 9 with a shredded front
	-- tyre, sitting low on that corner (front left, the driver's side, facing the road).
	-- The opening cutscene drives it here.
	local flat = CFrame.lookAt(Vector3.new(4, 0, -154.2), Vector3.new(14, 0, -154.0))
	local carCF = flat * CFrame.Angles(math.rad(-0.8), 0, math.rad(1.6))
	local car = Vehicles.Car("CaseyCar", outside, carCF, Color3.fromRGB(122, 44, 40))
	-- The drive-in moves the car by its pivot, with the driver's eye relative to it.
	car.Model.WorldPivot = carCF
	refs.CarTrunk = car.Parts.Trunk
	refs.Car = car
	local hub = carCF * Vector3.new(-2.75, 1.2, -4)
	for _, p in car.Model:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Wheel" or p.Name == "Hubcap") and (p.Position - hub).Magnitude < 0.2 then
			p.Size = Vector3.new(p.Size.X, p.Size.Y * 0.9, p.Size.Z * 0.9)
			if p.Name == "Wheel" then
				refs.FlatTire = p
			end
		end
	end
	-- Strips of torn tread, and the nails that did it.
	local rubber = look(car.Model, "Tread", Color3.fromRGB(26, 26, 26), M.Rubber, { CanQuery = false, CanCollide = false })
	local nail = look(car.Model, "Nail", Color3.fromRGB(150, 150, 146), M.Metal, { CanQuery = false, CanCollide = false, CastShadow = false })
	local r = 1.08
	for i, a in { 0.5, 1.2, 1.9, 2.6, 3.4 } do
		local rim = carCF * Vector3.new(-2.75 - 0.3 + (i % 3) * 0.3, 1.2 + math.sin(a) * r, -4 + math.cos(a) * r)
		local centre = carCF * Vector3.new(-2.75 - 0.3 + (i % 3) * 0.3, 1.2, -4)
		local t = table.clone(nail) :: any
		t.Size = Vector3.new(0.14, 0.14, 0.06)
		t.CFrame = CFrame.lookAt(rim, centre)
		Build.Part(t)
	end
	for i, a in { 4.0, 4.5, 5.1 } do
		local at = carCF * Vector3.new(-2.75 - 0.25 + i * 0.12, 1.2 + math.sin(a) * (r + 0.1), -4 + math.cos(a) * (r + 0.1))
		local t = table.clone(rubber) :: any
		t.Size = Vector3.new(0.5, 0.06, 0.9)
		t.CFrame = CFrame.new(at) * carCF.Rotation * CFrame.Angles(a + 0.4 * i, 0, 0.3)
		Build.Part(t)
	end
	-- The driver's eye, in the car's own space (front is -Z, the driver sits on the left).
	refs.DriverSeat = CFrame.new(-1.3, 3.75, -0.3)

	-- The Wrens' pickup, parked by the house where they left it. It hasn't moved in a week.
	refs.WaltTruck = Vehicles.Truck("WaltTruck", outside, CFrame.lookAt(Vector3.new(48, 0, -24), Vector3.new(48, 0, -60)), Color3.fromRGB(70, 92, 112))
	-- His truck, which turns up at the end of the driveway in chapter 2.
	refs.StrangerTruck = Vehicles.Truck("StrangerTruck", staging, CFrame.lookAt(Vector3.new(-13, 0, -160.6), Vector3.new(-60, 0, -160.6)), Color3.fromRGB(58, 52, 46), true)

	local police = Vehicles.Car("PoliceCar", staging, CFrame.lookAt(Vector3.new(-10, 0, -44), Vector3.new(-12, 0, 0)), Color3.fromRGB(230, 230, 230), "Police")
	local barBase = police.Parts.Roof.CFrame
	box(police.Model, "LightBar", Vector3.new(4.2, 0.25, 0.9), barBase * CFrame.new(0, 0.22, 0), Color3.fromRGB(30, 30, 30), M.Metal)
	local red = box(police.Model, "LightRed", Vector3.new(1.8, 0.5, 0.8), barBase * CFrame.new(-1, 0.55, 0), Color3.fromRGB(200, 30, 30), M.Neon, { CastShadow = false })
	local blue = box(police.Model, "LightBlue", Vector3.new(1.8, 0.5, 0.8), barBase * CFrame.new(1, 0.55, 0), Color3.fromRGB(40, 70, 230), M.Neon, { CastShadow = false })
	refs.PoliceCar = police
	refs.PoliceLights = {
		Red = Build.PointLight(red, 60, 3, Color3.fromRGB(255, 40, 40), false),
		Blue = Build.PointLight(blue, 60, 3, Color3.fromRGB(40, 80, 255), false),
	}
end

-- Barn ------------------------------------------------------------------------------------------

local function buildBarn(outside: Instance, refs: { [string]: any })
	local barn = Build.Folder("Barn", outside)
	box(barn, "BarnFloor", Vector3.new(40, 0.4, 40), CFrame.new(80, 0, 30), Color3.fromRGB(96, 80, 62), M.Ground)
	local function barnWall(x1: number, z1: number, x2: number, z2: number, openings: { Build.Opening })
		Build.Wall(x1, z1, x2, z2, { Base = 0, Height = 16, Thickness = 1, Color = BARN_RED, Material = M.WoodPlanks, Openings = openings, Parent = barn, Name = "BarnWall" })
	end
	barnWall(60, 10, 60, 50, { { At = 20, Width = 12, Bottom = 0, Top = 12 } })
	barnWall(100, 10, 100, 50, {})
	barnWall(60, 10, 100, 10, { { At = 16, Width = 3, Bottom = 8, Top = 10, Glass = true, Name = "BarnWindowS" } })
	barnWall(60, 50, 100, 50, {})

	-- White corner boards and door trim.
	for _, c in { { 59.9, 9.9 }, { 59.9, 50.1 }, { 100.1, 9.9 }, { 100.1, 50.1 } } do
		box(barn, "CornerBoard", Vector3.new(1.2, 16.2, 1.2), CFrame.new(c[1], 8.1, c[2]), WHITE_TRIM, M.Wood)
	end
	box(barn, "DoorTrim", Vector3.new(0.3, 0.6, 12.8), CFrame.new(59.35, 12.3, 30), WHITE_TRIM, M.Wood)
	for _, z in { 23.75, 36.25 } do
		box(barn, "DoorTrim", Vector3.new(0.3, 12, 0.5), CFrame.new(59.35, 6, z), WHITE_TRIM, M.Wood)
	end

	-- The big sliding doors, pushed open, with white X-bracing.
	local trim = look(barn, "DoorBrace", WHITE_TRIM, M.Wood, { CanQuery = false })
	for _, z in { 20, 40 } do
		box(barn, "BarnDoor", Vector3.new(0.5, 12, 8), CFrame.new(59.2, 6, z), BARN_RED:Lerp(Color3.new(), 0.15), M.WoodPlanks)
		local x = 58.88
		Build.Strut(Vector3.new(x, 0.6, z - 3.6), Vector3.new(x, 11.4, z + 3.6), 0.15, 0.5, trim)
		Build.Strut(Vector3.new(x, 0.6, z + 3.6), Vector3.new(x, 11.4, z - 3.6), 0.15, 0.5, trim)
		for _, y in { 0.25, 11.75 } do
			box(barn, "DoorBrace", Vector3.new(0.15, 0.5, 8), CFrame.new(x, y, z), WHITE_TRIM, M.Wood, { CanQuery = false })
		end
		for _, dz in { -3.75, 3.75 } do
			box(barn, "DoorBrace", Vector3.new(0.15, 12, 0.5), CFrame.new(x, 6, z + dz), WHITE_TRIM, M.Wood, { CanQuery = false })
		end
	end
	box(barn, "DoorRail", Vector3.new(0.4, 0.4, 36), CFrame.new(59, 12.4, 30), Color3.fromRGB(40, 40, 40), M.Metal)

	-- Roof, gables and ridge.
	local rise, run = 9, 22
	local slope = math.atan2(rise, run)
	local len = math.sqrt(rise * rise + run * run)
	for _, side in { -1, 1 } do
		box(barn, "BarnRoof", Vector3.new(44, 0.8, len), CFrame.new(80, 16.4 + rise / 2, 30 + side * run / 2) * CFrame.Angles(side * slope, 0, 0), Color3.fromRGB(78, 80, 84), M.CorrodedMetal)
	end
	for _, x in { 60, 100 } do
		Build.Wedge({ Name = "BarnGable", Size = Vector3.new(1, rise, 20), CFrame = CFrame.new(x, 16 + rise / 2, 20), Color = BARN_RED, Material = M.WoodPlanks, Parent = barn })
		Build.Wedge({ Name = "BarnGable", Size = Vector3.new(1, rise, 20), CFrame = CFrame.new(x, 16 + rise / 2, 40) * CFrame.Angles(0, math.pi, 0), Color = BARN_RED, Material = M.WoodPlanks, Parent = barn })
	end
	box(barn, "RidgeCap", Vector3.new(44.4, 0.6, 1.4), CFrame.new(80, 25.75, 30), Color3.fromRGB(64, 66, 70), M.Metal)

	-- Hayloft door up in the west gable, with the hay hood beam and a rope hanging off it.
	box(barn, "HayloftDoor", Vector3.new(0.3, 4.4, 4), CFrame.new(59.35, 19.2, 30), BARN_RED:Lerp(Color3.new(), 0.2), M.WoodPlanks)
	Build.Strut(Vector3.new(59.15, 17.2, 28.2), Vector3.new(59.15, 21.2, 31.8), 0.12, 0.4, trim)
	Build.Strut(Vector3.new(59.15, 17.2, 31.8), Vector3.new(59.15, 21.2, 28.2), 0.12, 0.4, trim)
	Build.Strut(Vector3.new(60.2, 24, 30), Vector3.new(55, 24, 30), 0.7, 0.7, look(barn, "HayHood", Color3.fromRGB(70, 54, 40), M.Wood))
	Build.Disc(CFrame.new(55.6, 23.3, 30) * CFrame.Angles(math.rad(90), 0, 0), 0.9, 0.25, look(barn, "Pulley", Color3.fromRGB(50, 50, 50), M.Metal))
	local rope = Build.Model("HayRope", barn)
	local ropeTop = CFrame.new(55.6, 22.9, 30)
	local ropePivot = box(rope, "Pivot", Vector3.one * 0.2, ropeTop, Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	rope.PrimaryPart = ropePivot
	Build.Rod(ropeTop.Position, ropeTop.Position - Vector3.new(0, 9.6, 0), 0.14, look(rope, "Rope", Color3.fromRGB(150, 128, 96), M.Fabric, { CanCollide = false, CanQuery = false }))
	box(rope, "Hook", Vector3.new(0.15, 0.6, 0.4), ropeTop * CFrame.new(0, -9.9, 0), Color3.fromRGB(60, 60, 60), M.Metal, { CanCollide = false, CanQuery = false })
	Build.Animate(rope, "Sway", 0.7, 0.05)

	-- Cupola and weathervane on the ridge.
	box(barn, "Cupola", Vector3.new(4, 3.4, 4), CFrame.new(80, 27.2, 30), WHITE_TRIM, M.WoodPlanks)
	box(barn, "Louvers", Vector3.new(4.05, 1.6, 2.6), CFrame.new(80, 27.4, 30), Color3.fromRGB(40, 36, 34), M.WoodPlanks)
	box(barn, "Louvers", Vector3.new(2.6, 1.6, 4.05), CFrame.new(80, 27.4, 30), Color3.fromRGB(40, 36, 34), M.WoodPlanks)
	for _, side in { -1, 1 } do
		box(barn, "CupolaRoof", Vector3.new(4.8, 0.2, 2.7), CFrame.new(80, 29.6, 30 + side * 1.05) * CFrame.Angles(side * math.rad(36), 0, 0), Color3.fromRGB(64, 66, 70), M.Metal)
	end
	local iron = look(barn, "Weathervane", Color3.fromRGB(36, 34, 32), M.Metal, { CanQuery = false })
	Build.Rod(Vector3.new(80, 30.3, 30), Vector3.new(80, 34, 30), 0.12, iron)
	Build.Strut(Vector3.new(80, 32.2, 29.1), Vector3.new(80, 32.2, 30.9), 0.08, 0.08, iron)
	Build.Strut(Vector3.new(79.1, 32.2, 30), Vector3.new(80.9, 32.2, 30), 0.08, 0.08, iron)
	Build.Strut(Vector3.new(78.6, 33.3, 30.4), Vector3.new(81.4, 33.3, 29.6), 0.1, 0.1, iron)
	box(barn, "VaneTail", Vector3.new(0.5, 0.5, 0.05), CFrame.new(78.75, 33.3, 30.36) * CFrame.Angles(0, math.rad(16), 0), Color3.fromRGB(36, 34, 32), M.Metal, { CanQuery = false })

	-- Loft, ladder and the things someone left up there.
	box(barn, "Loft", Vector3.new(20, 1, 40), CFrame.new(90, 9.5, 30), WOOD, M.WoodPlanks)
	for _, seg in { { 10.5, 38.4 }, { 41.6, 49.5 } } do
		local z1, z2 = seg[1], seg[2]
		box(barn, "LoftRail", Vector3.new(0.3, 0.3, z2 - z1), CFrame.new(80.2, 12.6, (z1 + z2) / 2), WOOD)
		box(barn, "LoftRailPost", Vector3.new(0.3, 2.8, 0.3), CFrame.new(80.2, 11.4, z1), WOOD)
		box(barn, "LoftRailPost", Vector3.new(0.3, 2.8, 0.3), CFrame.new(80.2, 11.4, z2), WOOD)
	end
	Build.Truss({ Name = "Ladder", Size = Vector3.new(2, 12, 2), Position = Vector3.new(79, 6, 40), Color = WOOD, Material = M.Wood, Parent = barn })
	refs.SleepingBag = box(barn, "SleepingBag", Vector3.new(2.6, 0.5, 6.2), CFrame.new(94, 10.25, 44), Color3.fromRGB(56, 74, 50), M.Fabric)
	box(barn, "Pillow", Vector3.new(2, 0.35, 1.1), CFrame.new(94, 10.6, 46.4), Color3.fromRGB(120, 110, 96), M.Fabric, { CanQuery = false })
	refs.Cans = Build.Folder("Cans", barn)
	for i = 0, 5 do
		Build.Cylinder({ Name = "Can", Size = Vector3.new(0.5, 0.7, 0.5), Base = Vector3.new(89 + (i % 3) * 0.7, 10, 46 + math.floor(i / 3) * 0.8), Color = Color3.fromRGB(170, 170, 160), Material = M.Metal, Parent = refs.Cans })
	end
	refs.CoffeeCan = Build.Cylinder({ Name = "CoffeeCan", Size = Vector3.new(1, 1.2, 1), Base = Vector3.new(91.5, 10, 41.5), Color = Color3.fromRGB(150, 40, 30), Material = M.Metal, Parent = barn })
	box(barn, "Crate", Vector3.new(2.2, 2, 2.2), CFrame.new(89, 11, 40), Color3.fromRGB(140, 110, 70), M.WoodPlanks)
	refs.LoftPhoto = box(barn, "Polaroid", Vector3.new(0.9, 0.06, 1.05), CFrame.new(89, 12.03, 40), Color3.fromRGB(236, 232, 222))
	local lantern = box(barn, "Lantern", Vector3.new(0.6, 0.9, 0.6), CFrame.new(92, 10.45, 46.5), Color3.fromRGB(60, 60, 50), M.Metal)
	refs.LoftLantern = Build.PointLight(lantern, 10, 0.5, Color3.fromRGB(255, 170, 90), true)
	refs.LoftLantern.Enabled = false
	refs.LoftZone = { Min = Vector3.new(80, 9, 10), Max = Vector3.new(100, 20, 50) }

	-- Ground floor. The rooms, stalls and his trophy room are in BarnRooms; this is the
	-- workbench on the east wall and the junk round it.
	BarnRooms.Build(barn, refs)
	box(barn, "Workbench", Vector3.new(2.6, 3, 8), CFrame.new(98.5, 1.5, 30), WOOD, M.Wood)
	box(barn, "Vise", Vector3.new(0.6, 0.5, 0.8), CFrame.new(97.6, 3.25, 32.8), Color3.fromRGB(50, 60, 70), M.Metal)
	box(barn, "Shelf", Vector3.new(1.2, 0.2, 8), CFrame.new(99.2, 6.4, 30), WOOD, M.Wood)
	for i = 0, 4 do
		Build.Cylinder({ Name = "Jar", Size = Vector3.new(0.5, 0.7, 0.5), Base = Vector3.new(99.2, 6.5, 27 + i * 1.4), Color = Color3.fromRGB(150, 140, 100), Material = M.Glass, Transparency = 0.3, Parent = barn })
	end
	-- Where the gas can used to sit: a clean rectangle in the dust.
	box(barn, "DustMark", Vector3.new(0.75, 0.02, 1.15), CFrame.new(98.3, 3.01, 27), Color3.fromRGB(150, 116, 80), M.Wood, { CanQuery = false, CanCollide = false })
	for _, p in { Vector3.new(87, 0.2, 12.4), Vector3.new(87.2, 0.2, 14.8) } do
		Build.Cylinder({ Name = "Drum", Size = Vector3.new(2, 3, 2), Base = p, Color = Color3.fromRGB(60, 80, 110), Material = M.CorrodedMetal, Parent = barn })
	end
	for i = 0, 2 do
		Build.Cylinder({ Name = "OldTire", Size = Vector3.new(2.6, 0.85, 2.6), Base = Vector3.new(88.4, 0.2 + i * 0.85, 19.4), Color = Color3.fromRGB(28, 28, 28), Material = M.Rubber, Parent = barn })
	end

	-- Tools hanging on the south wall.
	box(barn, "Pegboard", Vector3.new(6, 4, 0.15), CFrame.new(65, 5.5, 10.6), Color3.fromRGB(120, 100, 76), M.WoodPlanks)
	local handle = look(barn, "ToolHandle", Color3.fromRGB(150, 116, 74), M.Wood, { CanQuery = false })
	local steel = Color3.fromRGB(110, 112, 112)
	Build.Rod(Vector3.new(63, 3.8, 10.85), Vector3.new(63, 7.4, 10.85), 0.15, handle)
	box(barn, "Shovel", Vector3.new(0.9, 1.1, 0.08), CFrame.new(63, 3.3, 10.85), steel, M.Metal, { CanQuery = false })
	Build.Rod(Vector3.new(64.8, 4.6, 10.85), Vector3.new(64.8, 8, 10.85), 0.15, handle)
	box(barn, "ForkHead", Vector3.new(1, 0.12, 0.12), CFrame.new(64.8, 4.55, 10.85), steel, M.Metal, { CanQuery = false })
	for i = 0, 3 do
		box(barn, "Tine", Vector3.new(0.06, 1, 0.06), CFrame.new(64.42 + i * 0.25, 4, 10.85), steel, M.Metal, { CanQuery = false })
	end
	Build.Rod(Vector3.new(66.6, 4, 10.85), Vector3.new(66.6, 7.8, 10.85), 0.15, handle)
	box(barn, "RakeHead", Vector3.new(1.3, 0.15, 0.15), CFrame.new(66.6, 3.95, 10.85), steel, M.Metal, { CanQuery = false })
	Build.Disc(CFrame.new(67.6, 6.4, 10.8) * CFrame.Angles(math.rad(90), 0, 0), 1.2, 0.3, look(barn, "RopeCoil", Color3.fromRGB(150, 128, 96), M.Fabric, { CanQuery = false }))

	-- Wheelbarrow just inside the doors.
	local wb = CFrame.new(64, 0, 21) * CFrame.Angles(0, math.rad(100), 0)
	box(barn, "Wheelbarrow", Vector3.new(2.2, 0.9, 2.8), wb * CFrame.new(0, 2, 0) * CFrame.Angles(math.rad(-8), 0, 0), Color3.fromRGB(70, 90, 70), M.Metal)
	box(barn, "WheelbarrowWheel", Vector3.new(0.4, 1.4, 1.4), wb * CFrame.new(0, 0.7, -1.9), Color3.fromRGB(28, 28, 28), M.Rubber, { Shape = Enum.PartType.Cylinder })
	for _, side in { -1, 1 } do
		Build.Strut((wb * CFrame.new(side * 0.8, 1.7, 1)).Position, (wb * CFrame.new(side * 0.9, 2.3, 2.8)).Position, 0.15, 0.15, handle)
		box(barn, "WheelbarrowLeg", Vector3.new(0.15, 1.3, 0.15), wb * CFrame.new(side * 0.7, 0.75, 1.2), Color3.fromRGB(70, 90, 70), M.Metal)
	end

	local generator = Build.Model("Generator", barn)
	refs.Generator = box(generator, "GeneratorBody", Vector3.new(4, 3, 2.6), CFrame.new(93, 1.7, 13.4), Color3.fromRGB(60, 84, 60), M.Metal)
	box(generator, "Tank", Vector3.new(3, 1, 2), CFrame.new(93, 3.7, 13.4), Color3.fromRGB(180, 150, 40), M.Metal)
	box(generator, "Exhaust", Vector3.new(0.4, 0.4, 1.2), CFrame.new(95.2, 2.4, 13.4), Color3.fromRGB(40, 40, 40), M.Metal)
	local bulb = box(barn, "BarnBulb", Vector3.one * 0.8, CFrame.new(76, 14.5, 30), Color3.fromRGB(120, 110, 90), M.Glass, { Shape = Enum.PartType.Ball, CastShadow = false })
	box(barn, "BulbCord", Vector3.new(0.1, 1.6, 0.1), CFrame.new(76, 15.7, 30), Color3.fromRGB(20, 20, 20), nil, { CanQuery = false })
	local barnLight = Build.PointLight(bulb, 40, 0.8, Color3.fromRGB(255, 210, 150), true)
	barnLight.Enabled = false
	refs.BarnLight = { Part = bulb, Light = barnLight }
	refs.BarnZone = { Min = Vector3.new(60, -2, 10), Max = Vector3.new(100, 25, 50) }
end

-- Chicken coop ----------------------------------------------------------------------------------

local function buildCoop(outside: Instance, refs: { [string]: any })
	local coop = Build.Folder("Coop", outside)
	local coopColor = Color3.fromRGB(170, 150, 120)
	box(coop, "CoopFloor", Vector3.new(8, 0.5, 6), CFrame.new(38, 0.25, 47), WOOD, M.WoodPlanks)
	local function coopWall(x1: number, z1: number, x2: number, z2: number, openings: { Build.Opening })
		Build.Wall(x1, z1, x2, z2, { Base = 0.5, Height = 5.5, Thickness = 0.4, Color = coopColor, Material = M.WoodPlanks, Openings = openings, Parent = coop, Name = "CoopWall" })
	end
	coopWall(34, 44, 42, 44, { { At = 4, Width = 3.1, Bottom = 0.5, Top = 4.5 } })
	coopWall(34, 50, 42, 50, {})
	coopWall(34, 44, 34, 50, {})
	coopWall(42, 44, 42, 50, {})
	box(coop, "CoopRoof", Vector3.new(9.5, 0.4, 7.5), CFrame.new(38, 6.6, 47) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(80, 70, 60), M.CorrodedMetal)
	refs.CoopDoor = Doors.Create({ Id = "Coop", Parent = coop, Hinge = Vector3.new(36.45, 0.5, 44), Direction = Vector3.xAxis, Width = 3.1, Height = 4, OpenAngle = 100, StartOpen = true, Thickness = 0.25, Color = Color3.fromRGB(140, 120, 90) })
	refs.CoopSound = box(coop, "Hens", Vector3.one, CFrame.new(38, 2, 48), Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false })

	-- Inside: nest boxes on the west wall, a roost along the back, and the hens.
	box(coop, "NestBoxes", Vector3.new(1.2, 1.1, 4.2), CFrame.new(34.8, 1.7, 47), WOOD, M.WoodPlanks)
	for _, z in { 45.6, 47, 48.4 } do
		box(coop, "NestHole", Vector3.new(0.05, 0.6, 0.8), CFrame.new(35.42, 1.75, z), Color3.fromRGB(30, 24, 18), nil, { CanQuery = false })
		box(coop, "Straw", Vector3.new(0.3, 0.15, 0.7), CFrame.new(35.45, 1.45, z), Color3.fromRGB(206, 176, 96), M.Grass, { CanQuery = false })
	end
	local roost = look(coop, "Roost", Color3.fromRGB(120, 96, 70), M.Wood)
	Build.Rod(Vector3.new(35.8, 2.4, 49), Vector3.new(41.4, 2.4, 49), 0.25, roost)
	for _, x in { 36.2, 41 } do
		Build.Strut(Vector3.new(x, 0.5, 49), Vector3.new(x, 2.4, 49), 0.2, 0.2, roost)
	end
	local colours = {
		Color3.fromRGB(150, 90, 50),
		Color3.fromRGB(230, 226, 214),
		Color3.fromRGB(40, 38, 36),
		Color3.fromRGB(122, 60, 36),
	}
	for i, x in { 36.6, 37.9, 39.2, 40.5 } do
		hen(coop, CFrame.new(x, 2.52, 49) * CFrame.Angles(0, (i % 2) * 0.3 - 0.15, 0), colours[i], true)
	end
	-- The waterer (bone dry) and a hanging feeder. The hens on the floor and out in the run
	-- walk about: they're in Map/Livestock.
	refs.HenWater = Build.Cylinder({ Name = "HenWaterer", Size = Vector3.new(1.1, 1.2, 1.1), Base = Vector3.new(40.8, 0.5, 45.2), Color = Color3.fromRGB(150, 156, 156), Material = M.CorrodedMetal, Parent = coop })
	Build.Cylinder({ Name = "WatererBase", Size = Vector3.new(1.6, 0.15, 1.6), Base = Vector3.new(40.8, 0.5, 45.2), Color = Color3.fromRGB(130, 136, 136), Material = M.CorrodedMetal, Parent = coop })
	Build.Cylinder({ Name = "Feeder", Size = Vector3.new(1.0, 1.4, 1.0), Base = Vector3.new(38.2, 1.3, 46.2), Color = Color3.fromRGB(140, 146, 146), Material = M.Metal, Parent = coop })
	Build.Rod(Vector3.new(38.2, 2.7, 46.2), Vector3.new(38.2, 6.2, 46.2), 0.05, look(coop, "FeederWire", Color3.fromRGB(90, 90, 90), M.Metal, { CanQuery = false, CanCollide = false }))
	box(coop, "CoopStraw", Vector3.new(7.4, 0.06, 5.4), CFrame.new(38, 0.53, 47), Color3.fromRGB(196, 168, 98), M.Grass, { CanQuery = false, CanCollide = false, CastShadow = false })
	box(coop, "EggBasket", Vector3.new(1.1, 0.5, 0.8), CFrame.new(35.2, 2.5, 45.0), Color3.fromRGB(150, 120, 80), M.Fabric, { CanQuery = false })

	-- The chicken run on the east side: posts, a wire grid and a little ramp from the pop door.
	local post = look(coop, "RunPost", WOOD, M.Wood, { CanQuery = false })
	local wire = look(coop, "ChickenWire", Color3.fromRGB(150, 150, 146), M.Metal, { CanCollide = false, CanQuery = false, CastShadow = false })
	local corners = { Vector2.new(42.2, 44), Vector2.new(50, 44), Vector2.new(50, 50), Vector2.new(42.2, 50) }
	for _, p in { Vector2.new(42.4, 44), Vector2.new(46.2, 44), Vector2.new(50, 44), Vector2.new(50, 47), Vector2.new(50, 50), Vector2.new(46.2, 50), Vector2.new(42.4, 50) } do
		Build.Strut(Vector3.new(p.X, -0.5, p.Y), Vector3.new(p.X, 3.6, p.Y), 0.3, 0.3, post)
	end
	for i = 1, 3 do
		local a, b = corners[i], corners[i + 1]
		local a3, b3 = Vector3.new(a.X, 0, a.Y), Vector3.new(b.X, 0, b.Y)
		Build.Strut(a3 + Vector3.new(0, 3.5, 0), b3 + Vector3.new(0, 3.5, 0), 0.2, 0.2, post)
		for _, y in { 0.7, 1.4, 2.1, 2.8 } do
			Build.Rod(a3 + Vector3.new(0, y, 0), b3 + Vector3.new(0, y, 0), 0.04, wire)
		end
		local len = (b - a).Magnitude
		for k = 1, math.floor(len) do
			local p = a3:Lerp(b3, k / (math.floor(len) + 1))
			Build.Rod(p + Vector3.new(0, 0.05, 0), p + Vector3.new(0, 3.4, 0), 0.04, wire)
		end
		-- An invisible wall so the wire actually keeps you out.
		local mid = (a3 + b3) / 2
		box(coop, "RunCollider", Vector3.new(0.2, 3.5, len), CFrame.lookAt(mid + Vector3.new(0, 1.75, 0), b3 + Vector3.new(0, 1.75, 0)), Color3.new(), nil, { Transparency = 1, CanQuery = false, CastShadow = false })
	end
	box(coop, "PopDoor", Vector3.new(0.06, 1.2, 1), CFrame.new(42.23, 1.3, 47), Color3.fromRGB(24, 20, 16), nil, { CanQuery = false })
	Build.Strut(Vector3.new(42.3, 0.95, 47), Vector3.new(44.2, 0.05, 47), 1, 0.12, look(coop, "Ramp", WOOD, M.WoodPlanks, { CanQuery = false }))
	Build.Cylinder({ Name = "FeedBucket", Size = Vector3.new(1, 1.1, 1), Base = Vector3.new(43.2, 0, 42.6), Color = Color3.fromRGB(110, 112, 110), Material = M.CorrodedMetal, Parent = coop })
end

-- Smokehouse ---------------------------------------------------------------------------------------

-- A little board shed north of the house: hooks in the rafters, an old fire pit, salt, and a
-- pile of clothes in the corner that don't belong to anybody who lives here.
local function buildSmokehouse(outside: Instance, refs: { [string]: any })
	local shed = Build.Folder("Smokehouse", outside)
	local boards = Color3.fromRGB(86, 72, 62)
	local stone = Color3.fromRGB(112, 108, 102)
	box(shed, "SmokehouseFloor", Vector3.new(8, 0.3, 8), CFrame.new(23, 0.15, 42), Color3.fromRGB(64, 60, 56), M.Slate)
	for _, f in { { 23, 37.8, 8.8, 0.6 }, { 23, 46.2, 8.8, 0.6 }, { 18.8, 42, 0.6, 8.8 }, { 27.2, 42, 0.6, 8.8 } } do
		box(shed, "Footing", Vector3.new(f[3], 0.8, f[4]), CFrame.new(f[1], 0.2, f[2]), stone, M.Cobblestone)
	end
	local function wall(x1: number, z1: number, x2: number, z2: number, door: boolean?)
		Build.Wall(x1, z1, x2, z2, {
			Base = 0.3,
			Height = 6.7,
			Thickness = 0.4,
			Color = boards,
			Material = M.WoodPlanks,
			Openings = if door then { { At = 4, Width = 3.2, Bottom = 0.3, Top = 6.3 } } else nil,
			Parent = shed,
			Name = "SmokehouseWall",
		})
	end
	wall(19, 38, 27, 38, true)
	wall(19, 46, 27, 46)
	wall(19, 38, 19, 46)
	wall(27, 38, 27, 46)
	Doors.Create({ Id = "Smokehouse", Parent = shed, Hinge = Vector3.new(21.4, 0.3, 38), Direction = Vector3.xAxis, Width = 3.2, Height = 6, OpenAngle = -95, Thickness = 0.25, Color = Color3.fromRGB(74, 60, 50) })

	-- Gabled roof, soot-black underneath, with a vent on the ridge.
	local rise, run = 2.6, 4.6
	local slope = math.atan2(rise, run)
	local len = math.sqrt(rise * rise + run * run)
	for _, side in { -1, 1 } do
		box(shed, "SmokehouseRoof", Vector3.new(9.2, 0.35, len + 0.4), CFrame.new(23, 7.2 + rise / 2, 42 + side * run / 2) * CFrame.Angles(side * slope, 0, 0), Color3.fromRGB(60, 58, 58), M.CorrodedMetal)
	end
	for _, x in { 19, 27 } do
		Build.Wedge({ Name = "SmokehouseGable", Size = Vector3.new(0.4, rise, 4), CFrame = CFrame.new(x, 7 + rise / 2, 40), Color = boards, Material = M.WoodPlanks, Parent = shed })
		Build.Wedge({ Name = "SmokehouseGable", Size = Vector3.new(0.4, rise, 4), CFrame = CFrame.new(x, 7 + rise / 2, 44) * CFrame.Angles(0, math.pi, 0), Color = boards, Material = M.WoodPlanks, Parent = shed })
	end
	box(shed, "RoofVent", Vector3.new(1.6, 1, 1.6), CFrame.new(23, 10.2, 42), Color3.fromRGB(70, 66, 64), M.Metal)
	box(shed, "VentCap", Vector3.new(2.2, 0.2, 2.2), CFrame.new(23, 10.8, 42), Color3.fromRGB(60, 58, 58), M.Metal)

	-- Inside: two rafters full of empty hooks, and two hams still hanging in their cloth.
	local iron = Color3.fromRGB(40, 38, 36)
	for _, z in { 40.6, 43.4 } do
		box(shed, "Rafter", Vector3.new(7.6, 0.4, 0.4), CFrame.new(23, 6.4, z), Color3.fromRGB(50, 40, 34), M.Wood)
		for x = 19.9, 26.1, 0.8 do
			box(shed, "Hook", Vector3.new(0.06, 0.5, 0.06), CFrame.new(x, 5.95, z), iron, M.Metal, { CanQuery = false, CanCollide = false })
			box(shed, "HookTip", Vector3.new(0.06, 0.06, 0.22), CFrame.new(x, 5.72, z - 0.08), iron, M.Metal, { CanQuery = false, CanCollide = false })
		end
	end
	for _, h in { Vector3.new(21.5, 4.6, 40.6), Vector3.new(25.1, 4.7, 43.4) } do
		box(shed, "Ham", Vector3.new(0.9, 1.4, 0.8), CFrame.new(h), Color3.fromRGB(190, 176, 150), M.Fabric, { CanCollide = false })
		box(shed, "HamString", Vector3.new(0.05, 0.6, 0.05), CFrame.new(h + Vector3.new(0, 1.0, 0)), Color3.fromRGB(150, 130, 100), M.Fabric, { CanQuery = false, CanCollide = false })
	end
	Build.Cylinder({ Name = "FirePit", Size = Vector3.new(2.6, 0.3, 2.6), Base = Vector3.new(23, 0.3, 42.2), Color = Color3.fromRGB(30, 28, 26), Material = M.Slate, Parent = shed })
	box(shed, "SaltBench", Vector3.new(1.4, 2, 5), CFrame.new(26, 1.3, 42), Color3.fromRGB(110, 88, 64), M.WoodPlanks)
	box(shed, "SaltBox", Vector3.new(1, 0.7, 1.3), CFrame.new(26, 2.65, 41.2), Color3.fromRGB(150, 120, 86), M.Wood)
	box(shed, "Salt", Vector3.new(0.9, 0.1, 1.2), CFrame.new(26, 3.0, 41.2), Color3.fromRGB(236, 236, 230), M.Sand, { CanQuery = false })
	box(shed, "Soot", Vector3.new(7.5, 3, 0.05), CFrame.new(23, 5.2, 45.75), Color3.fromRGB(26, 24, 22), M.Slate, { CanQuery = false, CanCollide = false, CastShadow = false })
	box(shed, "Soot", Vector3.new(0.05, 3, 7.5), CFrame.new(19.25, 5.2, 42), Color3.fromRGB(26, 24, 22), M.Slate, { CanQuery = false, CanCollide = false, CastShadow = false })
	-- His spare straw hat on a nail by the door.
	box(shed, "HatCrown", Vector3.new(0.9, 0.5, 0.9), CFrame.new(19.7, 5.0, 39.0) * CFrame.Angles(0, 0, math.rad(80)), Color3.fromRGB(196, 170, 104), M.Fabric, { CanQuery = false })
	Build.Disc(CFrame.new(19.55, 5.0, 39.0) * CFrame.Angles(0, 0, 0), 1.9, 0.08, look(shed, "HatBrim", Color3.fromRGB(190, 164, 98), M.Fabric, { CanQuery = false, CanCollide = false }))

	-- The clothes. A woman's denim jacket with a college patch, a red windbreaker, a pair of
	-- sneakers, a man's work shirt. Folded, like he's keeping them.
	local pile = Build.Model("ClothesPile", shed)
	refs.ClothesPile = box(pile, "DenimJacket", Vector3.new(1.6, 0.3, 1.3), CFrame.new(20.4, 0.45, 44.8) * CFrame.Angles(0, 0.3, 0), Color3.fromRGB(70, 96, 140), M.Fabric)
	box(pile, "Windbreaker", Vector3.new(1.5, 0.25, 1.2), CFrame.new(20.5, 0.72, 44.9) * CFrame.Angles(0, -0.2, 0), Color3.fromRGB(170, 40, 36), M.Fabric, { CanQuery = false })
	box(pile, "WorkShirt", Vector3.new(1.4, 0.2, 1.1), CFrame.new(20.4, 0.94, 44.8) * CFrame.Angles(0, 0.5, 0), Color3.fromRGB(150, 140, 110), M.Fabric, { CanQuery = false })
	box(pile, "Patch", Vector3.new(0.35, 0.03, 0.35), CFrame.new(20.6, 0.61, 44.5), Color3.fromRGB(190, 30, 30), M.Fabric, { CanQuery = false, CanCollide = false })
	for _, dx in { -0.35, 0.35 } do
		box(pile, "Sneaker", Vector3.new(0.4, 0.35, 0.95), CFrame.new(21.9 + dx, 0.48, 45.1) * CFrame.Angles(0, 0.2, 0), Color3.fromRGB(226, 226, 230), M.Fabric, { CanQuery = false })
	end
end

-- Woodpile -----------------------------------------------------------------------------------------

local function buildWoodpile(outside: Instance, refs: { [string]: any })
	local woodpile = Build.Model("Woodpile", outside)
	local rng = Random.new(7)
	for row = 0, 2 do
		for i = 0, 4 - row do
			box(woodpile, "Log", Vector3.new(3, 0.9, 0.9), CFrame.new(50, 0.45 + row * 0.8, -4 + i * 0.95 + row * 0.45) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, 0), Color3.fromRGB(110, 78, 50):Lerp(Color3.fromRGB(140, 104, 70), rng:NextNumber()), M.Wood, { Shape = Enum.PartType.Cylinder })
		end
	end
	refs.Woodpile = woodpile
	local yard = Build.Folder("WoodYard", outside)
	Build.Cylinder({ Name = "ChoppingBlock", Size = Vector3.new(2, 1.8, 2), Base = Vector3.new(46, 0, -1), Color = Color3.fromRGB(120, 92, 64), Material = M.Wood, Parent = yard })
	-- The axe, left stuck in the block.
	local axeTop = Vector3.new(46.7, 3.5, -1.4)
	Build.Rod(Vector3.new(46.1, 1.95, -1.05), axeTop, 0.16, look(yard, "AxeHandle", Color3.fromRGB(150, 116, 74), M.Wood, { CanQuery = false }))
	box(yard, "AxeHead", Vector3.new(0.12, 0.45, 0.8), CFrame.new(46.05, 1.9, -1.0) * CFrame.Angles(0, math.rad(30), 0), Color3.fromRGB(90, 92, 94), M.Metal, { CanQuery = false })
	for i = 1, 5 do
		box(yard, "Chips", Vector3.new(0.5, 0.08, 0.3), CFrame.new(46 + rng:NextNumber(-2, 2), 0.04, -1 + rng:NextNumber(-2, 2)) * CFrame.Angles(0, i, 0), Color3.fromRGB(176, 140, 96), M.Wood, { CanQuery = false, CanCollide = false })
	end
end

function Outdoor.Build(map: Instance, refs: { [string]: any })
	local outside = Build.Folder("Outside", map)
	local staging = ServerStorage:FindFirstChild("Staging") or Build.Folder("Staging", ServerStorage)
	staging:ClearAllChildren()

	buildPorch(outside, refs)
	buildVehicles(outside, staging, refs)
	buildBarn(outside, refs)
	buildCoop(outside, refs)
	buildWoodpile(outside, refs)
	buildSmokehouse(outside, refs)

	refs.GlimpseSpot = CFrame.lookAt(Vector3.new(Terrain.Glimpse.X, 0, Terrain.Glimpse.Y), Vector3.new(38, 0, 42))

	-- Invisible boundary so nobody walks off into the fog.
	local bounds = Build.Folder("Bounds", outside)
	local b = Terrain.Bounds
	local function barrier(cx: number, cz: number, sx: number, sz: number)
		Build.Part({ Name = "Barrier", Size = Vector3.new(sx, 120, sz), Position = Vector3.new(cx, 50, cz), Transparency = 1, CanQuery = false, CastShadow = false, Parent = bounds })
	end
	local w, d = b.Max.X - b.Min.X, b.Max.Y - b.Min.Y
	local cx, cz = (b.Min.X + b.Max.X) / 2, (b.Min.Y + b.Max.Y) / 2
	barrier(b.Min.X, cz, 2, d + 4)
	barrier(b.Max.X, cz, 2, d + 4)
	barrier(cx, b.Max.Y, w + 4, 2)
	barrier(cx, b.Min.Y, w + 4, 2)
end

return Outdoor
