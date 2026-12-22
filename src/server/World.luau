-- Builds the world once when the server starts: terrain from the WorldMap,
-- caves, scenery, the town, and eight empty lairs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.Shared.Config)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)

local World = {}

local V3, CF, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local terrain = workspace.Terrain
local rng = Random.new()

World.Seed = rng:NextInteger(1, 1000000)
World.Map = WorldMap.New(World.Seed)
World.Caves = {} :: { { position: Vector3, biome: number } }
World.LairSpots = {} :: { { center: Vector3, facing: CFrame, spawn: SpawnLocation, sign: TextLabel } }
World.StableStalls = {} :: { CFrame }

local folder = Instance.new("Folder")
folder.Name = "World"
local scenery = Instance.new("Folder")
scenery.Name = "Scenery"
scenery.Parent = folder
World.Anchors = Instance.new("Folder")
World.Anchors.Name = "Anchors"
World.Anchors.Parent = folder

----------------------------------------------------------------------
-- Part helpers
----------------------------------------------------------------------
local function part(props: { [string]: any }): BasePart
	local p = Instance.new(props.ClassName or "Part") :: BasePart
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		if key ~= "ClassName" and key ~= "Parent" then
			(p :: any)[key] = value
		end
	end
	p.Parent = props.Parent or scenery
	return p
end

-- A soft ellipsoid. Leaves and rocks use these.
local function blob(size: Vector3, cf: CFrame, color: Color3, solid: boolean?, material: Enum.Material?): BasePart
	local p = part({ Size = size, CFrame = cf, Color = color, CanCollide = solid == true, Material = material or Enum.Material.SmoothPlastic })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- An upright cylinder standing on `base`.
