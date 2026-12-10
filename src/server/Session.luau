--!strict
-- One playthrough. Holds the story state and wraps the helpers the chapters use, so the
-- chapter scripts read like a screenplay. Destroying a session cancels every thread it made.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local Director = require(script.Parent.Director)
local Interaction = require(script.Parent.Interaction)
local Doors = require(script.Parent.Doors)
local Map = require(script.Parent.Map)
local Stalker = require(script.Parent.Stalker)

local Session = {}
Session.__index = Session

export type Objective = { Id: string, Text: string, Done: boolean }

export type Session = typeof(setmetatable(
	{} :: {
		Player: Player,
		Refs: { [string]: any },
		Flags: { [string]: any },
		Alive: boolean,
		Threads: { thread },
		Connections: { RBXScriptConnection },
		ObjectiveList: { Objective },
		Held: string?,
		FlashlightOn: boolean,
		Stalker: Stalker.Stalker?,
		Ended: boolean,
	},
	Session
))

function Session.new(player: Player, refs: { [string]: any }): Session
	return setmetatable({
		Player = player,
		Refs = refs,
		Flags = {},
		Alive = true,
		Threads = {},
		Connections = {},
		ObjectiveList = {},
		Held = nil,
		FlashlightOn = false,
		Stalker = nil,
		Ended = false,
	}, Session)
end

-- Threads ------------------------------------------------------------------------------------

function Session.Spawn(self: Session, fn: (...any) -> ...any, ...: any): thread
	local t = task.spawn(fn, ...)
	table.insert(self.Threads, t)
	return t
end

function Session.Delay(self: Session, seconds: number, fn: () -> ()): thread
	local t = task.delay(seconds, fn)
	table.insert(self.Threads, t)
	return t
end

function Session.Connect(self: Session, signal: RBXScriptSignal, fn: (...any) -> ()): RBXScriptConnection
	local c = signal:Connect(fn)
	table.insert(self.Connections, c)
	return c
end

-- Waits until `check()` is true, polling every `interval` seconds.
function Session.WaitUntil(self: Session, check: () -> boolean, interval: number?)
	while self.Alive and not check() do
		task.wait(interval or 0.2)
	end
end

-- Runs several task functions at once and returns when all have finished.
function Session.All(self: Session, fns: { () -> () })
	local remaining = #fns
	local thread = coroutine.running()
	local waiting = false
	for _, fn in fns do
		self:Spawn(function()
			fn()
			remaining -= 1
			if remaining == 0 and waiting then
				task.spawn(thread)
			end
		end)
	end
	if remaining > 0 then
		waiting = true
		coroutine.yield()
	end
end

function Session.Destroy(self: Session)
	self.Alive = false
	local current = coroutine.running()
	for _, t in self.Threads do
		if t ~= current and coroutine.status(t) ~= "dead" then
			pcall(task.cancel, t)
		end
	end
	for _, c in self.Connections do
		c:Disconnect()
	end
	if self.Stalker then
		self.Stalker:Destroy()
		self.Stalker = nil
	end
	Director.CancelAll()
end

-- Dialogue & UI --------------------------------------------------------------------------------

function Session.Say(self: Session, speaker: string?, text: string, duration: number?)
	if self.Alive then
		Director.Say(self.Player, speaker, text, duration)
	end
end

function Session.SayAsync(self: Session, speaker: string?, text: string, duration: number?)
	if self.Alive then
		Director.SayAsync(self.Player, speaker, text, duration)
	end
end

-- Casey's own thoughts / lines.
function Session.Think(self: Session, text: string, duration: number?)
	self:Say("Casey", text, duration)
end

function Session.ThinkAsync(self: Session, text: string, duration: number?)
	self:SayAsync("Casey", text, duration)
end

function Session.Choice(self: Session, options: { string }, speaker: string?, prompt: string?, timeout: number?): number
	if not self.Alive then
		return 0
	end
	local previous = Interaction.Locked
	Interaction.Locked = true
	local answer = Director.Choice(self.Player, options, speaker, prompt, timeout)
	Interaction.Locked = previous
	return answer
end

function Session.Notify(self: Session, text: string)
	Director.Send(self.Player, "Notify", { Text = text })
end

function Session.Hint(self: Session, text: string, duration: number?)
	Director.Send(self.Player, "Hint", { Text = text, Duration = duration or 6 })
end

function Session.Text(self: Session, from: string, text: string)
	Director.Send(self.Player, "PhoneText", { From = from, Text = text })
end

function Session.Fade(self: Session, black: boolean, time: number?)
	Director.Fade(self.Player, black, time)
end

function Session.Clock(self: Session, title: string, subtitle: string?, hold: number?)
	Director.Send(self.Player, "Clock", { Title = title, Subtitle = subtitle, Duration = hold or 3 })
	task.wait(hold or 3)
end

function Session.Narration(self: Session, lines: { string }, title: string?)
	Director.Ask(self.Player, "Narration", { Lines = lines, Title = title }, 120, true)
end

function Session.Sound(self: Session, name: string)
	Director.Send(self.Player, "Sound", { Name = name })
end

function Session.Loop(self: Session, name: string, on: boolean, fade: number?)
	Director.Send(self.Player, "Loop", { Name = name, On = on, Fade = fade })
end

function Session.LookAt(self: Session, position: Vector3, time: number?)
	Director.Send(self.Player, "LookAt", { Position = position, Time = time or 0.8 })
	task.wait(time or 0.8)
end

function Session.CameraOverride(self: Session, cf: CFrame?, fov: number?, freeLook: number?)
	Director.Send(self.Player, "CameraOverride", { CFrame = cf, FOV = fov, FreeLook = freeLook })
