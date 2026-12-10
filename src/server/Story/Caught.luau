--!strict
-- The moment he gets you: he's suddenly right there, the camera snaps to him, cut to black.
-- Then the player chooses what happens next:
--   Revive   get back up where they fell (the Second Wind game pass)
--   Retry    start this part of the night over from its checkpoint
--   GiveUp   take the "Caught" ending

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Server = script.Parent.Parent
local GamePasses = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GamePasses"))
local Session = require(Server.Session)
local Hiding = require(Server.Hiding)
local Director = require(Server.Director)
local Passes = require(Server.Passes)
local Map = require(Server.Map)

type Session = Session.Session

export type Choice = "Revive" | "Retry" | "GiveUp"

local Caught = {}

function Caught.Play(S: Session)
	local man = S:GetStalker()
	S:Freeze(true)
	Hiding.Force(S.Player, S.Refs.HideSpots)
	S:Loop("ChaseMusic", false)
	S:Loop("DreadDrone", false)
	S:Loop("Heartbeat", false)
	local root = S:Root()
	if root and man.Spawned then
		local pos = root.Position
		local dir = (man.Root.Position - pos) * Vector3.new(1, 0, 1)
		if dir.Magnitude < 0.1 then
			dir = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		end
		local standAt = pos + dir.Unit * 2.4
		man:Teleport(Vector3.new(standAt.X, pos.Y - 3.1, standAt.Z), pos)
		task.wait()
		S:LookAt(man.Head.Position, 0.15)
	end
	S:Sound("Stinger")
	S:Shake(1.2, 0.8)
	task.wait(0.8)
	S:Fade(true, 0.05)
	task.wait(1)
end

-- Plays the catch, then asks the player what to do. `canRetry` is false where there's no
-- checkpoint to go back to.
function Caught.Resolve(S: Session, canRetry: boolean): Choice
	Caught.Play(S)
	S.Flags.Paused = true
	local choice: Choice = "GiveUp"
	while S.Alive do
		Passes.Push(S.Player)
		local answer = Director.Ask(S.Player, "CaughtMenu", { CanRetry = canRetry }, 900, "GiveUp")
		if answer == "Revive" then
			-- Refused if they don't own the pass or have none left; the menu comes back.
			if Passes.UseRevive(S.Player) then
				choice = "Revive"
				break
			end
		elseif answer == "Retry" and canRetry then
			choice = "Retry"
			break
		else
			choice = "GiveUp"
			break
		end
	end
	S.Flags.Paused = nil
	return choice
end

-- Back into the game after a revive or retry: lights up, controls back.
function Caught.Resume(S: Session)
	S:Loop("DreadDrone", true, 2)
	S:Freeze(false)
	S:Fade(false, 1.2)
end

-- Second Wind: the player gets up where they were, he's sent to the far side of the house
-- (or yard), and for a few seconds he can't see them.
function Caught.Revive(S: Session)
	local man = S:GetStalker()
	local pos = S:Position()
	local inside = S:InHouse()
	local farthest: Vector3? = nil
	local bestDistance = -1
	for _, p in S.Refs.Graph.Nodes do
		if Map.InZone(S.Refs.HouseBounds, p) == inside then
			local d = (p - pos).Magnitude
			if d > bestDistance then
				farthest, bestDistance = p, d
			end
		end
	end
	if farthest and man.Spawned then
		man:Teleport(farthest, pos)
	end
	Passes.MakeInvisible(S.Player, GamePasses.Revive.GraceSeconds, false)
	Caught.Resume(S)
	S:Notify(string.format("%s  ·  %d left tonight", GamePasses.Revive.Name, Passes.RevivesLeft(S.Player)))
end

return Caught
