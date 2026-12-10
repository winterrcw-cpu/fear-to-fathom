--!strict
-- Static farm props, built once into workspace.Scenery: the windmill, grain silo, old tractor,
-- stone well, clothesline, round hay bales, scarecrow, fences, power lines, mailbox and the
-- county road's markings. None of these change during the story.

local Build = require(script.Parent.Build)
local Nature = require(script.Parent.Nature)
local Terrain = require(script.Parent.Terrain)
local Meshes = require(script.Parent.Meshes)

local Props = {}

-- The mailbox at the end of the driveway, for the story to hang a "Look" on.
Props.Mailbox = nil :: BasePart?

local M = Enum.Material
type P = { [string]: any }
type Section = { A: Vector2, B: Vector2, Open: boolean }

local GALV = Color3.fromRGB(122, 122, 118)
local WEATHERED = Color3.fromRGB(110, 98, 84)

local function props(parent: Instance, name: string, colour: Color3, material: Enum.Material, extra: P?): P
	local t: P = { Name = name, Color = colour, Material = material, Parent = parent }
	if extra then
		for k, v in extra do
			t[k] = v
		end
	end
	return t
end

local function box(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?, extra: P?): Part
	local t = props(parent, name, colour, material or M.SmoothPlastic, extra)
	t.Size = size
	t.CFrame = cf
	return Build.Part(t :: any)
end

-- Windmill -------------------------------------------------------------------------------------

local function windmill(parent: Instance, base: CFrame)
	local model = Build.Model("Windmill", parent)
	local function w(x: number, y: number, z: number): Vector3
		return base:PointToWorldSpace(Vector3.new(x, y, z))
	end
	local metal = props(model, "Tower", GALV, M.Metal)
	local thin = props(model, "Brace", GALV, M.Metal, { CanQuery = false })
	local height = 30
	local function half(y: number): number
		return 3 - 2.2 * (y / height)
	end
	local corners = { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }
	for _, c in corners do
		Build.Strut(w(c[1] * 3, -0.5, c[2] * 3), w(c[1] * 0.8, height, c[2] * 0.8), 0.35, 0.35, metal)
	end
	local levels = { 0.6, 7, 14, 21, 27 }
	for li, y in levels do
		local h = half(y)
		for i, c in corners do
			local n = corners[i % 4 + 1]
			if li > 1 then
				Build.Strut(w(c[1] * h, y, c[2] * h), w(n[1] * h, y, n[2] * h), 0.2, 0.2, thin)
			end
			-- Cross-bracing on the lower sections.
			if li < 3 then
				local y2 = levels[li + 1]
				local h2 = half(y2)
				Build.Strut(w(c[1] * h, y, c[2] * h), w(n[1] * h2, y2, n[2] * h2), 0.12, 0.12, thin)
				Build.Strut(w(n[1] * h, y, n[2] * h), w(c[1] * h2, y2, c[2] * h2), 0.12, 0.12, thin)
			end
		end
	end
	box(model, "Platform", Vector3.new(2.8, 0.25, 2.8), base * CFrame.new(0, height, 0), WEATHERED, M.WoodPlanks)
	box(model, "Gearbox", Vector3.new(1.2, 1.2, 2.6), base * CFrame.new(0, height + 1.2, -0.2), Color3.fromRGB(70, 70, 68), M.Metal)
	Build.Strut(w(0, height, 0), w(0, 0.5, 0), 0.12, 0.12, thin) -- pump rod
	Build.Strut(w(0, height + 1.2, 0.9), w(0, height + 1.2, 6.5), 0.18, 0.18, metal) -- tail boom
	box(model, "TailVane", Vector3.new(0.06, 2.6, 3.4), base * CFrame.new(0, height + 1.5, 7.2), Color3.fromRGB(150, 146, 136), M.Metal)

	-- The wheel. It turns (client-side) around the axle's Z axis.
	local rotor = Build.Model("Wheel", model)
	local axleCF = base * CFrame.new(0, height + 1.2, -1.8)
	local axle = box(rotor, "Axle", Vector3.one * 0.3, axleCF, GALV, M.Metal, { Transparency = 1, CanCollide = false, CanQuery = false })
	rotor.PrimaryPart = axle
	Build.Disc(axleCF * CFrame.Angles(math.rad(90), 0, 0), 1.2, 0.8, props(rotor, "Hub", Color3.fromRGB(60, 60, 58), M.Metal))
	local blades = 14
	local bladeProps = props(rotor, "Blade", Color3.fromRGB(150, 148, 140), M.Metal, { CanCollide = false, CanQuery = false })
	for i = 0, blades - 1 do
		local theta = i / blades * math.pi * 2
		local t = table.clone(bladeProps)
		t.Size = Vector3.new(0.95, 3.4, 0.06)
		t.CFrame = axleCF * CFrame.Angles(0, 0, theta) * CFrame.new(0, 2.9, 0) * CFrame.Angles(0, math.rad(28), 0)
		Build.Part(t :: any)
		local a = axleCF:PointToWorldSpace(Vector3.new(math.cos(theta) * 4.3, math.sin(theta) * 4.3, 0))
		local nextTheta = (i + 1) / blades * math.pi * 2
		local b = axleCF:PointToWorldSpace(Vector3.new(math.cos(nextTheta) * 4.3, math.sin(nextTheta) * 4.3, 0))
		Build.Rod(a, b, 0.12, props(rotor, "Rim", GALV, M.Metal, { CanCollide = false, CanQuery = false }))
	end
	Build.Animate(rotor, "Spin", 1.1)

	-- Stock tank the windmill pumps into.
	local tankBase = w(5.5, -0.3, 1)
	Build.Cylinder({ Name = "StockTank", Size = Vector3.new(6, 3.4, 6), Base = tankBase, Color = Color3.fromRGB(108, 110, 106), Material = M.CorrodedMetal, Parent = model })
	Build.Cylinder({ Name = "TankRim", Size = Vector3.new(6.3, 0.3, 6.3), Base = tankBase + Vector3.new(0, 3.3, 0), Color = Color3.fromRGB(90, 90, 88), Material = M.Metal, Parent = model })
	Build.Rod(w(0.2, 1.2, 0), w(2.6, 3.2, 0.8), 0.25, props(model, "Pipe", Color3.fromRGB(70, 60, 52), M.Metal))
