--!strict
-- In-game HUD: crosshair, interaction prompt, task list, subtitles, toasts, hints,
-- time cards and the fade-to-black layer.

local Kit = require(script.Parent.Kit)

local Hud = {}

local gui = Kit.Screen("ToldHud", 10)

-- Crosshair ---------------------------------------------------------------------------------
local crosshair = Kit.new("Frame", {
	Name = "Crosshair",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(4, 4),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.45,
	Parent = gui,
}, { Kit.new("UICorner", { CornerRadius = UDim.new(1, 0) }) })

local prompt = Kit.new("TextLabel", {
	Name = "Prompt",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.5, 22),
	Size = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	TextSize = 17,
	TextStrokeTransparency = 0.55,
	RichText = true,
	Text = "",
	Visible = false,
	Parent = gui,
})

-- On touch screens the prompt has no key; the USE button does it.
Hud.TouchMode = false

function Hud.SetPrompt(text: string?)
	if text then
		prompt.Text = if Hud.TouchMode then Kit.Escape(text) else string.format('<font color="#e8c37a">[E]</font>  %s', Kit.Escape(text))
		prompt.Visible = true
		crosshair.Size = UDim2.fromOffset(7, 7)
		crosshair.BackgroundTransparency = 0.1
	else
		prompt.Visible = false
		crosshair.Size = UDim2.fromOffset(4, 4)
		crosshair.BackgroundTransparency = 0.45
	end
end

function Hud.SetCrosshairVisible(visible: boolean)
	crosshair.Visible = visible
end

-- Objectives -------------------------------------------------------------------------------
local objectives = Kit.new("Frame", {
	Name = "Objectives",
	Position = UDim2.fromOffset(34, 30),
	Size = UDim2.fromOffset(420, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	Kit.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local objTitle = Kit.new("TextLabel", {
	Name = "Title",
	LayoutOrder = 0,
	Size = UDim2.new(1, 0, 0, 18),
	Font = Kit.FontBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(200, 196, 186),
	TextTransparency = 0.25,
	Text = "TASKS",
	Visible = false,
	Parent = objectives,
})

function Hud.SetObjectives(list: { { Text: string, Done: boolean } })
	for _, child in objectives:GetChildren() do
		if child:IsA("TextLabel") and child.Name == "Item" then
			child:Destroy()
		end
	end
	objTitle.Visible = #list > 0
	for i, o in list do
		local label = Kit.new("TextLabel", {
			Name = "Item",
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 17,
			RichText = true,
			TextStrokeTransparency = 0.7,
			TextTransparency = 1,
			Text = if o.Done then "■  <s>" .. Kit.Escape(o.Text) .. "</s>" else "□  " .. Kit.Escape(o.Text),
			TextColor3 = if o.Done then Color3.fromRGB(150, 150, 140) else Color3.fromRGB(240, 236, 226),
			Parent = objectives,
		})
		Kit.Tween(label, 0.6, { TextTransparency = 0 })
	end
end

-- Subtitles --------------------------------------------------------------------------------
local subtitle = Kit.new("TextLabel", {
	Name = "Subtitle",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -64),
	Size = UDim2.new(0.62, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	TextWrapped = true,
	RichText = true,
	TextSize = 21,
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	TextTransparency = 1,
	Text = "",
	ZIndex = 55,
	Parent = gui,
}, { Kit.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }) })

local subtitleToken = 0
function Hud.Subtitle(speaker: string?, text: string, duration: number)
	subtitleToken += 1
	local token = subtitleToken
	local body = Kit.Escape(text)
	if speaker == "Casey" then
		body = "<i>" .. body .. "</i>"
	end
	if speaker then
		local color = Kit.SpeakerColors[speaker] or Color3.fromRGB(220, 220, 220)
		subtitle.Text = string.format('<font color="%s"><b>%s:</b></font> %s', Kit.Hex(color), Kit.Escape(speaker), body)
	else
		subtitle.Text = body
	end
	subtitle.TextTransparency = 0
	subtitle.BackgroundTransparency = 0.55
	task.delay(duration, function()
		if token == subtitleToken then
			Kit.Tween(subtitle, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 })
		end
	end)
end

-- Toasts and hints ---------------------------------------------------------------------------
local notify = Kit.new("TextLabel", {
	Name = "Notify",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 64),
	Size = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	TextSize = 17,
	TextTransparency = 1,
	TextStrokeTransparency = 1,
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	Text = "",
	Parent = gui,
}, { Kit.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })

