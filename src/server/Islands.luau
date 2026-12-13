-- Builds the hub and the ring of player islands, and floats each island
-- up or down to match its balloon count.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.Shared.Config)

local Islands = {}

-- Main sets these.
Islands.Handlers = {
	hubPad = function(_player: Player, _plot) end, -- touched a hub launcher
	islandPad = function(_player: Player, _plot) end, -- touched an island's "To Hub" pad
	cloudSea = function(_player: Player) end, -- fell off
}

local world: Folder
local plots = {}
local plotByPlayer: { [Player]: any } = {}

----------------------------------------------------------------------
-- Part helpers
----------------------------------------------------------------------
local function part(props): BasePart
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

-- A vertical disc whose top face sits at `top`.
local function disc(top: CFrame, radius: number, thickness: number, props)
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(thickness, radius * 2, radius * 2)
	props.CFrame = top * CFrame.new(0, -thickness / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
	return part(props)
end

local function billboard(adornee: BasePart, text: string, color: Color3, offset: number, size: Vector2?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset((size or Vector2.new(240, 50)).X, (size or Vector2.new(240, 50)).Y)
	gui.StudsOffset = Vector3.new(0, offset, 0)
	gui.MaxDistance = 250
	gui.Parent = adornee
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.1
	label.Parent = gui
	return label
end

function Islands.MakeBalloon(color: Color3, diameter: number, material: Enum.Material?): BasePart
	local mat = material or Enum.Material.SmoothPlastic
	return part({
		Name = "Balloon",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(diameter, diameter, diameter),
		Color = color,
		Material = mat,
		Reflectance = if mat == Enum.Material.SmoothPlastic then 0.15 else 0,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	})
end

----------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------
local function plotPosition(index: number): Vector3
	local angle = (index - 1) / Config.MaxPlots * math.pi * 2
	return Vector3.new(
		Config.HubCenter.X + math.cos(angle) * Config.PlotRingRadius,
		Config.PlotBaseHeight,
		Config.HubCenter.Z + math.sin(angle) * Config.PlotRingRadius
	)
end

-- Unit vector (flat) from a plot toward the hub.
local function towardHub(index: number): Vector3
	local p = plotPosition(index)
	local d = Vector3.new(Config.HubCenter.X - p.X, 0, Config.HubCenter.Z - p.Z)
	return d.Unit
end

local function setupLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 3
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 180, 210)
	local sky = Instance.new("Atmosphere")
	sky.Density = 0.25
	sky.Color = Color3.fromRGB(200, 225, 255)
	sky.Decay = Color3.fromRGB(150, 190, 255)
	sky.Haze = 1
	sky.Parent = Lighting
end

local function buildHub()
	local hub = Instance.new("Model")
	hub.Name = "Hub"
	hub.Parent = world
	local top = CFrame.new(Config.HubCenter)

	disc(top, Config.HubRadius, 8, { Name = "Grass", Material = Enum.Material.Grass, Color = Color3.fromRGB(110, 200, 90), Parent = hub })
	disc(top * CFrame.new(0, -8, 0), Config.HubRadius * 0.8, 14, { Name = "Dirt", Material = Enum.Material.Ground, Color = Color3.fromRGB(140, 100, 70), Parent = hub })
	disc(top * CFrame.new(0, -22, 0), Config.HubRadius * 0.45, 16, { Name = "Rock", Material = Enum.Material.Rock, Color = Color3.fromRGB(120, 110, 110), Parent = hub })

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = top * CFrame.new(0, 0.5, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = hub

	local sign = part({ Name = "Sign", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = top * CFrame.new(0, 18, 0), Parent = hub })
	billboard(sign, Config.GameName, Color3.fromRGB(255, 220, 80), 0, Vector2.new(420, 90))

	-- Trees
	local rng = Random.new(7)
	for i = 1, 10 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(20, Config.HubRadius - 15)
		local base = top * CFrame.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		part({ Name = "Trunk", Size = Vector3.new(2, 8, 2), CFrame = base * CFrame.new(0, 4, 0), Material = Enum.Material.Wood, Color = Color3.fromRGB(120, 80, 50), Parent = hub })
		part({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(9, 9, 9), CFrame = base * CFrame.new(0, 10, 0), Material = Enum.Material.Grass, Color = Color3.fromRGB(70 + i * 5, 170, 80), Parent = hub })
	end

	-- Decorative clouds around the world
	for _ = 1, 30 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(100, 420)
		local cloud = part({
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1, 1, 1) * rng:NextNumber(14, 30),
			Position = Vector3.new(math.cos(angle) * r, rng:NextNumber(-10, 140), math.sin(angle) * r),
			Material = Enum.Material.SmoothPlastic,
			Color = Color3.new(1, 1, 1),
			Transparency = 0.15,
			CanCollide = false,
			CanQuery = false,
			Parent = world,
		})
		cloud.CastShadow = false
	end

	-- The cloud sea far below sends fallers home.
	local sea = part({
		Name = "CloudSea",
		Size = Vector3.new(2048, 4, 2048),
		Position = Vector3.new(0, Config.CloudSeaHeight, 0),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(240, 245, 255),
		Transparency = 0.25,
		CanCollide = false,
		Parent = world,
	})
	sea.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player then
			Islands.Handlers.cloudSea(player)
		end
	end)

	-- One launcher per plot, on the hub's edge, facing that plot.
	for index, plot in plots do
		local dir = -towardHub(index)
		local padTop = CFrame.new(Config.HubCenter + dir * (Config.HubRadius - 10))
		local pad = disc(padTop * CFrame.new(0, 0.6, 0), 5, 1.2, {
			Name = "Launcher" .. index,
			Material = Enum.Material.Neon,
			Color = Config.BalloonColors[(index - 1) % #Config.BalloonColors + 1],
			Parent = hub,
		})
		plot.hubPad = pad
		plot.hubLabel = billboard(pad, "Empty island", Color3.new(1, 1, 1), 5)
		pad.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player and plot.owner then
				Islands.Handlers.hubPad(player, plot)
			end
		end)
	end
