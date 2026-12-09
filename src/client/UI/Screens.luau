--!strict
-- Full-screen and modal UI: dialogue choices, the narrated intro, the main menu,
-- ending screens and the hold-your-breath prompt.

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EndingsData = require(Shared:WaitForChild("Endings"))
local Kit = require(script.Parent.Kit)
local Audio = require(script.Parent.Parent.Audio)

local Screens = {}

local gui = Kit.Screen("ToldScreens", 20)

-- Modal tracking: while anything here is open, the mouse is freed.
local modal: { [string]: boolean } = {}
Screens.OnModalChanged = nil :: ((boolean) -> ())?

local function setModal(key: string, on: boolean)
	modal[key] = if on then true else nil
	if Screens.OnModalChanged then
		Screens.OnModalChanged(next(modal) ~= nil)
	end
end

function Screens.IsModal(): boolean
	return next(modal) ~= nil
end

local function button(text: string, parent: Instance, order: number?): TextButton
	local b = Kit.new("TextButton", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.5,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 19,
		Text = text,
		LayoutOrder = order or 0,
		Parent = parent,
	}, {
		Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
		Kit.new("UICorner", { CornerRadius = UDim.new(0, 4) }),
	})
	b.MouseEnter:Connect(function()
		b.BackgroundTransparency = 0.2
		b.TextColor3 = Color3.fromRGB(255, 226, 160)
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundTransparency = 0.5
		b.TextColor3 = Color3.fromRGB(235, 232, 224)
	end)
	return b
end

-- Choices -----------------------------------------------------------------------------------
local choiceFrame = Kit.new("Frame", {
	Name = "Choice",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -140),
	Size = UDim2.fromOffset(620, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
}, { Kit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }) })

local choiceToken = 0
local choiceCallback: ((number) -> ())? = nil
local choiceCount = 0

local function answerChoice(index: number)
	if not choiceCallback then
		return
	end
	local cb = choiceCallback
	choiceCallback = nil
	choiceToken += 1
	choiceFrame.Visible = false
	setModal("Choice", false)
	Audio.Play("UIClick")
	cb(index)
end

function Screens.Choice(options: { string }, speaker: string?, promptText: string?, timeout: number?, callback: (number) -> ())
	for _, c in choiceFrame:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	choiceToken += 1
	local token = choiceToken
	choiceCallback = callback
	choiceCount = #options
	if promptText or speaker then
		Kit.new("TextLabel", {
			LayoutOrder = 0,
			Size = UDim2.new(1, 0, 0, 26),
			TextSize = 16,
			TextColor3 = if speaker then (Kit.SpeakerColors[speaker] or Color3.fromRGB(220, 220, 220)) else Color3.fromRGB(200, 196, 186),
			Text = promptText or speaker or "",
			Parent = choiceFrame,
		})
	end
	for i, text in options do
		local b = button(string.format("%d.  %s", i, text), choiceFrame, i)
		b.Activated:Connect(function()
			answerChoice(i)
		end)
	end
	if timeout then
		local bar = Kit.new("Frame", {
			LayoutOrder = 99,
			Size = UDim2.new(1, 0, 0, 3),
			BackgroundColor3 = Color3.fromRGB(220, 200, 150),
			BackgroundTransparency = 0.3,
			Parent = choiceFrame,
		})
		Kit.Tween(bar, timeout, { Size = UDim2.new(0, 0, 0, 3) }, Enum.EasingStyle.Linear)
		task.delay(timeout, function()
			if token == choiceToken then
				answerChoice(0)
			end
		end)
	end
	choiceFrame.Visible = true
	setModal("Choice", true)
end

-- Number keys pick choices too.
local NUMBER_KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not choiceCallback then
		return
	end
	for i, key in NUMBER_KEYS do
		if input.KeyCode == key and i <= choiceCount then
			answerChoice(i)
		end
	end
end)

