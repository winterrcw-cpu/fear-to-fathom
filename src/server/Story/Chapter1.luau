--!strict
-- Chapter 1: Arrival. Dusk. Get inside, settle in, do Gran's chores.
-- Somewhere in here, someone watches from the treeline.

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Audio = require(Server.Audio)
local Atmosphere = require(Server.Atmosphere)
local Doors = require(Server.Doors)

type Session = Session.Session

return function(S: Session)
	local R = S.Refs

	-- Locked-door feedback that knows about the spare key.
	Doors.Feedback = function(_, message)
		if message == "It's locked." and not S.Flags.HasKey then
			S:ThinkAsync("Locked. Gran said she'd leave the key somewhere obvious.")
		else
			S:ThinkAsync(message)
		end
	end
	local needKey = function(): (boolean, string?)
		if S.Flags.HasKey then
			return true
		end
		return false, "I need the key for this."
	end
	S:Door("Front").CanLock = needKey
	S:Door("Side").CanLock = needKey

	S:Loop("NightAmbience", true)
	S:Loop("WindAmbience", true)
	S:Teleport(R.Spawns.Start)
	task.wait(0.5)
	S:Fade(false, 3)

	S:Think("Three hours of gravel roads. Finally.")
	S:Objective("bag", "Grab your bag from the trunk")
	S:Await(R.CarTrunk, "Open trunk", S:HandsFree())
	S:Hold("Bag")
	S:Complete("bag")

	-- Getting in: the key is under the mat.
	S:Objective("inside", "Get inside the house")
	S:Spawn(function()
		S:Await(R.Doormat, "Lift the doormat")
		S.Flags.HasKey = true
		R.Doormat.CFrame = R.Doormat.CFrame * CFrame.new(0, 0, 0.8) * CFrame.Angles(math.rad(4), 0, 0)
		S:Notify("Found: Spare key")
		S:ThinkAsync("Under the mat. Real secure, Gran.")
		S:UpdateObjective("inside", "Unlock the front door")
	end)
	S:WaitUntil(function()
		return S:InHouse()
	end)
	S:Complete("inside")
	task.wait(0.6)
	S:ThinkAsync("Smells like Gran's house. Coffee and old books.")

	S:Objective("drop", "Put your bag in the guest room")
	S:Await(R.GuestBed, "Drop bag", S:Needs("Bag", "I should grab my bag first."))
	S:Hold(nil)
	R.BagOnBed.Transparency = 0
	S:Complete("drop")

	task.wait(1.5)
	S:Text("Gran", "Hi sweetie! Did you make it ok? Grandpa's surgery is first thing tomorrow.")
	task.wait(2.5)
	S:Text("Gran", "Could you feed Biscuit, shut the hens in before dark, and bring in some wood? Supposed to get cold tonight. Love you!!")
	S:Hint("Press TAB to check your phone", 6)
	task.wait(2.5)
	S:Think("Biscuit, hens, firewood. Got it.")

	S:SetObjectives({
		{ Id = "cat", Text = "Feed Biscuit" },
		{ Id = "hens", Text = "Shut the hens in the coop" },
		{ Id = "wood", Text = "Bring in firewood (0/2)" },
	})

	local function feedCat()
		S:Await(R.CatFood, "Take cat food", S:HandsFree())
		R.CatFood.Transparency = 1
		S:Hold("CatFood")
		S:Await(R.CatBowl, "Fill the bowl", S:Needs("CatFood"))
		Audio.Play("PourFood", R.CatBowl)
		S:Hold(nil)
		R.CatFood.Transparency = 0
		R.CatBowlFood.Transparency = 0
		S:Complete("cat")
		S:ThinkAsync("Biscuit? ...Here, kitty kitty.")
		task.wait(4)
		S:ThinkAsync("She's probably out hunting mice.")
	end

	local function glimpse()
		local coopArea = Vector3.new(38, 0, 42)
		S:WaitUntil(function()
			return S:Near(coopArea, 16)
		end)
		local man = S:GetStalker()
		man:Spawn(R.GlimpseSpot)
		local start = os.clock()
		local seen = false
		while os.clock() - start < 25 do
			man:Face(S:Position())
			if S:LookingAt(man.Head.Position, 0.94) then
				seen = true
				break
			end
			task.wait(0.1)
		end
		if not seen then
			man:Despawn()
			return
		end
		S:Sound("Stinger")
		task.wait(1.4)
		-- He's gone the moment you look away.
		local t0 = os.clock()
		while S:LookingAt(man.Head.Position, 0.8) and os.clock() - t0 < 6 do
			task.wait(0.1)
		end
		man:Despawn()
		S.Flags.SawFigure = true
		task.wait(0.4)
		S:Think("...Was someone standing out there?")
		S:Think("It's deer season. Probably a hunter cutting through.")
	end

	local function coop()
		local door = R.CoopDoor :: Doors.Door
		Audio.Loop("Hens", R.CoopSound, true)
		S:Spawn(glimpse)
		while door.IsOpen do
			door.Changed.Event:Wait()
		end
		Audio.Loop("Hens", R.CoopSound, false)
		S:Complete("hens")
	end

	local function firewood()
		for i = 1, 2 do
			S:Await(R.Woodpile, "Grab firewood", S:HandsFree())
			S:Hold("Firewood")
			S:Await(R.FirewoodBin, "Drop firewood", S:Needs("Firewood"))
			S:Hold(nil)
			R.BinLogs[i].Transparency = 0
			S:UpdateObjective("wood", string.format("Bring in firewood (%d/2)", i))
		end
		S:Complete("wood")
	end

	S:All({ feedCat, coop, firewood })
	task.wait(1)
	Atmosphere.Apply("Evening", 40)

	-- The fire.
	S:Think("Okay. Fire, then food.")
	S:Objective("fire", "Light the fireplace")
	S:Await(R.Matches, "Take matches", S:HandsFree())
	R.Matches.Transparency = 1
	S:Hold("Matches")
	S:Await(R.FireplaceOpening, "Light the fire", S:Needs("Matches"))
	S:Hold(nil)
	R.Matches.Transparency = 0
	Audio.Play("Match", R.FireLogs)
	task.wait(0.8)
	for _, log in R.BinLogs do
		log.Transparency = 1
	end
	R.FireLogs.Transparency = 0
	R.Fire.Enabled = true
	R.FireLight.Enabled = true
	if R.ChimneySmoke then
		R.ChimneySmoke.Enabled = true
	end
	Audio.Loop("FireCrackle", R.FireLogs, true)
	S:Complete("fire")
	S:Spawn(function()
		local light = R.FireLight :: PointLight
		while S.Alive do
			light.Brightness = 1.7 + math.random() * 0.9
			task.wait(0.07 + math.random() * 0.1)
		end
	end)
	S:Think("There we go.")

	-- Dinner.
	task.wait(1)
	S:Think("I'm starving. Gran always keeps TV dinners in the freezer.")
	S:Objective("dinner", "Make dinner")
	S:Await(R.Fridge, "Open freezer", S:HandsFree())
	S:Hold("TVDinner")
	S:Await(R.Microwave, "Heat it up", S:Needs("TVDinner"))
	S:Hold(nil)
	R.MicrowaveLight.Enabled = true
	Audio.Loop("Microwave", R.Microwave, true)
	S:UpdateObjective("dinner", "Wait for the microwave")
	task.wait(9)
	R.MicrowaveLight.Enabled = false
	Audio.Loop("Microwave", R.Microwave, false)
	Audio.Play("MicrowaveDing", R.Microwave)
	S:UpdateObjective("dinner", "Take your dinner out")
	S:Await(R.Microwave, "Take dinner", S:HandsFree())
	S:Hold("TVDinner")
	S:UpdateObjective("dinner", "Eat at the kitchen table")
	S:Await(R.Table, "Sit down and eat", S:Needs("TVDinner"))
	S:Hold(nil)
	R.DinnerPlate.Transparency = 0
	S:Complete("dinner")

	S:Fade(true, 1.5)
	Atmosphere.Apply("Evening")
	S:Clock("9:41 PM", "Friday")
	S:Fade(false, 2)
end
