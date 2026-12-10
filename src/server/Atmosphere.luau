--!strict
-- Time-of-day presets. Lighting replicates, so setting it here changes it for the player.

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Atmosphere = {}

type Preset = {
	ClockTime: number,
	Brightness: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	FogColor: Color3,
	Density: number,
	Haze: number,
	Decay: Color3,
}

local PRESETS: { [string]: Preset } = {
	Dusk = {
		ClockTime = 18.35,
		Brightness = 1.4,
		Ambient = Color3.fromRGB(46, 40, 44),
		OutdoorAmbient = Color3.fromRGB(96, 80, 86),
		FogColor = Color3.fromRGB(196, 140, 120),
		Density = 0.34,
		Haze = 1.6,
		Decay = Color3.fromRGB(100, 70, 80),
	},
	Evening = {
		ClockTime = 20.2,
		Brightness = 0.5,
		Ambient = Color3.fromRGB(22, 22, 28),
		OutdoorAmbient = Color3.fromRGB(46, 52, 72),
		FogColor = Color3.fromRGB(60, 70, 92),
		Density = 0.4,
		Haze = 1.8,
		Decay = Color3.fromRGB(40, 44, 60),
	},
	Night = {
		ClockTime = 1.25,
		Brightness = 0.25,
		Ambient = Color3.fromRGB(10, 10, 14),
		OutdoorAmbient = Color3.fromRGB(26, 30, 42),
		FogColor = Color3.fromRGB(26, 30, 40),
		Density = 0.46,
		Haze = 2.2,
		Decay = Color3.fromRGB(18, 20, 28),
	},
	Dawn = {
		ClockTime = 6.7,
		Brightness = 1,
		Ambient = Color3.fromRGB(40, 40, 46),
		OutdoorAmbient = Color3.fromRGB(110, 110, 124),
		FogColor = Color3.fromRGB(170, 170, 180),
		Density = 0.45,
		Haze = 2.5,
		Decay = Color3.fromRGB(120, 120, 130),
	},
}

local function getAtmosphere(): Atmosphere
	local atmos = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmos then
		atmos = Instance.new("Atmosphere")
		atmos.Parent = Lighting
	end
	return atmos :: Atmosphere
end

function Atmosphere.Setup()
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 0.2
	Lighting.ExposureCompensation = 0
	Lighting.ShadowSoftness = 0.3
	Lighting.GeographicLatitude = 41
	for _, child in Lighting:GetChildren() do
		if child:IsA("Sky") then
			child:Destroy()
		end
	end
	local sky = Instance.new("Sky")
	sky.StarCount = 1500
	sky.MoonAngularSize = 9
	sky.SunAngularSize = 14
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting
	getAtmosphere()
end

function Atmosphere.Apply(name: string, duration: number?)
	local p = PRESETS[name]
	assert(p, "Unknown atmosphere preset " .. name)
	local atmos = getAtmosphere()
	local info = TweenInfo.new(duration or 0, Enum.EasingStyle.Sine)
	if (duration or 0) <= 0 then
		Lighting.ClockTime = p.ClockTime
		Lighting.Brightness = p.Brightness
		Lighting.Ambient = p.Ambient
		Lighting.OutdoorAmbient = p.OutdoorAmbient
		atmos.Color = p.FogColor
		atmos.Density = p.Density
		atmos.Haze = p.Haze
		atmos.Decay = p.Decay
		atmos.Glare = 0
		atmos.Offset = 0.1
		return
	end
	TweenService:Create(Lighting, info, {
		ClockTime = p.ClockTime,
		Brightness = p.Brightness,
		Ambient = p.Ambient,
		OutdoorAmbient = p.OutdoorAmbient,
	}):Play()
	TweenService:Create(atmos, info, {
		Color = p.FogColor,
		Density = p.Density,
		Haze = p.Haze,
		Decay = p.Decay,
	}):Play()
end

return Atmosphere
