--!strict
-- Client entry point: wires the camera, movement, interaction, UI and audio together and
-- carries out the server's Director commands.

local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local Audio = require(script.Audio)
local Effects = require(script.Effects)
local CameraController = require(script.CameraController)
local Movement = require(script.Movement)
local Interactor = require(script.Interactor)
local Ambient = require(script.Ambient)
local Livestock = require(script.Livestock)
local Soundscape = require(script.Soundscape)
local DriveIn = require(script.DriveIn)
local ViewModel = require(script.ViewModel)
local PassesClient = require(script.PassesClient)
local TouchControls = require(script.TouchControls)
local Hud = require(script.UI.Hud)
local Phone = require(script.UI.Phone)
local Screens = require(script.UI.Screens)

local menuAction = Remotes.Get("MenuAction")
local reply = Remotes.Get("ChoiceMade")

-- Hide Roblox's default UI (chat, player list, backpack, health).
task.spawn(function()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

CameraController.Start()
Ambient.Start()
Livestock.Start()

Hud.TouchMode = TouchControls.Active
Interactor.OnTargetChanged = function(prompt)
	Hud.SetPrompt(prompt)
	TouchControls.SetPrompt(prompt)
end

-- Game pass keys (G) and the touch buttons only work while actually playing.
local function inMenus(): boolean
	return Movement.Blocked or Screens.IsModal()
end
PassesClient.CanUseKeys = function()
	return not inMenus()
end
TouchControls.Start(inMenus)
Soundscape.Start(inMenus)

Screens.OnModalChanged = function(isModal)
	CameraController.MouseFree = isModal
	Interactor.Blocked = isModal
end

Screens.OnBegin = function()
	Movement.Blocked = false
	CameraController.SetOverride(nil)
	Hud.SetVisible(true)
	menuAction:FireServer("Start")
end

Screens.OnPlayAgain = function()
	menuAction:FireServer("Restart")
end

Screens.OnFilterToggled = Effects.SetEnabled
Screens.OnSensitivity = function(value)
	CameraController.Sensitivity = value
end

RunService.Heartbeat:Connect(function()
	Hud.SetStamina(Movement.Stamina())
end)

local function resetAll()
	Hud.Reset()
	Phone.Reset()
	Phone.Enabled = false
	Screens.Reset()
	Audio.StopAll()
	CameraController.SetOverride(nil)
	CameraController.SetHideView(nil)
	ViewModel.Reset()
end

local handlers: { [string]: (any) -> () } = {
	Subtitle = function(p)
		Hud.Subtitle(p.Speaker, p.Text, p.Duration)
	end,
	Objectives = function(p)
		Hud.SetObjectives(p)
	end,
	Notify = function(p)
		Hud.Notify(p.Text)
	end,
	Hint = function(p)
		Hud.Hint(p.Text, p.Duration)
	end,
	PhoneText = function(p)
		Phone.Enabled = true
		Phone.AddMessage(p.From, p.Text)
	end,
	PhoneCall = function(p)
		Phone.SetCall(if p then p.Caller else nil)
	end,
	Fade = function(p)
		Hud.Fade(p.Black, p.Time)
	end,
	Clock = function(p)
		Hud.Clock(p.Title, p.Subtitle, p.Duration)
	end,
	Narration = function(p)
		Hud.SetVisible(false)
		Screens.Narration(p.Lines, p.Title)
		Hud.SetVisible(true)
		reply:FireServer(p.Id, true)
	end,
	Choice = function(p)
		Screens.Choice(p.Options, p.Speaker, p.Prompt, p.Timeout, function(index)
			reply:FireServer(p.Id, index)
		end)
	end,
	HoldBreath = function(p)
		local ok = Screens.HoldBreath(p.Duration, p.Capacity)
		reply:FireServer(p.Id, ok)
	end,
	CaughtMenu = function(p)
		Hud.SetVisible(false)
		Screens.CaughtMenu(p.CanRetry == true, function(answer)
			if answer ~= "GiveUp" then
				Hud.SetVisible(true)
			end
			reply:FireServer(p.Id, answer)
		end)
	end,
	Passes = function(p)
		PassesClient.Update(p)
	end,
	Sound = function(p)
		Audio.Play(p.Name)
	end,
	Loop = function(p)
		Audio.Loop(p.Name, p.On, p.Fade)
	end,
	LookAt = function(p)
		CameraController.LookAt(p.Position, p.Time)
	end,
	CameraOverride = function(p)
		if p and p.CFrame then
			CameraController.SetOverride(p.CFrame, p.FOV, p.FreeLook)
		else
			CameraController.SetOverride(nil)
		end
	end,
	Shake = function(p)
		CameraController.Shake(p.Intensity, p.Duration)
	end,
	DriveIn = function(p)
		DriveIn.Play(p)
	end,
	SetView = function(p)
		CameraController.SetView(p.Yaw, p.Pitch)
	end,
	Hide = function(p)
		CameraController.SetHideView(if p then p.View else nil)
	end,
	Menu = function(p)
		Movement.Blocked = true
		Hud.SetVisible(false)
		if p.Camera then
			CameraController.SetOverride(p.Camera, 60, 3)
		end
		Screens.ShowMenu(true, p.Endings)
		Hud.Fade(false, 1.5)
	end,
	Ending = function(p)
		Hud.SetVisible(false)
		Audio.StopAll()
		Phone.SetOpen(false)
		Phone.SetCall(nil)
		Screens.ShowEnding(p.Id, p.Unlocked)
	end,
	Reset = function()
		resetAll()
	end,
}

Remotes.Get("Director").OnClientEvent:Connect(function(command: string, payload: any)
	local handler = handlers[command]
	if handler then
		task.spawn(handler, payload)
	else
		warn("[TOLD IN THE DARK] Unknown director command:", command)
	end
end)

-- Start black; the menu fades in when the server sends it.
Hud.Fade(true, 0)
Hud.SetVisible(false)
Movement.Blocked = true
menuAction:FireServer("MenuReady")
