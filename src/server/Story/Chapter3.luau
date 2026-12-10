--!strict
-- Chapter 3: 1:17 AM. Three knocks. A man on the porch asks to use the phone.
-- Then the power dies, and the generator is in the barn.
--
-- Returns one of:
--   "WrongDoor"                       you let him in
--   "Caught"                          he caught you outside
--   "Front" | "Side" | "Window"       how he got into the house (Chapter 4 begins)

local Server = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Session = require(Server.Session)
local Audio = require(Server.Audio)
local Atmosphere = require(Server.Atmosphere)
local Doors = require(Server.Doors)
local Interaction = require(Server.Interaction)
local Hiding = require(Server.Hiding)
local Map = require(Server.Map)
local Caught = require(script.Parent.Caught)

type Session = Session.Session

local INSIDE_FRONT = Vector3.new(-12, 1, -18.5)

-- The checkpoint for the hunt round the yard: just inside the barn doors, with him back
-- out by the woods where he first appeared.
local BARN_CHECKPOINT = CFrame.lookAt(Vector3.new(72, 3.2, 30), Vector3.new(56, 3.2, 30))
local HUNT_START = Vector3.new(44, 0, 64)

-- The man walks off across the yard and disappears behind the barn.
local function walkAway(S: Session)
	local man = S:GetStalker()
	man:SetSpeed(Config.StalkerWalkSpeed)
	S:Spawn(function()
		man:GoTo("YardNE")
		man:MoveTo(Vector3.new(58, 0, 52))
		man:Despawn()
	end)
end

-- He's at a door. Locked: bang, then smash the guest room window. Unlocked: walk in.
local function breakIn(S: Session, doorId: string): string
	local R = S.Refs
	local man = S:GetStalker()
	local door = S:Door(doorId)
	if door.Locked and not door.IsOpen then
		Audio.Play("DoorLocked", door.Panel)
		task.wait(1)
		for _ = 1, 3 do
			Audio.Play("Bang", door.Panel)
			if S:InHouse() then
				S:Shake(0.25, 0.3)
			end
			task.wait(0.9)
		end
		S:Say("Man", "I know you're in there!")
		task.wait(1.2)
		S:Say("Man", "Fine.")
		S:Objective("hide", "Hide")
		man:SetSpeed(Config.StalkerWalkSpeed + 2)
		man:GoTo("GuestOut")
		man:MoveTo(Vector3.new(-22, 0, 22.5), { Radius = 1 })
		man:Face(Vector3.new(-22, 0, 10))
		task.wait(0.6)
		local glass = R.Glass.GuestWindow :: BasePart
		Audio.Play("GlassBreak", glass)
		glass.Transparency = 1
		glass.CanCollide = false
		S:Shake(0.4, 0.4)
		S.Flags.WindowBroken = true
		S:ThinkAsync("The window. He's coming in through the window.")
		task.wait(2.2)
		man:Teleport(R.Graph.Nodes.G_Window, R.Graph.Nodes.G_Center)
		return "Window"
	end
	if not door.IsOpen then
		Doors.Open(doorId, 0.4)
	end
	S:Objective("hide", "Hide")
	return doorId
end

