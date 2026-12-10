--!strict
-- Brings the farm animals to life. The server builds each animal once (server Map/Livestock)
-- and never moves it; this client animates its own copy, so nothing is sent every frame.
--
-- Each animal wanders its pen: it grazes with its head down, looks up and about, walks
-- somewhere else, keeps near the rest of its herd and steps out of your way. Close by, it turns
-- its head to watch you. When the stalker comes near it bolts for the far side of the pen (a
-- stalled animal stamps and throws its head), and when the story points them all at something
-- (workspace.FarmStare) every animal on the farm stops and stares at it.
--
-- Story hooks, all workspace attributes:
--   FarmMood  "Day" (wandering) or "Night" (herds walk to their sheds and settle)
--   FarmStare Vector3 to make every animal nearby stop and look at it; unset to release them
--   HensIn    true sends the hens in the run up the ramp into the coop; false lets them out

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Audio)

local Livestock = {}

-- Past this distance from the camera the animals hold still: nobody can see them in the dark.
local MAX_DISTANCE = 250
local FLEE_RADIUS = 24
local WATCH_RADIUS = 16
local STARE_RADIUS = 150

type Species = {
	Stride: number, -- studs per full leg cycle
	Swing: number, -- leg swing, radians
	Radius: number, -- how much room the body takes, for keeping apart and out of obstacles
	Graze: number, -- head pitch when feeding
	Turn: number, -- radians per second when walking
	Sound: string,
	SoundEvery: { Min: number, Max: number }, -- seconds between calls
	Legs: { [string]: number }, -- gait phase offset of each leg joint
}

local QUAD = { LegFL = 0, LegBR = 0, LegFR = math.pi, LegBL = math.pi }

local SPECIES: { [string]: Species } = {
	Cow = { Stride = 2.8, Swing = 0.32, Radius = 2.0, Graze = -1.22, Turn = 1.2, Sound = "Moo", SoundEvery = { Min = 30, Max = 80 }, Legs = QUAD },
	Horse = { Stride = 3.2, Swing = 0.34, Radius = 2.0, Graze = -0.55, Turn = 1.3, Sound = "Whinny", SoundEvery = { Min = 40, Max = 90 }, Legs = QUAD },
	Pig = { Stride = 1.4, Swing = 0.42, Radius = 1.3, Graze = -0.68, Turn = 1.8, Sound = "PigGrunt", SoundEvery = { Min = 12, Max = 35 }, Legs = QUAD },
	Sheep = { Stride = 1.6, Swing = 0.4, Radius = 1.2, Graze = -1.36, Turn = 2.0, Sound = "Bleat", SoundEvery = { Min = 20, Max = 60 }, Legs = QUAD },
	Hen = { Stride = 0.55, Swing = 0.55, Radius = 0.45, Graze = -1.75, Turn = 5.0, Sound = "Cluck", SoundEvery = { Min = 8, Max = 25 }, Legs = { LegL = 0, LegR = math.pi } },
}

type Joint = { Part: BasePart, Rest: CFrame }

type Animal = {
	Model: Model,
	Root: BasePart,
	Kind: Species,
	Species: string,
	Scale: number,
	Joints: { [string]: Joint },
	BodyRest: CFrame,
	Rng: Random,
	Seed: number,
	-- where it is
	Pos: Vector2,
	Y: number,
	Yaw: number,
	Ground: number,
	-- where it may go
	PenMin: Vector2?,
	PenMax: Vector2?,
	Avoid: { Vector3 },
	Shelter: Vector2?,
	ShelterDoor: Vector2?,
	Stabled: boolean,
	Flock: boolean,
	PopDoor: Vector3?,
	InsideMin: Vector2?,
	InsideMax: Vector2?,
	InsideGround: number,
	Inside: boolean,
	OutMin: Vector2?,
	OutMax: Vector2?,
	-- what it's doing
	State: string,
	Timer: number,
	Route: { Vector2 },
	Speed: number, -- its walking pace
	Pace: number, -- how fast it's going right now
	Hurry: number, -- pace it's aiming for, as a multiple of Speed
	Gait: number,
	HeadPitch: number,
	HeadYaw: number,
	BodyPitch: number,
	Peck: number,
	NextPeck: number,
	Panic: number,
	NextSound: number,
	Settled: boolean,
}