-- Narration (typed lines on black) ------------------------------------------------------------
local narration = Kit.new("Frame", {
	Name = "Narration",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	Visible = false,
	ZIndex = 10,
	Parent = gui,
})
local narrText = Kit.new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.new(0.6, 0, 0.4, 0),
	Font = Kit.FontStory,
	TextSize = 26,
	TextWrapped = true,
	Text = "",
	ZIndex = 11,
	Parent = narration,
})
local narrHint = Kit.new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -40),
	Size = UDim2.fromOffset(400, 20),
	TextSize = 14,
	TextColor3 = Color3.fromRGB(120, 118, 112),
	Text = "click or press SPACE to continue",
	ZIndex = 11,
	Parent = narration,
})

local advance = Instance.new("BindableEvent")
local narrating = false
UserInputService.InputBegan:Connect(function(input)
	if not narrating then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return or input.UserInputType == Enum.UserInputType.MouseButton1 then
		advance:Fire()
	end
end)

local function typeOut(label: TextLabel, text: string, perChar: number): boolean
	-- Returns true if the player skipped the typing.
	local skipped = false
	local conn = advance.Event:Connect(function()
		skipped = true
	end)
	label.Text = text
	label.MaxVisibleGraphemes = 0
	local total = utf8.len(text) or #text
	for i = 1, total do
		if skipped then
			break
		end
		label.MaxVisibleGraphemes = i
		if i % 3 == 0 then
			Audio.Play("Typewriter")
		end
		task.wait(perChar)
	end
	label.MaxVisibleGraphemes = -1
	conn:Disconnect()
	return skipped
end

function Screens.Narration(lines: { string }, title: string?)
	narration.Visible = true
	narration.BackgroundTransparency = 0
	narrText.TextTransparency = 0
	narrText.TextSize = 26
	narrHint.Visible = true
	narrating = true
	for _, line in lines do
		typeOut(narrText, line, 0.035)
		advance.Event:Wait()
		Kit.Tween(narrText, 0.35, { TextTransparency = 1 })
		task.wait(0.4)
		narrText.TextTransparency = 0
	end
	narrHint.Visible = false
	narrating = false
	if title then
		narrText.TextSize = 54
		narrText.Text = title
		narrText.TextTransparency = 1
		Kit.Tween(narrText, 1.2, { TextTransparency = 0 })
		task.wait(3)
		Kit.Tween(narrText, 1.2, { TextTransparency = 1 })
		task.wait(1.3)
	end
	narration.Visible = false
	narrText.Text = ""
end

-- Hold breath --------------------------------------------------------------------------------
local breath = Kit.new("Frame", {
	Name = "Breath",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.62, 0),
	Size = UDim2.fromOffset(320, 60),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
local breathLabel = Kit.new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 30),
	Font = Kit.FontBold,
	TextSize = 20,
	Text = "HOLD  [SPACE]  TO HOLD YOUR BREATH",
	TextStrokeTransparency = 0.4,
	Parent = breath,
})
local breathBack = Kit.new("Frame", {
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 0, 6),
	BackgroundColor3 = Color3.fromRGB(40, 40, 40),
	BackgroundTransparency = 0.3,
	Parent = breath,
})
local breathFill = Kit.new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(200, 220, 240),
	Parent = breathBack,
})

-- Returns true if the player held their breath long enough without running out of air.
function Screens.HoldBreath(duration: number, capacity: number?): boolean
	local cap = capacity or Config.BreathCapacity
	breath.Visible = true
	breathFill.Size = UDim2.fromScale(1, 1)
	breathFill.BackgroundColor3 = Color3.fromRGB(200, 220, 240)
	breathLabel.Text = "HOLD  [SPACE]  TO HOLD YOUR BREATH"
	local start = os.clock()
	local air = cap
	local holding = false
	local everHeld = false
	local ok = true
	-- Grace period to react.
	local grace = 1.6
	while os.clock() - start < duration + grace do
		local dt = task.wait()
		local down = UserInputService:IsKeyDown(Enum.KeyCode.Space)
		if down then
			holding = true
			everHeld = true
			air -= dt
			breathLabel.Text = "Don't breathe..."
		elseif everHeld then
			-- Let go before he left.
			ok = false
			break
		end
		if os.clock() - start > grace and not holding then
			ok = false
			break
		end
		if air <= 0 then
			ok = false
			break
		end
		breathFill.Size = UDim2.fromScale(math.max(air / cap, 0), 1)
		if air / cap < 0.3 then
			breathFill.BackgroundColor3 = Color3.fromRGB(230, 120, 110)
		end
	end
	breath.Visible = false
	if not ok then
		Audio.Play("Gasp")
	end
	return ok
