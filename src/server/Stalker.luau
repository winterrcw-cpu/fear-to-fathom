--!strict
-- The man. A plain R15 NPC that walks a waypoint graph, opens doors, looks for the player
-- and chases them when he sees them.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Doors = require(script.Parent.Doors)
local Audio = require(script.Parent.Audio)

local ANIMS = {
	Idle = "rbxassetid://507766388",
	Walk = "rbxassetid://507777826",
	Run = "rbxassetid://507767714",
}

export type Graph = { Nodes: { [string]: Vector3 }, Links: { [string]: { string } } }

local Stalker = {}
Stalker.__index = Stalker

export type Stalker = typeof(setmetatable(
	{} :: {
		Model: Model,
		Humanoid: Humanoid,
		Root: BasePart,
		Head: BasePart,
		Graph: Graph,
		Light: SpotLight,
		Tracks: { [string]: AnimationTrack },
		Alive: () -> boolean,
		IgnoreList: { Instance },
		Spawned: boolean,
		Current: string?,
		OpenExterior: boolean,
	},
	Stalker
))

-- Welds a non-colliding detail part onto one of his body parts, placed relative to it.
local function attach(limb: BasePart, model: Model, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	if shape then
		part.Shape = shape
	end
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.Fabric
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = size.Magnitude > 0.4
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = limb.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

-- A flat disc whose round faces point up the limb's Y axis (hat brims and crowns).
local function disc(limb: BasePart, model: Model, name: string, diameter: number, thickness: number, offset: CFrame, color: Color3, material: Enum.Material?): Part
	return attach(limb, model, name, Vector3.new(thickness, diameter, diameter), offset * CFrame.Angles(0, 0, math.rad(90)), color, material, Enum.PartType.Cylinder)
end

local SKIN = Color3.fromRGB(198, 178, 160)
local FLANNEL = Color3.fromRGB(122, 40, 34)
local FLANNEL_DARK = Color3.fromRGB(58, 22, 22)
local DENIM = Color3.fromRGB(56, 66, 88)
local RUBBER = Color3.fromRGB(42, 48, 36)
local STRAW = Color3.fromRGB(196, 170, 112)
local HAIR = Color3.fromRGB(150, 146, 138)

-- Dale. Tall and thin, in a sweat-stained straw hat, flannel and bib overalls, rubber boots,
-- a lit lantern in one hand and a hay hook in the other.
local function buildModel(): Model
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = SKIN
	desc.TorsoColor = FLANNEL
	desc.LeftArmColor = FLANNEL
	desc.RightArmColor = FLANNEL
	desc.LeftLegColor = DENIM
	desc.RightLegColor = DENIM
	desc.HeightScale = 1.12
	desc.WidthScale = 0.86
	desc.DepthScale = 0.9
	desc.HeadScale = 0.96
	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	model.Name = "Dale"

	local function limb(name: string): BasePart
		return model:WaitForChild(name) :: BasePart
	end
	local head = limb("Head")
	local face = head:FindFirstChildOfClass("Decal")
	if face then
		face:Destroy()
	end
	local hs = head.Size

	-- The hat: a wide, frayed brim tipped down over his eyes.
	local tilt = CFrame.new(0, hs.Y * 0.42, 0.04) * CFrame.Angles(math.rad(-9), 0, math.rad(3))
	disc(head, model, "HatBrim", hs.X * 2.35, 0.07, tilt, STRAW)
	disc(head, model, "HatCrown", hs.X * 1.02, hs.Y * 0.5, tilt * CFrame.new(0, hs.Y * 0.26, 0), STRAW)
	disc(head, model, "HatBand", hs.X * 1.05, 0.12, tilt * CFrame.new(0, 0.09, 0), Color3.fromRGB(72, 40, 30))
	disc(head, model, "HatStain", hs.X * 1.6, 0.075, tilt * CFrame.new(0.1, 0.005, -0.1), Color3.fromRGB(150, 126, 80))
	attach(head, model, "HatDent", Vector3.new(hs.X * 0.5, 0.06, 0.25), tilt * CFrame.new(0, hs.Y * 0.52, 0), Color3.fromRGB(170, 146, 96))

	-- Gaunt face: heavy brow, sunken cheeks, small dark eyes and a thin smile.
	local front = -hs.Z / 2
	attach(head, model, "Brow", Vector3.new(hs.X * 0.78, 0.12, 0.12), CFrame.new(0, hs.Y * 0.14, front - 0.02), SKIN:Lerp(Color3.new(), 0.1), Enum.Material.SmoothPlastic)
	for _, side in { -1, 1 } do
		attach(head, model, "Eye", Vector3.new(0.13, 0.07, 0.04), CFrame.new(side * hs.X * 0.17, hs.Y * 0.04, front - 0.01), Color3.fromRGB(14, 12, 12), Enum.Material.SmoothPlastic)
		attach(head, model, "EyeShadow", Vector3.new(0.24, 0.12, 0.03), CFrame.new(side * hs.X * 0.17, hs.Y * -0.03, front), SKIN:Lerp(Color3.fromRGB(70, 50, 60), 0.4), Enum.Material.SmoothPlastic)
		attach(head, model, "Cheek", Vector3.new(0.16, 0.3, 0.04), CFrame.new(side * hs.X * 0.33, hs.Y * -0.2, front + 0.02), SKIN:Lerp(Color3.new(), 0.22), Enum.Material.SmoothPlastic)
		attach(head, model, "Ear", Vector3.new(0.08, 0.3, 0.2), CFrame.new(side * hs.X * 0.5, 0, 0), SKIN, Enum.Material.SmoothPlastic)
	end
	-- The smile, a shallow curve of three pieces.
	attach(head, model, "Smile", Vector3.new(0.3, 0.04, 0.03), CFrame.new(0, hs.Y * -0.26, front - 0.01), Color3.fromRGB(80, 34, 34), Enum.Material.SmoothPlastic)
	for _, side in { -1, 1 } do
		attach(head, model, "SmileEnd", Vector3.new(0.14, 0.04, 0.03), CFrame.new(side * 0.2, hs.Y * -0.23, front - 0.005) * CFrame.Angles(0, 0, math.rad(side * 24)), Color3.fromRGB(80, 34, 34), Enum.Material.SmoothPlastic)
	end
	attach(head, model, "Stubble", Vector3.new(hs.X * 0.82, hs.Y * 0.34, 0.08), CFrame.new(0, hs.Y * -0.3, front + 0.05), Color3.fromRGB(128, 120, 112))
	-- Stringy grey hair hanging out from under the hat.
	local rng = Random.new(1313)
	for i = 1, 11 do
		-- Round the back half of his head, ear to ear (+Z is behind him).
		local a = math.rad(10 + (i - 1) * 16)
		local x, z = math.cos(a) * hs.X * 0.5, math.sin(a) * hs.Z * 0.5
		local len = rng:NextNumber(0.35, 0.75)
		attach(head, model, "Hair", Vector3.new(0.12, len, 0.1), CFrame.new(x, hs.Y * 0.3 - len / 2, z) * CFrame.Angles(0, -a, 0), HAIR)
	end

	-- Flannel stripes on the arms.
	for _, name in { "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" } do
		local arm = limb(name)
		local a = arm.Size
		for _, y in { 0.22, -0.18 } do
			attach(arm, model, "Plaid", Vector3.new(a.X + 0.02, 0.07, a.Z + 0.02), CFrame.new(0, a.Y * y, 0), FLANNEL_DARK)
		end
	end
	-- Rolled cuffs.
	for _, name in { "LeftLowerArm", "RightLowerArm" } do
		local arm = limb(name)
		attach(arm, model, "Cuff", Vector3.new(arm.Size.X + 0.06, 0.18, arm.Size.Z + 0.06), CFrame.new(0, arm.Size.Y * 0.38, 0), FLANNEL:Lerp(Color3.new(), 0.2))
	end

	-- Bib overalls: the bib and straps on the chest, the denim wrapped round his middle.
	local ut = limb("UpperTorso")
	local u = ut.Size
	attach(ut, model, "Bib", Vector3.new(u.X * 0.6, u.Y * 0.62, 0.06), CFrame.new(0, -u.Y * 0.18, -u.Z / 2 - 0.03), DENIM)
	attach(ut, model, "BibPocket", Vector3.new(u.X * 0.28, u.Y * 0.2, 0.04), CFrame.new(0, -u.Y * 0.08, -u.Z / 2 - 0.07), DENIM:Lerp(Color3.new(), 0.15))
	attach(ut, model, "BackPanel", Vector3.new(u.X * 0.5, u.Y * 0.4, 0.06), CFrame.new(0, -u.Y * 0.28, u.Z / 2 + 0.03), DENIM)
	for _, side in { -1, 1 } do
		local x = side * u.X * 0.22
		attach(ut, model, "Strap", Vector3.new(0.16, u.Y * 0.36, 0.05), CFrame.new(x, u.Y * 0.3, -u.Z / 2 - 0.03), DENIM)
		attach(ut, model, "StrapTop", Vector3.new(0.16, 0.05, u.Z + 0.1), CFrame.new(x, u.Y / 2 + 0.02, 0), DENIM)
		attach(ut, model, "StrapBack", Vector3.new(0.16, u.Y * 0.36, 0.05), CFrame.new(x * 0.7, u.Y * 0.2, u.Z / 2 + 0.03) * CFrame.Angles(0, 0, math.rad(side * -14)), DENIM)
		attach(ut, model, "Button", Vector3.new(0.12, 0.12, 0.05), CFrame.new(x, u.Y * 0.1, -u.Z / 2 - 0.07), Color3.fromRGB(180, 150, 80), Enum.Material.Metal)
	end
	local lt = limb("LowerTorso")
	attach(lt, model, "OverallsWaist", lt.Size + Vector3.new(0.06, 0, 0.06), CFrame.new(), DENIM)
	-- Dirt ground into the knees.
	for _, name in { "LeftUpperLeg", "RightUpperLeg" } do
		local leg = limb(name)
		attach(leg, model, "KneeDirt", Vector3.new(leg.Size.X * 0.8, 0.3, 0.04), CFrame.new(0, -leg.Size.Y * 0.4, -leg.Size.Z / 2 - 0.01), Color3.fromRGB(70, 64, 54))
	end

	-- Rubber boots, nearly to the knee.
	for _, side in { "Left", "Right" } do
		local shin = limb(side .. "LowerLeg")
		local s = shin.Size
		attach(shin, model, "Boot", Vector3.new(s.X + 0.08, s.Y * 0.78, s.Z + 0.08), CFrame.new(0, -s.Y * 0.11, 0), RUBBER, Enum.Material.Rubber)
		attach(shin, model, "BootTop", Vector3.new(s.X + 0.14, 0.12, s.Z + 0.14), CFrame.new(0, s.Y * 0.28, 0), RUBBER:Lerp(Color3.new(), 0.2), Enum.Material.Rubber)
		local foot = limb(side .. "Foot")
		attach(foot, model, "BootFoot", foot.Size + Vector3.new(0.1, 0.06, 0.16), CFrame.new(0, 0, -0.05), RUBBER, Enum.Material.Rubber)
	end

	-- The lantern in his left hand, always lit: you see him coming before you hear him.
	local lh = limb("LeftHand")
	local hang = CFrame.new(0, -lh.Size.Y / 2 - 0.55, 0)
	attach(lh, model, "LanternBail", Vector3.new(0.05, 0.6, 0.05), CFrame.new(0, -lh.Size.Y / 2 - 0.2, 0), Color3.fromRGB(60, 58, 54), Enum.Material.Metal)
	disc(lh, model, "LanternTop", 0.5, 0.12, hang * CFrame.new(0, 0.3, 0), Color3.fromRGB(70, 62, 52), Enum.Material.Metal)
	disc(lh, model, "LanternBase", 0.55, 0.14, hang * CFrame.new(0, -0.32, 0), Color3.fromRGB(70, 62, 52), Enum.Material.Metal)
	local flame = attach(lh, model, "LanternGlass", Vector3.new(0.38, 0.5, 0.38), hang, Color3.fromRGB(255, 186, 96), Enum.Material.Neon, Enum.PartType.Ball)
	flame.CastShadow = false
	local glow = Instance.new("PointLight")
	glow.Name = "LanternLight"
	glow.Range = 16
	glow.Brightness = 1.4
	glow.Color = Color3.fromRGB(255, 170, 90)
	glow.Shadows = true
	glow.Parent = flame

	-- A rusty hay hook in his right hand.
	local rh = limb("RightHand")
	local grip = CFrame.new(0, -rh.Size.Y * 0.3, 0)
	attach(rh, model, "HookHandle", Vector3.new(0.6, 0.16, 0.16), grip, Color3.fromRGB(110, 84, 58), Enum.Material.Wood, Enum.PartType.Cylinder)
	local steel = Color3.fromRGB(96, 70, 56)
	local prev = Vector3.new(0, -0.1, 0)
	for i = 1, 6 do
		local a = math.rad(i * 30)
		local p = Vector3.new(0, -0.1 - math.sin(a) * 0.55, -(1 - math.cos(a)) * 0.55 - 0.05 * i)
		local mid = (prev + p) / 2
		local len = (p - prev).Magnitude
		attach(rh, model, "Hook", Vector3.new(0.07, 0.07, len + 0.03), grip * CFrame.lookAt(mid, p), steel, Enum.Material.CorrodedMetal)
		prev = p
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	humanoid.WalkSpeed = Config.StalkerWalkSpeed
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 0
	humanoid.MaxHealth = math.huge
	humanoid.Health = math.huge
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Parent == model and not d:FindFirstChildOfClass("WeldConstraint") then
			d.CanQuery = d.Name == "HumanoidRootPart" or d.Name == "Head" or d.Name == "UpperTorso"
			d.CastShadow = true
		end
	end
	-- Lets each client's animals (client/Livestock) know where he is.
	CollectionService:AddTag(model, "Stalker")
	return model
end

function Stalker.new(graph: Graph, alive: () -> boolean, ignore: { Instance }): Stalker
	local model = buildModel()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local head = model:WaitForChild("Head") :: BasePart

	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Range = 45
	light.Angle = 40
	light.Brightness = 2.5
	light.Color = Color3.fromRGB(255, 236, 200)
	light.Shadows = true
	light.Enabled = false
	light.Parent = head

	local self = setmetatable({
		Model = model,
		Humanoid = humanoid,
		Root = model:WaitForChild("HumanoidRootPart") :: BasePart,
		Head = head,
		Graph = graph,
		Light = light,
		Tracks = {},
		Alive = alive,
		IgnoreList = ignore,
		Spawned = false,
		Current = nil,
		OpenExterior = false,
	}, Stalker)

	for name, id in ANIMS do
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(anim)
		end)
		if ok and track then
			track.Looped = true
			self.Tracks[name] = track
		end
	end
	humanoid.Running:Connect(function(speed: number)
		local want = if speed > 12 then "Run" elseif speed > 0.5 then "Walk" else "Idle"
		if want == self.Current then
			if want ~= "Idle" then
				local t = self.Tracks[want]
				if t then
					t:AdjustSpeed(speed / (if want == "Run" then 16 else 8))
				end
			end
			return
		end
		self:_play(want)
	end)
	return self
