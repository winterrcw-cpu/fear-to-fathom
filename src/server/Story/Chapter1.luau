--!strict
-- Chapter 1: Breakdown. Sunset on County Road 9. A tire blows out by an old farm and the car
-- dies on the shoulder. No signal. Walk up to the house for help: nobody answers, but the
-- side door's open. Call Gran from their phone and settle in for the night.
--
-- Someone watches from the trees. And the Wrens left a lot behind for someone who's only
-- "gone into town".

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Director = require(Server.Director)
local Audio = require(Server.Audio)
local Atmosphere = require(Server.Atmosphere)
local Doors = require(Server.Doors)
local Interaction = require(Server.Interaction)
local Vehicles = require(Server.Map.Vehicles)
local Telephone = require(script.Parent.Telephone)

type Session = Session.Session

-- The drive in (client/DriveIn plays the car and camera on the same clock).
local CRUISE_SPEED = 30
local CRUISE_TIME = 11
local STOP_TIME = 5
local RADIO_LOST = 2.5 -- seconds of dead air before the tyre goes

-- Optional things to look at in the house. Each says what it tells you once; the papers open
-- full screen so they can be read.
local function clues(S: Session)
	local R = S.Refs
	S.Flags.Clues = 0
	local function found(name: string)
		if not S.Flags["Clue" .. name] then
			S.Flags["Clue" .. name] = true
			S.Flags.Clues += 1
		end
	end
	local function read(part: Instance?, prompt: string, name: string, title: string, lines: { string }, after: string?)
		if not part then
			return
		end
		Interaction.Register(part, prompt, function()
			if S.Flags.Reading or S.Flags.OnCall then
				return
			end
			S.Flags.Reading = true
			S:Spawn(function()
				S:Freeze(true)
				S:Narration(lines, title)
				S:Freeze(false)
				S.Flags.Reading = false
				found(name)
				if after then
					S:ThinkAsync(after)
				end
			end)
		end)
	end
	local function look(part: Instance?, name: string, thought: string)
		if not part then
			return
		end
		Interaction.Register(part, "Look", function()
			found(name)
			S:ThinkAsync(thought)
		end)
	end

	read(R.Newspaper, "Read the newspaper", "Newspaper", "HOLLIS COUNTY HERALD", {
		"Tuesday, October 3, 2006.",
		"THIRD DRIVER MISSING ON COUNTY ROAD 9",
		"A Dayton, Ohio woman is the third motorist reported missing along County Road 9 since August.",
		"Denise Kowalski, 34, was driving to her sister's in Hollis. Her car was found Sunday on the shoulder near the Pruitt farm, a front tire flat. Her purse was still on the seat.",
		"\"If your car breaks down out there, stay in your vehicle and lock the doors,\" said Sheriff Tom Boyd. \"Do not accept a ride from anybody.\"",
	}, "...Stay in your vehicle. Great. Too late for that.")
	look(R.FridgeNote, "Note", "\"I want that man gone. He was in the yard again last night, watching the house.\" ...Signed J. June?")
	look(R.OldPlates, "Plates", "Supper plates. The food's gone green. These have been sitting here for days.")
	look(R.Calendar, "Calendar", "Somebody crossed off every day up to the eighth. Then they just... stopped.")
	read(R.Journal, "Read the journal", "Journal", "W. WREN - FARM BOOK", {
		"Sept 18. Hired a man for the harvest. Dale. Says he's from down south. Doesn't talk much, works hard. He can have the loft.",
		"Sept 26. Dale's put his own padlock on the tack room. Says it's his things. June doesn't like it. I don't either.",
		"Oct 4. Sheriff came by. Another car out on 9, a woman this time. Dale was gone all night. Says he was coon hunting.",
		"Oct 7. Looked in the window of the tack room. License plates on the wall. Three different states.",
		"Oct 8. Told him he's got till Sunday to clear out. He just smiled. June wants to call Tom Boyd. I said I'd handle it.",
	}, "That's the last entry. October eighth.")
end

