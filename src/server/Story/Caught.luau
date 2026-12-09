--!strict
-- The moment he gets you: he's suddenly right there, the camera snaps to him, cut to black.

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Hiding = require(Server.Hiding)

type Session = Session.Session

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

return Caught
