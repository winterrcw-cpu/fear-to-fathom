--!strict
-- Second pass over the farmhouse: everything that makes it read as a lived-in 2006 farmhouse
-- rather than a box with holes in it. Outside: window casings, sills and shutters, corner boards,
-- fascia, gutters and downspouts, rake boards, ridge cap, gable vents, the chimney cap (with the
-- smoke the story turns on when the fire is lit), a leaning TV antenna, a cellar bulkhead and a
-- hose by the side door. Inside: cushions, lamps, the coat rack, rabbit ears and a VCR, kitchen
-- cabinets and clutter, a pendulum clock, bathroom fittings, and Gran's rocking chair.
--
-- Nothing here is a story ref except ChimneySmoke, and none of it is a light source: every light
-- in the house is in refs.HouseLights so the power cut can turn it off. Small clutter is
-- CanQuery = false so it never gets between the player's interaction ray and the thing they want.

local Build = require(script.Parent.Build)

local HouseDetail = {}

local M = Enum.Material
type P = { [string]: any }

local FLOOR = 1

local TRIM = Color3.fromRGB(232, 228, 216)
local SHUTTER = Color3.fromRGB(46, 70, 52)
local GUTTER = Color3.fromRGB(196, 194, 186)
local DARK_WOOD = Color3.fromRGB(78, 56, 40)
local WOOD = Color3.fromRGB(120, 88, 60)
local BRASS = Color3.fromRGB(176, 146, 80)
local IRON = Color3.fromRGB(52, 52, 54)

local function props(parent: Instance, name: string, colour: Color3, material: Enum.Material?, extra: P?): P
	local t: P = { Name = name, Color = colour, Material = material or M.SmoothPlastic, Parent = parent }
	if extra then
		for k, v in extra do
			t[k] = v
		end
	end
	return t
end

local function box(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?, extra: P?): Part
	local t = props(parent, name, colour, material, extra)
	t.Size = size
	t.CFrame = cf
	return Build.Part(t :: any)
end

-- Decorative clutter: no collisions, no raycasts, no shadows.
local SOFT: P = { CanCollide = false, CanQuery = false, CastShadow = false }
local NOHIT: P = { CanCollide = false, CanQuery = false }

local function clutter(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?): Part
	return box(parent, name, size, cf, colour, material, NOHIT)
end

local function upright(parent: Instance, name: string, diameter: number, height: number, base: Vector3, colour: Color3, material: Enum.Material?, extra: P?): Part
	local t = props(parent, name, colour, material, extra or NOHIT)
	t.Size = Vector3.new(diameter, height, diameter)
	t.Base = base
	return Build.Cylinder(t :: any)
end

-- Exterior ------------------------------------------------------------------------------------------

-- Casing, drip cap, sill and apron around one window, plus optional panel shutters. `face` is the
-- centre of the opening on the outer face of the siding; `outward` points away from the house.
local function windowTrim(parent: Instance, face: Vector3, outward: Vector3, width: number, height: number, shutters: boolean)
	local cf = CFrame.lookAt(face, face + outward) -- local -Z is outward, local X runs along the wall
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end
	local casing = 0.45
	box(parent, "Casing", Vector3.new(width + casing * 2 + 0.3, 0.55, 0.22), at(0, height / 2 + 0.275, -0.11), TRIM, M.Wood)
	box(parent, "DripCap", Vector3.new(width + casing * 2 + 0.6, 0.14, 0.42), at(0, height / 2 + 0.62, -0.2), TRIM, M.Wood, NOHIT)
	for _, side in { -1, 1 } do
		box(parent, "Casing", Vector3.new(casing, height, 0.2), at(side * (width / 2 + casing / 2), 0, -0.1), TRIM, M.Wood)
	end
	box(parent, "Sill", Vector3.new(width + casing * 2 + 0.4, 0.22, 0.62), at(0, -height / 2 - 0.11, -0.3), TRIM, M.Wood)
	box(parent, "Apron", Vector3.new(width + casing * 2 - 0.2, 0.45, 0.16), at(0, -height / 2 - 0.45, -0.08), TRIM, M.Wood, NOHIT)
	if not shutters then
		return
	end
	local sw = math.min(2.2, width * 0.45)
	for _, side in { -1, 1 } do
		local x = side * (width / 2 + casing + 0.12 + sw / 2)
		box(parent, "Shutter", Vector3.new(sw, height + 0.2, 0.16), at(x, 0, -0.09), SHUTTER, M.Wood)
		-- Rails and a centre stile so each shutter reads as two raised panels.
		for _, y in { height / 2 - 0.12, 0, -height / 2 + 0.12 } do
			box(parent, "ShutterRail", Vector3.new(sw, 0.24, 0.06), at(x, y, -0.2), SHUTTER, M.Wood, SOFT)
		end
		for _, edge in { -1, 1 } do
			box(parent, "ShutterStile", Vector3.new(0.22, height + 0.2, 0.06), at(x + edge * (sw / 2 - 0.11), 0, -0.2), SHUTTER, M.Wood, SOFT)
		end
		box(parent, "Hinge", Vector3.new(0.4, 0.1, 0.04), at(x - side * (sw / 2 - 0.2), height / 2 - 0.5, -0.25), IRON, M.Metal, SOFT)
		box(parent, "Hinge", Vector3.new(0.4, 0.1, 0.04), at(x - side * (sw / 2 - 0.2), -height / 2 + 0.5, -0.25), IRON, M.Metal, SOFT)
	end
end

local function doorTrim(parent: Instance, face: Vector3, outward: Vector3, width: number, height: number)
	local cf = CFrame.lookAt(face, face + outward)
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end
	for _, side in { -1, 1 } do
		box(parent, "DoorCasing", Vector3.new(0.5, height + 0.5, 0.22), at(side * (width / 2 + 0.25), 0.25, -0.11), TRIM, M.Wood)
	end
	box(parent, "DoorHead", Vector3.new(width + 1.4, 0.6, 0.26), at(0, height / 2 + 0.3, -0.13), TRIM, M.Wood)
	box(parent, "DoorCap", Vector3.new(width + 1.7, 0.14, 0.44), at(0, height / 2 + 0.67, -0.22), TRIM, M.Wood, NOHIT)
end

