--!strict
-- The ground. A thick grass slab with:
--   * leaf litter under the woods and worn dirt where people walk,
--   * low rolling mounds in the woods and big hills on the horizon,
--   * the driveway, the farm track to the cornfield, the county road,
--   * a muddy farm pond in the west woods.
-- The farmyard itself stays dead flat so doors, NPC routes and props all sit at y = 0.
--
-- Terrain is built once per server (it never changes during the story).

local Terrain = {}

export type Mound = { Center: Vector2, Radius: number, Top: number }
export type Rect = { Min: Vector2, Max: Vector2 }

-- Woods inside the play area (trees and mounds live here).
Terrain.Woods = {
	North = { Min = Vector2.new(-108, 76), Max = Vector2.new(168, 166) },
	West = { Min = Vector2.new(-108, -66), Max = Vector2.new(-72, 74) },
	East = { Min = Vector2.new(128, -58), Max = Vector2.new(168, 74) },
} :: { [string]: Rect }

-- The walkable area (matches the invisible barriers in Outdoor).
Terrain.Bounds = { Min = Vector2.new(-110, -170), Max = Vector2.new(170, 168) } :: Rect

Terrain.Pond = { Center = Vector2.new(-88, 38), Radius = 12 }
Terrain.Glimpse = Vector2.new(52, 86) -- where the figure stands in Chapter 1
Terrain.RoadZ = -160

local function rectContains(r: Rect, p: Vector2, margin: number): boolean
	return p.X - margin >= r.Min.X and p.X + margin <= r.Max.X and p.Y - margin >= r.Min.Y and p.Y + margin <= r.Max.Y
end
Terrain.RectContains = rectContains

-- Distance from a point to the nearest point of a rectangle (0 inside it).
local function distanceToRect(p: Vector2, r: Rect): number
	local dx = math.max(r.Min.X - p.X, 0, p.X - r.Max.X)
	local dz = math.max(r.Min.Y - p.Y, 0, p.Y - r.Max.Y)
	return math.sqrt(dx * dx + dz * dz)
end

-- How far a mound's bump reaches across the ground.
local function footprint(m: Mound): number
	return math.sqrt(math.max(2 * m.Radius * m.Top - m.Top * m.Top, 0))
end

