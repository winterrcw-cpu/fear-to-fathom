--!strict
-- Chapter 2: Evening. Gran calls. A truck parks at the end of the driveway and kills its lights.
-- Lock up and go to bed.

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Audio = require(Server.Audio)
local Vehicles = require(Server.Map.Vehicles)
local Telephone = require(script.Parent.Telephone)

type Session = Session.Session

return function(S: Session)
	local R = S.Refs
	S:Loop("HouseHum", true)
	task.wait(3)

	-- Gran's call -------------------------------------------------------------------------
	S:Sound("PhoneRing")
	S:Notify("Incoming call: Gran")
	S:Choice({ "Answer" }, "Gran", "Incoming call")
	S:Freeze(true)
	Telephone.Call(S, "Gran")
	S:Say("Gran", "Hi, honey! Did you find everything okay?")
	local c = S:Choice({ "\"Yeah, everything's fine.\"", "\"I think I saw someone by the trees earlier.\"" })
	if c == 2 then
		S.Flags.ToldGran = true
		S:Say("Gran", "By the trees? Hm. Probably one of the Dobson boys cutting through to the creek again.")
		S:Say("Gran", "Lock up tonight anyway, would you? Humor an old woman.")
	else
		S:Say("Gran", "Good. You're a lifesaver, you know that?")
	end
	S:Say("Gran", "The power's been flickering all week. If it goes out, the generator in the barn's got gas in it.")
	c = S:Choice({ "\"Pull the cord, right?\"", "\"I kind of remember how.\"" })
	if c == 1 then
		S:Say("Gran", "That's right. Grandpa says give it a good yank.")
	else
		S:Say("Gran", "Gas in, pull the cord. You'll be fine.")
	end
	S:Say("Gran", "They won't let me stay with him tonight, so I'm at the motel. The phone number's on the fridge.")
	S:Say("Gran", "Love you, sweetie.")
	S:Choice({ "\"Love you too, Gran.\"", "\"Night, Gran.\"" })
	Telephone.Hangup(S)
	S:Freeze(false)

	-- The truck appears while she's talking.
	local truck = R.StrangerTruck
	truck.Model.Parent = workspace:FindFirstChild("Map")
	Vehicles.SetHeadlights(truck, true)
	local idle = truck.Model:FindFirstChild("Hood") :: BasePart
	Audio.Loop("TruckIdle", idle, true)

	task.wait(1.5)
	S:Think("It's way too quiet out here.")
	Telephone.Enable(S)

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
		S:Think("Engine's running. Nobody gets out.")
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
		S:Think("It's nothing. People pull over to make phone calls all the time.")
		S:ThinkAsync("...Do they?")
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
	S:Hint("There's a phone in the kitchen if you need it.", 6)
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
