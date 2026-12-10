--!strict
-- The Wrens' kitchen landline. Calling the sheriff before things go wrong decides the good
-- ending. It also rings once, in Chapter 2.

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Director = require(Server.Director)
local Interaction = require(Server.Interaction)
local Audio = require(Server.Audio)

type Session = Session.Session

local Telephone = {}

function Telephone.Call(S: Session, who: string)
	Director.Send(S.Player, "PhoneCall", { Caller = who })
end

function Telephone.Hangup(S: Session)
	Director.Send(S.Player, "PhoneCall", nil)
end

local function callSheriff(S: Session)
	Telephone.Call(S, "Sheriff's Office")
	task.wait(1.5)
	S:Say("Dispatcher", "Hollis County Sheriff's Office.")
	if S.Flags.CalledSheriff then
		S:Say("Dispatcher", "Hon, I've already got a deputy headed your way. Stay inside and keep those doors locked.")
		return
	end
	if S.Flags.Knocked then
		local a = S:Choice({ "\"A man just knocked on the door. He says he works here. Dale.\"", "\"Sorry. Never mind.\"" })
		if a == 1 then
			S:Say("Dispatcher", "Where are you calling from?")
			S:Choice({ "\"The Wren farm. On County Road 9. My car broke down and the Wrens are gone.\"" })
			S:Say("Dispatcher", "The Wren place...")
			S:Say("Dispatcher", "Okay. Listen to me. Stay inside, keep the doors locked, and don't you open them for anybody. Not for him.")
			S:Say("Dispatcher", "I've got a deputy coming to you right now. County's big, so it's going to be a little while.")
			S.Flags.CalledSheriff = true
		else
			S:Say("Dispatcher", "...Alright. Call back if you need us.")
		end
		return
	end
	local options = { "\"My car broke down on County Road 9. I'm at the Wren farm. Nobody's here.\"", "\"Sorry. Wrong number.\"" }
	if S.Flags.SawTruck then
		options[1] = "\"I'm at the Wren farm on County Road 9. There's a truck at the end of the driveway. Lights off.\""
	end
	local a = S:Choice(options)
	if a == 1 then
		S:Say("Dispatcher", "The Wren farm? Are you somewhere safe right now? Inside?")
		S:Choice({ "\"I'm in their house. The door was open.\"" })
		if S.Flags.SawFigure or S.Flags.HeardAboutDale then
			S:Choice({ "\"And there's a man. A tall man in a straw hat. I think he's watching the house.\"" })
			S:Say("Dispatcher", "...Okay. Stay inside and lock the doors. I'm sending a deputy out to you now.")
		else
			S:Say("Dispatcher", "Alright. You stay put and keep the doors locked. I'll send a deputy by to check on you when one frees up.")
		end
		S.Flags.CalledSheriff = true
	end
end

local function callGran(S: Session)
	Telephone.Call(S, "Gran")
	task.wait(1.5)
	S:Say("Gran", "Hello? ...Casey? Honey, it's late. Is everything alright?")
	if S.Flags.Knocked then
		S:Choice({ "\"Gran, there's a man here. He says he works for the Wrens. Something's really wrong.\"" })
		S:Say("Gran", "Hang up and call the sheriff. Right now, Casey. Right now.")
		if not S.Flags.CalledSheriff then
			S:Say("Gran", "Hollis County. Go on. I'm calling Ray.")
		end
		return
	end
	local c = S:Choice({ "\"I just wanted to hear your voice.\"", "\"I think someone's outside.\"" })
	if c == 2 then
		S:Say("Gran", "Outside? Then you call the sheriff, sweetheart. Don't you worry about bothering anybody.")
	else
		S:Say("Gran", "Oh, sweetie. Try and get some sleep. Ray'll be there by seven.")
	end
end

local function useLandline(S: Session)
	Audio.Play("PickUp", S.Refs.Landline)
	if S.Flags.LineDead then
		task.wait(0.8)
		S:Think("...Nothing. No dial tone.")
		S:Think("The line's dead.")
		return
	end
	S:Sound("DialTone")
	local c = S:Choice({ "Call the sheriff's office", "Call Gran", "Hang up" }, nil, "Who do you call?")
	if c == 1 then
		callSheriff(S)
	elseif c == 2 then
		callGran(S)
	end
	Telephone.Hangup(S)
end

-- Makes the landline usable for the rest of the night.
function Telephone.Enable(S: Session)
	if S.Flags.LandlineEnabled then
		return
	end
	S.Flags.LandlineEnabled = true
	Interaction.Register(S.Refs.Landline, "Use the phone", function()
		if S.Flags.Ringing then
			S.Flags.Answered = true
			return
		end
		if S.Flags.OnCall or S.Flags.NoPhone or S.Flags.Reading then
			return
		end
		S.Flags.OnCall = true
		S:Spawn(function()
			S:Freeze(true)
			useLandline(S)
			S:Freeze(false)
			S.Flags.OnCall = false
		end)
	end)
end

-- Rings the landline until it's answered or `timeout` seconds pass. Returns whether it was
-- picked up; the caller plays the conversation.
function Telephone.Ring(S: Session, timeout: number): boolean
	local phone = S.Refs.Landline :: BasePart
	Telephone.Enable(S)
	S.Flags.Ringing = true
	S.Flags.Answered = false
	Interaction.SetPrompt(phone, "Answer the phone")
	local start = os.clock()
	S:Spawn(function()
		while S.Flags.Ringing and S.Alive do
			Audio.Play("LandlineRing", phone)
			task.wait(3.2)
		end
	end)
	S:WaitUntil(function()
		return S.Flags.Answered or os.clock() - start > timeout
	end, 0.1)
	S.Flags.Ringing = false
	Interaction.SetPrompt(phone, "Use the phone")
	if S.Flags.Answered then
		Audio.Play("PickUp", phone)
	end
	return S.Flags.Answered == true
end

return Telephone
