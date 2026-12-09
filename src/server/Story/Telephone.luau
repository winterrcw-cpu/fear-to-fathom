--!strict
-- The kitchen landline. Calling the sheriff before things go wrong decides the good ending.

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

local function useLandline(S: Session)
	Audio.Play("PickUp", S.Refs.Landline)
	if S.Flags.LineDead then
		task.wait(0.8)
		S:Think("...Nothing. No dial tone.")
		S:Think("The line's dead.")
		return
	end
	S:Sound("DialTone")
	local c = S:Choice({ "Call the sheriff's office", "Call Gran's motel", "Hang up" }, nil, "Who do you call?")
	if c == 1 then
		Telephone.Call(S, "Sheriff's Office")
		task.wait(1.5)
		S:Say("Dispatcher", "Hollis County Sheriff's Office.")
		if S.Flags.CalledSheriff then
			S:Say("Dispatcher", "Hon, I've already got a deputy headed your way. Stay inside and keep those doors locked.")
		elseif S.Flags.Knocked then
			local a = S:Choice({ "\"A man just knocked on our door. Now he's walking around outside.\"", "\"Sorry. Never mind.\"" })
			if a == 1 then
				S:Say("Dispatcher", "Okay. Are you alone in the house?")
				S:Choice({ "\"Yes. My grandparents are at the hospital in the city.\"", "\"...Yes.\"" })
				S:Say("Dispatcher", "Alright. Stay inside, keep the doors locked, and don't open them for anybody.")
				S:Say("Dispatcher", "I'm sending a deputy out to you now. County's big, so it'll be a little while.")
				S.Flags.CalledSheriff = true
			else
				S:Say("Dispatcher", "...Alright. Call back if you need us.")
			end
		else
			local a = S:Choice({ "\"There's a truck parked at the end of our driveway. Lights off.\"", "\"Sorry. Wrong number.\"" })
			if a == 1 then
				S:Say("Dispatcher", "Is anybody approaching the house?")
				S:Choice({ "\"No. It's just sitting there.\"", "\"I don't think so.\"" })
				S:Say("Dispatcher", "Could be a hunter sleeping in his cab. Happens a lot this time of year.")
				S:Say("Dispatcher", "I'll have a deputy swing by when one frees up. Keep your doors locked, okay?")
				S.Flags.CalledSheriff = true
			end
		end
	elseif c == 2 then
		Telephone.Call(S, "Pinewood Motor Inn")
		task.wait(1.5)
		S:Say("Clerk", "Pinewood Motor Inn, front desk.")
		S:Choice({ "\"Room twelve, please. Margaret Hale.\"" })
		S:Say("Clerk", "One sec...")
		task.wait(2.5)
		S:Say("Clerk", "No answer, sorry. She might still be over at the hospital.")
		S:Choice({ "\"Okay. Thanks.\"" })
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
		if S.Flags.OnCall or S.Flags.NoPhone then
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

return Telephone
