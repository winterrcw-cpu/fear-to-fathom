--!strict
-- Hinged doors that swing open/closed and (optionally) lock.
-- Both the player (via Interaction) and the stalker (via Doors.Open) use them.

local TweenService = game:GetService("TweenService")

local Interaction = require(script.Parent.Interaction)
local Audio = require(script.Parent.Audio)
local Build = require(script.Parent.Map.Build)

export type Door = {
	Id: string,
	Model: Model,
	Panel: BasePart,
	Hinge: CFrame,
	Width: number,
	Height: number,
	OpenAngle: number, -- radians
	IsOpen: boolean,
	Locked: boolean,
	Lockable: boolean,
	Busy: boolean,
	Angle: NumberValue,
	Changed: BindableEvent,
	-- Return false (and optionally a message) to refuse a player's attempt to open.
	CanOpen: ((player: Player) -> (boolean, string?))?,
	-- Return false to refuse locking/unlocking.
	CanLock: ((player: Player) -> (boolean, string?))?,
	-- What the player thinks when they try it while it's locked (default "It's locked.").
	LockedMessage: string?,
	LockParts: { BasePart },
}

export type DoorSpec = {
	Id: string,
	Parent: Instance,
	Hinge: Vector3, -- floor point at the hinge edge
	Direction: Vector3, -- unit vector from hinge towards the latch edge, when closed
	Width: number,
	Height: number,
	OpenAngle: number, -- degrees; sign picks the swing side
	Color: Color3?,
	Lockable: boolean?,
	Locked: boolean?,
	StartOpen: boolean?,
	Thickness: number?,
	Peephole: boolean?,
}

local Doors = {}
Doors.All = {} :: { [string]: Door }

-- Feedback hook set by the story so doors can show "It's locked." etc.
Doors.Feedback = nil :: ((player: Player, message: string) -> ())?

local function say(player: Player, message: string)
	if Doors.Feedback then
		Doors.Feedback(player, message)
	end
end

local function updatePrompts(door: Door)
	if door.Locked and not door.IsOpen then
		Interaction.SetPrompt(door.Panel, "Locked")
	else
		Interaction.SetPrompt(door.Panel, if door.IsOpen then "Close door" else "Open door")
	end
	for _, part in door.LockParts do
		Interaction.SetPrompt(part, if door.Locked then "Unlock" else "Lock")
	end
end

local function swing(door: Door, open: boolean, speed: number?)
	if door.Busy or door.IsOpen == open then
		return
	end
	door.Busy = true
	door.IsOpen = open
	updatePrompts(door)
	Audio.Play(if open then "DoorOpen" else "DoorClose", door.Panel)
	local target = if open then door.OpenAngle else 0
	local tween = TweenService:Create(
		door.Angle,
		TweenInfo.new(speed or 0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ Value = target }
	)
	tween:Play()
	tween.Completed:Wait()
	door.Busy = false
	door.Changed:Fire()
end

