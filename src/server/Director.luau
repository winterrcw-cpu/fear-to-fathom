--!strict
-- Server -> client bridge for everything the player sees and hears that isn't the world:
-- subtitles, objectives, phone, fades, choices, camera moves and ending screens.
-- `Ask` sends a command and yields until the client answers it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local DirectorRemote = Remotes.Get("Director")
local ReplyRemote = Remotes.Get("ChoiceMade")

local Director = {}

type Pending = { Player: Player, Thread: thread, Validate: ((any) -> boolean)? }
local pending: { [string]: Pending } = {}

function Director.Send(player: Player, command: string, payload: any?)
	DirectorRemote:FireClient(player, command, payload)
end

-- Sends a command and waits for the client's reply. Returns `default` on timeout.
function Director.Ask(player: Player, command: string, payload: { [string]: any }, timeout: number?, default: any?): any
	local id = HttpService:GenerateGUID(false)
	payload.Id = id
	local thread = coroutine.running()
	pending[id] = { Player = player, Thread = thread }
	DirectorRemote:FireClient(player, command, payload)
	if timeout then
		task.delay(timeout, function()
			local entry = pending[id]
			if entry then
				pending[id] = nil
				task.spawn(entry.Thread, default)
			end
		end)
	end
	return coroutine.yield()
end

function Director.CancelAll()
	table.clear(pending)
end

ReplyRemote.OnServerEvent:Connect(function(player: Player, id: any, value: any)
	if typeof(id) ~= "string" then
		return
	end
	local entry = pending[id]
	if not entry or entry.Player ~= player then
		return
	end
	pending[id] = nil
	task.spawn(entry.Thread, value)
end)

-- Convenience wrappers ------------------------------------------------------------------------

local function readTime(text: string): number
	return math.clamp(1.4 + #text * 0.05, 2, 7)
end

-- Shows a subtitle and waits for roughly as long as it takes to read.
function Director.Say(player: Player, speaker: string?, text: string, duration: number?)
	local d = duration or readTime(text)
	Director.Send(player, "Subtitle", { Speaker = speaker, Text = text, Duration = d })
	task.wait(d)
end

-- Same, but doesn't wait.
function Director.SayAsync(player: Player, speaker: string?, text: string, duration: number?)
	Director.Send(player, "Subtitle", { Speaker = speaker, Text = text, Duration = duration or readTime(text) })
end

function Director.Choice(player: Player, options: { string }, speaker: string?, prompt: string?, timeout: number?): number
	local answer = Director.Ask(player, "Choice", { Options = options, Speaker = speaker, Prompt = prompt, Timeout = timeout }, if timeout then timeout + 1 else nil, 0)
	if typeof(answer) ~= "number" then
		return 0
	end
	return math.clamp(math.floor(answer), 0, #options)
end

function Director.Fade(player: Player, toBlack: boolean, time: number?, wait: boolean?)
	Director.Send(player, "Fade", { Black = toBlack, Time = time or 1 })
	if wait ~= false then
		task.wait(time or 1)
	end
end

return Director
