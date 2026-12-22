-- Builds a 3D voxel dragon from its traits, plus eggs. Only clients build
-- dragons: the server places invisible anchors, so they cost almost no
-- network traffic. A dragon stands on its model origin and faces -Z.
--
-- Each moving piece (head, wing, leg...) is its own grid of cubes. Build
-- returns a rig: the model, its root part, and the joints DragonAnim moves.
local Dragon = require(script.Parent.Dragon)
local Rng = require(script.Parent.Rng)
local Voxel = require(script.Parent.Voxel)

local DragonArt = {}

export type Joint = { weld: Weld, base: CFrame, kind: string, side: number, index: number }
export type Rig = {
	model: Model,
	root: BasePart,
	joints: { Joint },
	height: number, -- root height above the feet
	saddle: number, -- rider height above the root
	length: number,
}

local CUBE = 0.55 -- studs, before scaling
local EGG_CUBE = 0.3

local V3 = Vector3.new
local CF = CFrame.new
local rad = math.rad
local PLASTIC, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon

type Paint = Voxel.Paint
type Node = { grid: Voxel.Grid, parent: Node?, cf: CFrame, kind: string, side: number, index: number }
type Skin = {
	main: Paint, shade: Paint, belly: Paint, accent: Paint, wing: Paint, wingAlt: Paint,
	horn: Paint, bone: Paint, dark: Paint, white: Paint, iris: Paint, glow: Paint, dapple: Paint,
}
type Look = { t: Dragon.Traits, skin: Skin, rng: Rng.Rng, nodes: { Node }, root: Node }

local function paint(color: Color3, material: Enum.Material?): Paint
	return { color = color, material = material or PLASTIC }
end

local function cubes(studs: number): number
	return math.floor(studs / CUBE + 0.5)
end
local function snap(n: number): number
	return cubes(n) * CUBE
end

local function newNode(look: Look, parent: Node?, kind: string, side: number, index: number, cf: CFrame): Node
	local at = cf.Position
	-- A hair out of line, so faces of two pieces never flicker together.
	local n = if kind == "Neck" then index else 1
	local nudge = V3(0.02 * n * (if side < 0 then -1 else 1), 0.03 * n, -0.025 * n)
	local node: Node = {
		grid = Voxel.New(CUBE), parent = parent, kind = kind, side = side, index = index,
		cf = CF(V3(snap(at.X), snap(at.Y), snap(at.Z)) + nudge) * cf.Rotation, -- keeps neighbouring grids lined up
	}
	table.insert(look.nodes, node)
	return node
end

----------------------------------------------------------------------
-- Pieces
----------------------------------------------------------------------
-- One bump of the crest, standing on cube (0, y, z) of a node.
local function crest(node: Node, look: Look, y: number, z: number, big: boolean)
	local kind, skin, grid = look.t.crest, look.skin, node.grid
	local tall = if big then math.max(2, cubes(0.95 * look.t.crestSize)) else 1
	if kind == "Spikes" then
		grid:Block(0, y, z, 0, y + tall - 1, z, skin.accent)
		if big then
			grid:Cube(0, y, z - 1, skin.accent)
		end
	elseif kind == "Plates" then
		grid:Block(0, y, z - 1, 0, y + tall - 1, z + 1, skin.accent)
		if big then
			grid:Cube(0, y + tall, z, skin.accent)
		end
	elseif kind == "Sail" then
		grid:Block(0, y, z - 2, 0, y + tall + (if big then 1 else 0), z + 2, skin.wing)
	elseif kind == "Mane" then
		grid:Block(-1, y, z - 1, 1, y, z + 1, skin.accent)
		if big then
			grid:Block(0, y + 1, z - 1, 0, y + 1, z + 1, skin.accent)
		end
	elseif kind == "Gems" then
		if z % 2 == 0 then
			grid:Block(0, y, z, 0, y + tall, z, skin.glow)
		end
	elseif kind == "Toadstools" then
		if big then
			grid:Block(0, y, z, 0, y + 1, z, skin.bone)
			grid:Block(-1, y + 2, z - 1, 1, y + 2, z + 1, skin.accent)
			grid:Cube(0, y + 3, z, skin.accent)
		elseif z % 2 == 0 then
			grid:Cube(0, y, z, skin.bone)
			grid:Cube(0, y + 1, z, skin.accent)
		end
	end
end

