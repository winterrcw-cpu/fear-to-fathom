--!strict
-- 3D sounds that happen somewhere in the world (knocks, doors, glass).
-- 2D sounds and music are played by the client (see client/Audio).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local Audio = {}

local function makeSound(name: string, parent: Instance): Sound?
	local def = Sounds[name]
	if not def or def.Id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = def.Id
	sound.Volume = def.Volume
	sound.Looped = def.Looped == true
	sound.PlaybackSpeed = def.Speed or 1
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 140
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.Parent = parent
	return sound
end

-- Plays a one-shot sound at a part or a position.
function Audio.Play(name: string, at: BasePart | Vector3, volumeScale: number?)
	local parent: BasePart
	if typeof(at) == "Vector3" then
		local holder = Instance.new("Part")
		holder.Name = "SoundAt"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.one
		holder.Position = at
		holder.Parent = workspace
		Debris:AddItem(holder, 12)
		parent = holder
	else
		parent = at
	end
	local sound = makeSound(name, parent)
	if not sound then
		return
	end
	if volumeScale then
		sound.Volume *= volumeScale
	end
	sound:Play()
	Debris:AddItem(sound, 12)
end

-- Starts or stops a looping sound attached to a part.
function Audio.Loop(name: string, part: BasePart, on: boolean)
	local existing = part:FindFirstChild(name)
	if on then
		if existing then
			return
		end
		local sound = makeSound(name, part)
		if sound then
			sound.Looped = true
			sound:Play()
		end
	elseif existing then
		existing:Destroy()
	end
end

return Audio
