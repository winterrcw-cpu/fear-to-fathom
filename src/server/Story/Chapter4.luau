--!strict
-- Chapter 4: He's inside. Hide, stay quiet, hold your breath when he's close.
-- Returns "BlueLights" (you called the sheriff), "LongNight" (you didn't) or "Caught".

local Server = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Session = require(Server.Session)
local Director = require(Server.Director)
local Audio = require(Server.Audio)
local Atmosphere = require(Server.Atmosphere)
local Doors = require(Server.Doors)
local Hiding = require(Server.Hiding)
local Caught = require(script.Parent.Caught)

type Session = Session.Session

type Step = { Node: string, Check: string? }

-- Search orders. `Check` names a hiding spot (refs.HideSpots key) he looks into.
local ROUTES: { [string]: { Step } } = {
	Window = {
		{ Node = "G_Center" },
		{ Node = "G_Wardrobe", Check = "Guest" },
		{ Node = "H_Guest" },
		{ Node = "B_Center" },
		{ Node = "LR_Center" },
		{ Node = "K_Counter" },
		{ Node = "K_Pantry", Check = "Pantry" },
		{ Node = "H_Gran" },
		{ Node = "R_Center" },
		{ Node = "R_Wardrobe", Check = "Gran" },
	},
	Front = {
		{ Node = "LR_Front" },
		{ Node = "LR_Center" },
		{ Node = "K_West" },
		{ Node = "K_Pantry", Check = "Pantry" },
		{ Node = "H_Gran" },
		{ Node = "R_Center" },
		{ Node = "R_Wardrobe", Check = "Gran" },
		{ Node = "B_Center" },
		{ Node = "G_Center" },
		{ Node = "G_Wardrobe", Check = "Guest" },
	},
	Side = {
		{ Node = "K_Side" },
		{ Node = "K_Pantry", Check = "Pantry" },
		{ Node = "K_Counter" },
		{ Node = "LR_Center" },
		{ Node = "H_Guest" },
		{ Node = "G_Center" },
		{ Node = "G_Wardrobe", Check = "Guest" },
		{ Node = "B_Center" },
		{ Node = "R_Center" },
		{ Node = "R_Wardrobe", Check = "Gran" },
	},
}

-- Where a retry puts things back: the player in a bedroom away from where he got in, him
-- just inside.
local CHECKPOINTS: { [string]: { Spot: string, Look: string, Him: string, HimFace: string } } = {
	Window = { Spot = "R_Center", Look = "R_Wardrobe", Him = "G_Window", HimFace = "G_Center" },
	Front = { Spot = "R_Center", Look = "R_Wardrobe", Him = "LR_Front", HimFace = "LR_Center" },
	Side = { Spot = "G_Center", Look = "G_Wardrobe", Him = "K_Side", HimFace = "K_West" },
}

local TAUNTS = {
	"Come on out, darlin'. I just wanna talk.",
	"I saw your little red car. Real nice. Shame about the tire.",
	"Walt and June didn't like hide and seek neither.",
	"Nobody's coming out here. You know that, right?",
	"You went in my room. I know you did. You touched my things.",
	"Them nails took me all afternoon, you know. Just for you.",
	"I got a picture of you already. I want one more.",
}

type Outcome = "Caught" | "Survived"

return function(S: Session, entry: string): string
	local R = S.Refs
	local man = S:GetStalker()
	local spots = R.HideSpots
	local flashlight = function()
		return S.FlashlightOn
	end

	S:Loop("DreadDrone", true, 2)
	S:Hint("Hide in a wardrobe or the pantry. Turn your flashlight off.", 7)
	man.Light.Enabled = true
	man.OpenExterior = true
	man:SetSpeed(Config.StalkerSearchSpeed)

	-- If he came through a door, give him a moment to step in.
	if entry == "Front" then
		man:GoTo("Porch")
		man:MoveTo(R.Graph.Nodes.LR_Front)
	elseif entry == "Side" then
		man:GoTo("SideOut")
		man:MoveTo(R.Graph.Nodes.K_Side)
	else
		task.wait(1.5)
	end

	local taunting = S:Spawn(function()
		local order = table.clone(TAUNTS)
		local i = 0
		while S.Alive do
			task.wait(math.random(9, 14))
			if not S.Flags.Paused then
				i = i % #order + 1
				S:SayAsync("Dale", order[i])
			end
		end
	end)

	local function playerSpotKey(): string?
		local key = Hiding.SpotFor(S.Player, spots)
		return key
	end

	-- Checks one hiding spot. Returns "Caught" if the player was in it and gave themselves away.
	local function checkSpot(key: string): Outcome
		local spot = spots[key]
		man:Face(spot.Front.Position)
		task.wait(0.6)
		-- Empty, or the player's in there but he can't see them (Unseen pass).
		if playerSpotKey() ~= key or S.Player:GetAttribute("Invisible") then
			Audio.Play("DoorOpen", spot.Front.Position + Vector3.new(0, 4, 0), 0.6)
			task.wait(1.4)
			S:SayAsync("Dale", "Hm.", 1.2)
			return "Survived"
		end
		-- He's right outside the slats.
		S:Loop("Heartbeat", true)
		local held = Director.Ask(S.Player, "HoldBreath", {
			Duration = Config.BreathRequired,
			Capacity = Config.BreathCapacity,
		}, Config.BreathCapacity + 5, false)
		S:Loop("Heartbeat", false)
		if S.FlashlightOn then
			S:SayAsync("Dale", "...There's a light in there.", 2)
			task.wait(1)
			return "Caught"
		end
		if held ~= true then
			task.wait(0.4)
			S:SayAsync("Dale", "There you are.", 2)
			task.wait(0.6)
			return "Caught"
		end
		S:SayAsync("Dale", "...", 1.5)
		task.wait(1.5)
		S.Flags.SurvivedCheck = true
		return "Survived"
	end

	-- Walks to a node, chasing the player if he spots them on the way.
	local function go(node: string): Outcome
		while S.Alive do
			local sawPlayer = false
			man:GoTo(node, {
				StopIf = function()
					if man:CanSee(S.Player, S.FlashlightOn) then
						sawPlayer = true
						return true
					end
					return false
				end,
			})
			if not sawPlayer then
				return "Survived"
			end
			S:Loop("ChaseMusic", true)
			S:SayAsync("Dale", "There you are!", 1.5)
			local result = man:Chase(S.Player, flashlight, 4)
			S:Loop("ChaseMusic", false, 2)
			if result == "Caught" then
				return "Caught"
			elseif result == "SawHide" then
				-- He watched you get in. He knows exactly where you are.
				local key = playerSpotKey()
				if key then
					man:GoTo(spots[key].SearchPoint)
					man:Face(spots[key].Front.Position)
					S:SayAsync("Dale", "I saw that.", 1.5)
					task.wait(0.8)
				end
				return "Caught"
			end
			-- Lost them. If they're hidden now, he heard something nearby.
			local key = playerSpotKey()
			if key and (spots[key].SearchPoint - man.Root.Position).Magnitude < 22 then
				man:GoTo(spots[key].SearchPoint)
				if checkSpot(key) == "Caught" then
					return "Caught"
				end
			end
		end
		return "Survived"
	end

	-- Caught: revive where they are, go back to the checkpoint, or end it.
	local function afterCaught(): "Continue" | "Restart" | "End"
		local choice = Caught.Resolve(S, true)
		if choice == "Revive" then
			Caught.Revive(S)
			return "Continue"
		elseif choice == "Retry" then
			local c = CHECKPOINTS[entry] or CHECKPOINTS.Window
			local nodes = R.Graph.Nodes
			S:Teleport(CFrame.lookAt(nodes[c.Spot] + Vector3.new(0, 3.2, 0), nodes[c.Look] + Vector3.new(0, 3.2, 0)))
			man:Teleport(nodes[c.Him], nodes[c.HimFace])
			man:SetSpeed(Config.StalkerSearchSpeed)
			S.Flags.SurvivedCheck = nil
			Caught.Resume(S)
			S:Hint("Hide in a wardrobe or the pantry. Turn your flashlight off.", 6)
			return "Restart"
		end
		return "End"
	end

	-- He walks his route, checking hiding spots on the way, up to twice round.
	local route = ROUTES[entry] or ROUTES.Window
	local searchStart = os.clock()
	local laps = 1
	local index = 1
	local caught = false
	while S.Alive do
		if index > #route then
			-- Only go round again if the player wasn't hiding the whole time.
			if laps >= 2 or os.clock() - searchStart >= 170 or (playerSpotKey() and S.Flags.SurvivedCheck) then
				break
			end
			laps += 1
			index = 1
		end
		local step = route[index]
		index += 1
		local outcome = go(step.Node)
		if outcome ~= "Caught" and step.Check then
			outcome = checkSpot(step.Check)
		end
		if outcome == "Caught" then
			local after = afterCaught()
			if after == "End" then
				caught = true
				break
			elseif after == "Restart" then
				searchStart, laps, index = os.clock(), 1, 1
			end
		else
			task.wait(0.4)
		end
	end
	task.cancel(taunting)

	if caught then
		-- (The catch itself was played in afterCaught.)
		return "Caught"
	end

	S:Loop("DreadDrone", false, 3)
	if S.Flags.CalledSheriff then
		-- Blue lights in the driveway.
		local police = R.PoliceCar
		police.Model.Parent = workspace:FindFirstChild("Map")
		local lights = R.PoliceLights
		S:Spawn(function()
			local on = true
			while S.Alive do
				lights.Red.Enabled = on
				lights.Blue.Enabled = not on
				on = not on
				task.wait(0.35)
			end
		end)
		Audio.Play("Siren", police.Parts.Body)
		S:Sound("Siren")
		task.wait(1.5)
		S:Say("Dale", "...!")
		man:SetSpeed(Config.StalkerChaseSpeed)
		S:Spawn(function()
			-- Out the way he came in.
			if entry == "Window" then
				man:GoTo("G_Window")
			elseif entry == "Side" then
				Doors.SetLocked("Side", false)
				man:GoTo("SideOut")
			else
				Doors.SetLocked("Front", false)
				man:GoTo("Porch")
			end
			man:Despawn()
		end)
		task.wait(4)
		Doors.SetLocked("Front", false)
		S:Say("Deputy", "Hollis County Sheriff's Department! Anybody in here?")
		S:Objective("out", "Come out")
		local start = os.clock()
		S:WaitUntil(function()
			return not S.Player:GetAttribute("Hidden") or os.clock() - start > 25
		end)
		S:Say("Deputy", "Hey. Hey, you're okay. You're the one who called from the Wren place?")
		S:Say("Deputy", "We've got two more cars coming. He won't get far on foot.")
		if S.Flags.FoundTrophies then
			S:Choice({ "\"There's a room in the barn. You need to see what's in it.\"" })
			S:Say("Deputy", "...Show me.")
		end
		task.wait(1)
		S:Fade(true, 3)
		return "BlueLights"
	end

	-- Nobody's coming. He gives up, takes Walt's truck and leaves.
	S:Say("Dale", "...Fine. You keep hidin'. I know where you broke down.")
	man:SetSpeed(Config.StalkerWalkSpeed)
	S:Spawn(function()
		man:GoTo("LR_Front")
		Doors.SetLocked("Front", false)
		Doors.Open("Front", 0.6)
		man:GoTo("Porch")
		man:GoTo("FrontEast")
		man:Despawn()
	end)
	task.wait(12)
	Audio.Play("TruckIdle", R.WaltTruck.Parts.Hood.Position)
	task.wait(2)
	R.WaltTruck.Model.Parent = nil
	S:Think("An engine. Walt's truck.")
	S:Think("I'm not moving. Not until it's light out.")
	S:Fade(true, 4)
	Atmosphere.Apply("Dawn")
	S:Sound("Rooster")
	S:Clock("6:52 AM", "Saturday", 3)
	return "LongNight"
end