local function buildHorns(node: Node, look: Look, half: number, top: number, back: number)
	local t, grid, p = look.t, node.grid, look.skin.horn
	local long = math.max(2, cubes(1.0 * t.hornSize))
	if t.horns == "Unicorn" then
		for i = 0, long + 1 do
			grid:Cube(0, top + 1 + i, -1 - math.floor(i / 2), if i % 2 == 0 then look.skin.accent else look.skin.bone)
		end
		return
	end
	for row = 1, t.hornPairs do
		local length = math.max(1, long - (row - 1))
		local z = back - (row - 1) * 2
		for _, side in { -1, 1 } do
			local x = side * math.max(1, half - (row - 1))
			if t.horns == "Straight" then
				grid:Block(x, top + 1, z, x, top + length + 1, z, p)
			elseif t.horns == "Swept" then
				grid:Block(x, top + 1, z, x, top + 1, z + length, p)
				grid:Block(x, top + 2, z + length, x, top + 2, z + length + 1, p)
			elseif t.horns == "Ram" then
				if row == 1 then
					local out = side * (half + 1)
					grid:Block(x, top + 1, z, out, top + 1, z, p)
					grid:Block(out, top + 1, z, out, top + 1, z + 2, p)
					grid:Block(out, top - 2, z + 2, out, top + 1, z + 2, p)
					grid:Block(out, top - 2, z, out, top - 2, z + 2, p)
				else
					grid:Cube(x, top + 1, z, p)
				end
			elseif t.horns == "Antler" then
				grid:Block(x, top + 1, z, x, top + length + 1, z, p)
				if row == 1 then
					grid:Block(x + side, top + length, z, x + side * 2, top + length, z, p)
					grid:Cube(x + side * 2, top + length + 1, z, p)
					grid:Block(x, top + 2, z - 1, x, top + 2, z - 2, p)
				end
			else
				grid:Cube(x, top + 1, z, p)
			end
		end
	end
end

-- Heads are laid out cube by cube, so faces stay crisp at any size.
local function buildHead(look: Look, neck: Node, index: number, cf: CFrame, size: number)
	local t, skin = look.t, look.skin
	local node = newNode(look, neck, "Head", 0, index, cf)
	local grid = node.grid
	local half = math.clamp(cubes(0.92 * size), 2, 4) -- the skull is 2 * half + 1 cubes wide
	local top = half
	local snout = math.max(2, cubes((0.55 + t.snout * 0.75) * size))
	local front = -half - 1

	grid:Block(-half, -1, front, half, top, half, skin.main)
	grid:Block(-half, top, front, half, top, half, skin.shade)
	local wide = half - 1
	grid:Block(-wide, 0, front - snout, wide, 1, front - 1, skin.main)
	grid:Block(-wide, -1, front - snout, wide, -1, front - 1, skin.belly)
	grid:Block(-half, -1, front, half, -1, 0, skin.belly)
	for _, side in { -1, 1 } do
		grid:Cube(side * wide, 2, front - snout, skin.main) -- nostril bumps
		grid:Cube(side * wide, 1, front - snout, skin.dark)
		if t.crest == "Spikes" or t.horns == "Ram" then
			grid:Cube(side * wide, -2, front - snout + 1, skin.bone) -- fangs
		end

		-- Eyes wrap round the front corners of the skull.
		local x, eyeTop = side * half, top - 1
		local tall = if t.eyes == "Huge" and half > 2 then 3 else 2
		local low = eyeTop - tall + 1
		if t.eyes == "Sleepy" then
			grid:Block(x, eyeTop, front, x, eyeTop, front + 2, skin.shade)
			low, tall, eyeTop = eyeTop - 1, 1, eyeTop - 1
		end
		grid:Block(x, low, front, x, low + tall - 1, front, skin.dark)
		grid:Block(x, low, front + 1, x, low + tall - 1, front + 1, skin.iris)
		grid:Block(x, low, front + 2, x, low + tall - 1, front + 2, skin.white)
		if t.eyes ~= "Sleepy" then
			grid:Cube(x, low + tall - 1, front + 1, skin.white)
		end
		if t.eyes == "Huge" then
			grid:Block(x + side, low, front + 1, x + side, low + tall - 1, front + 1, skin.iris)
			grid:Block(x + side, low, front, x + side, low + tall - 1, front, skin.dark)
			grid:Block(x + side, low, front + 2, x + side, low + tall - 1, front + 2, skin.white)
			grid:Cube(x + side, low + tall - 1, front, skin.white)
		elseif t.eyes == "Fierce" then
			grid:Block(x + side, eyeTop + 1, front, x + side, eyeTop + 1, front + 3, skin.shade)
			grid:Cube(x, eyeTop + 1, front - 1, skin.shade)
		end

		-- Ears, and cheek frills for the wing-coloured ones.
		grid:Block(side * (half + 1), 1, half - 1, side * (half + 1), 2, half, skin.wing)
		grid:Cube(side * (half + 1), 2, half + 1, skin.wing)
		if t.whiskers then
			grid:Block(side * half, 0, front - snout + 1, side * (half + 1), 0, front - snout + 1, skin.accent)
			grid:Block(side * (half + 1), 0, front - snout + 2, side * (half + 1), 0, front - 1, skin.accent)
		end
	end
	buildHorns(node, look, half, top, half - 1)
	if t.halo then
		local y, r = top + 6, half
		for i = -r, r do
			grid:Cube(i, y, -r, skin.glow)
			grid:Cube(i, y, r, skin.glow)
			grid:Cube(-r, y, i, skin.glow)
			grid:Cube(r, y, i, skin.glow)
		end
	end
