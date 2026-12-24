-- Giant household and garden things, built from a few boxes each. Every
-- function gets `add(x, y, z, width, height, depth, color, options)`, with x
-- and z the middle of the box and y its underside, measured from where the
-- prop stands. `far` is true when it only needs to look right from a way off.
local PropArt = {}

local RGB, HSV = Color3.fromRGB, Color3.fromHSV
local NEON, GLASS = Enum.Material.Neon, Enum.Material.Glass
local SOFT = { soft = true }
local GLOW = { material = NEON, soft = true }
local function clear(amount: number)
	return { clear = amount, material = GLASS }
end

local WHITE, INK = RGB(250, 249, 244), RGB(44, 40, 52)
local WOOD, WOOD_DARK, STRAW = RGB(196, 150, 102), RGB(146, 102, 66), RGB(228, 194, 132)
local LEAF, LEAF_DARK = RGB(96, 176, 78), RGB(66, 142, 64)
local FLAME, FLAME_CORE = RGB(255, 140, 50), RGB(255, 226, 120)

type Add = (number, number, number, number, number, number, Color3, any?) -> ()
type Art = (Add, any, boolean) -> ()

local function dark(color: Color3, by: number?): Color3
	return color:Lerp(RGB(28, 26, 48), by or 0.16)
end
local function pale(color: Color3, by: number?): Color3
	return color:Lerp(WHITE, by or 0.25)
end

-- A ball, as well as squares can manage.
local function ball(add: Add, x: number, y: number, z: number, size: number, color: Color3, options: any?)
	local a, b = size * 0.62, size
	add(x, y, z, a, size, a, color, options)
	add(x, y + size * 0.19, z, b, a, a, color, options)
	add(x, y + size * 0.19, z, a, a, b, color, options)
end

local function flame(add: Add, x: number, y: number, z: number, size: number)
	add(x, y, z, size, size * 1.3, size, FLAME, GLOW)
	add(x, y + size * 1.3, z, size * 0.5, size * 0.9, size * 0.5, FLAME_CORE, GLOW)
end

local Art: { [string]: Art } = {}

----------------------------------------------------------------------
-- The Lawn
----------------------------------------------------------------------
function Art.grass(add, rng, far)
	local green = HSV(rng:Range(0.26, 0.31), 0.62, rng:Range(0.66, 0.82))
	for i = 1, if far then 2 else rng:Int(3, 5) do
		local x, z = rng:Range(-5, 5), rng:Range(-5, 5)
		local tall, lean = rng:Range(14, 30), if rng:Chance(0.5) then 1.3 else -1.3
		add(x, -2, z, 2.4, tall * 0.62 + 2, 1.4, dark(green, 0.1 * (i % 2)))
		add(x + lean, tall * 0.62, z, 1.8, tall * 0.38, 1.2, pale(green, 0.14), SOFT)
	end
end

function Art.daisy(add, rng, far)
	local tall = rng:Range(16, 30)
	add(0, -2, 0, 1.6, tall + 2, 1.6, LEAF_DARK)
	if not far then
		add(2.4, tall * 0.3, 0, 4, 0.8, 2, LEAF, SOFT)
		add(-2.4, tall * 0.45, 0, 4, 0.8, 2, LEAF, SOFT)
	end
	local petal = if rng:Chance(0.75) then WHITE else RGB(255, 206, 222)
	add(0, tall, 0, 13, 1.4, 4, petal)
	add(0, tall, 0, 4, 1.4, 13, petal)
	add(0, tall + 0.1, 0, 9, 1.4, 9, petal)
	add(0, tall + 0.6, 0, 4.4, 2, 4.4, RGB(255, 204, 62))
end

function Art.dandelion(add, rng, _far)
	local tall = rng:Range(18, 32)
	add(0, -2, 0, 1.5, tall + 2, 1.5, RGB(150, 186, 110))
	if rng:Chance(0.5) then
		ball(add, 0, tall - 2, 0, 11, RGB(244, 246, 250), { soft = true, clear = 0.25 })
		add(0, tall + 1.5, 0, 3, 3, 3, RGB(170, 150, 110), SOFT)
	else
		add(0, tall - 1, 0, 10, 3, 10, RGB(255, 200, 40))
		add(0, tall + 2, 0, 6.5, 2, 6.5, RGB(255, 222, 92))
	end
end

function Art.clover(add, rng, _far)
	local tall = rng:Range(5, 10)
	local leaves = if rng:Chance(0.04) then 4 else 3
	add(0, -1, 0, 1, tall + 1, 1, LEAF_DARK)
	for i = 1, leaves do
		local angle = i / leaves * math.pi * 2
		local x, z = math.cos(angle) * 4, math.sin(angle) * 4
		add(x, tall + i * 0.06, z, 6, 0.9, 6, LEAF, SOFT)
		add(x, tall + 0.7, z, 3, 0.5, 3, pale(LEAF, 0.35), SOFT)
	end
end

function Art.toadstool(add, rng, _far)
	local tall = rng:Int(8, 22)
	local cap = HSV(rng:Range(0.95, 1.06) % 1, 0.72, 0.86)
	local wide, thick = tall * 1.15, tall * 0.26
	add(0, -2, 0, tall * 0.3, tall + 2, tall * 0.3, RGB(240, 230, 210))
	add(0, tall, 0, wide, thick, wide, cap)
	add(0, tall + thick, 0, wide * 0.6, thick * 0.8, wide * 0.6, cap)
	for _, side in { -1, 1 } do
		add(side * wide * 0.36, tall + thick, side * wide * 0.2, wide * 0.15, 0.8, wide * 0.15, WHITE, SOFT)
		add(-side * wide * 0.18, tall + thick * 1.8, side * wide * 0.1, wide * 0.13, 0.8, wide * 0.13, WHITE, SOFT)
	end