end

function Stalker._play(self: Stalker, name: string)
	for n, track in self.Tracks do
		if n ~= name and track.IsPlaying then
			track:Stop(0.2)
		end
	end
	local t = self.Tracks[name]
	if t and not t.IsPlaying then
		t:Play(0.2)
	end
	self.Current = name
end

function Stalker.Spawn(self: Stalker, cf: CFrame)
	self.Model:PivotTo(cf + Vector3.new(0, 3.2, 0))
	self.Model.Parent = workspace
	self.Spawned = true
	pcall(function()
		self.Root:SetNetworkOwner(nil)
	end)
	self:_play("Idle")
end

function Stalker.Despawn(self: Stalker)
	self.Model.Parent = nil
	self.Spawned = false
end

function Stalker.Destroy(self: Stalker)
	self.Model:Destroy()
end

function Stalker.SetSpeed(self: Stalker, speed: number)
	self.Humanoid.WalkSpeed = speed
end

function Stalker.Teleport(self: Stalker, position: Vector3, lookAt: Vector3?)
	local look = lookAt or (position + self.Root.CFrame.LookVector)
	self.Model:PivotTo(CFrame.lookAt(position + Vector3.new(0, 3.2, 0), Vector3.new(look.X, position.Y + 3.2, look.Z)))
	self.Humanoid:MoveTo(self.Root.Position)
