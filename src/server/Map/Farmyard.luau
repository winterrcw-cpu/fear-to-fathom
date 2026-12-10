--!strict
-- The working farm around the house: the pig sty east of the barn, the sheep paddock behind
-- the house, the cattle shed and stock tank in the pasture, and the animals in all of them
-- (see Map/Livestock for the animals themselves). Built once into workspace.Scenery.
--
--   Sheep paddock  x -68..-48, z   2..28   shed on the west side, open east
--   Pig sty        x 104..122, z -24..2    pig house in the south-east corner, open west
--   Pasture        x -104..-38, z -148..-72 (fenced in Props) with a lean-to shed in the
--                  north-west corner, a stock tank and a hay ring

local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)
local Livestock = require(script.Parent.Livestock)

local Farmyard = {}

local M = Enum.Material
local WEATHERED = Color3.fromRGB(110, 98, 84)
local BOARD = Color3.fromRGB(122, 104, 84)
local TIN = Color3.fromRGB(118, 110, 100)
local RUST = Color3.fromRGB(120, 78, 52)
local GALV = Color3.fromRGB(140, 144, 142)
local HAY = Color3.fromRGB(190, 164, 96)
local NOHIT = { CanQuery = false, CanCollide = false, CastShadow = false }

type P = { [string]: any }

local function look(parent: Instance, name: string, colour: Color3, material: Enum.Material, extra: P?): P
	local t: P = { Name = name, Color = colour, Material = material, Parent = parent }
	if extra then
		for k, v in extra do
			t[k] = v
		end
	end
	return t
end

local function box(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?, extra: P?): Part
	local t = look(parent, name, colour, material or M.SmoothPlastic, extra)
	t.Size = size
	t.CFrame = cf
	return Build.Part(t :: any)
end

