--!strict
-- Casey's flip phone: text messages (TAB to open) and the in-call banner.

local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Kit)
local Audio = require(script.Parent.Parent.Audio)

local Phone = {}

local gui = Kit.Screen("ToldPhone", 15)

local OPEN_POS = UDim2.new(1, -36, 1, -36)
local CLOSED_POS = UDim2.new(1, -36, 1, 460)

local body = Kit.new("Frame", {
	Name = "Phone",
	AnchorPoint = Vector2.new(1, 1),
	Position = CLOSED_POS,
	Size = UDim2.fromOffset(250, 420),
	BackgroundColor3 = Color3.fromRGB(26, 28, 30),
	Parent = gui,
}, {
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 18) }),
	Kit.new("UIStroke", { Color = Color3.fromRGB(70, 74, 78), Thickness = 2 }),
})

local screen = Kit.new("Frame", {
	Name = "Screen",
	Position = UDim2.fromOffset(14, 34),
	Size = UDim2.new(1, -28, 1, -78),
	BackgroundColor3 = Color3.fromRGB(150, 172, 150),
	Parent = body,
}, { Kit.new("UICorner", { CornerRadius = UDim.new(0, 6) }) })

Kit.new("TextLabel", {
	Name = "Header",
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundColor3 = Color3.fromRGB(110, 132, 110),
	BackgroundTransparency = 0,
	TextColor3 = Color3.fromRGB(20, 30, 20),
	Font = Kit.FontBold,
	TextSize = 14,
	Text = "MESSAGES",
	Parent = screen,
}, { Kit.new("UICorner", { CornerRadius = UDim.new(0, 6) }) })

local list = Kit.new("ScrollingFrame", {
	Name = "List",
	Position = UDim2.fromOffset(6, 32),
	Size = UDim2.new(1, -12, 1, -38),
	BackgroundTransparency = 1,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Color3.fromRGB(40, 60, 40),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = screen,
}, { Kit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local empty = Kit.new("TextLabel", {
	Name = "Empty",
	Size = UDim2.new(1, 0, 0, 40),
	TextColor3 = Color3.fromRGB(40, 60, 40),
	TextSize = 14,
	Text = "No messages",
	Parent = list,
})

Kit.new("TextLabel", {
	Name = "Keys",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.fromOffset(200, 20),
	TextColor3 = Color3.fromRGB(120, 124, 128),
	TextSize = 12,
	Text = "[TAB] close",
	Parent = body,
})

local count = 0
local open = false

function Phone.SetOpen(state: boolean)
	open = state
	Kit.Tween(body, 0.35, { Position = if state then OPEN_POS else CLOSED_POS })
end

function Phone.Toggle()
	Phone.SetOpen(not open)
end

function Phone.AddMessage(from: string, text: string)
	count += 1
	empty.Visible = false
	Kit.new("TextLabel", {
		Name = "Message",
		LayoutOrder = -count, -- newest first
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(20, 30, 20),
		TextSize = 14,
		Text = string.format("<b>%s</b>\n%s", Kit.Escape(from), Kit.Escape(text)),
		Parent = list,
	})
	Audio.Play("PhoneBuzz")
	-- Pop the phone up so the message is seen, then tuck it away again.
	if not open then
		Phone.SetOpen(true)
		task.delay(6, function()
			if open then
				Phone.SetOpen(false)
			end
		end)
	end
end

-- Call banner -----------------------------------------------------------------------------------
local banner = Kit.new("Frame", {
	Name = "CallBanner",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -30, 0, 30),
	Size = UDim2.fromOffset(230, 56),
	BackgroundColor3 = Color3.fromRGB(20, 22, 24),
	BackgroundTransparency = 0.2,
	Visible = false,
	Parent = gui,
}, { Kit.new("UICorner", { CornerRadius = UDim.new(0, 10) }) })
local bannerName = Kit.new("TextLabel", {
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.new(1, -28, 0, 22),
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Kit.FontBold,
	TextSize = 16,
	Text = "",
	Parent = banner,
})
local bannerTime = Kit.new("TextLabel", {
	Position = UDim2.fromOffset(14, 30),
	Size = UDim2.new(1, -28, 0, 18),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(140, 200, 150),
	TextSize = 13,
	Text = "00:00",
	Parent = banner,
})

local callToken = 0
function Phone.SetCall(caller: string?)
	callToken += 1
	local token = callToken
	if not caller then
		banner.Visible = false
		return
	end
	bannerName.Text = caller
	banner.Visible = true
	local start = os.clock()
	task.spawn(function()
		while token == callToken do
			local s = math.floor(os.clock() - start)
			bannerTime.Text = string.format("%02d:%02d", s // 60, s % 60)
			task.wait(0.5)
		end
	end)
end

function Phone.Reset()
	for _, child in list:GetChildren() do
		if child.Name == "Message" then
			child:Destroy()
		end
	end
	count = 0
	empty.Visible = true
	Phone.SetCall(nil)
	Phone.SetOpen(false)
end

Phone.Enabled = false
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not Phone.Enabled then
		return
	end
	if input.KeyCode == Enum.KeyCode.Tab then
		Phone.Toggle()
	end
end)

return Phone
