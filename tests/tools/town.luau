-- Dumps the server's own parts (the town, yards and perches) with the land
-- round them, to be drawn outside Roblox.
--   lune run tests/tools/town <out.json> [views json, real heights]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Fake = require("../fakeroblox")
local Town = Fake.Module("Town")
Town.Init()
local Land, WorldMap, Scatter, Landmarks = Fake.Shared("Land"), Fake.Shared("WorldMap"), Fake.Shared("Scatter"), Fake.Shared("Landmarks")
local out, parts = {}, 0
for _, part in Fake.workspace.World:GetDescendants() do
	if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "SeaFloor" and part.Name ~= "Spill" then
		local cf = part.CFrame
		local c = { cf:GetComponents() }
		table.insert(out, { cf.X, cf.Y, cf.Z, part.Size.X, part.Size.Y, part.Size.Z, part.Color:ToHex(), if part.Material.Name == "Neon" then 1 else 0, part.Transparency, { c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12] } })
		parts += 1
	end
end
local function put(boxes)
	for _, b in boxes do
		table.insert(out, { b.x, b.y, b.z, b.sx, b.sy, b.sz, b.color:ToHex(), if b.material and b.material.Name == "Neon" then 1 else 0, b.clear or 0 })
	end
end
for _, chunk in Land.Chunks(Town.Map) do
	if chunk[1] < -1 or chunk[1] > 0 or chunk[2] < -1 or chunk[2] > 0 then
		local lod = Land.Detail(Land.Distance(chunk[1], chunk[2], 0, 0), 1)
		put(Land.Chunk(Town.Map, chunk[1], chunk[2], lod))
	end
end
for i = 1, Landmarks.Count do
	put(Landmarks.Draw(Town.Map, i))
end
print(parts, "server parts")
fs.writeFile(process.args[1], serde.encode("json", { boxes = out, views = serde.decode("json", process.args[2] or "[]") }))
