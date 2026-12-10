--!strict
-- Small optional interactions that make the house feel lived in, and lived in until very
-- recently.

local Server = script.Parent.Parent
local Session = require(Server.Session)
local Interaction = require(Server.Interaction)
local Audio = require(Server.Audio)

type Session = Session.Session

local Props = {}

function Props.Setup(S: Session)
	local R = S.Refs

	-- The TV: static and a blue glow. Somebody left it on, and it's been on ever since; you can
	-- hear it from the porch.
	local tvOn = false
	local function setTV(on: boolean)
		tvOn = on
		Interaction.SetPrompt(R.TVScreen, if on then "Turn off TV" else "Turn on TV")
		Audio.Loop("TVStatic", R.TVScreen, on)
		R.TVScreen.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		R.TVScreen.Color = if on then Color3.fromRGB(70, 90, 120) else Color3.fromRGB(18, 20, 22)
		if on then
			S:Spawn(function()
				while tvOn and S.Alive and S.Flags.Power ~= false do
					R.TVLight.Brightness = 0.6 + math.random() * 0.8
					task.wait(0.12 + math.random() * 0.25)
				end
				R.TVLight.Brightness = 0
				if tvOn and S.Flags.Power == false then
					-- The power cut: the hiss stops dead.
					tvOn = false
					Audio.Loop("TVStatic", R.TVScreen, false)
					Interaction.SetPrompt(R.TVScreen, "Turn on TV")
				end
			end)
		else
			R.TVLight.Brightness = 0
		end
	end
	Interaction.Register(R.TVScreen, "Turn off TV", function()
		if S.Flags.Power == false then
			S:ThinkAsync("No power.")
			return
		end
		setTV(not tvOn)
		S:ThinkAsync(if tvOn then "Just static. Every channel." else "That's better. ...It's so quiet.")
	end)
	setTV(true)

	Interaction.Register(R.GranPhoto, "Look", function()
		S:ThinkAsync("Walt and June Wren on their wedding day. 1971. They look so happy.")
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
		if S.Flags.SawTruck then
			S:ThinkAsync("My car. The hazards are still blinking. Somebody out there can see them.")
		else
			S:ThinkAsync("My car. Two hundred thousand miles, and it dies here.")
		end
	end)
end

return Props
