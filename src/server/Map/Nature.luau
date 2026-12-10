--!strict
-- Trees, bushes, the cornfield and the pond's edge. All built once into workspace.Scenery:
-- nothing here changes during the story.
--
-- Placement rules that matter for gameplay:
--   * no trees in the farmyard, on the stalker's routes, or between the house and the road
--     (you have to be able to see the truck at the end of the driveway from the windows);
--   * nothing solid in the line from the chicken coop to the figure in the trees (Chapter 1).
--
-- Each tree, bush and corn row uses the imported mesh models when the place has them
-- (see Meshes.luau) and falls back to plain parts when it doesn't.

local Build = require(script.Parent.Build)
local Terrain = require(script.Parent.Terrain)
local Meshes = require(script.Parent.Meshes)

local Nature = {}

local M = Enum.Material

local BARK = Color3.fromRGB(62, 48, 38)
local DEAD_BARK = Color3.fromRGB(84, 76, 68)
local PINE_DARK = Color3.fromRGB(30, 46, 34)
local PINE_LIGHT = Color3.fromRGB(46, 62, 40)
local AUTUMN = {
	Color3.fromRGB(168, 72, 30), -- rust orange
	Color3.fromRGB(196, 116, 38), -- pumpkin
	Color3.fromRGB(186, 150, 52), -- gold
	Color3.fromRGB(132, 50, 36), -- oak red
	Color3.fromRGB(118, 104, 48), -- turning olive
}

local function trunkProps(parent: Instance, colour: Color3): { [string]: any }
	return { Name = "Trunk", Color = colour, Material = M.Wood, Parent = parent }
end

local function leafProps(parent: Instance, colour: Color3, material: Enum.Material): { [string]: any }
	return { Name = "Leaves", Color = colour, Material = material, CanCollide = false, Parent = parent }
end

-- Puts a random imported mesh of `kind` at `base`, turned at random. False if there are none.
local function meshAt(kind: string, parent: Instance, base: Vector3, rng: Random, scale: number, shadow: boolean?): boolean
	local name = Meshes.Pick(kind, rng)
	if not name then
		return false
	end
	local at = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	Meshes.Place(name, parent, at, { Scale = scale, Shadow = shadow })
	return true
end

-- Tree models -----------------------------------------------------------------------------------

-- Tiered evergreen. `detail` false gives a cheap 3-part version for the far treeline.
function Nature.Pine(parent: Instance, base: Vector3, rng: Random, detail: boolean)
	-- Far-off trees skip their shadows: nobody gets close enough to see them.
	if meshAt("Pine", parent, base, rng, rng:NextNumber(0.72, 1.08), detail) then
		return
	end
	local height = rng:NextNumber(20, 34)
	Build.Rod(base - Vector3.new(0, 1.5, 0), base + Vector3.new(0, height * 0.55, 0), rng:NextNumber(1.1, 1.7), trunkProps(parent, BARK))
	local layers = if detail then 4 else 2
	local copies = if detail then 2 else 1
	local green = PINE_DARK:Lerp(PINE_LIGHT, rng:NextNumber())
	local bottom = height * rng:NextNumber(0.2, 0.28)
	local span = height - bottom
	local width = height * rng:NextNumber(0.36, 0.44)
	local spin = rng:NextNumber(0, math.pi)
	for i = 0, layers - 1 do
		local w = width * (1 - (i / layers) * 0.78)
		local y = base.Y + bottom + (i + 0.5) * span / layers
		for k = 0, copies - 1 do
			Build.Part({
				Name = "Needles",
				Size = Vector3.new(w, span / layers * 1.25, w),
				CFrame = CFrame.new(base.X, y, base.Z) * CFrame.Angles(0, spin + k * math.pi / 4 + i * 0.35, 0),
				Color = green,
				Material = M.Grass,
				CanCollide = false,
				Parent = parent,
			})
		end
	end
end

