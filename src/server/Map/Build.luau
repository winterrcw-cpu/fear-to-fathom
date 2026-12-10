--!strict
-- Small helpers for building the level out of plain parts.

local Build = {}

export type PartProps = {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3?,
	Material: Enum.Material?,
	Transparency: number?,
	CanCollide: boolean?,
	CanQuery: boolean?,
	CastShadow: boolean?,
	Shape: Enum.PartType?,
	Parent: Instance?,
	Reflectance: number?,
}

local function apply(part: BasePart, props: PartProps)
	part.Anchored = true
	part.Size = props.Size
	if props.CFrame then
		part.CFrame = props.CFrame
	elseif props.Position then
		part.Position = props.Position
	end
	part.Color = props.Color or Color3.fromRGB(160, 160, 160)
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Transparency = props.Transparency or 0
	part.Reflectance = props.Reflectance or 0
	part.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	part.CanQuery = if props.CanQuery == nil then true else props.CanQuery
	part.CastShadow = if props.CastShadow == nil then true else props.CastShadow
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Name = props.Name or "Part"
	part.Parent = props.Parent
end

function Build.Part(props: PartProps): Part
	local part = Instance.new("Part")
	if props.Shape then
		part.Shape = props.Shape
	end
	apply(part, props)
	return part
end

function Build.Wedge(props: PartProps): WedgePart
	local part = Instance.new("WedgePart")
	apply(part, props)
	return part
end

function Build.Truss(props: PartProps): TrussPart
	local part = Instance.new("TrussPart")
	apply(part, props)
	return part
end

