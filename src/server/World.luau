-- Builds the world once when the server starts: ground blocks from the
-- WorldMap, caves, scenery, the town, and eight empty lairs. Everything is
-- square boxes lined up with the grid; the only Roblox terrain is the sea.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.Shared.Config)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Voxel = require(ReplicatedStorage.Shared.Voxel)
local DragonArt = require(ReplicatedStorage.Shared.DragonArt)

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

-- A square box standing on `base`.
local function block(base: Vector3, size: Vector3, color: Color3, solid: boolean?, material: Enum.Material?): BasePart
	return part({
		Size = size, CFrame = CF(base + V3(0, size.Y / 2, 0)), Color = color,
		Material = material or Enum.Material.SmoothPlastic, CanCollide = solid ~= false,
	})
end

-- Turns a voxel sculpture into parts.
local function sculpt(grid: Voxel.Grid, cf: CFrame)
	for _, box in grid:Boxes() do
		part({ Size = box.size, CFrame = cf * CF(box.center), Color = box.paint.color, Material = box.paint.material })
	end
end

-- Faces the town centre as nearly as it can while staying square to the grid.
local function facingTown(at: Vector3): CFrame
	local toward = if math.abs(at.X) > math.abs(at.Z) then V3(-math.sign(at.X), 0, 0) else V3(0, 0, -math.sign(at.Z))
	return CFrame.lookAt(at, at + toward)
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
-- Ground: a grid of columns, merged into as few boxes as possible
----------------------------------------------------------------------
local CELL = WorldMap.Cell
local CELLS = 134 -- each way from the middle
local SEABED = -3 -- columns this low are left to the flat sea floor
local lastYield = os.clock()

local function breathe()
	if os.clock() - lastYield > 0.02 then
		task.wait()
		lastYield = os.clock()
	end
end

-- levels[i][j] is the column covering x = i * CELL .. (i + 1) * CELL.
local levels: { [number]: { [number]: number } } = {}
-- Columns you can walk to from town, jumping one step at a time.
local walkable: { [number]: { [number]: boolean } } = {}

local function cellOf(n: number): number
	return math.floor(n / CELL)
end
local function cellMiddle(i: number): number
	return (i + 0.5) * CELL
end
local function levelOf(i: number, j: number): number
	local row = levels[i]
	return row and row[j] or SEABED
end

local function planGround()
	for i = -CELLS, CELLS - 1 do
		local row = {}
		for j = -CELLS, CELLS - 1 do
			row[j] = math.max(SEABED, WorldMap.LevelAt(World.Map, cellMiddle(i), cellMiddle(j)))
		end
		levels[i], walkable[i] = row, {}
		breathe()
	end
	local queue = { { 0, 0 } }
	walkable[0][0] = true
	local at = 1
	while queue[at] do
		local i, j = queue[at][1], queue[at][2]
		at += 1
		for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local a, b = i + step[1], j + step[2]
			local level = levelOf(a, b)
			if level >= 1 and math.abs(level - levels[i][j]) <= 1 and not walkable[a][b] then
				walkable[a][b] = true
				table.insert(queue, { a, b })
			end
		end
	end
end

-- Two shades of everything, so big flat areas still look like blocks.
local GRASS, PATH, COBBLE, SAND = RGB(124, 200, 88), RGB(222, 196, 146), RGB(168, 166, 176), RGB(240, 218, 158)
local GROUND = { GRASS, RGB(74, 146, 72), RGB(236, 192, 116), RGB(240, 247, 255), RGB(84, 72, 80) }
local CLIFF = { RGB(150, 142, 136), RGB(122, 116, 110), RGB(208, 144, 84), RGB(160, 196, 228), RGB(60, 52, 62) }
local EMBER = RGB(196, 74, 40)
local palette: { Color3 } = {}
local paletteIndex: { [string]: number } = {}

local function shade(color: Color3, dark: boolean): number
	local mixed = if dark then color:Lerp(RGB(30, 40, 60), 0.09) else color
	local key = mixed:ToHex()
	if not paletteIndex[key] then
		table.insert(palette, mixed)
		paletteIndex[key] = #palette
	end
	return paletteIndex[key]
end