end

function Session.Shake(self: Session, intensity: number, duration: number)
	Director.Send(self.Player, "Shake", { Intensity = intensity, Duration = duration })
end

-- Freezes movement and interaction (for cutscenes and conversations).
function Session.Freeze(self: Session, frozen: boolean)
	self.Player:SetAttribute("Frozen", frozen)
	Interaction.Locked = frozen
end

-- Objectives ------------------------------------------------------------------------------------

local function pushObjectives(self: Session)
	local list = {}
	for _, o in self.ObjectiveList do
		table.insert(list, { Text = o.Text, Done = o.Done })
	end
	Director.Send(self.Player, "Objectives", list)
end

function Session.SetObjectives(self: Session, list: { { Id: string, Text: string } })
	self.ObjectiveList = {}
	for _, o in list do
		table.insert(self.ObjectiveList, { Id = o.Id, Text = o.Text, Done = false })
	end
	pushObjectives(self)
end

function Session.Objective(self: Session, id: string, text: string)
	self:SetObjectives({ { Id = id, Text = text } })
end

function Session.UpdateObjective(self: Session, id: string, text: string)
	for _, o in self.ObjectiveList do
		if o.Id == id then
			o.Text = text
		end
	end
	pushObjectives(self)
end

function Session.Complete(self: Session, id: string)
	for _, o in self.ObjectiveList do
		if o.Id == id then
			o.Done = true
		end
	end
	pushObjectives(self)
end

function Session.ClearObjectives(self: Session)
	self.ObjectiveList = {}
	pushObjectives(self)
end

-- Items ---------------------------------------------------------------------------------------

function Session.Hold(self: Session, item: string?)
	self.Held = item
	self.Player:SetAttribute("HeldItem", item)
	if item and Items[item] then
		self:Notify(Items[item].DisplayName)
	end
end

function Session.IsHolding(self: Session, item: string): boolean
	return self.Held == item
end

-- A filter for Interaction.Await: only succeed while holding `item`.
function Session.Needs(self: Session, item: string, message: string?): (Player) -> boolean
	return function()
		if self.Held == item then
			return true
		end
		if message then
			self:ThinkAsync(message)
		end
		return false
	end
end

-- A filter that refuses while the player's hands are full.
function Session.HandsFree(self: Session): (Player) -> boolean
	return function()
		if self.Held == nil then
			return true
		end
		self:ThinkAsync("My hands are full.")
		return false
	end
end

function Session.Await(_self: Session, inst: Instance, prompt: string, filter: ((Player) -> boolean)?): Player
	return Interaction.Await(inst, prompt, filter)
end

-- World -------------------------------------------------------------------------------------

function Session.Root(self: Session): BasePart?
	local character = self.Player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Session.Position(self: Session): Vector3
	local root = self:Root()
	return if root then root.Position else Vector3.zero
end

function Session.InHouse(self: Session): boolean
	return Map.InZone(self.Refs.HouseBounds, self:Position())
end

function Session.InZone(self: Session, zone: { Min: Vector3, Max: Vector3 }): boolean
	return Map.InZone(zone, self:Position())
end

function Session.Near(self: Session, position: Vector3, radius: number): boolean
	local p = self:Position()
	return Vector2.new(p.X - position.X, p.Z - position.Z).Magnitude <= radius
end

-- Is the player looking roughly at `position` (cosine threshold) with nothing in the way?
function Session.LookingAt(self: Session, position: Vector3, threshold: number?): boolean
	local look = self.Player:GetAttribute("LookVector")
	local character = self.Player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if typeof(look) ~= "Vector3" or not head then
		return false
	end
	local offset = position - head.Position
	if look:Dot(offset.Unit) < (threshold or 0.9) then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { character :: Instance }
	for _, g in self.Refs.Glass do
		table.insert(ignore, g)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(head.Position, offset * 0.97, params)
	return hit == nil or (self.Stalker ~= nil and hit.Instance:IsDescendantOf(self.Stalker.Model))
end

function Session.Teleport(self: Session, cf: CFrame)
	local character = self.Player.Character
	if character then
		character:PivotTo(cf)
		local _, yaw = cf:ToOrientation()
		Director.Send(self.Player, "SetView", { Yaw = yaw, Pitch = 0 })
	end
end

function Session.Power(self: Session, on: boolean)
	self.Flags.Power = on
	local lights = table.clone(self.Refs.HouseLights)
	table.insert(lights, self.Refs.PorchLight)
	for _, l in lights do
		l.Light.Enabled = on
		if l.Part.Material == Enum.Material.Neon or l.Part.Material == Enum.Material.SmoothPlastic then
			l.Part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	if not on then
		self.Refs.TVLight.Brightness = 0
		self.Refs.TVScreen.Material = Enum.Material.Glass
		self.Refs.TVScreen.Color = Color3.fromRGB(18, 20, 22)
		self.Refs.MicrowaveLight.Enabled = false
	end
end

function Session.Door(_self: Session, id: string): Doors.Door
	return Doors.Get(id)
end

-- Creates the stalker on first use.
function Session.GetStalker(self: Session): Stalker.Stalker
	if not self.Stalker then
		local ignore = {}
		for _, g in self.Refs.Glass do
			table.insert(ignore, g)
		end
		self.Stalker = Stalker.new(self.Refs.Graph, function()
			return self.Alive
		end, ignore)
	end
	return self.Stalker :: Stalker.Stalker
end

function Session.PlayerCharacter(self: Session): Model?
	return self.Player.Character
end

return Session
