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
			"They opened the room in the barn that night. Eleven license plates. Fourteen wallets. Walt's cap.",
			"They caught him two days later, forty miles south, driving Walt's truck.",
			"His name wasn't Dale. They're still finding out what it was.",
			"Uncle Ray drove me home that Sunday. I've never taken a shortcut since.",
		},
	},
	{
		Id = "LongNight",
		Title = "The Long Night",
		Kind = "Neutral",
		Text = {
			"I stayed in that closet until the sun came up. I couldn't feel my legs.",
			"He was gone. So was Walt's truck.",
			"Uncle Ray found me sitting on the porch steps at seven. Mr. Pruitt called the sheriff.",
			"When they cut the padlock off the room in the barn, one of the deputies had to go outside.",
			"They never found Walt and June. They never found him, either.",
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
			"He sounded so friendly. Like someone who'd stopped to help.",
			"That's what all of them must have thought.",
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
