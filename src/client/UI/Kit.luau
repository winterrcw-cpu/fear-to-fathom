--!strict
-- Tiny helpers for building UI in code.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Kit = {}

Kit.Font = Enum.Font.GothamMedium
Kit.FontBold = Enum.Font.GothamBold
Kit.FontStory = Enum.Font.SpecialElite

Kit.SpeakerColors = {
	Casey = Color3.fromRGB(170, 200, 230),
	Gran = Color3.fromRGB(236, 196, 120),
	Man = Color3.fromRGB(214, 110, 96),
	Dale = Color3.fromRGB(214, 110, 96),
	Pruitt = Color3.fromRGB(200, 170, 130),
	["Answering machine"] = Color3.fromRGB(170, 170, 170),
	Dispatcher = Color3.fromRGB(140, 200, 150),
	Deputy = Color3.fromRGB(140, 200, 150),
	Clerk = Color3.fromRGB(190, 190, 190),
}

-- Kit.new("TextLabel", { Text = "hi", Parent = x }, { Kit.new("UICorner") })
function Kit.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then
		(inst :: any).BorderSizePixel = 0
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") then
		local t = inst :: any
		t.Font = Kit.Font
		t.TextColor3 = Color3.fromRGB(235, 232, 224)
		t.BackgroundTransparency = 1
		t.TextSize = 18
	end
	if inst:IsA("GuiButton") then
		(inst :: any).AutoButtonColor = false
	end
	local parent = nil
	if props then
		for k, v in props do
			if k == "Parent" then
				parent = v
			else
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Kit.Screen(name: string, order: number): ScreenGui
	return Kit.new("ScreenGui", {
		Name = name,
		DisplayOrder = order,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
end

function Kit.Tween(inst: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?): Tween
	local tween = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Sine, Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

function Kit.Escape(text: string): string
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function Kit.Hex(c: Color3): string
	return string.format("#%02x%02x%02x", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end

return Kit