end

-- Grain silo -----------------------------------------------------------------------------------

local function silo(parent: Instance, x: number, z: number)
	local model = Build.Model("Silo", parent)
	local radius = 6.5
	Build.Cylinder({ Name = "SiloBody", Size = Vector3.new(radius * 2, 40, radius * 2), Base = Vector3.new(x, -0.5, z), Color = Color3.fromRGB(152, 148, 140), Material = M.Concrete, Parent = model })
	for y = 5, 35, 6 do
		Build.Cylinder({ Name = "Hoop", Size = Vector3.new(radius * 2 + 0.3, 0.3, radius * 2 + 0.3), Base = Vector3.new(x, y, z), Color = Color3.fromRGB(70, 70, 72), Material = M.Metal, Parent = model })
	end
	Build.Ball(Vector3.new(x, 39.5, z), radius * 2, props(model, "Dome", Color3.fromRGB(118, 122, 126), M.CorrodedMetal))
	Build.Cylinder({ Name = "Vent", Size = Vector3.new(1.2, 1.4, 1.2), Base = Vector3.new(x, 45.6, z), Color = Color3.fromRGB(90, 92, 94), Material = M.Metal, Parent = model })
	-- Unloading chute down the side that faces the barn.
	box(model, "Chute", Vector3.new(1.8, 41, 1.8), CFrame.new(x - radius - 0.7, 20, z), Color3.fromRGB(126, 122, 116), M.Metal)
	Build.Strut(Vector3.new(x - radius - 0.7, 40.5, z), Vector3.new(x - 3, 43.6, z), 1.2, 1.2, props(model, "ChuteTop", Color3.fromRGB(126, 122, 116), M.Metal))