local function exterior(house: Instance)
	local outside = Build.Folder("ExteriorTrim", house)
	local winY = FLOOR + 5.5 -- windows run FLOOR+3 to FLOOR+8
	local FRONT, BACK, WEST, EAST = -20.7, 20.7, -30.7, 30.7
	local toFront, toBack = Vector3.new(0, 0, -1), Vector3.new(0, 0, 1)
	local toWest, toEast = Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0)

	windowTrim(outside, Vector3.new(-24, winY, FRONT), toFront, 5, 5, true) -- living room
	windowTrim(outside, Vector3.new(16, winY, FRONT), toFront, 5, 5, true) -- kitchen
	windowTrim(outside, Vector3.new(-22, winY, BACK), toBack, 5, 5, true) -- guest room
	windowTrim(outside, Vector3.new(-2, FLOOR + 6.75, BACK), toBack, 2.5, 2.5, false) -- bathroom
	windowTrim(outside, Vector3.new(12, winY, BACK), toBack, 5, 5, true) -- Gran's room
	windowTrim(outside, Vector3.new(WEST, winY, 3), toWest, 3, 5, false) -- hallway west
	windowTrim(outside, Vector3.new(EAST, winY, 3), toEast, 3, 5, false) -- hallway east
	windowTrim(outside, Vector3.new(EAST, winY, 13), toEast, 4, 5, true) -- Gran's side window
	doorTrim(outside, Vector3.new(-12, FLOOR + 3.75, FRONT), toFront, 4.2, 7.5)
	doorTrim(outside, Vector3.new(EAST, FLOOR + 3.75, -8), toEast, 4.2, 7.5)

	-- Corner boards hide the notch where the siding skins meet.
	for _, x in { -30.35, 30.35 } do
		for _, z in { -20.35, 20.35 } do
			box(outside, "CornerBoard", Vector3.new(0.8, 12.1, 0.8), CFrame.new(x, 6.05, z), TRIM, M.Wood)
		end
	end
	-- A skirt board where the siding meets the ground.
	box(outside, "Skirt", Vector3.new(61.6, 0.7, 0.14), CFrame.new(0, 0.35, FRONT - 0.07), TRIM, M.Wood, NOHIT)
	box(outside, "Skirt", Vector3.new(61.6, 0.7, 0.14), CFrame.new(0, 0.35, BACK + 0.07), TRIM, M.Wood, NOHIT)
	box(outside, "Skirt", Vector3.new(0.14, 0.7, 41.6), CFrame.new(WEST - 0.07, 0.35, 0), TRIM, M.Wood, NOHIT)
	box(outside, "Skirt", Vector3.new(0.14, 0.7, 41.6), CFrame.new(EAST + 0.07, 0.35, 0), TRIM, M.Wood, NOHIT)

	-- Roof edges: fascia and gutters on the eaves, rake boards up the gables, a cap on the ridge.
	-- The roof slabs run from the eaves (z = ±22, y ≈ 12.4) up to the ridge (z = 0, y ≈ 21.3).
	local roofTrim = Build.Folder("RoofTrim", house)
	local gutterProps = props(roofTrim, "Downspout", GUTTER, M.Metal, NOHIT)
	for _, side in { -1, 1 } do
		box(roofTrim, "Fascia", Vector3.new(64.4, 0.9, 0.16), CFrame.new(0, 12.2, side * 22.22), TRIM, M.Wood)
		box(roofTrim, "Gutter", Vector3.new(64.4, 0.42, 0.5), CFrame.new(0, 11.85, side * 22.55), GUTTER, M.Metal, NOHIT)
		for _, x in { -29.7, 29.7 } do
			local wallZ = side * 20.95
			Build.Rod(Vector3.new(x, 0.55, wallZ), Vector3.new(x, 11.05, wallZ), 0.38, gutterProps)
			Build.Rod(Vector3.new(x, 11.0, wallZ), Vector3.new(x, 11.8, side * 22.45), 0.36, gutterProps)
			Build.Rod(Vector3.new(x, 0.65, wallZ), Vector3.new(x, 0.25, side * 21.9), 0.36, gutterProps)
			box(roofTrim, "SplashBlock", Vector3.new(0.8, 0.12, 1.4), CFrame.new(x, 0.06, side * 22.5), Color3.fromRGB(150, 146, 140), M.Concrete, NOHIT)
		end
	end
	for _, x in { -32.1, 32.1 } do
		local eaveF = Vector3.new(x, 12.4, -22.05)
		local ridge = Vector3.new(x, 20.95, 0)
		local eaveB = Vector3.new(x, 12.4, 22.05)
		Build.Strut(eaveF, ridge, 0.22, 1.0, props(roofTrim, "RakeBoard", TRIM, M.Wood))
		Build.Strut(ridge, eaveB, 0.22, 1.0, props(roofTrim, "RakeBoard", TRIM, M.Wood))
	end
	box(roofTrim, "RidgeCap", Vector3.new(64.4, 0.62, 0.62), CFrame.new(0, 21.28, 0) * CFrame.Angles(math.rad(45), 0, 0), Color3.fromRGB(54, 50, 48), M.Slate)

	-- Louvred vents high in each gable.
	for _, side in { -1, 1 } do
		local x = side * 30.98
		box(roofTrim, "GableVent", Vector3.new(0.16, 2.2, 1.8), CFrame.new(x, 17.3, 0), TRIM, M.Wood)
		for i = 0, 4 do
			box(roofTrim, "Louvre", Vector3.new(0.1, 0.12, 1.4), CFrame.new(x + side * 0.08, 16.5 + i * 0.4, 0) * CFrame.Angles(0, 0, side * math.rad(-30)), Color3.fromRGB(40, 38, 36), nil, SOFT)
		end
	end

	-- Chimney cap, clay flue pots, and the smoke the story lights.
	local chimney = Build.Folder("ChimneyTop", house)
	local brick = Color3.fromRGB(126, 72, 58)
	box(chimney, "ChimneyCap", Vector3.new(3.6, 0.35, 6.6), CFrame.new(-32, 26.18, -8), Color3.fromRGB(140, 136, 130), M.Concrete)
	box(chimney, "Corbel", Vector3.new(3.3, 0.4, 6.3), CFrame.new(-32, 25.6, -8), brick, M.Brick)
	for _, z in { -9.3, -6.7 } do
		upright(chimney, "FluePot", 0.9, 1.1, Vector3.new(-32, 26.35, z), Color3.fromRGB(150, 84, 60), M.Slate, {})
	end
	local vent = box(chimney, "SmokeVent", Vector3.one, CFrame.new(-32, 27.8, -8), Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
	local smoke = Instance.new("Smoke")
	smoke.Enabled = false
	smoke.Color = Color3.fromRGB(84, 82, 80)
	smoke.Opacity = 0.16
	smoke.RiseVelocity = 4
	smoke.Size = 3.5
	smoke.Parent = vent

	-- A bent TV antenna on the back slope, leaning a little after years of wind.
	local antenna = Build.Folder("Antenna", house)
	local base = Vector3.new(8, 19.3, 4.5)
	local top = Vector3.new(8.5, 28.9, 4.3)
	Build.Rod(base, top, 0.18, props(antenna, "Mast", Color3.fromRGB(150, 150, 146), M.Metal, NOHIT))
	box(antenna, "Bracket", Vector3.new(0.7, 0.2, 0.7), CFrame.new(base + Vector3.new(0, 0.25, 0)), IRON, M.Metal, SOFT)
	local boomY = top.Y - 0.35
	local thin = props(antenna, "Element", Color3.fromRGB(170, 170, 166), M.Metal, SOFT)
	Build.Rod(Vector3.new(top.X, boomY, top.Z - 2.6), Vector3.new(top.X, boomY, top.Z + 2.6), 0.1, thin)
	for i = 0, 6 do
		local z = top.Z - 2.4 + i * 0.8
		local half = 1.7 - i * 0.16
		-- A couple of the elements have bent down over the years.
		local droop = if i == 2 then -0.5 elseif i == 5 then 0.35 else 0
		Build.Rod(Vector3.new(top.X - half, boomY + droop, z), Vector3.new(top.X + half, boomY, z), 0.06, thin)
	end
	local wire = props(antenna, "GuyWire", Color3.fromRGB(90, 90, 90), M.Metal, SOFT)
	local guyTop = base:Lerp(top, 0.7)
	for _, foot in { Vector3.new(4.5, 18.95, 6), Vector3.new(11.5, 18.95, 6), Vector3.new(8, 20.85, 1) } do
		Build.Rod(guyTop, foot, 0.05, wire)
	end
	-- Coax down the roof and over the back eave.
	Build.Rod(base + Vector3.new(0.15, 0.35, 0), Vector3.new(8.15, 12.9, 21.9), 0.07, props(antenna, "Coax", Color3.fromRGB(24, 24, 24), M.Plastic, SOFT))

	-- Storm cellar bulkhead against the back wall, padlocked.
	local cellar = Build.Folder("CellarDoors", house)
	box(cellar, "Curb", Vector3.new(4.8, 0.6, 4.2), CFrame.new(23, 0.3, 22.8), Color3.fromRGB(140, 136, 130), M.Concrete)
	for _, side in { -1, 1 } do
		-- WedgeParts are tall at +Z; turn them so the tall end sits against the house.
		Build.Wedge({
			Name = "CellarDoor",
			Size = Vector3.new(2.15, 2.0, 3.9),
			CFrame = CFrame.new(23 + side * 1.1, 1.6, 22.75) * CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(70, 84, 78),
			Material = M.CorrodedMetal,
			Parent = cellar,
		})
		box(cellar, "Handle", Vector3.new(0.12, 0.12, 0.7), CFrame.new(23 + side * 0.45, 1.6, 22.75) * CFrame.Angles(math.rad(27), 0, 0) * CFrame.new(0, 0.1, 0), IRON, M.Metal, SOFT)
	end
	box(cellar, "Hasp", Vector3.new(0.5, 0.08, 0.3), CFrame.new(23, 1.6, 22.4) * CFrame.Angles(math.rad(27), 0, 0) * CFrame.new(0, 0.06, 0), IRON, M.Metal, SOFT)
	box(cellar, "Padlock", Vector3.new(0.3, 0.38, 0.14), CFrame.new(23, 1.6, 22.55) * CFrame.Angles(math.rad(27), 0, 0) * CFrame.new(0, 0.2, 0), BRASS, M.Metal, SOFT)

	-- Spigot and a coiled hose by the side door.
	local hose = Build.Folder("Hose", house)
	box(hose, "Spigot", Vector3.new(0.3, 0.25, 0.25), CFrame.new(30.85, 1.5, -3.4), BRASS, M.Metal, SOFT)
	box(hose, "HoseHanger", Vector3.new(0.4, 0.3, 0.6), CFrame.new(30.9, 2.7, -3.4), IRON, M.Metal, SOFT)
	for i = 0, 2 do
		Build.Disc(CFrame.new(31.15 + i * 0.12, 2.15, -3.4) * CFrame.Angles(0, 0, math.rad(90)), 1.6 - i * 0.08, 0.18, props(hose, "HoseCoil", Color3.fromRGB(44, 92, 52), M.Rubber, NOHIT))
	end
	Build.Rod(Vector3.new(31.1, 1.45, -3.4), Vector3.new(31.6, 0.12, -2.4), 0.16, props(hose, "Hose", Color3.fromRGB(44, 92, 52), M.Rubber, SOFT))

	return smoke
end

-- Interior ------------------------------------------------------------------------------------------

local function livingRoom(f: Instance)
	local fabric = Color3.fromRGB(104, 74, 64)
	-- Couch cushions (the couch base is x -22..-19, top at FLOOR + 1.6).
	for _, z in { -9.75, -6.25 } do
		box(f, "SeatCushion", Vector3.new(2.6, 0.38, 3.35), CFrame.new(-20.85, FLOOR + 1.79, z), fabric, M.Fabric)
		box(f, "BackCushion", Vector3.new(0.55, 1.3, 3.35), CFrame.new(-19.25, FLOOR + 2.6, z) * CFrame.Angles(0, 0, math.rad(-8)), fabric, M.Fabric, NOHIT)
	end
	box(f, "ThrowPillow", Vector3.new(0.4, 1.0, 1.0), CFrame.new(-19.9, FLOOR + 2.55, -11.0) * CFrame.Angles(math.rad(18), 0, math.rad(-12)), Color3.fromRGB(170, 140, 80), M.Fabric, NOHIT)

	-- Side table with a lamp at the couch's south end (the lamp's bulb died years ago).
	box(f, "SideTable", Vector3.new(1.6, 0.18, 1.6), CFrame.new(-20.4, FLOOR + 2.0, -13.4), DARK_WOOD, M.Wood)
	for _, o in { Vector2.new(-0.65, -0.65), Vector2.new(0.65, -0.65), Vector2.new(-0.65, 0.65), Vector2.new(0.65, 0.65) } do
		box(f, "SideTableLeg", Vector3.new(0.16, 1.9, 0.16), CFrame.new(-20.4 + o.X, FLOOR + 0.95, -13.4 + o.Y), DARK_WOOD, M.Wood, NOHIT)
	end
	upright(f, "LampBase", 0.5, 0.9, Vector3.new(-20.4, FLOOR + 2.09, -13.5), Color3.fromRGB(120, 140, 130), M.Glass)
	upright(f, "LampShade", 1.0, 0.7, Vector3.new(-20.4, FLOOR + 2.95, -13.5), Color3.fromRGB(226, 212, 180), M.Fabric)
	clutter(f, "Remote", Vector3.new(0.25, 0.08, 0.6), CFrame.new(-20.0, FLOOR + 2.13, -13.0) * CFrame.Angles(0, math.rad(25), 0), Color3.fromRGB(28, 28, 28))

	-- Floor lamp beside the armchair.
	upright(f, "FloorLampBase", 1.0, 0.15, Vector3.new(-5.0, FLOOR, -16.8), IRON, M.Metal, {})
	upright(f, "FloorLampPole", 0.14, 5.3, Vector3.new(-5.0, FLOOR + 0.15, -16.8), BRASS, M.Metal)
	upright(f, "FloorLampShade", 1.4, 1.1, Vector3.new(-5.0, FLOOR + 5.2, -16.8), Color3.fromRGB(214, 196, 160), M.Fabric)

	-- Coat rack inside the front door.
	local rack = Vector3.new(-16.3, FLOOR, -18.7)
	upright(f, "CoatRackBase", 1.2, 0.15, rack, DARK_WOOD, M.Wood, {})
	upright(f, "CoatRackPole", 0.22, 6.2, rack + Vector3.new(0, 0.15, 0), DARK_WOOD, M.Wood, {})
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		Build.Rod(rack + Vector3.new(0, 5.9, 0), rack + Vector3.new(0, 6.25, 0) + dir * 0.6, 0.08, props(f, "Peg", DARK_WOOD, M.Wood, SOFT))
	end
	clutter(f, "Coat", Vector3.new(1.3, 2.8, 0.5), CFrame.new(rack + Vector3.new(0.45, 4.7, 0.25)) * CFrame.Angles(0, math.rad(-35), math.rad(4)), Color3.fromRGB(70, 82, 60), M.Fabric)
	upright(f, "Hat", 0.9, 0.1, rack + Vector3.new(-0.35, 6.3, -0.35), Color3.fromRGB(110, 86, 60), M.Fabric)
	upright(f, "HatCrown", 0.55, 0.4, rack + Vector3.new(-0.35, 6.4, -0.35), Color3.fromRGB(110, 86, 60), M.Fabric)

	-- Rabbit ears on the TV, a VCR in the stand and a stack of tapes.
	box(f, "AntennaBase", Vector3.new(0.9, 0.22, 0.6), CFrame.new(-25, FLOOR + 4.91, -18.9), IRON, nil, NOHIT)
	local ear = props(f, "RabbitEar", Color3.fromRGB(190, 190, 186), M.Metal, SOFT)
	Build.Rod(Vector3.new(-25.1, FLOOR + 5.0, -18.9), Vector3.new(-26.3, FLOOR + 7.0, -18.6), 0.05, ear)
	Build.Rod(Vector3.new(-24.9, FLOOR + 5.0, -18.9), Vector3.new(-23.6, FLOOR + 6.9, -19.3), 0.05, ear)
	box(f, "VCR", Vector3.new(2.6, 0.5, 0.3), CFrame.new(-25, FLOOR + 1.35, -17.65), Color3.fromRGB(26, 26, 28), nil, NOHIT)
	clutter(f, "VCRSlot", Vector3.new(1.0, 0.08, 0.02), CFrame.new(-25.5, FLOOR + 1.42, -17.49), Color3.fromRGB(10, 10, 10))
	clutter(f, "VCRClock", Vector3.new(0.5, 0.14, 0.02), CFrame.new(-24.3, FLOOR + 1.4, -17.49), Color3.fromRGB(30, 70, 40), M.Glass)
	for i = 0, 2 do
		clutter(f, "Tape", Vector3.new(0.75, 0.22, 1.3), CFrame.new(-22.6, FLOOR + 0.11 + i * 0.22, -18.9) * CFrame.Angles(0, math.rad(i * 11 - 8), 0), Color3.fromRGB(22, 22, 24))
	end

	-- Mantel: candlesticks, a clock and a picture on the chimney breast. The mantel's front ledge
	-- (x -26.5..-25.8) is where things sit; the matches are on it too, so nothing here takes a ray.
	for _, z in { -11.2, -4.8 } do
		upright(f, "Candlestick", 0.32, 0.7, Vector3.new(-26.15, FLOOR + 8.775, z), BRASS, M.Metal)
		upright(f, "Candle", 0.18, 0.6, Vector3.new(-26.15, FLOOR + 9.475, z), Color3.fromRGB(236, 230, 210))
	end
	clutter(f, "MantelClock", Vector3.new(0.6, 0.8, 1.3), CFrame.new(-26.2, FLOOR + 9.18, -8.6), DARK_WOOD, M.Wood)
	clutter(f, "MantelClockFace", Vector3.new(0.04, 0.5, 0.5), CFrame.new(-25.88, FLOOR + 9.2, -8.6), Color3.fromRGB(230, 222, 200))
	clutter(f, "PictureFrame", Vector3.new(0.12, 1.5, 2.8), CFrame.new(-26.44, FLOOR + 10.1, -8), DARK_WOOD, M.Wood)
	clutter(f, "Picture", Vector3.new(0.05, 1.15, 2.45), CFrame.new(-26.36, FLOOR + 10.1, -8), Color3.fromRGB(96, 110, 84))
	clutter(f, "PictureSky", Vector3.new(0.05, 0.45, 2.45), CFrame.new(-26.33, FLOOR + 10.45, -8), Color3.fromRGB(150, 160, 170))

	-- Curtain rod and an interior sill for the living window.
	Build.Rod(Vector3.new(-27.9, FLOOR + 8.95, -19.25), Vector3.new(-20.1, FLOOR + 8.95, -19.25), 0.12, props(f, "CurtainRod", BRASS, M.Metal, SOFT))
	clutter(f, "InnerSill", Vector3.new(6.2, 0.18, 0.5), CFrame.new(-24, FLOOR + 2.91, -19.3), Color3.fromRGB(226, 222, 210), M.Wood)
