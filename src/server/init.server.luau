--!strict
-- Server entry point: builds the farm, manages the single player's playthrough,
-- shows the menu, runs the story and handles restarts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Map = require(script.Map)
local Atmosphere = require(script.Atmosphere)
local Interaction = require(script.Interaction)
local Director = require(script.Director)
local Doors = require(script.Doors)
local Session = require(script.Session)
local Story = require(script.Story)
local Progress = require(script.Progress)
local Passes = require(script.Passes)

Players.CharacterAutoLoads = false

-- Character defaults (the client fine-tunes speed for sprinting/crouching).
StarterPlayer.CharacterWalkSpeed = Config.WalkSpeed
StarterPlayer.CharacterUseJumpPower = false
StarterPlayer.CharacterJumpHeight = Config.JumpHeight
StarterPlayer.EnableMouseLockOption = false
StarterPlayer.CameraMaxZoomDistance = 0.5
StarterPlayer.CameraMinZoomDistance = 0.5
StarterPlayer.AutoJumpEnabled = false

Atmosphere.Setup()
Atmosphere.Apply("Dusk")
local refs = Map.Build()

local activePlayer: Player? = nil
local session: Session.Session? = nil
local running = false

local ATTRIBUTES = { "Hidden", "HeldItem", "Frozen", "HasFlashlight", "LookVector" }

local function resetAttributes(player: Player)
	for _, name in ATTRIBUTES do
		player:SetAttribute(name, nil)
	end
end

local function showMenu(player: Player)
	Director.Send(player, "Menu", { Endings = Progress.List(player), Camera = refs.Spawns.Menu })
end

local function teardown()
	if session then
		session:Destroy()
		session = nil
	end
	if activePlayer then
		Passes.ClearInvisible(activePlayer)
	end
	running = false
	Interaction.Clear()
	Director.CancelAll()
	Doors.Feedback = nil
end

local function finish(player: Player, endingId: string)
	Progress.Unlock(player, endingId)
	Director.Send(player, "Ending", { Id = endingId, Unlocked = Progress.List(player) })
	running = false
end

local function startStory(player: Player)
	if running then
		return
	end
	if session and session.Ended then
		return
	end
	running = true
	Passes.ResetNight(player)
	local s = Session.new(player, refs)
	session = s
	s:Spawn(function()
		local ending = Story.Run(s)
		if s.Alive then
			s.Ended = true
			finish(player, ending)
		end
	end)
end

local function restart(player: Player)
	teardown()
	Director.Send(player, "Reset")
	Director.Send(player, "Fade", { Black = true, Time = 0.3 })
	task.wait(0.4)
	refs = Map.Build()
	Atmosphere.Apply("Dusk")
	resetAttributes(player)
	player:LoadCharacter()
	showMenu(player)
end

local function onPlayerAdded(player: Player)
	if activePlayer and activePlayer.Parent and activePlayer ~= player then
		player:Kick("TOLD IN THE DARK is a single-player story. Please join a new server.")
		return
	end
	if activePlayer == player then
		return -- already set up
	end
	activePlayer = player
	resetAttributes(player)
	Progress.Load(player)
	Passes.Load(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.BreakJointsOnDeath = false
		humanoid.RequiresNeck = false
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end)
	player:LoadCharacter()
	-- Give the client a moment to build its UI before the menu command arrives.
	task.delay(1, function()
		if player.Parent and not running then
			showMenu(player)
			Passes.Push(player)
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)

Players.PlayerRemoving:Connect(function(player: Player)
	if player == activePlayer then
		teardown()
		activePlayer = nil
		refs = Map.Build()
		Atmosphere.Apply("Dusk")
	end
end)

Remotes.Get("MenuAction").OnServerEvent:Connect(function(player: Player, action: any, value: any)
	if player ~= activePlayer then
		return
	end
	if action == "Start" then
		startStory(player)
	elseif action == "Restart" then
		restart(player)
	elseif action == "MenuReady" then
		if not running then
			showMenu(player)
		end
		Passes.Push(player)
	elseif action == "Flashlight" then
		if session then
			session.FlashlightOn = value == true
		end
	elseif action == "Look" then
		if typeof(value) == "Vector3" and math.abs(value.Magnitude - 1) < 0.1 then
			player:SetAttribute("LookVector", value)
		end
	end
end)

-- Game pass perks used during play (buying them is done from the client).
Remotes.Get("PassAction").OnServerEvent:Connect(function(player: Player, action: any)
	if player ~= activePlayer then
		return
	end
	if action == "Vanish" then
		-- Only while the night is actually being played, not in menus or cutscenes.
		local s = session
		if not (running and s and s.Alive and not s.Ended) or player:GetAttribute("Frozen") == true then
			return
		end
		local ok, why = Passes.TryVanish(player)
		if not ok and why == "Cooldown" then
			Director.Send(player, "Notify", { Text = "Unseen is still recharging" })
		end
	end
end)

-- Studio "Play" can start before PlayerAdded is connected.
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