end

-- Tractor --------------------------------------------------------------------------------------

local function tractor(parent: Instance, base: CFrame)
	local model = Build.Model("Tractor", parent)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local paint = Color3.fromRGB(150, 52, 40)
	local tire = Color3.fromRGB(28, 28, 28)
	local rim = Color3.fromRGB(176, 170, 156)
	for _, side in { -1, 1 } do
		box(model, "RearTire", Vector3.new(1.5, 5.2, 5.2), at(side * 2.35, 2.6, 1.8), tire, M.Rubber, { Shape = Enum.PartType.Cylinder })
		box(model, "RearRim", Vector3.new(1.55, 2.8, 2.8), at(side * 2.35, 2.6, 1.8), rim, M.Metal, { Shape = Enum.PartType.Cylinder })
		box(model, "FrontTire", Vector3.new(0.8, 2.4, 2.4), at(side * 1.45, 1.2, -3.3), tire, M.Rubber, { Shape = Enum.PartType.Cylinder })
		box(model, "FrontRim", Vector3.new(0.85, 1.2, 1.2), at(side * 1.45, 1.2, -3.3), rim, M.Metal, { Shape = Enum.PartType.Cylinder })
		box(model, "Fender", Vector3.new(1.7, 0.2, 3.8), at(side * 2.35, 5.4, 1.8), paint, M.Metal)
		box(model, "FenderSide", Vector3.new(0.2, 1.8, 3.8), at(side * 1.55, 4.6, 1.8), paint, M.Metal)
		box(model, "Headlight", Vector3.new(0.4, 0.4, 0.2), at(side * 0.55, 3.25, -3.85), Color3.fromRGB(210, 205, 180), M.SmoothPlastic)
	end
	box(model, "Hood", Vector3.new(1.8, 1.8, 4.4), at(0, 2.7, -1.6), paint, M.Metal)
	box(model, "Engine", Vector3.new(1.4, 1.1, 3.6), at(0, 1.5, -1.6), Color3.fromRGB(50, 48, 46), M.Metal)
	box(model, "Grille", Vector3.new(1.6, 1.6, 0.2), at(0, 2.7, -3.82), Color3.fromRGB(46, 44, 42), M.DiamondPlate)
	box(model, "FrontAxle", Vector3.new(2.6, 0.4, 0.5), at(0, 1.2, -3.3), Color3.fromRGB(46, 44, 42), M.Metal)
	box(model, "Housing", Vector3.new(2.6, 2, 2.2), at(0, 2.4, 1.6), paint, M.Metal)
	box(model, "Platform", Vector3.new(2.8, 0.2, 2), at(0, 3.45, 2.2), Color3.fromRGB(46, 44, 42), M.DiamondPlate)
	box(model, "Seat", Vector3.new(1.2, 0.3, 1.1), at(0, 4.1, 2.3), Color3.fromRGB(30, 30, 30), M.Fabric)
	box(model, "SeatBack", Vector3.new(1.2, 1, 0.25), at(0, 4.7, 2.85), Color3.fromRGB(30, 30, 30), M.Fabric)
	box(model, "Hitch", Vector3.new(0.6, 0.4, 1), at(0, 1.6, 3.1), Color3.fromRGB(46, 44, 42), M.Metal)
	local dark = props(model, "Steering", Color3.fromRGB(30, 30, 30), M.Metal)
	Build.Rod(at(0, 3.5, 0.7).Position, at(0, 4.9, 1.2).Position, 0.15, dark)
	Build.Disc(at(0, 4.95, 1.25) * CFrame.Angles(math.rad(-25), 0, 0), 1.1, 0.12, dark)
	Build.Rod(at(0.55, 3.4, -2.6).Position, at(0.55, 5.9, -2.6).Position, 0.3, props(model, "Exhaust", Color3.fromRGB(36, 34, 32), M.CorrodedMetal))