local function colorOf(i: number, j: number): number
	local map = World.Map
	local x, z, level = cellMiddle(i), cellMiddle(j), levelOf(i, j)
	local d = math.sqrt(x * x + z * z)
	if d < 72 then
		return shade(COBBLE, (i + j) % 2 == 0)
	elseif d < WorldMap.TownRadius then
		-- A path out to every lair's gate.
		for _, spot in World.LairSpots do
			local gate = spot.facing * V3(0, 0, -WorldMap.LairRadius)
			local along = math.clamp((x * gate.X + z * gate.Z) / (gate.X ^ 2 + gate.Z ^ 2), 0, 1)
			if (x - gate.X * along) ^ 2 + (z - gate.Z * along) ^ 2 < 64 then
				return shade(PATH, false)
			end
		end
		return shade(GRASS, math.noise(x / 50 + 0.3, z / 50 + 0.7, 1.1) > 0.12)
	end
	local drop = 0
	for _, step in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		drop = math.max(drop, level - levelOf(i + step[1], j + step[2]))
	end
	if (x - map.volcanoX) ^ 2 + (z - map.volcanoZ) ^ 2 < (WorldMap.CraterRadius + 20) ^ 2 then
		return shade(EMBER, level % 2 == 0)
	elseif level <= 1 then
		return shade(SAND, level % 2 == 0)
	end
	local biome = math.max(1, WorldMap.BiomeAt(map, x, z))
	if drop >= 3 then
		return shade(CLIFF[biome], level % 2 == 0)
	elseif biome == 5 and math.noise(x / 45 + 0.3, z / 45 + 0.3, 4.4) > 0.42 then
		return shade(EMBER, false)
	end
	return shade(GROUND[biome], level % 2 == 0)
end

local function buildGround()
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = folder
	local colors: { [number]: { [number]: number } } = {}
	for i = -CELLS, CELLS - 1 do
		colors[i] = {}
		for j = -CELLS, CELLS - 1 do
			if levels[i][j] > SEABED then
				colors[i][j] = colorOf(i, j)
			end
		end
		breathe()
	end
	-- Boxes stay under this many cells across, so they stream in and out well.
	local LONGEST = 12
	for i = -CELLS, CELLS - 1 do
		for j = -CELLS, CELLS - 1 do
			local color, level = colors[i][j], levels[i][j]
			if not color then
				continue
			end
			local function same(a: number, b: number): boolean
				local row = colors[a]
				return row ~= nil and row[b] == color and levels[a][b] == level
			end
			local long, wide = 1, 1
			while long < LONGEST and same(i, j + long) do
				long += 1
			end
			local growing = true
			while growing and wide < LONGEST do
				for b = j, j + long - 1 do
					if not same(i + wide, b) then
						growing = false
						break
					end
				end
				if growing then
					wide += 1
				end
			end
			-- Reach down past the lowest neighbour so there are no gaps.
			local low = level
			for a = i - 1, i + wide do
				for b = j - 1, j + long do
					low = math.min(low, levelOf(a, b))
				end
			end
			for a = i, i + wide - 1 do
				for b = j, j + long - 1 do
					colors[a][b] = nil
				end
			end
			local top, bottom = WorldMap.LevelTop(level), (low - 1) * WorldMap.Step
			part({
				Name = "Ground", Parent = ground, Color = palette[color],
				Size = V3(wide * CELL, top - bottom, long * CELL),
				CFrame = CF((i + wide / 2) * CELL, (top + bottom) / 2, (j + long / 2) * CELL),
			})
		end
		breathe()
	end
end

local function buildSea()
	local span = 200
	for x = -2400, 2400 - span, span do
		for z = -2400, 2400 - span, span do
			terrain:FillBlock(CF(x + span / 2, -8, z + span / 2), V3(span, 16, span), Enum.Material.Water)
		end
		breathe()
	end
	for x = -1600, 1600, 1600 do
		for z = -1600, 1600, 1600 do
			part({ Name = "SeaFloor", Size = V3(1600, 4, 1600), CFrame = CF(x, -16, z), Color = RGB(206, 190, 142) })
		end
	end
	-- Lava pool. Its corners are buried in the crater wall.
	local wide = WorldMap.CraterRadius * 1.9
	part({
		Size = V3(wide, 4, wide), CFrame = CF(World.Map.volcanoX, World.LavaTop() - 2, World.Map.volcanoZ),
		Color = RGB(255, 110, 30), Material = Enum.Material.Neon, CanCollide = false,
	})
end

