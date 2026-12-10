--!strict
-- Phones and tablets: drag anywhere that isn't a button to look around, move with Roblox's
-- thumbstick, and use these buttons for everything the keyboard does.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local InputState = require(script.Parent.InputState)
local Movement = require(script.Parent.Movement)
local ViewModel = require(script.Parent.ViewModel)
local Interactor = require(script.Parent.Interactor)
local PassesClient = require(script.Parent.PassesClient)
local Phone = require(script.Parent.UI.Phone)
local Kit = require(script.Parent.UI.Kit)

local TouchControls = {}

local player = Players.LocalPlayer

-- Touch screen and no keyboard: a phone or tablet.
TouchControls.Active = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local promptShowing = false

function TouchControls.SetPrompt(prompt: string?)
	promptShowing = prompt ~= nil
end

local function makeButton(parent: Instance, text: string, size: number, position: UDim2): TextButton
	return Kit.new("TextButton", {
		Name = text,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.fromRGB(14, 14, 16),
		BackgroundTransparency = 0.45,
		Font = Kit.FontBold,
		TextSize = if size > 70 then 16 else 12,
		TextColor3 = Color3.fromRGB(235, 232, 224),
		Text = text,
		Parent = parent,
	}, {
		Kit.new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Kit.new("UIStroke", { Color = Color3.fromRGB(235, 232, 224), Transparency = 0.6, Thickness = 1.5 }),
	})
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

-- `isBlocked` says when menus or cutscenes have the screen (the buttons hide then).
function TouchControls.Start(isBlocked: () -> boolean)
	if not TouchControls.Active then
		return
	end

	-- Looking around: any drag that didn't start on a button or the thumbstick.
	local dragging: { [InputObject]: boolean } = {}
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.Touch and not processed then
			dragging[input] = true
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging[input] then
			InputState.AddLook(Vector2.new(input.Delta.X, input.Delta.Y))
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		dragging[input] = nil
	end)

	local gui = Kit.Screen("ToldTouch", 15)
	-- Laid out round Roblox's jump button in the bottom-right corner.
	local use = makeButton(gui, "USE", 88, UDim2.new(1, -190, 1, -120))
	local run = makeButton(gui, "RUN", 64, UDim2.new(1, -80, 1, -200))
	local crouch = makeButton(gui, "CROUCH", 64, UDim2.new(1, -160, 1, -230))
	local light = makeButton(gui, "LIGHT", 64, UDim2.new(1, -80, 1, -280))
	local phone = makeButton(gui, "PHONE", 64, UDim2.new(1, -240, 1, -230))
	local unseen = makeButton(gui, "UNSEEN", 64, UDim2.new(1, -160, 1, -310))

	use.Activated:Connect(function()
		Interactor.Use()
	end)
	run.InputBegan:Connect(function(input)
		if isPress(input) then
			InputState.Sprint = true
		end
	end)
	run.InputEnded:Connect(function(input)
		if isPress(input) then
			InputState.Sprint = false
		end
	end)
	crouch.Activated:Connect(function()
		Movement.ToggleCrouch()
	end)
	light.Activated:Connect(function()
		ViewModel.ToggleFlashlight()
	end)
	phone.Activated:Connect(function()
		Phone.Toggle()
	end)
	unseen.Activated:Connect(function()
		PassesClient.UseVanish()
	end)

	RunService.Heartbeat:Connect(function()
		local blocked = isBlocked() or player:GetAttribute("Frozen") == true
		gui.Enabled = not blocked
		if blocked then
			InputState.Sprint = false
		end
		use.Visible = promptShowing
		light.Visible = player:GetAttribute("HasFlashlight") == true
		light.BackgroundTransparency = if ViewModel.FlashlightOn() then 0.15 else 0.45
		phone.Visible = Phone.Enabled
		crouch.BackgroundTransparency = if Movement.IsCrouching() then 0.15 else 0.45
		unseen.Visible = PassesClient.Enabled("Vanish")
		unseen.BackgroundColor3 = if player:GetAttribute("Vanished") then Color3.fromRGB(60, 80, 120) else Color3.fromRGB(14, 14, 16)
	end)
end

return TouchControls
