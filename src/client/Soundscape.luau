--!strict
-- The farm's incidental sounds. Each client plays its own, so nothing is replicated:
--   * out in the open: crows by day; after dark, the owl in the trees and coyotes far off
--   * under a roof (the house, the barn, the smokehouse): old boards creaking and settling
--   * Dale: his boots, the squeak of his lantern, and the tune he whistles as he walks
--     (never in a chase, and he stops mid-tune when he stops walking).
-- Nothing ambient plays in the menus, before the farm has a mood (workspace FarmMood), or
-- while the player is frozen in a cutscene. Dale is heard whenever he's out.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Audio)

local Soundscape = {}

local player = Players.LocalPlayer
local rng = Random.new()

-- Buildings whose roofs count as being inside, for the creaks.
local ROOFED = { "House", "Barn", "Smokehouse" }

type Range = { Min: number, Max: number }
type Kind = {
	Sound: string,
	Every: Range, -- seconds between them
	Distance: Range, -- studs from the player, in a random direction
	Height: Range, -- studs above (or below) the player's eye
	Range: number, -- how far the sound carries (see Audio.PlayAt)
	Mood: string?, -- only by "Day" or only at "Night"
	Where: string?, -- only "Outside" or only "Inside"
	InsideVolume: number?, -- heard through the walls at this volume
}

local KINDS: { Kind } = {
	{ Sound = "Crow", Every = { Min = 25, Max = 60 }, Distance = { Min = 60, Max = 110 }, Height = { Min = 15, Max = 30 }, Range = 300, Mood = "Day", Where = "Outside" },
	{ Sound = "Owl", Every = { Min = 35, Max = 80 }, Distance = { Min = 40, Max = 80 }, Height = { Min = 12, Max = 24 }, Range = 250, Mood = "Night", Where = "Outside" },
	{ Sound = "Coyote", Every = { Min = 55, Max = 120 }, Distance = { Min = 120, Max = 160 }, Height = { Min = 0, Max = 10 }, Range = 600, Mood = "Night", InsideVolume = 0.45 },
	{ Sound = "Creak", Every = { Min = 14, Max = 40 }, Distance = { Min = 5, Max = 14 }, Height = { Min = -3, Max = 5 }, Range = 60, Where = "Inside" },
}

local function roll(r: Range): number
	return rng:NextNumber(r.Min, r.Max)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function underRoof(eye: Vector3): boolean
	local character = player.Character
	rayParams.FilterDescendantsInstances = if character then { character } else {}
	local hit = workspace:Raycast(eye, Vector3.new(0, 60, 0), rayParams)
	if not hit then
		return false
	end
	for _, name in ROOFED do
		if hit.Instance:FindFirstAncestor(name) then
			return true
		end
	end
	return false
end

local function somewhere(eye: Vector3, kind: Kind): Vector3
	local angle = rng:NextNumber(0, math.pi * 2)
	local dist = roll(kind.Distance)
	return eye + Vector3.new(math.cos(angle) * dist, roll(kind.Height), math.sin(angle) * dist)
end

-- Dale -----------------------------------------------------------------------------------------

local STILL_GRACE = 0.6 -- a pause at a corner doesn't end the tune; standing still does

local dale: Model? = nil
local stepIn = 0
local lanternIn = 2
local whistleIn = rng:NextNumber(6, 14)
local stillFor = 0
local tune: Sound? = nil

local function stopTune(time: number)
	local playing = tune
	tune = nil
	if playing and playing.Parent then
		Audio.Fade(playing, time)
	end
end

local function findDale(): Model?
	for _, inst in CollectionService:GetTagged("Stalker") do
		if inst:IsA("Model") and inst:IsDescendantOf(workspace) then
			return inst
		end
	end
	return nil
end

local function updateDale(dt: number)
	local model = dale
	local found = if model then model:FindFirstChild("HumanoidRootPart") else nil
	if not model or not found or not found:IsA("BasePart") then
		stopTune(0.3)
		return
	end
	local root = found :: BasePart
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	if speed < 1.5 then
		stillFor += dt
		stepIn = math.min(stepIn, 0.15) -- the first step lands as soon as he sets off
		if stillFor > STILL_GRACE then
			stopTune(0.4)
		end
		return
	end
	stillFor = 0
	local running = speed > 12

	stepIn -= dt
	if stepIn <= 0 then
		stepIn = math.clamp(4.2 / speed, 0.26, 0.7)
		local feet = root.Position - Vector3.new(0, 2.6, 0)
		Audio.PlayAt("Footsteps", feet, if running then 1 else 0.75, rng:NextNumber(0.9, 1.08), 90)
	end

	lanternIn -= dt
	if lanternIn <= 0 then
		lanternIn = rng:NextNumber(1.2, 2.6)
		local lantern = model:FindFirstChild("LanternGlass", true)
		if lantern and lantern:IsA("BasePart") then
			Audio.PlayOn("LanternCreak", lantern, rng:NextNumber(0.6, 1), rng:NextNumber(0.9, 1.1), 50)
		end
	end

	if running then
		stopTune(0.2)
		return
	end
	whistleIn -= dt
	if whistleIn <= 0 and not tune then
		whistleIn = rng:NextNumber(18, 35)
		local head = model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			tune = Audio.PlayOn("Whistle", head, 1, rng:NextNumber(0.96, 1.03), 160)
			local playing = tune
			if playing then
				playing.Ended:Once(function()
					if tune == playing then
						tune = nil
					end
				end)
			end
		end
	end
end

-- Start ----------------------------------------------------------------------------------------

local started = false

-- `blocked` says when the game isn't being played (menus, ending screens).
function Soundscape.Start(blocked: () -> boolean)
	if started then
		return
	end
	started = true

	local timers: { number } = {}
	for i, kind in KINDS do
		timers[i] = roll(kind.Every) * 0.5
	end
	local tick = 0

	RunService.Heartbeat:Connect(function(dt)
		if blocked() then
			stopTune(0.3)
			return
		end
		tick += dt
		if tick < 0.25 then
			updateDale(dt)
			return
		end
		local step = tick
		tick = 0
		dale = findDale()
		updateDale(dt)

		local mood = workspace:GetAttribute("FarmMood")
		local camera = workspace.CurrentCamera
		if type(mood) ~= "string" or not camera or player:GetAttribute("Frozen") == true then
			return
		end
		local eye = camera.CFrame.Position
		local inside = underRoof(eye)
		for i, kind in KINDS do
			timers[i] -= step
			if timers[i] > 0 then
				continue
			end
			timers[i] = roll(kind.Every)
			if kind.Mood and kind.Mood ~= mood then
				continue
			end
			if (kind.Where == "Outside" and inside) or (kind.Where == "Inside" and not inside) then
				continue
			end
			local volume = if inside and kind.InsideVolume then kind.InsideVolume else rng:NextNumber(0.75, 1)
			Audio.PlayAt(kind.Sound, somewhere(eye, kind), volume, rng:NextNumber(0.92, 1.08), kind.Range)
		end
	end)
end

return Soundscape
