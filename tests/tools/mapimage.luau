-- Dumps a top-down picture of the whole world as raw colours and heights.
-- Usage: lune run tests/tools/mapimage <out.json> [studs per pixel]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("../loader")
local WorldMap = Loader.Shared("WorldMap")
local map = WorldMap.New()
local per = tonumber(process.args[2]) or 12
local n = math.floor(10800 / per)
local rows = {}
local began = os.clock()
for j = 0, n - 1 do
	local row = {}
	for i = 0, n - 1 do
		local x, z = (i + 0.5) * per - 5400, (j + 0.5) * per - 5400
		local level, paint = WorldMap.Shape(map, x, z, 1)
		row[i + 1] = if level then { level, paint } else 0
	end
	rows[j + 1] = row
end
print(n * n .. " columns in " .. os.clock() - began .. "s")
local paints = {}
for i, p in WorldMap.Paints do
	paints[i] = { p.color:ToHex(), p.alt:ToHex() }
end
fs.writeFile(process.args[1], serde.encode("json", { n = n, per = per, rows = rows, paints = paints, islets = map.islets, pads = map.pads }))
