--!strict
-- Walk / sprint (Shift, limited stamina) / crouch (C or Ctrl). Freezes during cutscenes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local CameraController = require(script.Parent.CameraController)
local InputState = require(script.Parent.InputState)

local Movement = {}

local player = Players.LocalPlayer
local stamina = Config.StaminaMax
local exhausted = false
local crouchToggle = false

Movement.Blocked = false -- set while menus are open

function Movement.Stamina(): number
	return stamina / Config.StaminaMax
end

local function isDown(key: Enum.KeyCode): boolean
	return UserInputService:IsKeyDown(key)
end

-- C, or the CROUCH touch button.
function Movement.ToggleCrouch()
	crouchToggle = not crouchToggle
end

function Movement.IsCrouching(): boolean
	return crouchToggle
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.C then
		Movement.ToggleCrouch()
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local frozen = player:GetAttribute("Frozen") == true or player:GetAttribute("Hidden") ~= nil or Movement.Blocked
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local crouching = not frozen and (crouchToggle or isDown(Enum.KeyCode.LeftControl))
	local wantsSprint = not frozen and not crouching and moving and (isDown(Enum.KeyCode.LeftShift) or InputState.Sprint)

	if exhausted and stamina > Config.StaminaMax * 0.35 then
		exhausted = false
	end
	local sprinting = wantsSprint and not exhausted and stamina > 0
	if sprinting then
		stamina = math.max(0, stamina - dt)
		if stamina <= 0 then
			exhausted = true
		end
	else
		stamina = math.min(Config.StaminaMax, stamina + dt * Config.StaminaRegen)
	end

	CameraController.Crouching = crouching
	CameraController.Sprinting = sprinting

	if frozen then
		humanoid.WalkSpeed = 0
		humanoid.JumpHeight = 0
	elseif crouching then
		humanoid.WalkSpeed = Config.CrouchSpeed
		humanoid.JumpHeight = 0
	elseif sprinting then
		humanoid.WalkSpeed = Config.SprintSpeed
		humanoid.JumpHeight = Config.JumpHeight
	else
		humanoid.WalkSpeed = if exhausted then Config.WalkSpeed * 0.8 else Config.WalkSpeed
		humanoid.JumpHeight = Config.JumpHeight
	end
end)

function Movement.IsExhausted(): boolean
	return exhausted
end

return Movement
