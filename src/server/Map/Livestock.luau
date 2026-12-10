--!strict
-- The farm animals: cows and a calf in the pasture, pigs in the sty, sheep in the paddock,
-- Juniper the mare and Daisy the milk cow in their stalls, and hens in the run and the coop.
--
-- Each animal is built here once and never moved by the server. Every client animates its own
-- copy (client/Livestock): grazing, wandering its pen, turning to watch you, bolting from the
-- stalker. So the rigs are laid out for that:
--
--   Model "Cow" (PrimaryPart = Root)        tagged "Livestock"
--     Root   invisible anchored part on the ground under the body, facing the animal's way
--     Body, Head, LegFL, LegFR, LegBL, LegBR, Tail (hens: LegL, LegR)
--            invisible anchored joints; the client turns each about its own CFrame
--       ...  the visible pieces, unanchored and welded to their joint
--
-- Attributes on the model tell the client where it may go:
--   Species, Coat, Scale, Ground (floor height), PenMin/PenMax (Vector2 box for its feet),
--   Avoid ("x,z,r;x,z,r" circles to walk round), Shelter/ShelterDoor (where it goes at night),
--   Stabled (stays put in a stall), Flock + PopDoor/InsideMin/InsideMax/InsideGround (hens that
--   go into the coop when the story sets workspace.HensIn).
--
-- Nothing here collides or blocks a raycast, so the animals never get in the way of the
-- stalker's eyes or the player's interact ray.

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)

local Livestock = {}

local M = Enum.Material

export type Rig = {
	Model: Model,
	Root: Part,
	CF: CFrame,
	Scale: number,
	Joints: { [string]: Part },
}

export type HerdOptions = {
	PenMin: Vector2,
	PenMax: Vector2,
	Spots: { Vector2 },
	Avoid: { Vector3 }?, -- (x, z, radius)
	Shelter: Vector2?,
	ShelterDoor: Vector2?,
	Coats: { string },
}

export type FlockOptions = {
	PenMin: Vector2,
	PenMax: Vector2,
	Ground: number,
	Home: Vector3?, -- the foot of the ramp up to the pop door
	Inside: { Min: Vector2, Max: Vector2, Ground: number }?,
	Coats: { string },
}

-- How fast each animal walks, in studs per second, before Scale.
local WALK = { Cow = 2.2, Horse = 2.4, Pig = 2.0, Sheep = 2.4, Hen = 1.5 }

-- Building blocks -------------------------------------------------------------------------------

local function newRig(parent: Instance, name: string, species: string, cf: CFrame, scale: number): Rig
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 0.2, 1) * scale
	root.CFrame = cf
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Species", species)
	model:SetAttribute("Scale", scale)
	model:SetAttribute("Speed", (WALK :: any)[species] * math.max(scale, 0.7))
	model.Parent = parent
	return { Model = model, Root = root, CF = cf, Scale = scale, Joints = {} }
end

-- An invisible pivot at `at` (rig space, before scaling) that the client rotates.
local function joint(rig: Rig, name: string, at: Vector3): Part
	local j = Instance.new("Part")
	j.Name = name
	j.Size = Vector3.one * 0.2
	j.CFrame = rig.CF * CFrame.new(at * rig.Scale)
	j.Anchored = true
	j.CanCollide = false
	j.CanQuery = false
	j.CanTouch = false
	j.Transparency = 1
	j.Parent = rig.Model
	rig.Joints[name] = j
	return j
end

local function place(rig: Rig, at: CFrame): CFrame
	return rig.CF * CFrame.new(at.Position * rig.Scale) * at.Rotation
end

local function attach(rig: Rig, j: Part, part: BasePart, colour: Color3, material: Enum.Material?)
	part.Color = colour
	part.Material = material or M.SmoothPlastic
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = part.Size.Magnitude > 0.8 * rig.Scale
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = j
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = j
	weld.Part1 = part
	weld.Parent = part
end

