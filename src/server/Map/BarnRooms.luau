--!strict
-- The barn's ground floor rooms. The big doors open onto an aisle (z 24..36) that runs the
-- length of the barn; the stalker walks it, so everything here stays to the sides:
--
--   z=50 +-----------+----------+---------------+
--        | Tack room |   hay    |   Feed room   |    (the loft is above x 80..100)
--        | (his)     |  ladder  |               |
--   z=38 +----D------+          +-----D---------+
--        |                 aisle                |  <- big doors on the west wall
--   z=20 +-tools-+-stall--+-stall--+  generator  |
--        |       |Juniper | Daisy  |             |
--   z=10 +-------+--------+--------+-------------+
--       x=60    68       76       84           100
--
-- The tack room is padlocked until the power goes out. It's where he keeps what he takes.

local Build = require(script.Parent.Build)
local Doors = require(script.Parent.Parent.Doors)

local BarnRooms = {}

local M = Enum.Material
local WOOD = Color3.fromRGB(108, 80, 54)
local PLANK = Color3.fromRGB(98, 74, 52)
local STRAW = Color3.fromRGB(196, 168, 98)
local NOHIT = { CanQuery = false, CanCollide = false, CastShadow = false }
local SOFT = { CanQuery = false, CastShadow = false }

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

-- A plank partition wall inside the barn, optionally with a doorway `doorAt` studs along it.
local function partition(parent: Instance, name: string, x1: number, z1: number, x2: number, z2: number, height: number, doorAt: number?)
	Build.Wall(x1, z1, x2, z2, {
		Base = 0.2,
		Height = height,
		Thickness = 0.4,
		Color = PLANK,
		Material = M.WoodPlanks,
		Openings = if doorAt then { { At = doorAt, Width = 4, Bottom = 0.2, Top = 7.6 } } else nil,
		Parent = parent,
		Name = name,
	})
end

-- A flat part at `pos` whose front face (the one Build.Label paints) points along `facing`.
local function facingPart(parent: Instance, name: string, size: Vector3, pos: Vector3, facing: Vector3, colour: Color3, material: Enum.Material?, extra: P?): Part
	return box(parent, name, size, CFrame.lookAt(pos, pos + facing), colour, material, extra)
end

-- Stalls --------------------------------------------------------------------------------------

local function stalls(barn: Instance)
	local f = Build.Folder("Stalls", barn)
	local wood = Color3.fromRGB(116, 86, 58)
	for _, x in { 68, 76, 84 } do
		box(f, "StallWall", Vector3.new(0.4, 5, 9.5), CFrame.new(x, 2.7, 15.25), wood, M.WoodPlanks)
		box(f, "StallPost", Vector3.new(0.6, 7.4, 0.6), CFrame.new(x, 3.9, 20), WOOD, M.Wood)
		box(f, "StallCap", Vector3.new(0.6, 0.3, 9.6), CFrame.new(x, 5.35, 15.25), WOOD, M.Wood, SOFT)
	end
	local iron = Color3.fromRGB(44, 42, 40)
	for _, s in { { X = 72, Name = "JUNIPER" }, { X = 80, Name = "DAISY" } } do
		-- A chest-high front with a gate in it, so the animals can put their heads over.
		box(f, "StallFront", Vector3.new(7.4, 4.2, 0.3), CFrame.new(s.X, 2.3, 20), wood, M.WoodPlanks)
		box(f, "StallFrontCap", Vector3.new(7.6, 0.25, 0.5), CFrame.new(s.X, 4.5, 20), WOOD, M.Wood, SOFT)
		for _, y in { 1.2, 3.4 } do
			box(f, "GateStrap", Vector3.new(1.6, 0.18, 0.05), CFrame.new(s.X + 1.6, y, 20.18), iron, M.Metal, NOHIT)
		end
		box(f, "GateLatch", Vector3.new(0.5, 0.25, 0.12), CFrame.new(s.X - 1.3, 2.6, 20.2), iron, M.Metal, NOHIT)
		box(f, "GateSeam", Vector3.new(0.06, 4.0, 0.05), CFrame.new(s.X - 1.6, 2.3, 20.17), Color3.fromRGB(60, 44, 30), M.Wood, NOHIT)
		local plate = facingPart(f, "NamePlate", Vector3.new(2.2, 0.55, 0.06), Vector3.new(s.X, 3.7, 20.2), Vector3.zAxis, Color3.fromRGB(200, 190, 160), M.Wood, NOHIT)
		Build.Label(plate, Enum.NormalId.Front, s.Name, Color3.fromRGB(70, 40, 30), Enum.Font.Antique)

		box(f, "Bedding", Vector3.new(7.5, 0.15, 9.2), CFrame.new(s.X, 0.28, 15.25), STRAW, M.Grass, NOHIT)
		-- Hay rack on the back wall, and a water bucket in the corner.
		Build.Wedge({ Name = "HayRack", Size = Vector3.new(3.4, 1.6, 1.2), CFrame = CFrame.new(s.X, 4.4, 11.2) * CFrame.Angles(0, math.pi, math.pi), Color = WOOD, Material = M.Wood, Parent = f })
		box(f, "RackHay", Vector3.new(3.2, 0.5, 1), CFrame.new(s.X, 5.1, 11.15), STRAW, M.Grass, SOFT)
		Build.Cylinder({ Name = "WaterBucket", Size = Vector3.new(1.2, 1.2, 1.2), Base = Vector3.new(s.X + 2.8, 0.35, 11.4), Color = Color3.fromRGB(130, 134, 134), Material = M.CorrodedMetal, Parent = f })
	end