end

function Art.leaf(add, rng, _far)
	local color = rng:Pick({ RGB(214, 122, 52), RGB(190, 82, 48), RGB(226, 168, 62), RGB(150, 110, 60) })
	for i = -2, 2 do
		add(i * 4, 0.2 + (2 - math.abs(i)) * 0.15, 0, 4, 1, 14 - math.abs(i) * 4.4, if i % 2 == 0 then color else pale(color, 0.1))
	end
	add(-1, 1.2, 0, 24, 0.7, 1, dark(color, 0.35))
end

function Art.pebble(add, rng, _far)
	local size, color = rng:Range(5, 13), RGB(168, 164, 168):Lerp(RGB(150, 132, 120), rng:Next())
	add(0, -1, 0, size + 2, size * 0.55, size, color)
	add(rng:Range(-1, 1), size * 0.55 - 1, 0, size * 0.7, size * 0.32, size * 0.7, pale(color, 0.12))
end

function Art.croquet(add, _rng, _far)
	for _, side in { -1, 1 } do
		add(side * 17, -4, 0, 3.4, 48, 3.4, WHITE)
	end
	add(0, 44, 0, 37.4, 3.4, 3.4, WHITE)
	add(0, 47.4, 0, 14, 2, 3.4, RGB(214, 62, 58))
end

function Art.golfball(add, rng, _far)
	local size = 14
	ball(add, 0, -1, 0, size, WHITE)
	for i = 1, 5 do
		add(rng:Range(-3, 3), 3 + i * 1.6, -size / 2, 1.6, 1.4, 0.4, RGB(206, 208, 216), SOFT)
	end
end

----------------------------------------------------------------------
-- The Hedge
----------------------------------------------------------------------
function Art.rose(add, rng, far)
	local tall, red = rng:Range(12, 24), rng:Pick({ RGB(214, 48, 72), RGB(244, 130, 158), RGB(250, 214, 110), WHITE })
	add(0, -2, 0, 1.5, tall + 2, 1.5, LEAF_DARK)
	if not far then
		for i = 1, 3 do
			local side = if i % 2 == 0 then 1 else -1
			add(side * 2.6, tall * 0.2 * i, 0, 4, 0.9, 2.6, LEAF, SOFT)
		end
	end
	add(0, tall, 0, 7.5, 3.4, 7.5, red)
	add(0, tall + 2.4, 0, 5, 3, 5, dark(red, 0.1))
	add(0.6, tall + 4.6, 0.6, 2.4, 1.8, 2.4, pale(red, 0.2))
end

function Art.snail(add, rng, _far)
	local shell = rng:Pick({ RGB(196, 140, 92), RGB(222, 190, 120), RGB(160, 110, 130) })
	add(0, 0, 0, 7, 3.4, 20, RGB(206, 186, 156))
	add(0, 2.6, -9, 5, 5, 4, RGB(206, 186, 156))
	for _, side in { -1, 1 } do
		add(side * 1.6, 7.6, -10, 0.9, 4, 0.9, RGB(206, 186, 156), SOFT)
		add(side * 1.6, 11.6, -10, 1.6, 1.6, 1.6, INK, SOFT)
	end
	add(0, 3, 2, 9, 13, 13, shell)
	add(0, 5.5, 2, 10, 8, 8, pale(shell, 0.25))
	add(0, 7.6, 2, 11, 3.6, 3.6, dark(shell, 0.2))
end

function Art.leafpile(add, rng, _far)
	for i = 1, 6 do
		local color = rng:Pick({ RGB(214, 122, 52), RGB(190, 82, 48), RGB(226, 168, 62) })
		add(rng:Range(-5, 5), (i - 1) * 1.1, rng:Range(-5, 5), 13 - i * 1.4, 1.8, 12 - i * 1.3, color, SOFT)
	end
end

function Art.flowerpot(add, rng, _far)
	local clay = RGB(204, 112, 76)
	if rng:Chance(0.4) then -- knocked over
		add(0, 0, 0, 11, 11, 13, clay)
		add(0, -0.4, -7.5, 13.5, 13.5, 4, pale(clay, 0.12))
		add(0, 0.6, -12, 12, 2, 7, RGB(104, 74, 54))
		return
	end
	add(0, -1, 0, 10, 6, 10, clay)
	add(0, 5, 0, 12, 6, 12, clay)
	add(0, 11, 0, 14.5, 3.4, 14.5, pale(clay, 0.12))
	add(0, 13.6, 0, 11, 1.2, 11, RGB(104, 74, 54))
	for i = 1, 3 do
		local x = (i - 2) * 3.4
		add(x, 14, (i % 2) * 2, 1.2, 8 + i * 2, 1.2, LEAF_DARK, SOFT)
		add(x, 22 + i * 2, (i % 2) * 2, 5, 3.4, 5, rng:Pick({ RGB(238, 92, 110), RGB(250, 206, 80), RGB(172, 128, 232) }), SOFT)
	end
end

function Art.ladybird(add, _rng, _far)
	local red = RGB(222, 58, 48)
	add(0, 1, 1, 12, 5, 13, red)
	add(0, 5, 1, 9, 3, 10, red)
	add(0, 1.4, 1, 1, 7, 13.4, INK)
	add(0, 1, -7, 7, 4.4, 4, INK)
	for _, side in { -1, 1 } do
		add(side * 3.4, 7.3, 3, 2.4, 1, 2.6, INK, SOFT)
		add(side * 5.2, 3.6, -1.4, 2, 2.6, 2.6, INK, SOFT)
		add(side * 2, 3.4, -9, 1.4, 1.4, 1, WHITE, SOFT)
		add(side * 6, 0, -2, 2, 1.4, 1, INK, SOFT)
		add(side * 6, 0, 4, 2, 1.4, 1, INK, SOFT)
	end
