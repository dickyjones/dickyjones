-- Builds the world as a player's computer would and dumps the boxes to JSON,
-- so it can be drawn outside Roblox. Usage:
--   lune run tests/tools/vista <out.json> <x> <z> [views]
-- views is JSON: { { x, z, up, look x, look z, look up }, ... }, with "up"
-- measured from the ground there.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("../loader")
local WorldMap, Land, Scatter = Loader.Shared("WorldMap"), Loader.Shared("Land"), Loader.Shared("Scatter")
local map = WorldMap.New()
local x, z, reach = tonumber(process.args[2]) or 0, tonumber(process.args[3]) or 0, 1
local views = {}
for i, v in serde.decode("json", process.args[4] or "[]") do
	views[i] = { v[1], WorldMap.GroundAt(map, v[1], v[2]) + v[3], v[2], v[4], WorldMap.GroundAt(map, v[4], v[5]) + v[6], v[5], v[7] }
end
local out, counts, props = {}, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
local function put(boxes)
	for _, b in boxes do
		table.insert(out, { b.x, b.y, b.z, b.sx, b.sy, b.sz, b.color:ToHex(), if b.material and b.material.Name == "Neon" then 1 else 0, b.clear or 0 })
	end
end
local began = os.clock()
for _, chunk in Land.Chunks(map) do
	local lod = Land.Detail(Land.Distance(chunk[1], chunk[2], x, z), reach)
	local boxes = Land.Chunk(map, chunk[1], chunk[2], lod)
	counts[lod] += #boxes
	put(boxes)
	if lod <= 2 then
		local art = {}
		for _, prop in Scatter.InChunk(map, chunk[1], chunk[2]) do
			if lod == 1 or prop.tall then
				Scatter.Draw(prop, lod == 2, art)
			end
		end
		props[lod] += #art
		put(art)
	end
end
local Landmarks, giants = Loader.Shared("Landmarks"), {}
for i = 1, Landmarks.Count do
	local boxes = Landmarks.Draw(map, i)
	giants[i] = #boxes
	put(boxes)
end
print("landmarks:", table.concat(giants, " "))
print("ground:", table.concat(counts, " "), "props:", table.concat(props, " "), "seconds:", os.clock() - began)
fs.writeFile(process.args[1], serde.encode("json", { boxes = out, views = views }))