local function pillar(base: Vector3, radius: number, height: number, color: Color3, material: Enum.Material?, solid: boolean?): BasePart
	return part({
		Shape = Enum.PartType.Cylinder,
		Size = V3(height, radius * 2, radius * 2),
		CFrame = CF(base + V3(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		CanCollide = solid ~= false,
	})
end

local function signText(board: BasePart, face: Enum.NormalId, text: string, color: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	return label
end

local WOOD, DARK_WOOD, STONE = RGB(150, 105, 70), RGB(105, 72, 50), RGB(150, 150, 160)

----------------------------------------------------------------------
-- Terrain
----------------------------------------------------------------------
local CELL = 4
local EXTENT = 1600 -- terrain is written out to here; past it is only sea
local lastYield = os.clock()

local function breathe()
	if os.clock() - lastYield > 0.02 then
		task.wait()
		lastYield = os.clock()
	end
end

local GROUND = {
	[0] = Enum.Material.Grass,
	Enum.Material.Grass,
	Enum.Material.LeafyGrass,
	Enum.Material.Sand,
	Enum.Material.Snow,
	Enum.Material.Basalt,
}

local function materialAt(x: number, z: number, height: number, slope: number): Enum.Material
	local map = World.Map
	local d = math.sqrt(x * x + z * z)
	if d < WorldMap.TownRadius then
		if d < 70 then
			return Enum.Material.Cobblestone
		end
		-- A path out to every lair.
		local step = math.pi * 2 / WorldMap.LairCount
		local angle = math.atan2(z, x)
		local off = math.abs(angle % step - step / 2)
		if off * d < 6 and d < WorldMap.LairRing then
			return Enum.Material.Pavement
		end
		return Enum.Material.Grass
	end
	local lava = math.sqrt((x - map.volcanoX) ^ 2 + (z - map.volcanoZ) ^ 2)
	if lava < WorldMap.CraterRadius + 20 then
		return Enum.Material.CrackedLava
	end
	if height < 6 then
		return Enum.Material.Sand
	end
	local biome = WorldMap.BiomeAt(map, x, z)
	if slope > 1.1 then
		return if biome == 3 then Enum.Material.Sandstone elseif biome == 4 then Enum.Material.Glacier elseif biome == 5 then Enum.Material.CrackedLava else Enum.Material.Rock
	end
	if biome == 5 and math.noise(x / 45 + 0.3, z / 45 + 0.3, 4.4) > 0.42 then
		return Enum.Material.CrackedLava
	end
	return GROUND[biome]
end

local function writeTerrain()
	local map = World.Map
	local CHUNK = 16 -- cells
	local span = CHUNK * CELL
	local air, water = Enum.Material.Air, Enum.Material.Water

	for cx = -EXTENT, EXTENT - span, span do
		for cz = -EXTENT, EXTENT - span, span do
			-- Heights for this chunk plus one cell all round.
			local heights: { { number } } = {}
			local low, high = math.huge, -math.huge
			for i = 0, CHUNK + 1 do
				local row: { number } = {}
				for j = 0, CHUNK + 1 do
					local h = WorldMap.HeightAt(map, cx + (i - 0.5) * CELL, cz + (j - 0.5) * CELL)
					row[j + 1] = h
					low = math.min(low, h)
					high = math.max(high, h)
				end
				heights[i + 1] = row
			end

			local bottom = math.floor((low - 10) / CELL) * CELL
			local top = math.max(0, math.ceil((high + 4) / CELL) * CELL)
			local layers = (top - bottom) / CELL
			local materials: { { { Enum.Material } } }, occupancy: { { { number } } } = {}, {}
			for i = 1, CHUNK do
				local mx: { { Enum.Material } }, ox: { { number } } = {}, {}
				for y = 1, layers do
					mx[y] = table.create(CHUNK, air)
					ox[y] = table.create(CHUNK, 0)
				end
				for j = 1, CHUNK do
					local h = heights[i + 1][j + 1]
					local dx = (heights[i + 2][j + 1] - heights[i][j + 1]) / (2 * CELL)
					local dz = (heights[i + 1][j + 2] - heights[i + 1][j]) / (2 * CELL)
					local ground = materialAt(cx + (i - 0.5) * CELL, cz + (j - 0.5) * CELL, h, math.sqrt(dx * dx + dz * dz))
					for y = 1, layers do
						local cellBottom = bottom + (y - 1) * CELL
						local fill = math.clamp((h - cellBottom) / CELL, 0, 1)
						if fill > 0 then
							mx[y][j] = ground
							ox[y][j] = fill
						elseif cellBottom < 0 then
							mx[y][j] = water
							ox[y][j] = 1
						end
					end
				end
				materials[i], occupancy[i] = mx, ox
			end
			terrain:WriteVoxels(Region3.new(V3(cx, bottom, cz), V3(cx + span, top, cz + span)), CELL, materials, occupancy)
			breathe()
		end
	end

	-- Open sea beyond the island.
	local block = 200
	for x = -2400, 2400 - block, block do
		for z = -2400, 2400 - block, block do
			if x < -EXTENT or x >= EXTENT or z < -EXTENT or z >= EXTENT then
				terrain:FillBlock(CF(x + block / 2, -8, z + block / 2), V3(block, 16, block), water)
			end
		end
		breathe()
	end

	-- Lava pool.
	part({
		Shape = Enum.PartType.Cylinder,
		Size = V3(4, WorldMap.CraterRadius * 1.9, WorldMap.CraterRadius * 1.9),
		CFrame = CF(map.volcanoX, World.LavaTop() - 2, map.volcanoZ) * CFrame.Angles(0, 0, math.pi / 2),
		Color = RGB(255, 110, 30),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
end

function World.LavaTop(): number
	return WorldMap.HeightAt(World.Map, World.Map.volcanoX, World.Map.volcanoZ) + 7
end

----------------------------------------------------------------------
-- Finding ground
----------------------------------------------------------------------
function World.GroundAt(x: number, z: number): Vector3
	return V3(x, WorldMap.HeightAt(World.Map, x, z), z)
end

-- A random dry, fairly flat spot in a biome.
function World.RandomSpot(biome: number): Vector3
	local inner = if biome == 1 then WorldMap.TownRadius + 20 elseif biome == 2 then 480 else 780
	local outer = if biome == 1 then 700 elseif biome == 2 then 980 else WorldMap.Radius
	local fallback = World.GroundAt(WorldMap.TownRadius + 40, 0)
	for _ = 1, 400 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(rng:NextNumber(inner * inner, outer * outer))
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if WorldMap.BiomeAt(World.Map, x, z) == biome and WorldMap.IsGoodGround(World.Map, x, z) then
			return World.GroundAt(x, z)
		end
	end
	return fallback
end

----------------------------------------------------------------------
-- Caves: a rocky hump with a tunnel into it
----------------------------------------------------------------------
local CAVE_ROCK = {
	Enum.Material.Rock,
	Enum.Material.Rock,
	Enum.Material.Sandstone,
	Enum.Material.Glacier,
	Enum.Material.Basalt,
}

local function buildCaves()
	for biome = 1, #Config.Biomes do
		for _ = 1, Config.CavesPerBiome do
			local spot = World.RandomSpot(biome)
			for _ = 1, 30 do
				local clear = true
				for _, cave in World.Caves do
					if (cave.position - spot).Magnitude < 150 then
						clear = false
					end
				end
				if clear then
					break
				end
				spot = World.RandomSpot(biome)
			end
			local yaw = rng:NextNumber(0, math.pi * 2)
			local out = V3(math.cos(yaw), 0, math.sin(yaw))
			terrain:FillBall(spot + V3(0, 4, 0), 22, CAVE_ROCK[biome])
			terrain:FillBall(spot - out * 12 + V3(0, 2, 0), 18, CAVE_ROCK[biome])
			-- Tunnel in from the front, with a room at the end and a level floor.
			local middle = spot + out * 12
			terrain:FillBlock(CFrame.lookAt(middle + V3(0, 6, 0), middle + V3(0, 6, 0) + out), V3(11, 12, 34), Enum.Material.Air)
			terrain:FillBall(spot + V3(0, 7, 0), 11, Enum.Material.Air)
			terrain:FillBlock(CFrame.lookAt(spot - V3(0, 4, 0), spot - V3(0, 4, 0) + out), V3(26, 8, 48), CAVE_ROCK[biome])
			-- Glowing crystals mark the way in.
			for i, side in { -1, 1 } do
				local across = V3(-out.Z, 0, out.X) * side
				local at = spot + out * 21 + across * 8
				local color = Config.Biomes[biome].color
				for k = 0, 2 do
					part({
						Size = V3(1.1, 5 - k, 1.1),
						CFrame = CF(at + across * k * 0.8 + V3(0, 1.6, k * 0.6)) * CFrame.Angles(0.25 * (k - 1), k + i, 0.3 * side),
						Color = color,
						Material = Enum.Material.Neon,
						CanCollide = false,
					})
				end
			end
			local lamp = part({ Size = V3(1, 1, 1), CFrame = CF(spot + V3(0, 9, 0)), Transparency = 1, CanCollide = false })
			local light = Instance.new("PointLight")
			light.Color = Config.Biomes[biome].color
			light.Range = 26
			light.Brightness = 1.5
			light.Parent = lamp
			table.insert(World.Caves, { position = spot, biome = biome })
		end
		breathe()
	end
end

----------------------------------------------------------------------
-- Scenery
----------------------------------------------------------------------
local function roundTree(at: Vector3)
	local height = rng:NextNumber(9, 15)
	pillar(at - V3(0, 1, 0), 1.1, height + 1, WOOD, Enum.Material.Wood)
	local green = Color3.fromHSV(rng:NextNumber(0.22, 0.34), 0.6, rng:NextNumber(0.55, 0.8))
	blob(V3(12, 10, 12), CF(at + V3(0, height + 2, 0)), green, false, Enum.Material.Grass)
	blob(V3(8, 7, 8), CF(at + V3(3, height + 6, 1)), green:Lerp(RGB(255, 255, 200), 0.15), false, Enum.Material.Grass)
end

local function bigTree(at: Vector3)
	local height = rng:NextNumber(20, 34)
	pillar(at - V3(0, 2, 0), rng:NextNumber(1.5, 2.4), height + 2, DARK_WOOD, Enum.Material.Wood)
	local green = Color3.fromHSV(rng:NextNumber(0.3, 0.4), 0.65, rng:NextNumber(0.35, 0.55))
	for i = 0, 2 do
		local width = 20 - i * 5
		blob(V3(width, 9, width), CF(at + V3(0, height - 4 + i * 5.5, 0)), green:Lerp(RGB(150, 220, 120), i * 0.12), false, Enum.Material.Grass)
	end
end

local function toadstool(at: Vector3)
	local height = rng:NextNumber(3, 9)
	pillar(at - V3(0, 1, 0), height * 0.14, height + 1, RGB(240, 230, 210))
	blob(V3(height * 1.3, height * 0.6, height * 1.3), CF(at + V3(0, height, 0)), Color3.fromHSV(rng:NextNumber(0.9, 1.05) % 1, 0.7, 0.85), true)
end

local function cactus(at: Vector3)
	local green, height = RGB(90, 150, 85), rng:NextNumber(8, 14)
	pillar(at - V3(0, 1, 0), 1.3, height + 1, green)
	blob(V3(2.6, 2.6, 2.6), CF(at + V3(0, height, 0)), green)
	for _, side in { -1, 1 } do
		local y = height * rng:NextNumber(0.4, 0.65)
		part({ Shape = Enum.PartType.Cylinder, Size = V3(3.4, 1.6, 1.6), CFrame = CF(at + V3(side * 2, y, 0)), Color = green })
		pillar(at + V3(side * 3.4, y - 0.8, 0), 0.8, rng:NextNumber(3, 5), green)
	end
end

local function arch(at: Vector3)
	local turn = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	local color = RGB(205, 150, 95)
	for _, side in { -1, 1 } do
		blob(V3(10, 36, 11), CF(at) * turn * CF(side * 13, 10, 0) * CFrame.Angles(0, 0, side * 0.22), color, true, Enum.Material.Sandstone)
	end
	blob(V3(38, 10, 12), CF(at) * turn * CF(0, 27, 0), color, true, Enum.Material.Sandstone)
end

local function pine(at: Vector3)
	local height = rng:NextNumber(14, 24)
	pillar(at - V3(0, 2, 0), 1, height, DARK_WOOD, Enum.Material.Wood)
	for i = 0, 3 do
		local width = 13 - i * 3
		blob(V3(width, height * 0.32, width), CF(at + V3(0, height * (0.32 + i * 0.2), 0)), RGB(60, 105, 90):Lerp(RGB(240, 248, 255), 0.15 + i * 0.25), false)
	end
end

local function shards(at: Vector3, color: Color3, material: Enum.Material)
	for _ = 1, 4 do
		local height = rng:NextNumber(6, 18)
		part({
			Size = V3(height * 0.22, height, height * 0.22),
			CFrame = CF(at + V3(rng:NextNumber(-3, 3), height * 0.3, rng:NextNumber(-3, 3)))
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)),
			Color = color,
			Material = material,
		})
	end
end

local function boulder(at: Vector3, color: Color3)
	local size = rng:NextNumber(4, 12)
	blob(V3(size * 1.3, size, size * 1.1), CF(at + V3(0, size * 0.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), color, true, Enum.Material.Slate)
end

local function buildScenery()
	local function scatter(biome: number, count: number, make: (Vector3) -> ())
		for _ = 1, count do
			local spot = World.RandomSpot(biome)
			local clear = true
			for _, cave in World.Caves do
				if (cave.position - spot).Magnitude < 48 then
					clear = false
				end
			end
			if clear then
				make(spot)
			end
			breathe()
		end
	end
	scatter(1, 75, roundTree)
	scatter(1, 25, function(at)
		boulder(at, STONE)
	end)
	scatter(2, 230, bigTree)
	scatter(2, 55, toadstool)
	scatter(3, 75, cactus)
	scatter(3, 9, arch)
	scatter(3, 25, function(at)
		boulder(at, RGB(200, 150, 100))
	end)
	scatter(4, 110, pine)
	scatter(4, 25, function(at)
		shards(at, RGB(170, 220, 255), Enum.Material.Glass)
	end)
	scatter(5, 45, function(at)
		shards(at, RGB(45, 40, 50), Enum.Material.Basalt)
	end)
	scatter(5, 20, function(at)
		shards(at, RGB(255, 120, 50), Enum.Material.Neon)
	end)
	scatter(5, 30, function(at)
		boulder(at, RGB(70, 60, 65))
	end)
end

----------------------------------------------------------------------
-- Town
----------------------------------------------------------------------
local function house(cf: CFrame, wall: Color3, roof: Color3)
	part({ Size = V3(20, 13, 16), CFrame = cf * CF(0, 6.5, 0), Color = wall, Material = Enum.Material.Plaster })
	for _, side in { -1, 1 } do
		part({
			ClassName = "WedgePart",
			Size = V3(23, 9, 10),
			CFrame = cf * CF(0, 17.5, side * 5) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0),
			Color = roof,
			Material = Enum.Material.RoofShingles,
		})
	end
	part({ Size = V3(4, 7, 0.6), CFrame = cf * CF(0, 3.5, -8.1), Color = DARK_WOOD, Material = Enum.Material.WoodPlanks })
	for _, side in { -1, 1 } do
		part({ Size = V3(3.4, 3.4, 0.6), CFrame = cf * CF(side * 6.2, 6.5, -8.1), Color = RGB(255, 235, 150), Material = Enum.Material.Neon })
	end
end

local function buildTown()
	local y = WorldMap.TownHeight
	-- The giant egg everyone meets at.
	pillar(V3(0, y, 0), 13, 2, STONE, Enum.Material.Cobblestone)
	pillar(V3(0, y + 2, 0), 8, 2, RGB(175, 175, 185), Enum.Material.Cobblestone)
	blob(V3(13, 17, 13), CF(0, y + 12, 0), RGB(255, 225, 140), true)
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2
		blob(V3(3, 3, 1), CFrame.lookAt(V3(math.cos(angle) * 6.3, y + 12 + (i % 2) * 3, math.sin(angle) * 6.3), V3(0, y + 12, 0)), RGB(255, 120, 90))
	end

	-- The stable: four open stalls under one long roof, facing the egg.
	local stable = CFrame.lookAt(V3(0, y, 140), V3(0, y, 0))
	part({ Size = V3(100, 1, 30), CFrame = stable * CF(0, 0.2, 0), Color = WOOD, Material = Enum.Material.WoodPlanks })
	part({ Size = V3(100, 17, 1.5), CFrame = stable * CF(0, 8.5, 14.5), Color = WOOD, Material = Enum.Material.WoodPlanks })
	part({ Size = V3(106, 1.5, 24), CFrame = stable * CF(0, 21, 6) * CFrame.Angles(-0.14, 0, 0), Color = RGB(200, 80, 70), Material = Enum.Material.RoofShingles })
	for i = 0, 4 do
		part({ Size = V3(1.6, 19, 1.6), CFrame = stable * CF(-50 + i * 25, 9.5, -4), Color = DARK_WOOD, Material = Enum.Material.Wood })
		if i > 0 and i < 4 then
			part({ Size = V3(1, 6, 18), CFrame = stable * CF(-50 + i * 25, 3, 5), Color = DARK_WOOD, Material = Enum.Material.WoodPlanks })
		end
	end
	local board = part({ Size = V3(46, 7, 1), CFrame = stable * CF(0, 24, -7), Color = DARK_WOOD, Material = Enum.Material.WoodPlanks })
	signText(board, Enum.NormalId.Front, "RENT A DRAGON", RGB(255, 225, 140))
	for i = 1, #Config.Stable do
		table.insert(World.StableStalls, stable * CF(37.5 - (i - 1) * 25, 0.7, 3))
	end

	local walls = { RGB(250, 235, 205), RGB(215, 235, 250), RGB(250, 215, 215), RGB(225, 245, 215), RGB(240, 225, 250), RGB(255, 240, 200) }
	local roofs = { RGB(190, 90, 70), RGB(80, 120, 180), RGB(130, 90, 160), RGB(90, 140, 100) }
	for i = 1, 10 do
		local step = math.pi * 2 / WorldMap.LairCount
		local angle = -math.pi + (i - 1) * step / 2 -- the side away from the stable
		if i % 2 == 0 or i == 1 or i == 9 then
			local distance = if i % 2 == 0 then 120 else 110
			local at = V3(math.cos(angle) * distance, y, math.sin(angle) * distance)
			if i % 2 == 0 then
				at += V3(-math.sin(angle), 0, math.cos(angle)) * 24 -- keep clear of the path
			end
			house(CFrame.lookAt(at, V3(0, y, 0)), walls[i % #walls + 1], roofs[i % #roofs + 1])
		end
	end
	for i = 1, 12 do
		local angle = (i + 0.5) / 12 * math.pi * 2
		local at = V3(math.cos(angle) * 74, y, math.sin(angle) * 74)
		if at.Z < 60 then
			pillar(at, 0.5, 11, DARK_WOOD, Enum.Material.Wood)
			local lamp = blob(V3(2.4, 2.8, 2.4), CF(at + V3(0, 12, 0)), RGB(255, 215, 120), false, Enum.Material.Neon)
			local light = Instance.new("PointLight")
			light.Color = RGB(255, 215, 140)
			light.Range = 24
			light.Parent = lamp
		end
	end

	-- Signposts to each biome, from where the meadow starts.
	local middles = {}
	for i = 3, 5 do
		local angle = World.Map.turn + (i - 3 + 0.5) * math.pi * 2 / 3
		middles[i] = V3(math.cos(angle), 0, math.sin(angle))
	end
	for biome, direction in middles do
		local at = direction * 100 + V3(0, y, 0)
		pillar(at, 0.5, 10, DARK_WOOD, Enum.Material.Wood)
		local sign = part({ Size = V3(13, 3, 0.6), CFrame = CFrame.lookAt(at + V3(0, 9, 0), V3(0, y + 9, 0)), Color = WOOD, Material = Enum.Material.WoodPlanks })
		signText(sign, Enum.NormalId.Front, "This way: " .. Config.Biomes[biome].name, RGB(255, 245, 220))
	end
end

----------------------------------------------------------------------
-- Lairs
----------------------------------------------------------------------
local function buildLair(index: number)
	local center = WorldMap.LairSpot(index)
	local radius = WorldMap.LairRadius
	local facing = CFrame.lookAt(center, V3(0, center.Y, 0))
	pillar(center - V3(0, 1.6, 0), radius, 2, RGB(195, 185, 170), Enum.Material.Slate)
	pillar(center - V3(0, 1.4, 0), 17, 2, RGB(170, 200, 140), Enum.Material.Grass)
	-- Rocks round the back, open at the front.
	for i = 0, 17 do
		local angle = math.rad(35 + i / 17 * 290)
		local size = rng:NextNumber(6, 11)
		local at = facing * CF(math.sin(angle) * (radius + 2), size * 0.2, -math.cos(angle) * (radius + 2))
		blob(V3(size * 1.5, size * 1.2, size * 1.2), at * CFrame.Angles(0, rng:NextNumber(0, 6), 0), RGB(140, 135, 145):Lerp(RGB(120, 110, 100), rng:NextNumber()), true, Enum.Material.Slate)
	end
	for _, side in { -1, 1 } do
		part({ Size = V3(3, 17, 3), CFrame = facing * CF(side * 14, 8.5, -radius - 1), Color = STONE, Material = Enum.Material.Slate })
		blob(V3(3.6, 4.4, 3.6), facing * CF(side * 14, 19, -radius - 1), RGB(255, 170, 70), false, Enum.Material.Neon)
	end
	local board = part({ Size = V3(31, 6, 1), CFrame = facing * CF(0, 15, -radius - 1), Color = DARK_WOOD, Material = Enum.Material.WoodPlanks })
	local sign = signText(board, Enum.NormalId.Front, "Empty lair", RGB(255, 245, 220))

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Size = V3(6, 1, 6)
	spawn.CFrame = facing * CF(0, 1, -24)
	spawn.Name = "LairSpawn" .. index
	spawn.Parent = folder

	World.LairSpots[index] = { center = center, facing = facing, spawn = spawn, sign = sign }
end

----------------------------------------------------------------------
local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.4
	Lighting.OutdoorAmbient = RGB(135, 140, 160)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.27
	atmosphere.Offset = 0.15
	atmosphere.Color = RGB(200, 220, 245)
	atmosphere.Decay = RGB(255, 225, 190)
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.4
	bloom.Size = 20
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	terrain.WaterColor = RGB(50, 140, 190)
	terrain.WaterTransparency = 0.5
	terrain.WaterWaveSize = 0.2
end

function World.Init()
	-- The default baseplate would poke through the terrain.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	workspace:SetAttribute("MapSeed", World.Seed)
	folder.Parent = workspace
	setupLighting()
	for i = 1, WorldMap.LairCount do
		buildLair(i)
	end
	buildTown()
	writeTerrain()
	buildCaves()
	buildScenery()
end

return World
