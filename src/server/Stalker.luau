--!strict
-- The man. A plain R15 NPC that walks a waypoint graph, opens doors, looks for the player
-- and chases them when he sees them.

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

local function attach(head: BasePart, model: Model, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.Fabric
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
end

local function buildModel(): Model
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = Color3.fromRGB(190, 164, 144)
	desc.TorsoColor = Color3.fromRGB(64, 60, 42)
	desc.LeftArmColor = Color3.fromRGB(64, 60, 42)
	desc.RightArmColor = Color3.fromRGB(64, 60, 42)
	desc.LeftLegColor = Color3.fromRGB(40, 46, 60)
	desc.RightLegColor = Color3.fromRGB(40, 46, 60)
	desc.HeightScale = 1.05
	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	model.Name = "Stranger"

	local head = model:WaitForChild("Head") :: BasePart
	local face = head:FindFirstChildOfClass("Decal")
	if face then
		face:Destroy()
	end
	-- A trucker cap, stubble and two dark eyes, so he reads as a person rather than a doll.
	attach(head, model, "CapCrown", Vector3.new(1.3, 0.45, 1.3), CFrame.new(0, 0.5, 0.05), Color3.fromRGB(40, 44, 40))
	attach(head, model, "CapBrim", Vector3.new(1.15, 0.1, 0.7), CFrame.new(0, 0.3, -0.85), Color3.fromRGB(40, 44, 40))
	attach(head, model, "Stubble", Vector3.new(1.0, 0.45, 0.25), CFrame.new(0, -0.35, -0.52), Color3.fromRGB(70, 60, 52))
	attach(head, model, "EyeL", Vector3.new(0.16, 0.08, 0.05), CFrame.new(-0.2, 0.08, -0.6), Color3.fromRGB(20, 18, 18), Enum.Material.SmoothPlastic)
	attach(head, model, "EyeR", Vector3.new(0.16, 0.08, 0.05), CFrame.new(0.2, 0.08, -0.6), Color3.fromRGB(20, 18, 18), Enum.Material.SmoothPlastic)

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
		if d:IsA("BasePart") then
			d.CanQuery = d.Name == "HumanoidRootPart" or d.Name == "Head" or d.Name == "UpperTorso"
			d.CastShadow = true
		end
	end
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