end

local function kitchen(f: Instance, refs: { [string]: any })
	local cab = Color3.fromRGB(150, 118, 84)
	local door = Color3.fromRGB(164, 130, 94)
	-- Upper cabinets either side of the window (the window is x 13.5..18.5, the fridge from 26.7).
	for _, run in { { From = 3.2, To = 12.7, Doors = 4 }, { From = 19.3, To = 26.4, Doors = 3 } } do
		local width = run.To - run.From
		local cx = (run.From + run.To) / 2
		box(f, "UpperCabinet", Vector3.new(width, 3.4, 1.3), CFrame.new(cx, FLOOR + 8.4, -18.85), cab, M.Wood)
		box(f, "CabinetCrown", Vector3.new(width + 0.2, 0.25, 1.5), CFrame.new(cx, FLOOR + 10.2, -18.8), cab, M.Wood, NOHIT)
		local dw = width / run.Doors
		for i = 0, run.Doors - 1 do
			local x = run.From + dw * (i + 0.5)
			clutter(f, "CabinetDoor", Vector3.new(dw - 0.18, 3.0, 0.08), CFrame.new(x, FLOOR + 8.4, -18.17), door, M.Wood)
			local handleX = if i % 2 == 0 then x + dw / 2 - 0.35 else x - dw / 2 + 0.35
			clutter(f, "CabinetKnob", Vector3.new(0.14, 0.14, 0.12), CFrame.new(handleX, FLOOR + 7.2, -18.08), BRASS, M.Metal)
		end
	end
	-- Range hood over the stove.
	box(f, "RangeHood", Vector3.new(3.2, 0.7, 1.7), CFrame.new(9, FLOOR + 6.45, -18.75), Color3.fromRGB(200, 198, 190), M.Metal, NOHIT)
	-- Faucet over the sink.
	local chrome = props(f, "Faucet", Color3.fromRGB(190, 192, 196), M.Metal, SOFT)
	Build.Rod(Vector3.new(16, FLOOR + 3.6, -19.35), Vector3.new(16, FLOOR + 4.55, -19.35), 0.18, chrome)
	Build.Rod(Vector3.new(16, FLOOR + 4.5, -19.35), Vector3.new(16, FLOOR + 4.5, -18.75), 0.14, chrome)
	for _, x in { 15.4, 16.6 } do
		upright(f, "FaucetKnob", 0.22, 0.16, Vector3.new(x, FLOOR + 3.64, -19.3), Color3.fromRGB(190, 192, 196), M.Metal)
	end
	-- Toaster, a kettle on the back burner, a towel on the oven handle.
	box(f, "Toaster", Vector3.new(1.2, 0.9, 0.75), CFrame.new(11.4, FLOOR + 4.1, -19.0), Color3.fromRGB(196, 196, 200), M.Metal, NOHIT)
	for _, x in { 11.15, 11.65 } do
		clutter(f, "ToasterSlot", Vector3.new(0.14, 0.02, 0.55), CFrame.new(x, FLOOR + 4.56, -19.0), Color3.fromRGB(20, 20, 20))
	end
	upright(f, "Kettle", 0.85, 0.75, Vector3.new(9.7, FLOOR + 3.72, -19.15), Color3.fromRGB(150, 40, 36), M.Metal)
	Build.Rod(Vector3.new(9.4, FLOOR + 4.55, -19.15), Vector3.new(10.0, FLOOR + 4.55, -19.15), 0.08, props(f, "KettleHandle", IRON, M.Metal, SOFT))
	Build.Rod(Vector3.new(9.7, FLOOR + 4.1, -18.8), Vector3.new(9.7, FLOOR + 4.35, -18.45), 0.12, props(f, "KettleSpout", Color3.fromRGB(150, 40, 36), M.Metal, SOFT))
	clutter(f, "OvenHandle", Vector3.new(2.4, 0.1, 0.1), CFrame.new(9, FLOOR + 2.9, -17.25), Color3.fromRGB(180, 180, 180), M.Metal)
	clutter(f, "DishTowel", Vector3.new(0.8, 1.1, 0.06), CFrame.new(9.4, FLOOR + 2.4, -17.2), Color3.fromRGB(200, 196, 180), M.Fabric)
	clutter(f, "TowelStripe", Vector3.new(0.8, 0.12, 0.1), CFrame.new(9.4, FLOOR + 2.2, -17.2), Color3.fromRGB(160, 50, 44), M.Fabric)

	-- Table: salt and pepper, a mug, a fruit bowl (the dinner plate lands in the middle later).
	upright(f, "Salt", 0.22, 0.42, Vector3.new(17.7, FLOOR + 3.0, -11.3), Color3.fromRGB(236, 236, 236), M.Glass)
	upright(f, "Pepper", 0.22, 0.42, Vector3.new(18.0, FLOOR + 3.0, -11.3), Color3.fromRGB(60, 56, 52), M.Glass)
	upright(f, "Mug", 0.45, 0.5, Vector3.new(14.2, FLOOR + 3.0, -11.1), Color3.fromRGB(70, 96, 130))
	upright(f, "FruitBowl", 1.3, 0.35, Vector3.new(17.4, FLOOR + 3.0, -8.9), Color3.fromRGB(170, 150, 120), M.Wood)
	local fruit = { Color3.fromRGB(170, 30, 30), Color3.fromRGB(190, 160, 40), Color3.fromRGB(150, 30, 26) }
	for i, c in fruit do
		Build.Ball(Vector3.new(17.4 + (i - 2) * 0.35, FLOOR + 3.45, -8.9 + (i % 2) * 0.2), 0.42, props(f, "Apple", c, M.SmoothPlastic, SOFT))
	end

	-- October 2006 on the wall by the pantry. Someone crossed off every day up to the 8th, then
	-- stopped. Today is Friday the 13th.
	local cal = box(f, "Calendar", Vector3.new(1.6, 2.3, 0.04), CFrame.new(17.6, FLOOR + 6.0, -0.27), Color3.fromRGB(236, 232, 222), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
	refs.Calendar = cal
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(160, 230)
	gui.LightInfluence = 1
	gui.Parent = cal
	local photo = Instance.new("Frame")
	photo.Size = UDim2.fromScale(0.9, 0.38)
	photo.Position = UDim2.fromScale(0.05, 0.04)
	photo.BackgroundColor3 = Color3.fromRGB(176, 96, 44)
	photo.BorderSizePixel = 0
	photo.Parent = gui
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.9, 0.12)
	title.Position = UDim2.fromScale(0.05, 0.44)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Garamond
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(40, 36, 32)
	title.Text = "OCTOBER 2006"
	title.Parent = gui
	local grid = Instance.new("Frame")
	grid.Size = UDim2.fromScale(0.9, 0.38)
	grid.Position = UDim2.fromScale(0.05, 0.58)
	grid.BackgroundTransparency = 1
	grid.Parent = gui
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(1 / 7 - 0.01, 1 / 5 - 0.02)
	layout.CellPadding = UDim2.fromScale(0.01, 0.02)
	layout.Parent = grid
	for day = 1, 31 do
		local cell = Instance.new("TextLabel")
		cell.BackgroundTransparency = 1
		cell.Font = Enum.Font.Garamond
		cell.TextScaled = true
		cell.TextColor3 = if day == 13 then Color3.fromRGB(170, 30, 30) else Color3.fromRGB(70, 66, 60)
		cell.Text = tostring(day)
		cell.LayoutOrder = day
		cell.Parent = grid
		if day <= 8 then
			local cross = Instance.new("TextLabel")
			cross.Size = UDim2.fromScale(1.1, 1.1)
			cross.Position = UDim2.fromScale(-0.05, -0.05)
			cross.BackgroundTransparency = 1
			cross.Font = Enum.Font.PermanentMarker
			cross.TextScaled = true
			cross.TextColor3 = Color3.fromRGB(150, 30, 30)
			cross.Text = "X"
			cross.Parent = cell
		end
	end
