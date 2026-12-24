-- The giant things you can see from miles off: one landmark for each room,
-- a few fittings, and the glass that the Spill came out of. Sculpted in big
-- cubes, then handed to Land's drawing code as boxes.
local Regions = require(script.Parent.Regions)
local WorldMap = require(script.Parent.WorldMap)
local Voxel = require(script.Parent.Voxel)

local Landmarks = {}

local V3, CF, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local PLASTIC, NEON, GLASS = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass

type Paint = { color: Color3, material: Enum.Material, soft: boolean?, clear: number?, light: Color3? }
local function paint(r: number, g: number, b: number, more: any?): Paint
	local p: any = { color = RGB(r, g, b), material = PLASTIC }
	for key, value in more or {} do
		p[key] = value
	end
	return p
end

local WHITE, INK, STEEL, STEEL_DARK = paint(250, 249, 244), paint(44, 40, 52), paint(188, 194, 206), paint(140, 146, 160)
local WOOD, WOOD_DARK, STRAW = paint(196, 150, 102), paint(140, 98, 64), paint(228, 194, 132)
local BRASS, BRASS_DARK = paint(226, 182, 92), paint(176, 130, 58)
local RED, YELLOW, ORANGE = paint(218, 62, 58), paint(252, 206, 66), paint(248, 146, 50)

type Grid = Voxel.Grid
type Sculpture = { grid: Grid, at: Vector3 }

----------------------------------------------------------------------
-- One landmark each. Fronts face -Z; `at` nudges a piece off the grid.
----------------------------------------------------------------------
local Make: { [string]: (add: (Grid, Vector3?) -> ()) -> () } = {}

-- A yellow wellington. There ought to be two.
function Make.Lawn(add)
	local g = Voxel.New(8)
	local sole, dark = paint(70, 66, 78), paint(232, 180, 46)
	for z = -12, 7 do
		local half = if z < -10 then 3 elseif z < -4 then 5 else 4
		g:Block(-half, 0, z, half, 1, z, sole)
		g:Block(-half, 2, z, half, if z < -10 then 4 elseif z < -7 then 6 elseif z < -3 then 7 else 9, z, YELLOW)
	end
	g:Block(-4, 2, -2, 4, 23, 7, YELLOW)
	g:Block(-5, 2, 0, 5, 23, 5, YELLOW)
	g:Block(-5, 21, -2, 5, 23, 7, dark)
	g:Block(-4, 10, -2, 4, 10, -2, dark)
	g:Block(-3, 6, -1, 3, 24, 6, nil, "cut")
	g:Block(-4, 6, 1, 4, 24, 4, nil, "cut")
	g:Block(-5, 15, -3, 5, 15, 1, sole) -- the strap
	g:Block(3, 14, -4, 5, 16, -3, STEEL)
	g:Block(-2, 2, -13, 2, 3, -13, sole)
	add(g)
end

-- Shears, jabbed into the ground and left.
function Make.Hedge(add)
	for i, side in { -1, 1 } do
		local g = Voxel.New(8)
		local handle = if i == 1 then ORANGE else paint(236, 128, 36)
		g:Line(V3(side * -46, -24, 0), V3(side * 4, 96, 0), 3, STEEL)
		g:Line(V3(side * -54, -24, 0), V3(side * -6, 88, 0), 1, STEEL_DARK)
		g:Line(V3(side * 4, 96, 0), V3(side * 26, 140, 0), 3, INK)
		g:Line(V3(side * 26, 140, 0), V3(side * 46, 216, 0), 4, handle)
		g:Block(side * 4, 26, -2, side * 8, 28, 2, handle)
		add(g, V3(0, 0, side * 10))
	end
	local bolt = Voxel.New(8)
	bolt:Block(-1, 10, -3, 1, 12, 3, INK)
	add(bolt)
end

