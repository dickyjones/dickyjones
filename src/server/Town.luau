-- Everything solid that the server owns: the town of Deposit on its picnic
-- blanket, the eight yards, the perches, and the skin of the Spill. All the
-- other land is built by each player's own computer (client/Land).
--
-- At this size water has a skin you can stand on, like a pond skater, so the
-- sea is a floor. Nobody drowns and nobody falls out of the world.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Shared
local WorldMap = require(Shared.WorldMap)
local Regions = require(Shared.Regions)
local Places = require(Shared.Places)
local Land = require(Shared.Land)

local Town = {}

local V3, CF, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local PLASTIC, NEON, GLASS = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass
local Y = WorldMap.TownHeight
local CUBE = 4

export type Yard = {
	center: Vector3, facing: CFrame, spawn: SpawnLocation, sign: TextLabel, trim: { BasePart }, desk: CFrame,
}
Town.Yards = {} :: { Yard }
Town.Stalls = {} :: { CFrame } -- in the stable
-- Where each shopkeeper stands, facing the customer.
Town.Shops = {} :: { [string]: CFrame }
Town.EggTop = V3(0, Y + 118, 0)

local folder = Instance.new("Folder")
folder.Name = "World"
local scenery = Instance.new("Folder")
scenery.Name = "Scenery"
scenery.Parent = folder
Town.Anchors = Instance.new("Folder")
Town.Anchors.Name = "Anchors"
Town.Anchors.Parent = folder

local WHITE, INK, WOOD, WOOD_DARK, STRAW = RGB(250, 249, 244), RGB(44, 40, 52), RGB(196, 150, 102), RGB(140, 98, 64), RGB(228, 194, 132)
local RED, BLUE, GOLD, STEEL = RGB(210, 66, 60), RGB(66, 112, 176), RGB(226, 182, 92), RGB(188, 194, 206)

