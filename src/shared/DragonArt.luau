-- Builds a 3D dragon out of parts from its traits, plus eggs. Only clients
-- call this: the server places invisible anchors, so dragons cost almost no
-- network traffic. A dragon stands on its model origin and faces -Z.
--
-- Build returns a rig: the model, its root part, and the joints that
-- DragonAnim moves.
local Dragon = require(script.Parent.Dragon)
local Rng = require(script.Parent.Rng)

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

type Node = { part: BasePart, cf: CFrame }
type Builder = { model: Model, scale: number, joints: { Joint }, root: Node }

local V3 = Vector3.new
local CF = CFrame.new
local rad = math.rad
local BLACK = Color3.fromRGB(25, 22, 32)
local WHITE = Color3.fromRGB(250, 250, 255)
local BONE = Color3.fromRGB(245, 232, 205)

----------------------------------------------------------------------
-- Part helpers. Everything is given in unscaled units.
----------------------------------------------------------------------
local function setup(part: BasePart, name: string, color: Color3, material: Enum.Material?)
	part.Name = name
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = false
end

local function weldTo(node: Node, part: BasePart): Weld
	local weld = Instance.new("Weld")
	weld.Part0 = node.part
	weld.Part1 = part
	weld.C0 = node.cf:ToObjectSpace(part.CFrame)
	weld.Parent = part
	return weld
end

local function scaled(b: Builder, cf: CFrame): CFrame
	return cf.Rotation + cf.Position * b.scale
end

local function place(b: Builder, node: Node, part: BasePart, size: Vector3, cf: CFrame)
	local s = size * b.scale
	part.Size = V3(math.max(s.X, 0.05), math.max(s.Y, 0.05), math.max(s.Z, 0.05))
	part.CFrame = node.cf * scaled(b, cf)
	weldTo(node, part)
	part.Parent = b.model
end

