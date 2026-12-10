--!strict
-- Chapter 2: Evening. The Wrens' phone rings: Ed Pruitt from the next farm, who hasn't seen
-- Walt or June in a week and wants to know about their hired man. Then a truck parks at the
-- end of the driveway and kills its lights. Lock up and go to bed.

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Audio = require(Server.Audio)
local Vehicles = require(Server.Map.Vehicles)
local Telephone = require(script.Parent.Telephone)

type Session = Session.Session

local function pruitt(S: Session)
	S:Freeze(true)
	Telephone.Call(S, "Ed Pruitt")
	task.wait(0.6)
	S:Say("Pruitt", "Walt? That you?")
	local c = S:Choice({ "\"No, I'm... my name's Casey. My car broke down out front.\"", "\"The Wrens aren't here.\"" })
	if c == 1 then
		S:Say("Pruitt", "Broke down. Huh. This is Ed Pruitt, next farm over. I seen the lights on, figured Walt and June were finally back.")
	else
		S:Say("Pruitt", "Ain't here. Well. This is Ed Pruitt, next farm over. I seen the lights on and got my hopes up.")
	end
	S:Say("Pruitt", "Ain't seen either one of 'em in near a week. Their truck's just sittin' in the yard.")
	S:Say("Pruitt", "Sheriff was by Tuesday asking after that hired man of theirs. Dale. Tall fella. Wears a straw hat. Never says much.")
	if S.Flags.SawFigure then
		S:Choice({ "\"I saw a man in a straw hat. Out by the trees, when I got here.\"" })
		S:Say("Pruitt", "...")
		S:Say("Pruitt", "You lock them doors, hear me? Both of 'em. And you don't open up for him.")
	else
		S:Choice({ "\"I haven't seen anybody.\"" })
		S:Say("Pruitt", "Good. If he comes around, don't you open that door.")
	end
	S:Say("Pruitt", "Power goes out here if you look at it funny. Walt keeps a generator in the back of the barn.")
	S:Say("Pruitt", "I'd come over, but I can't drive at night no more. I'll ring the sheriff again first thing. Night, now.")
	S:Choice({ "\"Night.\"" })
	Telephone.Hangup(S)
	S:Freeze(false)
end

local function machine(S: Session)
	local phone = S.Refs.Landline :: BasePart
	S:Say("Answering machine", "You've reached Walt and June. We're out in the barn, probably. Leave us a message.")
	Audio.Play("MachineBeep", phone)
	task.wait(0.8)
	S:Say("Pruitt", "Walt, it's Ed. Seen your lights on.")
	S:Say("Pruitt", "Sheriff was by again asking about that hired man of yours. Dale. Says another car turned up out on 9.")
	S:Say("Pruitt", "...Call me back, would you. I don't like it.")
	Audio.Play("MachineBeep", phone, 0.6)
end

return function(S: Session)
	local R = S.Refs
	S:Loop("HouseHum", true)
	workspace:SetAttribute("FarmMood", "Night")
	task.wait(4)

	-- The phone rings ---------------------------------------------------------------------------
	S:Think("...Is that their phone?")
	S:Objective("ring", "Answer the phone")
	if Telephone.Ring(S, 24) then
		pruitt(S)
		S:Complete("ring")
	else
		S:Complete("ring")
		machine(S)
		task.wait(0.5)
		S:Think("Dale. The hired man.")
	end
	S.Flags.HeardAboutDale = true

	-- The truck appears at the end of the driveway.
	local truck = R.StrangerTruck
	truck.Model.Parent = workspace:FindFirstChild("Map")
	Vehicles.SetHeadlights(truck, true)
	local idle = truck.Model:FindFirstChild("Hood") :: BasePart
	Audio.Loop("TruckIdle", idle, true)

	task.wait(1.5)
	S:Think("A week. Nobody's seen them in a week.")
	S:Think("I'm locking every door in this house.")

	-- Lock up -------------------------------------------------------------------------------
	S:SetObjectives({
		{ Id = "front", Text = "Lock the front door" },
		{ Id = "side", Text = "Lock the kitchen side door" },
		{ Id = "curtains", Text = "Close the living room curtains" },
	})

	local function waitLocked(id: string, objective: string)
		local door = S:Door(id)
		while not (door.Locked and not door.IsOpen) do
			door.Changed.Event:Wait()
		end
		S:Complete(objective)
	end

	local function curtains()
		local window = R.Glass.LivingWindow
		S:Await(window, "Close the curtains")
		S:Freeze(true)
		local truckPos = (truck.Model:GetPivot()).Position + Vector3.new(0, 3, 0)
		S:LookAt(truckPos, 1.2)
		S:Think("...Is that a truck at the end of the driveway?")
		S:Think("Right behind my car. Engine's running. Nobody gets out.")
		task.wait(1.5)
		Vehicles.SetHeadlights(truck, false)
		Audio.Loop("TruckIdle", idle, false)
		S:Sound("Stinger")
		task.wait(0.6)
		S:Think("It just... turned its lights off.")
		R.CurtainL.Size = Vector3.new(2.9, 6.8, 0.2)
		R.CurtainL.Position = Vector3.new(-25.3, R.CurtainL.Position.Y, -19.3)
		R.CurtainR.Size = Vector3.new(2.9, 6.8, 0.2)
		R.CurtainR.Position = Vector3.new(-22.7, R.CurtainR.Position.Y, -19.3)
		S:Freeze(false)
		S:Complete("curtains")
		S.Flags.SawTruck = true
		task.wait(1)
		S:Think("Maybe it's someone stopping to help. They saw my hazards.")
		S:ThinkAsync("...Then why'd they turn their lights off?")
	end

	S:All({
		function()
			waitLocked("Front", "front")
		end,
		function()
			waitLocked("Side", "side")
		end,
		curtains,
	})

	task.wait(1)
	S:Hint("The kitchen phone works. You can call the sheriff any time.", 7)
	S:Objective("bed", "Go to bed")
	S:Await(R.GuestBed, "Go to sleep", S:HandsFree())
	S:Freeze(true)
	S:Fade(true, 2)
	S:Loop("HouseHum", false)
	-- Lights out except the hallway.
	for _, l in R.HouseLights do
		if l.Part.Name ~= "HallLightW" then
			l.Light.Enabled = false
			if l.Part.Material == Enum.Material.Neon then
				l.Part.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	R.PorchLight.Light.Enabled = true
	S:Freeze(false)
end