local animals: { [Model]: Animal } = {}
local herds: { [string]: { Animal } } = {}

local function attr<T>(model: Model, name: string, default: T): T
	local v = model:GetAttribute(name)
	if v == nil then
		return default
	end
	return v :: any
end

local function yawOf(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function yawToward(d: Vector2): number
	return math.atan2(-d.X, -d.Y)
end

local function wrap(a: number): number
	return (a + math.pi) % (math.pi * 2) - math.pi
end

local function approach(current: number, goal: number, rate: number, dt: number): number
	return current + (goal - current) * math.min(1, rate * dt)
end

local function parseAvoid(text: string): { Vector3 }
	local list = {}
	for entry in string.gmatch(text, "[^;]+") do
		local x, z, r = string.match(entry, "([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)")
		if x and z and r then
			table.insert(list, Vector3.new(tonumber(x) or 0, tonumber(z) or 0, tonumber(r) or 0))
		end
	end
	return list
end

local function penKey(a: Animal): string
	return if a.PenMin then string.format("%s@%.1f,%.1f", a.Species, a.PenMin.X, a.PenMin.Y) else a.Model.Name
end

local pending: { [Model]: boolean } = {}

local function track(inst: Instance)
	if not inst:IsA("Model") or animals[inst] or pending[inst] then
		return
	end
	local model = inst :: Model
	-- The tag can arrive before all of the rig's parts have: wait for them.
	pending[model] = true
	local want = attr(model, "JointCount", 0) + 1
	local waited = 0
	while #model:GetChildren() < want and waited < 15 and model.Parent do
		waited += task.wait(0.25)
	end
	pending[model] = nil
	local root = model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") or not model.Parent then
		return
	end
	local species = attr(model, "Species", "Cow")
	local kind = SPECIES[species]
	if not kind then
		return
	end
	local rootCF = root.CFrame
	local joints: { [string]: Joint } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= root then
			joints[child.Name] = { Part = child, Rest = rootCF:ToObjectSpace(child.CFrame) }
		end
	end
	local seed = math.abs(math.floor(rootCF.X * 13 + rootCF.Z * 7)) % 1000
	local rng = Random.new(seed)
	local a: Animal = {
		Model = model,
		Root = root,
		Kind = kind,
		Species = species,
		Scale = attr(model, "Scale", 1),
		Joints = joints,
		BodyRest = if joints.Body then joints.Body.Rest else CFrame.new(),
		Rng = rng,
		Seed = seed,
		Pos = Vector2.new(rootCF.X, rootCF.Z),
		Y = rootCF.Y,
		Yaw = yawOf(rootCF),
		Ground = attr(model, "Ground", rootCF.Y),
		PenMin = model:GetAttribute("PenMin") :: Vector2?,
		PenMax = model:GetAttribute("PenMax") :: Vector2?,
		Avoid = parseAvoid(attr(model, "Avoid", "")),
		Shelter = model:GetAttribute("Shelter") :: Vector2?,
		ShelterDoor = model:GetAttribute("ShelterDoor") :: Vector2?,
		Stabled = attr(model, "Stabled", false),
		Flock = attr(model, "Flock", false),
		PopDoor = model:GetAttribute("PopDoor") :: Vector3?,
		InsideMin = model:GetAttribute("InsideMin") :: Vector2?,
		InsideMax = model:GetAttribute("InsideMax") :: Vector2?,
		InsideGround = attr(model, "InsideGround", 0.5),
		Inside = false,
		OutMin = model:GetAttribute("PenMin") :: Vector2?,
		OutMax = model:GetAttribute("PenMax") :: Vector2?,
		State = "Graze",
		Timer = rng:NextNumber(1, 8),
		Route = {},
		Speed = attr(model, "Speed", 2),
		Pace = 0,
		Hurry = 0,
		Gait = rng:NextNumber(0, math.pi * 2),
		HeadPitch = 0,
		HeadYaw = 0,
		BodyPitch = 0,
		Peck = 0,
		NextPeck = rng:NextNumber(0.3, 1.5),
		Panic = 0,
		NextSound = rng:NextNumber(kind.SoundEvery.Min * 0.3, kind.SoundEvery.Max),
		Settled = false,
	}
	animals[model] = a
	local key = penKey(a)
	herds[key] = herds[key] or {}
	table.insert(herds[key], a)
	model.Destroying:Connect(function()
		animals[model] = nil
		local list = herds[key]
		if list then
			local i = table.find(list, a)
			if i then
				table.remove(list, i)
			end
		end
	end)
end

-- Getting about ----------------------------------------------------------------------------------

local function inPen(a: Animal, p: Vector2): Vector2
	-- (Hens going up the ramp are leaving the run.)
	if not a.PenMin or not a.PenMax or a.State == "Enter" then
		return p
	end
	return Vector2.new(math.clamp(p.X, a.PenMin.X, a.PenMax.X), math.clamp(p.Y, a.PenMin.Y, a.PenMax.Y))
end

-- Does the straight walk from `from` to `to` stay clear of every obstacle?
local function clearPath(a: Animal, from: Vector2, to: Vector2): boolean
	local seg = to - from
	local len2 = seg:Dot(seg)
	for _, c in a.Avoid do
		local centre = Vector2.new(c.X, c.Y)
		local t = if len2 > 0 then math.clamp((centre - from):Dot(seg) / len2, 0, 1) else 0
		local closest = from + seg * t
		if (closest - centre).Magnitude < c.Z + a.Kind.Radius * a.Scale * 0.6 then
			return false
		end
	end
	return true
end

-- A spot to walk to: somewhere around `near` (or anywhere in the pen), reachable in a line.
local function pickSpot(a: Animal, near: Vector2?, radius: number): Vector2?
	if not a.PenMin or not a.PenMax then
		return nil
	end
	for _ = 1, 10 do
		local p
		if near then
			local angle = a.Rng:NextNumber(0, math.pi * 2)
			p = near + Vector2.new(math.cos(angle), math.sin(angle)) * a.Rng:NextNumber(radius * 0.3, radius)
		else
			p = Vector2.new(a.Rng:NextNumber(a.PenMin.X, a.PenMax.X), a.Rng:NextNumber(a.PenMin.Y, a.PenMax.Y))
		end
		p = inPen(a, p)
		if (p - a.Pos).Magnitude > 1 and clearPath(a, a.Pos, p) then
			return p
		end
	end
	return nil
end

local function walkTo(a: Animal, route: { Vector2 }, hurry: number, state: string?)
	a.Route = route
	a.Hurry = hurry
	a.State = state or "Walk"
	a.Settled = false
end

local function rest(a: Animal)
	a.Route = {}
	a.Hurry = 0
	local r = a.Rng:NextNumber()
	if a.Species == "Hen" then
		a.State = if r < 0.75 then "Graze" else "Idle"
		a.Timer = a.Rng:NextNumber(1.5, 5)
	else
		a.State = if r < 0.6 then "Graze" else "Idle"
		a.Timer = if a.State == "Graze" then a.Rng:NextNumber(5, 14) else a.Rng:NextNumber(2, 7)
	end
end

-- Next thing to do once it's finished grazing or looking about.
local function wander(a: Animal)
	if a.Stabled then
		rest(a)
		return
	end
	local chance = if a.Species == "Hen" then 0.6 else 0.4
	if a.Rng:NextNumber() > chance then
		rest(a)
		return
	end
	local spot
	-- Most of the time, drift toward one of the herd rather than anywhere at all.
	local herd = herds[penKey(a)]
	if herd and #herd > 1 and a.Rng:NextNumber() < 0.55 then
		local mate = herd[a.Rng:NextInteger(1, #herd)]
		if mate ~= a then
			spot = pickSpot(a, mate.Pos, a.Kind.Radius * a.Scale * 4)
		end
	end
	spot = spot or pickSpot(a, if a.Species == "Hen" then a.Pos else nil, if a.Species == "Hen" then 3 else 0)
	if spot then
		walkTo(a, { spot }, 1)
	else
		rest(a)
	end
end

-- The spot in the pen furthest from `threat`, roughly: a run of 10-18 studs straight away,
-- swung left or right if the fence is in the way.
local function fleeFrom(a: Animal, threat: Vector2)
	local away = a.Pos - threat
	if away.Magnitude < 0.1 then
		away = Vector2.new(1, 0)
	end
	away = away.Unit
	local best, bestScore = nil :: Vector2?, -math.huge
	for _, turn in { 0, 0.7, -0.7, 1.4, -1.4 } do
		local c, s = math.cos(turn), math.sin(turn)
		local dir = Vector2.new(away.X * c - away.Y * s, away.X * s + away.Y * c)
		local p = inPen(a, a.Pos + dir * a.Rng:NextNumber(10, 18) * math.max(a.Scale, 0.5))
		local score = (p - threat).Magnitude - (if clearPath(a, a.Pos, p) then 0 else 6)
		if score > bestScore then
			best, bestScore = p, score
		end
	end
	if best then
		walkTo(a, { best }, if a.Species == "Hen" then 3.2 else 2.8, "Flee")
	end
end

local function sound(a: Animal, volume: number?, pitch: number?)
	Audio.PlayAt(a.Kind.Sound, Vector3.new(a.Pos.X, a.Y + 2 * a.Scale, a.Pos.Y), volume, pitch)
end

-- Deciding ---------------------------------------------------------------------------------------

type World = {
	Camera: Vector3,
	Player: Vector3?,
	Stalker: Vector3?,
	Mood: string,
	Stare: Vector3?,
	HensIn: boolean,
}

local function stalkerPosition(): Vector3?
	for _, inst in CollectionService:GetTagged("Stalker") do
		if inst:IsA("Model") and inst.Parent then
			local root = inst.PrimaryPart or inst:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				return root.Position
			end
		end
	end
	return nil
end

local function think(a: Animal, w: World, dt: number)
	local here = Vector3.new(a.Pos.X, a.Y, a.Pos.Y)
	a.Panic = math.max(0, a.Panic - dt)
	a.NextSound -= dt

	-- The stalker coming near beats everything else.
	local radius = FLEE_RADIUS * (if a.Species == "Hen" then 0.6 else 1)
	local threat = if w.Stalker then (w.Stalker - here).Magnitude else math.huge
	if w.Stalker and threat < radius and math.abs(w.Stalker.Y - here.Y) < 8 then
		-- Run when he first comes near, and again if he follows it.
		if a.Panic <= 0 or (#a.Route == 0 and threat < radius * 0.6) then
			if a.Panic <= 0 and (a.NextSound < a.Kind.SoundEvery.Min * 0.5 or a.Rng:NextNumber() < 0.7) then
				sound(a, 1.2, a.Rng:NextNumber(1.05, 1.2))
				a.NextSound = a.Kind.SoundEvery.Min
			end
			if not a.Stabled then
				fleeFrom(a, Vector2.new(w.Stalker.X, w.Stalker.Z))
			else
				a.State = "Spook"
			end
		end
		a.Panic = 4
		return
	end
	if a.Panic > 0 then
		return -- still running (or still stamping)
	end

	-- Hens going in for the night, or let back out.
	if a.Flock and a.PopDoor and a.InsideMin and a.InsideMax then
		if w.HensIn and not a.Inside and a.State ~= "Enter" then
			walkTo(a, { Vector2.new(a.PopDoor.X, a.PopDoor.Z), Vector2.new(a.PopDoor.X - 2, a.PopDoor.Z) }, 1.6, "Enter")
			return
		elseif not w.HensIn and a.Inside then
			a.Inside = false
			a.PenMin, a.PenMax = a.OutMin, a.OutMax
			a.Pos = Vector2.new(a.PopDoor.X - 1.6, a.PopDoor.Z)
			a.Ground = attr(a.Model, "Ground", 0)
			a.Yaw = math.pi * 1.5
			walkTo(a, { Vector2.new(a.PopDoor.X + 1.5, a.PopDoor.Z) }, 1.2)
			return
		end
		if a.State == "Enter" then
			return
		end
	end

	-- Everything stops to look at the same thing.
	if w.Stare and (w.Stare - here).Magnitude < STARE_RADIUS then
		if a.State ~= "Stare" then
			a.State = "Stare"
			a.Route = {}
			a.Hurry = 0
		end
		return
	elseif a.State == "Stare" then
		rest(a)
	end

	-- At night the herds go to their sheds and stay there.
	if w.Mood == "Night" and a.Shelter and not a.Settled and a.State ~= "Home" then
		local jitter = Vector2.new(a.Rng:NextNumber(-2.5, 2.5), a.Rng:NextNumber(-2.5, 2.5)) * a.Scale
		walkTo(a, { a.ShelterDoor or a.Shelter, a.Shelter + jitter }, 1, "Home")
		return
	elseif w.Mood ~= "Night" and a.Settled then
		a.Settled = false
		wander(a)
	end

	-- Step out of the player's way.
	if w.Player and not a.Stabled and a.State ~= "Home" then
		local d = Vector2.new(w.Player.X, w.Player.Z) - a.Pos
		if d.Magnitude < a.Kind.Radius * a.Scale + 2.5 and math.abs(w.Player.Y - here.Y) < 6 and a.State ~= "Shy" then
			local spot = inPen(a, a.Pos - d.Unit * (3 + a.Kind.Radius * a.Scale))
			walkTo(a, { spot }, 1.5, "Shy")
			return
		end
	end

	-- Moo now and then.
	if a.NextSound <= 0 then
		a.NextSound = a.Rng:NextNumber(a.Kind.SoundEvery.Min, a.Kind.SoundEvery.Max) * (if w.Mood == "Night" then 1.8 else 1)
		if (w.Camera - here).Magnitude < 90 then
			sound(a, 0.8, a.Rng:NextNumber(0.9, 1.1))
		end
	end

	if #a.Route == 0 and a.State ~= "Rest" then
		a.Timer -= dt * (if w.Mood == "Night" then 0.5 else 1)
		if a.Timer <= 0 then
			if a.Settled then
				a.State = "Rest"
			else
				wander(a)
			end
		end
	end
end

-- Moving ----------------------------------------------------------------------------------------

local function arrive(a: Animal)
	if a.State == "Enter" and a.InsideMin and a.InsideMax then
		-- Up the ramp and through the pop door.
		a.Inside = true
		a.PenMin, a.PenMax = a.InsideMin, a.InsideMax
		a.Ground = a.InsideGround
		a.Pos = Vector2.new(a.Rng:NextNumber(a.InsideMin.X, a.InsideMax.X), a.Rng:NextNumber(a.InsideMin.Y, a.InsideMax.Y))
		rest(a)
	elseif a.State == "Home" then
		a.Settled = true
		a.State = "Rest"
		a.Hurry = 0
	elseif a.State == "Flee" or a.State == "Shy" then
		a.State = "Idle"
		a.Timer = a.Rng:NextNumber(3, 6)
		a.Hurry = 0
		a.Settled = false -- back to the shed, if it's night
	else
		rest(a)
	end
end

local function move(a: Animal, dt: number)
	local target = a.Route[1]
	if target then
		local d = target - a.Pos
		if d.Magnitude < 0.5 * math.max(a.Scale, 0.6) then
			table.remove(a.Route, 1)
			if #a.Route == 0 then
				arrive(a)
			end
		else
			local want = yawToward(d)
			local diff = wrap(want - a.Yaw)
			local turn = a.Kind.Turn * (if a.Hurry > 1.5 then 2 else 1)
			a.Yaw = wrap(a.Yaw + math.clamp(diff, -turn * dt, turn * dt))
			-- Slow down to turn: a cow doesn't walk sideways.
			local facing = math.max(0, math.cos(diff))
			local pace = a.Speed * a.Hurry * facing * facing
			a.Pace = approach(a.Pace, pace, 3, dt)
		end
	else
		a.Pace = approach(a.Pace, 0, 4, dt)
	end

	if a.Pace > 0.01 then
		local forward = Vector2.new(-math.sin(a.Yaw), -math.cos(a.Yaw))
		a.Pos += forward * a.Pace * dt
	end

	-- Keep out of obstacles and apart from the others in the pen.
	local r = a.Kind.Radius * a.Scale
	for _, c in a.Avoid do
		local centre = Vector2.new(c.X, c.Y)
		local off = a.Pos - centre
		local need = c.Z + r * 0.6
		if off.Magnitude < need and off.Magnitude > 0.001 then
			a.Pos = centre + off.Unit * need
		end
	end
	local herd = herds[penKey(a)]
	if herd then
		for _, other in herd do
			if other ~= a and other.Inside == a.Inside then
				local off = a.Pos - other.Pos
				local need = (r + other.Kind.Radius * other.Scale) * 0.75
				local dist = off.Magnitude
				if dist < need and dist > 0.001 then
					a.Pos += off.Unit * math.min(need - dist, 2 * dt)
				end
			end
		end
	end
	a.Pos = inPen(a, a.Pos)

	-- Hens walk up the ramp to the pop door.
	local y = a.Ground
	if a.State == "Enter" and a.PopDoor and a.Pos.X < a.PopDoor.X then
		y = a.Ground + math.clamp((a.PopDoor.X - a.Pos.X) / 1.9, 0, 1) * 0.95
	end
	a.Y = y
end

-- Posing ----------------------------------------------------------------------------------------

local function headGoal(a: Animal, w: World, t: number): (number, number)
	local look: Vector3? = nil
	local pitch, yaw = 0, 0
	local state = a.State
	if state == "Stare" then
		look = w.Stare
	elseif state == "Spook" and a.Panic > 0 then
		pitch = 0.35 + math.sin(t * 9 + a.Seed) * 0.3
		yaw = math.sin(t * 5.3 + a.Seed) * 0.4
		return pitch, yaw
	elseif state == "Graze" and #a.Route == 0 then
		pitch = a.Kind.Graze
		yaw = math.sin(t * 0.4 + a.Seed) * 0.2
	elseif state == "Rest" then
		pitch = -0.25 + math.sin(t * 0.3 + a.Seed) * 0.05
		yaw = math.sin(t * 0.17 + a.Seed) * 0.3
	elseif state == "Idle" then
		pitch = 0.05 + math.sin(t * 0.5 + a.Seed) * 0.08
		yaw = math.sin(t * 0.33 + a.Seed) * 0.6
	elseif state == "Flee" then
		pitch = 0.2
	end
	-- Close by, it watches you instead.
	if not look and w.Player and state ~= "Flee" and state ~= "Graze" then
		local d = (w.Player - Vector3.new(a.Pos.X, a.Y, a.Pos.Y)).Magnitude
		if d < WATCH_RADIUS * math.max(a.Scale, 0.6) then
			look = w.Player
		end
	end
	if look then
		local head = a.Joints.Head
		if head then
			local origin = CFrame.new(a.Pos.X, a.Y, a.Pos.Y) * CFrame.Angles(0, a.Yaw, 0) * head.Rest
			local rel = origin:PointToObjectSpace(look)
			yaw = math.clamp(math.atan2(-rel.X, -rel.Z), -1.1, 1.1)
			pitch = math.clamp(math.atan2(rel.Y, math.sqrt(rel.X * rel.X + rel.Z * rel.Z)), -0.6, 0.5)
		end
	end
	return pitch, yaw
end

local function pose(a: Animal, w: World, dt: number, t: number)
	local kind = a.Kind
	local s = a.Scale
	local moving = a.Pace / math.max(a.Speed, 0.1)
	a.Gait = (a.Gait + dt * a.Pace / (kind.Stride * s) * math.pi * 2) % (math.pi * 2)

	-- Turning to face what it's staring at.
	if a.State == "Stare" and w.Stare and not a.Stabled then
		local want = yawToward(Vector2.new(w.Stare.X, w.Stare.Z) - a.Pos)
		a.Yaw = wrap(a.Yaw + math.clamp(wrap(want - a.Yaw), -0.6 * dt, 0.6 * dt))
	end

	local rootCF = CFrame.new(a.Pos.X, a.Y, a.Pos.Y) * CFrame.Angles(0, a.Yaw, 0)
	local breathe = math.sin(t * 1.5 + a.Seed) * 0.012 * s
	local bob = math.abs(math.sin(a.Gait)) * 0.07 * s * math.min(moving, 2)
	local roll = math.sin(a.Gait) * 0.025 * math.min(moving, 2)
	local bodyPitch = 0
	if a.State == "Spook" and a.Panic > 0 then
		roll += math.sin(t * 14) * 0.04
		bodyPitch = math.max(0, math.sin(t * 3.1 + a.Seed)) * 0.12
	end

	-- Hens tip forward to peck.
	if a.Species == "Hen" and a.State == "Graze" and #a.Route == 0 then
		a.NextPeck -= dt
		if a.NextPeck <= 0 then
			a.Peck = 1
			a.NextPeck = a.Rng:NextNumber(0.35, 1.4)
		end
	end
	a.Peck = math.max(0, a.Peck - dt * 4)
	local peck = math.sin(a.Peck * math.pi)
	if a.Species == "Hen" then
		bodyPitch -= peck * 0.45
	end
	a.BodyPitch = approach(a.BodyPitch, bodyPitch, 10, dt)

	local bodyRot = CFrame.Angles(a.BodyPitch, 0, roll)
	local body = rootCF * CFrame.new(0, bob + breathe, 0) * a.BodyRest * bodyRot * a.BodyRest:Inverse()

	local pitchGoal, yawGoal = headGoal(a, w, t)
	if a.Species == "Hen" then
		pitchGoal = if a.State == "Graze" and #a.Route == 0 then peck * kind.Graze else pitchGoal + math.sin(a.Gait * 2) * 0.15 * math.min(moving, 1)
	elseif a.State == "Graze" and #a.Route == 0 then
		pitchGoal += math.sin(t * 4.5 + a.Seed) * 0.04 -- chewing
	elseif moving > 0.1 then
		pitchGoal += math.sin(a.Gait * 2) * 0.05
	end
	local rate = if a.Species == "Hen" then 14 else 2.2
	a.HeadPitch = approach(a.HeadPitch, pitchGoal, rate, dt)
	a.HeadYaw = approach(a.HeadYaw, yawGoal, if a.Species == "Hen" then 8 else 1.8, dt)

	a.Root.CFrame = rootCF
	for name, j in a.Joints do
		local cf
		if name == "Body" then
			cf = rootCF * CFrame.new(0, bob + breathe, 0) * j.Rest * bodyRot
		elseif name == "Head" then
			cf = body * j.Rest * CFrame.Angles(0, a.HeadYaw, 0) * CFrame.Angles(a.HeadPitch, 0, 0)
		elseif name == "Tail" then
			local swish = if a.Species == "Pig" then math.sin(t * 7 + a.Seed) * 0.35 elseif a.Species == "Hen" then 0 else math.sin(t * 1.9 + a.Seed) * 0.28 + math.sin(t * 5.1) * 0.05
			if a.Panic > 0 then
				swish *= 2.2
			end
			cf = body * j.Rest * CFrame.Angles(0, 0, swish)
		else
			local offset = kind.Legs[name]
			if offset then
				local swing = math.sin(a.Gait + offset) * kind.Swing * math.min(moving, 1.6)
				if a.State == "Spook" and a.Panic > 0 and (name == "LegFL" or name == "LegFR") then
					swing += math.max(0, math.sin(t * 6 + offset)) * 0.35 -- stamping
				end
				cf = rootCF * j.Rest * CFrame.Angles(swing, 0, 0)
			else
				cf = body * j.Rest
			end
		end
		j.Part.CFrame = cf
	end
end

-- Loop ------------------------------------------------------------------------------------------

local started = false

function Livestock.Start()
	if started then
		return
	end
	started = true
	for _, inst in CollectionService:GetTagged("Livestock") do
		task.spawn(track, inst)
	end
	CollectionService:GetInstanceAddedSignal("Livestock"):Connect(function(inst)
		task.spawn(track, inst)
	end)

	local clock = 0
	RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.1)
		clock += dt
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local character = Players.LocalPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local world: World = {
			Camera = camera.CFrame.Position,
			Player = if hrp and hrp:IsA("BasePart") then hrp.Position else nil,
			Stalker = stalkerPosition(),
			Mood = workspace:GetAttribute("FarmMood") or "Day",
			Stare = workspace:GetAttribute("FarmStare") :: Vector3?,
			HensIn = workspace:GetAttribute("HensIn") == true,
		}
		for _, a in animals do
			if (Vector3.new(a.Pos.X, a.Y, a.Pos.Y) - world.Camera).Magnitude <= MAX_DISTANCE then
				think(a, world, dt)
				move(a, dt)
				pose(a, world, dt, clock)
			end
		end
	end)
end

return Livestock