-- An upright cylinder (Roblox cylinders run along X, so rotate onto Y).
function Build.Cylinder(props: PartProps & { Base: Vector3 }): Part
	local size = props.Size -- (diameter, height, diameter)
	local p = table.clone(props) :: any
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(size.Y, size.X, size.Z)
	p.CFrame = CFrame.new(props.Base + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Base = nil
	return Build.Part(p)
end

function Build.Model(name: string, parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

function Build.Folder(name: string, parent: Instance?): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

function Build.PointLight(parent: Instance, range: number, brightness: number, color: Color3, shadows: boolean?): PointLight
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = color
	light.Shadows = shadows == true
	light.Parent = parent
	return light
end

function Build.SpotLight(parent: Instance, face: Enum.NormalId, range: number, angle: number, brightness: number, color: Color3): SpotLight
	local light = Instance.new("SpotLight")
	light.Face = face
	light.Range = range
	light.Angle = angle
	light.Brightness = brightness
	light.Color = color
	light.Shadows = true
	light.Parent = parent
	return light
end

-- Text painted on one face of a part (signs, labels, plates). Returns the label so callers
-- can restyle it.
function Build.Label(part: BasePart, face: Enum.NormalId, text: string, colour: Color3, font: Enum.Font?, background: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 1
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.86)
	label.Position = UDim2.fromScale(0.03, 0.07)
	label.BackgroundTransparency = if background then 0 else 1
	label.BackgroundColor3 = background or Color3.new()
	label.Text = text
	label.TextColor3 = colour
	label.TextScaled = true
	label.Font = font or Enum.Font.GothamBold
	label.Parent = gui
	gui.Parent = part
	return label
end

export type Opening = {
	At: number, -- distance along the wall to the opening's centre
	Width: number,
	Bottom: number, -- world Y of the opening's bottom edge
	Top: number, -- world Y of the opening's top edge
	Glass: boolean?,
	Name: string?,
}

export type WallOptions = {
	Base: number, -- world Y of the bottom of the wall
	Height: number,
	Thickness: number?,
	Color: Color3,
	Material: Enum.Material?,
	Openings: { Opening }?,
	Parent: Instance,
	Name: string?,
}

-- Builds a straight wall from (x1, z1) to (x2, z2) with optional door/window holes.
-- Returns the glass panes it created, keyed by opening name.
function Build.Wall(x1: number, z1: number, x2: number, z2: number, opts: WallOptions): { [string]: BasePart }
	local a = Vector3.new(x1, 0, z1)
	local b = Vector3.new(x2, 0, z2)
	local delta = b - a
	local length = delta.Magnitude
	local dir = delta.Unit
	local yaw = math.atan2(-dir.Z, dir.X)
	local rot = CFrame.Angles(0, yaw, 0)
	local thickness = opts.Thickness or 1
	local top = opts.Base + opts.Height
	local glassPanes: { [string]: BasePart } = {}

	local function segment(t1: number, t2: number, y1: number, y2: number, name: string)
		if t2 - t1 < 0.05 or y2 - y1 < 0.05 then
			return
		end
		local mid = a + dir * ((t1 + t2) / 2)
		Build.Part({
			Name = name,
			Size = Vector3.new(t2 - t1, y2 - y1, thickness),
			CFrame = CFrame.new(mid.X, (y1 + y2) / 2, mid.Z) * rot,
			Color = opts.Color,
			Material = opts.Material or Enum.Material.SmoothPlastic,
			Parent = opts.Parent,
		})
	end

	local openings = table.clone(opts.Openings or {})
	table.sort(openings, function(o1, o2)
		return o1.At < o2.At
	end)

	local cursor = 0
	for _, o in openings do
		local s = o.At - o.Width / 2
		local e = o.At + o.Width / 2
		segment(cursor, s, opts.Base, top, opts.Name or "Wall")
		segment(s, e, opts.Base, o.Bottom, "Sill")
		segment(s, e, o.Top, top, "Header")
		if o.Glass then
			local mid = a + dir * o.At
			local glass = Build.Part({
				Name = o.Name or "Glass",
				Size = Vector3.new(o.Width, o.Top - o.Bottom, 0.15),
				CFrame = CFrame.new(mid.X, (o.Bottom + o.Top) / 2, mid.Z) * rot,
				Color = Color3.fromRGB(150, 170, 185),
				Material = Enum.Material.Glass,
				Transparency = 0.65,
				CastShadow = false,
				Parent = opts.Parent,
			})
			-- Window frame: a thin cross so it reads as a window at night.
			Build.Part({
				Name = "Mullion",
				Size = Vector3.new(0.2, o.Top - o.Bottom, thickness + 0.1),
				CFrame = CFrame.new(mid.X, (o.Bottom + o.Top) / 2, mid.Z) * rot,
				Color = Color3.fromRGB(235, 232, 220),
				Parent = opts.Parent,
			})
			Build.Part({
				Name = "Transom",
				Size = Vector3.new(o.Width, 0.2, thickness + 0.1),
				CFrame = CFrame.new(mid.X, (o.Bottom + o.Top) / 2, mid.Z) * rot,
				Color = Color3.fromRGB(235, 232, 220),
				Parent = opts.Parent,
			})
			glassPanes[o.Name or ("Glass" .. tostring(o.At))] = glass
		end
		cursor = e
	end
	segment(cursor, length, opts.Base, top, opts.Name or "Wall")
	return glassPanes
end

-- Shapes between two points -------------------------------------------------------------------

local function withShape(props: { [string]: any }, size: Vector3, cf: CFrame, shape: Enum.PartType?): Part
	local p = table.clone(props) :: any
	p.Size = size
	p.CFrame = cf
	p.Shape = shape
	return Build.Part(p)
end

-- A round rod (cylinder) running from a to b. `props` takes the usual PartProps minus Size/CFrame.
function Build.Rod(a: Vector3, b: Vector3, diameter: number, props: { [string]: any }): Part
	local delta = b - a
	local mid = (a + b) / 2
	local cf
	if math.abs(delta.Unit.Y) > 0.999 then
		cf = CFrame.new(mid) * CFrame.Angles(0, 0, math.rad(90))
	else
		cf = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0)
	end
	return withShape(props, Vector3.new(delta.Magnitude, diameter, diameter), cf, Enum.PartType.Cylinder)
end

-- A square-section beam (block) running from a to b.
function Build.Strut(a: Vector3, b: Vector3, width: number, height: number, props: { [string]: any }): Part
	local delta = b - a
	local mid = (a + b) / 2
	local cf
	if math.abs(delta.Unit.Y) > 0.999 then
		cf = CFrame.new(mid) * CFrame.Angles(math.rad(90), 0, 0)
	else
		cf = CFrame.lookAt(mid, b)
	end
	return withShape(props, Vector3.new(width, height, delta.Magnitude), cf, nil)
end

-- A sphere of the given diameter.
function Build.Ball(center: Vector3, diameter: number, props: { [string]: any }): Part
	return withShape(props, Vector3.one * diameter, CFrame.new(center), Enum.PartType.Ball)
end

-- A flat disc / drum: a cylinder whose round faces point along the CFrame's Y axis.
function Build.Disc(cf: CFrame, diameter: number, thickness: number, props: { [string]: any }): Part
	return withShape(props, Vector3.new(thickness, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
end

-- Marks a model that the client animates (see client/Ambient). The model's pivot is the axis.
--   "Spin": turns steadily around the pivot's Z axis at `speed` radians per second.
--   "Sway": swings back and forth around the pivot's X axis by `amount` radians.
function Build.Animate(model: Model, kind: "Spin" | "Sway", speed: number, amount: number?)
	model:SetAttribute("AnimSpeed", speed)
	model:SetAttribute("AnimAmount", amount or 0)
	model:SetAttribute("AnimPhase", math.random() * math.pi * 2)
	model:AddTag(kind)
end

return Build
