-- Turns columns of ground into as few boxes as possible, one chunk at a
-- time. `lod` 1 is every column; 2, 3 and 4 use columns twice, four and
-- eight times as wide, for land that's further off.
local WorldMap = require(script.Parent.WorldMap)

local Land = {}

-- Centre, size, colour. `soft` boxes can be walked through.
export type Box = {
	x: number, y: number, z: number, sx: number, sy: number, sz: number,
	color: Color3, material: Enum.Material?, soft: boolean?,
}

local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local STEP, CELL, SIZE = WorldMap.Step, WorldMap.Cell, WorldMap.ChunkSize
local COARSE = { 1, 1, 2, 4 } -- far-off land goes up in bigger steps
local P = WorldMap.P

function Land.Chunk(map: WorldMap.Map, cx: number, cz: number, lod: number, breathe: (() -> ())?): { Box }
	local scale = 2 ^ (lod - 1)
	local n = WorldMap.Chunk // scale
	local wide = n + 2 -- one extra column all round
	local size = CELL * scale
	local coarse = COARSE[lod]
	local x0, z0 = cx * SIZE, cz * SIZE

	local levels: { number } = table.create(wide * wide, -99)
	local paints: { number } = table.create(wide * wide, 0)
	local unders: { [number]: number } = {}
	local any = false
	for i = 0, wide - 1 do
		local x = x0 + (i - 0.5) * size
		for j = 0, wide - 1 do
			local z = z0 + (j - 0.5) * size
			local level, paint, under = WorldMap.Shape(map, x, z, scale)
			if level then
				local at = i * wide + j + 1
				if level < 0 and lod >= 3 then
					paint = P.shallows
				elseif level > 0 then
					level = max(1, floor(level / coarse + 0.5) * coarse)
				end
				levels[at], paints[at] = level, paint
				if under then
					unders[at] = min(under, level - coarse)
				end
				any = true
			end
		end
		if breathe then
			breathe()
		end
	end
	local boxes: { Box } = {}
	if not any then
		return boxes
	end

	-- One number per look: the paint, and which of its shades.
	local looks: { number } = table.create(wide * wide, 0)
	for i = 1, n do
		for j = 1, n do
			local at = i * wide + j + 1
			local level = levels[at]
			if level > -99 then
				local drop = level - min(levels[at - wide], levels[at + wide], levels[at - 1], levels[at + 1])
				local shade = if drop >= 3 * coarse and drop < 60 then 2 elseif (level // coarse) % 2 == 1 then 1 else 0
				looks[at] = paints[at] * 3 + shade
			end
		end
	end

	for i = 1, n do
		for j = 1, n do
			local at = i * wide + j + 1
			local look, level, under = looks[at], levels[at], unders[at]
			if look == 0 then
				continue
			end
			local long, across = 1, 1
			while j + long <= n and looks[at + long] == look and levels[at + long] == level and unders[at + long] == under do
				long += 1
			end
			while i + across <= n do
				local row, same = at + across * wide, true
				for k = row, row + long - 1 do
					if looks[k] ~= look or levels[k] ~= level or unders[k] ~= under then
						same = false
						break
					end
				end
				if not same then
					break
				end
				across += 1
			end
			-- Reach down past the lowest neighbour so there are no gaps.
			local low = level
			for a = at - wide, at + across * wide, wide do
				for k = a - 1, a + long do
					low = min(low, levels[k])
					if a >= at and a < at + across * wide and k >= at and k - a < long and k >= a then
						looks[k] = 0
					end
				end
			end
			local top = WorldMap.LevelTop(level)
			local bottom
			if under then
				bottom = under * STEP
			else
				bottom = (max(low, -3) - 1) * STEP
				-- The next chunk along may be drawn more coarsely.
				if i == 1 or j == 1 or i + across > n or j + long > n then
					bottom -= 12 + 12 * scale
				end
				bottom = max(bottom, WorldMap.SeaBed - 4)
			end
			local paint = WorldMap.Paints[look // 3]
			local shade = look % 3
			table.insert(boxes, {
				x = x0 + (i - 1 + across / 2) * size, y = (top + bottom) / 2, z = z0 + (j - 1 + long / 2) * size,
				sx = across * size, sy = top - bottom, sz = long * size,
				color = if shade == 2 then paint.cliff elseif shade == 1 then paint.alt else paint.color,
				material = paint.material,
			})
		end
		if breathe then
			breathe()
		end
	end
	return boxes
end

-- How finely to draw a chunk that far from the player: 0 for not at all.
function Land.Detail(distance: number, reach: number): number
	return if distance < 480 * reach then 1 elseif distance < 1150 * reach then 2 elseif distance < 2700 * reach then 3 else 4
end

-- Studs from a point to the nearest edge of a chunk.
function Land.Distance(cx: number, cz: number, x: number, z: number): number
	local dx = max(cx * SIZE - x, 0, x - (cx + 1) * SIZE)
	local dz = max(cz * SIZE - z, 0, z - (cz + 1) * SIZE)
	return math.sqrt(dx * dx + dz * dz)
end

-- Every chunk with something in it.
function Land.Chunks(map: WorldMap.Map): { { number } }
	local found = {}
	local span = math.ceil(WorldMap.Limit / SIZE)
	for cx = -span, span - 1 do
		for cz = -span, span - 1 do
			local solid = false
			for i = 0, 3 do
				for j = 0, 3 do
					if WorldMap.Shape(map, (cx + (i + 0.5) / 4) * SIZE, (cz + (j + 0.5) / 4) * SIZE, 1) then
						solid = true
						break
					end
				end
				if solid then
					break
				end
			end
			if solid then
				table.insert(found, { cx, cz })
			end
		end
	end
	return found
end

return Land
