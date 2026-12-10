--!strict
-- The opening shot: Casey's car coming down County Road 9 at sunset, from the driver's seat.
--
-- The server leaves the car parked where it ends up (on the shoulder by the Wrens' driveway)
-- and sends this the car, its final pose and the timings. This client slides its own copy
-- of the car back up the road and drives it in: a steady cruise, then the blowout, a lurch,
-- and a slow, wobbling pull onto the shoulder. The camera rides in the driver's seat.
-- The server plays the engine, the bang and Casey's lines on the same clock.

local RunService = game:GetService("RunService")

local CameraController = require(script.Parent.CameraController)

local DriveIn = {}

export type Params = {
	Car: Model,
	End: CFrame, -- where the car comes to rest (its pivot)
	Seat: CFrame, -- the driver's eye, in the car's space
	Speed: number, -- studs per second while cruising
	Cruise: number, -- seconds of cruising before the tire goes
	Stop: number, -- seconds from the blowout to standing still
	Lane: number, -- how far left of the end pose the car drives, in studs
}

local BIND = "ToldDriveIn"
local playing = false

local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

function DriveIn.Play(p: Params)
	if playing then
		RunService:UnbindFromRenderStep(BIND)
	end
	local car = p.Car
	local finish = p.End
	-- The same pose with the tilt from the flat tyre taken out.
	local flat = CFrame.lookAt(finish.Position, finish.Position + finish.LookVector * Vector3.new(1, 0, 1))
	local forward = flat.LookVector
	local right = flat.RightVector
	local v = p.Speed
	local total = v * p.Cruise + v * p.Stop / 2

	local function poseAt(t: number): (CFrame, number)
		-- Distance still to go, and how far into the stop we are.
		local s, stopping = 0, 0
		if t < p.Cruise then
			s = -total + v * t
		else
			local u = math.min(t - p.Cruise, p.Stop)
			s = -v * p.Stop / 2 + v * u - v * u * u / (2 * p.Stop)
			stopping = u / p.Stop
		end
		local lateral = -p.Lane * (1 - smooth(stopping))
		-- After the bang: a pull to the left, caught, then a sag onto the bad corner.
		local wobble = 0
		if stopping > 0 then
			wobble = math.sin(stopping * math.pi * 3) * math.rad(4) * (1 - stopping)
		end
		-- Steering onto the shoulder: the slope of the sideways move against the forward one.
		local steer = math.atan(p.Lane * 6 * stopping / (p.Stop * v))
		local pos = flat.Position + forward * s + right * lateral
		local cf = CFrame.lookAt(pos, pos + forward) * CFrame.Angles(0, wobble - steer, 0)
		cf = cf:Lerp(CFrame.new(pos) * finish.Rotation, smooth(stopping))
		-- Road rumble while moving.
		local moving = if stopping > 0 then 1 - stopping else 1
		cf *= CFrame.new(0, math.sin(t * 17) * 0.02 * moving, 0)
		return cf, stopping
	end

	local startCF = poseAt(0)
	car:PivotTo(startCF)
	CameraController.SetOverride(startCF * p.Seat, 72, 40)

	-- Runs just before the camera each frame, so the car and the eye inside it never drift apart.
	playing = true
	local start = os.clock()
	local duration = p.Cruise + p.Stop
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value - 1, function()
		local t = os.clock() - start
		if t >= duration or not car.Parent then
			RunService:UnbindFromRenderStep(BIND)
			playing = false
			if car.Parent then
				car:PivotTo(finish)
				CameraController.MoveOverride(finish * p.Seat)
			end
			return
		end
		local cf, stopping = poseAt(t)
		car:PivotTo(cf)
		-- The driver's head lurches with the car after the bang.
		local jolt = if stopping > 0 and stopping < 0.35 then CFrame.Angles(0, 0, math.sin(t * 23) * 0.012) else CFrame.new()
		CameraController.MoveOverride(cf * p.Seat * jolt)
	end)
end

return DriveIn