end

-- Main menu ------------------------------------------------------------------------------------
local menu = Kit.new("Frame", {
	Name = "Menu",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
Kit.new("Frame", {
	Name = "Shade",
	Size = UDim2.fromScale(0.55, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	Parent = menu,
}, {
	Kit.new("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	}),
})
Kit.new("TextLabel", {
	Name = "Title",
	Position = UDim2.new(0, 80, 0.22, 0),
	Size = UDim2.fromOffset(700, 70),
	Font = Kit.FontStory,
	TextSize = 60,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = Config.GameTitle,
	Parent = menu,
})
Kit.new("TextLabel", {
	Name = "Episode",
	Position = UDim2.new(0, 84, 0.22, 74),
	Size = UDim2.fromOffset(600, 30),
	Font = Kit.FontStory,
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(190, 160, 120),
	Text = Config.EpisodeTitle,
	Parent = menu,
})
local menuButtons = Kit.new("Frame", {
	Position = UDim2.new(0, 80, 0.22, 140),
	Size = UDim2.fromOffset(300, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Parent = menu,
}, { Kit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

local beginButton = button("Begin", menuButtons, 1)
local endingsButton = button("Endings", menuButtons, 2)
local filterButton = button("VHS filter: On", menuButtons, 3)
local sensButton = button("Mouse sensitivity: 0.6", menuButtons, 4)

Kit.new("TextLabel", {
	Name = "Controls",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 84, 1, -40),
	Size = UDim2.fromOffset(700, 60),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Bottom,
	TextSize = 14,
	TextColor3 = Color3.fromRGB(150, 146, 138),
	TextWrapped = true,
	Text = "WASD move  ·  SHIFT run  ·  C / CTRL crouch  ·  E or click interact  ·  F flashlight  ·  TAB phone\nBest played with headphones, alone, with the lights off.",
	Parent = menu,
})

local endingsPanel = Kit.new("Frame", {
	Name = "EndingsPanel",
	Position = UDim2.new(0, 420, 0.22, 140),
	Size = UDim2.fromOffset(420, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.4,
	Visible = false,
	Parent = menu,
}, {
	Kit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	Kit.new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 6) }),
})

local KIND_COLORS = {
	Good = Color3.fromRGB(150, 200, 160),
	Neutral = Color3.fromRGB(210, 190, 140),
	Bad = Color3.fromRGB(210, 120, 110),
}

local function fillEndings(unlocked: { string })
	for _, c in endingsPanel:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local set = {}
	for _, id in unlocked do
		set[id] = true
	end
	local found = 0
	for i, e in EndingsData.List do
		local has = set[e.Id] == true
		if has then
			found += 1
		end
		Kit.new("TextLabel", {
			LayoutOrder = i + 1,
			Size = UDim2.new(1, 0, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			RichText = true,
			TextSize = 17,
			Text = if has
				then string.format('%d. %s  <font color="%s">(%s)</font>', i, e.Title, Kit.Hex(KIND_COLORS[e.Kind]), e.Kind)
				else string.format('%d. <font color="#77736c">???</font>', i),
			Parent = endingsPanel,
		})
	end
	Kit.new("TextLabel", {
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Kit.FontBold,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(200, 196, 186),
		Text = string.format("ENDINGS FOUND: %d / %d", found, #EndingsData.List),
		Parent = endingsPanel,
	})
end

Screens.OnBegin = nil :: (() -> ())?
Screens.OnFilterToggled = nil :: ((boolean) -> ())?
Screens.OnSensitivity = nil :: ((number) -> ())?

local filterOn = true
local sensitivity = Config.MouseSensitivity
local SENS_STEPS = { 0.3, 0.45, 0.6, 0.8, 1.0, 1.3, 1.6 }

beginButton.Activated:Connect(function()
	Audio.Play("UIClick")
	Screens.ShowMenu(false)
	if Screens.OnBegin then
		Screens.OnBegin()
	end
end)
endingsButton.Activated:Connect(function()
	Audio.Play("UIClick")
	endingsPanel.Visible = not endingsPanel.Visible
end)
filterButton.Activated:Connect(function()
	Audio.Play("UIClick")
	filterOn = not filterOn
	filterButton.Text = "VHS filter: " .. (if filterOn then "On" else "Off")
	if Screens.OnFilterToggled then
		Screens.OnFilterToggled(filterOn)
	end
end)
sensButton.Activated:Connect(function()
	Audio.Play("UIClick")
	local index = table.find(SENS_STEPS, sensitivity) or 3
	index = index % #SENS_STEPS + 1
	sensitivity = SENS_STEPS[index]
	sensButton.Text = string.format("Mouse sensitivity: %.2g", sensitivity)
	if Screens.OnSensitivity then
		Screens.OnSensitivity(sensitivity)
	end
end)

function Screens.ShowMenu(show: boolean, unlocked: { string }?)
	if unlocked then
		fillEndings(unlocked)
	end
	menu.Visible = show
	endingsPanel.Visible = false
	setModal("Menu", show)
end

-- Ending screen -----------------------------------------------------------------------------------
local ending = Kit.new("Frame", {
	Name = "Ending",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	Visible = false,
	ZIndex = 20,
	Parent = gui,
})
local endingHeader = Kit.new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.18, 0),
	Size = UDim2.fromOffset(700, 26),
	Font = Kit.FontBold,
	TextSize = 16,
	TextColor3 = Color3.fromRGB(170, 166, 158),
	Text = "",
	ZIndex = 21,
	Parent = ending,
})
local endingTitle = Kit.new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.18, 30),
	Size = UDim2.fromOffset(800, 64),
	Font = Kit.FontStory,
	TextSize = 52,
	Text = "",
	ZIndex = 21,
	Parent = ending,
})
local endingBody = Kit.new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.18, 120),
	Size = UDim2.new(0.56, 0, 0, 300),
	Font = Kit.FontStory,
	TextSize = 21,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "",
	ZIndex = 21,
	Parent = ending,
})
local againButton = button("Play again", ending, 0)
againButton.AnchorPoint = Vector2.new(0.5, 1)
againButton.Position = UDim2.new(0.5, 0, 1, -80)
againButton.Size = UDim2.fromOffset(240, 44)
againButton.TextXAlignment = Enum.TextXAlignment.Center
againButton.ZIndex = 22
againButton.Visible = false

