--!strict
-- Creates (server) or waits for (client) every RemoteEvent the game uses.
-- Server -> client UI traffic goes through "Director"; client -> server answers
-- come back through the other events.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"Director", -- server -> client: UI / camera / sound commands  (command: string, payload: any)
	"Interact", -- client -> server: player pressed interact on an object
	"ChoiceMade", -- client -> server: answer to a dialogue choice
	"BreathResult", -- client -> server: result of the hold-breath check
	"MenuAction", -- client -> server: main menu / ending screen buttons
	"PassAction", -- client -> server: use a game pass perk (e.g. "Vanish")
}

local Remotes = {}

local folder: Folder
if RunService:IsServer() then
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Remotes.Get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
