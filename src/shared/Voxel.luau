-- A little voxel sculptor. Shapes are drawn into a grid of cubes, then the
-- cubes are merged into as few boxes as possible. Everything blocky in the
-- game (dragons, eggs, caves, statues) comes through here.
--
-- Cube centres sit on whole multiples of the cube size, so a shape centred
-- on 0 comes out the same on both sides.
local Voxel = {}
Voxel.__index = Voxel

export type Paint = { color: Color3, material: Enum.Material }
export type Box = { center: Vector3, size: Vector3, paint: Paint }
export type Grid = typeof(setmetatable({} :: { size: number, cells: { [number]: Paint } }, Voxel))

local V3 = Vector3.new
local floor = math.floor

-- One number per cube: 11 bits an axis.
local ROW, LAYER, HALF = 2048, 2048 * 2048, 1024
local function pack(x: number, y: number, z: number): number
	return (y + HALF) * LAYER + (x + HALF) * ROW + (z + HALF)
end
local function unpackCell(key: number): (number, number, number)
	return floor(key / ROW) % ROW - HALF, floor(key / LAYER) - HALF, key % ROW - HALF
end
local NEIGHBOURS = { 1, -1, ROW, -ROW, LAYER, -LAYER }

function Voxel.New(size: number): Grid
	return setmetatable({ size = size, cells = {} }, Voxel)
end

local function snap(n: number): number
	return floor(n + 0.5)
end

-- mode: "add" (default), "paint" (recolours cubes that are already there) or
-- "cut" (removes them).
local function put(self: Grid, key: number, paint: Paint?, mode: string?)
	if mode == "cut" then
		self.cells[key] = nil
	elseif mode ~= "paint" or self.cells[key] then
		self.cells[key] = paint :: Paint
	end
end

-- One cube, by whole-number position.
function Voxel.Cube(self: Grid, x: number, y: number, z: number, paint: Paint?, mode: string?)
	put(self, pack(x, y, z), paint, mode)
end

-- A block from corner to corner, by whole-number position.
function Voxel.Block(self: Grid, x1: number, y1: number, z1: number, x2: number, y2: number, z2: number, paint: Paint?, mode: string?)
	for x = math.min(x1, x2), math.max(x1, x2) do
		for y = math.min(y1, y2), math.max(y1, y2) do
			for z = math.min(z1, z2), math.max(z1, z2) do
				put(self, pack(x, y, z), paint, mode)
			end
		end
	end
end

-- A rounded box. `power` 2 is an egg shape; higher is squarer.
function Voxel.Round(self: Grid, cf: CFrame, size: Vector3, power: number, paint: Paint?, mode: string?)
	local s = self.size
	local hx, hy, hz = math.max(size.X / 2, s * 0.51), math.max(size.Y / 2, s * 0.51), math.max(size.Z / 2, s * 0.51)
	local px, py, pz, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	local ex = math.abs(r00) * hx + math.abs(r01) * hy + math.abs(r02) * hz
	local ey = math.abs(r10) * hx + math.abs(r11) * hy + math.abs(r12) * hz
	local ez = math.abs(r20) * hx + math.abs(r21) * hy + math.abs(r22) * hz
	for x = snap((px - ex) / s), snap((px + ex) / s) do
		local dx = x * s - px
		for y = snap((py - ey) / s), snap((py + ey) / s) do
			local dy = y * s - py
			for z = snap((pz - ez) / s), snap((pz + ez) / s) do
				local dz = z * s - pz
				local a = math.abs(r00 * dx + r10 * dy + r20 * dz) / hx
				local b = math.abs(r01 * dx + r11 * dy + r21 * dz) / hy
				local c = math.abs(r02 * dx + r12 * dy + r22 * dz) / hz
				if a < 1 and b < 1 and c < 1 and a ^ power + b ^ power + c ^ power <= 1 then
					put(self, pack(x, y, z), paint, mode)
				end
			end
		end
	end
end

-- A line of cubes, `thick` cubes across.
function Voxel.Line(self: Grid, from: Vector3, to: Vector3, thick: number, paint: Paint?)
	local s = self.size
	local steps = math.max(1, math.ceil((to - from).Magnitude / s * 1.5))
	local low = -floor((thick - 1) / 2)
	for i = 0, steps do
		local at = from:Lerp(to, i / steps)
		local x, y, z = snap(at.X / s), snap(at.Y / s), snap(at.Z / s)
		self:Block(x + low, y + low, z + low, x + low + thick - 1, y + low + thick - 1, z + low + thick - 1, paint)
	end
end

-- A flat triangle lying in the XZ plane, one cube thick, at the height of `a`.
function Voxel.Triangle(self: Grid, a: Vector3, b: Vector3, c: Vector3, paint: Paint?)
	local s = self.size
	local y = snap(a.Y / s)
	local function side(p: Vector3, q: Vector3, x: number, z: number): number
		return (q.X - p.X) * (z - p.Z) - (q.Z - p.Z) * (x - p.X)
	end
	for ix = snap(math.min(a.X, b.X, c.X) / s), snap(math.max(a.X, b.X, c.X) / s) do
		for iz = snap(math.min(a.Z, b.Z, c.Z) / s), snap(math.max(a.Z, b.Z, c.Z) / s) do
			local x, z = ix * s, iz * s
			local d1, d2, d3 = side(a, b, x, z), side(b, c, x, z), side(c, a, x, z)
			if (d1 >= 0 and d2 >= 0 and d3 >= 0) or (d1 <= 0 and d2 <= 0 and d3 <= 0) then
				put(self, pack(ix, y, iz), paint)
			end
		end
	end
end

-- Merges the cubes into boxes. Cubes nobody can see may end up inside any
-- box, which keeps the count down.
function Voxel.Boxes(self: Grid): { Box }
	local cells, s = self.cells, self.size
	local keys = {}
	local hidden: { [number]: boolean } = {}
	for key in cells do
		local buried = true
		for _, step in NEIGHBOURS do
			if not cells[key + step] then
				buried = false
				break
			end
		end
		if buried then
			hidden[key] = true
		else
			table.insert(keys, key)
		end
	end
	table.sort(keys)

	local done: { [number]: boolean } = {}
	local boxes: { Box } = {}
	for _, first in keys do
		if done[first] then
			continue
		end
		local paint = cells[first]
		local function free(key: number): boolean
			return hidden[key] or (cells[key] == paint and not done[key])
		end
		-- Grow along Z, then X, then Y.
		local lz, lx, ly = 1, 1, 1
		while free(first + lz) do
			lz += 1
		end
		local function sheet(from: number, wide: number): boolean
			for i = 0, wide - 1 do
				for j = 0, lz - 1 do
					if not free(from + i * ROW + j) then
						return false
					end
				end
			end
			return true
		end
		while sheet(first + lx * ROW, 1) do
			lx += 1
		end
		while sheet(first + ly * LAYER, lx) do
			ly += 1
		end
		for y = 0, ly - 1 do
			for x = 0, lx - 1 do
				for z = 0, lz - 1 do
					done[first + y * LAYER + x * ROW + z] = true
				end
			end
		end
		local x, y, z = unpackCell(first)
		table.insert(boxes, {
			center = V3(x + (lx - 1) / 2, y + (ly - 1) / 2, z + (lz - 1) / 2) * s,
			size = V3(lx, ly, lz) * s,
			paint = paint,
		})
	end
	return boxes
end

return Voxel
