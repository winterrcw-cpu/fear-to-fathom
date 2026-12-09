--!strict
-- The episode's endings. Order here is the order shown on the menu.

export type Ending = {
	Id: string,
	Title: string,
	Kind: "Good" | "Neutral" | "Bad",
	Text: { string }, -- narration lines shown on the ending screen
}

local Endings: { Ending } = {
	{
		Id = "BlueLights",
		Title = "Blue Lights",
		Kind = "Good",
		Text = {
			"I don't know how long I was in that closet. Then the whole house lit up blue.",
			"The deputy said I did everything right. Calling early. Staying quiet. Staying put.",
			"They found his things up in the hay loft. He'd been living out there almost a week.",
			"He was picked up two days later, forty miles south, in a stolen truck.",
			"Grandpa sold the farm that spring. I never went back.",
		},
	},
	{
		Id = "LongNight",
		Title = "The Long Night",
		Kind = "Neutral",
		Text = {
			"I stayed in that closet until the sun came up. I couldn't feel my legs.",
			"He was gone. So was Grandpa's truck.",
			"The sheriff found a sleeping bag in the loft and a coffee can full of cigarette butts.",
			"They never found him. Never even got a name.",
			"Some nights I still hear that knock. Three times. Slow.",
		},
	},
	{
		Id = "WrongDoor",
		Title = "Wrong Door",
		Kind = "Bad",
		Text = {
			"That's not how it happened.",
			"But I've thought about it every day since. What if I'd opened the door?",
			"He seemed so normal. That's the part that scares me the most.",
		},
	},
	{
		Id = "Caught",
		Title = "Caught",
		Kind = "Bad",
		Text = {
			"That's not how it happened.",
			"But it's how it could have.",
			"If he'd looked one second longer. If I'd made one more sound.",
		},
	},
}

local byId: { [string]: Ending } = {}
for _, ending in Endings do
	byId[ending.Id] = ending
end

return {
	List = Endings,
	ById = byId,
}