-- A plank fence (three boards on square posts) through a list of corner points.
local function boardFence(parent: Instance, points: { Vector2 }, height: number)
	local post = look(parent, "FencePost", WEATHERED, M.Wood)
	local board = look(parent, "FenceBoard", BOARD, M.WoodPlanks)
	local rng = Random.new(#points * 31)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local len = (b - a).Magnitude
		local count = math.max(1, math.ceil(len / 6))
		for k = 0, count do
			local p = a:Lerp(b, k / count)
			Build.Strut(Vector3.new(p.X, -0.5, p.Y), Vector3.new(p.X, height + 0.3, p.Y), 0.45, 0.45, post)
		end
		for _, y in { height * 0.22, height * 0.55, height * 0.88 } do
			local tilt = rng:NextNumber(-0.08, 0.08)
			Build.Strut(Vector3.new(a.X, y, a.Y), Vector3.new(b.X, y + tilt, b.Y), 0.15, 0.55, board)
		end
	end
end

-- A swinging farm gate, shut, across a gap from `a` to `b`.
local function gate(parent: Instance, a: Vector2, b: Vector2, height: number)
	local wood = look(parent, "Gate", Color3.fromRGB(132, 116, 96), M.Wood)
	local A, B = Vector3.new(a.X, 0, a.Y), Vector3.new(b.X, 0, b.Y)
	for _, y in { 0.6, 1.4, 2.2, height } do
		Build.Strut(A + Vector3.new(0, y, 0), B + Vector3.new(0, y, 0), 0.12, 0.4, wood)
	end
	-- The diagonal brace and the uprights at each end.
	Build.Strut(A + Vector3.new(0, 0.6, 0), B + Vector3.new(0, height, 0), 0.12, 0.35, wood)
	for _, p in { A, B } do
		Build.Strut(p + Vector3.new(0, 0.3, 0), p + Vector3.new(0, height + 0.2, 0), 0.2, 0.3, wood)
	end
	box(parent, "GateChain", Vector3.new(0.12, 0.5, 0.12), CFrame.new(B + Vector3.new(0, height - 0.3, 0)), Color3.fromRGB(70, 66, 60), M.Metal, NOHIT)
end

-- A corrugated tin roof panel between two eave heights, sloping along -Z to +Z or the reverse.
local function tinRoof(parent: Instance, x1: number, x2: number, zHigh: number, zLow: number, yHigh: number, yLow: number)
	local a = Vector3.new((x1 + x2) / 2, yHigh, zHigh)
	local b = Vector3.new((x1 + x2) / 2, yLow, zLow)
	local roof = Build.Strut(a, b, x2 - x1 + 1, 0.25, look(parent, "TinRoof", TIN, M.CorrodedMetal))
	roof.Size += Vector3.new(0, 0, 1)
	-- Ridges, so it reads as corrugated, and a rusty patch.
	local rng = Random.new(math.floor(x1 * 7 + zHigh))
	for x = x1 + 0.5, x2 - 0.25, 1.1 do
		Build.Strut(Vector3.new(x, yHigh + 0.16, zHigh), Vector3.new(x, yLow + 0.16, zLow), 0.12, 0.08, look(parent, "Ridge", TIN, M.CorrodedMetal, NOHIT))
	end
	local t = rng:NextNumber(0.3, 0.7)
	local patch = a:Lerp(b, t) + Vector3.new(rng:NextNumber(-1, 1), 0.15, 0)
	box(parent, "Rust", Vector3.new(2.4, 0.05, 1.8), CFrame.lookAt(patch, patch + (b - a)), RUST, M.CorrodedMetal, NOHIT)
end

-- A three-sided shed with an open front. `open` is the side left open: "East", "West" or "South".
local function shed(parent: Instance, name: string, min: Vector2, max: Vector2, open: string, eave: number, ridge: number): Folder
	local f = Build.Folder(name, parent)
	local wall = { Base = -0.2, Thickness = 0.35, Color = Color3.fromRGB(116, 96, 74), Material = M.WoodPlanks, Parent = f, Name = "ShedWall" }
	local function side(x1: number, z1: number, x2: number, z2: number, top: number)
		local w = table.clone(wall) :: any
		w.Height = top + 0.2
		Build.Wall(x1, z1, x2, z2, w)
	end
	-- The triangle between a side wall's top and the sloping roof. A wedge's tall edge is on
	-- its +Z side, so `yaw` turns that toward the shed's back wall.
	local function gable(centre: Vector2, length: number, yaw: number)
		Build.Wedge({
			Name = "ShedGable",
			Size = Vector3.new(0.35, ridge - eave, length),
			CFrame = CFrame.new(centre.X, eave + (ridge - eave) / 2, centre.Y) * CFrame.Angles(0, yaw, 0),
			Color = wall.Color,
			Material = M.WoodPlanks,
			Parent = f,
		})
	end
	-- The roof slopes down toward the open side.
	if open == "South" then
		side(min.X, max.Y, max.X, max.Y, ridge)
		side(min.X, min.Y, min.X, max.Y, eave)
		side(max.X, min.Y, max.X, max.Y, eave)
		for _, x in { min.X, max.X } do
			gable(Vector2.new(x, (min.Y + max.Y) / 2), max.Y - min.Y, 0)
		end
		tinRoof(f, min.X, max.X, max.Y + 0.4, min.Y - 0.8, ridge + 0.2, eave)
		for _, x in { min.X + 0.3, max.X - 0.3 } do
			Build.Strut(Vector3.new(x, -0.3, min.Y), Vector3.new(x, eave, min.Y), 0.5, 0.5, look(f, "ShedPost", WEATHERED, M.Wood))
		end
	else
		local back = if open == "East" then min.X else max.X
		local front = if open == "East" then max.X else min.X
		side(back, min.Y, back, max.Y, ridge)
		side(min.X, min.Y, max.X, min.Y, eave)
		side(min.X, max.Y, max.X, max.Y, eave)
		for _, z in { min.Y, max.Y } do
			gable(Vector2.new((min.X + max.X) / 2, z), max.X - min.X, if open == "East" then -math.pi / 2 else math.pi / 2)
		end
		local roof = Build.Strut(Vector3.new(back, ridge + 0.2, (min.Y + max.Y) / 2), Vector3.new(front + (front - back) * 0.12, eave, (min.Y + max.Y) / 2), max.Y - min.Y + 1, 0.25, look(f, "TinRoof", TIN, M.CorrodedMetal))
		roof.Size += Vector3.new(0, 0, 1)
		for _, z in { min.Y + 0.3, max.Y - 0.3 } do
			Build.Strut(Vector3.new(front, -0.3, z), Vector3.new(front, eave, z), 0.5, 0.5, look(f, "ShedPost", WEATHERED, M.Wood))
		end
	end
	-- Straw on the floor inside.
	box(f, "ShedStraw", Vector3.new(max.X - min.X - 0.8, 0.12, max.Y - min.Y - 0.8), CFrame.new((min.X + max.X) / 2, 0.06, (min.Y + max.Y) / 2), HAY, M.Grass, NOHIT)
	return f
end

-- A long wooden trough on legs.
local function trough(parent: Instance, cf: CFrame, length: number, fill: Color3?)
	local wood = look(parent, "Trough", Color3.fromRGB(96, 76, 58), M.Wood)
	local t = table.clone(wood) :: any
	t.Size = Vector3.new(length, 0.2, 1.4)
	t.CFrame = cf * CFrame.new(0, 0.5, 0)
	Build.Part(t)
	for _, side in { -1, 1 } do
		box(parent, "TroughSide", Vector3.new(length, 0.8, 0.15), cf * CFrame.new(0, 0.9, side * 0.65), Color3.fromRGB(96, 76, 58), M.Wood)
		box(parent, "TroughEnd", Vector3.new(0.15, 0.8, 1.4), cf * CFrame.new(side * length / 2, 0.9, 0), Color3.fromRGB(90, 70, 54), M.Wood)
	end
	if fill then
		box(parent, "TroughFill", Vector3.new(length - 0.3, 0.12, 1.1), cf * CFrame.new(0, 0.75, 0), fill, M.Sand, NOHIT)
	end
end

-- Sheep paddock -------------------------------------------------------------------------------

local function sheepPaddock(parent: Instance)
	local f = Build.Folder("SheepPaddock", parent)
	-- Fence round the paddock, with a gate on the east side facing the house.
	Props.RailFence(f, { Vector2.new(-48, 2), Vector2.new(-48, 28), Vector2.new(-68, 28), Vector2.new(-68, 2), Vector2.new(-48, 2) }, { { 10, 16 } })
	gate(f, Vector2.new(-48, 10.2), Vector2.new(-48, 15.8), 3.2)
	shed(f, "SheepShed", Vector2.new(-67.6, 8), Vector2.new(-60, 20), "East", 5.4, 7)
	-- Hay rack along the shed's back wall and a water trough by the gate.
	local rack = look(f, "HayRack", Color3.fromRGB(100, 80, 60), M.Wood)
	for z = 9.5, 18.5, 1.5 do
		Build.Strut(Vector3.new(-66.6, 1.2, z), Vector3.new(-65.6, 3.4, z), 0.15, 0.15, rack)
	end
	box(f, "RackHay", Vector3.new(0.9, 1.4, 9.4), CFrame.new(-66.7, 2.4, 14) * CFrame.Angles(0, 0, math.rad(-24)), HAY, M.Grass, { CanQuery = false })
	trough(f, CFrame.new(-50.5, 0, 22) * CFrame.Angles(0, math.rad(90), 0), 4, Color3.fromRGB(60, 70, 68))
	-- A salt lick on a post.
	Build.Strut(Vector3.new(-56, -0.3, 6), Vector3.new(-56, 1.5, 6), 0.4, 0.4, look(f, "LickPost", WEATHERED, M.Wood))
	box(f, "SaltLick", Vector3.new(0.8, 0.6, 0.8), CFrame.new(-56, 1.8, 6), Color3.fromRGB(176, 110, 96), M.Slate)

	Livestock.Herd(parent, "Sheep", {
		PenMin = Vector2.new(-66, 4),
		PenMax = Vector2.new(-50, 26),
		Spots = { Vector2.new(-62, 22), Vector2.new(-56, 12), Vector2.new(-58, 18), Vector2.new(-63, 14) },
		-- The salt lick, the trough and the shed's side walls.
		Avoid = { Vector3.new(-56, 6, 1.6), Vector3.new(-50.5, 22, 2.6), Vector3.new(-66, 8, 2.2), Vector3.new(-62, 8, 2.2), Vector3.new(-66, 20, 2.2), Vector3.new(-62, 20, 2.2) },
		Shelter = Vector2.new(-63.5, 14),
		ShelterDoor = Vector2.new(-56, 14),
		Coats = { "White", "White", "Grey", "White" },
	})
end

-- Pig sty --------------------------------------------------------------------------------------

local function pigSty(parent: Instance)
	local f = Build.Folder("PigSty", parent)
	boardFence(f, { Vector2.new(104, -6), Vector2.new(104, 2), Vector2.new(122, 2), Vector2.new(122, -24), Vector2.new(104, -24), Vector2.new(104, -12) }, 3)
	gate(f, Vector2.new(104, -11.8), Vector2.new(104, -6.2), 2.7)
	shed(f, "PigHouse", Vector2.new(114, -23.6), Vector2.new(121.6, -12), "West", 4.4, 5.8)
	trough(f, CFrame.new(112, 0, 0.6), 6, Color3.fromRGB(150, 128, 82))
	-- The slop bucket and a feed sack left on the fence.
	Build.Cylinder({ Name = "SlopBucket", Size = Vector3.new(1.2, 1.3, 1.2), Base = Vector3.new(102.6, 0, 1.4), Color = Color3.fromRGB(108, 110, 108), Material = M.CorrodedMetal, Parent = f })
	box(f, "SlopBucketFill", Vector3.new(0.9, 0.1, 0.9), CFrame.new(102.6, 1.2, 1.4), Color3.fromRGB(90, 76, 52), M.Mud, NOHIT)
	box(f, "FeedSack", Vector3.new(1.6, 0.7, 1), CFrame.new(103.4, 3.2, -2) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(178, 160, 120), M.Fabric, { CanQuery = false })
	-- A hand-painted sign on the gate post.
	local sign = box(f, "PigSign", Vector3.new(0.1, 0.9, 2.4), CFrame.new(103.7, 3.4, -4.6), Color3.fromRGB(190, 178, 150), M.Wood)
	Build.Label(sign, Enum.NormalId.Left, "KEEP GATE SHUT", Color3.fromRGB(110, 30, 26), Enum.Font.Antique)

	Livestock.Herd(parent, "Pig", {
		PenMin = Vector2.new(106, -22),
		PenMax = Vector2.new(119.5, -0.5),
		Spots = { Vector2.new(110, -6), Vector2.new(112, -2), Vector2.new(117, -17) },
		Avoid = { Vector3.new(112, 0.6, 3.6), Vector3.new(116, -12, 2.2), Vector3.new(120, -12, 2.2) },
		Shelter = Vector2.new(117.5, -18),
		ShelterDoor = Vector2.new(110, -18),
		Coats = { "Pink", "Spotted", "Pink" },
	})
end

-- Pasture --------------------------------------------------------------------------------------

local function pasture(parent: Instance)
	local f = Build.Folder("PastureYard", parent)
	shed(f, "CattleShed", Vector2.new(-103, -84), Vector2.new(-91, -73), "South", 6.8, 8.6)
	-- Galvanised stock tank by the east fence, with a float valve and a pipe from the house.
	local tankBase = Vector3.new(-44, 0, -84)
	Build.Cylinder({ Name = "StockTank", Size = Vector3.new(6, 2.2, 6), Base = tankBase, Color = GALV, Material = M.Metal, Parent = f })
	Build.Cylinder({ Name = "TankWater", Size = Vector3.new(5.6, 0.1, 5.6), Base = tankBase + Vector3.new(0, 1.95, 0), Color = Color3.fromRGB(46, 58, 54), Material = M.Glass, Parent = f, CanCollide = false, CanQuery = false, Transparency = 0.15 })
	box(f, "FloatValve", Vector3.new(0.6, 0.3, 0.6), CFrame.new(tankBase + Vector3.new(2.2, 2.2, 0)), Color3.fromRGB(150, 50, 40), M.Plastic, NOHIT)
	Build.Rod(tankBase + Vector3.new(2.9, 2.4, 0), tankBase + Vector3.new(6, 2.4, 0), 0.2, look(f, "WaterPipe", GALV, M.Metal, NOHIT))
	-- The hay ring, with what's left of a round bale in it.
	local ring = Vector3.new(-80, 0, -84)
	local metal = look(f, "HayRing", Color3.fromRGB(84, 96, 84), M.Metal)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local p = ring + Vector3.new(math.cos(a) * 3.4, 0, math.sin(a) * 3.4)
		Build.Strut(p, p + Vector3.new(0, 3, 0), 0.12, 0.12, metal)
	end
	for _, y in { 1.0, 3.0 } do
		for k = 0, 11 do
			local a1, a2 = k / 12 * math.pi * 2, (k + 1) / 12 * math.pi * 2
			Build.Strut(ring + Vector3.new(math.cos(a1) * 3.4, y, math.sin(a1) * 3.4), ring + Vector3.new(math.cos(a2) * 3.4, y, math.sin(a2) * 3.4), 0.12, 0.12, metal)
		end
	end
	Build.Cylinder({ Name = "BaleLeft", Size = Vector3.new(5.4, 2.4, 5.4), Base = ring, Color = HAY, Material = M.Grass, Parent = f })
	box(f, "LooseHay", Vector3.new(8, 0.15, 8), CFrame.new(ring + Vector3.new(0, 0.07, 0)), Color3.fromRGB(170, 148, 90), M.Grass, NOHIT)
	-- A salt block in the shed.
	box(f, "SaltLick", Vector3.new(0.9, 0.7, 0.9), CFrame.new(-93, 0.35, -75), Color3.fromRGB(176, 110, 96), M.Slate)

	Livestock.Herd(parent, "Cow", {
		PenMin = Vector2.new(-100, -144),
		PenMax = Vector2.new(-43, -78),
		Spots = { Vector2.new(-70, -90), Vector2.new(-58, -104), Vector2.new(-84, -110), Vector2.new(-66, -96) },
		-- Round bales (see Props), the hay ring, the stock tank and the shed's east wall.
		Avoid = {
			Vector3.new(-66, -96, 3.4),
			Vector3.new(-74, -104, 3.4),
			Vector3.new(-61, -118, 3.4),
			Vector3.new(-86, -90, 3.4),
			Vector3.new(-92, -126, 3.4),
			Vector3.new(-71, -136, 3.4),
			Vector3.new(-52, -130, 3.4),
			Vector3.new(-80, -116, 3.4),
			Vector3.new(-80, -84, 4.4),
			Vector3.new(-44, -84, 4),
			Vector3.new(-91, -81.5, 2.2),
			Vector3.new(-91, -77, 2.2),
		},
		Shelter = Vector2.new(-97, -79.5),
		ShelterDoor = Vector2.new(-97, -90),
		Coats = { "Hereford", "Angus", "Hereford", "Calf" },
	})
end

-- Barn stalls and the coop -------------------------------------------------------------------

local function barnAndCoop(parent: Instance)
	-- Juniper the old mare and Daisy the milk cow, shut in their stalls (Map/BarnRooms).
	-- Juniper stands with her head out over the stall front; Daisy's too short for that, so
	-- she stands at an angle with her nose to the boards.
	Livestock.Stabled(parent, "Horse", "Juniper", Vector3.new(72, 0.2, 16.1), "Bay")
	Livestock.Stabled(parent, "Cow", "Daisy", Vector3.new(80, 0.2, 14.7), "Holstein", 20)
	-- Hens scratching in the run, and two more on the coop floor.
	Livestock.Flock(parent, {
		PenMin = Vector2.new(43, 44.8),
		PenMax = Vector2.new(49.4, 49.4),
		Ground = 0,
		Home = Vector3.new(44.4, 0, 47),
		Inside = { Min = Vector2.new(36.5, 44.8), Max = Vector2.new(41.2, 48.2), Ground = 0.5 },
		Coats = { "Red", "White", "Speckled" },
	})
	Livestock.Flock(parent, {
		PenMin = Vector2.new(36.5, 44.8),
		PenMax = Vector2.new(41.2, 48.2),
		Ground = 0.5,
		Coats = { "Black", "Red" },
	})
end

function Farmyard.Build(parent: Instance)
	local folder = Build.Folder("Farmyard", parent)
	sheepPaddock(folder)
	pigSty(folder)
	pasture(folder)
	barnAndCoop(folder)
end

return Farmyard
