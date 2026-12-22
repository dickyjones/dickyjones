-- Dumps the island as a height and biome grid. Usage: lune run tests/tools/map <out.json> [seed]
local process = require("@lune/process")
local WorldMap = require("../loader").Shared("WorldMap")
local map = WorldMap.New(tonumber(process.args[2]) or 77)
local rows = {}
for z = -1600, 1596, 4 do
	local row = {}
	for x = -1600, 1596, 4 do
		table.insert(row, `[{math.round(WorldMap.HeightAt(map, x, z) * 10) / 10},{WorldMap.BiomeAt(map, x, z)}]`)
	end
	table.insert(rows, "[" .. table.concat(row, ",") .. "]")
end
require("@lune/fs").writeFile(process.args[1], "[" .. table.concat(rows, ",") .. "]")