end

local function hallway(f: Instance)
	box(f, "HallRunner", Vector3.new(44, 0.05, 2.4), CFrame.new(0, FLOOR + 0.03, 3), Color3.fromRGB(96, 44, 40), M.Fabric, { CanCollide = false })
	box(f, "RunnerBorder", Vector3.new(44.4, 0.04, 2.8), CFrame.new(0, FLOOR + 0.02, 3), Color3.fromRGB(160, 132, 84), M.Fabric, { CanCollide = false, CanQuery = false })

	-- Hall table: a vase of dried flowers and a bowl for keys.
	upright(f, "Vase", 0.55, 1.1, Vector3.new(-28.6, FLOOR + 2.6, 1.6), Color3.fromRGB(70, 96, 110), M.Glass)
	for i = 0, 4 do
		local a = i * 1.3
		Build.Rod(Vector3.new(-28.6, FLOOR + 3.5, 1.6), Vector3.new(-28.6 + math.cos(a) * 0.5, FLOOR + 5.0 + (i % 2) * 0.3, 1.6 + math.sin(a) * 0.5), 0.05, props(f, "DriedStem", Color3.fromRGB(150, 120, 70), M.Wood, SOFT))
	end
	upright(f, "KeyBowl", 0.9, 0.2, Vector3.new(-28.5, FLOOR + 2.6, 4.0), Color3.fromRGB(110, 70, 50))

	-- The wall clock gets a pendulum case and a pendulum that swings (client/Ambient).
	clutter(f, "ClockFace", Vector3.new(1.1, 1.1, 0.04), CFrame.new(6, FLOOR + 7, 5.53), Color3.fromRGB(246, 240, 224))
	clutter(f, "HourHand", Vector3.new(0.07, 0.34, 0.02), CFrame.new(6, FLOOR + 7, 5.5) * CFrame.Angles(0, 0, math.rad(55)) * CFrame.new(0, 0.15, 0), IRON)
	clutter(f, "MinuteHand", Vector3.new(0.05, 0.48, 0.02), CFrame.new(6, FLOOR + 7, 5.49) * CFrame.Angles(0, 0, math.rad(-60)) * CFrame.new(0, 0.22, 0), IRON)
	clutter(f, "PendulumCase", Vector3.new(1.0, 1.8, 0.16), CFrame.new(6, FLOOR + 5.38, 5.67), DARK_WOOD, M.Wood)
	local pendulum = Build.Model("Pendulum", f)
	-- Sway turns about the pivot's local X; point that along the wall's normal so it swings sideways.
	local pivotCF = CFrame.new(6, FLOOR + 6.15, 5.52) * CFrame.Angles(0, math.rad(90), 0)
	local pivot = box(pendulum, "Pivot", Vector3.one * 0.1, pivotCF, Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	pendulum.PrimaryPart = pivot
	clutter(pendulum, "PendulumRod", Vector3.new(0.05, 1.1, 0.03), CFrame.new(6, FLOOR + 5.6, 5.52), BRASS, M.Metal)
	Build.Disc(CFrame.new(6, FLOOR + 5.0, 5.52) * CFrame.Angles(math.rad(90), 0, 0), 0.42, 0.05, props(pendulum, "Bob", BRASS, M.Metal, SOFT))
	pendulum:SetAttribute("Steady", true) -- indoors: the wind doesn't touch it
	Build.Animate(pendulum, "Sway", math.pi, 0.22)
end

local function bathroom(f: Instance)
	local porcelain = Color3.fromRGB(236, 236, 232)
	box(f, "ToiletTank", Vector3.new(1.9, 1.5, 0.6), CFrame.new(2.6, FLOOR + 2.55, 19.2), porcelain, nil, NOHIT)
	box(f, "ToiletLid", Vector3.new(2.0, 0.12, 0.7), CFrame.new(2.6, FLOOR + 3.36, 19.2), porcelain, nil, NOHIT)
	box(f, "ToiletSeat", Vector3.new(1.5, 0.1, 1.8), CFrame.new(2.6, FLOOR + 1.86, 18.3), Color3.fromRGB(226, 222, 214), nil, NOHIT)
	upright(f, "PaperHolder", 0.45, 0.45, Vector3.new(3.55, FLOOR + 2.3, 16.8), Color3.fromRGB(246, 246, 246), M.Fabric)
	-- Shower curtain, half drawn, on a rod over the tub's open side.
	Build.Rod(Vector3.new(-4.0, FLOOR + 7.8, 12.9), Vector3.new(-4.0, FLOOR + 7.8, 19.5), 0.1, props(f, "CurtainRod", Color3.fromRGB(190, 192, 196), M.Metal, SOFT))
	box(f, "ShowerCurtain", Vector3.new(0.08, 5.6, 2.8), CFrame.new(-4.0, FLOOR + 4.95, 18.1), Color3.fromRGB(196, 210, 206), M.Fabric, NOHIT)
	for i = 0, 3 do
		clutter(f, "CurtainFold", Vector3.new(0.14, 5.6, 0.2), CFrame.new(-4.0, FLOOR + 4.95, 16.85 + i * 0.75), Color3.fromRGB(180, 196, 192), M.Fabric)
	end
	-- Towel bar on the east wall, a bath mat, the medicine cabinet frame round the mirror.
	Build.Rod(Vector3.new(3.68, FLOOR + 5.0, 10.6), Vector3.new(3.68, FLOOR + 5.0, 12.4), 0.1, props(f, "TowelBar", Color3.fromRGB(190, 192, 196), M.Metal, SOFT))
	clutter(f, "Towel", Vector3.new(0.12, 2.0, 1.6), CFrame.new(3.62, FLOOR + 4.05, 11.5), Color3.fromRGB(130, 150, 120), M.Fabric)
	box(f, "BathMat", Vector3.new(1.6, 0.04, 2.6), CFrame.new(-3.1, FLOOR + 0.03, 15.6), Color3.fromRGB(150, 170, 160), M.Fabric, { CanCollide = false, CanQuery = false })
	clutter(f, "MirrorFrame", Vector3.new(2.6, 3.0, 0.08), CFrame.new(-0.5, FLOOR + 5.4, 19.47), Color3.fromRGB(226, 222, 214))
	upright(f, "Toothbrushes", 0.3, 0.45, Vector3.new(0.3, FLOOR + 3.0, 19.3), Color3.fromRGB(200, 220, 230), M.Glass)
end

local function rockingChair(parent: Instance, seat: CFrame, colour: Color3)
	local chair = Build.Model("RockingChair", parent)
	local function at(x: number, y: number, z: number): CFrame
		return seat * CFrame.new(x, y, z)
	end
	box(chair, "Seat", Vector3.new(1.8, 0.2, 1.7), at(0, 1.6, 0), colour, M.Wood)
	box(chair, "Cushion", Vector3.new(1.6, 0.2, 1.5), at(0, 1.8, 0), Color3.fromRGB(150, 110, 120), M.Fabric, NOHIT)
	for _, x in { -0.55, -0.18, 0.18, 0.55 } do
		box(chair, "Spindle", Vector3.new(0.12, 2.2, 0.12), at(x, 2.9, 0.85) * CFrame.Angles(math.rad(-10), 0, 0), colour, M.Wood, NOHIT)
	end
	box(chair, "TopRail", Vector3.new(1.9, 0.3, 0.15), at(0, 4.05, 1.05), colour, M.Wood, NOHIT)
	for _, side in { -1, 1 } do
		box(chair, "BackPost", Vector3.new(0.18, 3.2, 0.18), at(side * 0.88, 2.4, 0.85) * CFrame.Angles(math.rad(-10), 0, 0), colour, M.Wood, NOHIT)
		box(chair, "FrontLeg", Vector3.new(0.18, 1.5, 0.18), at(side * 0.85, 0.85, -0.75), colour, M.Wood, NOHIT)
		box(chair, "Arm", Vector3.new(0.2, 0.12, 1.8), at(side * 0.92, 2.5, 0), colour, M.Wood, NOHIT)
		box(chair, "ArmPost", Vector3.new(0.12, 0.8, 0.12), at(side * 0.92, 2.0, -0.75), colour, M.Wood, NOHIT)
		-- Rockers: a flat middle and two ends tipped up, which reads as a curve.
		box(chair, "Rocker", Vector3.new(0.15, 0.2, 1.6), at(side * 0.85, 0.1, 0), colour, M.Wood, NOHIT)
		for _, e in { -1, 1 } do
			box(chair, "Rocker", Vector3.new(0.15, 0.2, 0.9), at(side * 0.85, 0.2, e * 1.2) * CFrame.Angles(e * math.rad(14), 0, 0), colour, M.Wood, NOHIT)
		end
	end
	-- An afghan thrown over the back.
	box(chair, "Afghan", Vector3.new(1.7, 1.4, 0.12), at(0, 3.3, 1.02) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(120, 140, 110), M.Fabric, NOHIT)
end

local function bedrooms(f: Instance)
	-- Footboards, kept below the mattress tops so the beds can still be looked at and used.
	for _, bed in { { X = -12.5, W = 5 }, { X = 22, W = 6 } } do
		box(f, "Footboard", Vector3.new(bed.W + 0.2, 2.2, 0.4), CFrame.new(bed.X, FLOOR + 1.1, 12.8), DARK_WOOD, M.Wood)
		for _, side in { -1, 1 } do
			upright(f, "BedPost", 0.35, 2.6, Vector3.new(bed.X + side * (bed.W / 2 + 0.05), FLOOR, 12.8), DARK_WOOD, M.Wood)
		end
	end

	-- Guest room: a chair, a picture over the bed, an interior sill.
	local chairCF = CFrame.lookAt(Vector3.new(-9.6, FLOOR, 8.6), Vector3.new(-13, FLOOR, 10))
	box(f, "GuestChairSeat", Vector3.new(1.6, 0.2, 1.6), chairCF * CFrame.new(0, 1.7, 0), WOOD, M.Wood)
	box(f, "GuestChairBack", Vector3.new(1.6, 2.0, 0.18), chairCF * CFrame.new(0, 2.8, 0.75), WOOD, M.Wood, NOHIT)
	for _, o in { Vector2.new(-0.65, -0.65), Vector2.new(0.65, -0.65), Vector2.new(-0.65, 0.65), Vector2.new(0.65, 0.65) } do
		box(f, "GuestChairLeg", Vector3.new(0.14, 1.6, 0.14), chairCF * CFrame.new(o.X, 0.8, o.Y), WOOD, M.Wood, NOHIT)
	end
	clutter(f, "Sweater", Vector3.new(1.3, 0.2, 1.1), chairCF * CFrame.new(0, 1.9, 0) * CFrame.Angles(0, math.rad(20), 0), Color3.fromRGB(80, 96, 130), M.Fabric)
	clutter(f, "GuestPictureFrame", Vector3.new(2.4, 1.8, 0.1), CFrame.new(-12.5, FLOOR + 7.2, 19.44), DARK_WOOD, M.Wood)
	clutter(f, "GuestPicture", Vector3.new(2.0, 1.4, 0.05), CFrame.new(-12.5, FLOOR + 7.2, 19.38), Color3.fromRGB(130, 120, 92))
	clutter(f, "InnerSill", Vector3.new(6.2, 0.18, 0.5), CFrame.new(-22, FLOOR + 2.91, 19.3), Color3.fromRGB(226, 222, 210), M.Wood)

	-- Gran's room: her nightstand, a sampler over the bed, the rocking chair facing the door.
	box(f, "GranNightstand", Vector3.new(2, 2.2, 2), CFrame.new(17.6, FLOOR + 1.1, 18.6), WOOD, M.Wood)
	upright(f, "GranLampBase", 0.5, 0.8, Vector3.new(17.3, FLOOR + 2.2, 19.0), Color3.fromRGB(200, 180, 150), M.Glass)
	upright(f, "GranLampShade", 0.95, 0.65, Vector3.new(17.3, FLOOR + 2.95, 19.0), Color3.fromRGB(236, 220, 196), M.Fabric)
	clutter(f, "Bible", Vector3.new(0.8, 0.22, 1.1), CFrame.new(17.9, FLOOR + 2.31, 18.2) * CFrame.Angles(0, math.rad(12), 0), Color3.fromRGB(40, 30, 30), M.Fabric)
	clutter(f, "Glasses", Vector3.new(0.5, 0.06, 0.18), CFrame.new(17.9, FLOOR + 2.45, 18.2), Color3.fromRGB(160, 130, 70), M.Metal)
	upright(f, "WaterGlass", 0.25, 0.45, Vector3.new(18.3, FLOOR + 2.2, 19.1), Color3.fromRGB(200, 220, 230), M.Glass, { CanCollide = false, CanQuery = false, Transparency = 0.4 })
	clutter(f, "SamplerFrame", Vector3.new(2.2, 1.6, 0.1), CFrame.new(22, FLOOR + 7.4, 19.44), DARK_WOOD, M.Wood)
	local sampler = clutter(f, "Sampler", Vector3.new(1.9, 1.3, 0.05), CFrame.new(22, FLOOR + 7.4, 19.38), Color3.fromRGB(232, 222, 196), M.Fabric)
	-- SurfaceGui's Front face is the part's -Z side, which faces into the room.
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(190, 130)
	gui.LightInfluence = 1
	gui.Parent = sampler
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.9, 0.8)
	text.Position = UDim2.fromScale(0.05, 0.1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Garamond
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(120, 40, 44)
	text.Text = "BLESS THIS HOME"
	text.Parent = gui

	rockingChair(f, CFrame.lookAt(Vector3.new(27.0, FLOOR, 9.8), Vector3.new(16, FLOOR, 6)), Color3.fromRGB(96, 70, 48))
	-- Knitting basket beside it.
	upright(f, "Basket", 1.2, 0.8, Vector3.new(28.4, FLOOR, 12.0), Color3.fromRGB(150, 120, 80), M.Fabric)
	Build.Ball(Vector3.new(28.2, FLOOR + 0.95, 11.9), 0.55, props(f, "Yarn", Color3.fromRGB(170, 50, 60), M.Fabric, SOFT))
	Build.Ball(Vector3.new(28.6, FLOOR + 0.9, 12.2), 0.5, props(f, "Yarn", Color3.fromRGB(80, 110, 150), M.Fabric, SOFT))
	Build.Rod(Vector3.new(28.3, FLOOR + 0.9, 11.7), Vector3.new(28.9, FLOOR + 1.6, 11.5), 0.05, props(f, "KnittingNeedle", Color3.fromRGB(200, 200, 200), M.Metal, SOFT))
end

-- What the Wrens left behind ---------------------------------------------------------------

local PAPER = Color3.fromRGB(226, 220, 204)
local INK = Color3.fromRGB(34, 30, 28)

-- A SurfaceGui with a few lines of text, top to bottom, on one face of a part.
local function page(part: BasePart, face: Enum.NormalId, canvas: Vector2, lines: { { Text: string, Size: number, Font: Enum.Font?, Colour: Color3? } })
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.CanvasSize = canvas
	gui.LightInfluence = 1
	gui.Parent = part
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0.01, 0)
	list.Parent = gui
	for i, line in lines do
		local label = Instance.new("TextLabel")
		label.LayoutOrder = i
		label.Size = UDim2.fromScale(0.92, line.Size)
		label.BackgroundTransparency = 1
		label.Font = line.Font or Enum.Font.Garamond
		label.TextScaled = true
		label.TextWrapped = true
		label.TextColor3 = line.Colour or INK
		label.Text = line.Text
		label.Parent = gui
	end