end

-- Tack room (his) ----------------------------------------------------------------------------

local PLATES = {
	{ "OHIO", "5KD 219" },
	{ "MISSOURI", "PL4 0T2" },
	{ "IOWA", "771 BRT" },
	{ "KANSAS", "WQK 503" },
	{ "NEBRASKA", "3-B114" },
	{ "INDIANA", "41D 883" },
	{ "ILLINOIS", "J88 1204" },
	{ "KENTUCKY", "620 RFE" },
	{ "TEXAS", "VK9 L22" },
	{ "ARKANSAS", "185 TNA" },
	{ "TENNESSEE", "2F7 W90" },
}

local function tackRoom(barn: Instance, refs: { [string]: any })
	local room = Build.Folder("TackRoom", barn)
	partition(room, "TackWall", 72, 38, 72, 50, 8.6)
	partition(room, "TackWall", 60, 38, 72, 38, 8.6, 7)
	box(room, "TackCeiling", Vector3.new(12, 0.3, 12), CFrame.new(66, 8.95, 44), PLANK, M.WoodPlanks)

	local sign = facingPart(room, "KeepOut", Vector3.new(3, 0.8, 0.08), Vector3.new(67, 8.2, 37.74), -Vector3.zAxis, Color3.fromRGB(124, 104, 80), M.Wood, NOHIT)
	Build.Label(sign, Enum.NormalId.Front, "KEEP OUT", Color3.fromRGB(150, 26, 22), Enum.Font.Antique)

	Doors.Create({ Id = "Tack", Parent = room, Hinge = Vector3.new(65, 0.2, 38), Direction = Vector3.xAxis, Width = 4, Height = 7.4, OpenAngle = -100, Locked = true, Thickness = 0.25, Color = Color3.fromRGB(88, 66, 46) })
	-- A hasp on the frame with a new brass padlock through it. The story swings it open.
	local brass = Color3.fromRGB(196, 160, 70)
	box(room, "Hasp", Vector3.new(0.25, 0.7, 0.08), CFrame.new(69.3, 4.2, 37.74), Color3.fromRGB(60, 60, 60), M.Metal, NOHIT)
	local lock = Build.Model("Padlock", room)
	local body = box(lock, "PadlockBody", Vector3.new(0.4, 0.42, 0.18), CFrame.new(69.3, 3.85, 37.62), brass, M.Metal, NOHIT)
	box(lock, "Shackle", Vector3.new(0.3, 0.3, 0.06), CFrame.new(69.3, 4.15, 37.62), Color3.fromRGB(170, 170, 170), M.Metal, NOHIT)
	lock.PrimaryPart = body
	refs.TackPadlock = lock

	-- The wall of photographs: people standing by their broken-down cars, at dusk.
	refs.TrophyWall = box(room, "TrophyWall", Vector3.new(8.4, 4.6, 0.2), CFrame.new(65.6, 4.9, 49.38), Color3.fromRGB(150, 112, 74), M.Fabric)
	local rng = Random.new(1117)
	for row = 0, 3 do
		for col = 0, 6 do
			if rng:NextNumber() < 0.88 then
				local x = 62.0 + col * 0.84 + rng:NextNumber(-0.12, 0.12)
				local y = 6.6 - row * 1.0 + rng:NextNumber(-0.1, 0.1)
				local cf = CFrame.new(x, y, 49.26) * CFrame.Angles(0, 0, rng:NextNumber(-0.22, 0.22))
				box(room, "Polaroid", Vector3.new(0.62, 0.74, 0.03), cf, Color3.fromRGB(236, 232, 222), M.SmoothPlastic, NOHIT)
				local sky = Color3.fromHSV(rng:NextNumber(0.02, 0.1), rng:NextNumber(0.25, 0.5), rng:NextNumber(0.3, 0.55))
				box(room, "PolaroidImage", Vector3.new(0.52, 0.5, 0.02), cf * CFrame.new(0, 0.07, -0.02), sky, M.SmoothPlastic, NOHIT)
				box(room, "PolaroidCar", Vector3.new(0.3, 0.1, 0.01), cf * CFrame.new(rng:NextNumber(-0.08, 0.08), -0.06, -0.035), Color3.fromHSV(rng:NextNumber(), 0.45, 0.4), M.SmoothPlastic, NOHIT)
				box(room, "PolaroidFigure", Vector3.new(0.05, 0.16, 0.01), cf * CFrame.new(rng:NextNumber(-0.18, 0.18), 0.0, -0.036), Color3.fromRGB(30, 26, 24), M.SmoothPlastic, NOHIT)
				box(room, "Pin", Vector3.new(0.08, 0.08, 0.06), cf * CFrame.new(0, 0.32, -0.04), Color3.fromRGB(180, 30, 30), M.SmoothPlastic, NOHIT)
			end
		end
	end

	-- A county road map with little red X's along County Road 9.
	refs.RoadMap = facingPart(room, "RoadMap", Vector3.new(2.5, 2.1, 0.03), Vector3.new(68.4, 5.0, 49.25), -Vector3.zAxis, Color3.fromRGB(214, 204, 170), M.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(250, 210)
	gui.LightInfluence = 1
	gui.Parent = refs.RoadMap
	local function frame(x: number, y: number, w: number, h: number, colour: Color3, rotation: number?)
		local fr = Instance.new("Frame")
		fr.Position = UDim2.fromOffset(x, y)
		fr.Size = UDim2.fromOffset(w, h)
		fr.BackgroundColor3 = colour
		fr.BorderSizePixel = 0
		fr.Rotation = rotation or 0
		fr.Parent = gui
	end
	frame(0, 118, 250, 8, Color3.fromRGB(60, 56, 52), -4) -- County Road 9
	frame(120, 0, 5, 210, Color3.fromRGB(120, 110, 90), 6) -- a crossroad
	frame(160, 30, 3, 100, Color3.fromRGB(70, 110, 160), 30) -- the creek
	local function text(x: number, y: number, size: number, value: string, colour: Color3)
		local t = Instance.new("TextLabel")
		t.Position = UDim2.fromOffset(x, y)
		t.Size = UDim2.fromOffset(size * #value * 0.7 + 10, size + 4)
		t.BackgroundTransparency = 1
		t.Text = value
		t.TextColor3 = colour
		t.TextSize = size
		t.Font = Enum.Font.Antique
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Parent = gui
	end
	text(8, 8, 18, "HOLLIS CO.", Color3.fromRGB(60, 50, 40))
	text(10, 134, 14, "CO. RD 9", Color3.fromRGB(60, 50, 40))
	for i, x in { 28, 70, 104, 150, 196, 226 } do
		text(x, 104 - (x / 250) * 17, 24, "X", Color3.fromRGB(190, 20, 20))
		if i == 4 then
			text(x - 6, 74 - (x / 250) * 17, 12, "WREN", Color3.fromRGB(190, 20, 20))
		end
	end

	-- Car keys on a pegboard, dozens of them, each with somebody's keychain.
	refs.KeyBoard = facingPart(room, "KeyBoard", Vector3.new(5, 3.2, 0.12), Vector3.new(60.64, 4.7, 43.6), Vector3.xAxis, Color3.fromRGB(140, 116, 86), M.WoodPlanks)
	local chains = { Color3.fromRGB(190, 40, 40), Color3.fromRGB(40, 90, 170), Color3.fromRGB(220, 190, 40), Color3.fromRGB(40, 140, 70), Color3.fromRGB(230, 120, 160), Color3.fromRGB(240, 240, 240) }
	for row = 0, 2 do
		for col = 0, 6 do
			if rng:NextNumber() < 0.8 then
				local z = 41.5 + col * 0.68
				local y = 5.8 - row * 1.0
				box(room, "Hook", Vector3.new(0.12, 0.06, 0.06), CFrame.new(60.76, y + 0.2, z), Color3.fromRGB(80, 80, 80), M.Metal, NOHIT)
				box(room, "Key", Vector3.new(0.04, 0.42, 0.14), CFrame.new(60.76, y - 0.05, z) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, 0), Color3.fromRGB(176, 176, 170), M.Metal, NOHIT)
				box(room, "Keychain", Vector3.new(0.05, 0.22, 0.22), CFrame.new(60.78, y - 0.35, z + 0.04), chains[rng:NextInteger(1, #chains)], M.SmoothPlastic, NOHIT)
			end
		end
	end

	-- License plates nailed up in rows. None of them from round here.
	refs.Plates = facingPart(room, "PlateBoard", Vector3.new(7.4, 3.4, 0.08), Vector3.new(71.76, 5.4, 44.4), -Vector3.xAxis, PLANK, M.WoodPlanks)
	for i, plate in PLATES do
		local col = (i - 1) % 4
		local row = (i - 1) // 4
		local pos = Vector3.new(71.68, 6.5 - row * 1.05, 41.6 + col * 1.85)
		local part = facingPart(room, "LicensePlate", Vector3.new(1.55, 0.78, 0.04), pos, -Vector3.xAxis, Color3.fromRGB(232, 228, 214), M.Metal, NOHIT)
		Build.Label(part, Enum.NormalId.Front, plate[1] .. "\n" .. plate[2], Color3.fromRGB(30, 50, 110), Enum.Font.GothamBold)
	end

	-- The table under the photographs.
	box(room, "TackTable", Vector3.new(7.4, 0.25, 2.2), CFrame.new(65.6, 3.1, 48.2), WOOD, M.WoodPlanks)
	for _, o in { Vector2.new(-3.4, -0.9), Vector2.new(3.4, -0.9), Vector2.new(-3.4, 0.9), Vector2.new(3.4, 0.9) } do
		box(room, "TableLeg", Vector3.new(0.25, 2.9, 0.25), CFrame.new(65.6 + o.X, 1.65, 48.2 + o.Y), WOOD, M.Wood, SOFT)
	end
	-- A crate of wallets and IDs.
	refs.Wallets = box(room, "WalletCrate", Vector3.new(1.6, 0.7, 1.2), CFrame.new(62.9, 3.58, 48.2), Color3.fromRGB(150, 120, 80), M.WoodPlanks)
	for i = 0, 5 do
		local colour = if i % 3 == 0 then Color3.fromRGB(40, 30, 26) elseif i % 3 == 1 then Color3.fromRGB(110, 70, 40) else Color3.fromRGB(150, 40, 60)
		box(room, "Wallet", Vector3.new(0.5, 0.12, 0.38), CFrame.new(62.5 + (i % 3) * 0.4, 3.97 + (i // 3) * 0.12, 48.0 + (i // 3) * 0.35) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), colour, M.Fabric, NOHIT)
	end
	-- June's handbag.
	refs.Purse = box(room, "Purse", Vector3.new(0.95, 0.7, 0.36), CFrame.new(64.7, 3.58, 48.5) * CFrame.Angles(0, 0.2, 0), Color3.fromRGB(120, 44, 40), M.Fabric)
	Build.Rod(Vector3.new(64.35, 3.9, 48.45), Vector3.new(65.05, 3.9, 48.6), 0.06, look(room, "PurseStrap", Color3.fromRGB(90, 34, 30), M.Fabric, NOHIT))
	box(room, "PurseClasp", Vector3.new(0.18, 0.1, 0.05), CFrame.new(64.7, 3.8, 48.3) * CFrame.Angles(0, 0.2, 0), Color3.fromRGB(196, 160, 70), M.Metal, NOHIT)
	-- A box of roofing nails, with a few spilled.
	refs.NailBox = box(room, "NailBox", Vector3.new(0.8, 0.5, 0.55), CFrame.new(66.4, 3.48, 47.9), Color3.fromRGB(170, 140, 90), M.Cardboard)
	local nailLabel = facingPart(room, "NailLabel", Vector3.new(0.75, 0.3, 0.02), Vector3.new(66.4, 3.5, 47.615), -Vector3.zAxis, Color3.fromRGB(230, 220, 190), M.SmoothPlastic, NOHIT)
	Build.Label(nailLabel, Enum.NormalId.Front, "ROOFING NAILS", Color3.fromRGB(150, 30, 20))
	for _ = 1, 9 do
		box(room, "Nail", Vector3.new(0.04, 0.04, 0.3), CFrame.new(66.4 + rng:NextNumber(-0.9, 0.9), 3.25, 47.7 + rng:NextNumber(-0.5, 0.2)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), Color3.fromRGB(150, 150, 150), M.Metal, NOHIT)
	end
	-- His instant camera.
	refs.Camera = box(room, "InstantCamera", Vector3.new(0.9, 0.62, 0.72), CFrame.new(68.1, 3.54, 48.3) * CFrame.Angles(0, -0.3, 0), Color3.fromRGB(30, 30, 32), M.SmoothPlastic)
	box(room, "CameraLens", Vector3.new(0.34, 0.34, 0.08), CFrame.new(68.1, 3.56, 48.3) * CFrame.Angles(0, -0.3, 0) * CFrame.new(0, 0, -0.38), Color3.fromRGB(70, 70, 76), M.Glass, NOHIT)
	box(room, "CameraStripe", Vector3.new(0.92, 0.08, 0.74), CFrame.new(68.1, 3.7, 48.3) * CFrame.Angles(0, -0.3, 0), Color3.fromRGB(200, 60, 40), M.SmoothPlastic, NOHIT)
	-- Walt's feed cap.
	local capCF = CFrame.new(69.5, 3.23, 48.1) * CFrame.Angles(0, 0.5, 0)
	refs.WaltCap = box(room, "WaltCap", Vector3.new(0.75, 0.4, 0.75), capCF * CFrame.new(0, 0.2, 0), Color3.fromRGB(40, 70, 50), M.Fabric)
	box(room, "CapBrim", Vector3.new(0.7, 0.06, 0.45), capCF * CFrame.new(0, 0.04, -0.55), Color3.fromRGB(40, 70, 50), M.Fabric, NOHIT)
	local capFront = facingPart(room, "CapPatch", Vector3.new(0.5, 0.25, 0.02), (capCF * CFrame.new(0, 0.26, -0.38)).Position, capCF.LookVector, Color3.fromRGB(230, 226, 210), M.Fabric, NOHIT)
	Build.Label(capFront, Enum.NormalId.Front, "WREN FARM", Color3.fromRGB(40, 70, 50))

	-- Proper tack, from before: a saddle on its rack, and the gas can for the generator.
	local leather = Color3.fromRGB(110, 70, 42)
	box(room, "SaddleRack", Vector3.new(1.0, 0.3, 2.2), CFrame.new(62.2, 3.0, 40.4), WOOD, M.Wood)
	for _, dz in { -0.9, 0.9 } do
		box(room, "SaddleRackLeg", Vector3.new(0.25, 2.9, 0.25), CFrame.new(62.2, 1.6, 40.4 + dz), WOOD, M.Wood, SOFT)
	end
	box(room, "Saddle", Vector3.new(1.5, 0.5, 2.2), CFrame.new(62.2, 3.4, 40.4), leather, M.Fabric, SOFT)
	box(room, "SaddleHorn", Vector3.new(0.3, 0.45, 0.3), CFrame.new(62.2, 3.85, 39.55), leather, M.Fabric, NOHIT)
	for _, side in { -1, 1 } do
		box(room, "Fender", Vector3.new(0.12, 1.4, 0.8), CFrame.new(62.2 + side * 0.8, 2.6, 40.5), leather, M.Fabric, NOHIT)
	end
	refs.GasCan = box(room, "GasCan", Vector3.new(0.7, 1.2, 1.1), CFrame.new(70.4, 0.8, 40.4), Color3.fromRGB(170, 30, 25))
	box(room, "GasSpout", Vector3.new(0.15, 0.5, 0.15), CFrame.new(70.4, 1.55, 40.0) * CFrame.Angles(math.rad(-30), 0, 0), Color3.fromRGB(40, 40, 40), M.Plastic, NOHIT)
	-- A dead bulb, and straw trodden into the floor.
	box(room, "TackBulb", Vector3.new(0.5, 0.6, 0.5), CFrame.new(66, 8.4, 44), Color3.fromRGB(90, 86, 76), M.Glass, NOHIT)
	box(room, "TackStraw", Vector3.new(11, 0.05, 11), CFrame.new(66, 0.23, 44), STRAW:Lerp(Color3.fromRGB(90, 70, 50), 0.5), M.Grass, NOHIT)

	refs.TackZone = { Min = Vector3.new(60.5, -1, 38.2), Max = Vector3.new(71.8, 9, 49.5) }
end

-- Feed room ------------------------------------------------------------------------------------

local function feedRoom(barn: Instance)
	local room = Build.Folder("FeedRoom", barn)
	partition(room, "FeedWall", 84, 38, 84, 50, 8.8)
	partition(room, "FeedWall", 84, 38, 100, 38, 8.8, 7)
	Doors.Create({ Id = "Feed", Parent = room, Hinge = Vector3.new(89, 0.2, 38), Direction = Vector3.xAxis, Width = 4, Height = 7.4, OpenAngle = -80, StartOpen = true, Thickness = 0.25, Color = Color3.fromRGB(110, 84, 58) })

	for _, bin in { { X = 87.6, Label = "OATS" }, { X = 92, Label = "CORN" }, { X = 96.4, Label = "SWEET FEED" } } do
		box(room, "GrainBin", Vector3.new(4, 3.2, 3), CFrame.new(bin.X, 1.8, 47.8), WOOD, M.WoodPlanks)
		box(room, "BinLid", Vector3.new(4.2, 0.22, 3.3), CFrame.new(bin.X, 3.5, 47.75) * CFrame.Angles(math.rad(-6), 0, 0), Color3.fromRGB(96, 70, 48), M.WoodPlanks)
		local label = facingPart(room, "BinLabel", Vector3.new(3, 0.8, 0.04), Vector3.new(bin.X, 2.4, 46.28), -Vector3.zAxis, WOOD, M.Wood, NOHIT)
		Build.Label(label, Enum.NormalId.Front, bin.Label, Color3.fromRGB(230, 222, 200), Enum.Font.Antique)
	end
	for i, p in { Vector3.new(98.2, 0.7, 41.0), Vector3.new(98.3, 0.7, 42.6), Vector3.new(98.2, 1.7, 41.8), Vector3.new(86.2, 0.7, 41.4) } do
		box(room, "FeedSack", Vector3.new(1.3, 1, 1.8), CFrame.new(p) * CFrame.Angles(0, i * 0.3, 0), Color3.fromRGB(196, 182, 150), M.Fabric)
	end
	Build.Cylinder({ Name = "Bucket", Size = Vector3.new(1.1, 1.1, 1.1), Base = Vector3.new(94.6, 0.2, 44.6), Color = Color3.fromRGB(130, 134, 134), Material = M.CorrodedMetal, Parent = room })
	box(room, "Scoop", Vector3.new(0.5, 0.3, 0.9), CFrame.new(94.6, 1.4, 44.6) * CFrame.Angles(math.rad(-25), 0.4, 0), Color3.fromRGB(150, 154, 156), M.Metal, NOHIT)
	box(room, "MouseTrap", Vector3.new(0.35, 0.08, 0.7), CFrame.new(90.2, 0.24, 46.1), Color3.fromRGB(170, 140, 100), M.Wood, NOHIT)
	local calendar = facingPart(room, "FeedCalendar", Vector3.new(1.4, 2, 0.03), Vector3.new(84.24, 5.2, 44), Vector3.xAxis, Color3.fromRGB(230, 226, 214), M.SmoothPlastic, NOHIT)
	Build.Label(calendar, Enum.NormalId.Front, "HOLLIS\nFEED & SEED\n\nMAY\n1994", Color3.fromRGB(90, 40, 30), Enum.Font.Antique)
end

-- Hay between the rooms and in the tool corner.
local function hay(barn: Instance)
	local colour = Color3.fromRGB(186, 160, 90)
	for _, p in { Vector3.new(75, 1.2, 47.6), Vector3.new(75, 3.6, 47.6), Vector3.new(79.6, 1.2, 47.6), Vector3.new(64, 1.2, 14), Vector3.new(64, 3.6, 14.3) } do
		box(barn, "HayBale", Vector3.new(4, 2.4, 2.6), CFrame.new(p), colour, M.Grass)
	end
	local rng = Random.new(41)
	for _ = 1, 14 do
		box(barn, "LooseStraw", Vector3.new(rng:NextNumber(1, 2.4), 0.04, rng:NextNumber(0.6, 1.6)), CFrame.new(rng:NextNumber(62, 98), 0.22, rng:NextNumber(22, 37)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), STRAW, M.Grass, NOHIT)
	end
end

function BarnRooms.Build(barn: Instance, refs: { [string]: any })
	stalls(barn)
	tackRoom(barn, refs)
	feedRoom(barn)
	hay(barn)
end

return BarnRooms