end

-- A neck stepping up and forward, with a head on the end.
local function buildNeck(look: Look, body: Node, index: number, cf: CFrame, length: number, thickness: number, headSize: number)
	local skin = look.skin
	local node = newNode(look, body, "Neck", 0, index, cf)
	local count = math.max(3, cubes(length * 0.5))
	local tipY, tipZ = 0, 0
	for i = 0, count do
		local a = i / count
		tipY, tipZ = cubes(length * 0.85 * a), -cubes(length * (0.5 * a + 0.2 * a * a))
		local r = math.max(1, math.floor(thickness * (1 - 0.3 * a) / CUBE / 2))
		node.grid:Block(-r, tipY - r, tipZ - r, r, tipY + r, tipZ + r, skin.main)
		node.grid:Block(-math.max(0, r - 1), tipY - r, tipZ - r, math.max(0, r - 1), tipY + r, tipZ - r, skin.belly)
	end
	for i = 0, count - 1, 2 do
		local a = i / count
		local y, z = cubes(length * 0.85 * a), -cubes(length * (0.5 * a + 0.2 * a * a))
		local r = math.max(1, math.floor(thickness * (1 - 0.3 * a) / CUBE / 2))
		-- On the back of the neck, not buried in the next segment up.
		if look.t.crest ~= "Bare" then
			node.grid:Block(0, y, z + r + 1, 0, y + 1, z + r + 1, if look.t.crest == "Sail" then skin.wing elseif look.t.crest == "Gems" then skin.glow else skin.accent)
		end
	end
	buildHead(look, node, index, CF(0, tipY * CUBE + CUBE, tipZ * CUBE), headSize)
end

