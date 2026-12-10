--!strict
-- The imported 3D models: trees, bushes, rocks, pumpkins, corn and the scarecrow, made by
-- tools/assetgen and imported into the place as one Model called "WrenfieldMeshes"
-- (see assets/README.md).
--
-- Every scenery builder asks Meshes.Has() first and falls back to its part-built version
-- when the meshes aren't in the place, so the game looks rougher without them but plays
-- exactly the same.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Build = require(script.Parent.Build)
local Manifest = require(script.Parent.MeshManifest)

local Meshes = {}

local library: { [string]: MeshPart } = {}
local byKind: { [string]: { string } } = {}
local loaded = false

-- Is the imported part the same shape as the generated mesh, at any uniform scale?
-- An import with the wrong "up" axis swaps two of the sizes and fails this.
local function sameShape(part: MeshPart, size: Vector3): boolean
	local r = part.Size / size
	local mean = (r.X + r.Y + r.Z) / 3
	if mean <= 0 then
		return false
	end
	local spread = math.max(math.abs(r.X - mean), math.abs(r.Y - mean), math.abs(r.Z - mean))
	return spread / mean < 0.08
end

local function findLibrary(): Instance?
	for _, container in { ServerStorage, workspace, ReplicatedStorage } :: { Instance } do
		local found = container:FindFirstChild(Manifest.Library)
		if found then
			return found
		end
	end
	return nil
end

-- Finds the imported meshes. Call once, before building the scenery.
function Meshes.Load()
	if loaded then
		return
	end
	loaded = true
	local source = findLibrary()
	if not source then
		print("[Meshes] WrenfieldMeshes isn't in the place; using the part-built scenery. See assets/README.md.")
		return
	end
	-- Keep the originals out of sight (Studio's importer drops them in the Workspace).
	source.Parent = ServerStorage

	local wrongShape = {}
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			-- The importer names parts after the objects in the file; some versions wrap each
			-- part in a Model of that name instead.
			local name = d.Name
			local parent = d.Parent
			if not Manifest.Meshes[name] and parent and Manifest.Meshes[parent.Name] then
				name = parent.Name
			end
			local entry = Manifest.Meshes[name]
			if entry and not library[name] then
				if sameShape(d, entry.Size) then
					library[name] = d
					byKind[entry.Kind] = byKind[entry.Kind] or {}
					table.insert(byKind[entry.Kind], name)
				else
					table.insert(wrongShape, name)
				end
			end
		end
	end
	for _, list in byKind do
		table.sort(list)
	end

	local missing = {}
	for name in Manifest.Meshes do
		if not library[name] and not table.find(wrongShape, name) then
			table.insert(missing, name)
		end
	end
	if #wrongShape > 0 then
		warn(
			"[Meshes] These imported meshes have the wrong proportions (probably imported with the wrong up axis), so the part-built versions are used instead: "
				.. table.concat(wrongShape, ", ")
		)
	end
	if #missing > 0 then
		warn("[Meshes] Not found in WrenfieldMeshes, using the part-built versions: " .. table.concat(missing, ", "))
	end
end

function Meshes.Has(name: string): boolean
	return library[name] ~= nil
end

-- Names of the imported meshes of one kind ("Pine", "Rock", ...), or an empty list.
function Meshes.Variants(kind: string): { string }
	return byKind[kind] or {}
end

-- A random imported mesh of one kind, or nil.
function Meshes.Pick(kind: string, rng: Random): string?
	local list = byKind[kind]
	if not list or #list == 0 then
		return nil
	end
	return list[rng:NextInteger(1, #list)]
end

export type PlaceOptions = {
	Scale: number?,
	Shadow: boolean?, -- default true
	Collide: boolean?, -- add the manifest's invisible colliders (default true)
	Name: string?,
}

-- Puts a copy of mesh `name` into `parent` with its anchor (the foot of the trunk, the bottom
-- of the pumpkin, ...) at `at`. Returns the Model and its MeshPart, or nil if the mesh isn't
-- imported.
function Meshes.Place(name: string, parent: Instance, at: CFrame, options: PlaceOptions?): (Model?, MeshPart?)
	local source = library[name]
	local entry = Manifest.Meshes[name]
	if not source or not entry then
		return nil, nil
	end
	local o: PlaceOptions = options or {}
	local s = o.Scale or 1
	local model = Instance.new("Model")
	model.Name = o.Name or name

	local part = source:Clone()
	part.Name = "Mesh"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = o.Shadow ~= false
	part.Material = entry.Material
	part.Size = entry.Size * s
	part.CFrame = at * CFrame.new(-entry.Anchor * s)
	part.Parent = model
	model.PrimaryPart = part

	if o.Collide ~= false then
		for _, c in entry.Colliders do
			local centre = at:PointToWorldSpace(c.Offset * s)
			local size = c.Size * s
			local collider = if c.Shape == "Cylinder"
				then Build.Part({
					Name = "Collider",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(size.Y, size.X, size.Z),
					CFrame = (at.Rotation + centre) * CFrame.Angles(0, 0, math.rad(90)),
					Transparency = 1,
					CastShadow = false,
					Parent = model,
				})
				else Build.Part({
					Name = "Collider",
					Size = size,
					CFrame = at.Rotation + centre,
					Transparency = 1,
					CastShadow = false,
					Parent = model,
				})
			collider.CanTouch = false
		end
	end

	model.Parent = parent
	return model, part
end

return Meshes