end

function Stalker.Face(self: Stalker, target: Vector3)
	local pos = self.Root.Position
	local flat = Vector3.new(target.X, pos.Y, target.Z)
	if (flat - pos).Magnitude < 0.1 then
		return
	end
	self.Root.CFrame = CFrame.lookAt(pos, flat)
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local EXTERIOR_DOORS = { Front = true, Side = true, Coop = true }

local function openDoorsNear(self: Stalker)
	for _, door in Doors.ClosedNear(self.Root.Position, 5.5) do
		if not door.Locked and (self.OpenExterior or not EXTERIOR_DOORS[door.Id]) then
			task.spawn(Doors.Open, door.Id, 0.45)
		end
	end
end

export type MoveOptions = {
	StopIf: (() -> boolean)?,
	Timeout: number?,
	Radius: number?,
}

-- Walks straight to `target`. Returns true if it got there.
function Stalker.MoveTo(self: Stalker, target: Vector3, opts: MoveOptions?): boolean
	local o: MoveOptions = opts or {}
	local radius = o.Radius or 1.8
	local speed = math.max(self.Humanoid.WalkSpeed, 1)
	local timeout = o.Timeout or (flatDistance(self.Root.Position, target) / speed * 2 + 3)
	local start = os.clock()
	local lastIssue = 0
	local lastPos = self.Root.Position
	local stuckTime = 0
	while true do
		if not self.Alive() or not self.Spawned then
			return false
		end
		if flatDistance(self.Root.Position, target) <= radius then
			self.Humanoid:MoveTo(self.Root.Position)
			return true
		end
		if o.StopIf and o.StopIf() then
			self.Humanoid:MoveTo(self.Root.Position)
			return false
		end
		local now = os.clock()
		if now - start > timeout then
			return false
		end
		if now - lastIssue > 1 then
			self.Humanoid:MoveTo(target)
			lastIssue = now
		end
		openDoorsNear(self)
		-- Unstick: if he hasn't moved for a while, nudge him towards the target.
		if (self.Root.Position - lastPos).Magnitude < 0.05 then
			stuckTime += 0.1
			if stuckTime > 1.5 then
				local dir = (target - self.Root.Position) * Vector3.new(1, 0, 1)
				if dir.Magnitude > 0.1 then
					self.Model:PivotTo(self.Root.CFrame + dir.Unit * 1.5)
				end
				stuckTime = 0
			end
		else
			stuckTime = 0
		end
		lastPos = self.Root.Position
		task.wait(0.1)
	end