end

function Art.topiary(add, rng, _far)
	local green = RGB(70, 146, 70)
	local kind = rng:Int(1, 3)
	add(0, -2, 0, 3, 12, 3, WOOD_DARK)
	if kind == 1 then
		ball(add, 0, 9, 0, 17, green)
		ball(add, 0, 25, 0, 11, pale(green, 0.1))
	elseif kind == 2 then
		for i = 0, 4 do
			add(0, 8 + i * 5, 0, 18 - i * 3.6, 5, 18 - i * 3.6, if i % 2 == 0 then green else pale(green, 0.1))
		end
	else -- a hen, more or less
		add(0, 9, 1, 11, 11, 17, green)
		add(0, 16, -6, 7, 11, 7, pale(green, 0.08))
		add(0, 21, -10.5, 3, 2.6, 3, RGB(250, 190, 70))
		add(0, 27, -6, 2, 3, 5, RGB(214, 62, 58))
		add(0, 17, 9, 7, 9, 4, green)
	end
end

function Art.plantlabel(add, rng, _far)
	add(0, -4, 0, 6, 26, 1.2, WHITE)
	add(0, 19, 0, 11, 14, 1.2, WHITE)
	add(0, 26, -0.7, 7, 4.4, 0.4, rng:Pick({ RGB(214, 62, 58), RGB(250, 200, 70), RGB(172, 128, 232) }), SOFT)
	for i = 0, 1 do
		add(-0.6, 21 + i * 2.2, -0.7, 7.6 - i * 2, 0.9, 0.4, INK, SOFT)
	end
end

