--!strict
-- Runs one full playthrough of "Wrenfield Farm" and reports which ending it reached.

local Server = script.Parent
local Session = require(Server.Session)
local Hiding = require(Server.Hiding)
local Atmosphere = require(Server.Atmosphere)
local Props = require(script.Props)
local Chapter1 = require(script.Chapter1)
local Chapter2 = require(script.Chapter2)
local Chapter3 = require(script.Chapter3)
local Chapter4 = require(script.Chapter4)

type Session = Session.Session

local Story = {}

local INTRO = {
	"Everything you're about to see happened to me in October of 2006.",
	"My grandpa was having heart surgery at the hospital in the city, three hours away. Gran went with him.",
	"Somebody had to watch the farm for the weekend. Feed the cat. Shut in the hens.",
	"I was seventeen. I'd stayed out there a hundred times. I said yes without even thinking about it.",
	"My name is Casey. This is what happened at Wrenfield Farm.",
}

function Story.Run(S: Session): string
	Atmosphere.Apply("Dusk")
	S:Power(true)
	S:Fade(true, 0)
	S:Freeze(true)
	S:Narration(INTRO, "WRENFIELD FARM")
	S:Freeze(false)

	Hiding.Register(S.Player, S.Refs.HideSpots, function()
		return S.Player:GetAttribute("Frozen") ~= true
	end)
	Props.Setup(S)

	Chapter1(S)
	Chapter2(S)
	local result = Chapter3(S)
	if result == "WrongDoor" or result == "Caught" then
		return result
	end
	return Chapter4(S, result)
end

return Story
