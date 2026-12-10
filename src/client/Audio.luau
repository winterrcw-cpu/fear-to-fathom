--!strict
-- 2D sounds (stingers, UI, phone) and looping ambience/music, played only for this player.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local Audio = {}

local folder = Instance.new("Folder")
folder.Name = "ToldAudio"
folder.Parent = SoundService

local loops: { [string]: Sound } = {}

local function make(name: string): Sound?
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
	sound.Parent = folder
	return sound
end

-- How far a world sound carries. It plays at full volume out to a quarter of `range`, then
-- fades to nothing at `range` (default: 10 and 150 studs, about right for an animal).
local function setRange(sound: Sound, range: number?)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = if range then range / 4 else 10
	sound.RollOffMaxDistance = range or 150
end

-- A one-off sound out in the world at `position` (animals, coyotes, creaks, boots).
function Audio.PlayAt(name: string, position: Vector3, volumeScale: number?, pitch: number?, range: number?)
	local sound = make(name)
	if not sound then
		return
	end
	local holder = Instance.new("Attachment")
	holder.Name = name
	holder.Position = position
	holder.Parent = workspace.Terrain
	sound.Parent = holder
	sound.Looped = false
	setRange(sound, range)
	if volumeScale then
		sound.Volume *= volumeScale
	end
	sound.PlaybackSpeed *= pitch or 1
	sound:Play()
	sound.Ended:Once(function()
		holder:Destroy()
	end)
	task.delay(30, function()
		if holder.Parent then
			holder:Destroy()
		end
	end)
end

-- A one-off sound that moves with `part` (Dale's whistling, his lantern). Returns it, so it
-- can be cut short with Audio.Fade.
function Audio.PlayOn(name: string, part: BasePart, volumeScale: number?, pitch: number?, range: number?): Sound?
	local sound = make(name)
	if not sound then
		return nil
	end
	sound.Parent = part
	sound.Looped = false
	setRange(sound, range)
	if volumeScale then
		sound.Volume *= volumeScale
	end
	sound.PlaybackSpeed *= pitch or 1
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(30, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
	return sound
end

-- Fades a playing sound out and gets rid of it.
function Audio.Fade(sound: Sound, time: number)
	local tween = TweenService:Create(sound, TweenInfo.new(time), { Volume = 0 })
	tween:Play()
	tween.Completed:Once(function()
		sound:Destroy()
	end)
end

function Audio.Play(name: string, volumeScale: number?)
	local sound = make(name)
	if not sound then
		return
	end
	if volumeScale then
		sound.Volume *= volumeScale
	end
	sound.Looped = false
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(30, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

function Audio.Loop(name: string, on: boolean, fade: number?)
	local existing = loops[name]
	local time = fade or 1.5
	if on then
		if existing then
			return
		end
		local sound = make(name)
		if not sound then
			return
		end
		local target = sound.Volume
		sound.Looped = true
		sound.Volume = 0
		sound:Play()
		TweenService:Create(sound, TweenInfo.new(time), { Volume = target }):Play()
		loops[name] = sound
	elseif existing then
		loops[name] = nil
		local tween = TweenService:Create(existing, TweenInfo.new(time), { Volume = 0 })
		tween:Play()
		tween.Completed:Once(function()
			existing:Destroy()
		end)
	end
end

function Audio.StopAll()
	for name in loops do
		Audio.Loop(name, false, 0.5)
	end
end

return Audio