-- A smooth ellipsoid of `size` (rig space) at `at`, welded to joint `j`.
local function blob(rig: Rig, j: Part, name: string, size: Vector3, at: CFrame, colour: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size * rig.Scale
	part.CFrame = place(rig, at)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	attach(rig, j, part, colour, material)
	return part
end

-- A round limb from `a` to `b` (rig space), welded to joint `j`.
local function limb(rig: Rig, j: Part, name: string, a: Vector3, b: Vector3, diameter: number, colour: Color3, material: Enum.Material?): Part
	local s = rig.Scale
	local wa, wb = rig.CF * (a * s), rig.CF * (b * s)
	local delta = wb - wa
	local mid = (wa + wb) / 2
	local cf = if math.abs(delta.Unit.Y) > 0.999
		then CFrame.new(mid) * rig.CF.Rotation * CFrame.Angles(0, 0, math.rad(90))
		else CFrame.lookAt(mid, wb) * CFrame.Angles(0, math.rad(90), 0)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(delta.Magnitude, diameter * s, diameter * s)
	part.CFrame = cf
	attach(rig, j, part, colour, material)
	return part
end

local function eyes(rig: Rig, head: Part, x: number, y: number, z: number, d: number)
	for _, side in { -1, 1 } do
		blob(rig, head, "Eye", Vector3.one * d, CFrame.new(side * x, y, z), Color3.fromRGB(14, 12, 12), M.Glass)
	end
end

-- Pitch (nose up for positive degrees) and roll helpers for rig-space CFrames.
local function at(x: number, y: number, z: number, pitch: number?, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(pitch or 0), 0, math.rad(roll or 0))
end

local function finish(rig: Rig): Model
	-- So a client can tell when the whole rig has arrived.
	local count = 0
	for _ in rig.Joints do
		count += 1
	end
	rig.Model:SetAttribute("JointCount", count)
	CollectionService:AddTag(rig.Model, "Livestock")
	return rig.Model
end

-- Cows ------------------------------------------------------------------------------------------

type CowCoat = { Body: Color3, Face: Color3, Muzzle: Color3, Legs: Color3, Patches: Color3?, Belly: Color3?, Horns: boolean, Udder: boolean, Scale: number? }

local COW: { [string]: CowCoat } = {
	Hereford = { Body = Color3.fromRGB(122, 58, 34), Face = Color3.fromRGB(232, 226, 214), Muzzle = Color3.fromRGB(206, 160, 150), Legs = Color3.fromRGB(122, 58, 34), Belly = Color3.fromRGB(226, 220, 206), Horns = true, Udder = true },
	Angus = { Body = Color3.fromRGB(30, 28, 28), Face = Color3.fromRGB(30, 28, 28), Muzzle = Color3.fromRGB(52, 48, 48), Legs = Color3.fromRGB(30, 28, 28), Horns = false, Udder = true },
	Holstein = { Body = Color3.fromRGB(232, 230, 224), Face = Color3.fromRGB(28, 26, 26), Muzzle = Color3.fromRGB(214, 170, 164), Legs = Color3.fromRGB(226, 224, 218), Patches = Color3.fromRGB(26, 24, 24), Horns = false, Udder = true, Scale = 0.9 },
	Calf = { Body = Color3.fromRGB(150, 98, 58), Face = Color3.fromRGB(230, 224, 210), Muzzle = Color3.fromRGB(206, 160, 150), Legs = Color3.fromRGB(150, 98, 58), Horns = false, Udder = false, Scale = 0.62 },
}

local function cow(parent: Instance, name: string, cf: CFrame, coatName: string): Model
	local coat = COW[coatName] or COW.Hereford
	local scale = coat.Scale or 1
	local rig = newRig(parent, name, "Cow", cf, scale)
	rig.Model:SetAttribute("Coat", coatName)

	local body = joint(rig, "Body", Vector3.new(0, 3.0, 0))
	blob(rig, body, "Barrel", Vector3.new(2.7, 2.6, 6.4), at(0, 3.05, 0), coat.Body, M.Fabric)
	blob(rig, body, "Withers", Vector3.new(2.3, 1.2, 2.4), at(0, 3.85, -1.9), coat.Body, M.Fabric)
	blob(rig, body, "Rump", Vector3.new(2.6, 2.3, 2.6), at(0, 3.3, 2.2), coat.Body, M.Fabric)
	for _, side in { -1, 1 } do
		blob(rig, body, "HipBone", Vector3.new(0.7, 0.6, 0.9), at(side * 0.95, 4.05, 2.3), coat.Body, M.Fabric)
	end
	if coat.Belly then
		blob(rig, body, "Belly", Vector3.new(2.5, 1.6, 4.2), at(0, 2.35, -0.3), coat.Belly, M.Fabric)
		blob(rig, body, "Brisket", Vector3.new(1.6, 1.6, 1.4), at(0, 2.6, -3.0), coat.Belly, M.Fabric)
	end
	if coat.Patches then
		-- Black patches: blobs a touch wider than the barrel, so only their edges show through.
		for _, p in { { 0.1, 3.4, -1.4, 1.9, 2.0 }, { -0.1, 3.2, 1.6, 1.6, 2.3 }, { 0.2, 2.6, 0.2, 1.4, 1.5 }, { 0, 3.7, 2.6, 1.2, 1.4 } } do
			blob(rig, body, "Patch", Vector3.new(2.76, p[4], p[5]), at(p[1], p[2], p[3]), coat.Patches, M.Fabric)
		end
	end
	if coat.Udder then
		blob(rig, body, "Udder", Vector3.new(1.2, 0.85, 1.3), at(0, 1.85, 1.6), Color3.fromRGB(214, 160, 156), M.SmoothPlastic)
	end

	local head = joint(rig, "Head", Vector3.new(0, 3.6, -3.0))
	blob(rig, head, "Neck", Vector3.new(1.7, 1.9, 2.2), at(0, 3.55, -3.5, -10), coat.Body, M.Fabric)
	blob(rig, head, "Skull", Vector3.new(1.35, 1.45, 2.2), at(0, 3.45, -4.6, -28), coat.Face, M.Fabric)
	blob(rig, head, "Muzzle", Vector3.new(1.15, 0.95, 0.9), at(0, 2.95, -5.45, -28), coat.Muzzle, M.SmoothPlastic)
	if coatName == "Holstein" then
		blob(rig, head, "Blaze", Vector3.new(0.45, 1.3, 1.9), at(0, 3.6, -4.75, -28), Color3.fromRGB(232, 230, 224), M.Fabric)
	end
	for _, side in { -1, 1 } do
		blob(rig, head, "Ear", Vector3.new(0.95, 0.28, 0.5), at(side * 0.9, 3.95, -4.15, 0, side * -12), coat.Body, M.Fabric)
		if coat.Horns then
			blob(rig, head, "Horn", Vector3.new(0.7, 0.2, 0.22), at(side * 0.62, 4.2, -4.25, 0, side * 20), Color3.fromRGB(222, 210, 180))
		end
	end
	eyes(rig, head, 0.6, 3.7, -4.85, 0.22)

	for _, leg in { { "LegFL", -0.8, -2.2 }, { "LegFR", 0.8, -2.2 }, { "LegBL", -0.8, 2.3 }, { "LegBR", 0.8, 2.3 } } do
		local x, z = leg[2] :: number, leg[3] :: number
		local j = joint(rig, leg[1] :: string, Vector3.new(x, 2.7, z))
		blob(rig, j, "Thigh", Vector3.new(0.85, 1.6, 1.2), at(x, 2.35, z), coat.Body, M.Fabric)
		limb(rig, j, "Shin", Vector3.new(x, 2.1, z), Vector3.new(x, 0.35, z), 0.55, coat.Legs, M.Fabric)
		limb(rig, j, "Hoof", Vector3.new(x, 0.4, z), Vector3.new(x, 0, z), 0.62, Color3.fromRGB(40, 34, 30))
	end

	local tail = joint(rig, "Tail", Vector3.new(0, 3.9, 3.2))
	limb(rig, tail, "TailRope", Vector3.new(0, 3.9, 3.25), Vector3.new(0, 1.6, 3.45), 0.18, coat.Body, M.Fabric)
	blob(rig, tail, "TailTuft", Vector3.new(0.38, 0.75, 0.38), at(0, 1.4, 3.46), if coat.Belly then coat.Belly else coat.Body, M.Fabric)
	return finish(rig)
end

-- Horse -----------------------------------------------------------------------------------------

local function horse(parent: Instance, name: string, cf: CFrame, _coat: string): Model
	local rig = newRig(parent, name, "Horse", cf, 1)
	rig.Model:SetAttribute("Coat", "Bay")
	local coat = Color3.fromRGB(108, 62, 34)
	local dark = Color3.fromRGB(28, 22, 20)

	local body = joint(rig, "Body", Vector3.new(0, 4.6, 0))
	blob(rig, body, "Barrel", Vector3.new(2.4, 2.6, 6.2), at(0, 4.6, 0), coat, M.Fabric)
	blob(rig, body, "Chest", Vector3.new(2.3, 2.6, 2.4), at(0, 4.6, -2.4), coat, M.Fabric)
	blob(rig, body, "Rump", Vector3.new(2.5, 2.5, 2.7), at(0, 4.85, 2.3), coat, M.Fabric)
	-- An old mare: the spine shows a little.
	blob(rig, body, "Withers", Vector3.new(1.2, 0.9, 1.6), at(0, 5.85, -2.0), coat, M.Fabric)

	local head = joint(rig, "Head", Vector3.new(0, 5.3, -2.9))
	blob(rig, head, "Neck", Vector3.new(1.3, 3.4, 1.8), at(0, 6.3, -3.55, -38), coat, M.Fabric)
	blob(rig, head, "Mane", Vector3.new(0.34, 3.3, 0.6), at(0, 6.75, -3.15, -38), dark, M.Fabric)
	blob(rig, head, "Skull", Vector3.new(1.0, 1.1, 2.7), at(0, 7.05, -5.0, -52), coat, M.Fabric)
	blob(rig, head, "Muzzle", Vector3.new(0.85, 0.8, 1.0), at(0, 6.3, -5.65, -52), Color3.fromRGB(46, 34, 30), M.SmoothPlastic)
	blob(rig, head, "Blaze", Vector3.new(0.3, 0.35, 2.2), at(0, 7.3, -5.0, -52), Color3.fromRGB(226, 220, 208), M.Fabric)
	blob(rig, head, "Forelock", Vector3.new(0.4, 0.5, 0.5), at(0, 7.95, -4.55, -20), dark, M.Fabric)
	for _, side in { -1, 1 } do
		blob(rig, head, "Ear", Vector3.new(0.25, 0.65, 0.28), at(side * 0.3, 8.15, -4.35, 8, side * -10), coat, M.Fabric)
	end
	eyes(rig, head, 0.48, 7.45, -4.95, 0.2)

	for _, leg in { { "LegFL", -0.6, -2.4 }, { "LegFR", 0.6, -2.4 }, { "LegBL", -0.62, 2.5 }, { "LegBR", 0.62, 2.5 } } do
		local x, z = leg[2] :: number, leg[3] :: number
		local j = joint(rig, leg[1] :: string, Vector3.new(x, 3.8, z))
		blob(rig, j, "Thigh", Vector3.new(0.85, 1.8, 1.25), at(x, 3.4, z), coat, M.Fabric)
		limb(rig, j, "Forearm", Vector3.new(x, 3.0, z), Vector3.new(x, 1.6, z), 0.45, coat, M.Fabric)
		limb(rig, j, "Cannon", Vector3.new(x, 1.7, z), Vector3.new(x, 0.45, z), 0.36, dark, M.Fabric)
		limb(rig, j, "Hoof", Vector3.new(x, 0.5, z), Vector3.new(x, 0, z), 0.5, Color3.fromRGB(52, 46, 42))
	end

	local tail = joint(rig, "Tail", Vector3.new(0, 5.3, 3.45))
	blob(rig, tail, "Tail", Vector3.new(0.55, 3.1, 0.7), at(0, 3.95, 3.85, 10), dark, M.Fabric)
	return finish(rig)
end

-- Pigs ------------------------------------------------------------------------------------------

local function pig(parent: Instance, name: string, cf: CFrame, coatName: string): Model
	local rig = newRig(parent, name, "Pig", cf, 1)
	rig.Model:SetAttribute("Coat", coatName)
	local skin = Color3.fromRGB(222, 168, 156)
	local snout = Color3.fromRGB(206, 140, 130)

	local body = joint(rig, "Body", Vector3.new(0, 1.35, 0))
	blob(rig, body, "Barrel", Vector3.new(2.0, 1.9, 4.0), at(0, 1.4, 0), skin, M.SmoothPlastic)
	blob(rig, body, "Belly", Vector3.new(1.8, 1.2, 3.0), at(0, 1.0, 0), skin, M.SmoothPlastic)
	if coatName == "Spotted" then
		for _, p in { { 0.2, 1.75, -0.6, 1.2, 1.3 }, { -0.1, 1.6, 1.1, 1.0, 1.4 } } do
			blob(rig, body, "Spot", Vector3.new(2.05, p[4], p[5]), at(p[1], p[2], p[3]), Color3.fromRGB(44, 38, 38), M.SmoothPlastic)
		end
	end
	-- Mud up to the knees.
	blob(rig, body, "Mud", Vector3.new(1.9, 0.7, 3.4), at(0, 0.62, 0.1), Color3.fromRGB(84, 66, 48), M.Mud)

	local head = joint(rig, "Head", Vector3.new(0, 1.5, -1.8))
	blob(rig, head, "Skull", Vector3.new(1.5, 1.35, 1.55), at(0, 1.45, -2.2, -8), skin, M.SmoothPlastic)
	limb(rig, head, "Snout", Vector3.new(0, 1.2, -2.85), Vector3.new(0, 1.15, -3.2), 0.72, snout)
	for _, side in { -1, 1 } do
		blob(rig, head, "Nostril", Vector3.new(0.12, 0.16, 0.06), at(side * 0.15, 1.16, -3.2), Color3.fromRGB(70, 40, 40))
		blob(rig, head, "Ear", Vector3.new(0.55, 0.12, 0.62), at(side * 0.45, 2.05, -2.35, -35, side * -18), skin, M.SmoothPlastic)
	end
	eyes(rig, head, 0.42, 1.7, -2.75, 0.14)

	for _, leg in { { "LegFL", -0.55, -1.2 }, { "LegFR", 0.55, -1.2 }, { "LegBL", -0.55, 1.2 }, { "LegBR", 0.55, 1.2 } } do
		local x, z = leg[2] :: number, leg[3] :: number
		local j = joint(rig, leg[1] :: string, Vector3.new(x, 0.9, z))
		limb(rig, j, "Leg", Vector3.new(x, 1.0, z), Vector3.new(x, 0.15, z), 0.44, skin)
		limb(rig, j, "Trotter", Vector3.new(x, 0.2, z), Vector3.new(x, 0, z), 0.42, Color3.fromRGB(70, 54, 44))
	end

	local tail = joint(rig, "Tail", Vector3.new(0, 1.75, 2.0))
	for i, p in { { 0, 1.8, 2.05 }, { 0.1, 1.92, 2.12 }, { 0, 2.0, 2.18 }, { -0.1, 1.92, 2.2 } } do
		blob(rig, tail, "Curl" .. i, Vector3.one * 0.16, at(p[1], p[2], p[3]), skin)
	end
	return finish(rig)
end

-- Sheep -----------------------------------------------------------------------------------------

local function sheep(parent: Instance, name: string, cf: CFrame, coatName: string): Model
	local rig = newRig(parent, name, "Sheep", cf, 1)
	rig.Model:SetAttribute("Coat", coatName)
	local wool = if coatName == "Grey" then Color3.fromRGB(150, 146, 138) else Color3.fromRGB(218, 210, 192)
	local face = Color3.fromRGB(36, 32, 30)
	local rng = Random.new(#name * 97 + math.floor(cf.Position.X * 3))

	local body = joint(rig, "Body", Vector3.new(0, 1.8, 0))
	blob(rig, body, "Fleece", Vector3.new(2.2, 1.9, 3.3), at(0, 1.85, 0), wool, M.Fabric)
	-- Lumps in the fleece.
	for _ = 1, 9 do
		local x = rng:NextNumber(-0.75, 0.75)
		local z = rng:NextNumber(-1.2, 1.2)
		local y = 1.9 + math.sqrt(math.max(0, 1 - (x / 1.1) ^ 2 - (z / 1.65) ^ 2)) * 0.75
		blob(rig, body, "Tuft", Vector3.one * rng:NextNumber(0.8, 1.1), at(x, y, z), wool, M.Fabric)
	end

	local head = joint(rig, "Head", Vector3.new(0, 2.15, -1.45))
	blob(rig, head, "Skull", Vector3.new(0.8, 0.95, 1.25), at(0, 2.3, -2.0, -32), face, M.Fabric)
	blob(rig, head, "WoolCap", Vector3.new(0.95, 0.75, 0.9), at(0, 2.72, -1.75), wool, M.Fabric)
	for _, side in { -1, 1 } do
		blob(rig, head, "Ear", Vector3.new(0.62, 0.16, 0.26), at(side * 0.52, 2.55, -1.9, 0, side * -15), face, M.Fabric)
	end
	eyes(rig, head, 0.33, 2.5, -2.2, 0.13)

	for _, leg in { { "LegFL", -0.55, -1.0 }, { "LegFR", 0.55, -1.0 }, { "LegBL", -0.55, 1.0 }, { "LegBR", 0.55, 1.0 } } do
		local x, z = leg[2] :: number, leg[3] :: number
		local j = joint(rig, leg[1] :: string, Vector3.new(x, 1.15, z))
		limb(rig, j, "Leg", Vector3.new(x, 1.25, z), Vector3.new(x, 0, z), 0.24, face, M.Fabric)
	end

	local tail = joint(rig, "Tail", Vector3.new(0, 2.0, 1.65))
	blob(rig, tail, "Tail", Vector3.new(0.5, 0.75, 0.42), at(0, 1.7, 1.78), wool, M.Fabric)
	return finish(rig)
end

-- Hens ------------------------------------------------------------------------------------------

local HEN: { [string]: { Body: Color3, Wing: Color3 } } = {
	Red = { Body = Color3.fromRGB(146, 72, 38), Wing = Color3.fromRGB(118, 54, 30) },
	White = { Body = Color3.fromRGB(236, 232, 222), Wing = Color3.fromRGB(214, 208, 196) },
	Speckled = { Body = Color3.fromRGB(104, 98, 90), Wing = Color3.fromRGB(196, 190, 180) },
	Black = { Body = Color3.fromRGB(34, 32, 36), Wing = Color3.fromRGB(46, 50, 56) },
}

local function hen(parent: Instance, name: string, cf: CFrame, coatName: string): Model
	local coat = HEN[coatName] or HEN.Red
	local rig = newRig(parent, name, "Hen", cf, 1)
	rig.Model:SetAttribute("Coat", coatName)
	local red = Color3.fromRGB(196, 36, 30)
	local yellow = Color3.fromRGB(222, 170, 60)

	local body = joint(rig, "Body", Vector3.new(0, 0.75, 0))
	blob(rig, body, "Body", Vector3.new(0.72, 0.75, 1.0), at(0, 0.78, 0.05, 12), coat.Body, M.Fabric)
	blob(rig, body, "Breast", Vector3.new(0.6, 0.6, 0.55), at(0, 0.85, -0.3), coat.Body, M.Fabric)
	for _, side in { -1, 1 } do
		blob(rig, body, "Wing", Vector3.new(0.14, 0.5, 0.75), at(side * 0.34, 0.85, 0.08, 10), coat.Wing, M.Fabric)
	end

	local head = joint(rig, "Head", Vector3.new(0, 1.0, -0.35))
	blob(rig, head, "Neck", Vector3.new(0.34, 0.5, 0.36), at(0, 1.08, -0.4, -10), coat.Body, M.Fabric)
	blob(rig, head, "Skull", Vector3.new(0.36, 0.38, 0.42), at(0, 1.28, -0.48), coat.Body, M.Fabric)
	blob(rig, head, "Comb", Vector3.new(0.07, 0.22, 0.32), at(0, 1.5, -0.47), red)
	blob(rig, head, "Wattle", Vector3.new(0.07, 0.16, 0.1), at(0, 1.1, -0.66), red)
	blob(rig, head, "Beak", Vector3.new(0.09, 0.08, 0.2), at(0, 1.24, -0.72, -12), yellow)
	eyes(rig, head, 0.15, 1.33, -0.6, 0.06)

	local tail = joint(rig, "Tail", Vector3.new(0, 0.95, 0.45))
	blob(rig, tail, "TailFeathers", Vector3.new(0.12, 0.62, 0.42), at(0, 1.15, 0.58, 30), coat.Wing, M.Fabric)

	for _, leg in { { "LegL", -0.14 }, { "LegR", 0.14 } } do
		local x = leg[2] :: number
		local j = joint(rig, leg[1] :: string, Vector3.new(x, 0.48, 0.05))
		limb(rig, j, "Shank", Vector3.new(x, 0.5, 0.05), Vector3.new(x, 0.03, 0.05), 0.07, yellow)
		blob(rig, j, "Foot", Vector3.new(0.16, 0.04, 0.24), at(x, 0.02, 0), yellow)
	end
	return finish(rig)
end

local BUILDERS: { [string]: (Instance, string, CFrame, string) -> Model } = {
	Cow = cow,
	Horse = horse,
	Pig = pig,
	Sheep = sheep,
	Hen = hen,
}

-- Placing them ----------------------------------------------------------------------------------

local function encodeAvoid(list: { Vector3 }?): string
	local parts = {}
	for _, c in list or {} do
		table.insert(parts, string.format("%.2f,%.2f,%.2f", c.X, c.Y, c.Z))
	end
	return table.concat(parts, ";")
end

-- A pen full of one kind of animal, one per entry in opts.Coats.
function Livestock.Herd(parent: Instance, species: string, opts: HerdOptions): { Model }
	local folder = Build.Folder(species .. "Herd", parent)
	local rng = Random.new(#species * 131)
	local build = BUILDERS[species]
	local made = {}
	for i, coat in opts.Coats do
		local spot = opts.Spots[(i - 1) % #opts.Spots + 1]
		local yaw = rng:NextNumber(0, math.pi * 2)
		local cf = CFrame.new(spot.X, 0, spot.Y) * CFrame.Angles(0, yaw, 0)
		local model = build(folder, species, cf, coat)
		model:SetAttribute("Ground", 0)
		model:SetAttribute("PenMin", opts.PenMin)
		model:SetAttribute("PenMax", opts.PenMax)
		model:SetAttribute("Avoid", encodeAvoid(opts.Avoid))
		if opts.Shelter then
			model:SetAttribute("Shelter", opts.Shelter)
			model:SetAttribute("ShelterDoor", opts.ShelterDoor or opts.Shelter)
		end
		table.insert(made, model)
	end
	return made
end

-- One animal shut in a stall, facing the stall's gate (+Z), or `yaw` degrees off it.
function Livestock.Stabled(parent: Instance, species: string, name: string, spot: Vector3, coat: string, yaw: number?): Model
	local a = math.rad(yaw or 0)
	local cf = CFrame.lookAt(spot, spot + Vector3.new(math.sin(a), 0, math.cos(a)))
	local model = BUILDERS[species](parent, name, cf, coat)
	model:SetAttribute("Ground", spot.Y)
	model:SetAttribute("Stabled", true)
	model:SetAttribute("Home", spot)
	return model
end

-- Hens, which keep together and peck about. With opts.Home and opts.Inside they go up the
-- ramp and into the coop when workspace.HensIn is set.
function Livestock.Flock(parent: Instance, opts: FlockOptions): { Model }
	local folder = Build.Folder("Hens", parent)
	local rng = Random.new(math.floor(opts.PenMin.X * 10))
	local made = {}
	for _, coat in opts.Coats do
		local x = rng:NextNumber(opts.PenMin.X, opts.PenMax.X)
		local z = rng:NextNumber(opts.PenMin.Y, opts.PenMax.Y)
		local cf = CFrame.new(x, opts.Ground, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		local model = hen(folder, "Hen", cf, coat)
		model:SetAttribute("Ground", opts.Ground)
		model:SetAttribute("PenMin", opts.PenMin)
		model:SetAttribute("PenMax", opts.PenMax)
		model:SetAttribute("Flock", true)
		if opts.Home and opts.Inside then
			model:SetAttribute("PopDoor", opts.Home)
			model:SetAttribute("InsideMin", opts.Inside.Min)
			model:SetAttribute("InsideMax", opts.Inside.Max)
			model:SetAttribute("InsideGround", opts.Inside.Ground)
		end
		table.insert(made, model)
	end
	return made
end

return Livestock