end

-- Stone well -----------------------------------------------------------------------------------

local function well(parent: Instance, base: CFrame)
	local model = Build.Model("Well", parent)
	local p = base.Position
	Build.Cylinder({ Name = "WellWall", Size = Vector3.new(4.4, 2.6, 4.4), Base = p - Vector3.new(0, 0.3, 0), Color = Color3.fromRGB(118, 114, 106), Material = M.Cobblestone, Parent = model })
	Build.Cylinder({ Name = "WellHole", Size = Vector3.new(3.4, 0.05, 3.4), Base = p + Vector3.new(0, 2.3, 0), Color = Color3.fromRGB(8, 8, 8), Material = M.SmoothPlastic, Parent = model })
	local wood = props(model, "WellFrame", Color3.fromRGB(92, 74, 56), M.Wood)
	for _, side in { -1, 1 } do
		local foot = base:PointToWorldSpace(Vector3.new(side * 2, 0, 0))
		Build.Strut(foot - Vector3.new(0, 0.5, 0), foot + Vector3.new(0, 5.6, 0), 0.4, 0.4, wood)
	end
	local roof = props(model, "WellRoof", Color3.fromRGB(78, 66, 56), M.WoodPlanks)
	for _, side in { -1, 1 } do
		local t = table.clone(roof)
		t.Size = Vector3.new(5.4, 0.2, 2.7)
		t.CFrame = base * CFrame.new(0, 6.05, side * 1.05) * CFrame.Angles(side * math.rad(36), 0, 0)
		Build.Part(t :: any)
	end
	Build.Rod(base:PointToWorldSpace(Vector3.new(-2.3, 4.2, 0)), base:PointToWorldSpace(Vector3.new(2.3, 4.2, 0)), 0.35, wood)
	Build.Strut(base:PointToWorldSpace(Vector3.new(2.4, 4.2, 0)), base:PointToWorldSpace(Vector3.new(2.4, 3.5, 0.6)), 0.15, 0.15, wood) -- crank
	Build.Rod(base:PointToWorldSpace(Vector3.new(0, 4.05, 0)), base:PointToWorldSpace(Vector3.new(0, 3.4, 0)), 0.08, props(model, "Rope", Color3.fromRGB(150, 128, 96), M.Fabric, { CanQuery = false }))
	Build.Cylinder({ Name = "Bucket", Size = Vector3.new(0.8, 0.8, 0.8), Base = base:PointToWorldSpace(Vector3.new(0, 2.6, 0)), Color = Color3.fromRGB(110, 112, 110), Material = M.CorrodedMetal, Parent = model })
end

-- Clothesline (the sheets sway; you can see them from the guest room) -----------------------