local function generateMounds(): { Mound }
	local rng = Random.new(4242)
	local mounds: { Mound } = {}
	local zones = { Terrain.Woods.North, Terrain.Woods.North, Terrain.Woods.West, Terrain.Woods.East }
	local attempts = 0
	while #mounds < 24 and attempts < 600 do
		attempts += 1
		local zone = zones[rng:NextInteger(1, #zones)]
		local m: Mound = {
			Center = Vector2.new(rng:NextNumber(zone.Min.X, zone.Max.X), rng:NextNumber(zone.Min.Y, zone.Max.Y)),
			Radius = rng:NextNumber(10, 22),
			Top = rng:NextNumber(1.2, 3.4),
		}
		local reach = footprint(m)
		local ok = rectContains(zone, m.Center, reach + 1)
			and (m.Center - Terrain.Glimpse).Magnitude > reach + 14
			and (m.Center - Terrain.Pond.Center).Magnitude > reach + Terrain.Pond.Radius + 8
		if ok then
			table.insert(mounds, m)
		end
	end

	-- Hills on the horizon: pushed out from the middle until they clear the play area.
	local hillRng = Random.new(77)
	local centre = Vector2.new(30, 0)
	local count = 12
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + hillRng:NextNumber(-0.2, 0.2)
		local dir = Vector2.new(math.cos(angle), math.sin(angle))
		local hill: Mound = { Center = centre, Radius = hillRng:NextNumber(62, 92), Top = hillRng:NextNumber(16, 34) }
		local reach = footprint(hill)
		local distance = 120
		while distance < 600 and distanceToRect(centre + dir * distance, Terrain.Bounds) < reach + 25 do
			distance += 10
		end
		hill.Center = centre + dir * (distance + hillRng:NextNumber(0, 40))
		if math.abs(hill.Center.Y - Terrain.RoadZ) > reach + 14 then
			table.insert(mounds, hill)
		end
	end
	return mounds
end

Terrain.Mounds = generateMounds()

-- Height of the ground at (x, z). 0 everywhere except on mounds and hills.
function Terrain.Height(x: number, z: number): number
	local best = 0
	local p = Vector2.new(x, z)
	for _, m in Terrain.Mounds do
		local d = (p - m.Center).Magnitude
		if d < m.Radius then
			local h = m.Top - m.Radius + math.sqrt(m.Radius * m.Radius - d * d)
			if h > best then
				best = h
			end
		end
	end
	return best
end

local built = false

function Terrain.Build()
	if built then
		return
	end
	built = true
	local terrain = workspace.Terrain
	local M = Enum.Material
	terrain:Clear()

	-- Base slab: 20 studs thick so the pond can be dug out of it.
	terrain:FillBlock(CFrame.new(30, -10, 0), Vector3.new(900, 20, 900), M.Grass)

	-- Leaf litter under the woods, as overlapping round patches so the edges look natural.
	local rng = Random.new(913)
	local function patch(x: number, z: number, radius: number, material: Enum.Material)
		terrain:FillCylinder(CFrame.new(x, -2, z), 4.1, radius, material)
	end
	for _, zone in Terrain.Woods do
		local area = (zone.Max.X - zone.Min.X) * (zone.Max.Y - zone.Min.Y)
		for _ = 1, math.floor(area / 260) do
			patch(rng:NextNumber(zone.Min.X - 6, zone.Max.X + 6), rng:NextNumber(zone.Min.Y - 6, zone.Max.Y + 6), rng:NextNumber(8, 18), M.LeafyGrass)
		end
	end
	-- Leaves outside the barriers too, under the far treeline.
	for _ = 1, 140 do
		local x = rng:NextNumber(-200, 260)
		local z = rng:NextNumber(-250, 250)
		if not rectContains(Terrain.Bounds, Vector2.new(x, z), -4) and math.abs(z - Terrain.RoadZ) > 16 then
			patch(x, z, rng:NextNumber(12, 24), M.LeafyGrass)
		end
	end
	-- Bare, trodden patches around the yard.
	for _, spot in { { 48, -2, 6 }, { 38, 38, 5 }, { 56, 30, 7 }, { 32, -8, 4 }, { -50, -56, 5 }, { -6, 66, 4 }, { -58, -6, 4 } } do
		patch(spot[1], spot[2], spot[3], M.Ground)
	end

	-- Rolling mounds and horizon hills.
	for i, m in Terrain.Mounds do
		local material = if m.Radius > 40 then M.Grass elseif i % 3 == 0 then M.Grass else M.LeafyGrass
		terrain:FillBall(Vector3.new(m.Center.X, m.Top - m.Radius, m.Center.Y), m.Radius, material)
	end

	-- Dirt: driveway, parking, footpaths and the tractor track to the cornfield.
	local function strip(from: Vector3, to: Vector3, width: number, material: Enum.Material)
		local a = Vector3.new(from.X, -4, from.Z)
		local b = Vector3.new(to.X, -4, to.Z)
		terrain:FillBlock(CFrame.lookAt((a + b) / 2, b), Vector3.new(width, 8.2, (b - a).Magnitude + width * 0.5), material)
	end
	terrain:FillBlock(CFrame.new(-12, -4, -92), Vector3.new(9, 8.2, 128), M.Ground) -- driveway
	terrain:FillBlock(CFrame.new(-19, -4, -44), Vector3.new(24, 8.2, 32), M.Ground) -- parking
	strip(Vector3.new(34, 0, -8), Vector3.new(58, 0, 30), 5, M.Ground) -- side door to barn
	strip(Vector3.new(34, 0, -8), Vector3.new(48, 0, -2), 3, M.Ground) -- side door to woodpile
	strip(Vector3.new(42, 0, 28), Vector3.new(38, 0, 41), 3, M.Ground) -- yard to coop
	strip(Vector3.new(58, 0, 2), Vector3.new(94, 0, -64), 6, M.Ground) -- tractor track
	strip(Vector3.new(94, 0, -64), Vector3.new(94, 0, -140), 5, M.Ground) -- along the corn
	patch(56, 30, 6, M.Mud) -- churned up in front of the barn doors

	-- County road with gravel shoulders.
	terrain:FillBlock(CFrame.new(30, -4, Terrain.RoadZ), Vector3.new(900, 8.2, 18), M.Ground)
	terrain:FillBlock(CFrame.new(30, -4, Terrain.RoadZ), Vector3.new(900, 8.3, 13), M.Asphalt)

	-- The pond: a muddy rim, dug out, then filled with water to just under the rim.
	local pond = Vector3.new(Terrain.Pond.Center.X, 0, Terrain.Pond.Center.Y)
	local r = Terrain.Pond.Radius
	terrain:FillCylinder(CFrame.new(pond + Vector3.new(0, -2, 0)), 4.1, r + 4, M.Mud)
	terrain:FillCylinder(CFrame.new(pond + Vector3.new(0, -2.6, 0)), 5.4, r, M.Air)
	terrain:FillCylinder(CFrame.new(pond + Vector3.new(0, -3.1, 0)), 4.4, r, M.Water)

	-- Autumn colours.
	terrain:SetMaterialColor(M.Grass, Color3.fromRGB(88, 96, 56))
	terrain:SetMaterialColor(M.LeafyGrass, Color3.fromRGB(116, 86, 52))
	terrain:SetMaterialColor(M.Ground, Color3.fromRGB(92, 76, 60))
	terrain:SetMaterialColor(M.Mud, Color3.fromRGB(70, 58, 46))
	terrain:SetMaterialColor(M.Asphalt, Color3.fromRGB(54, 54, 56))
	pcall(function()
		terrain.Decoration = true
		terrain.WaterColor = Color3.fromRGB(34, 44, 38)
		terrain.WaterTransparency = 0.35
		terrain.WaterReflectance = 0.6
		terrain.WaterWaveSize = 0.04
		terrain.WaterWaveSpeed = 4
	end)
end

return Terrain