return function(S: Session)
	local R = S.Refs

	-- Locked doors talk through Casey. The outside keyholes need a key nobody's got.
	Doors.Feedback = function(_, message)
		S:ThinkAsync(message)
	end
	local fromInside = function(): (boolean, string?)
		if S:InHouse() then
			return true
		end
		return false, "I don't have a key."
	end
	S:Door("Front").CanLock = fromInside
	S:Door("Side").CanLock = fromInside
	S:Door("Front").LockedMessage = "Locked."
	S:Door("Tack").LockedMessage = "Padlocked. A brand new padlock, on an old barn."
	-- The side door was left unlocked, standing open.
	Doors.SetLocked("Side", false)
	Doors.Open("Side")
	workspace:SetAttribute("FarmMood", "Day")
	workspace:SetAttribute("HensIn", false)
	workspace:SetAttribute("FarmStare", nil)
	clues(S)

	-- The drive ---------------------------------------------------------------------------------
	-- (Casey's body waits in the field, out of the car's way, until it stops.)
	S:Freeze(true)
	S:Teleport(CFrame.new(3.5, 3.2, -144))
	local car = R.Car
	Vehicles.SetHeadlights(car, true)
	S:Loop("CarEngine", true)
	S:Loop("CarRadio", true)
	Director.Send(S.Player, "DriveIn", {
		Car = car.Model,
		End = car.Model:GetPivot(),
		Seat = R.DriverSeat,
		Speed = CRUISE_SPEED,
		Cruise = CRUISE_TIME,
		Stop = STOP_TIME,
		Lane = 2.8,
	})
	local started = os.clock()
	S:Fade(false, 2.5)
	task.wait(1.5)
	S:Think("Gran said the shortcut would save me an hour.")
	S:Think("That was an hour ago.")
	S:Think("...Where even is this?")
	-- Out here even the radio gives up: a crackle, then just the road.
	task.wait(math.max(0, CRUISE_TIME - RADIO_LOST - (os.clock() - started)))
	S:Sound("RadioStatic")
	S:Loop("CarRadio", false, 0.4)
	task.wait(math.max(0, CRUISE_TIME - (os.clock() - started)))

	-- Bang.
	S:Sound("TireBlowout")
	S:Shake(0.9, 1.4)
	S:SayAsync("Casey", "Whoa, whoa, WHOA-", 2)
	task.wait(STOP_TIME - 0.5)
	S:Loop("CarEngine", false, 1.2)
	task.wait(1.5)
	S:Think("Okay. Okay. I'm okay.")
	S:Choice({ "Turn the key" })
	Audio.Play("EngineCrank", R.CarTrunk)
	task.wait(1.8)
	S:Think("Come on...")
	S:Choice({ "Turn the key" })
	Audio.Play("EngineCrank", R.CarTrunk, 0.7)
	task.wait(1.4)
	S:Think("Nothing. It's dead.")
	S:Fade(true, 0.8)
	S:CameraOverride(nil)
	S:Teleport(R.Spawns.Start)
	S:Freeze(false)
	S:Fade(false, 1.2)
	S:Loop("NightAmbience", true)
	S:Loop("WindAmbience", true)

	-- Hazard lights, ticking away for the rest of the night.
	S:Spawn(function()
		local lights = {}
		for _, p in car.Model:GetChildren() do
			if p:IsA("BasePart") and p.Name == "TailLight" then
				table.insert(lights, p)
			end
		end
		local on = false
		while S.Alive and car.Model.Parent do
			on = not on
			for _, p in lights do
				p.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				p.Color = if on then Color3.fromRGB(255, 120, 40) else Color3.fromRGB(140, 20, 20)
			end
			if on and S:Near(R.CarTrunk.Position, 14) then
				Audio.Play("Hazards", R.CarTrunk)
			end
			task.wait(0.55)
		end
	end)

	-- The car ------------------------------------------------------------------------------------
	S:SetObjectives({
		{ Id = "tire", Text = "Check the car" },
		{ Id = "phone", Text = "Call for help" },
	})
	S:All({
		function()
			S:Await(R.FlatTire or R.Car.Parts.Body, "Look at the tire")
			S:Complete("tire")
			S.Flags.SawNails = true
			S:Think("It's shredded. Totally flat.")
			S:Think("There's... nails in it. A bunch of them.")
			S:Think("Roofing nails. Where did I even pick up roofing nails?")
		end,
		function()
			S:Text("Gran", "Drive safe sweetie!! Take the County Road 9 shortcut past the old Wren place, saves an hour. See you for supper")
			S:Hint("Press TAB to check your phone", 6)
			task.wait(4)
			S:Text("Me", "car broke down on CR 9. near some farm. can you call someone")
			task.wait(2)
			S:Text("Phone", "Message not delivered. No service.")
			S:Complete("phone")
			S:Think("No service. Of course there's no service.")
		end,
	})
	S:Objective("bag", "Get your bag from the trunk")
	S:Await(R.CarTrunk, "Open trunk", S:HandsFree())
	S:Hold("Bag")
	S:Complete("bag")
	S:Think("And no spare. Thanks, Dad.")
	task.wait(0.5)
	S:Think("There's a light on up at that house. Somebody has to have a phone.")

	-- Up the driveway ---------------------------------------------------------------------------
	if R.Mailbox then
		Interaction.Register(R.Mailbox, "Look", function()
			S.Flags.SawMail = true
			S:ThinkAsync("WRENFIELD. It's stuffed with mail. Like nobody's checked it in a week.")
		end)
	end
	S:Objective("help", "Find someone at the farmhouse")
	S:WaitUntil(function()
		return S:Near(Vector3.new(-12, 0, -30), 12)
	end)
	S:Objective("bell", "Ring the doorbell")
	for i = 1, 2 do
		S:Await(R.Doorbell, "Ring the doorbell")
		Audio.Play("Doorbell", R.Doorbell)
		task.wait(2.5)
		if i == 1 then
			S:Say("Casey", "Hello? Sorry to bother you, my car broke down out on the road...")
			task.wait(2)
			S:Think("The TV's on in there. I can hear it.")
		end
	end
	S:Complete("bell")
	S:Think("Nobody's coming.")
	S:Think("Maybe they're out back. It's a farm. They're probably doing... farm stuff.")

	-- Round the back ----------------------------------------------------------------------------
	S:Objective("around", "Look around the back of the house")
	if R.HenWater then
		Interaction.Register(R.HenWater, "Look", function()
			S.Flags.SawWaterer = true
			S:ThinkAsync("The chickens' water is bone dry. Nobody's filled this in days.")
		end)
	end
	-- The figure by the trees, and every animal on the farm turning to look at him.
	S:Spawn(function()
		local coopArea = Vector3.new(38, 0, 42)
		S:WaitUntil(function()
			return S:Near(coopArea, 18)
		end)
		local man = S:GetStalker()
		man:Spawn(R.GlimpseSpot)
		workspace:SetAttribute("FarmStare", man.Head.Position)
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
		if seen then
			S:Sound("Stinger")
			task.wait(1.4)
			-- Gone the moment you look away.
			local t0 = os.clock()
			while S:LookingAt(man.Head.Position, 0.8) and os.clock() - t0 < 6 do
				task.wait(0.1)
			end
		end
		man:Despawn()
		workspace:SetAttribute("FarmStare", nil)
		if seen then
			S.Flags.SawFigure = true
			task.wait(0.4)
			S:Think("Hey! Hello?")
			S:Think("...There was a man out there. In a straw hat. He was looking right at me.")
			S:Think("Why didn't he say anything?")
		end
	end)

	local side = S:Door("Side")
	S:WaitUntil(function()
		return S:Near(side.Panel.Position, 8) or S:InHouse()
	end)
	S:Complete("around")
	if not S:InHouse() then
		S:Think("The side door's open.")
		S:Objective("in", "Go inside")
		S:WaitUntil(function()
			return S:InHouse()
		end)
		S:Complete("in")
	end
	task.wait(0.4)
	S:Say("Casey", "Hello? Mr. and Mrs... Wren? The door was open, I'm sorry-")
	task.wait(1.2)
	S:Think("Nobody.")
	S:ThinkAsync("It smells like old coffee in here. And something else.")

	-- The phone ----------------------------------------------------------------------------------
	S:Objective("call", "Find a phone")
	S:Await(R.Landline, "Use the phone")
	S:Freeze(true)
	Audio.Play("PickUp", R.Landline)
	S:Sound("DialTone")
	task.wait(1.2)
	Telephone.Call(S, "Gran")
	task.wait(1.5)
	S:Say("Gran", "Hello?")
	S:Say("Gran", "Casey? Honey, where are you? You were supposed to be here an hour ago!")
	S:Choice({ "\"My car broke down on County Road 9. I'm at a farm. The Wren place?\"" })
	S:Say("Gran", "The Wren place! Oh, Walt and June. Walt used to sell your grandpa hay, back when.")
	S:Say("Gran", "Are they there? Put June on, I haven't talked to her in years.")
	local c = S:Choice({ "\"Nobody's home. The side door was open.\"", "\"I... don't know where they are.\"" })
	if c == 1 then
		S:Say("Gran", "Open? Out there people never lock a thing. They've probably gone into town.")
	else
		S:Say("Gran", "Well, they can't have gone far. They never go anywhere.")
	end
	S:Say("Gran", "Listen. Your Uncle Ray can come for you first thing in the morning. He can't drive at night anymore, not with his eyes.")
	S:Say("Gran", "June won't mind you staying. Stay put, lock the doors, make yourself at home. I'll call their line in the morning.")
	S:Say("Gran", "And if the power goes, farms like that keep a generator out in the barn.")
	S:Choice({ "\"Okay. Love you, Gran.\"", "\"Okay. Night, Gran.\"" })
	Telephone.Hangup(S)
	S.Flags.CalledGran = true
	S:Complete("call")
	S:Freeze(false)
	Telephone.Enable(S)

	-- Making herself useful ---------------------------------------------------------------------
	task.wait(1)
	S:Think("If I'm staying the night in their house, I can at least help out.")
	S:Think("Somebody's got to feed these animals.")
	S:SetObjectives({
		{ Id = "drop", Text = "Put your bag in the spare room" },
		{ Id = "cat", Text = "Feed the cat" },
		{ Id = "hens", Text = "Shut the hens in the coop" },
		{ Id = "wood", Text = "Bring in firewood (0/2)" },
	})

	local function dropBag()
		S:Await(R.GuestBed, "Drop bag", S:Needs("Bag", "I should grab my bag first."))
		S:Hold(nil)
		R.BagOnBed.Transparency = 0
		S:Complete("drop")
	end

	local function feedCat()
		S:WaitUntil(function()
			return not S.Held
		end)
		S:Await(R.CatFood, "Take cat food", S:HandsFree())
		R.CatFood.Transparency = 1
		S:Hold("CatFood")
		S:Await(R.CatBowl, "Fill the bowl", S:Needs("CatFood"))
		Audio.Play("PourFood", R.CatBowl)
		S:Hold(nil)
		R.CatFood.Transparency = 0
		R.CatBowlFood.Transparency = 0
		S:Complete("cat")
		S:ThinkAsync("Here, kitty kitty...")
		task.wait(4)
		S:ThinkAsync("The bowl was licked clean. I bet nobody's fed it in days either.")
	end

	local function coop()
		local door = R.CoopDoor :: Doors.Door
		-- The hens head up their ramp for the night; the door still has to be shut behind them.
		workspace:SetAttribute("HensIn", true)
		Audio.Loop("Hens", R.CoopSound, true)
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

	S:All({ dropBag, feedCat, coop, firewood })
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
	S:Think("I'm starving. There's got to be something in the freezer.")
	S:Objective("dinner", "Make dinner")
	S:Await(R.Fridge, "Open freezer", S:HandsFree())
	S:Hold("TVDinner")
	S:Think("A TV dinner. I'll leave them some money for it.")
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
	if (S.Flags.Clues or 0) >= 3 then
		S:Think("Gone into town. Sure.")
	end

	S:Fade(true, 1.5)
	Atmosphere.Apply("Evening")
	workspace:SetAttribute("FarmMood", "Night")
	S:Clock("9:41 PM", "Friday the 13th")
	S:Fade(false, 2)
end
