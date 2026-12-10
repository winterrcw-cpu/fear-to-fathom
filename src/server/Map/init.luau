--!strict
-- Builds the whole level into workspace.Map and returns `refs`: a table of every part,
-- door, hiding spot and waypoint the story needs.

local House = require(script.House)
local HouseDetail = require(script.HouseDetail)
local Outdoor = require(script.Outdoor)
local Terrain = require(script.Terrain)
local Meshes = require(script.Meshes)
local Nature = require(script.Nature)
local Props = require(script.Props)
local Farmyard = require(script.Farmyard)
local Build = require(script.Build)
local Doors = require(script.Parent.Doors)

local Map = {}

-- Waypoints the stalker walks between. Indoor y = floor height, outdoor y = 0.
local NODES: { [string]: Vector3 } = {
	-- Living room
	LR_Front = Vector3.new(-11, 1, -15),
	LR_Center = Vector3.new(-14, 1, -8),
	-- Kitchen
	K_West = Vector3.new(6, 1, -6),
	K_Door = Vector3.new(10, 1, -2),
	K_Pantry = Vector3.new(22, 1, -6.6),
	K_Side = Vector3.new(26, 1, -8),
	K_Counter = Vector3.new(16, 1, -15),
	-- Hallway
	H_West = Vector3.new(-24, 1, 3),
	H_Guest = Vector3.new(-14.5, 1, 3),
	H_Bath = Vector3.new(-2, 1, 3),
	H_Kitchen = Vector3.new(10, 1, 3),
	H_Gran = Vector3.new(16, 1, 3),
	H_East = Vector3.new(25, 1, 3),
	-- Bedrooms / bath
	G_Door = Vector3.new(-14, 1, 8.5),
	G_Center = Vector3.new(-18, 1, 12),
	G_Wardrobe = Vector3.new(-23.4, 1, 12),
	G_Window = Vector3.new(-22, 1, 16.5),
	B_Door = Vector3.new(-2, 1, 8.5),
	B_Center = Vector3.new(-2, 1, 12.5),
	R_Door = Vector3.new(16, 1, 8.5),
	R_Center = Vector3.new(17, 1, 11),
	R_Wardrobe = Vector3.new(10.6, 1, 13),
	-- Outside
	Porch = Vector3.new(-12, 1, -24),
	FrontYard = Vector3.new(-12, 0, -36),
	FrontEast = Vector3.new(40, 0, -32),
	FrontWest = Vector3.new(-42, 0, -32),
	YardEast = Vector3.new(40, 0, -8),
	SideOut = Vector3.new(34, 0, -8),
	YardNE = Vector3.new(42, 0, 30),
	YardN = Vector3.new(0, 0, 30),
	GuestOut = Vector3.new(-22, 0, 25),
	BackWest = Vector3.new(-42, 0, 28),
	BarnDoor = Vector3.new(56, 0, 30),
	BarnInside = Vector3.new(70, 0, 30),
	BarnBack = Vector3.new(90, 0, 30),
	BarnTack = Vector3.new(66, 0, 44),
	BarnFeed = Vector3.new(92, 0, 44),
	CoopFront = Vector3.new(38, 0, 39),
}

