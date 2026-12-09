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

local TAUNTS = {
	"Come on out. I just wanna talk.",
	"I saw your little red car. Real nice.",
	"Walt's grandkid, huh? You got his eyes. I saw 'em from the trees.",
	"Nobody's coming out here. You know that, right?",
	"I've been real patient.",
	"I been sleeping in that barn all week. Your granddad never even noticed.",
	"I just need the truck keys. That's all. Then I'm gone.",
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
			i = i % #order + 1
			S:SayAsync("Man", order[i])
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
		if playerSpotKey() ~= key then
			Audio.Play("DoorOpen", spot.Front.Position + Vector3.new(0, 4, 0), 0.6)
			task.wait(1.4)
			S:SayAsync("Man", "Hm.", 1.2)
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
			S:SayAsync("Man", "...There's a light in there.", 2)
			task.wait(1)
			return "Caught"
		end
		if held ~= true then
			task.wait(0.4)
			S:SayAsync("Man", "There you are.", 2)
			task.wait(0.6)
			return "Caught"
		end
		S:SayAsync("Man", "...", 1.5)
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
			S:SayAsync("Man", "There you are!", 1.5)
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
					S:SayAsync("Man", "I saw that.", 1.5)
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

	local route = ROUTES[entry] or ROUTES.Window
	local searchStart = os.clock()
	local laps = 0
	local caught = false
	while S.Alive and not caught and laps < 2 and os.clock() - searchStart < 170 do
		laps += 1
		for _, step in route do
			if go(step.Node) == "Caught" then
				caught = true
				break
			end
			if step.Check and checkSpot(step.Check) == "Caught" then
				caught = true
				break
			end
			task.wait(0.4)
		end
		-- Only go round again if the player wasn't hiding the whole time.
		if not caught and playerSpotKey() and S.Flags.SurvivedCheck then
			break
		end
	end
	task.cancel(taunting)

	if caught then
		Caught.Play(S)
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
		S:Say("Man", "...!")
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
		S:Say("Deputy", "Hey. Hey, you're okay. You called in about the man at the door?")
		S:Say("Deputy", "We've got two more cars coming. He won't get far on foot.")
		task.wait(1)
		S:Fade(true, 3)
		return "BlueLights"
	end

	-- Nobody's coming. He gives up, takes Grandpa's truck and leaves.
	S:Say("Man", "...Fine. Keep your secrets.")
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
	Audio.Play("TruckIdle", R.GrandpaTruck.Parts.Hood.Position)
	task.wait(2)
	R.GrandpaTruck.Model.Parent = nil
	S:Think("An engine. Grandpa's truck.")
	S:Think("I'm not moving. Not until it's light out.")
	S:Fade(true, 4)
	Atmosphere.Apply("Dawn")
	S:Clock("6:52 AM", "Saturday", 3)
	return "LongNight"
end