-- Broadleaf tree in autumn colour. Some are half bare.
function Nature.Autumn(parent: Instance, base: Vector3, rng: Random, scale: number?)
	local kind = if rng:NextNumber() < 0.22 and #Meshes.Variants("AutumnBare") > 0 then "AutumnBare" else "Autumn"
	if meshAt(kind, parent, base, rng, rng:NextNumber(0.85, 1.2) * (scale or 1)) then
		return
	end
	local height = rng:NextNumber(18, 28) * (scale or 1)
	local top = base + Vector3.new(0, height * 0.62, 0)
	Build.Rod(base - Vector3.new(0, 1.5, 0), top, rng:NextNumber(1.3, 2) * (scale or 1), trunkProps(parent, BARK))
	local tips = { top }
	for _ = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		local from = base + Vector3.new(0, height * rng:NextNumber(0.35, 0.55), 0)
		local reach = height * rng:NextNumber(0.18, 0.26)
		local tip = from + Vector3.new(math.cos(a) * reach, height * rng:NextNumber(0.16, 0.28), math.sin(a) * reach)
		Build.Rod(from, tip, rng:NextNumber(0.5, 0.8) * (scale or 1), trunkProps(parent, BARK))
		table.insert(tips, tip)
	end
	local colour = AUTUMN[rng:NextInteger(1, #AUTUMN)]
	local bare = rng:NextNumber() < 0.25
	for _, tip in tips do
		if not bare or rng:NextNumber() < 0.45 then
			local d = height * rng:NextNumber(0.26, 0.36)
			local shade = colour:Lerp(AUTUMN[rng:NextInteger(1, #AUTUMN)], rng:NextNumber(0, 0.35))
			Build.Ball(tip + Vector3.new(0, d * 0.12, 0), d, leafProps(parent, shade, M.LeafyGrass))
		end
	end
end

-- Leafless, grey, crooked. The spooky ones.
function Nature.Dead(parent: Instance, base: Vector3, rng: Random)
	if meshAt("Dead", parent, base, rng, rng:NextNumber(0.85, 1.25)) then
		return
	end
	local height = rng:NextNumber(14, 24)
	local top = base + Vector3.new(rng:NextNumber(-1, 1), height * 0.8, rng:NextNumber(-1, 1))
	Build.Rod(base - Vector3.new(0, 1.5, 0), top, rng:NextNumber(1, 1.6), trunkProps(parent, DEAD_BARK))
	for _ = 1, rng:NextInteger(3, 5) do
		local from = base:Lerp(top, rng:NextNumber(0.4, 0.92))
		local a = rng:NextNumber(0, math.pi * 2)
		local len = height * rng:NextNumber(0.18, 0.32)
		local tip = from + Vector3.new(math.cos(a) * len * 0.8, len * rng:NextNumber(0.3, 0.8), math.sin(a) * len * 0.8)
		Build.Rod(from, tip, rng:NextNumber(0.3, 0.55), trunkProps(parent, DEAD_BARK))
		if rng:NextNumber() < 0.5 then
			local a2 = a + rng:NextNumber(-1, 1)
			Build.Rod(tip, tip + Vector3.new(math.cos(a2) * len * 0.4, len * 0.35, math.sin(a2) * len * 0.4), 0.25, trunkProps(parent, DEAD_BARK))
		end
	end
end

function Nature.Bush(parent: Instance, base: Vector3, rng: Random, colour: Color3?)
	-- A colour asked for means a red one; otherwise one of the green/brown ones.
	local name: string? = nil
	if colour then
		name = if Meshes.Has("BushRed") then "BushRed" else nil
	else
		local greens = {}
		for _, n in Meshes.Variants("Bush") do
			if n ~= "BushRed" then
				table.insert(greens, n)
			end
		end
		name = if #greens > 0 then greens[rng:NextInteger(1, #greens)] else nil
	end
	if name then
		local at = CFrame.new(base) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		Meshes.Place(name, parent, at, { Scale = rng:NextNumber(0.8, 1.3) })
		return
	end
	local c = colour or Color3.fromRGB(52, 64, 40)
	for _ = 1, rng:NextInteger(2, 3) do
		local d = rng:NextNumber(2.2, 3.6)
		local offset = Vector3.new(rng:NextNumber(-1.2, 1.2), d * 0.3, rng:NextNumber(-1.2, 1.2))
		Build.Ball(base + offset, d, leafProps(parent, c:Lerp(Color3.fromRGB(110, 84, 46), rng:NextNumber(0, 0.4)), M.Grass))
	end
end

-- The big oak in the front yard, with a tire swing that creaks in the wind.
local function oakParts(oak: Model, base: Vector3)
	local rng = Random.new(31)
	local bark = trunkProps(oak, Color3.fromRGB(58, 44, 34))
	Build.Rod(base - Vector3.new(0, 1.5, 0), base + Vector3.new(0, 14, 0), 3.2, bark)
	local branches = {
		{ 10, Vector3.new(9, 15.5, 1), 1.3 }, -- the swing branch
		{ 11, Vector3.new(-7, 17, 3), 1.2 },
		{ 12, Vector3.new(2, 18, -7), 1.1 },
		{ 13, Vector3.new(-1, 21, 0), 1.3 },
		{ 9, Vector3.new(-4, 13.5, -6), 1 },
	}
	for i, b in branches do
		local from = base + Vector3.new(0, b[1], 0)
		local tip = base + b[2]
		Build.Rod(from, tip, b[3], bark)
		local colour = AUTUMN[(i % 2) + 1]:Lerp(AUTUMN[4], rng:NextNumber(0, 0.4))
		Build.Ball(tip + Vector3.new(0, 1.5, 0), rng:NextNumber(9, 11.5), leafProps(oak, colour, M.LeafyGrass))
	end
	Build.Ball(base + Vector3.new(1, 19, -1), 11, leafProps(oak, AUTUMN[2], M.LeafyGrass))
end

local function frontOak(parent: Instance, base: Vector3)
	local oak = Build.Model("FrontOak", parent)
	-- The mesh's swing branch is built to pass through the rope's top (see tools/assetgen).
	if not Meshes.Place("FrontOak", oak, CFrame.new(base), { Name = "Tree" }) then
		oakParts(oak, base)
	end

	-- Tire swing hanging off the first branch.
	local anchor = base + Vector3.new(6.3, 13.85, 0.7)
	local swing = Build.Model("TireSwing", oak)
	local pivot = Build.Part({ Name = "Pivot", Size = Vector3.one * 0.2, CFrame = CFrame.new(anchor), Transparency = 1, CanCollide = false, CanQuery = false, Parent = swing })
	swing.PrimaryPart = pivot
	local ropeBottom = anchor - Vector3.new(0, 9.6, 0)
	Build.Rod(anchor, ropeBottom, 0.14, { Name = "Rope", Color = Color3.fromRGB(150, 128, 96), Material = M.Fabric, CanCollide = false, CanQuery = false, Parent = swing })
	local radius = 1.25
	local centre = ropeBottom - Vector3.new(0, radius, 0)
	for k = 0, 9 do
		local phi = k / 10 * math.pi * 2
		Build.Part({
			Name = "Tire",
			Size = Vector3.new(0.7, 0.6, 2 * math.pi * radius / 10 * 1.08),
			CFrame = CFrame.new(centre + Vector3.new(0, math.cos(phi) * radius, math.sin(phi) * radius)) * CFrame.Angles(phi, 0, 0),
			Color = Color3.fromRGB(26, 26, 26),
			Material = M.Rubber,
			CanCollide = false,
			Parent = swing,
		})
	end
	Build.Animate(swing, "Sway", 0.9, 0.07)
end

-- Placement -------------------------------------------------------------------------------------

local COOP = Vector2.new(38, 42)

local function distToSegment(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

-- Can a tree trunk stand here? (Inside-the-fence woods only.)
local function woodsSpot(p: Vector2): boolean
	if distToSegment(p, COOP, Terrain.Glimpse) < 9 or (p - Terrain.Glimpse).Magnitude < 8 then
		return false
	end
	if (p - Terrain.Pond.Center).Magnitude < Terrain.Pond.Radius + 6 then
		return false
	end
	return true
end

local function scatter(zones: { Terrain.Rect }, count: number, spacing: number, rng: Random, ok: (Vector2) -> boolean): { Vector2 }
	local placed: { Vector2 } = {}
	local totalArea = 0
	for _, z in zones do
		totalArea += (z.Max.X - z.Min.X) * (z.Max.Y - z.Min.Y)
	end
	local attempts = 0
	while #placed < count and attempts < count * 30 do
		attempts += 1
		-- Pick a zone weighted by area.
		local pick = rng:NextNumber() * totalArea
		local zone = zones[1]
		for _, z in zones do
			local a = (z.Max.X - z.Min.X) * (z.Max.Y - z.Min.Y)
			if pick <= a then
				zone = z
				break
			end
			pick -= a
		end
		local p = Vector2.new(rng:NextNumber(zone.Min.X, zone.Max.X), rng:NextNumber(zone.Min.Y, zone.Max.Y))
		if ok(p) then
			local free = true
			for _, q in placed do
				if (p - q).Magnitude < spacing then
					free = false
					break
				end
			end
			if free then
				table.insert(placed, p)
			end
		end
	end
	return placed
end

local function ground(p: Vector2): Vector3
	return Vector3.new(p.X, Terrain.Height(p.X, p.Y), p.Y)
end

local function buildWoods(parent: Instance)
	local folder = Build.Folder("Woods", parent)
	local rng = Random.new(1031)
	local W = Terrain.Woods
	local southEast = { Min = Vector2.new(156, -150), Max = Vector2.new(168, -58) }
	local spots = scatter({ W.North, W.West, W.East, southEast }, 250, 6.5, rng, woodsSpot)
	for _, p in spots do
		local roll = rng:NextNumber()
		local base = ground(p)
		if roll < 0.52 then
			Nature.Pine(folder, base, rng, true)
		elseif roll < 0.84 then
			Nature.Autumn(folder, base, rng)
		else
			Nature.Dead(folder, base, rng)
		end
		if rng:NextNumber() < 0.25 then
			Nature.Bush(folder, ground(p + Vector2.new(rng:NextNumber(-4, 4), rng:NextNumber(-4, 4))), rng)
		end
	end

	-- Bushes along the edge of the woods so the treeline isn't a hard wall.
	local edge = scatter({ { Min = Vector2.new(-70, 68), Max = Vector2.new(120, 78) }, { Min = Vector2.new(-76, -60), Max = Vector2.new(-66, 70) } }, 40, 5, rng, function(p)
		return woodsSpot(p) and (p - Vector2.new(-6, 66)).Magnitude > 9 -- not on the windmill
	end)
	for _, p in edge do
		Nature.Bush(folder, ground(p), rng, if rng:NextNumber() < 0.4 then Color3.fromRGB(120, 52, 34) else nil)
	end
end

-- Cheap trees outside the barriers so the woods don't just stop.
local function buildFarTreeline(parent: Instance)
	local folder = Build.Folder("FarTrees", parent)
	local rng = Random.new(5150)
	local b = Terrain.Bounds
	local margin = 70
	local zones = {
		{ Min = Vector2.new(b.Min.X - margin, b.Max.Y + 2), Max = Vector2.new(b.Max.X + margin, b.Max.Y + margin) }, -- north
		{ Min = Vector2.new(b.Min.X - margin, b.Min.Y - margin), Max = Vector2.new(b.Min.X - 2, b.Max.Y + 2) }, -- west
		{ Min = Vector2.new(b.Max.X + 2, b.Min.Y - margin), Max = Vector2.new(b.Max.X + margin, b.Max.Y + 2) }, -- east
		{ Min = Vector2.new(b.Min.X - 2, b.Min.Y - margin), Max = Vector2.new(b.Max.X + 2, b.Min.Y - 2) }, -- south, across the road
	}
	local spots = scatter(zones, 260, 8, rng, function(p)
		return math.abs(p.Y - Terrain.RoadZ) > 14
	end)
	for _, p in spots do
		local base = ground(p)
		if rng:NextNumber() < 0.78 then
			Nature.Pine(folder, base, rng, false)
		else
			Nature.Dead(folder, base, rng)
		end
	end
end

-- Lone trees and bushes around the farm, placed by hand.
local function buildYardTrees(parent: Instance)
	local folder = Build.Folder("YardTrees", parent)
	local rng = Random.new(808)
	frontOak(folder, Vector3.new(-50, 0, -56))
	Nature.Autumn(folder, Vector3.new(-54, 0, 50), rng, 1.25) -- big maple behind the house
	Nature.Dead(folder, Vector3.new(20, 0, 60), rng) -- the one you see from the guest room window
	Nature.Autumn(folder, Vector3.new(42, 0, -118), rng)
	Nature.Dead(folder, Vector3.new(70, 0, -100), rng)
	Nature.Dead(folder, Vector3.new(-88, 0, -112), rng)
	Nature.Autumn(folder, Vector3.new(-64, 0, -140), rng, 0.9)
	-- Shrubs along the front of the house (clear of the porch steps and the windows' sightline).
	for _, x in { -28, -25.5, 2, 5, 22, 25.5 } do
		Nature.Bush(folder, Vector3.new(x, 0, -22.2), rng)
	end
	for _, z in { -18, -15, 12, 16 } do
		Nature.Bush(folder, Vector3.new(-32, 0, z), rng)
	end
end

-- Cornfield ------------------------------------------------------------------------------------

Nature.Cornfield = { Min = Vector2.new(98, -137), Max = Vector2.new(150, -65) }
Nature.ScarecrowSpot = Vector2.new(99.6, -68.5)

-- Rows of corn made from the CornRow meshes: each is a 9.2-stud length of one row.
local function meshCornfield(folder: Instance, rng: Random): boolean
	local variants = Meshes.Variants("CornRow")
	if #variants == 0 then
		return false
	end
	local field = Nature.Cornfield
	local length = field.Max.Y - field.Min.Y
	local count = math.max(1, math.floor(length / 9.2 + 0.5))
	local segment = length / count
	local x = field.Min.X
	while x <= field.Max.X do
		for i = 0, count - 1 do
			local z = field.Min.Y + (i + 0.5) * segment
			local centre = Vector2.new(x + rng:NextNumber(-0.25, 0.25), z)
			-- A clearing round the scarecrow, and the odd gap where a stretch has died off.
			local nearScarecrow = math.abs(centre.X - Nature.ScarecrowSpot.X) < 2.4 and math.abs(z - Nature.ScarecrowSpot.Y) < segment / 2 + 1.8
			if not nearScarecrow and rng:NextNumber() > 0.03 then
				local name = variants[rng:NextInteger(1, #variants)]
				local flip = if rng:NextNumber() < 0.5 then 0 else math.pi
				local at = CFrame.new(centre.X, 0, centre.Y) * CFrame.Angles(0, flip, 0)
				Meshes.Place(name, folder, at, { Scale = segment / 9.2 * rng:NextNumber(0.97, 1.05), Shadow = false, Collide = false })
			end
		end
		x += 3.2
	end
	return true
end

local function buildCornfield(parent: Instance)
	local folder = Build.Folder("Cornfield", parent)
	local rng = Random.new(2006)
	if meshCornfield(folder, rng) then
		return
	end
	local field = Nature.Cornfield
	local stalk = { Color3.fromRGB(172, 150, 98), Color3.fromRGB(140, 118, 76) }
	local x = field.Min.X
	while x <= field.Max.X do
		local z = field.Min.Y
		while z <= field.Max.Y do
			local p = Vector2.new(x + rng:NextNumber(-0.3, 0.3), z + rng:NextNumber(-0.5, 0.5))
			if rng:NextNumber() > 0.06 and (p - Nature.ScarecrowSpot).Magnitude > 1.8 then
				local h = rng:NextNumber(6.2, 8.4)
				local lean = CFrame.new(p.X, -0.3, p.Y) * CFrame.Angles(rng:NextNumber(-0.09, 0.09), 0, rng:NextNumber(-0.09, 0.09))
				local colour = stalk[1]:Lerp(stalk[2], rng:NextNumber())
				Build.Part({
					Name = "Stalk",
					Size = Vector3.new(0.22, h, 0.22),
					CFrame = lean * CFrame.new(0, h / 2, 0),
					Color = colour,
					Material = M.Wood,
					CanCollide = false,
					CanQuery = false,
					CastShadow = false,
					Parent = folder,
				})
				Build.Part({
					Name = "Leaves",
					Size = Vector3.new(3.2, 0.05, 0.4),
					CFrame = lean * CFrame.new(0, h * rng:NextNumber(0.45, 0.72), 0) * CFrame.Angles(0, rng:NextNumber(0, math.pi), rng:NextNumber(-0.35, 0.35)),
					Color = colour:Lerp(Color3.fromRGB(120, 108, 64), 0.4),
					Material = M.Grass,
					CanCollide = false,
					CanQuery = false,
					CastShadow = false,
					Parent = folder,
				})
			end
			z += 2.3
		end
		x += 3.2
	end
end

-- Pond edge -----------------------------------------------------------------------------------

local function buildPondEdge(parent: Instance)
	local folder = Build.Folder("Pond", parent)
	local rng = Random.new(66)
	local c = Terrain.Pond.Center
	local r = Terrain.Pond.Radius
	local reed: { [string]: any } = { Name = "Reed", Color = Color3.fromRGB(120, 112, 70), Material = M.Grass, CanCollide = false, CanQuery = false, CastShadow = false, Parent = folder }
	local head: { [string]: any } = { Name = "Cattail", Color = Color3.fromRGB(70, 48, 32), Material = M.Fabric, CanCollide = false, CanQuery = false, CastShadow = false, Parent = folder }
	for _ = 1, 46 do
		local a = rng:NextNumber(0.4, math.pi * 2 - 0.4) -- leave the east side (the dock) open
		local d = r + rng:NextNumber(-1.2, 1.8)
		local foot = Vector3.new(c.X + math.cos(a) * d, -1.5, c.Y + math.sin(a) * d)
		local top = foot + Vector3.new(rng:NextNumber(-0.4, 0.4), rng:NextNumber(4.5, 6.2), rng:NextNumber(-0.4, 0.4))
		Build.Rod(foot, top, 0.12, reed)
		if rng:NextNumber() < 0.45 then
			Build.Rod(top:Lerp(foot, 0.08), top:Lerp(foot, 0.25), 0.3, head)
		end
	end
	-- A little dock on the east bank.
	local wood: { [string]: any } = { Name = "Dock", Color = Color3.fromRGB(104, 88, 70), Material = M.WoodPlanks, Parent = folder }
	local deck = table.clone(wood)
	deck.Size = Vector3.new(10, 0.35, 3.2)
	deck.Position = Vector3.new(c.X + r - 3, 0.28, c.Y)
	Build.Part(deck :: any)
	for _, dx in { -4.5, 0, 4.5 } do
		for _, dz in { -1.4, 1.4 } do
			local x, z = c.X + r - 3 + dx, c.Y + dz
			Build.Rod(Vector3.new(x, -5.3, z), Vector3.new(x, 0.6, z), 0.4, wood)
		end
	end
end

-- Rocks ----------------------------------------------------------------------------------------

-- Boulders and stones. Mesh-only: the part-built scenery never had them.
local function buildRocks(parent: Instance)
	if #Meshes.Variants("Rock") == 0 then
		return
	end
	local folder = Build.Folder("Rocks", parent)
	local rng = Random.new(1717)
	local function rock(p: Vector2, scale: number)
		local name = Meshes.Pick("Rock", rng) :: string
		local at = CFrame.new(ground(p) - Vector3.new(0, 0.12 * scale, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		Meshes.Place(name, folder, at, { Scale = scale })
	end
	local W = Terrain.Woods
	for _, p in scatter({ W.North, W.West, W.East }, 70, 5, rng, woodsSpot) do
		rock(p, rng:NextNumber(0.5, 1.6))
	end
	-- A few round the pond, clear of the dock on the east bank.
	local c, r = Terrain.Pond.Center, Terrain.Pond.Radius
	for _ = 1, 9 do
		local a = rng:NextNumber(0.6, math.pi * 2 - 0.6)
		rock(c + Vector2.new(math.cos(a), math.sin(a)) * (r + rng:NextNumber(2.5, 5)), rng:NextNumber(0.4, 1))
	end
	-- Bigger ones out past the fence.
	local b = Terrain.Bounds
	local margin = 80
	local outside = {
		{ Min = Vector2.new(b.Min.X - margin, b.Max.Y + 4), Max = Vector2.new(b.Max.X + margin, b.Max.Y + margin) },
		{ Min = Vector2.new(b.Min.X - margin, b.Min.Y - margin), Max = Vector2.new(b.Min.X - 4, b.Max.Y + 4) },
		{ Min = Vector2.new(b.Max.X + 4, b.Min.Y - margin), Max = Vector2.new(b.Max.X + margin, b.Max.Y + 4) },
	}
	for _, p in scatter(outside, 60, 10, rng, function()
		return true
	end) do
		rock(p, rng:NextNumber(1, 2.6))
	end
end

function Nature.Build(parent: Instance)
	buildWoods(parent)
	buildFarTreeline(parent)
	buildYardTrees(parent)
	buildCornfield(parent)
	buildPondEdge(parent)
	buildRocks(parent)
end

return Nature