end

-- Graph search ------------------------------------------------------------------------------

local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude

local function clearLine(self: Stalker, a: Vector3, b: Vector3, extraIgnore: { Instance }?): boolean
	local ignore = table.clone(self.IgnoreList)
	table.insert(ignore, self.Model)
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	if extraIgnore then
		for _, i in extraIgnore do
			table.insert(ignore, i)
		end
	end
	losParams.FilterDescendantsInstances = ignore
	local from = a + Vector3.new(0, 2.5, 0)
	local to = b + Vector3.new(0, 2.5, 0)
	return workspace:Raycast(from, to - from, losParams) == nil
end

function Stalker.NearestNode(self: Stalker, position: Vector3): string
	local list = {}
	for name, p in self.Graph.Nodes do
		table.insert(list, { Name = name, D = (p - position).Magnitude })
	end
	table.sort(list, function(a, b)
		return a.D < b.D
	end)
	for i = 1, math.min(5, #list) do
		local node = self.Graph.Nodes[list[i].Name]
		if clearLine(self, position, node) then
			return list[i].Name
		end
	end
	return list[1].Name
end

function Stalker.Route(self: Stalker, from: string, to: string): { string }
	local dist: { [string]: number } = { [from] = 0 }
	local prev: { [string]: string } = {}
	local open: { [string]: boolean } = { [from] = true }
	while next(open) do
		local best, bestD = nil, math.huge
		for n in open do
			if dist[n] < bestD then
				best, bestD = n, dist[n]
			end
		end
		local current = best :: string
		open[current] = nil
		if current == to then
			break
		end
		for _, nb in self.Graph.Links[current] do
			local d = bestD + (self.Graph.Nodes[current] - self.Graph.Nodes[nb]).Magnitude
			if dist[nb] == nil or d < dist[nb] then
				dist[nb] = d
				prev[nb] = current
				open[nb] = true
			end
		end
	end
	local path = {}
	local n: string? = to
	while n do
		table.insert(path, 1, n)
		if n == from then
			break
		end
		n = prev[n]
	end
	if path[1] ~= from then
		return {}
	end
	return path
end

-- Walks the waypoint graph to `target` (a node name or a position).
function Stalker.GoTo(self: Stalker, target: string | Vector3, opts: MoveOptions?): boolean
	local targetPos = if typeof(target) == "string" then self.Graph.Nodes[target] else target
	local startNode = self:NearestNode(self.Root.Position - Vector3.new(0, 3, 0))
	local endNode = if typeof(target) == "string" then target else self:NearestNode(targetPos)
	local route = self:Route(startNode, endNode)
	-- Skip the first node if we're already past it.
	if #route >= 2 then
		local p1, p2 = self.Graph.Nodes[route[1]], self.Graph.Nodes[route[2]]
		if flatDistance(self.Root.Position, p2) < flatDistance(p1, p2) then
			table.remove(route, 1)
		end
	end
	for _, name in route do
		if not self:MoveTo(self.Graph.Nodes[name], opts) then
			if not self.Alive() or (opts and opts.StopIf and opts.StopIf()) then
				return false
			end
		end
	end
	if typeof(target) ~= "string" then
		return self:MoveTo(targetPos, opts)
	end
	return true
end

-- Senses ---------------------------------------------------------------------------------------

function Stalker.CanSee(self: Stalker, player: Player, flashlightOn: boolean?): boolean
	if not self.Spawned then
		return false
	end
	-- Hiding, or invisible (the Unseen game pass / just after a revive).
	if player:GetAttribute("Hidden") or player:GetAttribute("Invisible") then
		return false
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not head then
		return false
	end
	local eye = self.Head.Position
	local offset = head.Position - eye
	local distance = offset.Magnitude
	local range = Config.StalkerSightRange * (if flashlightOn then 1.5 else 1)
	if distance > range then
		return false
	end
	if distance > 7 then
		local look = self.Root.CFrame.LookVector
		local cos = look:Dot(offset.Unit)
		if cos < math.cos(math.rad(Config.StalkerSightAngle)) then
			return false
		end
	end
	local ignore = table.clone(self.IgnoreList)
	table.insert(ignore, self.Model)
	losParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(eye, offset, losParams)
	return hit == nil or hit.Instance:IsDescendantOf(character :: Model)
end

function Stalker.DistanceTo(self: Stalker, position: Vector3): number
	return flatDistance(self.Root.Position, position)
end

export type ChaseResult = "Caught" | "Lost" | "Stopped" | "SawHide"

-- Runs after the player until he catches them or loses them for `loseAfter` seconds.
function Stalker.Chase(
	self: Stalker,
	player: Player,
	flashlightOn: () -> boolean,
	loseAfter: number?,
	stopIf: (() -> boolean)?
): (ChaseResult, Vector3?)
	self:SetSpeed(Config.StalkerChaseSpeed)
	local started = os.clock()
	local lastSeen = os.clock()
	local lastPos: Vector3? = nil
	local lastIssue = 0
	local result: ChaseResult = "Stopped"
	while self.Alive() and self.Spawned do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			break
		end
		local now = os.clock()
		if stopIf and stopIf() then
			result = "Stopped"
			break
		end
		-- Never chase forever (e.g. staring at the player through a window).
		if now - started > 25 then
			result = "Lost"
			break
		end
		if player:GetAttribute("Invisible") then
			-- Gone, right in front of him.
			result = "Lost"
			break
		end
		if player:GetAttribute("Hidden") then
			if now - lastSeen < 0.9 then
				result = "SawHide"
			else
				result = "Lost"
			end
			break
		end
		if flatDistance(root.Position, self.Root.Position) < Config.StalkerCatchDistance and math.abs(root.Position.Y - self.Root.Position.Y) < 6 then
			result = "Caught"
			break
		end
		if self:CanSee(player, flashlightOn()) then
			lastSeen = now
			lastPos = root.Position
			if now - lastIssue > 0.15 then
				self.Humanoid:MoveTo(root.Position)
				lastIssue = now
			end
		elseif lastPos then
			if now - lastSeen > (loseAfter or 4) then
				result = "Lost"
				break
			end
			if flatDistance(self.Root.Position, lastPos) < 2 then
				-- Reached where he last saw them; look around briefly.
				self.Humanoid:MoveTo(self.Root.Position)
			elseif now - lastIssue > 0.3 then
				self.Humanoid:MoveTo(lastPos)
				lastIssue = now
			end
		else
			result = "Lost"
			break
		end
		openDoorsNear(self)
		task.wait(0.05)
	end
	self.Humanoid:MoveTo(self.Root.Position)
	self:SetSpeed(Config.StalkerSearchSpeed)
	return result, lastPos
end

function Stalker.Footstep(self: Stalker)
	Audio.Play("Footsteps", self.Root, 0.6)
end

return Stalker