local EDGES = {
	{ "LR_Front", "LR_Center" },
	{ "LR_Center", "H_Guest" },
	{ "LR_Center", "K_West" },
	{ "K_West", "K_Door" },
	{ "K_West", "K_Pantry" },
	{ "K_West", "K_Counter" },
	{ "K_Pantry", "K_Side" },
	{ "K_Counter", "K_Side" },
	{ "K_Door", "H_Kitchen" },
	{ "H_West", "H_Guest" },
	{ "H_Guest", "H_Bath" },
	{ "H_Bath", "H_Kitchen" },
	{ "H_Kitchen", "H_Gran" },
	{ "H_Gran", "H_East" },
	{ "H_Guest", "G_Door" },
	{ "G_Door", "G_Center" },
	{ "G_Center", "G_Wardrobe" },
	{ "G_Center", "G_Window" },
	{ "H_Bath", "B_Door" },
	{ "B_Door", "B_Center" },
	{ "H_Gran", "R_Door" },
	{ "R_Door", "R_Center" },
	{ "R_Center", "R_Wardrobe" },
	-- doors to the outside
	{ "LR_Front", "Porch" },
	{ "K_Side", "SideOut" },
	-- yard loop
	{ "Porch", "FrontYard" },
	{ "FrontYard", "FrontEast" },
	{ "FrontYard", "FrontWest" },
	{ "FrontEast", "YardEast" },
	{ "YardEast", "SideOut" },
	{ "YardEast", "YardNE" },
	{ "YardNE", "BarnDoor" },
	{ "BarnDoor", "BarnInside" },
	{ "BarnInside", "BarnBack" },
	{ "BarnInside", "BarnTack" },
	{ "BarnBack", "BarnFeed" },
	{ "YardNE", "CoopFront" },
	{ "YardNE", "YardN" },
	{ "YardN", "GuestOut" },
	{ "GuestOut", "BackWest" },
	{ "BackWest", "FrontWest" },
}

export type Graph = {
	Nodes: { [string]: Vector3 },
	Links: { [string]: { string } },
}

local function buildGraph(): Graph
	local links: { [string]: { string } } = {}
	for name in NODES do
		links[name] = {}
	end
	for _, e in EDGES do
		assert(NODES[e[1]] and NODES[e[2]], "Bad edge " .. e[1] .. " - " .. e[2])
		table.insert(links[e[1]], e[2])
		table.insert(links[e[2]], e[1])
	end
	return { Nodes = NODES, Links = links }
end

-- Trees, fields, fences and farm props never change, so they're built once per server into
-- workspace.Scenery and survive restarts. Only workspace.Map (things the story touches) is rebuilt.
local sceneryBuilt = false
local function buildScenery()
	if sceneryBuilt then
		return
	end
	sceneryBuilt = true
	local old = workspace:FindFirstChild("Scenery")
	if old then
		old:Destroy()
	end
	local scenery = Build.Folder("Scenery", nil)
	Nature.Build(scenery)
	Props.Build(scenery)
	Farmyard.Build(scenery)
	scenery.Parent = workspace
end

function Map.Build(): { [string]: any }
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	Doors.Clear()
	Meshes.Load()
	Terrain.Build()
	buildScenery()

	local map = Build.Folder("Map", nil)
	local refs: { [string]: any } = {}
	House.Build(map, refs)
	HouseDetail.Build(map, refs)
	Outdoor.Build(map, refs)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(4, 0.2, 4)
	spawn.CFrame = CFrame.new(-17, 0.2, -60)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = map

	refs.Graph = buildGraph()
	refs.Spawns = {
		-- Beside the driver's door of the broken-down car, looking up the driveway.
		Start = CFrame.lookAt(Vector3.new(3.5, 3.2, -159), Vector3.new(-12, 3.2, -120)),
		Bed = CFrame.lookAt(Vector3.new(-17.5, 4.2, 14.5), Vector3.new(-17.5, 4.2, 4)),
		Menu = CFrame.lookAt(Vector3.new(-48, 11, -88), Vector3.new(-6, 4, -12)),
		Peephole = CFrame.lookAt(Vector3.new(-12, 6.2, -20.5), Vector3.new(-12, 5.2, -26)),
		Porch = CFrame.lookAt(Vector3.new(-12, 4, -24.5), Vector3.new(-12, 4, -18)),
		GrabPoint = CFrame.lookAt(Vector3.new(-12, 4, -17.5), Vector3.new(-12, 4, -24)),
	}
	refs.Doors = Doors.All
	refs.Mailbox = Props.Mailbox
	map.Parent = workspace
	return refs
end

-- Is a world position inside a {Min, Max} box from refs?
function Map.InZone(zone: { Min: Vector3, Max: Vector3 }, p: Vector3): boolean
	return p.X >= zone.Min.X and p.X <= zone.Max.X and p.Y >= zone.Min.Y and p.Y <= zone.Max.Y and p.Z >= zone.Min.Z and p.Z <= zone.Max.Z
end

return Map
