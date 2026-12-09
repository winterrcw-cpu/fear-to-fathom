--!strict
-- Small optional interactions that make the house feel lived in.

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Interaction = require(Server.Interaction)
local Audio = require(Server.Audio)

type Session = Session.Session

local Props = {}

function Props.Setup(S: Session)
	local R = S.Refs

	-- The TV: static and a blue glow.
	local tvOn = false
	Interaction.Register(R.TVScreen, "Turn on TV", function()
		if S.Flags.Power == false then
			S:ThinkAsync("No power.")
			return
		end
		tvOn = not tvOn
		Interaction.SetPrompt(R.TVScreen, if tvOn then "Turn off TV" else "Turn on TV")
		Audio.Loop("TVStatic", R.TVScreen, tvOn)
		R.TVScreen.Material = if tvOn then Enum.Material.Neon else Enum.Material.Glass
		R.TVScreen.Color = if tvOn then Color3.fromRGB(70, 90, 120) else Color3.fromRGB(18, 20, 22)
		if tvOn then
			S:ThinkAsync("Three channels and they're all infomercials.")
			S:Spawn(function()
				while tvOn and S.Alive and S.Flags.Power ~= false do
					R.TVLight.Brightness = 0.6 + math.random() * 0.8
					task.wait(0.12 + math.random() * 0.25)
				end
				R.TVLight.Brightness = 0
			end)
		else
			R.TVLight.Brightness = 0
		end
	end)

	Interaction.Register(R.GranPhoto, "Look", function()
		S:ThinkAsync("Gran and Grandpa on their wedding day. 1971. Grandpa had hair, once.")
	end)

	Interaction.Register(R.Meter, "Look", function()
		if S.Flags.LineDead then
			S:ThinkAsync("The meter box is hanging open. The wires are cut clean.")
		else
			S:ThinkAsync("The electric meter. The little wheel's spinning.")
		end
	end)

	local carParts = R.Car.Parts
	Interaction.Register(carParts.Body, "Look", function()
		S:ThinkAsync("My car. Two hundred thousand miles and still going.")
	end)
end

return Props
