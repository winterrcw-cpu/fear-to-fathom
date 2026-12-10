--!strict
-- Ambient motion for the world: the windmill turning, the porch swing and tire swing drifting,
-- washing on the line, the hay rope in the barn, the hall clock's pendulum.
--
-- The server tags models "Spin" or "Sway" (see Map/Build.Animate) and never moves them; each
-- client animates its own copy, so nothing is replicated every frame. A model's pivot (its
-- PrimaryPart) is the axis:
--   Spin: turns about the pivot's local Z at AnimSpeed radians per second, faster in gusts.
--   Sway: swings about the pivot's local X by up to AnimAmount radians, at AnimSpeed.
-- Models with the attribute Steady = true (the clock) ignore the wind.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Ambient = {}

-- Past this distance from the camera nothing is animated; it can't be seen moving in the dark.
local MAX_DISTANCE = 300

type Entry = {
	Kind: string,
	Base: CFrame,
	Speed: number,
	Amount: number,
	Phase: number,
	Steady: boolean,
	Angle: number,
}

local entries: { [Model]: Entry } = {}

local function number(model: Model, name: string, default: number): number
	local v = model:GetAttribute(name)
	return if type(v) == "number" then v else default
end

local function track(inst: Instance, kind: string)
	if not inst:IsA("Model") then
		return
	end
	local model = inst :: Model
	if entries[model] then
		return
	end
	if not model.PrimaryPart then
		-- The tag can arrive before the model's parts have replicated; try again once they have.
		model:GetPropertyChangedSignal("PrimaryPart"):Once(function()
			track(model, kind)
		end)
		return
	end
	local phase = number(model, "AnimPhase", 0)
	entries[model] = {
		Kind = kind,
		Base = model:GetPivot(),
		Speed = number(model, "AnimSpeed", 1),
		Amount = number(model, "AnimAmount", 0),
		Phase = phase,
		Steady = model:GetAttribute("Steady") == true,
		Angle = phase,
	}
end

local function untrack(inst: Instance)
	if inst:IsA("Model") then
		entries[inst :: Model] = nil
	end
end

-- Wind strength, 0.5 to 1.2: slow swells with the odd gust on top.
local function wind(t: number): number
	local swell = 0.8 + 0.2 * math.sin(t * 0.21) + 0.1 * math.sin(t * 0.53 + 1.7)
	local gust = math.max(0, math.sin(t * 0.087 + 0.4)) ^ 6 * 0.3
	return math.clamp(swell + gust, 0.5, 1.2)
end

local started = false
function Ambient.Start()
	if started then
		return
	end
	started = true
	for _, kind in { "Spin", "Sway" } do
		for _, inst in CollectionService:GetTagged(kind) do
			track(inst, kind)
		end
		CollectionService:GetInstanceAddedSignal(kind):Connect(function(inst)
			track(inst, kind)
		end)
		CollectionService:GetInstanceRemovedSignal(kind):Connect(untrack)
	end

	RunService.Heartbeat:Connect(function(dt)
		local t = os.clock()
		local w = wind(t)
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else nil
		for model, e in entries do
			if not model.Parent then
				entries[model] = nil
				continue
			end
			if e.Kind == "Spin" then
				-- Keep integrating even off-screen so the windmill doesn't jump when you turn round.
				e.Angle = (e.Angle + dt * e.Speed * (if e.Steady then 1 else w)) % (math.pi * 2)
			end
			if eye and (e.Base.Position - eye).Magnitude > MAX_DISTANCE then
				continue
			end
			if e.Kind == "Spin" then
				model:PivotTo(e.Base * CFrame.Angles(0, 0, e.Angle))
			else
				local strength = if e.Steady then 1 else w
				model:PivotTo(e.Base * CFrame.Angles(math.sin(t * e.Speed + e.Phase) * e.Amount * strength, 0, 0))
			end
		end
	end)
end

return Ambient