local function buildTail(look: Look, body: Node, cf: CFrame, length: number, thickness: number)
	local t, skin = look.t, look.skin
	local node, at = body, cf
	local pieces = 4
	local step = math.max(2, cubes(length / pieces))
	for j = 1, pieces do
		node = newNode(look, node, "Tail", 0, j, at)
		local a = (j - 1) / pieces
		local r = math.max(0, math.floor(thickness * (1 - 0.85 * a) / CUBE / 2 + 0.3))
		node.grid:Block(-r, -r, 0, r, r, step, skin.main)
		if r > 0 then
			node.grid:Block(-r, r, 0, r, r, step, skin.shade)
			node.grid:Block(-r + 1, -r, 0, r - 1, -r, step, skin.belly)
		end
		if t.pattern == "Bands" then
			node.grid:Block(-r, -r, step // 2, r, r, step // 2, skin.accent)
		end
		for z = 1, step - 1, 2 do
			crest(node, look, r + 1, z, false)
		end
		at = CF(0, 0, step * CUBE)
	end

	local grid, z, p = node.grid, step + 1, skin.accent
	if t.tail == "Spade" then
		grid:Block(-2, 0, z, 2, 0, z + 1, p)
		grid:Block(-1, 0, z + 2, 1, 0, z + 2, p)
		grid:Cube(0, 0, z + 3, p)
	elseif t.tail == "Club" then
		grid:Block(-1, -1, z, 1, 1, z + 2, p)
		for _, side in { -1, 1 } do
			grid:Cube(side * 2, 0, z + 1, skin.bone)
			grid:Cube(0, side * 2, z + 1, skin.bone)
		end
	elseif t.tail == "Fan" then
		for i = -3, 3 do
			local long = 4 - math.abs(i) // 2
			grid:Block(i, 0, z + math.abs(i) // 2, i, 0, z + long, if i % 2 == 0 then skin.wing else p)
		end
	elseif t.tail == "Fork" then
		for _, side in { -1, 1 } do
			grid:Block(side, 0, z, side * 2, 0, z, skin.main)
			grid:Block(side * 2, 0, z + 1, side * 2, 0, z + 3, p)
		end
	elseif t.tail == "Tuft" then
		grid:Block(-1, -1, z, 1, 1, z + 1, p)
		grid:Block(0, 0, z + 2, 0, 1, z + 3, skin.belly)
	else -- Spikes
		for i = 0, 1 do
			for _, side in { -1, 1 } do
				grid:Block(side, 0, z - i * 2, side * 2, 0, z - i * 2, skin.bone)
				grid:Cube(side * 2, 1, z - i * 2, skin.bone)
			end
		end
	end
end

-- One wing, flat, one cube thick. The shoulder is the node's origin and +X
-- (times side) is outward.
local function buildWing(look: Look, body: Node, side: number, index: number, cf: CFrame, span: number)
	local t, skin = look.t, look.skin
	local inner = newNode(look, body, "Wing", side, index, cf)
	local function p(x: number, z: number): Vector3
		return V3(side * snap(x * span), 0, snap(z * span))
	end
	local wrist = p(0.42, -0.12)
	local outer = newNode(look, inner, "WingTip", side, index, CF(wrist))
	local origin = V3(0, 0, 0)

	local function membrane(node: Node, a: Vector3, b: Vector3, c: Vector3, color: Paint)
		node.grid:Triangle(a, b, c, color)
	end
	local kind = t.wings
	if kind == "Bat" or kind == "Ragged" then
		local tips = { p(0.62, -0.02), p(0.5, 0.3), p(0.22, 0.5) }
		local trail = p(0.05, 0.4)
		local pull = if kind == "Ragged" then 0.55 else 0.82
		for i = 2, 3 do
			local middle = (tips[i - 1] + tips[i]) / 2 * pull
			membrane(outer, origin, tips[i - 1], middle, skin.wing)
			membrane(outer, origin, middle, tips[i], skin.wing)
		end
		local last = wrist + tips[3]
		local scoop = (trail + last) / 2 - p(0, if kind == "Ragged" then 0.2 else 0.07)
		membrane(inner, origin, wrist, scoop, skin.wing)
		membrane(inner, origin, scoop, trail, skin.wing)
		membrane(outer, origin, tips[3], scoop - wrist, skin.wing)
		for _, tip in tips do
			outer.grid:Line(origin, tip, 1, skin.main)
		end
		outer.grid:Block(0, 0, -2, 0, 0, -1, skin.bone)
	elseif kind == "Feather" then
		-- Rows of straight feathers, stepped at the tips.
		for i = 0, cubes(0.42 * span) do
			local long = cubes((0.42 + (i // 2 % 2) * 0.06) * span)
			inner.grid:Block(side * i, 0, 0, side * i, 0, long, if i // 2 % 2 == 0 then skin.wing else skin.wingAlt)
		end
		local reach = cubes(0.62 * span)
		for i = 0, reach do
			local a = i / reach
			local long = cubes((0.5 - 0.42 * a * a) * span) - (i // 2 % 2)
			outer.grid:Block(side * i, 0, 0, side * i, 0, math.max(0, long), if i // 2 % 2 == 0 then skin.wing else skin.wingAlt)
		end
	elseif kind == "Petal" then
		outer.grid:Round(CF(p(0.27, -0.02)) , V3(0.72 * span, CUBE, 0.5 * span), 3, skin.wing)
		outer.grid:Round(CF(p(0.08, 0.3)), V3(0.46 * span, CUBE, 0.42 * span), 3, skin.wingAlt)
		outer.grid:Round(CF(p(0.36, -0.03)), V3(0.26 * span, CUBE, 0.2 * span), 6, skin.accent, "paint")
		outer.grid:Round(CF(p(0.09, 0.34)), V3(0.16 * span, CUBE, 0.16 * span), 6, skin.accent, "paint")
		inner.grid:Round(CF(p(0.21, 0.08)), V3(0.46 * span, CUBE, 0.36 * span), 3, skin.wing)
	else -- Shard: separate glassy blades
		for i = 0, 3 do
			local angle = rad(-4 + i * 29)
			local out = V3(side * math.cos(angle), 0, math.sin(angle))
			outer.grid:Line(out * 0.1 * span, out * span * (0.64 - i * 0.07), 1, if i % 2 == 0 then skin.wing else skin.glow)
			outer.grid:Line(out * 0.1 * span + V3(0, 0, CUBE), out * span * (0.45 - i * 0.05) + V3(0, 0, CUBE), 1, if i % 2 == 0 then skin.wing else skin.glow)
		end
		for i = 0, 2 do
			local x = cubes((0.06 + i * 0.13) * span)
			inner.grid:Block(side * x, 0, 0, side * (x + 1), 0, cubes((0.38 - i * 0.05) * span), if i % 2 == 0 then skin.wingAlt else skin.wing)
		end
	end
	-- The arm goes on last, so it sits over the membrane.
	inner.grid:Line(origin, wrist, 1, skin.main)
	inner.grid:Line(origin + V3(0, CUBE, 0), wrist + V3(0, CUBE, 0), 1, skin.main)
end

local function buildLeg(look: Look, body: Node, side: number, index: number, cf: CFrame, length: number, thickness: number)
	local skin = look.skin
	local node = newNode(look, body, "Leg", side, index, cf)
	local grid = node.grid
	local r = math.max(1, math.floor(thickness / CUBE / 2 + 0.2))
	local shin = math.max(0, r - 1)
	local down = math.max(3, cubes(length))
	local back = if index % 2 == 0 then 1 else 0 -- hind legs bend back a little
	local knee = down // 2
	grid:Block(-r, -knee, -r, r, 1, r, skin.main)
	grid:Block(-shin, -down + 1, -shin + back, math.max(shin, 1), -knee, shin + back, skin.main)
	grid:Block(-r, -down + 1, -r - 1, r, -down + 1, shin + back, skin.main)
	for toe = -r, r, math.max(1, r) do
		grid:Cube(toe, -down + 1, -r - 2, skin.bone)
	end
end

-- Markings, painted onto cubes that are already there.
local function markings(look: Look, grid: Voxel.Grid, center: Vector3, size: Vector3)
	local t, rng, skin = look.t, look.rng, look.skin
	if t.pattern == "Bands" then
		for i = -1, 1 do
			local z = cubes(center.Z + i * 0.27 * size.Z)
			local w, h = cubes(size.X) + 1, cubes(size.Y) + 1
			local y = cubes(center.Y)
			grid:Block(-w, y - h // 4, z, w, y + h, z, skin.accent, "paint")
		end
	elseif t.pattern == "Spots" or t.pattern == "Dapple" then
		local big = t.pattern == "Spots"
		for _ = 1, if big then 12 else 18 do
			local around = rng:Range(rad(-10), rad(190))
			local x = cubes(center.X + math.cos(around) * size.X * 0.5)
			local y = cubes(center.Y + math.sin(around) * size.Y * 0.5)
			local z = cubes(center.Z + rng:Range(-0.42, 0.42) * size.Z)
			local r = if big then 1 else 0
			-- Reaches in a cube either way so it always lands on the skin.
			grid:Block(x - 1, y - 1, z, x + 1, y + 1, z + r, if big then skin.accent else skin.dapple, "paint")
		end
	end
end

----------------------------------------------------------------------
-- Body plans
----------------------------------------------------------------------
local PLANS = {
	Drake = { body = V3(3.3, 3.1, 6), leg = 2.9, legs = 4, neck = 2.7, neckWidth = 1.75, tail = 7, tailWidth = 1.9, span = 9.5, head = 1.15 },
	Wyvern = { body = V3(2.7, 2.8, 5.2), leg = 3.2, legs = 2, neck = 2.6, neckWidth = 1.45, tail = 7.5, tailWidth = 1.6, span = 12.5, head = 1.1 },
	Chonk = { body = V3(5.6, 5.2, 6), leg = 1.6, legs = 4, neck = 0.9, neckWidth = 2.7, tail = 4.2, tailWidth = 2.4, span = 6.5, head = 1.5 },
	Hydra = { body = V3(4.1, 3.4, 6), leg = 2.6, legs = 4, neck = 3, neckWidth = 1.3, tail = 6.5, tailWidth = 2.1, span = 9.5, head = 0.85, necks = 3 },
	Strider = { body = V3(2.3, 2.5, 4.8), leg = 4.9, legs = 4, neck = 3.9, neckWidth = 1.2, tail = 5.5, tailWidth = 1.15, span = 9, head = 0.95 },
}

local function buildStandard(look: Look): (number, number, number)
	local t, skin = look.t, look.skin
	local plan = PLANS[t.body] :: any
	local size = V3(plan.body.X * t.girth, plan.body.Y * (0.6 + t.girth * 0.4), plan.body.Z)
	local leg = snap(plan.leg * t.leg)
	local height = snap(leg + size.Y * (if t.body == "Chonk" then 0.38 else 0.28))
	look.root.cf = CF(0, height, 0)
	local root = look.root
	local grid = root.grid

	-- A chunky block with its corners knocked off, chest a step higher.
	local hx, hy, hz = cubes(size.X / 2 - CUBE / 2), cubes(size.Y / 2 - CUBE / 2), cubes(size.Z / 2 - CUBE / 2)
	grid:Round(CF(), V3((2 * hx + 1) * CUBE, (2 * hy + 1) * CUBE, (2 * hz + 1) * CUBE) * 1.03, 7, skin.main)
	local lift = if t.body == "Wyvern" then 1 else 0
	grid:Block(-hx + 1, -hy + 1, -hz, hx - 1, hy + lift, -hz // 3, skin.main)
	grid:Block(-hx + 1, hy, -hz + 1, hx - 1, hy, hz - 1, skin.shade, "paint")
	grid:Block(-hx + 1, hy + lift, -hz, hx - 1, hy + lift, -hz // 3, skin.shade, "paint")
	markings(look, grid, V3(0, 0, 0), size)
	grid:Block(-hx + 1, -hy, -hz, hx - 1, -hy, hz, skin.belly, "paint")
	grid:Block(-hx + 1, -hy, -hz, hx - 1, 0, -hz, skin.belly, "paint")
	for i, z in { -hz + 1, 1 + hz // 3, hz - 1 } do
		crest(root, look, hy + 1 + (if i == 1 then lift else 0), z, true) -- the gap is for the rider
	end

	for i = 1, plan.legs do
		local side = if i % 2 == 1 then -1 else 1
		local front = plan.legs == 4 and i <= 2
		local z = if plan.legs == 2 then size.Z * 0.1 elseif front then -size.Z * 0.29 else size.Z * 0.29
		local thick = if plan.legs == 2 then 1.4 elseif t.body == "Strider" then 0.9 else 1.35
		buildLeg(look, root, side, if front then 1 else 2, CF(side * size.X * 0.36, leg - height, z), leg, thick)
	end

	local necks = plan.necks or 1
	for i = 1, necks do
		local spread = i - (necks + 1) / 2
		local length = plan.neck * t.neck * (1 - math.abs(spread) * 0.18)
		local cf = CF(spread * size.X * 0.32, hy * CUBE * 0.5 + lift * CUBE, -hz * CUBE + math.abs(spread) * 0.3) * CFrame.Angles(0, rad(-spread * 30), 0)
		buildNeck(look, root, i, cf, length, plan.neckWidth, plan.head * t.headSize)
	end
	buildTail(look, root, CF(0, hy * CUBE * 0.35, hz * CUBE) * CFrame.Angles(rad(10), 0, 0), plan.tail * t.tailLength, plan.tailWidth)

	local span = plan.span * t.wingSpan * 0.76
	for _, side in { -1, 1 } do
		buildWing(look, root, side, 1, CF(side * (hx - 0.5) * CUBE, (hy + lift) * CUBE, -size.Z * 0.18), span)
		if t.extraWings then
			buildWing(look, root, side, 2, CF(side * (hx - 0.5) * CUBE, (hy - 1) * CUBE, size.Z * 0.2), span * 0.65)
		end
	end
	return height, (hy + 0.5) * CUBE, size.Z + plan.tail * t.tailLength + plan.neck * t.neck
end

-- Serpents: a long humped body on stubby legs.
local function buildSerpent(look: Look): (number, number, number)
	local t, skin = look.t, look.skin
	local r = math.max(2, cubes(0.95 * t.girth))
	local height = snap(3.2)
	look.root.cf = CF(0, height, 0)
	local root, grid = look.root, look.root.grid
	local half = cubes(3.5)
	for z = -half, half do
		local hump = cubes(math.cos(z / half * math.pi / 2) * 0.85)
		grid:Block(-r + 1, -r + hump, z, r - 1, r + hump, z, skin.main)
		grid:Block(-r, -r + 1 + hump, z, r, r - 1 + hump, z, skin.main)
		grid:Block(-r + 1, r + hump, z, r - 1, r + hump, z, skin.shade)
		if (z - half) % 3 == 0 and math.abs(z) > 1 then
			crest(root, look, r + hump + 1, z, true)
		end
	end
	markings(look, grid, V3(0, 0.6, 0), V3((2 * r + 1) * CUBE, (2 * r + 1) * CUBE, 7))
	for z = -half, half do
		local hump = cubes(math.cos(z / half * math.pi / 2) * 0.85)
		grid:Block(-r + 1, -r + hump, z, r - 1, -r + hump, z, skin.belly, "paint")
	end
	local leg = height - (r - 1) * CUBE
	for i, z in { -2.1, 2.3 } do
		for _, side in { -1, 1 } do
			buildLeg(look, root, side, i, CF(side * r * CUBE, leg - height, z), leg, 0.8)
		end
	end
	buildNeck(look, root, 1, CF(0, CUBE, -half * CUBE), 2.6 * t.neck, r * 2 * CUBE, 1.1 * t.headSize)
	buildTail(look, root, CF(0, 0, half * CUBE) * CFrame.Angles(rad(5), 0, 0), 9 * t.tailLength, r * 2 * CUBE)
	for _, side in { -1, 1 } do
		buildWing(look, root, side, 1, CF(side * (r - 0.5) * CUBE, (r + 1) * CUBE, -1.2), 6.4 * t.wingSpan)
		if t.extraWings then
			buildWing(look, root, side, 2, CF(side * (r - 0.5) * CUBE, r * CUBE, 1.9), 3.6 * t.wingSpan)
		end
	end
	return height, (r + 2.5) * CUBE, 7 + 9 * t.tailLength + 2.6 * t.neck
end

----------------------------------------------------------------------
-- Turning grids into parts
----------------------------------------------------------------------
type PieceBoxes = { cf: CFrame, kind: string, side: number, index: number, parent: number?, boxes: { Voxel.Box } }
type Plan = { pieces: { PieceBoxes }, height: number, saddle: number, length: number }

local function setup(part: BasePart, name: string)
	part.Name = name
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = false
end

local function makeSkin(t: Dragon.Traits): Skin
	local black, white = Color3.fromRGB(26, 23, 34), Color3.fromRGB(250, 250, 255)
	local bone = Color3.fromRGB(245, 232, 205)
	local shine = if t.glow then NEON else PLASTIC
	return {
		main = paint(t.main), shade = paint(t.main:Lerp(black, 0.16)), belly = paint(t.belly),
		accent = paint(t.accent, shine), wing = paint(t.wingColor, if t.wings == "Shard" then shine else nil),
		wingAlt = paint(t.wingColor:Lerp(t.belly, 0.4)), horn = paint(if t.glow then t.accent else bone:Lerp(t.accent, 0.25), shine),
		bone = paint(bone), dark = paint(black), white = paint(white), iris = paint(t.eyeColor),
		glow = paint(t.accent, NEON), dapple = paint(t.main:Lerp(white, 0.45)),
	}
end

-- Sculpting takes a few milliseconds, so recent dragons are remembered.
local plans: { [number]: Plan } = {}
local planCount = 0

local function planFor(t: Dragon.Traits): Plan
	local known = plans[t.seed]
	if known then
		return known
	end
	local root: Node = { grid = Voxel.New(CUBE), cf = CF(), kind = "Root", side = 0, index = 0 }
	local look: Look = { t = t, skin = makeSkin(t), rng = Rng.new(t.detail), nodes = { root }, root = root }
	local height, saddle, length
	if t.body == "Serpent" then
		height, saddle, length = buildSerpent(look)
	else
		height, saddle, length = buildStandard(look)
	end
	local pieces: { PieceBoxes } = {}
	for i, node in look.nodes do
		pieces[i] = {
			cf = node.cf, kind = node.kind, side = node.side, index = node.index,
			parent = node.parent and table.find(look.nodes, node.parent), boxes = node.grid:Boxes(),
		}
	end
	local plan: Plan = { pieces = pieces, height = height, saddle = saddle, length = length }
	planCount += 1
	if planCount > 150 then
		table.clear(plans)
		planCount = 1
	end
	plans[t.seed] = plan
	return plan
end

function DragonArt.Build(t: Dragon.Traits, scale: number?): Rig
	local s = (scale or 1) * t.size
	local plan = planFor(t)
	local model = Instance.new("Model")
	model.Name = "Dragon"
	local joints: { Joint } = {}
	local hubs: { BasePart } = {}
	local at: { CFrame } = {}
	for i, piece in plan.pieces do
		-- An invisible hub for each piece; its cubes are welded on.
		local hub = Instance.new("Part")
		setup(hub, if i == 1 then "Root" else "Joint" .. piece.kind)
		hub.Transparency = 1
		hub.Size = if i == 1 then V3(1, 1, 1) else V3(0.1, 0.1, 0.1)
		local offset = piece.cf.Rotation + piece.cf.Position * s
		local parent = piece.parent
		if parent then
			at[i] = at[parent] * offset
			local weld = Instance.new("Weld")
			weld.Part0 = hubs[parent]
			weld.Part1 = hub
			weld.C0 = offset
			weld.Parent = hub
			table.insert(joints, { weld = weld, base = offset, kind = piece.kind, side = piece.side, index = piece.index })
		else
			at[i] = offset
			hub.Anchored = true
			model.PrimaryPart = hub
		end
		hub.CFrame = at[i]
		hub.Parent = model
		hubs[i] = hub
		for _, box in piece.boxes do
			local part = Instance.new("Part")
			setup(part, piece.kind)
			part.Size = box.size * s
			part.Color = box.paint.color
			part.Material = box.paint.material
			local cf = CF(box.center * s)
			part.CFrame = at[i] * cf
			local weld = Instance.new("Weld")
			weld.Part0 = hub
			weld.Part1 = part
			weld.C0 = cf
			weld.Parent = part
			part.Parent = model
		end
	end
	return { model = model, root = hubs[1], joints = joints, height = plan.height * s, saddle = plan.saddle * s, length = plan.length * s }
end

----------------------------------------------------------------------
-- Eggs. `look` is a public number unrelated to the dragon inside, so
-- nobody can peek at what an egg will hatch into.
----------------------------------------------------------------------
function DragonArt.BuildEgg(look: number, scale: number?): Model
	local rng = Rng.new(look)
	local s = scale or 1
	local base = Color3.fromHSV(rng:Next(), rng:Range(0.3, 0.7), rng:Range(0.75, 1))
	local mark = paint(Color3.fromHSV(rng:Next(), rng:Range(0.5, 0.9), rng:Range(0.6, 1)))
	local shell, shade = paint(base), paint(base:Lerp(Color3.new(0, 0, 0), 0.12))

	-- Half-widths of each layer, bottom to top.
	local LAYERS = { 2, 3, 4, 4, 4, 4, 3, 3, 2, 1 }
	local grid = Voxel.New(EGG_CUBE)
	for y, r in LAYERS do
		local p = if y <= 2 then shade else shell
		grid:Block(-r, y, -r + 1, r, y, r - 1, p)
		grid:Block(-r + 1, y, -r, r - 1, y, r, p)
	end
	local style = rng:Int(1, 3)
	if style == 1 then
		for _ = 1, 9 do
			local y, along = rng:Int(3, 9), rng:Int(-2, 2)
			local out = LAYERS[y] * (if rng:Chance(0.5) then 1 else -1)
			if rng:Chance(0.5) then
				grid:Block(out, y, along, out, y + 1, along + 1, mark, "paint")
			else
				grid:Block(along, y, out, along + 1, y + 1, out, mark, "paint")
			end
		end
	elseif style == 2 then
		-- A zigzag round the middle.
		for i = -4, 4 do
			local y = 4 + math.abs(i) % 2
			grid:Block(i, y, -4, i, y, 4, mark, "paint")
			grid:Block(-4, y, i, 4, y, i, mark, "paint")
		end
	else
		grid:Block(-4, 8, -4, 4, 10, 4, mark, "paint")
		grid:Block(-4, 3, -4, 4, 3, 4, mark, "paint")
	end

	local model = Instance.new("Model")
	model.Name = "Egg"
	local core = Instance.new("Part")
	setup(core, "Shell")
	core.Transparency = 1
	core.Anchored = true
	core.Size = V3(1, 1, 1) * s
	core.CFrame = CF(0, 1.4 * s, 0)
	core.Parent = model
	model.PrimaryPart = core
	for _, box in grid:Boxes() do
		local part = Instance.new("Part")
		setup(part, "Cubes")
		part.Anchored = true
		part.Size = box.size * s
		part.Color = box.paint.color
		part.Material = box.paint.material
		part.CFrame = CF(box.center * s)
		part.Parent = model
	end
	return model
end

return DragonArt