Screens.OnPlayAgain = nil :: (() -> ())?
againButton.Activated:Connect(function()
	Audio.Play("UIClick")
	ending.Visible = false
	setModal("Ending", false)
	if Screens.OnPlayAgain then
		Screens.OnPlayAgain()
	end
end)

function Screens.ShowEnding(id: string, unlocked: { string })
	local data = EndingsData.ById[id]
	if not data then
		return
	end
	local index = table.find(EndingsData.List, data) or 0
	ending.Visible = true
	againButton.Visible = false
	setModal("Ending", true)
	endingHeader.Text = string.format("ENDING %d / %d  ·  %d FOUND", index, #EndingsData.List, #unlocked)
	endingTitle.Text = data.Title
	endingTitle.TextColor3 = KIND_COLORS[data.Kind]
	endingTitle.TextTransparency = 1
	endingBody.Text = ""
	Kit.Tween(endingTitle, 1.5, { TextTransparency = 0 })
	task.wait(1.8)
	local text = ""
	for _, line in data.Text do
		text ..= (if text == "" then "" else "\n\n") .. line
		endingBody.Text = text
		endingBody.MaxVisibleGraphemes = utf8.len(text) or #text
		task.wait(math.clamp(#line * 0.045, 1.6, 4))
	end
	againButton.Visible = true
end

function Screens.Reset()
	choiceCallback = nil
	choiceFrame.Visible = false
	breath.Visible = false
	narration.Visible = false
	ending.Visible = false
	table.clear(modal)
	if Screens.OnModalChanged then
		Screens.OnModalChanged(false)
	end
end

return Screens