----------------------------------------------------------------------
-- Part helpers
----------------------------------------------------------------------
local function part(size: Vector3, cf: CFrame, color: Color3, more: { [string]: any }?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = PLASTIC
	p.Size = size
	p.CFrame = cf
	p.Color = color
	for key, value in more or {} do
		(p :: any)[key] = value
	end
	if not p.Parent then
		p.Parent = scenery
	end
	return p
end

-- A box standing on a spot measured from `cf`.
local function stand(cf: CFrame, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, more: { [string]: any }?): BasePart
	return part(V3(sx, sy, sz), cf * CF(x, y + sy / 2, z), color, more)
end

-- A flat disc `radius` cubes across each way from the middle, made of a few
-- overlapping slabs. (Slabs of one colour can overlap without it showing.)
local function disc(cf: CFrame, y: number, tall: number, radius: number, color: Color3, more: { [string]: any }?): { BasePart }
	local made = {}
	local lastWide = -1
	for z = math.floor(radius), 0, -1 do
		local wide = math.floor(math.sqrt(math.max(0, (radius + 0.35) ^ 2 - z * z)))
		if wide > lastWide then
			lastWide = wide
			table.insert(made, stand(cf, 0, y, 0, (wide * 2 + 1) * CUBE, tall, (z * 2 + 1) * CUBE, color, more))
		end
	end
	return made
end

local function writing(board: BasePart, text: string, color: Color3, font: Enum.Font?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.8)
	label.Position = UDim2.fromScale(0.03, 0.1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.Arcade
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	return label
end

local function light(host: BasePart, color: Color3, range: number, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1
	l.Parent = host
end

local function looking(at: Vector3, toward: Vector3): CFrame
	return CFrame.lookAt(at, at + toward)
end

local lastRest = os.clock()
local function breathe()
	if os.clock() - lastRest > 0.02 then
		task.wait()
		lastRest = os.clock()
	end
end

----------------------------------------------------------------------
-- The Spill, and the ground under the town
----------------------------------------------------------------------
local function buildSea()
	local SHEET = 2048
	for x = -2.5, 2.5 do
		for z = -2.5, 2.5 do
			part(V3(SHEET, 2, SHEET), CF(x * SHEET, -1, z * SHEET), Regions.Spill.color, {
				Name = "Spill", Transparency = 0.32, CastShadow = false, Parent = folder,
			})
			part(V3(SHEET, 4, SHEET), CF(x * SHEET, WorldMap.SeaBed - 2, z * SHEET), RGB(196, 180, 138), {
				Name = "SeaFloor", CastShadow = false, Parent = folder,
			})
		end
	end
end

-- The four chunks in the middle are the server's, so there's always something
-- to stand on when you arrive. Clients skip these.
local function buildGround()
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = folder
	for cx = -1, 0 do
		for cz = -1, 0 do
			for _, box in Land.Chunk(Town.Map, cx, cz, 1, breathe) do
				part(V3(box.sx, box.sy, box.sz), CF(box.x, box.y, box.z), box.color, { Material = box.material, Parent = ground })
			end
		end
	end
	-- Gingham: pink stripes both ways on the white, and red where they cross.
	local edge, check = WorldMap.Blanket, WorldMap.Check
	local pink, red = WorldMap.Paints[WorldMap.P.pink].color, WorldMap.Paints[WorldMap.P.red].color
	for at = -edge + check * 1.5, edge, check * 2 do
		part(V3(check, 1, edge * 2), CF(at, Y - 0.45, 0), pink, { Parent = ground })
		part(V3(edge * 2, 1, check), CF(0, Y - 0.45, at), pink, { Parent = ground })
		for other = -edge + check * 1.5, edge, check * 2 do
			part(V3(check, 1, check), CF(at, Y - 0.4, other), red, { Parent = ground })
		end
	end
	-- And a fringe.
	for _, side in { -1, 1 } do
		part(V3(edge * 2 + 8, 1, 4), CF(0, Y - 0.2, side * (edge + 2)), WHITE, { Parent = ground })
		part(V3(4, 1, edge * 2), CF(side * (edge + 2), Y - 0.2, 0), WHITE, { Parent = ground })
	end
end

----------------------------------------------------------------------
-- The middle of town: one egg, held as a deposit
----------------------------------------------------------------------
local function buildEgg()
	local here = CF(0, Y, 0)
	for i, r in { 6, 5, 3, 3, 4, 6, 7, 8 } do
		disc(here, (i - 1) * CUBE, CUBE, r, if i == 1 or i == 7 then BLUE else WHITE)
	end
	local shell, shade, speck = RGB(247, 232, 204), RGB(238, 218, 184), RGB(184, 112, 78)
	local TALL = 24 -- cubes, from the rim of the cup to the top
	local function wide(row: number): number
		-- Fattest a little below the middle, like an egg.
		local t = (row + 0.5) / TALL
		return 8.6 * math.sqrt(math.max(0, 1 - (2 * t - 1) ^ 2)) * (1.12 - 0.3 * t)
	end
	for row = 1, TALL - 1 do
		disc(here, 22 + row * CUBE, CUBE, wide(row), if row % 5 == 3 then shade else shell, { Name = "Deposit" })
	end
	-- Speckles stand a little proud of the shell.
	for i = 1, 60 do
		local row = 2 + math.floor(WorldMap.Hash(i, 1, 3) * (TALL - 5))
		local angle = WorldMap.Hash(i, 2, 3) * math.pi * 2
		local r = wide(row) + 0.4
		local x, z = math.floor(math.cos(angle) * r + 0.5), math.floor(math.sin(angle) * r + 0.5)
		local big = if i % 4 == 0 then 1.9 else 1
		stand(here, x * CUBE * 0.985, 22 + row * CUBE, z * CUBE * 0.985, CUBE * 1.1, CUBE * big, CUBE * 1.1, speck, { Name = "Deposit" })
	end
	-- Its label.
	local tag = looking(V3(0, Y, -38), V3(0, 0, -1))
	stand(tag, 0, 34, 0, 24, 15, 0.8, RGB(236, 214, 164))
	stand(tag, 0, 49, 0, 16, 3, 0.8, RGB(236, 214, 164))
	stand(tag, 0, 50, 0, 1, 16, 1, RED)
	writing(stand(tag, 0, 35, -0.3, 22, 13, 0.6, RGB(236, 214, 164)), "Ref. 0001\nDo not turn", INK, Enum.Font.SpecialElite)

	for _, side in { -1, 1 } do
		local at = here * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0)
		stand(at, 0, 0, -36, 34, 9, 1.4, WOOD_DARK)
		local board = stand(at, 0, 1, -36.9, 32, 7.4, 0.8, RGB(246, 238, 220))
		writing(board, "1 EGG. HELD AS A DEPOSIT\nagainst nine (9) dragons, not returned", INK, Enum.Font.SpecialElite)
	end
end

----------------------------------------------------------------------
-- Shops
----------------------------------------------------------------------
local function shopSign(cf: CFrame, y: number, z: number, wide: number, text: string, back: Color3)
	stand(cf, 0, y, z, wide + 2, 8, 1.4, WOOD_DARK)
	local board = stand(cf, 0, y + 1, z - 0.9, wide, 6, 0.8, back)
	writing(board, text, WHITE)
end

local function counter(cf: CFrame, z: number, color: Color3)
	stand(cf, 0, 0, z, 18, 4, 4, color)
	stand(cf, 0, 4, z, 20, 1, 5, WHITE)
end

-- A shoebox on its side. Size ninety-four.
local function stable()
	local cf = looking(V3(-126, Y, -128), V3(0, 0, 1))
	local card, lid, line = RGB(150, 186, 214), RGB(112, 150, 184), RGB(244, 238, 222)
	stand(cf, 0, 0.1, 2, 108, 1, 38, line)
	stand(cf, 0, 1, 20, 108, 31, 2, card)
	for _, side in { -1, 1 } do
		stand(cf, side * 53, 1, 2, 2, 31, 34, card)
	end
	stand(cf, 0, 32, 2, 108, 2, 38, card)
	stand(cf, 0, 34, -8, 108.6, 3, 12, lid)
	stand(cf, 0, 28, -17.6, 108.6, 6, 2, lid)
	for i = -1, 1 do
		stand(cf, i * 26, 1, 5, 1.2, 9, 26, RGB(120, 158, 190))
	end
	local label = part(V3(16, 9, 0.6), looking(V3(-126 - 54.2, Y + 16, -126), V3(-1, 0, 0)), WHITE)
	writing(label, "SIZE 94\nleft & right", INK, Enum.Font.SpecialElite)
	shopSign(cf, 37, -12, 56, "TOWN STABLE", RED)
	for i = 1, 4 do
		Town.Stalls[i] = cf * CF(39 - (i - 1) * 26, 1.2, 4)
		-- Straw
		stand(cf, 39 - (i - 1) * 26, 1.05, 4, 22, 0.4, 24, STRAW)
	end
	Town.Shops.Stable = cf * CF(0, 0, -26)
	counter(cf, -21, RGB(112, 150, 184))
end

-- Round shops are stacks of discs: { from, to, radius, colour }, in cubes.
local function round(cf: CFrame, bands: { { any } })
	for _, band in bands do
		disc(cf, band[1] * CUBE, (band[2] - band[1] + 1) * CUBE, band[3], band[4])
	end
end

local function doorway(cf: CFrame, z: number, color: Color3)
	stand(cf, 0, 0, z, 12, 14, 2, INK)
	stand(cf, 0, 14, z, 15, 2, 2.6, color)
	for _, side in { -1, 1 } do
		stand(cf, side * 6.8, 0, z, 1.6, 14, 2.6, color)
		stand(cf, side * 17, 6, z + 2, 7, 8, 4, color)
		stand(cf, side * 17, 7, z + 1.9, 5, 6, 4, RGB(255, 232, 150), { Material = NEON })
	end
end

local function office()
	local cf = looking(V3(128, Y, -128), V3(0, 0, 1))
	round(cf, { { 0, 0, 9, GOLD }, { 1, 6, 8, RED }, { 7, 7, 9, GOLD }, { 8, 8, 9, RED }, { 9, 9, 7, GOLD }, { 10, 10, 1, GOLD } })
	for i = 0, 1 do
		stand(cf, 0, 10 + i * 12, 0, 70.4, 2, 34, GOLD)
	end
	doorway(cf, -34, GOLD)
	shopSign(cf, 21, -36, 44, "LICENCES", BLUE)
	Town.Shops.Office = cf * CF(0, 0, -48)
	counter(cf, -43, RED)
end

local function milliner()
	local cf = looking(V3(128, Y, 128), V3(0, 0, -1))
	local pink, cream = RGB(236, 150, 170), RGB(250, 238, 220)
	round(cf, {
		{ 0, 1, 7, pink }, { 2, 3, 7, cream }, { 4, 5, 7, pink }, { 6, 7, 7, cream }, { 8, 9, 7, pink },
		{ 10, 12, 8, RGB(150, 90, 130) },
	})
	-- The ribbon.
	stand(cf, 0, 0, 0, 6, 53, 60.6, RGB(110, 70, 110))
	stand(cf, 0, 52, 0, 65, 1.4, 6, RGB(110, 70, 110))
	for _, side in { -1, 1 } do
		stand(cf, side * 9, 53, 0, 14, 8, 6, RGB(134, 88, 132))
		stand(cf, side * 13, 57, 0, 10, 8, 5, RGB(110, 70, 110))
	end
	doorway(cf, -30, RGB(110, 70, 110))
	shopSign(cf, 21, -33, 34, "HATS", RGB(150, 90, 130))
	Town.Shops.Hats = cf * CF(0, 0, -44)
	counter(cf, -39, pink)
end

local function matchmaker()
	local cf = looking(V3(-128, Y, 128), V3(0, 0, -1))
	local pot, band = RGB(246, 246, 240), RGB(92, 144, 168)
	round(cf, {
		{ 0, 0, 6, band }, { 1, 1, 7, pot }, { 2, 3, 8, pot }, { 4, 5, 8, band }, { 6, 7, 8, pot }, { 8, 8, 7, pot }, { 9, 9, 5, pot },
		{ 10, 10, 4, band }, { 11, 11, 1, band },
	})
	for i = 0, 5 do -- the spout
		stand(cf, 34 + i * 4, 12 + i * 5, 0, 8, 8, 8, pot)
	end
	for _, piece in { { -38, 30, 12, 5 }, { -46, 14, 6, 20 }, { -38, 10, 12, 5 } } do
		stand(cf, piece[1], piece[2], 0, piece[3], piece[4], 6, band)
	end
	doorway(cf, -32, band)
	shopSign(cf, 21, -35, 46, "MATCHMAKER", RGB(196, 84, 110))
	Town.Shops.Match = cf * CF(0, 0, -46)
	counter(cf, -41, band)
end

local function matchbox(x: number, z: number, toward: Vector3, sleeve: Color3, label: string)
	local cf = looking(V3(x, Y, z), toward)
	stand(cf, 0, 0, 1, 26, 13, 20, sleeve)
	stand(cf, 0, 1, -10, 24, 11, 4, RGB(238, 226, 200))
	stand(cf, 0, 1, -12.2, 5, 8, 0.6, WOOD_DARK)
	for _, side in { -1, 1 } do
		stand(cf, side * 7.6, 4.6, -12.2, 4.6, 4.6, 0.6, RGB(255, 232, 150), { Material = NEON })
		stand(cf, side * 13.1, 3, 1, 0.6, 7, 20.4, RGB(110, 74, 60)) -- the striking strip
	end
	stand(cf, 0, 13, 1, 21, 0.5, 15, RGB(250, 240, 214))
	stand(cf, 7, 13, 6, 4, 6, 4, RED) -- the chimney is a match head
	local board = part(V3(14, 3.4, 0.6), cf * CF(0, 11.4, -12.4), RGB(250, 240, 214))
	writing(board, label, INK, Enum.Font.SpecialElite)
end

local function lamp(x: number, z: number)
	stand(CF(x, Y, z), 0, 0, 0, 1.4, 9, 1.4, STRAW)
	stand(CF(x, Y, z), 0, 9, 0, 5, 6, 5, RGB(230, 240, 246), { Material = GLASS, Transparency = 0.5, CanCollide = false })
	local glow = stand(CF(x, Y, z), 0, 10, 0, 2.6, 3.4, 2.6, RGB(255, 212, 120), { Material = NEON, CanCollide = false, Name = "Lamp" })
	light(glow, RGB(255, 206, 130), 26, 1.2)
	stand(CF(x, Y, z), 0, 15, 0, 5.4, 1.2, 5.4, RED)
end

local function buildTown()
	buildEgg()
	stable()
	office()
	milliner()
	matchmaker()
	matchbox(-196, -68, V3(1, 0, 0), RGB(210, 78, 66), "No. 3")
	matchbox(-196, 68, V3(1, 0, 0), RGB(70, 120, 182), "Lodgings")
	matchbox(196, -68, V3(-1, 0, 0), RGB(94, 150, 92), "No. 7, no hawkers")
	matchbox(196, 68, V3(-1, 0, 0), RGB(226, 168, 66), "Baths, Thurs.")
	matchbox(-78, -204, V3(0, 0, 1), RGB(150, 104, 168), "Night school")
	matchbox(78, -204, V3(0, 0, 1), RGB(70, 120, 182), "Umbrellas mended")
	matchbox(-78, 204, V3(0, 0, -1), RGB(94, 150, 92), "No. 12")
	matchbox(78, 204, V3(0, 0, -1), RGB(210, 78, 66), "Post Office (shut)")
	-- What was left on the blanket after lunch.
	local milk = CF(300, Y, 158)
	stand(milk, 0, 0, 0, 46, 74, 46, WHITE)
	stand(milk, 0, 20, 0, 47, 24, 47, RGB(96, 160, 214))
	stand(milk, 0, 74, 0, 46, 9, 30, WHITE)
	stand(milk, 0, 83, 0, 46, 9, 14, WHITE)
	stand(milk, 0, 92, 0, 46, 8, 4, RGB(96, 160, 214))
	local books = CF(-300, Y, -158)
	for i, book in { { 62, 11, 46, RGB(152, 62, 60) }, { 54, 8, 44, RGB(62, 104, 92) }, { 58, 13, 40, RGB(60, 78, 124) }, { 46, 7, 38, RGB(214, 164, 72) } } do
		local y = ({ 0, 11, 19, 32 })[i]
		stand(books, 0, y, 0, book[1], 1.4, book[3], book[4])
		stand(books, 0.8, y + 1.4, 0, book[1] - 2, book[2] - 2.8, book[3] - 2, RGB(246, 236, 212))
		stand(books, 0, y + book[2] - 1.4, 0, book[1], 1.4, book[3], book[4])
		stand(books, -book[1] / 2 + 0.7, y, 0, 1.4, book[2], book[3], book[4])
	end
	local cake = CF(-300, Y, 158)
	stand(cake, 0, 0, 0, 64, 2, 48, WHITE)
	stand(cake, 0, 2, 0, 50, 12, 34, RGB(238, 206, 140))
	stand(cake, 0, 14, 0, 50, 4, 34, RED)
	stand(cake, 0, 18, 0, 50, 12, 34, RGB(238, 206, 140))
	stand(cake, 0, 30, 0, 52, 4, 36, RGB(252, 238, 244))
	stand(cake, 14, 34, 4, 8, 8, 8, RED)
	for i = 0, 11 do
		local angle = i / 12 * math.pi * 2
		lamp(math.round(math.cos(angle) * 78), math.round(math.sin(angle) * 78))
	end
	-- Which way to what. Each arm points at the real thing.
	local post = CF(58, Y, 58)
	stand(post, 0, 0, 0, 2, 34, 2, STRAW)
	for i, index in { 2, 3, 4, 5, 6, 8, 10, 7, 9 } do
		local room = Regions.List[index]
		local way = V3(room.x - 58, 0, room.z - 58).Unit
		-- Square to the grid, like everything else.
		local square = if math.abs(way.X) > math.abs(way.Z) then V3(math.sign(way.X), 0, 0) else V3(0, 0, math.sign(way.Z))
		local arm = looking(V3(58, Y + 33 - i * 3, 58) + square * 8, square:Cross(V3(0, 1, 0)))
		local board = part(V3(15, 2.6, 0.8), arm, room.color:Lerp(INK, 0.35))
		writing(board, room.name, WHITE)
		local back = Instance.new("SurfaceGui")
		back.Face = Enum.NormalId.Back
		back.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		back.PixelsPerStud = 24
		local copy = (board:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChildOfClass("TextLabel") :: TextLabel
		copy:Clone().Parent = back
		back.Parent = board
	end
end

----------------------------------------------------------------------
-- Yards: dinner plates, with a fork each side of the gate
----------------------------------------------------------------------
Town.Trims = { RGB(222, 206, 176), RGB(70, 116, 186), RGB(196, 204, 218), RGB(238, 190, 80) } -- paper, china, silver, gold

local function buildYard(index: number)
	local center, front = WorldMap.YardSpot(index)
	local facing = looking(center, front)
	local radius = WorldMap.YardRadius
	local rim = radius // CUBE
	local trim = disc(facing, -1, 2, rim, Town.Trims[1])
	disc(facing, -0.9, 2, rim - 2, RGB(250, 249, 244))
	disc(facing, -0.85, 2, rim - 5, RGB(226, 232, 240))
	disc(facing, -0.8, 2, rim - 6, RGB(250, 249, 244))

	-- Cocktail sticks round the back.
	local beads = { RED, RGB(120, 190, 90), GOLD, BLUE }
	for i = 0, 18 do
		local angle = math.rad(34 + i / 18 * 292)
		local x, z = math.round(math.sin(angle) * (radius + 3)), math.round(-math.cos(angle) * (radius + 3))
		stand(facing, x, 0, z, 1, 11, 1, STRAW)
		stand(facing, x, 11, z, 2.6, 2.6, 2.6, beads[i % 4 + 1])
	end
	for _, side in { -1, 1 } do
		stand(facing, side * 15, 0, -radius - 2, 2, 17, 1.4, STEEL)
		stand(facing, side * 15, 17, -radius - 2, 6, 3, 1.4, STEEL)
		for tine = -1.5, 1.5 do
			stand(facing, side * 15 + tine * 1.6, 20, -radius - 2, 0.8, 7, 1.2, STEEL)
		end
	end
	local board = stand(facing, 0, 13.5, -radius - 3.4, 34, 6, 1, WOOD_DARK)
	local sign = writing(board, "TO LET", RGB(255, 244, 214))

	-- The desk, where customers wait.
	local desk = facing * CF(22, 0, -radius - 8)
	stand(desk, 0, 0, 0, 11, 4, 5, WOOD)
	stand(desk, 0, 4, 0, 12, 0.8, 6, WOOD_DARK)
	stand(desk, -3.4, 4.8, 0, 2, 1, 2, GOLD)
	stand(desk, 3, 4.8, 0, 3.4, 0.5, 2.6, WHITE)

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Size = V3(6, 1, 6)
	spawn.CFrame = facing * CF(0, 1.6, -radius + 12)
	spawn.Name = "YardSpawn" .. index
	spawn.Parent = folder

	Town.Yards[index] = { center = center + V3(0, 1, 0), facing = facing * CF(0, 1, 0), spawn = spawn, sign = sign, trim = trim, desk = desk }
end

function Town.SetTrim(index: number, level: number)
	local color = Town.Trims[math.clamp(level, 1, #Town.Trims)]
	for _, p in Town.Yards[index].trim do
		p.Color = color
	end
end

----------------------------------------------------------------------
-- Perches. Solid even when the land round them isn't there yet, so it's
-- always safe to arrive at one.
----------------------------------------------------------------------
local function buildPerches()
	for id, perch in Town.Places.perches do
		local room = Regions.List[perch.region]
		local color = if id == Places.TOWN_PERCH then RED else room.color
		local cf = CF(perch.at)
		stand(cf, 0, -3, 0, 24, 4, 24, STRAW)
		stand(cf, 0, 1, 0, 18, 0.6, 18, color)
		stand(cf, 0, 1, 9, 2.4, 36, 2.4, WOOD)
		stand(cf, 0, 31, 9, 20, 2, 2, WOOD)
		for _, side in { -1, 1 } do
			stand(cf, side * 8, 25, 9, 1.4, 6, 1.4, WOOD_DARK)
		end
		local top = stand(cf, 0, 37, 9, 5, 5, 5, color, { Material = NEON, Name = "PerchLight" })
		light(top, color, 40, 1.4)
	end
end

----------------------------------------------------------------------
-- Finding a spot to put things
----------------------------------------------------------------------
local rng = Random.new()

function Town.GroundAt(x: number, z: number): Vector3
	return V3(x, WorldMap.GroundAt(Town.Map, x, z), z)
end

-- A random dry, flat spot in a room, off the paths and clear of the scenery.
function Town.RandomSpot(region: number, room: number?): Vector3
	local Scatter = require(Shared.Scatter)
	local r = Regions.List[region]
	local best: Vector3? = nil
	for i = 1, 400 do
		local x = (math.floor((r.x + rng:NextNumber(-0.95, 0.95) * r.rx) / 12) + 0.5) * 12
		local z = (math.floor((r.z + rng:NextNumber(-0.95, 0.95) * r.rz) / 12) + 0.5) * 12
		if WorldMap.RegionAt(Town.Map, x, z) == region and not WorldMap.InTown(x, z) and WorldMap.IsGoodGround(Town.Map, x, z) then
			best = Town.GroundAt(x, z)
			local clear = true
			for _, pad in Town.Map.pads do
				if pad.region == region and (pad.x - x) ^ 2 + (pad.z - z) ^ 2 < (pad.r + 8) ^ 2 then
					clear = false
					break
				end
			end
			if clear and (i > 60 or Scatter.IsClear(Town.Map, x, z, room or 9)) then
				return best :: Vector3
			end
		end
	end
	return best or Town.Places.perches[region].at
end

----------------------------------------------------------------------
local function setupLighting()
	Lighting.ClockTime = 13
	Lighting.Brightness = 2.4
	Lighting.OutdoorAmbient = RGB(135, 140, 160)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.GlobalShadows = true
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.2
	atmosphere.Offset = 0.1
	atmosphere.Color = RGB(200, 220, 245)
	atmosphere.Decay = RGB(255, 225, 190)
	atmosphere.Haze = 0.6
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.7
	bloom.Parent = Lighting
end

Town.Map = WorldMap.New()
Town.Places = Places.New(Town.Map)

function Town.Init()
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	folder.Parent = workspace
	setupLighting()
	buildSea()
	for index = 1, WorldMap.YardCount do
		buildYard(index)
	end
	buildPerches()
	buildTown()
	buildGround()
end

return Town