function Make.Sandpit(add)
	local g = Voxel.New(8)
	local band = paint(244, 96, 84)
	for y = 0, 13 do
		local half = 6 + y // 5
		local p = if y == 13 or y == 12 then band else RED
		g:Block(-half, y, -half + 2, half, y, half - 2, p)
		g:Block(-half + 2, y, -half, half - 2, y, half, p)
	end
	g:Block(-7, 13, -5, 7, 13, 5, nil, "cut")
	g:Block(-5, 13, -7, 5, 13, 7, nil, "cut")
	local sand = paint(242, 212, 146)
	g:Block(-7, 12, -5, 7, 12, 5, sand)
	g:Block(-5, 12, -7, 5, 12, 7, sand)
	g:Block(-3, 13, -3, 4, 14, 3, sand)
	-- The handle, flopped to one side.
	g:Block(-9, 12, -1, -9, 12, 1, WHITE)
	g:Block(9, 12, -1, 9, 12, 1, WHITE)
	local before = 12
	for x = -9, 9 do
		local y = 12 - math.floor(math.cos(x / 9 * math.pi / 2) * 6 + 0.5)
		g:Block(x, math.min(y, before), -10, x, math.max(y, before), -10, WHITE)
		before = y
	end
	g:Block(-9, 12, -10, -9, 12, -1, WHITE)
	g:Block(9, 12, -10, 9, 12, -1, WHITE)
	add(g, V3(-30, 0, 16))

	local spade = Voxel.New(8)
	local blue = paint(66, 142, 224)
	spade:Block(-4, -3, 0, 4, 7, 0, blue)
	spade:Block(-3, 8, 0, 3, 8, 0, blue)
	spade:Block(-4, -3, -1, -4, 7, -1, blue)
	spade:Block(4, -3, -1, 4, 7, -1, blue)
	spade:Block(-1, 6, -1, 0, 26, 0, paint(90, 164, 240))
	spade:Block(-4, 27, -1, 3, 28, 0, blue)
	spade:Block(-4, 29, -1, -3, 32, 0, blue)
	spade:Block(2, 29, -1, 3, 32, 0, blue)
	spade:Block(-4, 33, -1, 3, 34, 0, blue)
	add(spade, V3(78, 0, -46))
end