----------------------------------------------------------------------
-- The Sandpit
----------------------------------------------------------------------
local SAND, SAND_DARK = RGB(236, 204, 136), RGB(214, 178, 110)
function Art.castle(add, rng, far)
	local half, tall = rng:Range(9, 13), rng:Range(8, 12)
	add(0, -2, 0, half * 2, tall, half * 2, SAND)
	add(0, tall - 2, 0, half * 0.9, tall * 0.9, half * 0.9, SAND)
	for i = 0, 3 do
		local x, z = (i % 2 * 2 - 1) * half, (i // 2 * 2 - 1) * half
		add(x, -2, z, 7.5, tall + 7, 7.5, SAND)
		if not far then
			add(x, tall + 5, z, 9, 1.6, 9, SAND_DARK)
			for _, side in { -1, 1 } do
				add(x + side * 3.4, tall + 6.6, z, 1.8, 2, 6, SAND_DARK, SOFT)
			end
		end
	end
	add(0, tall * 1.9 - 3, 0, half * 1.1, 1.6, half * 1.1, SAND_DARK)
	add(0, tall * 1.9 - 2, 0, 0.9, 12, 0.9, WOOD, SOFT)
	add(3.4, tall * 1.9 + 5, 0, 6, 4, 0.6, rng:Pick({ RGB(214, 62, 58), RGB(70, 130, 210), RGB(90, 180, 90) }), SOFT)
	add(0, -1, -half - 0.3, 5, tall * 0.6, 1, dark(SAND_DARK, 0.3), SOFT)
end

function Art.shell(add, rng, _far)
	local color = rng:Pick({ RGB(250, 208, 196), RGB(246, 226, 188), RGB(224, 190, 220) })
	for i = -2, 2 do
		local tall = 15 - math.abs(i) * 3
		add(i * 3.6, -1, 0, 3.4, tall, 5 - math.abs(i), if i % 2 == 0 then color else dark(color, 0.1))
	end
	add(0, -1, 1, 7, 3, 6, dark(color, 0.18))
end

function Art.lollystick(add, rng, _far)
	local tall = rng:Range(26, 44)
	add(0, -4, 0, 6, tall + 4, 1.8, STRAW)
	add(0, tall, 0, 4, 1.6, 1.8, STRAW)
	add(0, tall * 0.55, 0, 6.1, tall * 0.42, 1.9, STRAW:Lerp(rng:Pick({ RGB(230, 80, 90), RGB(255, 150, 60), RGB(120, 200, 90) }), 0.5))
end

function Art.marble(add, rng, _far)
	local size, tint = rng:Range(10, 18), HSV(rng:Next(), 0.55, 0.95)
	ball(add, 0, -1, 0, size, pale(tint, 0.45), clear(0.35))
	add(0, size * 0.2, 0, size * 0.18, size * 0.56, size * 0.66, tint, GLOW)
	add(0, size * 0.36, 0, size * 0.5, size * 0.2, size * 0.24, dark(tint, 0.3), GLOW)
end

function Art.flag(add, rng, _far)
	local tall = rng:Range(24, 38)
	add(0, -3, 0, 1.1, tall + 3, 1.1, STRAW)
	local color = rng:Pick({ RGB(214, 62, 58), RGB(70, 130, 210), RGB(250, 200, 70), RGB(90, 180, 110) })
	add(6.4, tall - 10, 0, 12, 9, 0.7, color, SOFT)
	add(6.4, tall - 7, 0, 12.1, 3, 0.8, WHITE, SOFT)
end

function Art.digger(add, _rng, _far)
	local yellow = RGB(250, 196, 50)
	add(0, 5, 0, 14, 6, 26, yellow)
	add(0, 11, 5, 12, 11, 11, yellow)
	add(0, 13, 5, 12.4, 6, 7, RGB(150, 206, 232))
	add(0, 9, -17, 4, 4, 12, dark(yellow, 0.25))
	add(0, 2, -25, 14, 8, 7, RGB(150, 154, 166))
	for _, side in { -1, 1 } do
		for _, z in { -8, 8 } do
			add(side * 8, 0, z, 4, 9, 9, INK)
			add(side * 10.1, 2.6, z, 0.6, 3.6, 3.6, RGB(220, 222, 230), SOFT)
		end
	end
end

function Art.mould(add, rng, _far)
	local color = rng:Pick({ RGB(232, 74, 84), RGB(66, 150, 226), RGB(120, 200, 80) })
	add(0, -1, 0, 8, 6, 22, color)
	add(0, -1, 0, 22, 6, 8, color)
	add(0, -1, 0, 14, 6, 14, color)
	add(0, 5, 0, 10, 2, 10, pale(color, 0.2))
end

----------------------------------------------------------------------
-- The Rockery
----------------------------------------------------------------------
function Art.boulder(add, rng, _far)
	local size, color = rng:Range(10, 26), RGB(156, 152, 160):Lerp(RGB(178, 164, 150), rng:Next())
	add(0, -3, 0, size + 4, size * 0.6 + 3, size, color)
	add(rng:Range(-2, 2), size * 0.6, rng:Range(-1, 1), size * 0.7, size * 0.34, size * 0.7, pale(color, 0.1))
	add(size * 0.5, -3, size * 0.4, size * 0.6, size * 0.34 + 3, size * 0.6, dark(color, 0.12))
	if rng:Chance(0.4) then
		add(0, size * 0.94, 0, size * 0.5, 1.2, size * 0.5, RGB(124, 154, 88), SOFT)
	end
end

function Art.slate(add, rng, _far)
	local y = -1
	for i = 1, rng:Int(3, 6) do
		local thick = rng:Range(2, 4)
		add(rng:Range(-2, 2), y, rng:Range(-2, 2), 22 - i * 2.4, thick, 18 - i * 2, RGB(104, 112, 130):Lerp(RGB(140, 146, 160), rng:Next()))
		y += thick
	end
end

function Art.cushion(add, rng, _far)
	local color = rng:Pick({ RGB(236, 140, 190), RGB(176, 130, 226), RGB(250, 220, 120), RGB(240, 240, 246) })
	add(0, -1, 0, 15, 5, 15, LEAF_DARK)
	add(0, 3.6, 0, 11, 3, 11, LEAF)
	for _ = 1, 6 do
		add(rng:Range(-5, 5), 6 + rng:Range(-1.6, 0.4), rng:Range(-5, 5), 2.4, 1.6, 2.4, color, SOFT)
	end
end

function Art.fern(add, rng, far)
	local green = HSV(rng:Range(0.29, 0.36), 0.6, 0.62)
	for i = 0, if far then 1 else 3 do
		local dx, dz = (i == 0 and 1 or i == 1 and -1 or 0), (i == 2 and 1 or i == 3 and -1 or 0)
		add(dx * 2.6, 0, dz * 2.6, 3, 9, 3, green, SOFT)
		add(dx * 6, 8, dz * 6, 3 + math.abs(dx) * 6, 1.4, 3 + math.abs(dz) * 6, pale(green, 0.1), SOFT)
		add(dx * 11, 5.4, dz * 11, 2.4 + math.abs(dx) * 3, 1.3, 2.4 + math.abs(dz) * 3, pale(green, 0.2), SOFT)
	end
end

function Art.heather(add, rng, _far)
	for _ = 1, 6 do
		local x, z, tall = rng:Range(-5, 5), rng:Range(-5, 5), rng:Range(6, 13)
		add(x, -1, z, 1.4, tall * 0.5 + 1, 1.4, LEAF_DARK, SOFT)
		add(x, tall * 0.5, z, 2.2, tall * 0.5, 2.2, rng:Pick({ RGB(178, 96, 190), RGB(206, 132, 210), RGB(150, 84, 170) }), SOFT)
	end
end

function Art.gardenlamp(add, _rng, _far)
	add(0, -3, 0, 2, 20, 2, INK)
	add(0, 17, 0, 9, 1.6, 9, INK)
	add(0, 18.6, 0, 6, 7, 6, RGB(255, 226, 150), { material = NEON, light = RGB(255, 214, 140) })
	add(0, 25.6, 0, 10, 2, 10, INK)
	add(0, 27.6, 0, 5, 1.6, 5, RGB(70, 90, 150))
end

----------------------------------------------------------------------
-- The Bathtub. Some of these stand on the bottom, so they start low.
----------------------------------------------------------------------
function Art.bubbles(add, rng, _far)
	local y = 0
	for i = 1, rng:Int(3, 6) do
		local size = rng:Range(5, 13) - i * 0.6
		add(rng:Range(-7, 7), y, rng:Range(-7, 7), size, size, size, RGB(236, 246, 255):Lerp(HSV(rng:Next(), 0.3, 1), 0.3), { clear = 0.45, soft = true, material = GLASS })
		y += size * 0.45
	end
end

function Art.toothbrush(add, rng, _far)
	local color, tall = rng:Pick({ RGB(70, 170, 220), RGB(240, 110, 150), RGB(110, 200, 110), RGB(250, 190, 60) }), rng:Range(66, 92)
	add(0, -10, 0, 7, tall * 0.72 + 10, 5, color)
	add(0, tall * 0.72, 0, 4, tall * 0.1, 3.4, pale(color, 0.3))
	add(0, tall * 0.8, 0, 8, 20, 5, WHITE)
	for i = 0, 2 do
		add(0, tall * 0.8 + 1 + i * 6, -5.4, 7, 5, 6, if i == 1 then color else RGB(226, 240, 250), SOFT)
	end
end

function Art.shampoo(add, rng, _far)
	local color = rng:Pick({ RGB(150, 210, 120), RGB(240, 150, 180), RGB(120, 170, 230), RGB(250, 206, 110) })
	add(0, -10, 0, 22, 44, 14, color)
	add(0, 34, 0, 15, 3, 10, color)
	add(0, 37, 0, 9, 8, 9, WHITE)
	add(0, 8, 0, 16, 16, 14.6, WHITE)
	add(0, 13, 0, 10, 3, 15, dark(color, 0.25), SOFT)
end

function Art.cottonbud(add, rng, _far)
	local tint = rng:Pick({ RGB(250, 180, 200), RGB(170, 210, 246), WHITE })
	add(0, 0.4, 0, 2, 2, 38, tint)
	for _, side in { -1, 1 } do
		add(0, -0.6, side * 20, 4.4, 4.4, 8, WHITE)
	end
end

function Art.paperboat(add, _rng, _far)
	add(0, -2, 0, 9, 5, 24, RGB(246, 244, 236))
	add(0, 2, 0, 12, 4, 32, WHITE)
	add(0, 6, -13, 9, 4, 8, WHITE)
	add(0, 6, 13, 9, 4, 8, WHITE)
	add(0, 5, 0, 1.4, 12, 14, RGB(238, 236, 228))
	add(0, 16, 0, 1.4, 6, 7, WHITE)
	add(0, 2.6, 0, 12.2, 1, 32.2, RGB(120, 170, 220), SOFT)
end

----------------------------------------------------------------------
-- The Cellar
----------------------------------------------------------------------
function Art.winebottle(add, rng, _far)
	local glass = rng:Pick({ RGB(54, 104, 66), RGB(86, 58, 44), RGB(52, 70, 104) })
	if rng:Chance(0.3) then
		add(0, 0, 0, 12, 12, 32, glass)
		add(0, 2.6, -20, 7, 7, 8, glass)
		add(0, 3.6, -28, 5, 5, 9, dark(glass, 0.2))
		add(0, 0.6, 3, 12.6, 11, 14, RGB(236, 226, 200))
		return
	end
	add(0, -1, 0, 12, 31, 12, glass)
	add(0, 30, 0, 8, 5, 8, glass)
	add(0, 35, 0, 4.6, 12, 4.6, dark(glass, 0.15))
	add(0, 47, 0, 3.6, 3, 3.6, WOOD)
	add(0, 8, 0, 12.6, 14, 12.6, RGB(236, 226, 200))
	add(0, 14, -6.4, 7, 4, 0.4, RGB(150, 60, 60), SOFT)
end

function Art.jamjar(add, rng, _far)
	local jam = rng:Pick({ RGB(255, 96, 90), RGB(255, 176, 60), RGB(150, 230, 120), RGB(190, 130, 255), RGB(110, 210, 255) })
	add(0, 0, 0, 13, 12, 13, jam, { material = NEON, light = jam })
	add(0, -0.4, 0, 15, 18, 15, RGB(226, 238, 246), clear(0.62))
	add(0, 17.6, 0, 16, 3.4, 16, RGB(214, 62, 58))
	add(0, 18, 0, 5, 3.3, 16.2, WHITE)
	add(0, 18, 0, 16.2, 3.3, 5, WHITE)
end

function Art.candle(add, rng, _far)
	local tall = rng:Range(7, 18)
	add(0, 0, 0, 14, 1.8, 14, RGB(172, 176, 188))
	add(0, 1.8, 0, 6.4, tall, 6.4, RGB(246, 236, 208))
	add(2.6, 1.8, 2.6, 2.6, tall * 0.6, 2.6, RGB(238, 226, 192), SOFT)
	add(0, tall + 1.8, 0, 0.8, 1.6, 0.8, INK, SOFT)
	add(0, tall + 3, 0, 2.6, 4, 2.6, FLAME, { material = NEON, soft = true, light = RGB(255, 180, 90) })
	add(0, tall + 7, 0, 1.3, 2.4, 1.3, FLAME_CORE, GLOW)
end

function Art.barrel(add, _rng, _far)
	add(0, -1, 0, 20, 33, 20, WOOD_DARK)
	add(0, 5, 0, 24, 21, 24, WOOD_DARK:Lerp(WOOD, 0.35))
	add(0, 3, 0, 23, 2, 23, RGB(110, 112, 124))
	add(0, 26, 0, 23, 2, 23, RGB(110, 112, 124))
	add(0, 14, 0, 25, 2, 25, RGB(110, 112, 124))
	add(0, 9, -13, 3, 3, 3, RGB(214, 170, 82))
end

function Art.glowcap(add, rng, _far)
	local blue = rng:Pick({ RGB(110, 210, 255), RGB(140, 255, 210), RGB(200, 150, 255) })
	for i = 1, 3 do
		local x, z, tall = rng:Range(-6, 6), rng:Range(-6, 6), rng:Range(5, 15)
		add(x, -1, z, 1.8, tall + 1, 1.8, RGB(214, 224, 236), SOFT)
		add(x, tall, z, 7, 2.2, 7, blue, { material = NEON, soft = true, light = if i == 1 then blue else nil })
		add(x, tall + 2.2, z, 4, 1.4, 4, pale(blue, 0.4), GLOW)
	end
end

function Art.coal(add, rng, _far)
	for _ = 1, 3 do
		local size = rng:Range(5, 12)
		add(rng:Range(-6, 6), -1, rng:Range(-6, 6), size, size * 0.8, size * 0.9, RGB(44, 40, 52):Lerp(RGB(70, 66, 84), rng:Next()))
	end
end

function Art.potato(add, rng, _far)
	local skin = RGB(190, 150, 100)
	add(0, -1, 0, 17, 10, 12, skin)
	add(0, 1, 0, 21, 6, 9, skin)
	add(0, 9, 0, 11, 2, 8, pale(skin, 0.1))
	for _ = 1, 4 do
		local x, z = rng:Range(-6, 6), rng:Range(-4, 4)
		add(x, 9, z, 1.2, rng:Range(3, 8), 1.2, RGB(222, 236, 180), SOFT)
	end
end

----------------------------------------------------------------------
-- The Attic
----------------------------------------------------------------------
function Art.cardbox(add, rng, _far)
	local card, wide, tall = RGB(200, 158, 108), rng:Range(18, 30), rng:Range(14, 26)
	add(0, 0, 0, wide, tall, wide * 0.8, card)
	add(0, 0.2, 0, wide * 0.18, tall, wide * 0.8 + 0.4, RGB(226, 200, 150))
	if rng:Chance(0.5) then
		for _, side in { -1, 1 } do
			add(side * (wide / 2 + 3.4), tall - 1, 0, 7.4, 1, wide * 0.8, dark(card, 0.1), SOFT)
		end
		add(0, tall - 0.6, 0, wide - 2, 0.8, wide * 0.8 - 2, dark(card, 0.45), SOFT)
	end
end

function Art.trunk(add, rng, _far)
	local hide = rng:Pick({ RGB(120, 70, 50), RGB(60, 84, 104), RGB(92, 104, 70) })
	local brass = RGB(222, 178, 88)
	add(0, 0, 0, 38, 15, 22, hide)
	add(0, 15.4, 0, 38, 6, 22, dark(hide, 0.12))
	add(0, 14.6, 0, 38.6, 1.2, 22.6, brass)
	for _, side in { -1, 1 } do
		add(side * 11, 0, 0, 3, 21.8, 22.8, WOOD)
		add(side * 18, 0, 0, 2.6, 3, 22.8, brass)
	end
	add(0, 11, -11.4, 5, 6, 1, brass)
end

function Art.books(add, rng, _far)
	local y = 0
	for _ = 1, rng:Int(3, 6) do
		local thick, wide = rng:Range(3, 6), rng:Range(17, 24)
		local cover = HSV(rng:Next(), rng:Range(0.35, 0.65), rng:Range(0.45, 0.8))
		local x = rng:Range(-2, 2)
		add(x, y, 0, wide, 0.9, wide * 0.72, cover)
		add(x + 0.6, y + 0.9, 0, wide - 1.6, thick - 1.8, wide * 0.72 - 1.4, RGB(244, 234, 210))
		add(x, y + thick - 0.9, 0, wide, 0.9, wide * 0.72, cover)
		add(x - wide / 2 + 0.4, y, 0, 0.9, thick, wide * 0.72, cover)
		y += thick
	end
end

function Art.reel(add, rng, _far)
	local thread = HSV(rng:Next(), 0.6, 0.85)
	add(0, 0, 0, 15, 3, 15, STRAW)
	add(0, 3, 0, 11.5, 13, 11.5, thread)
	add(0, 6, 0, 12, 1, 12, dark(thread, 0.16))
	add(0, 11, 0, 12, 1, 12, dark(thread, 0.16))
	add(0, 16, 0, 15, 3, 15, STRAW)
	add(0, 18.6, 0, 4, 0.8, 4, INK)
end

function Art.button(add, rng, _far)
	local color = HSV(rng:Next(), 0.5, 0.9)
	add(0, 0, 0, 14, 2.6, 20, color)
	add(0, 0, 0, 20, 2.6, 14, color)
	add(0, 2, 0, 11, 1.4, 11, pale(color, 0.2))
	for i = 0, 3 do
		add((i % 2 * 2 - 1) * 2.4, 2.8, (i // 2 * 2 - 1) * 2.4, 2, 0.9, 2, INK, SOFT)
	end
end

function Art.pins(add, rng, _far)
	for _ = 1, rng:Int(2, 4) do
		local x, z, tall = rng:Range(-8, 8), rng:Range(-8, 8), rng:Range(14, 26)
		add(x, -1, z, 0.9, tall + 1, 0.9, RGB(200, 204, 214))
		add(x, tall, z, 4.4, 4.4, 4.4, HSV(rng:Next(), 0.7, 0.95))
	end
end

function Art.lampshade(add, _rng, _far)
	add(0, 0, 0, 13, 2.4, 13, RGB(150, 104, 60))
	add(0, 2.4, 0, 3, 21, 3, RGB(222, 178, 88))
	add(0, 22, 0, 24, 6, 24, RGB(255, 214, 150), { material = NEON, light = RGB(255, 200, 130) })
	add(0, 28, 0, 19, 6, 19, RGB(250, 200, 134))
	add(0, 34, 0, 14, 5, 14, RGB(240, 186, 120))
end

function Art.portrait(add, rng, _far)
	local gold, back = RGB(214, 170, 82), HSV(rng:Next(), 0.3, 0.5)
	local skin = HSV(rng:Range(0.02, 0.1), rng:Range(0.2, 0.55), rng:Range(0.5, 0.95))
	add(0, 0, 0, 34, 44, 3, gold)
	add(0, 4, -0.5, 26, 36, 3, back)
	add(0, 4, -0.8, 18, 13, 3, HSV(rng:Next(), 0.4, 0.4), SOFT)
	add(0, 15, -1, 10, 12, 3, skin, SOFT)
	add(0, 25, -1.2, 13, 5, 3, HSV(rng:Range(0, 0.12), 0.5, rng:Range(0.15, 0.6)), SOFT)
	for _, side in { -1, 1 } do
		add(side * 2.4, 20, -1.3, 1.6, 1.6, 3, INK, SOFT)
	end
	add(0, 16.6, -1.3, 4, 1, 3, dark(skin, 0.4), SOFT)
	add(0, 0, 5, 3, 26, 9, WOOD_DARK) -- the prop holding it up
end

function Art.toyblocks(add, rng, _far)
	local colors = { RGB(232, 84, 84), RGB(80, 150, 226), RGB(250, 200, 70), RGB(110, 190, 100) }
	for i, at in { { -7, 0 }, { 7, 0 }, { 0, 13 } } do
		add(at[1], at[2], 0, 13, 13, 13, WHITE)
		add(at[1], at[2] + 2.6, 0, 8, 8, 13.4, colors[(i + rng:Int(0, 3)) % 4 + 1])
		add(at[1], at[2] + 2.6, 0, 13.4, 8, 8, colors[(i + 1) % 4 + 1])
	end
end

function Art.fluff(add, rng, _far)
	local grey = RGB(176, 170, 172)
	for _ = 1, 4 do
		local size = rng:Range(4, 9)
		add(rng:Range(-4, 4), rng:Range(0, 3), rng:Range(-4, 4), size, size * 0.8, size, pale(grey, rng:Next() * 0.3), { soft = true, clear = 0.15 })
	end
end

----------------------------------------------------------------------
-- The Icebox
----------------------------------------------------------------------
function Art.lolly(add, rng, _far)
	local a = rng:Pick({ RGB(255, 96, 110), RGB(255, 160, 60), RGB(130, 214, 90), RGB(120, 190, 255), RGB(196, 130, 240) })
	local tall = rng:Range(20, 32)
	add(0, -3, 0, 4, 14, 2.4, STRAW)
	add(0, 10, 0, 14, tall * 0.55, 7, a)
	add(0, 10 + tall * 0.55, 0, 14, tall * 0.35, 7, pale(a, 0.35))
	add(0, 10 + tall * 0.9, 0, 10, tall * 0.1, 6, pale(a, 0.55))
	if rng:Chance(0.35) then
		add(5, 10 + tall * 0.7, 0, 5, tall * 0.31, 7.4, pale(a, 0.75), SOFT)
	end
end

function Art.cone(add, rng, far)
	local wafer = RGB(222, 168, 100)
	local scoop = rng:Pick({ RGB(255, 226, 180), RGB(250, 170, 190), RGB(150, 104, 80), RGB(186, 232, 190) })
	for i = 0, if far then 1 else 2 do
		local step = if far then 9 else 6
		add(0, -2 + i * step, 0, 5 + i * 3.4, step, 5 + i * 3.4, if i % 2 == 0 then wafer else dark(wafer, 0.1))
	end
	ball(add, 0, 15, 0, 17, scoop)
	add(0, 14.4, 0, 14, 3, 14, dark(scoop, 0.08))
	add(0, 32, 0, 4, 4, 4, RGB(214, 48, 72))
end

function Art.peas(add, rng, _far)
	for _ = 1, rng:Int(3, 7) do
		local size, green = rng:Range(4, 7), HSV(0.28, 0.6, rng:Range(0.6, 0.8))
		local x, z = rng:Range(-9, 9), rng:Range(-9, 9)
		add(x, 0, z, size, size * 0.8, size, green)
		add(x, size * 0.8, z, size * 0.6, size * 0.2, size * 0.6, pale(green, 0.3))
	end
end

function Art.icecube(add, rng, _far)
	local size = rng:Range(12, 22)
	add(0, -2, 0, size, size, size, RGB(190, 228, 250), clear(0.35))
	add(0, size * 0.2, 0, size * 0.5, size * 0.5, size * 0.5, RGB(236, 248, 255), { clear = 0.3, soft = true })
end

function Art.frost(add, rng, _far)
	for _ = 1, 4 do
		local tall, wide = rng:Range(8, 26), rng:Range(3, 6)
		add(rng:Range(-6, 6), -2, rng:Range(-6, 6), wide, tall + 2, wide, RGB(206, 234, 250):Lerp(WHITE, rng:Next()))
	end
end

function Art.fishfinger(add, rng, _far)
	for i = 0, rng:Int(0, 2) do
		local crumb = RGB(236, 154, 62):Lerp(RGB(222, 128, 50), i % 2)
		if i % 2 == 0 then
			add(0, i * 7, 0, 32, 7, 11, crumb)
			add(16.1, i * 7 + 1, 0, 0.6, 5, 9, WHITE, SOFT)
		else
			add(0, i * 7, 0, 11, 7, 32, crumb)
		end
	end
end

----------------------------------------------------------------------
-- The Chandelier
----------------------------------------------------------------------
function Art.waxcandle(add, rng, _far)
	local tall, brass = rng:Range(18, 30), RGB(222, 178, 88)
	add(0, 0, 0, 14, 2, 14, brass)
	add(0, 2, 0, 10, 4, 10, dark(brass, 0.12))
	add(0, 6, 0, 6, tall, 6, RGB(252, 246, 228))
	add(0, tall + 6, 0, 0.9, 1.6, 0.9, INK, SOFT)
	add(0, tall + 7.4, 0, 3, 5, 3, FLAME, { material = NEON, soft = true, light = RGB(255, 206, 130) })
	add(0, tall + 12.4, 0, 1.6, 3, 1.6, FLAME_CORE, GLOW)
end

-- Hangs under the brass, so it's drawn downwards.
function Art.drop(add, rng, _far)
	local tint = rng:Pick({ RGB(200, 236, 255), RGB(255, 214, 244), RGB(220, 214, 255), RGB(214, 255, 236) })
	local under = -16
	add(0, under - 10, 0, 1.4, 10, 1.4, RGB(222, 178, 88), SOFT)
	add(0, under - 16, 0, 5, 6, 5, tint, { material = NEON, soft = true })
	add(0, under - 30, 0, 9, 14, 9, tint, { material = GLASS, clear = 0.25, soft = true })
	add(0, under - 38, 0, 5.4, 8, 5.4, tint, { material = GLASS, clear = 0.25, soft = true })
	add(0, under - 44, 0, 2.4, 6, 2.4, tint, { material = NEON, soft = true })
end

function Art.finial(add, _rng, _far)
	local brass = RGB(222, 178, 88)
	add(0, 0, 0, 11, 4, 11, dark(brass, 0.15))
	add(0, 4, 0, 6, 5, 6, brass)
	ball(add, 0, 8, 0, 11, brass)
	add(0, 19, 0, 3, 7, 3, pale(brass, 0.3))
end

function Art.prism(add, rng, _far)
	for _ = 1, 3 do
		local tall, wide = rng:Range(8, 24), rng:Range(3.4, 6)
		local tint = HSV(rng:Range(0.45, 0.95), 0.22, 1)
		add(rng:Range(-5, 5), -1, rng:Range(-5, 5), wide, tall, wide, tint, { material = GLASS, clear = 0.2 })
	end
end

----------------------------------------------------------------------
-- The Stove
----------------------------------------------------------------------
function Art.match(add, rng, far)
	local tall, roll = rng:Range(26, 42), rng:Next()
	if roll < 0.28 then -- spent
		add(0, -2, 0, 3.6, tall * 0.5 + 2, 3.6, STRAW)
		add(0, tall * 0.5, 0, 3.2, tall * 0.4, 3.2, RGB(60, 52, 54))
		add(0, tall * 0.9, 0, 4.2, 4.6, 4.2, INK)
		return
	end
	add(0, -2, 0, 3.6, tall + 2, 3.6, STRAW)
	add(0, tall, 0, 5.6, 7, 5.6, RGB(206, 52, 46))
	if roll > 0.82 then
		flame(add, 0, tall + 4, 0, 6.6)
		if not far then
			add(0, tall + 5, 0, 1, 1, 1, FLAME, { material = NEON, soft = true, light = RGB(255, 150, 70) })
		end
	end
end

function Art.toastcrumb(add, rng, _far)
	for _ = 1, 4 do
		local size = rng:Range(4, 13)
		add(rng:Range(-8, 8), -1, rng:Range(-8, 8), size, size * 0.7, size * 0.85, RGB(196, 134, 72):Lerp(RGB(120, 74, 44), rng:Next()))
	end
end

function Art.peppercorn(add, rng, _far)
	ball(add, 0, -1, 0, rng:Range(7, 11), RGB(70, 56, 54))
end

function Art.salt(add, rng, _far)
	for _ = 1, 4 do
		local size = rng:Range(3, 7)
		add(rng:Range(-7, 7), 0, rng:Range(-7, 7), size, size, size, WHITE)
	end
end

function Art.chilli(add, _rng, _far)
	local red = RGB(222, 44, 40)
	add(0, 0, 0, 7, 6, 14, red)
	add(1.4, 0.6, 11, 5, 4.4, 9, red)
	add(3.4, 1, 17, 3, 3, 6, dark(red, 0.1))
	add(0, 1, -8.6, 5, 4, 4, LEAF_DARK)
	add(-0.6, 2, -13, 1.8, 1.8, 6, LEAF, SOFT)
end

function Art.eggshell(add, rng, _far)
	local shell = rng:Pick({ RGB(240, 206, 170), RGB(250, 244, 232) })
	add(0, -1, 0, 12, 4, 12, shell)
	for i = 0, 3 do
		local dx, dz = (i == 0 and 1 or i == 1 and -1 or 0), (i == 2 and 1 or i == 3 and -1 or 0)
		add(dx * 7, 1, dz * 7, 2 + math.abs(dz) * 11, 8 + (i % 2) * 3, 2 + math.abs(dx) * 11, shell)
	end
	add(0, 2.4, 0, 9, 2, 9, RGB(255, 190, 50))
end

function Art.macaroni(add, rng, _far)
	for _ = 1, 2 do
		local x, z = rng:Range(-6, 6), rng:Range(-6, 6)
		add(x, 0, z, 5, 5, 14, RGB(250, 212, 110))
		add(x + 4, 0, z + 8, 11, 5, 5, RGB(244, 202, 98))
	end
end

PropArt.Kinds = Art

type Drawn = {
	x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3,
	material: Enum.Material?, soft: boolean?, clear: number?, light: Color3?,
}

-- Draws one prop standing at (x, y, z), turned by quarter turns.
function PropArt.Draw(kind: string, rng: any, x: number, y: number, z: number, turn: number, far: boolean, into: { Drawn })
	Art[kind](function(bx, by, bz, sx, sy, sz, color, options)
		local px, pz, wide, deep = bx, bz, sx, sz
		if turn == 1 then
			px, pz, wide, deep = -bz, bx, sz, sx
		elseif turn == 2 then
			px, pz = -bx, -bz
		elseif turn == 3 then
			px, pz, wide, deep = bz, -bx, sz, sx
		end
		local o = options or SOFT
		table.insert(into, {
			x = x + px, y = y + by + sy / 2, z = z + pz, sx = wide, sy = sy, sz = deep, color = color,
			material = o.material, soft = if options then o.soft else nil, clear = o.clear, light = o.light,
		})
	end, rng, far)
end

return PropArt