end

local function clues(f: Instance, refs: { [string]: any })
	-- Last week's paper, left open on the kitchen table.
	local paper = box(f, "Newspaper", Vector3.new(1.7, 0.04, 1.2), CFrame.new(14.4, FLOOR + 3.03, -8.9) * CFrame.Angles(0, math.rad(-14), 0), PAPER, M.SmoothPlastic, { CanCollide = false, CastShadow = false })
	page(paper, Enum.NormalId.Top, Vector2.new(170, 120), {
		{ Text = "HOLLIS COUNTY HERALD", Size = 0.13, Font = Enum.Font.Antique },
		{ Text = "THIRD DRIVER MISSING ON COUNTY ROAD 9", Size = 0.28, Font = Enum.Font.SourceSansBold },
		{ Text = "Car found abandoned, tire flat. Sheriff: \"If you break down, stay in your vehicle.\"", Size = 0.3 },
	})
	refs.Newspaper = paper

	-- June's note on the fridge door.
	local note = box(f, "FridgeNote", Vector3.new(0.95, 1.15, 0.03), CFrame.new(28.7, FLOOR + 5.5, -16.47) * CFrame.Angles(0, 0, math.rad(4)), Color3.fromRGB(240, 226, 150), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
	box(f, "Magnet", Vector3.new(0.22, 0.22, 0.08), CFrame.new(28.7, FLOOR + 6.02, -16.43), Color3.fromRGB(170, 40, 36), M.SmoothPlastic, NOHIT)
	page(note, Enum.NormalId.Back, Vector2.new(95, 115), {
		{ Text = "Walt -", Size = 0.16, Font = Enum.Font.IndieFlower },
		{ Text = "I want that man GONE. He was in the yard again last night watching the house.", Size = 0.66, Font = Enum.Font.IndieFlower },
		{ Text = "- J", Size = 0.12, Font = Enum.Font.IndieFlower },
	})
	refs.FridgeNote = note

	-- Supper plates nobody cleared, days old.
	local plates = Build.Model("OldPlates", f)
	for i, x in { 21.2, 22.0 } do
		local plate = upright(plates, "Plate", 1.15, 0.06, Vector3.new(x, FLOOR + 3.645 + (i - 1) * 0.07, -18.9 + (i - 1) * 0.15), Color3.fromRGB(226, 224, 216), M.SmoothPlastic, { CanCollide = false })
		if i == 1 then
			plates.PrimaryPart = plate
		end
	end
	for _, food in { { 21.0, -18.8, Color3.fromRGB(86, 96, 58) }, { 21.5, -19.1, Color3.fromRGB(110, 92, 60) }, { 22.1, -18.7, Color3.fromRGB(70, 84, 62) } } do
		box(plates, "Mold", Vector3.new(0.4, 0.06, 0.35), CFrame.new(food[1] :: number, FLOOR + 3.76, food[2] :: number), food[3] :: Color3, M.Sand, NOHIT)
	end
	upright(plates, "Coffee", 0.45, 0.5, Vector3.new(20.4, FLOOR + 3.645, -19.3), Color3.fromRGB(230, 226, 214), M.SmoothPlastic, NOHIT)
	refs.OldPlates = plates.PrimaryPart

	-- Walt's farm diary on the nightstand. The last entry is the 8th.
	local diary = box(f, "Journal", Vector3.new(0.8, 0.14, 1.05), CFrame.new(17.05, FLOOR + 2.27, 18.05) * CFrame.Angles(0, math.rad(-8), 0), Color3.fromRGB(70, 60, 46), M.Fabric, { CanCollide = false })
	box(f, "JournalPages", Vector3.new(0.74, 0.1, 1.0), diary.CFrame * CFrame.new(0.03, 0, 0), Color3.fromRGB(222, 214, 192), M.SmoothPlastic, NOHIT)
	refs.Journal = diary
end

function HouseDetail.Build(map: Instance, refs: { [string]: any })
	local house = map:FindFirstChild("House")
	assert(house, "HouseDetail.Build needs House.Build to run first")
	local furniture = house:FindFirstChild("Furniture") :: Instance
	local detail = Build.Folder("Detail", furniture)

	refs.ChimneySmoke = exterior(house)
	livingRoom(detail)
	kitchen(detail, refs)
	hallway(detail)
	bathroom(detail)
	bedrooms(detail)
	clues(detail, refs)
end

return HouseDetail