end

----------------------------------------------------------------------
-- Island balloon cluster
----------------------------------------------------------------------
local function rebuildCluster(plot)
	local visible = math.min(50, plot.balloons)
	local key = visible .. "|" .. tostring(plot.skin)
	if plot.clusterKey == key then
		return
	end
	plot.clusterKey = key
	if plot.cluster then
		plot.cluster:Destroy()
	end
	local cluster = Instance.new("Folder")
	cluster.Name = "Balloons"
	cluster.Parent = plot.model
	plot.cluster = cluster

	local pivot = plot.model:GetPivot()
	local spread = 4 + math.sqrt(visible) * 1.6
	local center = pivot * CFrame.new(0, 20 + spread * 0.6, 0)
	local rng = Random.new(plot.index * 1000)
	for i = 1, visible do
		local dir = rng:NextUnitVector()
		local r = spread * rng:NextNumber() ^ (1 / 3)
		local offset = Vector3.new(dir.X * r, dir.Y * r * 0.8, dir.Z * r)
		local color, material = Config.SkinLook(plot.skin, rng:NextInteger(1, 1000), 1000)
		if Config.SkinsById[plot.skin] and Config.SkinsById[plot.skin].rainbow then
			color = Color3.fromHSV((i / visible) % 1, 0.85, 1)
		end
		local balloon = Islands.MakeBalloon(color, rng:NextNumber(3.2, 4.2), material)
		balloon.CFrame = center * CFrame.new(offset)
		balloon.Parent = cluster
	end
	if visible > 0 then
		local postTop = pivot * CFrame.new(0, 11, 0)
		local length = (center.Position - postTop.Position).Magnitude
		part({
			Name = "String",
			Size = Vector3.new(0.15, 0.15, length),
			CFrame = CFrame.lookAt(postTop.Position, center.Position) * CFrame.new(0, 0, -length / 2),
			Color = Color3.new(1, 1, 1),
			CanCollide = false,
			CanQuery = false,
			Parent = cluster,
		})
	end
end

----------------------------------------------------------------------
-- Islands
----------------------------------------------------------------------
local function buildIsland(plot, player: Player)
	local model = Instance.new("Model")
	model.Name = player.Name .. "_Island"
	local pos = plotPosition(plot.index)
	local top = CFrame.new(pos.X, plot.currentY, pos.Z)
	local hubDir = towardHub(plot.index)
	local R = Config.PlotRadius

	disc(top, R, 6, { Name = "Grass", Material = Enum.Material.Grass, Color = Color3.fromRGB(120, 210, 100), Parent = model })
	disc(top * CFrame.new(0, -6, 0), R * 0.78, 10, { Name = "Dirt", Material = Enum.Material.Ground, Color = Color3.fromRGB(150, 105, 70), Parent = model })
	disc(top * CFrame.new(0, -16, 0), R * 0.42, 12, { Name = "Rock", Material = Enum.Material.Rock, Color = Color3.fromRGB(125, 115, 115), Parent = model })

	-- Balloon post: tie balloons here (owner) or steal them (everyone else).
	part({ Name = "Post", Size = Vector3.new(1.2, 10, 1.2), CFrame = top * CFrame.new(0, 5, 0), Material = Enum.Material.Wood, Color = Color3.fromRGB(150, 100, 60), Parent = model })
	local knob = part({
		Name = "PostKnob",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.4, 2.4, 2.4),
		CFrame = top * CFrame.new(0, 10.8, 0),
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(255, 220, 80),
		Parent = model,
	})
	knob:SetAttribute("OwnerUserId", player.UserId)
	knob:SetAttribute("PlotIndex", plot.index)

	local tie = Instance.new("ProximityPrompt")
	tie.Name = "TiePrompt"
	tie.ActionText = "Tie balloons"
	tie.ObjectText = "Your island"
	tie.HoldDuration = 0
	tie.MaxActivationDistance = 14
	tie.RequiresLineOfSight = false
	tie.Parent = knob

	local steal = Instance.new("ProximityPrompt")
	steal.Name = "StealPrompt"
	steal.ActionText = "Steal balloons"
	steal.ObjectText = player.DisplayName .. "'s island"
	steal.HoldDuration = Config.StealHoldSeconds
	steal.MaxActivationDistance = 12
	steal.RequiresLineOfSight = false
	steal.UIOffset = Vector2.new(0, 70)
	steal.Parent = knob

	-- Pump
	local side = Vector3.new(-hubDir.Z, 0, hubDir.X)
	local pump = part({
		Name = "Pump",
		Size = Vector3.new(5, 5, 5),
		CFrame = top * CFrame.new(side * 14 + Vector3.new(0, 2.5, 0)),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(70, 150, 255),
		Parent = model,
	})
	plot.pumpLabel = billboard(pump, "Pump", Color3.new(1, 1, 1), 5)

	-- "To Hub" pad on the side facing the hub
	local pad = disc(top * CFrame.new(hubDir * (R - 7) + Vector3.new(0, 0.6, 0)), 4.5, 1.2, {
		Name = "ToHubPad",
		Material = Enum.Material.Neon,
		Color = Color3.fromRGB(120, 255, 170),
		Parent = model,
	})
	billboard(pad, "To Hub", Color3.fromRGB(150, 255, 190), 4)
	pad.Touched:Connect(function(hit)
		local toucher = Players:GetPlayerFromCharacter(hit.Parent)
		if toucher then
			Islands.Handlers.islandPad(toucher, plot)
		end
	end)

	local nameAnchor = part({ Name = "NameAnchor", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = top * CFrame.new(0, 14, 0), Parent = model })
	plot.nameLabel = billboard(nameAnchor, player.DisplayName .. "'s Island", Color3.fromRGB(255, 255, 255), 0, Vector2.new(300, 50))

	model.WorldPivot = top
	model.Parent = world
	plot.model = model
	plot.knob = knob
	plot.tiePrompt = tie
	plot.stealPrompt = steal