function World.LavaTop(): number
	return WorldMap.HeightAt(World.Map, World.Map.volcanoX, World.Map.volcanoZ) + 7
end

----------------------------------------------------------------------
-- Finding ground
----------------------------------------------------------------------
function World.GroundAt(x: number, z: number): Vector3
	return V3(x, WorldMap.LevelTop(levelOf(cellOf(x), cellOf(z))), z)
end

-- A random dry, fairly flat spot in a biome, clear of caves and with a way
-- to walk back to town.
function World.RandomSpot(biome: number): Vector3
	local inner = if biome == 1 then WorldMap.TownRadius + 20 elseif biome == 2 then 480 else 780
	local outer = if biome == 1 then 700 elseif biome == 2 then 980 else WorldMap.Radius
	for _ = 1, 1500 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(rng:NextNumber(inner * inner, outer * outer))
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		local row = walkable[cellOf(x)]
		if row and row[cellOf(z)] and WorldMap.BiomeAt(World.Map, x, z) == biome and WorldMap.IsGoodGround(World.Map, x, z) then
			local clear = true
			for _, cave in World.Caves do
				if (cave.position.X - x) ^ 2 + (cave.position.Z - z) ^ 2 < 70 ^ 2 then
					clear = false
					break
				end
			end
			if clear then
				return World.GroundAt(x, z)
			end
		end
	end
	return World.GroundAt(WorldMap.TownRadius + 40, 0)
end

----------------------------------------------------------------------
-- Caves: a rocky hump with a tunnel into it
----------------------------------------------------------------------
local CUBE = 4
local CAVE_ROCK = { RGB(140, 138, 146), RGB(112, 118, 110), RGB(202, 142, 88), RGB(156, 200, 232), RGB(66, 56, 68) }

-- Cells under a cave facing `yaw` quarter turns: the hump, then a lane out.
local function eachCaveCell(ci: number, cj: number, yaw: number, visit: (number, number, boolean) -> ())
	for along = -2, 6 do
		for across = -2, 2 do
			if along <= 2 or math.abs(across) <= 1 then
				local di, dj = across, -along
				for _ = 1, yaw do
					di, dj = dj, -di
				end
				visit(ci + di, cj + dj, along == 6)
			end
		end
	end
end