function Doors.Create(spec: DoorSpec): Door
	local thickness = spec.Thickness or 0.35
	local dir = spec.Direction.Unit
	local yaw = math.atan2(-dir.Z, dir.X)
	local hinge = CFrame.new(spec.Hinge) * CFrame.Angles(0, yaw, 0)
	local color = spec.Color or Color3.fromRGB(122, 92, 66)

	local model = Build.Model(spec.Id .. "Door", spec.Parent)
	local w, h = spec.Width - 0.1, spec.Height - 0.05
	local function local_(x: number, y: number, z: number): CFrame
		return hinge * CFrame.new(x, y, z)
	end

	local panel = Build.Part({
		Name = "Panel",
		Size = Vector3.new(w, h, thickness),
		CFrame = local_(w / 2 + 0.05, h / 2, 0),
		Color = color,
		Material = Enum.Material.Wood,
		Parent = model,
	})
	model.PrimaryPart = panel

	-- Knobs on both sides.
	for _, side in { 1, -1 } do
		Build.Part({
			Name = "Knob",
			Size = Vector3.new(0.3, 0.3, 0.3),
			Shape = Enum.PartType.Ball,
			CFrame = local_(w - 0.35, 3.4, side * (thickness / 2 + 0.15)),
			Color = Color3.fromRGB(190, 170, 120),
			Material = Enum.Material.Metal,
			CanQuery = false,
			Parent = model,
		})
	end

	local lockParts = {}
	if spec.Lockable then
		-- Thumb-turn deadbolt on the inside (+Z local) and a keyhole on the outside.
		local thumb = Build.Part({
			Name = "Deadbolt",
			Size = Vector3.new(0.35, 0.5, 0.25),
			CFrame = local_(w - 0.35, 4.4, thickness / 2 + 0.12),
			Color = Color3.fromRGB(200, 180, 120),
			Material = Enum.Material.Metal,
			Parent = model,
		})
		local keyhole = Build.Part({
			Name = "Keyhole",
			Size = Vector3.new(0.35, 0.5, 0.25),
			CFrame = local_(w - 0.35, 4.4, -(thickness / 2 + 0.12)),
			Color = Color3.fromRGB(200, 180, 120),
			Material = Enum.Material.Metal,
			Parent = model,
		})
		table.insert(lockParts, thumb)
		table.insert(lockParts, keyhole)
	end

	if spec.Peephole then
		Build.Part({
			Name = "Peephole",
			Size = Vector3.new(thickness + 0.12, 0.4, 0.4),
			Shape = Enum.PartType.Cylinder,
			CFrame = local_(w / 2, 5.2, 0) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(40, 40, 40),
			Material = Enum.Material.Metal,
			Parent = model,
		})
	end

	local angle = Instance.new("NumberValue")
	angle.Name = "Angle"
	angle.Parent = model

	local changed = Instance.new("BindableEvent")
	changed.Name = "Changed"
	changed.Parent = model

	local door: Door = {
		Id = spec.Id,
		Model = model,
		Panel = panel,
		Hinge = hinge,
		Width = spec.Width,
		Height = spec.Height,
		OpenAngle = math.rad(spec.OpenAngle),
		IsOpen = false,
		Locked = spec.Locked == true,
		Lockable = spec.Lockable == true,
		Busy = false,
		Angle = angle,
		Changed = changed,
		CanOpen = nil,
		CanLock = nil,
		LockParts = lockParts,
	}

	-- Rotate the whole model about the hinge whenever the angle changes.
	local closedPivot = hinge:ToObjectSpace(model:GetPivot())
	angle.Changed:Connect(function(value: number)
		model:PivotTo(hinge * CFrame.Angles(0, value, 0) * closedPivot)
	end)

	if spec.StartOpen then
		door.IsOpen = true
		angle.Value = door.OpenAngle
	end

	Interaction.Register(panel, "Open door", function(player)
		if door.Busy then
			return
		end
		if not door.IsOpen then
			if door.Locked then
				Audio.Play("DoorLocked", panel)
				say(player, door.LockedMessage or "It's locked.")
				return
			end
			if door.CanOpen then
				local ok, message = door.CanOpen(player)
				if not ok then
					if message then
						say(player, message)
					end
					return
				end
			end
		end
		swing(door, not door.IsOpen)
	end)

	for _, part in lockParts do
		Interaction.Register(part, "Lock", function(player)
			if door.Busy then
				return
			end
			if door.IsOpen then
				say(player, "I need to close it first.")
				return
			end
			if door.CanLock then
				local ok, message = door.CanLock(player)
				if not ok then
					if message then
						say(player, message)
					end
					return
				end
			end
			Doors.SetLocked(door.Id, not door.Locked)
		end)
	end

	updatePrompts(door)
	Doors.All[spec.Id] = door
	return door
end

function Doors.Get(id: string): Door
	local door = Doors.All[id]
	assert(door, "No door named " .. id)
	return door
end

function Doors.Open(id: string, speed: number?)
	local door = Doors.Get(id)
	swing(door, true, speed)
end

function Doors.Close(id: string, speed: number?)
	local door = Doors.Get(id)
	swing(door, false, speed)
end

function Doors.SetLocked(id: string, locked: boolean)
	local door = Doors.Get(id)
	if door.Locked == locked then
		return
	end
	door.Locked = locked
	Audio.Play("Lock", door.Panel)
	updatePrompts(door)
	door.Changed:Fire()
end

-- Closed, unlocked doors near `position` (used by the stalker to open doors as he walks).
function Doors.ClosedNear(position: Vector3, radius: number): { Door }
	local found = {}
	for _, door in Doors.All do
		if not door.IsOpen and not door.Busy and door.Panel.Parent then
			local centre = door.Hinge * CFrame.new(door.Width / 2, 0, 0)
			local flat = Vector3.new(centre.X - position.X, 0, centre.Z - position.Z)
			if flat.Magnitude <= radius then
				table.insert(found, door)
			end
		end
	end
	return found
end

function Doors.Clear()
	table.clear(Doors.All)
end

return Doors