-- Fishing. There's no water.
function Make.Rockery(add)
	local g = Voxel.New(8)
	local coat, coatDark, skin, beard = paint(58, 110, 190), paint(46, 90, 160), paint(244, 190, 156), paint(246, 246, 248)
	g:Block(-5, 0, -4, -1, 2, 2, paint(104, 70, 50))
	g:Block(1, 0, -4, 5, 2, 2, paint(104, 70, 50))
	g:Block(-4, 3, -2, 4, 4, 3, paint(110, 128, 80))
	g:Round(CF(0, 64, 4), V3(92, 84, 72), 4, coat)
	g:Block(-6, 5, -4, 6, 6, 5, INK, "paint")
	g:Block(-1, 5, -5, 1, 6, -4, YELLOW)
	-- Arms, holding the rod out in front.
	for _, side in { -1, 1 } do
		g:Block(side * 6, 8, -3, side * 7, 11, 2, coatDark)
		g:Block(side * 4, 7, -7, side * 7, 9, -3, coatDark)
		g:Block(side * 3, 7, -9, side * 5, 9, -7, skin)
	end
	g:Round(CF(0, 116, 2), V3(68, 56, 60), 4, skin)
	g:Block(-4, 10, -4, 4, 13, -2, beard)
	g:Block(-3, 7, -5, 3, 12, -4, beard)
	g:Block(-2, 5, -5, 2, 7, -5, beard)
	g:Block(-1, 14, -5, 1, 15, -4, paint(236, 150, 124))
	for _, side in { -1, 1 } do
		g:Block(side * 2, 16, -3, side * 3, 16, -3, INK)
		g:Block(side * 2, 17, -3, side * 3, 17, -3, beard)
	end
	for y = 0, 11 do
		local half = math.max(0, 5 - y // 2)
		g:Block(-half, 18 + y, -half + 1 + y // 5, half, 18 + y, half + y // 5, if y == 0 then paint(190, 48, 48) else RED)
	end
	g:Line(V3(-32, 60, -72), V3(-64, 190, -150), 1, STRAW)
	g:Line(V3(-64, 190, -150), V3(-64, 24, -152), 1, WHITE)
	g:Block(-9, 1, -20, -7, 2, -18, RED)
	add(g)
end

function Make.Bathtub(add)
	local g = Voxel.New(12)
	local shade = paint(244, 190, 46)
	g:Round(CF(0, 34, 16), V3(190, 118, 250), 2.6, YELLOW)
	g:Round(CF(0, 66, 128) * CFrame.Angles(0.6, 0, 0), V3(90, 60, 60), 3, YELLOW)
	for _, side in { -1, 1 } do
		g:Round(CF(side * 92, 48, 30), V3(36, 66, 130), 3, shade)
		g:Round(CF(side * 98, 64, 86), V3(26, 40, 44), 3, shade)
	end
	g:Round(CF(0, 142, -70), V3(136, 128, 132), 2.6, YELLOW)
	g:Block(-3, 10, -13, 3, 11, -11, ORANGE)
	g:Block(-2, 9, -14, 2, 10, -11, ORANGE)
	g:Block(-3, 10, -14, 3, 10, -14, paint(230, 120, 34))
	for _, side in { -1, 1 } do
		g:Block(side * 4, 12, -10, side * 5, 14, -9, INK)
		g:Cube(side * 5, 14, -10, WHITE)
	end
	add(g, V3(0, -22, 0))
end

function Make.Cellar(add)
	local g = Voxel.New(8)
	g:Block(-10, 0, -16, 10, 1, 16, WOOD)
	g:Block(-10, 0, 10, 10, 1, 11, WOOD_DARK, "paint")
	-- The spring, and the bar that's held back.
	for x = -8, 8, 2 do
		g:Block(x, 2, -1, x, 5, 2, STEEL)
	end
	g:Block(-9, 3, 0, 9, 4, 1, STEEL_DARK)
	for _, side in { -1, 1 } do
		g:Block(side * 9, 2, 1, side * 9, 3, 14, STEEL)
	end
	g:Block(-9, 2, 14, 9, 3, 15, STEEL)
	g:Block(0, 4, 0, 0, 4, 14, STEEL_DARK)
	-- The cheese: a wedge, with holes.
	local cheese, rind = paint(255, 206, 72), paint(244, 176, 46)
	for x = -6, 6 do
		local deep = math.floor((x + 6) * 0.62) + 1
		g:Block(x, 2, -7 - deep, x, 10, -7 + deep // 2, cheese)
	end
	g:Block(6, 2, -15, 7, 10, -3, rind)
	for _, hole in { { 4, 8, -9 }, { 1, 5, -9 }, { 5, 4, -12 }, { -1, 9, -8 } } do
		g:Block(hole[1], hole[2], hole[3] - 6, hole[1] + 1, hole[2] + 1, hole[3] + 1, nil, "cut")
	end
	for _, hole in { { 2, 10, -10 }, { 4, 10, -6 }, { -2, 10, -8 } } do
		g:Block(hole[1], hole[2], hole[3], hole[1] + 1, hole[2], hole[3] + 1, nil, "cut")
	end
	add(g)
end

function Make.Attic(add)
	local g = Voxel.New(8)
	local case, caseDark = paint(126, 74, 48), paint(98, 56, 38)
	g:Block(-8, 0, -8, 8, 1, 8, caseDark)
	g:Block(-7, 2, -7, 7, 7, 7, case)
	g:Block(-8, 8, -8, 8, 8, 8, caseDark)
	for y = 9, 9 do
		g:Block(-6, y, -4, 6, y, 4, INK)
		g:Block(-4, y, -6, 4, y, 6, INK)
	end
	g:Block(-1, 10, -1, 1, 10, 1, RED)
	g:Block(8, 4, 0, 11, 4, 0, STEEL)
	g:Block(11, 1, 0, 11, 4, 0, STEEL)
	g:Block(11, 1, 0, 13, 1, 0, WOOD_DARK)
	add(g)
	-- The horn: a funnel that gets wider as it swings out to the front.
	local horn = Voxel.New(8)
	horn:Line(V3(0, 76, 56), V3(0, 130, 60), 2, BRASS_DARK)
	local function ring(cy: number, cz: number, r: number, p: Paint?)
		local cut = math.floor(r * 0.45)
		horn:Block(-r, cy - r + cut, cz, r, cy + r - cut, cz, p :: any, if p then nil else "cut")
		horn:Block(-r + cut, cy - r, cz, r - cut, cy + r, cz, p :: any, if p then nil else "cut")
	end
	for i = 0, 14 do
		local a = i / 14
		local cy, cz, r = math.floor(17 + a * 7 + 0.5), 6 - i, math.floor(1.5 + a ^ 2.2 * 9 + 0.5)
		ring(cy, cz, r, if i == 14 then BRASS_DARK else BRASS)
	end
	for i = 5, 14 do
		-- Hollowed to the next ring's width, so there's no daylight between.
		local a, b = i / 14, (i - 1) / 14
		ring(math.floor(17 + a * 7 + 0.5), 6 - i, math.max(1, math.floor(1.5 + b ^ 2.2 * 9 + 0.5) - 1))
	end
	ring(20, 2, 2, INK)
	add(horn)
end

function Make.Icebox(add)
	local g = Voxel.New(8)
	local tiers = { paint(255, 206, 80), paint(255, 140, 60), paint(236, 60, 84) }
	g:Block(-2, -3, 0, 2, 7, 1, STRAW)
	for i, p in tiers do
		local low = 8 + (i - 1) * 9
		local half = 7 - i + (if i == 1 then 1 else 0)
		g:Block(-half, low, -2, half, low + 8, 3, p)
		g:Block(-half + 1, low, -3, half - 1, low + 8, 4, p)
		-- Grooves down the front.
		for x = -half + 2, half - 2, 3 do
			g:Block(x, low + 1, -3, x, low + 7, -3, nil, "cut")
		end
	end
	for y = 0, 3 do
		g:Block(-3 + y // 2, 35 + y, -1, 3 - y // 2, 35 + y, 2, tiers[3])
	end
	-- Somebody's had a bite.
	g:Round(CF(44, 296, 4), V3(60, 72, 90), 2, nil, "cut")
	g:Round(CF(26, 312, 4), V3(44, 40, 90), 2, nil, "cut")
	add(g)
	local drip = Voxel.New(8)
	drip:Block(-9, 0, -7, 8, 0, 8, paint(255, 206, 80))
	drip:Block(-7, 0, -10, 5, 0, 10, paint(255, 206, 80))
	add(drip, V3(0, -5, 0))
end

function Make.Chandelier(add)
	local g = Voxel.New(8)
	g:Block(-6, 0, -6, 6, 1, 6, BRASS_DARK)
	g:Block(-4, 2, -4, 4, 3, 4, BRASS)
	g:Block(-2, 4, -2, 2, 8, 2, BRASS)
	g:Block(-3, 9, -3, 3, 13, 3, STEEL_DARK)
	for y = 9, 13, 2 do
		g:Block(-4, y, -3, 4, y, 3, STEEL)
		g:Block(-3, y, -4, 3, y, 4, STEEL)
	end
	add(g)
	local bulb = Voxel.New(8)
	bulb:Round(CF(0, 172, 0), V3(128, 136, 128), 2.3, paint(255, 236, 170, { material = NEON, light = RGB(255, 220, 150) }))
	bulb:Block(-4, 14, -4, 4, 15, 4, paint(255, 226, 150, { material = NEON }))
	add(bulb)
	-- What it all hangs from. Nobody's been up to look.
	local chain = Voxel.New(8)
	chain:Block(-2, 31, -2, 2, 33, 2, BRASS_DARK)
	for i = 0, 15 do
		local y = 34 + i * 5
		if i % 2 == 0 then
			chain:Block(-2, y, 0, -2, y + 5, 0, BRASS)
			chain:Block(2, y, 0, 2, y + 5, 0, BRASS)
			chain:Block(-2, y, 0, 2, y, 0, BRASS)
			chain:Block(-2, y + 5, 0, 2, y + 5, 0, BRASS)
		else
			chain:Block(0, y, -2, 0, y + 5, -2, BRASS_DARK)
			chain:Block(0, y, 2, 0, y + 5, 2, BRASS_DARK)
			chain:Block(0, y, -2, 0, y, 2, BRASS_DARK)
			chain:Block(0, y + 5, -2, 0, y + 5, 2, BRASS_DARK)
		end
	end
	add(chain)
end

function Make.Stove(add)
	local g = Voxel.New(8)
	local enamel, enamelDark = paint(72, 170, 168), paint(56, 142, 146)
	g:Block(-10, 0, -8, 10, 0, 8, STEEL_DARK)
	g:Block(-8, 0, -10, 8, 0, 10, STEEL_DARK)
	g:Round(CF(0, 72, 0), V3(196, 136, 196), 3.2, enamel)
	g:Block(-13, 5, -13, 13, 6, 13, WHITE, "paint")
	g:Block(-5, 17, -4, 5, 17, 4, enamelDark)
	g:Block(-4, 17, -5, 4, 17, 5, enamelDark)
	g:Block(-1, 18, -1, 1, 20, 1, INK)
	-- Spout and handle.
	for i = 0, 6 do
		g:Block(-2, 7 + i, -12 - i, 2, 11 + i, -11 - i, enamel)
	end
	g:Block(-3, 17, -20, 3, 18, -17, enamelDark)
	g:Block(-1, 18, -20, 1, 18, -18, nil, "cut")
	for _, z in { -8, 8 } do
		g:Block(-1, 14, z, 1, 25, z, STEEL)
	end
	g:Block(-1, 25, -8, 1, 27, 8, INK)
	add(g)
end

----------------------------------------------------------------------
-- Fittings, placed by hand. x and z from the middle of the room, y real.
----------------------------------------------------------------------
type AddBox = (number, number, number, number, number, number, Paint) -> ()
local Fit: { [string]: (AddBox) -> () } = {}

function Fit.Bathtub(box)
	-- Taps at the deep end.
	for _, side in { -1, 1 } do
		box(1098, 96, side * 90, 44, 60, 44, STEEL)
		box(1098, 156, side * 90, 90, 14, 24, STEEL)
		box(1098, 156, side * 90, 24, 14, 90, STEEL)
		box(1098, 170, side * 90, 22, 8, 22, if side < 0 then RED else paint(66, 142, 224))
	end
	box(1098, 96, 0, 56, 90, 56, STEEL)
	box(1040, 170, 0, 170, 30, 40, STEEL)
	box(970, 140, 0, 36, 34, 38, STEEL_DARK)
	-- The plug, and most of its chain.
	box(700, -8, -150, 70, 6, 70, paint(70, 66, 78))
	for i = 0, 15 do
		box(700 + i * 21, math.min(94, i * i * 0.46), -150 + i * 4, 14, 5, 9, if i % 2 == 0 then STEEL else STEEL_DARK)
	end
end

function Fit.Cellar(box)
	local mortar = paint(92, 50, 48)
	for y = 24, 136, 16 do
		for _, side in { -1, 1 } do
			box(0, y, side * 860, 1720, 2, 2, mortar)
			box(side * 860, y, 0, 2, 2, 1720, mortar)
		end
	end
	-- What's holding up the house.
	for i = -2, 2 do
		box(i * 360, 236, 0, 46, 40, 1800, WOOD_DARK)
	end
	box(0, 276, -420, 1800, 20, 60, WOOD)
	box(0, 276, 420, 1800, 20, 60, WOOD)
	box(-40, 176, 60, 3, 60, 3, INK)
	box(-40, 158, 60, 14, 18, 14, STEEL_DARK)
	box(-40, 126, 60, 30, 32, 30, paint(255, 214, 130, { material = NEON, light = RGB(255, 206, 120) }))
	-- Shelves, and what somebody's grandmother put on them.
	for level = 0, 1 do
		box(40, 62 + level * 62, 806, 1100, 8, 96, WOOD)
		for i = 0, 8 do
			local tint = ({ { 255, 96, 90 }, { 255, 176, 60 }, { 150, 230, 120 }, { 190, 130, 255 } })[(i + level * 3) % 4 + 1]
			local x = -440 + i * 118 + level * 30
			box(x, 70 + level * 62, 806, 46, 34, 46, paint(tint[1], tint[2], tint[3], { material = NEON }))
			box(x, 104 + level * 62, 806, 50, 8, 50, if i % 2 == 0 then RED else WHITE)
		end
	end
	for _, x in { -490, 40, 570 } do
		box(x, 12, 806, 12, 120, 90, WOOD_DARK)
	end
end

function Fit.Attic(box)
	-- Rafters, going up in steps to the ridge.
	for _, x in { -720, -240, 240, 720 } do
		for step = 0, 12 do
			local out, y = 880 - step * 70, 404 + step * 34
			for _, side in { -1, 1 } do
				box(x, y, side * out, 30, 48, 74, WOOD_DARK)
			end
		end
	end
	box(0, 840, 0, 1760, 44, 40, WOOD)
end

function Fit.Icebox(box)
	-- Shelf lines on the walls, the light, and the shopping.
	local line = paint(180, 200, 216)
	for _, y in { 84, 144 } do
		box(884, y, 0, 6, 8, 1740, line)
		for _, side in { -1, 1 } do
			box(20, y, side * 884, 1700, 8, 6, line)
		end
	end
	box(870, 170, 0, 30, 26, 120, paint(255, 250, 220, { material = NEON, light = RGB(255, 250, 230) }))
	local milk, blue = paint(250, 250, 250), paint(66, 142, 224)
	box(700, 100, 380, 120, 170, 120, milk)
	box(700, 140, 380, 122, 60, 122, blue)
	box(700, 270, 380, 120, 24, 80, milk)
	box(700, 294, 380, 120, 20, 44, milk)
	box(700, 314, 380, 120, 22, 12, blue)
	local butter = paint(255, 226, 120)
	box(640, 100, -40, 180, 54, 90, butter)
	box(556, 100, -40, 14, 56, 92, paint(226, 230, 238))
	box(300, 24, -700, 150, 110, 46, paint(250, 200, 70))
	box(300, 60, -724, 110, 40, 2, RED)
end

function Fit.Stove(box)
	-- Knobs along the front. Two are turned.
	for i = -2, 2 do
		box(i * 330, 10, 866, 60, 40, 14, STEEL_DARK)
		box(i * 330, 14, 878, 44, 32, 16, INK)
		local on = i == -2 or i == -1
		box(i * 330, if on then 28 else 36, 888, if on then 30 else 5, if on then 5 else 10, 4, if on then paint(255, 112, 42, { material = NEON }) else WHITE)
	end
	-- A pan with an egg in it, on a ring that's off.
	local g = { 440, 380 }
	for i = 0, 1 do
		local wide = if i == 0 then 300 else 220
		local deep = if i == 0 then 220 else 300
		box(g[1], 64, g[2], wide, 8, deep, INK)
	end
	for _, side in { -1, 1 } do
		box(g[1] + side * 154, 64, g[2], 12, 36, 224, INK)
		box(g[1], 64, g[2] + side * 154, 224, 36, 12, INK)
		for _, other in { -1, 1 } do
			box(g[1] + side * 128, 64, g[2] + other * 128, 48, 36, 48, INK)
		end
	end
	box(g[1] + 290, 86, g[2], 270, 14, 34, WOOD_DARK)
	local eggWhite = paint(255, 254, 248)
	box(g[1] - 20, 72, g[2] + 10, 190, 6, 130, eggWhite)
	box(g[1] - 10, 72, g[2] + 6, 120, 5.8, 190, eggWhite)
	box(g[1] + 60, 72, g[2] - 50, 80, 5.6, 70, eggWhite)
	box(g[1] - 16, 78, g[2] + 8, 70, 18, 70, paint(255, 186, 40))
	box(g[1] - 16, 78, g[2] + 8, 50, 24, 50, paint(255, 198, 60))
	-- A saucepan of soup on the other one.
	local s = { -440, 380 }
	for _, side in { -1, 1 } do
		box(s[1] + side * 144, 64, s[2], 12, 110, 210, STEEL)
		box(s[1], 64, s[2] + side * 144, 210, 110, 12, STEEL)
		for _, other in { -1, 1 } do
			box(s[1] + side * 116, 64, s[2] + other * 116, 46, 110, 46, STEEL)
		end
	end
	box(s[1], 64, s[2], 276, 74, 210, paint(240, 112, 56))
	box(s[1], 64, s[2], 210, 73.8, 276, paint(240, 112, 56))
	box(s[1] - 290, 146, s[2], 280, 16, 30, INK)
	for _, at in { { 40, 30 }, { -60, 50 }, { 10, -70 } } do
		box(s[1] + at[1], 136, s[2] + at[2], 34, 8, 34, paint(120, 190, 90))
	end
end

----------------------------------------------------------------------
-- The glass. It's on its side, and it's empty.
----------------------------------------------------------------------
local GLASS_AT = V3(2150, 0, -2250)
local function theGlass(box: AddBox)
	local clear = paint(214, 238, 248, { material = GLASS, clear = 0.55 })
	local rim = paint(236, 248, 255, { material = GLASS, clear = 0.3 })
	local r, thick, long = 150, 14, 460
	-- A ring of long panes, stepped round like everything else.
	for _, side in { -1, 1 } do
		box(0, 70 + side * r - thick / 2, 0, long, thick, 150, clear)
		box(0, 70 - 75, side * r, long, 150, thick, clear)
		for _, other in { -1, 1 } do
			box(0, 70 + side * 122 - 14, other * 98, long, 28, 46, clear)
			box(0, 70 + side * 94 - 18, other * 128, long, 36, 28, clear)
		end
		box(-long / 2 - 6, 70 + side * r - thick / 2, 0, 12, thick, 150, rim)
		box(-long / 2 - 6, 70 - 75, side * r, 12, 150, thick, rim)
	end
	box(long / 2, 70 - 140, 0, 30, 280, 190, rim)
	box(long / 2, 70 - 95, 0, 30, 190, 280, rim)
	-- Ice, and a slice of lemon.
	local ice = paint(206, 236, 252, { material = GLASS, clear = 0.3 })
	box(-420, -6, 60, 70, 70, 70, ice)
	box(-520, -10, -90, 60, 60, 60, ice)
	local peel, flesh = paint(250, 210, 60), paint(255, 240, 160)
	box(-360, 0, -190, 130, 10, 60, peel)
	box(-360, 0, -190, 100, 10, 100, peel)
	box(-360, 2, -190, 108, 10, 44, flesh)
	box(-360, 2, -190, 80, 10, 80, flesh)
	box(-360, 4, -190, 90, 9, 5, peel)
	box(-360, 4, -190, 5, 9, 66, peel)
end

-- Fronts face the town.
local TURN = { Lawn = 1, Hedge = 0, Sandpit = 2, Rockery = 1, Bathtub = 0, Cellar = 3, Attic = 0, Icebox = 1, Chandelier = 0, Stove = 2 }

local function push(into: { any }, x: number, y: number, z: number, sx: number, sy: number, sz: number, p: Paint)
	table.insert(into, {
		x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, color = p.color,
		material = if p.material ~= PLASTIC then p.material else nil, clear = p.clear, light = p.light, soft = p.soft,
	})
end

Landmarks.Count = #Regions.List + 1

-- The boxes for one room's landmark and fittings, or the glass for the last
-- number.
function Landmarks.Draw(map: WorldMap.Map, index: number, breathe: (() -> ())?): { any }
	local into: { any } = {}
	local room = Regions.List[index]
	if not room then
		theGlass(function(x, y, z, sx, sy, sz, p)
			push(into, GLASS_AT.X + x, y + sy / 2, GLASS_AT.Z + z, sx, sy, sz, p)
		end)
		return into
	end
	local pad = WorldMap.PadOf(map, index, "landmark") :: WorldMap.Pad
	local base = if index == 5 then 0 else WorldMap.LevelTop(pad.level)
	local turn = TURN[room.id]
	Make[room.id](function(grid, at)
		local off = at or V3(0, 0, 0)
		for _, b in grid:Boxes() do
			local x, z, sx, sz = b.center.X + off.X, b.center.Z + off.Z, b.size.X, b.size.Z
			if turn == 1 then
				x, z, sx, sz = z, -x, sz, sx
			elseif turn == 2 then
				x, z = -x, -z
			elseif turn == 3 then
				x, z, sx, sz = -z, x, sz, sx
			end
			push(into, pad.x + x, base + b.center.Y + off.Y + grid.size / 2, pad.z + z, sx, b.size.Y, sz, b.paint :: any)
		end
		if breathe then
			breathe()
		end
	end)
	local fit = Fit[room.id]
	if fit then
		fit(function(x, y, z, sx, sy, sz, p)
			push(into, room.x + x, y + sy / 2, room.z + z, sx, sy, sz, p)
		end)
	end
	return into
end

return Landmarks