-- Outdoor hunt after the generator starts. Returns "Caught" or how he got in.
local function pursue(S: Session): string
	local R = S.Refs
	local man = S:GetStalker()
	local announced = false
	local flashlight = function()
		return S.FlashlightOn
	end
	local outdoorNodes = {}
	for name, p in R.Graph.Nodes do
		if not Map.InZone(R.HouseBounds, p) then
			table.insert(outdoorNodes, name)
		end
	end
	table.sort(outdoorNodes)

	while S.Alive do
		-- Phase A: player is outside. Hunt them.
		while S.Alive and not S:InHouse() do
			if man:CanSee(S.Player, S.FlashlightOn) then
				if not announced then
					announced = true
					man:Face(S:Position())
					S:SayAsync("Man", "Hey!", 1.5)
					S:Loop("ChaseMusic", true)
					task.wait(0.9)
				end
				local result = man:Chase(S.Player, flashlight, 3, function()
					return S:InHouse()
				end)
				if result == "Caught" then
					local choice = Caught.Resolve(S, true)
					if choice == "Revive" then
						Caught.Revive(S)
					elseif choice == "Retry" then
						S:Teleport(BARN_CHECKPOINT)
						man:Teleport(HUNT_START, R.Graph.Nodes.BarnDoor)
						Caught.Resume(S)
						S:Objective("back", "Get back inside the house")
					else
						return "Caught"
					end
					announced = false
				end
			elseif S.Player:GetAttribute("Invisible") then
				-- He's lost you: wander the yard looking.
				man:SetSpeed(Config.StalkerWalkSpeed)
				man:GoTo(outdoorNodes[math.random(1, #outdoorNodes)], {
					Timeout = 6,
					StopIf = function()
						return S:InHouse() or not S.Player:GetAttribute("Invisible")
					end,
				})
			else
				man:SetSpeed(Config.StalkerWalkSpeed + 1)
				man:GoTo(S:Position(), {
					Timeout = 5,
					StopIf = function()
						return S:InHouse() or man:CanSee(S.Player, S.FlashlightOn)
					end,
				})
			end
			task.wait(0.05)
		end
		if not S.Alive then
			break
		end

		-- Phase B: player made it inside. He goes for the nearest door.
		S:Loop("ChaseMusic", false, 3)
		S:Objective("lock", "Lock the door!")
		local nodes = R.Graph.Nodes
		local toFront = (nodes.Porch - man.Root.Position).Magnitude
		local toSide = (nodes.SideOut - man.Root.Position).Magnitude
		local doorId = if toFront < toSide then "Front" else "Side"
		local outsideNode = if doorId == "Front" then "Porch" else "SideOut"
		man:SetSpeed(Config.StalkerWalkSpeed + 3)
		local reached = man:GoTo(outsideNode, {
			StopIf = function()
				return not S:InHouse()
			end,
		})
		if reached and S:InHouse() then
			return breakIn(S, doorId)
		end
		-- They went back outside; keep hunting.
	end
	return "Caught"
end

return function(S: Session): string
	local R = S.Refs
	local man = S:GetStalker()
	Atmosphere.Apply("Night")
	S:Loop("WindAmbience", true)
	S:Clock("1:17 AM", "Saturday")
	S:Teleport(R.Spawns.Bed)
	task.wait(0.5)
	S:Fade(false, 2.5)

	-- The knock.
	local frontPanel = S:Door("Front").Panel
	Audio.Play("Knock", frontPanel)
	task.wait(1)
	S:Think("...What was that?")
	task.wait(2.5)
	Audio.Play("Knock", frontPanel)
	S.Flags.Knocked = true
	S:Think("Someone's knocking. At one in the morning.")
	S:Objective("door", "Check the front door")
	man:Spawn(CFrame.lookAt(Vector3.new(-12, 1, -24.2), Vector3.new(-12, 1, -18)))
	man.Light.Enabled = false

	-- Optional: the peephole. Looking through it (or walking right up to the door) starts
	-- the conversation.
	local peephole = S:Door("Front").Model:FindFirstChild("Peephole")
	local peeping, lookedThrough = false, false
	if peephole then
		Interaction.Register(peephole, "Look through the peephole", function()
			if peeping or S.Flags.OnCall then
				return
			end
			peeping = true
			Interaction.Unregister(peephole)
			S:Spawn(function()
				S:Freeze(true)
				S:CameraOverride(R.Spawns.Peephole, 105)
				S.Flags.UsedPeephole = true
				S:Think("A man. Forties, maybe. Ball cap. I've never seen him before.")
				task.wait(0.5)
				S:CameraOverride(nil)
				lookedThrough = true
			end)
		end)
	end

	local knockAgain = S:Spawn(function()
		while S.Alive do
			task.wait(14)
			Audio.Play("Knock", frontPanel)
		end
	end)
	S:WaitUntil(function()
		if lookedThrough then
			return true
		end
		return not peeping and not S.Flags.OnCall and S:InHouse() and S:Near(INSIDE_FRONT, 2.5)
	end)
	task.cancel(knockAgain)
	if peephole and not peeping then
		Interaction.Unregister(peephole)
	end
	Hiding.Force(S.Player, R.HideSpots)
	S:Complete("door")

	-- The conversation through the door.
	S:Freeze(true)
	S:CameraOverride(nil)
	S:LookAt(frontPanel.Position + Vector3.new(0, 1, 0), 0.8)
	S:Say("Man", "Hello? ...Sorry. I know it's late.")
	S:Say("Man", "My truck slid into the ditch out on the county road. Phone's got no signal out here.")
	S:Say("Man", "Could I come in and use your phone? I'll only be a minute.")
	local choice = S:Choice({ "\"Sure. Come on in.\"", "\"I'll call someone for you. Just wait there.\"", "[Stay quiet]" }, nil, nil, 15)

	if choice == 1 then
		-- Ending: Wrong Door.
		S:Think("He seemed nice enough.")
		if S:Door("Front").Locked then
			Doors.SetLocked("Front", false)
			task.wait(0.4)
		end
		Doors.Open("Front", 0.8)
		man:MoveTo(Vector3.new(-12, 1, -17.5), { Radius = 1 })
		man:Face(S:Position())
		S:Say("Man", "Thanks. Real kind of you.")
		S:Say("Man", "Phone in the kitchen?")
		man:Face(S:Position())
		task.wait(0.8)
		S:Say("Man", "Your grandparents home?")
		local c = S:Choice({ "\"They're asleep upstairs.\"", "\"It's just me tonight.\"" })
		if c == 1 then
			S:Say("Man", "Upstairs.")
			S:Say("Man", "Funny. This house ain't got an upstairs.")
		else
			S:Say("Man", "Just you.")
			S:Say("Man", "...Okay.")
		end
		Doors.Close("Front", 0.4)
		Doors.SetLocked("Front", true)
		man:Face(S:Position())
		task.wait(0.5)
		Caught.Play(S)
		return "WrongDoor"
	elseif choice == 2 then
		S:Say("Man", "No, no. Don't wake anybody up on my account.")
		S:Say("Man", "Walt home? Me and Walt go way back.")
		local c = S:Choice({ "\"He's asleep.\"", "\"He's in the hospital.\"", "[Say nothing]" }, nil, nil, 12)
		if c == 1 then
			S:Say("Man", "...Sure he is.")
		elseif c == 2 then
			S.Flags.ToldAlone = true
			S:Say("Man", "Hospital. Huh.")
			S:Say("Man", "Sorry to hear that.")
		else
			S:Say("Man", "...")
		end
		S:Say("Man", "Alright. I'll walk on up to the Pruitt place. Night, now.")
		walkAway(S)
	else
		Audio.Play("Knock", frontPanel)
		task.wait(1)
		S:Say("Man", "I can see the light on in there.")
		local front = S:Door("Front")
		if not front.Locked then
			-- He just walks in.
			S:Say("Man", "...Door's open.")
			S:Freeze(false)
			Doors.Open("Front", 0.6)
			S:Sound("Stinger")
			S:Objective("hide", "Hide")
			return "Front"
		end
		Audio.Play("DoorLocked", frontPanel)
		task.wait(1.2)
		S:Say("Man", "Okay. Okay.")
		walkAway(S)
	end
	S:Freeze(false)

	task.wait(2.5)
	S:Think("He's not walking toward the road.")
	S:Think("He's walking toward the barn.")
	S:Objective("locks", "Make sure the doors are locked")
	S:ThinkAsync("Should I call someone? There's a phone in the kitchen.")

	-- Some time to call for help (or not) before the power goes.
	local start = os.clock()
	S:WaitUntil(function()
		local front, side = S:Door("Front"), S:Door("Side")
		local secure = front.Locked and side.Locked and not front.IsOpen and not side.IsOpen
		local elapsed = os.clock() - start
		return not S.Flags.OnCall and (elapsed > 45 or (secure and elapsed > 20))
	end, 0.5)

	-- Lights out.
	Audio.Play("PowerDown", S:Position())
	S:Power(false)
	S:Loop("HouseHum", false)
	S.Flags.LineDead = true
	R.LoftLantern.Enabled = true
	S:Shake(0.15, 0.4)
	task.wait(1.2)
	S:Think("No. No, no, no.")
	S:Loop("DreadDrone", true, 4)

	S:Objective("flashlight", "Find a flashlight")
	S:Think("Gran keeps a flashlight in the kitchen drawer.")
	S:Await(R.Drawer, "Search the drawer")
	S.Player:SetAttribute("HasFlashlight", true)
	S:Notify("Flashlight")
	S:Hint("Press F to turn the flashlight on and off", 7)
	task.wait(1)
	S:Think("The generator. Gran said it's got gas.")
	S:Objective("power", "Start the generator in the barn")

	-- Barn: optional things to find in the loft.
	Interaction.Register(R.SleepingBag, "Look", function()
		S.Flags.FoundLoft = true
		S:ThinkAsync("A sleeping bag. It's still warm.")
	end)
	Interaction.Register(R.CoffeeCan, "Look", function()
		S.Flags.FoundLoft = true
		S:ThinkAsync("Full of cigarette butts. Nobody here smokes.")
	end)
	Interaction.Register(R.LoftPhoto, "Pick up photo", function()
		if S.Held then
			S:ThinkAsync("My hands are full.")
			return
		end
		Interaction.Unregister(R.LoftPhoto)
		S.Flags.FoundPhoto = true
		R.LoftPhoto.Transparency = 1
		S:Spawn(function()
			S:Hold("Photo")
			S:Think("A Polaroid. It's still a little tacky.")
			S:Think("That's my car. In the driveway. Today.")
			S:Sound("Stinger")
			task.wait(1)
			S:Hold(nil)
		end)
	end)

	S:WaitUntil(function()
		return S:InZone(R.BarnZone)
	end)
	S:ThinkAsync("Okay. Generator's in the back corner.")
	S:Await(R.Generator, "Start the generator")
	S:Think("The tank's bone dry. Gran said it was full...")
	S:Objective("gas", "Find gas for the generator")
	S:Await(R.GasCan, "Take gas can", S:HandsFree())
	R.GasCan.Transparency = 1
	S:Hold("GasCan")
	S:Objective("fuel", "Fill the generator")
	S:Await(R.Generator, "Pour gas", S:Needs("GasCan"))
	S:Hold(nil)
	Audio.Play("PourFood", R.Generator, 0.7)
	task.wait(1.5)
	S:Objective("pull", "Pull the starter cord")
	for i = 1, 3 do
		S:Await(R.Generator, "Pull the cord")
		Audio.Play("PullCord", R.Generator)
		if i < 3 then
			S:ThinkAsync(if i == 1 then "Come on..." else "Come ON.")
			task.wait(0.7)
		end
	end
	Audio.Loop("Generator", R.Generator, true)
	S:Power(true)
	R.BarnLight.Light.Enabled = true
	R.BarnLight.Part.Material = Enum.Material.Neon
	R.BarnLight.Part.Color = Color3.fromRGB(255, 230, 180)
	S:Complete("pull")
	S:Think("Yes! Okay. Okay.")

	-- He's waiting outside.
	S:Objective("back", "Get back inside the house")
	task.wait(1.2)
	man:Spawn(CFrame.lookAt(Vector3.new(44, 0, 64), Vector3.new(56, 0, 30)))
	man.Light.Enabled = false
	S:Sound("Stinger")
	-- (Being caught out here is played, and retried, inside pursue.)
	return pursue(S)
end