end

function Islands.Init()
	world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace
	setupLighting()
	for index = 1, Config.MaxPlots do
		plots[index] = { index = index, owner = nil, balloons = 0, shieldUntil = 0 }
	end
	buildHub()

	RunService.Heartbeat:Connect(function(dt)
		for _, plot in plots do
			if plot.model and plot.currentY ~= plot.targetY then
				local step = Config.RiseSpeed * dt
				local diff = plot.targetY - plot.currentY
				plot.currentY = if math.abs(diff) <= step then plot.targetY else plot.currentY + math.sign(diff) * step
				local pivot = plot.model:GetPivot()
				plot.model:PivotTo(CFrame.new(pivot.X, plot.currentY, pivot.Z))
			end
		end
	end)
end

function Islands.Claim(player: Player)
	for _, plot in plots do
		if not plot.owner then
			plot.owner = player
			plot.shieldUntil = 0
			plot.clusterKey = nil
			plot.cluster = nil
			plot.settled = false
			plot.targetY = Config.PlotBaseHeight
			plot.currentY = Config.PlotBaseHeight
			buildIsland(plot, player)
			plot.hubLabel.Text = "Fly to " .. player.DisplayName
			plotByPlayer[player] = plot
			return plot
		end
	end
	return nil
end

function Islands.Release(player: Player)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plotByPlayer[player] = nil
	if plot.model then
		plot.model:Destroy()
	end
	plot.model = nil
	plot.owner = nil
	plot.balloons = 0
	plot.hubLabel.Text = "Empty island"
end

function Islands.PlotOf(player: Player)
	return plotByPlayer[player]
end

function Islands.All()
	return plots
end

-- Updates the island's balloons, height and pump sign.
function Islands.Update(plot, balloons: number, skinId: string, pumpText: string)
	plot.balloons = balloons
	plot.skin = skinId
	plot.targetY = Config.PlotBaseHeight + Config.IslandLift(balloons)
	if plot.model then
		-- Jump straight to height when the island first appears.
		if plot.currentY == Config.PlotBaseHeight and not plot.settled then
			plot.settled = true
			plot.currentY = plot.targetY
			local pivot = plot.model:GetPivot()
			plot.model:PivotTo(CFrame.new(pivot.X, plot.currentY, pivot.Z))
		end
		rebuildCluster(plot)
		plot.pumpLabel.Text = pumpText
	end
end

-- Where to put a player arriving on this island (between post and far edge).
function Islands.LandingCFrame(plot): CFrame
	local pivot = plot.model:GetPivot()
	local away = -towardHub(plot.index)
	return CFrame.new(pivot.Position + away * 12 + Vector3.new(0, 4, 0))
end

function Islands.HubLandingCFrame(): CFrame
	local rng = Random.new()
	local angle = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(0, 25)
	return CFrame.new(Config.HubCenter + Vector3.new(math.cos(angle) * r, 4, math.sin(angle) * r))
end

-- True if a position is standing on (or just above) this island.
function Islands.IsOn(plot, position: Vector3): boolean
	if not plot.model then
		return false
	end
	local pivot = plot.model:GetPivot().Position
	local flat = Vector3.new(position.X - pivot.X, 0, position.Z - pivot.Z)
	return flat.Magnitude <= Config.PlotRadius + 4 and math.abs(position.Y - pivot.Y) < 20
end

return Islands