local notifyToken = 0
function Hud.Notify(text: string)
	notifyToken += 1
	local token = notifyToken
	notify.Text = text
	notify.TextTransparency = 0
	notify.BackgroundTransparency = 0.6
	task.delay(2.8, function()
		if token == notifyToken then
			Kit.Tween(notify, 0.6, { TextTransparency = 1, BackgroundTransparency = 1 })
		end
	end)
end

local hint = Kit.new("TextLabel", {
	Name = "Hint",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -30, 1, -26),
	Size = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(210, 206, 196),
	TextTransparency = 1,
	Text = "",
	Parent = gui,
})

local hintToken = 0
function Hud.Hint(text: string, duration: number)
	hintToken += 1
	local token = hintToken
	hint.Text = text
	Kit.Tween(hint, 0.4, { TextTransparency = 0.1 })
	task.delay(duration, function()
		if token == hintToken then
			Kit.Tween(hint, 0.8, { TextTransparency = 1 })
		end
	end)
end

-- Fade and time cards ------------------------------------------------------------------------
local fade = Kit.new("Frame", {
	Name = "Fade",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0,
	ZIndex = 50,
	Parent = gui,
})

function Hud.Fade(black: boolean, time: number)
	if time <= 0 then
		fade.BackgroundTransparency = if black then 0 else 1
	else
		Kit.Tween(fade, time, { BackgroundTransparency = if black then 0 else 1 })
	end
end

local clockTitle = Kit.new("TextLabel", {
	Name = "ClockTitle",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.47),
	Size = UDim2.fromOffset(600, 70),
	Font = Kit.FontStory,
	TextSize = 54,
	TextTransparency = 1,
	Text = "",
	ZIndex = 60,
	Parent = gui,
})
local clockSub = Kit.new("TextLabel", {
	Name = "ClockSub",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.47, 40),
	Size = UDim2.fromOffset(600, 30),
	Font = Kit.FontStory,
	TextSize = 22,
	TextColor3 = Color3.fromRGB(170, 166, 158),
	TextTransparency = 1,
	Text = "",
	ZIndex = 60,
	Parent = gui,
})

function Hud.Clock(title: string, sub: string?, duration: number)
	clockTitle.Text = title
	clockSub.Text = sub or ""
	Kit.Tween(clockTitle, 0.8, { TextTransparency = 0 })
	Kit.Tween(clockSub, 0.8, { TextTransparency = 0.1 })
	task.delay(math.max(duration - 0.8, 0.2), function()
		Kit.Tween(clockTitle, 0.8, { TextTransparency = 1 })
		Kit.Tween(clockSub, 0.8, { TextTransparency = 1 })
	end)
end

-- Stamina: a thin bar that only appears while it's not full.
local staminaBar = Kit.new("Frame", {
	Name = "Stamina",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	Size = UDim2.fromOffset(160, 3),
	BackgroundColor3 = Color3.fromRGB(60, 60, 60),
	BackgroundTransparency = 0.5,
	Visible = false,
	Parent = gui,
})
local staminaFill = Kit.new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(220, 216, 206),
	BackgroundTransparency = 0.2,
	Parent = staminaBar,
})

function Hud.SetStamina(fraction: number)
	staminaBar.Visible = fraction < 0.995
	staminaFill.Size = UDim2.fromScale(fraction, 1)
end

-- Game pass status (top right), e.g. "[G] Unseen · ready".
local passStatus = Kit.new("TextLabel", {
	Name = "PassStatus",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -30, 0, 30),
	Size = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = Color3.fromRGB(200, 196, 186),
	TextTransparency = 0.25,
	TextStrokeTransparency = 0.7,
	Text = "",
	Visible = false,
	Parent = gui,
})
local passText: string? = nil
local hudVisible = false

function Hud.SetPassStatus(text: string?, active: boolean)
	passText = text
	passStatus.Text = text or ""
	passStatus.TextColor3 = if active then Color3.fromRGB(170, 200, 255) else Color3.fromRGB(200, 196, 186)
	passStatus.TextTransparency = if active then 0 else 0.25
	passStatus.Visible = hudVisible and text ~= nil
end

function Hud.SetVisible(visible: boolean)
	hudVisible = visible
	passStatus.Visible = visible and passText ~= nil
	objectives.Visible = visible
	crosshair.Visible = visible
	if not visible then
		prompt.Visible = false
	end
end

function Hud.Reset()
	Hud.SetObjectives({})
	subtitle.TextTransparency = 1
	subtitle.BackgroundTransparency = 1
	hint.TextTransparency = 1
	notify.TextTransparency = 1
	notify.BackgroundTransparency = 1
end

return Hud
