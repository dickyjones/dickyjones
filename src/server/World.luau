-- Builds the map from code, so the place needs no hand-made assets to run.
-- Once you're building in Studio, feel free to replace this with a real map;
-- just keep a part named "SellPad" and the crate stands in Workspace.Map.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)

local World = {}

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

local function billboard(adornee: BasePart, title: string, subtitle: string?, color: Color3, height: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 90)
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 150
	gui.Parent = adornee

	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.fromScale(1, 0.6)
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextScaled = true
	titleLabel.Text = title
	titleLabel.TextColor3 = color
	titleLabel.TextStrokeTransparency = 0.2
	titleLabel.Parent = gui

	if subtitle then
		local sub = titleLabel:Clone()
		sub.Position = UDim2.fromScale(0, 0.6)
		sub.Size = UDim2.fromScale(1, 0.4)
		sub.Text = subtitle
		sub.TextColor3 = Color3.new(1, 1, 1)
		sub.Parent = gui
	end
	return gui
end

local function setupLighting()
	Lighting.ClockTime = 16.8
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 120, 110)
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.35
	atmosphere.Color = Color3.fromRGB(255, 190, 150)
	atmosphere.Decay = Color3.fromRGB(120, 70, 90)
	atmosphere.Glare = 0.3
	atmosphere.Haze = 1.5
	atmosphere.Parent = Lighting
end

-- Returns { sellPad: Part, cratePrompts: { [crateId]: ProximityPrompt } }
function World.Build()
	setupLighting()

	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace

	part({
		Name = "Ground",
		Size = Vector3.new(512, 4, 512),
		Position = Vector3.new(0, -2, 0),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(95, 60, 50),
		Parent = map,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Material = Enum.Material.Basalt
	spawn.Color = Color3.fromRGB(60, 40, 40)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = map
	billboard(spawn, Config.GameName, "Click to mine memes!", Color3.fromRGB(255, 220, 60), 12)

	-- Crater rim and glowing meme crystals for scenery.
	local rng = Random.new(42)
	for i = 1, 40 do
		local angle = (i / 40) * math.pi * 2 + rng:NextNumber(-0.05, 0.05)
		local radius = rng:NextNumber(110, 140)
		local size = rng:NextNumber(10, 28)
		part({
			Name = "Rock",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size, size * rng:NextNumber(0.6, 1.2), size),
			Position = Vector3.new(math.cos(angle) * radius, size * 0.2, math.sin(angle) * radius),
			Material = Enum.Material.Rock,
			Color = Color3.fromRGB(110 + rng:NextInteger(-15, 15), 70, 55),
			Parent = map,
		})
	end
	local oreColors = {
		Color3.fromRGB(255, 120, 40),
		Color3.fromRGB(120, 220, 255),
		Color3.fromRGB(190, 90, 255),
		Color3.fromRGB(255, 220, 80),
	}
	for _ = 1, 30 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(45, 100)
		local s = rng:NextNumber(1.5, 4)
		local crystal = part({
			Name = "OreCrystal",
			Size = Vector3.new(s, s * 2, s),
			CFrame = CFrame.new(math.cos(angle) * radius, s * 0.7, math.sin(angle) * radius)
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)),
			Material = Enum.Material.Neon,
			Color = oreColors[rng:NextInteger(1, #oreColors)],
			CanCollide = false,
			Parent = map,
		})
		local light = Instance.new("PointLight")
		light.Color = crystal.Color
		light.Range = 10
		light.Brightness = 1
		light.Parent = crystal
	end

	-- Sell pad
	local sellPad = part({
		Name = "SellPad",
		Size = Vector3.new(16, 1.2, 16),
		Position = Vector3.new(34, 0.6, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(80, 230, 120),
		Parent = map,
	})
	billboard(sellPad, "POST MEMES", "Step here to get likes!", Color3.fromRGB(120, 255, 150), 6)

	-- Crate stands
	local cratePrompts = {}
	for index, crate in Config.Crates do
		local z = (index - 2) * 26
		local pedestal = part({
			Name = crate.id .. "CrateStand",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 12, 12),
			CFrame = CFrame.new(-36, 1.5, z) * CFrame.Angles(0, 0, math.rad(90)),
			Material = Enum.Material.Marble,
			Color = Color3.fromRGB(70, 60, 80),
			Parent = map,
		})
		local box = part({
			Name = crate.id .. "Crate",
			Size = Vector3.new(6, 6, 6),
			CFrame = CFrame.new(-36, 6.5, z) * CFrame.Angles(0, math.rad(25), 0),
			Material = Enum.Material.WoodPlanks,
			Color = crate.color,
			Parent = map,
		})
		-- "?" on every side so it reads as a mystery box.
		for _, face in Enum.NormalId:GetEnumItems() do
			if face ~= Enum.NormalId.Bottom then
				local surface = Instance.new("SurfaceGui")
				surface.Face = face
				surface.CanvasSize = Vector2.new(100, 100)
				surface.Parent = box
				local mark = Instance.new("TextLabel")
				mark.BackgroundTransparency = 1
				mark.Size = UDim2.fromScale(1, 1)
				mark.Font = Enum.Font.FredokaOne
				mark.TextScaled = true
				mark.Text = "?"
				mark.TextColor3 = Color3.new(1, 1, 1)
				mark.TextStrokeTransparency = 0
				mark.Parent = surface
			end
		end
		billboard(box, crate.name, Format.Number(crate.cost) .. " likes", crate.color, 6)

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = crate.name .. " (" .. Format.Number(crate.cost) .. " likes)"
		prompt.HoldDuration = 0.25
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = pedestal
		cratePrompts[crate.id] = prompt
	end

	return {
		sellPad = sellPad,
		cratePrompts = cratePrompts,
	}
end

-- A simple pickaxe tool made from parts.
function World.MakePickaxe(): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Pickaxe"
	tool.CanBeDropped = false
	tool.GripPos = Vector3.new(0, -1.2, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 4, 0.4)
	handle.Material = Enum.Material.Wood
	handle.Color = Color3.fromRGB(110, 75, 45)
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(0.5, 0.6, 3)
	head.Material = Enum.Material.Metal
	head.Color = Config.Pickaxes[1].color
	head.CanCollide = false
	head.Massless = true
	head.CFrame = handle.CFrame * CFrame.new(0, 1.8, 0)
	head.Parent = tool

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = head
	weld.Parent = handle

	return tool
end

return World