local function clothesline(parent: Instance, x1: number, x2: number, z: number)
	local model = Build.Model("Clothesline", parent)
	local wood = props(model, "ClothesPost", Color3.fromRGB(150, 146, 136), M.Wood)
	local lineY = 6.7
	for _, x in { x1, x2 } do
		Build.Strut(Vector3.new(x, -0.5, z), Vector3.new(x, 7, z), 0.4, 0.4, wood)
		Build.Strut(Vector3.new(x, lineY, z - 1.3), Vector3.new(x, lineY, z + 1.3), 0.3, 0.3, wood)
	end
	local line = props(model, "Line", Color3.fromRGB(200, 200, 196), M.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false })
	for _, dz in { -0.7, 0.7 } do
		Build.Rod(Vector3.new(x1, lineY + 0.15, z + dz), Vector3.new(x2, lineY + 0.15, z + dz), 0.06, line)
	end
	local washing = {
		{ x = x1 + 6, dz = -0.7, w = 5.2, h = 4.4, colour = Color3.fromRGB(226, 224, 214), name = "Sheet" },
		{ x = x1 + 13.5, dz = -0.7, w = 4.4, h = 3.8, colour = Color3.fromRGB(168, 186, 204), name = "Sheet" },
		{ x = x1 + 9.5, dz = 0.7, w = 2.4, h = 2.8, colour = Color3.fromRGB(92, 106, 122), name = "Shirt" },
		{ x = x1 + 18.5, dz = 0.7, w = 2, h = 2.6, colour = Color3.fromRGB(150, 54, 48), name = "Towel" },
	}
	for _, item in washing do
		local hang = Build.Model("Washing", model)
		local top = CFrame.new(item.x, lineY + 0.1, z + item.dz)
		local pivot = box(hang, "Pivot", Vector3.one * 0.2, top, Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		hang.PrimaryPart = pivot
		box(hang, item.name, Vector3.new(item.w, item.h, 0.06), top * CFrame.new(0, -item.h / 2, 0), item.colour, M.Fabric, { CanCollide = false })
		Build.Animate(hang, "Sway", 1.2 + math.random() * 0.5, if item.w > 3 then 0.12 else 0.16)
	end
end

-- Hay bales and scarecrow --------------------------------------------------------------------

local function roundBale(parent: Instance, x: number, z: number, yaw: number)
	local cf = CFrame.new(x, 2.4, z) * CFrame.Angles(0, yaw, 0)
	box(parent, "RoundBale", Vector3.new(4.6, 5.2, 5.2), cf, Color3.fromRGB(176, 150, 88), M.Grass, { Shape = Enum.PartType.Cylinder })
	box(parent, "BaleCore", Vector3.new(4.7, 4.4, 4.4), cf, Color3.fromRGB(146, 120, 70), M.Grass, { Shape = Enum.PartType.Cylinder, CanQuery = false })
end

local function scarecrow(parent: Instance, base: CFrame)
	-- The imported mesh when there is one (it faces -Z, like this part-built one).
	if Meshes.Place("Scarecrow", parent, base) then
		return
	end
	local model = Build.Model("Scarecrow", parent)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local wood = props(model, "ScarecrowPost", Color3.fromRGB(96, 80, 62), M.Wood)
	Build.Strut(at(0, -1, 0).Position, at(0, 8.2, 0).Position, 0.35, 0.35, wood)
	Build.Strut(at(-2.8, 6.1, 0).Position, at(2.8, 6.1, 0).Position, 0.3, 0.3, wood)
	local burlap = Color3.fromRGB(176, 152, 108)
	local straw = Color3.fromRGB(206, 176, 96)
	local head = box(model, "Head", Vector3.one * 1.6, at(0, 7.7, 0), burlap, M.Fabric, { Shape = Enum.PartType.Ball })
	head.CastShadow = true
	for _, side in { -1, 1 } do
		box(model, "Eye", Vector3.new(0.22, 0.22, 0.05), at(side * 0.3, 7.9, -0.76), Color3.fromRGB(16, 14, 12))
		box(model, "Sleeve", Vector3.new(2.2, 0.75, 0.75), at(side * 2, 6.05, 0), Color3.fromRGB(124, 44, 38), M.Fabric)
		box(model, "Straw", Vector3.new(0.4, 0.6, 0.6), at(side * 3.25, 5.95, 0), straw, M.Grass)
		box(model, "Leg", Vector3.new(0.75, 2.6, 0.75), at(side * 0.45, 2.6, 0), Color3.fromRGB(60, 74, 98), M.Fabric)
		box(model, "Straw", Vector3.new(0.5, 0.4, 0.5), at(side * 0.45, 1.15, 0), straw, M.Grass)
	end
	box(model, "Mouth", Vector3.new(0.7, 0.06, 0.05), at(0, 7.35, -0.78), Color3.fromRGB(16, 14, 12))
	box(model, "Shirt", Vector3.new(2, 2.4, 0.9), at(0, 5, 0), Color3.fromRGB(124, 44, 38), M.Fabric)
	box(model, "Straw", Vector3.new(0.8, 0.3, 0.8), at(0, 6.9, 0), straw, M.Grass)
	local hat = at(0, 8.45, 0) * CFrame.Angles(0.12, 0, 0.1)
	local felt = props(model, "Hat", Color3.fromRGB(60, 48, 36), M.Fabric)
	Build.Disc(hat, 2.6, 0.12, felt)
	Build.Disc(hat * CFrame.new(0, 0.4, 0), 1.3, 0.8, felt)
end

-- Fences ---------------------------------------------------------------------------------------

-- Split-rail fence through a list of corner points. `gaps` are {from, to} distances along the
-- whole fence where it's left open.
local function railFence(parent: Instance, points: { Vector2 }, gaps: { { number } }?)
	local wood = props(parent, "Fence", WEATHERED, M.Wood)
	local rng = Random.new(#points * 17)
	-- Cut the fence into ~8-stud sections and work out which ones are left open.
	local sections: { Section } = {}
	local travelled = 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local len = (b - a).Magnitude
		local count = math.max(1, math.ceil(len / 8))
		for k = 0, count - 1 do
			local t1, t2 = k / count, (k + 1) / count
			local mid = travelled + len * (t1 + t2) / 2
			local open = false
			for _, g in gaps or {} do
				if mid > g[1] and mid < g[2] then
					open = true
				end
			end
			table.insert(sections, { A = a:Lerp(b, t1), B = a:Lerp(b, t2), Open = open })
		end
		travelled += len
	end
	local function post(p: Vector2)
		Build.Strut(Vector3.new(p.X, -0.5, p.Y), Vector3.new(p.X, 4.2, p.Y), 0.5, 0.5, wood)
	end
	for i, sec in sections do
		if not sec.Open then
			local before = sections[i - 1]
			if not before or before.Open then
				post(sec.A)
			end
			post(sec.B)
			for _, y in { 1.7, 3.3 } do
				local sag = rng:NextNumber(-0.15, 0.1)
				Build.Strut(Vector3.new(sec.A.X, y, sec.A.Y), Vector3.new(sec.B.X, y + sag, sec.B.Y), 0.25, 0.35, wood)
			end
		end
	end
end

Props.RailFence = railFence

-- Barbed-wire fence along a straight line, posts every ~9 studs.
local function wireFence(parent: Instance, a: Vector2, b: Vector2)
	local post = props(parent, "FencePost", Color3.fromRGB(56, 66, 52), M.Metal)
	local wire = props(parent, "BarbedWire", Color3.fromRGB(90, 88, 84), M.Metal, { CanCollide = false, CanQuery = false, CastShadow = false })
	local len = (b - a).Magnitude
	local count = math.ceil(len / 9)
	for k = 0, count do
		local p = a:Lerp(b, k / count)
		Build.Strut(Vector3.new(p.X, -0.6, p.Y), Vector3.new(p.X, 3.9, p.Y), 0.22, 0.22, post)
	end
	for _, y in { 2.1, 3.4 } do
		Build.Rod(Vector3.new(a.X, y, a.Y), Vector3.new(b.X, y, b.Y), 0.06, wire)
	end
end

-- Power lines ----------------------------------------------------------------------------------

-- A wire that sags between two points.
local function sagWire(parent: Instance, a: Vector3, b: Vector3, sag: number, segments: number)
	local wire = props(parent, "PowerLine", Color3.fromRGB(22, 22, 22), M.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false })
	local function point(t: number): Vector3
		return a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
	end
	for i = 0, segments - 1 do
		Build.Rod(point(i / segments), point((i + 1) / segments), 0.1, wire)
	end
end

-- A utility pole; returns the tops of its insulators (left, middle, right across the crossarm).
local function pole(parent: Instance, x: number, z: number, across: Vector3): { Vector3 }
	local ground = Terrain.Height(x, z)
	local wood = props(parent, "PowerPole", Color3.fromRGB(72, 60, 50), M.Wood)
	Build.Cylinder({ Name = "PowerPole", Size = Vector3.new(1, 27, 1), Base = Vector3.new(x, ground - 1, z), Color = wood.Color, Material = M.Wood, Parent = parent })
	local top = Vector3.new(x, ground + 23, z)
	Build.Strut(top - across * 3.2, top + across * 3.2, 0.4, 0.4, wood)
	local tips = {}
	for _, offset in { -2.6, 0.4, 2.6 } do
		local foot = top + across * offset + Vector3.new(0, 0.2, 0)
		Build.Cylinder({ Name = "Insulator", Size = Vector3.new(0.35, 0.6, 0.35), Base = foot, Color = Color3.fromRGB(150, 160, 150), Material = M.Glass, Parent = parent })
		table.insert(tips, foot + Vector3.new(0, 0.6, 0))
	end
	return tips
end

local function powerLines(parent: Instance)
	local folder = Build.Folder("PowerLines", parent)
	-- Along the county road, running off into the fog both ways.
	local roadZ = -148.8
	local across = Vector3.new(0, 0, 1)
	local previous: { Vector3 }? = nil
	local tap: { Vector3 } = {}
	for x = -196, 254, 50 do
		local tips = pole(folder, x, roadZ, across)
		if x == 4 then
			tap = tips
		end
		if previous then
			for i = 1, 3 do
				sagWire(folder, previous[i], tips[i], 1.4, 3)
			end
		end
		previous = tips
	end
	-- The tap line up the driveway side of the yard to the house.
	local function lineDir(a: Vector2, b: Vector2): Vector3
		local d = (b - a).Unit
		return Vector3.new(-d.Y, 0, d.X)
	end
	local p1 = Vector2.new(18, -96)
	local p2 = Vector2.new(36, -40)
	local tips1 = pole(folder, p1.X, p1.Y, lineDir(Vector2.new(4, roadZ), p1))
	local tips2 = pole(folder, p2.X, p2.Y, lineDir(p1, p2))
	sagWire(folder, tap[2], tips1[2], 1.6, 4)
	sagWire(folder, tips1[2], tips2[2], 1.6, 4)
	-- Transformer and the service drop to the house's meter.
	Build.Cylinder({ Name = "Transformer", Size = Vector3.new(1.6, 2.4, 1.6), Base = Vector3.new(p2.X + 1.1, 18.5, p2.Y), Color = Color3.fromRGB(120, 124, 126), Material = M.Metal, Parent = folder })
	sagWire(folder, tips2[2], Vector3.new(30.8, 11, -1.4), 1.2, 5)
end

-- Road, mailbox and signs ---------------------------------------------------------------------

local function textOn(part: BasePart, face: Enum.NormalId, text: string, colour: Color3, background: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 1
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = if background then 0 else 1
	label.BackgroundColor3 = background or Color3.new()
	label.Text = text
	label.TextColor3 = colour
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	gui.Parent = part
end

local function roadside(parent: Instance)
	local folder = Build.Folder("Roadside", parent)
	local z = Terrain.RoadZ
	-- Dashed centre line.
	for x = -250, 310, 12 do
		box(folder, "CentreLine", Vector3.new(6, 0.3, 0.35), CFrame.new(x, 0.05, z), Color3.fromRGB(196, 170, 70), M.SmoothPlastic, { CanCollide = false, CanQuery = false, CastShadow = false })
	end
	-- Mailbox at the end of the driveway.
	local mx, mz = -4.5, -151.5
	box(folder, "MailboxPost", Vector3.new(0.4, 4, 0.4), CFrame.new(mx, 1.6, mz), Color3.fromRGB(96, 80, 64), M.Wood)
	local mailbox = box(folder, "Mailbox", Vector3.new(1.2, 0.9, 2), CFrame.new(mx, 3.95, mz - 0.1), Color3.fromRGB(64, 66, 70), M.Metal)
	box(folder, "MailboxTop", Vector3.new(2, 1.2, 1.2), CFrame.new(mx, 4.4, mz - 0.1) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(64, 66, 70), M.Metal, { Shape = Enum.PartType.Cylinder })
	box(folder, "MailboxFlag", Vector3.new(0.08, 0.35, 0.6), CFrame.new(mx + 0.66, 4.5, mz + 0.3), Color3.fromRGB(180, 40, 34), M.Metal)
	textOn(mailbox, Enum.NormalId.Left, "WRENFIELD", Color3.fromRGB(230, 228, 220))
	-- Stuffed so full the door won't shut: a week of mail nobody's collected.
	box(folder, "MailboxDoor", Vector3.new(1.2, 0.9, 0.08), CFrame.new(mx, 3.6, mz - 1.25) * CFrame.Angles(math.rad(-70), 0, 0), Color3.fromRGB(64, 66, 70), M.Metal, { CanQuery = false })
	for i, c in { Color3.fromRGB(236, 232, 220), Color3.fromRGB(214, 200, 160), Color3.fromRGB(230, 226, 214) } do
		box(folder, "Mail", Vector3.new(0.9, 0.05, 0.7), CFrame.new(mx + (i - 2) * 0.12, 3.75 + i * 0.07, mz - 1.2) * CFrame.Angles(0, (i - 2) * 0.3, 0), c, M.SmoothPlastic, { CanQuery = false, CanCollide = false })
	end
	Props.Mailbox = mailbox
	-- Deer crossing sign along the road.
	local sx, sz = 40, -152.6
	box(folder, "SignPost", Vector3.new(0.25, 7.5, 0.25), CFrame.new(sx, 3.2, sz), Color3.fromRGB(150, 150, 150), M.Metal)
	box(folder, "DeerSign", Vector3.new(0.08, 2.6, 2.6), CFrame.new(sx - 0.1, 6.2, sz) * CFrame.Angles(math.rad(45), 0, 0), Color3.fromRGB(222, 186, 40), M.SmoothPlastic)
	local label = box(folder, "DeerSignText", Vector3.new(0.05, 1.2, 2.3), CFrame.new(sx - 0.16, 6.2, sz), Color3.new(), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false })
	textOn(label, Enum.NormalId.Left, "DEER\nCROSSING", Color3.fromRGB(20, 20, 20))
end

-- Driveway fence, pasture fence and the barbed wire along the road.
local function fences(parent: Instance)
	local folder = Build.Folder("Fences", parent)
	for _, x in { -17.5, -6.5 } do
		railFence(folder, { Vector2.new(x, -66), Vector2.new(x, -146) })
	end
	-- Pasture west of the driveway, with an open gateway on its north side.
	railFence(folder, { Vector2.new(-104, -72), Vector2.new(-38, -72), Vector2.new(-38, -148) }, { { 46, 54 } })
	wireFence(folder, Vector2.new(-108, -150.5), Vector2.new(-24, -150.5))
	wireFence(folder, Vector2.new(10, -150.5), Vector2.new(168, -150.5))
end

function Props.Build(parent: Instance)
	local farm = Build.Folder("FarmProps", parent)
	windmill(farm, CFrame.lookAt(Vector3.new(-6, 0, 66), Vector3.new(-14, 0, 20)))
	silo(farm, 112, 40)
	tractor(farm, CFrame.lookAt(Vector3.new(78, 0, 2), Vector3.new(68, 0, 0)))
	well(farm, CFrame.new(-58, 0, -6) * CFrame.Angles(0, math.rad(20), 0))
	clothesline(farm, -26, -4, 38)
	for _, b in { { -66, -96, 0.3 }, { -74, -104, 1.2 }, { -61, -118, 2.1 }, { -86, -90, 0.8 }, { -92, -126, 2.6 }, { -71, -136, 1.7 }, { -52, -130, 0.2 }, { -80, -116, 2.9 } } do
		roundBale(farm, b[1], b[2], b[3])
	end
	local s = Nature.ScarecrowSpot
	scarecrow(farm, CFrame.lookAt(Vector3.new(s.X, 0, s.Y), Vector3.new(40, 0, -20)))
	fences(parent)
	powerLines(parent)
	roadside(parent)
end

return Props