local function buildCaves()
	for biome = 1, #Config.Biomes do
		for _ = 1, Config.CavesPerBiome do
			-- Look for somewhere level, with an easy step out of the lane.
			local best, bestCost = nil :: { number }?, math.huge
			for _ = 1, 40 do
				local spot = World.RandomSpot(biome)
				local ci, cj = cellOf(spot.X), cellOf(spot.Z)
				local level = levelOf(ci, cj)
				for _, cave in World.Caves do
					if (cave.position - spot).Magnitude < 150 then
						level = 0
					end
				end
				if level < 1 then
					continue
				end
				for yaw = 0, 3 do
					local cost = 0
					eachCaveCell(ci, cj, yaw, function(i, j, exit)
						local off = math.abs(levelOf(i, j) - level)
						cost += off
						if exit and (off > 1 or not walkable[i] or not walkable[i][j]) then
							cost += 1000
						end
					end)
					if cost < bestCost then
						best, bestCost = { ci, cj, yaw, level }, cost
					end
				end
				if bestCost < 6 then
					break
				end
			end
			if not best then
				continue
			end
			local ci, cj, yaw, level = best[1], best[2], best[3], best[4]
			-- Level the floor, all but the last row, which is the step out.
			eachCaveCell(ci, cj, yaw, function(i, j, exit)
				if not exit and levels[i] then
					levels[i][j] = level
				end
			end)
			local spot = V3(cellMiddle(ci), WorldMap.LevelTop(level), cellMiddle(cj))
			local facing = CF(spot) * CFrame.Angles(0, yaw * math.pi / 2, 0) -- the way out is -Z

			local rock = { color = CAVE_ROCK[biome], material = Enum.Material.SmoothPlastic }
			local grid = Voxel.New(CUBE)
			grid:Round(CF(0, 0, 0), V3(50, 48, 46), 2.6, rock)
			grid:Round(CF(0, 0, 14), V3(38, 34, 34), 2.6, rock)
			grid:Block(-2, 0, -6, 2, 4, -4, rock) -- the porch
			grid:Block(-20, -20, -20, 20, -1, 20, nil, "cut")
			grid:Block(-1, 0, -20, 1, 2, 1, nil, "cut")
			grid:Block(-2, 0, -2, 2, 3, 2, nil, "cut")
			sculpt(grid, facing * CF(0, CUBE / 2, 0))
			-- Glowing crystals mark the way in.
			for _, side in { -1, 1 } do
				for k = 0, 2 do
					local tall = 9 - k * 3
					part({
						Size = V3(2, tall, 2), CFrame = facing * CF(side * (12 + k * 2), tall / 2, -26 + (k % 2) * 2),
						Color = Config.Biomes[biome].color, Material = Enum.Material.Neon, CanCollide = false,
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
	local height = rng:NextInteger(4, 7) * 2
	block(at - V3(0, 1, 0), V3(2, height + 1, 2), WOOD)
	local green = Color3.fromHSV(rng:NextNumber(0.22, 0.34), 0.6, rng:NextNumber(0.55, 0.8))
	block(at + V3(0, height - 2, 0), V3(12, 6, 12), green, false)
	block(at + V3(0, height + 4, 0), V3(8, 4, 8), green:Lerp(RGB(255, 255, 200), 0.12), false)
end

local function bigTree(at: Vector3)
	local height = rng:NextInteger(10, 16) * 2
	local trunk = rng:NextInteger(3, 5)
	block(at - V3(0, 2, 0), V3(trunk, height + 2, trunk), DARK_WOOD)
	local green = Color3.fromHSV(rng:NextNumber(0.3, 0.4), 0.65, rng:NextNumber(0.35, 0.55))
	for i = 0, 2 do
		local width = 20 - i * 6
		block(at + V3(0, height - 8 + i * 6, 0), V3(width, 6, width), green:Lerp(RGB(150, 220, 120), i * 0.12), false)
	end
end

local function toadstool(at: Vector3)
	local height = rng:NextInteger(3, 9)
	local cap = Color3.fromHSV(rng:NextNumber(0.9, 1.05) % 1, 0.7, 0.85)
	local wide, thick = height * 1.3, height * 0.3
	block(at - V3(0, 1, 0), V3(height * 0.3, height + 1, height * 0.3), RGB(240, 230, 210))
	block(at + V3(0, height, 0), V3(wide, thick, wide), cap)
	block(at + V3(0, height + thick, 0), V3(wide * 0.6, thick, wide * 0.6), cap)
	for _, side in { -1, 1 } do
		block(at + V3(side * wide * 0.4, height + thick, side * wide * 0.15), V3(wide * 0.14, thick * 0.3, wide * 0.14), RGB(250, 245, 235), false)
	end
end

local function cactus(at: Vector3)
	local green, height = RGB(90, 150, 85), rng:NextInteger(8, 14)
	block(at - V3(0, 1, 0), V3(2.5, height + 1, 2.5), green)
	for _, side in { -1, 1 } do
		local y = math.floor(height * rng:NextNumber(0.35, 0.6))
		block(at + V3(side * 2.2, y, 0), V3(2, 1.6, 1.6), green)
		block(at + V3(side * 4, y, 0), V3(1.6, rng:NextInteger(3, 5), 1.6), green)
	end
end

local function arch(at: Vector3)
	local color = RGB(205, 150, 95)
	local sideways = rng:NextInteger(0, 1) == 1
	local function put(x: number, y: number, size: Vector3, tint: number)
		block(
			at + (if sideways then V3(0, y, x) else V3(x, y, 0)),
			if sideways then V3(size.Z, size.Y, size.X) else size,
			color:Lerp(RGB(120, 70, 50), tint)
		)
	end
	for _, side in { -1, 1 } do
		put(side * 16, -6, V3(12, 16, 12), 0.12)
		put(side * 14, 10, V3(10, 12, 10), 0)
	end
	put(0, 22, V3(38, 6, 12), 0.12)
	put(0, 28, V3(24, 4, 8), 0)
end

local function pine(at: Vector3)
	local height = rng:NextInteger(7, 12) * 2
	block(at - V3(0, 2, 0), V3(2, height, 2), DARK_WOOD)
	local tier = height * 0.2
	for i = 0, 3 do
		local width = 13 - i * 3
		local green = RGB(60, 105, 90):Lerp(RGB(240, 248, 255), i * 0.12)
		block(at + V3(0, height * 0.2 + i * tier, 0), V3(width, tier * 0.7, width), green, false)
		block(at + V3(0, height * 0.2 + (i + 0.7) * tier, 0), V3(width - 1, tier * 0.3, width - 1), RGB(244, 250, 255), false)
	end
end

local function shards(at: Vector3, color: Color3, material: Enum.Material?)
	for k = 0, 3 do
		local height = rng:NextInteger(3, 9) * 2
		local wide = math.max(2, math.floor(height * 0.22))
		block(at + V3((k % 2) * 3 - 1.5, -2, (k // 2) * 3 - 1.5), V3(wide, height, wide), color, true, material)
	end
end

local function boulder(at: Vector3, color: Color3)
	local size = rng:NextInteger(2, 6) * 2
	block(at - V3(0, 1, 0), V3(size + 2, size * 0.6, size), color)
	block(at + V3(rng:NextInteger(-1, 1), size * 0.6 - 1, 0), V3(size * 0.7, size * 0.35, size * 0.7), color:Lerp(RGB(255, 255, 255), 0.08))
	block(at + V3(size * 0.5, -1, size * 0.35), V3(size * 0.6, size * 0.4, size * 0.6), color:Lerp(RGB(0, 0, 0), 0.08))
end

local function flower(at: Vector3)
	local x, z = rng:NextInteger(-2, 2), rng:NextInteger(-2, 2)
	block(at + V3(x, 0, z), V3(0.5, 1.5, 0.5), RGB(80, 150, 70), false)
	block(at + V3(x, 1.5, z), V3(1.2, 0.8, 1.2), Color3.fromHSV(rng:NextNumber(), 0.55, 1), false)
end

local function buildScenery()
	local function scatter(biome: number, count: number, make: (Vector3) -> ())
		for _ = 1, count do
			make(World.RandomSpot(biome))
			breathe()
		end
	end
	scatter(1, 75, roundTree)
	scatter(1, 150, flower)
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
		shards(at, RGB(45, 40, 50))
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
	part({ Size = V3(20, 13, 16), CFrame = cf * CF(0, 6.5, 0), Color = wall })
	for i = 0, 4 do
		part({ Size = V3(23, 2, 20 - i * 4), CFrame = cf * CF(0, 14 + i * 2, 0), Color = roof:Lerp(RGB(255, 255, 255), (i % 2) * 0.08) })
	end
	part({ Size = V3(3, 6, 3), CFrame = cf * CF(6, 21, 3), Color = STONE })
	part({ Size = V3(4, 7, 0.6), CFrame = cf * CF(0, 3.5, -8.1), Color = DARK_WOOD })
	for _, side in { -1, 1 } do
		part({ Size = V3(4.4, 4.4, 0.4), CFrame = cf * CF(side * 6.2, 6.5, -8), Color = DARK_WOOD })
		part({ Size = V3(3.4, 3.4, 0.6), CFrame = cf * CF(side * 6.2, 6.5, -8.1), Color = RGB(255, 235, 150), Material = Enum.Material.Neon })
	end
end

local function buildTown()
	local y = WorldMap.TownHeight
	-- The giant egg everyone meets at.
	block(V3(0, y, 0), V3(26, 2, 26), STONE)
	block(V3(0, y + 2, 0), V3(18, 2, 18), RGB(175, 175, 185))
	local egg = DragonArt.BuildEgg(World.Seed, 5.6)
	egg.Name = "TownEgg"
	for _, piece in egg:GetChildren() do
		if piece:IsA("BasePart") and piece.Transparency < 1 then
			piece.CFrame = CF(0, y + 3.2, 0) * piece.CFrame
			piece.CanCollide = true
			piece.CanQuery = true
		else
			piece:Destroy()
		end
	end
	egg.Parent = scenery

	-- The stable: four open stalls under one long roof, facing the egg.
	local stable = facingTown(V3(0, y, 140))
	part({ Size = V3(100, 1, 30), CFrame = stable * CF(0, 0.2, 0), Color = WOOD })
	part({ Size = V3(100, 20, 1.5), CFrame = stable * CF(0, 10, 14.2), Color = WOOD:Lerp(DARK_WOOD, 0.4) })
	for i = 0, 2 do
		part({ Size = V3(106, 2, 8), CFrame = stable * CF(0, 22 - i, -2 + i * 8), Color = RGB(200, 80, 70):Lerp(RGB(255, 255, 255), (i % 2) * 0.08) })
	end
	for i = 0, 4 do
		part({ Size = V3(2, 21, 2), CFrame = stable * CF(-49 + i * 24.5, 10.5, -4), Color = DARK_WOOD })
		if i > 0 and i < 4 then
			part({ Size = V3(1, 6, 18), CFrame = stable * CF(-50 + i * 25, 3, 5), Color = DARK_WOOD })
		end
	end
	local board = part({ Size = V3(46, 7, 1), CFrame = stable * CF(0, 26, -6), Color = DARK_WOOD })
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
			house(facingTown(V3(math.round(at.X), y, math.round(at.Z))), walls[i % #walls + 1], roofs[i % #roofs + 1])
		end
	end
	for i = 1, 12 do
		local angle = (i + 0.5) / 12 * math.pi * 2
		local at = V3(math.round(math.cos(angle) * 74), y, math.round(math.sin(angle) * 74))
		if at.Z < 60 then
			block(at, V3(1, 11, 1), DARK_WOOD)
			local lamp = block(at + V3(0, 11, 0), V3(2.4, 2.4, 2.4), RGB(255, 215, 120), false, Enum.Material.Neon)
			local light = Instance.new("PointLight")
			light.Color = RGB(255, 215, 140)
			light.Range = 24
			light.Parent = lamp
		end
	end

	-- Signposts to each biome, from where the meadow starts.
	for biome = 3, 5 do
		local angle = World.Map.turn + (biome - 3 + 0.5) * math.pi * 2 / 3
		local at = V3(math.round(math.cos(angle) * 100), y, math.round(math.sin(angle) * 100))
		block(at, V3(1, 10, 1), DARK_WOOD)
		local sign = part({ Size = V3(13, 3, 1.4), CFrame = facingTown(at + V3(0, 9, 0)), Color = WOOD })
		signText(sign, Enum.NormalId.Front, "This way: " .. Config.Biomes[biome].name, RGB(255, 245, 220))
	end
end

----------------------------------------------------------------------
-- Lairs
----------------------------------------------------------------------
local function buildLair(index: number)
	local spot = WorldMap.LairSpot(index)
	local center = V3(math.round(spot.X), spot.Y, math.round(spot.Z))
	local radius = WorldMap.LairRadius
	local facing = facingTown(center)
	local floor, nest = Voxel.New(CUBE), Voxel.New(CUBE)
	floor:Round(CF(), V3(radius * 2, CUBE, radius * 2), 2, { color = RGB(205, 194, 176), material = Enum.Material.SmoothPlastic })
	nest:Round(CF(), V3(34, CUBE, 34), 2, { color = RGB(160, 206, 122), material = Enum.Material.SmoothPlastic })
	sculpt(floor, CF(center - V3(0, 1.6, 0)))
	sculpt(nest, CF(center - V3(0, 1.4, 0)))
	-- Rocks round the back, open at the front.
	for i = 0, 17 do
		local angle = math.rad(35 + i / 17 * 290)
		local size = rng:NextInteger(3, 5) * 2
		local at = facing * V3(math.round(math.sin(angle) * (radius + 2)), -1, math.round(-math.cos(angle) * (radius + 2)))
		local color = RGB(140, 135, 145):Lerp(RGB(120, 110, 100), rng:NextNumber())
		block(at, V3(size + 4, size, size + 4), color)
		block(at + V3(rng:NextInteger(-1, 1), size, rng:NextInteger(-1, 1)), V3(size, size * 0.4, size), color:Lerp(RGB(255, 255, 255), 0.08))
	end
	for _, side in { -1, 1 } do
		part({ Size = V3(3, 17, 3), CFrame = facing * CF(side * 14, 8.5, -radius - 1), Color = STONE })
		part({ Size = V3(4, 1, 4), CFrame = facing * CF(side * 14, 17.5, -radius - 1), Color = DARK_WOOD })
		part({ Size = V3(2.6, 3, 2.6), CFrame = facing * CF(side * 14, 19.5, -radius - 1), Color = RGB(255, 170, 70), Material = Enum.Material.Neon, CanCollide = false })
	end
	local board = part({ Size = V3(31, 6, 1), CFrame = facing * CF(0, 13.5, -radius - 3), Color = DARK_WOOD })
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
	terrain.WaterWaveSize = 0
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
	planGround()
	buildCaves()
	buildGround()
	buildSea()
	buildScenery()
end

return World
