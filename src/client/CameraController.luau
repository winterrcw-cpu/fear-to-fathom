--!strict
-- Locked first-person camera with head bob, crouch, cutscene look-ats, scripted overrides
-- (menu shot, peephole), the peek-through-the-slats view while hiding, and screen shake.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local InputState = require(script.Parent.InputState)

local CameraController = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local yaw, pitch = 0, 0
local MAX_PITCH = math.rad(80)

-- Free-look offsets used while the camera is overridden or hiding.
local offYaw, offPitch = 0, 0

local override: { CFrame: CFrame, FOV: number?, FreeLook: number? }? = nil
local hideView: CFrame? = nil

local lookTween: { FromYaw: number, FromPitch: number, ToYaw: number, ToPitch: number, Start: number, Time: number }? = nil

local shakeIntensity, shakeUntil, shakeTotal = 0, 0, 1
local bobTime = 0
local crouchOffset = 0
local fovBoost = 0
local menuDrift = 0

CameraController.MouseFree = false -- set by UI while menus/choices are open
CameraController.Crouching = false
CameraController.Sprinting = false
CameraController.Sensitivity = Config.MouseSensitivity

local function wrapAngle(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

function CameraController.SetView(newYaw: number, newPitch: number?)
	yaw = newYaw
	pitch = newPitch or 0
	lookTween = nil
end

function CameraController.LookAt(position: Vector3, time: number)
	local eye = camera.CFrame.Position
	local dir = (position - eye)
	if dir.Magnitude < 0.01 then
		return
	end
	dir = dir.Unit
	local toYaw = math.atan2(-dir.X, -dir.Z)
	local toPitch = math.asin(math.clamp(dir.Y, -1, 1))
	-- Take the short way round.
	local delta = wrapAngle(toYaw - yaw)
	lookTween = {
		FromYaw = yaw,
		FromPitch = pitch,
		ToYaw = yaw + delta,
		ToPitch = math.clamp(toPitch, -MAX_PITCH, MAX_PITCH),
		Start = os.clock(),
		Time = math.max(time, 0.05),
	}
end

-- Moves the current override without resetting where the player has looked within it (for a
-- camera riding in a moving car).
function CameraController.MoveOverride(cf: CFrame)
	if override then
		override.CFrame = cf
	end
end

function CameraController.SetOverride(cf: CFrame?, fov: number?, freeLook: number?)
	if cf then
		override = { CFrame = cf, FOV = fov, FreeLook = freeLook }
	else
		override = nil
	end
	offYaw, offPitch = 0, 0
end

function CameraController.SetHideView(cf: CFrame?)
	hideView = cf
	offYaw, offPitch = 0, 0
end

function CameraController.IsHiding(): boolean
	return hideView ~= nil
end

function CameraController.Shake(intensity: number, duration: number)
	shakeIntensity = intensity
	shakeTotal = math.max(duration, 0.01)
	shakeUntil = os.clock() + duration
end

local function getRoot(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function hideCharacter(character: Model)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = 1
		end
	end
end

local lastLookSent = 0
local lastLook = Vector3.zero

local function update(dt: number)
	camera.CameraType = Enum.CameraType.Scriptable

	-- Mouse
	if CameraController.MouseFree then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end
	-- Mouse movement, plus touch drags on phones and tablets.
	local touchLook = InputState.TakeLook() * 1.3
	local delta = if CameraController.MouseFree then Vector2.zero else UserInputService:GetMouseDelta() + touchLook
	local k = 0.0045 * CameraController.Sensitivity

	if lookTween then
		local a = math.clamp((os.clock() - lookTween.Start) / lookTween.Time, 0, 1)
		local e = 1 - (1 - a) ^ 3
		yaw = lookTween.FromYaw + (lookTween.ToYaw - lookTween.FromYaw) * e
		pitch = lookTween.FromPitch + (lookTween.ToPitch - lookTween.FromPitch) * e
		if a >= 1 then
			lookTween = nil
		end
	elseif override or hideView then
		local limit = math.rad(if hideView then 38 else ((override and override.FreeLook) or 6))
		offYaw = math.clamp(offYaw - delta.X * k, -limit, limit)
		offPitch = math.clamp(offPitch - delta.Y * k, -limit * 0.6, limit * 0.6)
	else
		yaw -= delta.X * k
		pitch = math.clamp(pitch - delta.Y * k, -MAX_PITCH, MAX_PITCH)
	end

	local character = player.Character
	local root = getRoot()
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character then
		hideCharacter(character)
	end

	local fov = Config.FieldOfView
	local cf: CFrame

	if hideView then
		cf = hideView * CFrame.Angles(0, offYaw, 0) * CFrame.Angles(offPitch, 0, 0)
		-- Slow, shallow breathing.
		cf *= CFrame.new(0, math.sin(os.clock() * 1.6) * 0.025, 0)
	elseif override then
		menuDrift += dt
		cf = override.CFrame
			* CFrame.Angles(0, offYaw + math.sin(menuDrift * 0.2) * 0.01, 0)
			* CFrame.Angles(offPitch + math.sin(menuDrift * 0.27) * 0.006, 0, 0)
		fov = override.FOV or fov
	elseif root then
		if humanoid then
			humanoid.AutoRotate = false
		end
		if not root.Anchored then
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
		end
		-- Crouch and bob.
		local targetCrouch = if CameraController.Crouching then Config.CrouchCameraDrop else 0
		crouchOffset += (targetCrouch - crouchOffset) * math.min(dt * 10, 1)
		local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local speed = velocity.Magnitude
		local grounded = humanoid and humanoid.FloorMaterial ~= Enum.Material.Air
		local amp = 0
		if speed > 0.5 and grounded then
			bobTime += dt * speed * 0.75
			amp = if CameraController.Sprinting then Config.HeadBobSprint else Config.HeadBobWalk
		else
			bobTime += dt * 0.6
		end
		local bob = CFrame.new(math.cos(bobTime * 0.5) * amp * 1.4, math.abs(math.sin(bobTime * 0.5)) * amp * 2, 0)
		-- Gentle idle sway so it never feels like a security camera.
		local sway = CFrame.Angles(math.sin(os.clock() * 0.8) * 0.0025, 0, math.sin(os.clock() * 0.5) * 0.0035)
		local eye = root.Position + Vector3.new(0, 1.55 - crouchOffset, 0)
		cf = CFrame.new(eye) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * bob * sway
		local targetBoost = if CameraController.Sprinting and speed > 1 then 5 else 0
		fovBoost += (targetBoost - fovBoost) * math.min(dt * 6, 1)
		fov += fovBoost
	else
		cf = camera.CFrame
	end

	-- Shake
	local now = os.clock()
	if now < shakeUntil then
		local s = shakeIntensity * ((shakeUntil - now) / shakeTotal)
		cf *= CFrame.Angles((math.random() - 0.5) * 0.05 * s, (math.random() - 0.5) * 0.05 * s, (math.random() - 0.5) * 0.03 * s)
	end

	camera.CFrame = cf
	camera.Focus = cf
	camera.FieldOfView = fov

	-- Tell the server roughly where we're looking (used for "did you see him?" moments).
	if now - lastLookSent > 0.2 then
		local look = cf.LookVector
		if (look - lastLook).Magnitude > 0.02 then
			lastLook = look
			Remotes.Get("MenuAction"):FireServer("Look", look)
		end
		lastLookSent = now
	end
end

function CameraController.Start()
	RunService:BindToRenderStep("ToldCamera", Enum.RenderPriority.Camera.Value + 1, update)
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
		if root then
			local _, y = root.CFrame:ToOrientation()
			yaw, pitch = y, 0
		end
	end)
end

return CameraController