-- An ellipsoid.
local function ball(b: Builder, node: Node, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	local part = Instance.new("Part")
	setup(part, name, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	place(b, node, part, size, cf)
	return part
end

local function wedge(b: Builder, node: Node, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	local part = Instance.new("WedgePart")
	setup(part, name, color, material)
	place(b, node, part, size, cf)
	return part
end

-- A long ellipsoid stretched between two points.
local function bone(b: Builder, node: Node, name: string, from: Vector3, to: Vector3, thickness: number, color: Color3, material: Enum.Material?): BasePart
	local length = (to - from).Magnitude
	return ball(b, node, name, V3(thickness, thickness, length * 1.12 + thickness * 0.7), CFrame.lookAt((from + to) / 2, to), color, material)
end

-- A straight rod between two points, for things that must visibly join up.
local function rod(b: Builder, node: Node, name: string, from: Vector3, to: Vector3, thickness: number, color: Color3, material: Enum.Material?): BasePart
	local part = Instance.new("Part")
	setup(part, name, color, material)
	part.Shape = Enum.PartType.Cylinder -- cylinders lie along X
	local length = (to - from).Magnitude + thickness * 0.25
	place(b, node, part, V3(length, thickness, thickness), CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, rad(90), 0))
	return part
end

-- A flat triangle made of two wedges.
local function triangle(b: Builder, node: Node, name: string, p1: Vector3, p2: Vector3, p3: Vector3, thickness: number, color: Color3, material: Enum.Material?)
	local ab, ac, bc = p2 - p1, p3 - p1, p3 - p2
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		p3, p1 = p1, p3
	elseif acd > bcd and acd > abd then
		p1, p2 = p2, p1
	end
	ab, ac, bc = p2 - p1, p3 - p1, p3 - p2
	local cross = ac:Cross(ab)
	if cross.Magnitude < 0.001 then
		return
	end
	local right = cross.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	wedge(b, node, name, V3(thickness, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((p1 + p2) / 2, right, up, back), color, material)
	wedge(b, node, name, V3(thickness, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((p1 + p3) / 2, -right, up, -back), color, material)
end

-- A movable joint: parts attached to the returned node swing with it.
local function joint(b: Builder, parent: Node, kind: string, side: number, index: number, cf: CFrame): Node
	local part = Instance.new("Part")
	setup(part, "Joint" .. kind, BLACK)
	part.Transparency = 1
	part.Size = V3(0.1, 0.1, 0.1)
	part.CFrame = parent.cf * scaled(b, cf)
	local weld = weldTo(parent, part)
	part.Parent = b.model
	table.insert(b.joints, { weld = weld, base = weld.C0, kind = kind, side = side, index = index })
	return { part = part, cf = part.CFrame }
end

----------------------------------------------------------------------
-- Pieces
----------------------------------------------------------------------
type Look = { t: Dragon.Traits, skin: Enum.Material, shine: Enum.Material, rng: Rng.Rng }

-- One bump of the crest, growing out of a spine point (+Y is outward).
local function crest(b: Builder, node: Node, look: Look, cf: CFrame, size: number)
	local t = look.t
	local kind = t.crest
	local h = size * t.crestSize
	if kind == "Spikes" then
		wedge(b, node, "Crest", V3(0.22, h * 1.1, h * 0.8), cf * CF(0, h * 0.4, 0) , t.accent, look.shine)
	elseif kind == "Plates" then
		ball(b, node, "Crest", V3(0.25, h * 1.5, h * 1.15), cf * CF(0, h * 0.4, 0) * CFrame.Angles(rad(-20), 0, 0), t.accent, look.shine)
	elseif kind == "Sail" then
		ball(b, node, "Crest", V3(0.16, h * 2.3, h * 1.7), cf * CF(0, h * 0.35, 0), t.wingColor, look.skin)
	elseif kind == "Mane" then
		ball(b, node, "Crest", V3(h * 0.75, h * 0.7, h * 1.2), cf * CF(0, h * 0.2, 0) * CFrame.Angles(rad(-30), 0, 0), t.accent, Enum.Material.Fabric)
	elseif kind == "Gems" then
		local part = Instance.new("Part")
		setup(part, "Crest", t.accent, look.shine)
		place(b, node, part, V3(h * 0.42, h * 1.2, h * 0.42), cf * CF(0, h * 0.35, 0) * CFrame.Angles(rad(-18), rad(45), 0))
	elseif kind == "Toadstools" then
		ball(b, node, "Stalk", V3(h * 0.25, h * 0.8, h * 0.25), cf * CF(0, h * 0.3, 0), BONE)
		ball(b, node, "Crest", V3(h * 0.85, h * 0.5, h * 0.85), cf * CF(0, h * 0.7, 0), t.accent, look.shine)
	end
end

local function horn(b: Builder, head: Node, look: Look, side: number, row: number)
	local t = look.t
	local kind = t.horns
	local size = t.hornSize * (1 - (row - 1) * 0.25)
	local start = V3(side * (0.45 + (row - 1) * 0.22), 0.6 - (row - 1) * 0.28, 0.2 + (row - 1) * 0.3)
	local color = if t.glow then t.accent else BONE:Lerp(t.accent, 0.25)
	local material = look.shine
	local function chain(points: { Vector3 }, thickness: number)
		for i = 1, #points - 1 do
			rod(b, head, "Horn", start + points[i] * size, start + points[i + 1] * size, thickness * size * (1 - (i - 1) / #points), color, material)
		end
		local width = thickness * size * (1 - (#points - 2) / #points)
		ball(b, head, "Horn", V3(width, width, width), CF(start + points[#points] * size), color, material)
	end
	if kind == "Straight" then
		chain({ V3(0, 0, 0), V3(side * 0.15, 0.7, 0.25), V3(side * 0.25, 1.4, 0.4) }, 0.42)
	elseif kind == "Swept" then
		chain({ V3(0, 0, 0), V3(side * 0.2, 0.4, 0.7), V3(side * 0.3, 0.55, 1.5), V3(side * 0.25, 0.95, 2.1) }, 0.42)
	elseif kind == "Ram" then
		chain({ V3(0, 0, 0), V3(side * 0.45, 0.3, 0.5), V3(side * 0.85, -0.15, 0.85), V3(side * 0.95, -0.75, 0.4), V3(side * 1.05, -0.7, -0.2) }, 0.55)
	elseif kind == "Antler" then
		chain({ V3(0, 0, 0), V3(side * 0.35, 0.7, 0.3), V3(side * 0.75, 1.5, 0.35) }, 0.3)
		if row == 1 then
			rod(b, head, "Horn", start + V3(side * 0.3, 0.65, 0.3) * size, start + V3(side * 0.95, 0.9, -0.1) * size, 0.2 * size, color, material)
			rod(b, head, "Horn", start + V3(side * 0.5, 1.0, 0.3) * size, start + V3(side * 0.35, 1.7, -0.1) * size, 0.2 * size, color, material)
		end
	elseif kind == "Nubs" then
		ball(b, head, "Horn", V3(0.4, 0.6, 0.4) * size, CF(start + V3(0, 0.15, 0)), color, material)
	end
end

local function buildHead(b: Builder, neck: Node, look: Look, index: number, cf: CFrame, size: number)
	local t = look.t
	local node = joint(b, neck, "Head", 0, index, cf)
	-- Heads are drawn at their own scale.
	local head: Builder = { model = b.model, scale = b.scale * size, joints = b.joints, root = b.root }
	local snout = t.snout

	ball(head, node, "Skull", V3(1.75, 1.6, 1.85), CF(0, 0.15, 0), t.main, look.skin)
	ball(head, node, "Snout", V3(1.25, 0.85, 1.4 + snout), CF(0, -0.02, -0.75 - snout * 0.35), t.main, look.skin)
	ball(head, node, "Jaw", V3(1.1, 0.5, 1.2 + snout), CF(0, -0.42, -0.6 - snout * 0.35), t.belly, look.skin)
	for _, side in { -1, 1 } do
		ball(head, node, "Nostril", V3(0.17, 0.14, 0.2), CF(side * 0.24, 0.23, -1.18 - snout * 0.7), BLACK)
		ball(head, node, "Cheek", V3(0.5, 0.42, 0.5), CF(side * 0.66, -0.12, -0.35), t.belly, look.skin)

		-- Eyes
		local eye = if t.eyes == "Huge" then 0.78 elseif t.eyes == "Fierce" then 0.55 else 0.64
		local at = CF(side * 0.6, 0.42, -0.52)
		ball(head, node, "Eye", V3(eye * 0.75, eye, eye), at, WHITE)
		ball(head, node, "Iris", V3(eye * 0.55, eye * 0.78, eye * 0.7), at * CF(side * eye * 0.13, 0, -eye * 0.2), t.eyeColor)
		ball(head, node, "Pupil", V3(eye * 0.4, eye * 0.55, eye * 0.42), at * CF(side * eye * 0.2, 0, -eye * 0.35), BLACK)
		ball(head, node, "Glint", V3(0.13, 0.13, 0.13), at * CF(side * eye * 0.3, eye * 0.2, -eye * 0.42), WHITE, Enum.Material.Neon)
		if t.eyes == "Fierce" then
			ball(head, node, "Brow", V3(0.3, 0.24, 0.95), at * CF(side * 0.06, eye * 0.5, -0.05) * CFrame.Angles(rad(-20), 0, 0), t.main, look.skin)
		elseif t.eyes == "Sleepy" then
			ball(head, node, "Lid", V3(eye * 0.85, eye * 0.6, eye * 1.08), at * CF(side * 0.02, eye * 0.27, -0.02), t.main, look.skin)
		end

		-- Ears
		ball(head, node, "Ear", V3(0.16, 0.5, 1.0), CF(side * 0.95, 0.35, 0.55) * CFrame.Angles(rad(25), side * rad(35), 0), t.wingColor, look.skin)

		if t.horns ~= "Unicorn" then
			for row = 1, t.hornPairs do
				horn(head, node, look, side, row)
			end
		end
		if t.whiskers then
			local from = V3(side * 0.45, -0.1, -1.1 - snout * 0.6)
			bone(head, node, "Whisker", from, from + V3(side * 0.9, -0.25, 0.3), 0.12, t.accent, look.shine)
			bone(head, node, "Whisker", from + V3(side * 0.9, -0.25, 0.3), from + V3(side * 1.4, 0.15, 0.95), 0.09, t.accent, look.shine)
		end
	end
	if t.horns == "Unicorn" then
		for i = 0, 3 do
			local width = 0.46 - i * 0.1
			ball(head, node, "Horn", V3(width, 0.75, width) * t.hornSize, CF(0, 0.85 + i * 0.42 * t.hornSize, -0.42 - i * 0.2 * t.hornSize) * CFrame.Angles(rad(-25), 0, 0), if i % 2 == 0 then t.accent else BONE, look.shine)
		end
	end
	if t.halo then
		for i = 1, 10 do
			local angle = i / 10 * math.pi * 2
			ball(head, node, "Halo", V3(0.3, 0.16, 0.3), CF(math.cos(angle) * 1.15, 2.6, 0.3 + math.sin(angle) * 1.15), t.accent, Enum.Material.Neon)
		end
	end
end

-- A neck curving up and forward from `cf`, with a head on the end.
local function buildNeck(b: Builder, body: Node, look: Look, index: number, cf: CFrame, length: number, thickness: number, headSize: number)
	local t = look.t
	local node = joint(b, body, "Neck", 0, index, cf)
	local count = math.clamp(math.floor(length / (thickness * 0.42)), 3, 8)
	for i = 0, count do
		local a = i / count
		local at = V3(0, length * 0.85 * a, -length * (0.55 * a + 0.25 * a * a))
		local width = thickness * (1 - 0.3 * a)
		ball(b, node, "Neck", V3(width, width * 1.05, width * 1.05), CF(at), t.main, look.skin)
		if i > 0 then
			ball(b, node, "Throat", V3(width * 0.72, width * 0.8, width * 0.7), CF(at + V3(0, -width * 0.12, -width * 0.25)), t.belly, look.skin)
		end
		if i % 2 == 1 or count < 5 then
			crest(b, node, look, CF(at) * CFrame.Angles(rad(48), 0, 0) * CF(0, width * 0.42, 0), 0.65)
		end
	end
	buildHead(b, node, look, index, CF(0, length * 0.85 + 0.2, -length * 0.8 - 0.35 * headSize), headSize)
end

local function buildTail(b: Builder, body: Node, look: Look, cf: CFrame, length: number, thickness: number)
	local t = look.t
	local node = body
	local at = cf
	local pieces = 4
	local step = length / pieces
	for j = 1, pieces do
		node = joint(b, node, "Tail", 0, j, at)
		for k = 0, 1 do
			local a = (j - 1 + k * 0.5) / pieces
			local width = thickness * (1 - 0.8 * a)
			ball(b, node, "Tail", V3(width, width, step * 0.95), CF(0, 0, step * (k * 0.5 + 0.25)), t.main, look.skin)
			if t.pattern == "Bands" and k == 0 then
				ball(b, node, "Band", V3(width * 1.06, width * 1.06, step * 0.3), CF(0, 0, step * 0.4), t.accent, look.skin)
			end
			if width > 0.5 then
				crest(b, node, look, CF(0, width * 0.42, step * (k * 0.5 + 0.25)), 0.35 + width * 0.35)
			end
		end
		at = CF(0, 0, step)
	end

	local tip = CF(0, 0, step)
	local kind = t.tail
	if kind == "Spade" then
		triangle(b, node, "TailTip", V3(-0.95, 0, step + 0.1), V3(0.95, 0, step + 0.1), V3(0, 0, step + 1.7), 0.2, t.accent, look.shine)
	elseif kind == "Club" then
		ball(b, node, "TailTip", V3(1.4, 1.2, 1.5), tip * CF(0, 0, 0.3), t.accent, look.shine)
		for i = 1, 4 do
			local angle = i / 4 * math.pi * 2
			ball(b, node, "TailTip", V3(0.4, 0.4, 0.4), tip * CF(math.cos(angle) * 0.7, math.sin(angle) * 0.6, 0.35), BONE)
		end
	elseif kind == "Fan" then
		for i = -2, 2 do
			ball(b, node, "TailTip", V3(0.6, 0.14, 2.1), tip * CFrame.Angles(0, rad(i * 24), 0) * CF(0, 0, 0.9), if i % 2 == 0 then t.wingColor else t.accent, look.shine)
		end
	elseif kind == "Fork" then
		for _, side in { -1, 1 } do
			bone(b, node, "TailTip", V3(0, 0, step), V3(side * 0.7, 0, step + 0.8), 0.4, t.main, look.skin)
			bone(b, node, "TailTip", V3(side * 0.7, 0, step + 0.8), V3(side * 0.6, 0.1, step + 1.8), 0.3, t.accent, look.shine)
		end
	elseif kind == "Tuft" then
		ball(b, node, "TailTip", V3(1.0, 1.0, 1.7), tip * CF(0, 0.05, 0.5), t.accent, Enum.Material.Fabric)
		ball(b, node, "TailTip", V3(0.6, 0.6, 1.2), tip * CF(0, 0.2, 1.3), t.belly, Enum.Material.Fabric)
	else -- Spikes
		for i = 0, 1 do
			for _, side in { -1, 1 } do
				bone(b, node, "TailTip", V3(0, 0, step - i * 0.6), V3(side * 1.2, 0.7, step + 0.5 - i * 0.6), 0.32, BONE)
			end
		end
	end
end

-- One wing. The shoulder is the node's origin; +X (times side) is outward.
local function buildWing(b: Builder, body: Node, look: Look, side: number, index: number, cf: CFrame, span: number)
	local t = look.t
	local color, boneColor = t.wingColor, t.main
	local inner = joint(b, body, "Wing", side, index, cf)
	local function p(x: number, y: number, z: number): Vector3
		return V3(side * x * span, y * span, z * span)
	end
	local wrist = p(0.42, 0.06, -0.12)
	local outer = joint(b, inner, "WingTip", side, index, CF(wrist))
	bone(b, inner, "WingArm", V3(0, 0, 0), wrist, 0.5, boneColor, look.skin)

	local kind = t.wings
	if kind == "Bat" or kind == "Ragged" then
		local ragged = kind == "Ragged"
		local tips = { p(0.62, 0, -0.02), p(0.5, 0, 0.3), p(0.24, 0, 0.52) }
		local origin = p(0, 0, 0)
		for i, tip in tips do
			bone(b, outer, "WingFinger", origin, tip, 0.2, boneColor, look.skin)
			if i > 1 then
				local before = tips[i - 1]
				local middle = (before + tip) / 2 * (if ragged then 0.5 else 0.8)
				triangle(b, outer, "Membrane", origin, before, middle, 0.12, color, look.shine)
				triangle(b, outer, "Membrane", origin, middle, tip, 0.12, color, look.shine)
			end
		end
		local trail = p(0.05, -0.02, 0.4)
		local last = wrist + tips[3]
		local scoop = (trail + last) / 2 - p(0, 0, if ragged then 0.22 else 0.08)
		triangle(b, inner, "Membrane", V3(0, 0, 0), wrist, scoop, 0.12, color, look.shine)
		triangle(b, inner, "Membrane", V3(0, 0, 0), scoop, trail, 0.12, color, look.shine)
		triangle(b, outer, "Membrane", origin, tips[3], scoop - wrist, 0.12, color, look.shine)
		ball(b, outer, "WingClaw", V3(0.22, 0.22, 0.7), CF(0, 0.05, -0.35), BONE)
	elseif kind == "Feather" then
		for i = 0, 3 do
			local x = i / 3 * 0.4
			ball(b, inner, "Plume", V3(0.17 * span, 0.12, 0.46 * span), CF(p(x, 0.01, 0.17 - x * 0.2)), if i % 2 == 0 then color else color:Lerp(t.belly, 0.35), look.shine)
		end
		for i = 0, 5 do
			local yaw = side * rad(88 - i * 17)
			local length = span * (0.68 - i * 0.045)
			ball(b, outer, "Plume", V3(0.13 * span, 0.12, length), CFrame.Angles(0, yaw, 0) * CF(0, i * 0.03, length * 0.45), if i % 2 == 0 then color else color:Lerp(t.accent, 0.5), look.shine)
		end
	elseif kind == "Petal" then
		ball(b, outer, "Petal", V3(0.8 * span, 0.14, 0.52 * span), CF(p(0.24, 0, 0)) * CFrame.Angles(0, side * rad(18), 0), color, look.shine)
		ball(b, outer, "Petal", V3(0.5 * span, 0.13, 0.5 * span), CF(p(0.04, -0.02, 0.3)) * CFrame.Angles(0, side * rad(-35), 0), color:Lerp(t.belly, 0.4), look.shine)
		ball(b, outer, "PetalSpot", V3(0.24 * span, 0.2, 0.2 * span), CF(p(0.36, 0, -0.03)), t.accent, look.shine)
		ball(b, outer, "PetalSpot", V3(0.15 * span, 0.2, 0.15 * span), CF(p(0.06, -0.02, 0.36)), t.accent, look.shine)
		ball(b, inner, "Petal", V3(0.42 * span, 0.13, 0.34 * span), CF(p(0.2, 0, 0.08)), color, look.shine)
	else -- Shard
		for i = 0, 4 do
			local angle = rad(-4 + i * 24)
			local out = V3(side * math.cos(angle), 0, math.sin(angle))
			local across = V3(-out.Z, 0, out.X) * 0.075 * span
			local length = span * (0.66 - i * 0.07)
			local start = out * 0.08 * span
			triangle(b, outer, "Shard", start + across, start - across, out * length, 0.22, if i % 2 == 0 then color else t.accent, Enum.Material.Glass)
		end
		for i = 0, 2 do
			local x = 0.06 + i * 0.13
			triangle(b, inner, "Shard", p(x - 0.06, 0, 0), p(x + 0.06, 0, -0.02), p(x, 0, 0.38 - i * 0.04), 0.22, if i % 2 == 0 then t.accent else color, Enum.Material.Glass)
		end
	end
end

local function buildLeg(b: Builder, body: Node, look: Look, side: number, index: number, cf: CFrame, length: number, thickness: number)
	local t = look.t
	local node = joint(b, body, "Leg", side, index, cf)
	local back = if index % 2 == 0 then 1 else -1 -- which way the knee bends
	local knee = V3(side * 0.15, -length * 0.48, -back * length * 0.16)
	local foot = V3(side * 0.15, -length + 0.22, back * length * 0.04)
	ball(b, node, "Thigh", V3(thickness * 1.15, length * 0.75, thickness * 1.5), CF(side * 0.05, -length * 0.18, 0), t.main, look.skin)
	rod(b, node, "Shin", knee, foot, thickness * 0.6, t.main, look.skin)
	ball(b, node, "Knee", V3(thickness, thickness, thickness) * 0.8, CF(knee), t.main, look.skin)
	ball(b, node, "Foot", V3(thickness * 0.95, 0.5, thickness * 1.35), CF(foot + V3(0, 0.02, -thickness * 0.3)), t.main, look.skin)
	for toe = -1, 1 do
		ball(b, node, "Claw", V3(0.2, 0.24, 0.42), CF(foot + V3(toe * thickness * 0.3, -0.08, -thickness * 0.95)), BONE)
	end
end

-- Spots scattered over the top of an ellipsoid.
local function spots(b: Builder, node: Node, look: Look, center: Vector3, size: Vector3)
	local t, rng = look.t, look.rng
	local count, low, high, color = 0, 0, 0, t.accent
	if t.pattern == "Spots" then
		count, low, high = 9, 0.5, 0.95
	elseif t.pattern == "Dapple" then
		count, low, high, color = 16, 0.25, 0.5, t.main:Lerp(WHITE, 0.55)
	elseif t.pattern == "Bands" then
		for i = -1, 1 do
			local z = i * 0.27
			local ring = math.sqrt(1 - (z * 2) ^ 2)
			ball(b, node, "Band", V3(size.X * ring * 1.03, size.Y * ring * 1.03, size.Z * 0.12), CF(center + V3(0, 0, z * size.Z)), t.accent, look.skin)
		end
		return
	end
	for _ = 1, count do
		local around = rng:Range(rad(-15), rad(195))
		local along = rng:Range(rad(-55), rad(55))
		local normal = V3(math.cos(around) * math.cos(along), math.sin(around) * math.cos(along), math.sin(along))
		local at = center + V3(normal.X * size.X, normal.Y * size.Y, normal.Z * size.Z) * 0.485
		local width = rng:Range(low, high)
		ball(b, node, "Spot", V3(width, width, 0.18), CFrame.lookAt(at, at + normal), color, look.shine)
	end
end

----------------------------------------------------------------------
-- Body plans
----------------------------------------------------------------------
local PLANS = {
	Drake = { body = V3(3.3, 3.1, 6), leg = 2.9, legs = 4, neck = 2.7, neckWidth = 1.75, tail = 7, tailWidth = 1.9, span = 9.5, head = 1.15 },
	Wyvern = { body = V3(2.7, 2.8, 5.2), leg = 3.2, legs = 2, neck = 2.6, neckWidth = 1.45, tail = 7.5, tailWidth = 1.6, span = 12.5, head = 1.1, pitch = 18 },
	Chonk = { body = V3(5.6, 5.2, 6), leg = 1.6, legs = 4, neck = 0.9, neckWidth = 2.7, tail = 4.2, tailWidth = 2.4, span = 6.5, head = 1.5 },
	Hydra = { body = V3(4.1, 3.4, 6), leg = 2.6, legs = 4, neck = 3, neckWidth = 1.3, tail = 6.5, tailWidth = 2.1, span = 9.5, head = 0.85, necks = 3 },
	Strider = { body = V3(2.3, 2.5, 4.8), leg = 4.9, legs = 4, neck = 3.9, neckWidth = 1.2, tail = 5.5, tailWidth = 1.15, span = 9, head = 0.95 },
}

local function buildStandard(b: Builder, look: Look): (number, number, number)
	local t = look.t
	local plan = PLANS[t.body] :: any
	local size = V3(plan.body.X * t.girth, plan.body.Y * (0.6 + t.girth * 0.4), plan.body.Z)
	local leg = plan.leg * t.leg
	local height = leg + size.Y * 0.28
	b.root.cf = CF(0, height * b.scale, 0)
	b.root.part.CFrame = b.root.cf
	local root = b.root
	local pitch = CFrame.Angles(rad(plan.pitch or 0), 0, 0)

	ball(b, root, "Body", size, pitch, t.main, look.skin)
	ball(b, root, "Chest", V3(size.X * 0.98, size.Y * 0.98, size.Z * 0.55), pitch * CF(0, size.Y * 0.05, -size.Z * 0.24), t.main, look.skin)
	ball(b, root, "Hips", V3(size.X * 0.9, size.Y * 0.88, size.Z * 0.5), pitch * CF(0, 0, size.Z * 0.25), t.main, look.skin)
	ball(b, root, "Belly", V3(size.X * 0.82, size.Y * 0.8, size.Z * 0.92), pitch * CF(0, -size.Y * 0.14, -size.Z * 0.06), t.belly, look.skin)
	spots(b, root, look, V3(0, 0, 0), size)
	for i = 0, 3 do
		local z = (i / 3 - 0.5) * 0.72
		local y = math.sqrt(1 - (z * 2) ^ 2) * 0.5
		if i ~= 1 then -- leave a gap for the rider
			crest(b, root, look, pitch * CF(0, y * size.Y - 0.08, z * size.Z), 1.1)
		end
	end

	for i = 1, plan.legs do
		local side = if i % 2 == 1 then -1 else 1
		local front = plan.legs == 4 and i <= 2
		local z = if plan.legs == 2 then size.Z * 0.12 elseif front then -size.Z * 0.27 else size.Z * 0.28
		local thick = if plan.legs == 2 then 1.5 elseif t.body == "Strider" then 0.85 else 1.25
		buildLeg(b, root, look, side, if front then 1 else 2, CF(side * size.X * 0.34, leg - height, z), leg, thick)
	end

	local necks = plan.necks or 1
	local front = (pitch * CF(0, size.Y * 0.2, -size.Z * 0.42)).Position
	for i = 1, necks do
		local spread = i - (necks + 1) / 2
		local length = plan.neck * t.neck * (1 - math.abs(spread) * 0.18)
		local cf = CF(front + V3(spread * size.X * 0.28, 0, math.abs(spread) * 0.3)) * CFrame.Angles(0, rad(-spread * 32), rad(-spread * 16))
		buildNeck(b, root, look, i, cf, length, plan.neckWidth, plan.head * t.headSize)
	end

	local rear = (pitch * CF(0, size.Y * 0.05, size.Z * 0.44)).Position
	buildTail(b, root, look, CF(rear) * CFrame.Angles(rad(12), 0, 0), plan.tail * t.tailLength, plan.tailWidth)

	local span = plan.span * t.wingSpan * 0.76
	for _, side in { -1, 1 } do
		local at = (pitch * CF(side * size.X * 0.36, size.Y * 0.36, -size.Z * 0.16)).Position
		buildWing(b, root, look, side, 1, CF(at), span)
		if t.extraWings then
			buildWing(b, root, look, side, 2, CF(at + V3(0, -0.15, size.Z * 0.36)), span * 0.65)
		end
	end
	return height, size.Y * 0.5, size.Z + plan.tail * t.tailLength + plan.neck * t.neck
end

-- Serpents have no legs: a long body that loops through the air.
local function buildSerpent(b: Builder, look: Look): (number, number, number)
	local t = look.t
	local width = 2.1 * t.girth
	local height = 3.4
	b.root.cf = CF(0, height * b.scale, 0)
	b.root.part.CFrame = b.root.cf
	local root = b.root
	local length = 7
	local count = 9
	for i = 0, count do
		local a = i / count
		local at = V3(0, math.sin(a * math.pi) * 0.7, (a - 0.5) * length)
		ball(b, root, "Body", V3(width, width, 1.6), CF(at), t.main, look.skin)
		ball(b, root, "Belly", V3(width * 0.8, width * 0.8, 1.4), CF(at - V3(0, width * 0.14, 0)), t.belly, look.skin)
		if i % 2 == 1 and i ~= 3 then
			crest(b, root, look, CF(at + V3(0, width * 0.44, 0)), 0.95)
		end
	end
	spots(b, root, look, V3(0, 0.35, 0), V3(width * 1.05, width * 1.15, length))
	for i, z in { -length * 0.3, length * 0.32 } do
		for _, side in { -1, 1 } do
			buildLeg(b, root, look, side, i, CF(side * width * 0.38, -width * 0.2, z), 1.5, 0.6)
		end
	end
	buildNeck(b, root, look, 1, CF(0, 0.1, -length * 0.47), 2.6 * t.neck, width * 0.95, 1.1 * t.headSize)
	buildTail(b, root, look, CF(0, 0, length * 0.47) * CFrame.Angles(rad(6), 0, 0), 9 * t.tailLength, width * 0.95)
	for _, side in { -1, 1 } do
		buildWing(b, root, look, side, 1, CF(side * width * 0.38, width * 0.4 + 0.5, -length * 0.16), 6.4 * t.wingSpan)
		if t.extraWings then
			buildWing(b, root, look, side, 2, CF(side * width * 0.38, width * 0.4, length * 0.3), 3.4 * t.wingSpan)
		end
	end
	return height, width * 0.5 + 0.6, length + 9 * t.tailLength + 2.6 * t.neck
end

function DragonArt.Build(t: Dragon.Traits, scale: number?): Rig
	local s = (scale or 1) * t.size
	local model = Instance.new("Model")
	model.Name = "Dragon"
	local rootPart = Instance.new("Part")
	setup(rootPart, "Root", BLACK)
	rootPart.Transparency = 1
	rootPart.Size = V3(1, 1, 1)
	rootPart.Anchored = true
	rootPart.Parent = model
	model.PrimaryPart = rootPart

	local b: Builder = { model = model, scale = s, joints = {}, root = { part = rootPart, cf = CF() } }
	local look: Look = {
		t = t,
		skin = if t.element == "Stone" then Enum.Material.Slate elseif t.element == "Crystal" then Enum.Material.Glass else Enum.Material.SmoothPlastic,
		shine = if t.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		rng = Rng.new(t.detail),
	}
	local height, saddle, length
	if t.body == "Serpent" then
		height, saddle, length = buildSerpent(b, look)
	else
		height, saddle, length = buildStandard(b, look)
	end
	return { model = model, root = rootPart, joints = b.joints, height = height * s, saddle = saddle * s, length = length * s }
end

----------------------------------------------------------------------
-- Eggs. `look` is a public number unrelated to the dragon inside, so
-- nobody can peek at what an egg will hatch into.
----------------------------------------------------------------------
function DragonArt.BuildEgg(look: number, scale: number?): Model
	local rng = Rng.new(look)
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = "Egg"
	local base = Color3.fromHSV(rng:Next(), rng:Range(0.3, 0.7), rng:Range(0.75, 1))
	local mark = Color3.fromHSV(rng:Next(), rng:Range(0.5, 0.9), rng:Range(0.6, 1))
	local function egg(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
		local part = Instance.new("Part")
		setup(part, name, color, material)
		part.Size = size * s
		part.CFrame = cf.Rotation + cf.Position * s
		part.Anchored = true
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		part.Parent = model
		return part
	end
	model.PrimaryPart = egg("Shell", V3(2.4, 2.6, 2.4), CF(0, 1.3, 0), base)
	egg("Top", V3(2.05, 2.7, 2.05), CF(0, 1.75, 0), base)
	local style = rng:Int(1, 3)
	if style == 1 then
		for _ = 1, 9 do
			local yaw, pitch = rng:Range(0, math.pi * 2), rng:Range(-0.5, 0.9)
			local normal = V3(math.cos(yaw) * math.cos(pitch), math.sin(pitch), math.sin(yaw) * math.cos(pitch))
			local at = V3(0, 1.45, 0) + V3(normal.X * 1.13, normal.Y * 1.45, normal.Z * 1.13)
			local width = rng:Range(0.35, 0.75)
			egg("Mark", V3(width, width, 0.2), CFrame.lookAt(at, at + normal), mark)
		end
	elseif style == 2 then
		egg("Mark", V3(2.47, 0.35, 2.47), CF(0, 1.25, 0), mark)
		egg("Mark", V3(2.16, 0.3, 2.16), CF(0, 2.05, 0), mark)
	else
		egg("Mark", V3(1.75, 1.4, 1.75), CF(0, 2.5, 0), mark)
		egg("Mark", V3(2.1, 1.1, 2.1), CF(0, 0.55, 0), mark)
	end
	return model
end

return DragonArt
