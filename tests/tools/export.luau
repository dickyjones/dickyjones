-- Writes a sheet of dragons (and eggs) to a JSON file so they can be drawn
-- outside Roblox. Usage: lune run tests/tools/export <out.json> [first] [mode]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("../loader")
local Dragon = Loader.Shared("Dragon")
local Art = Loader.Shared("DragonArt")
local Anim = Loader.Shared("DragonAnim")

local first = tonumber(process.args[2]) or 1
local mode = process.args[3] or "idle"

local function dump(model)
	local parts = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			table.insert(parts, {
				shape = if part.ClassName == "WedgePart" then "wedge" elseif part:FindFirstChildOfClass("SpecialMesh") then "ball" elseif part.ClassName == "Part" and part.Shape.Name == "Cylinder" then "rod" else "box",
				size = { part.Size.X, part.Size.Y, part.Size.Z },
				cf = { part.CFrame:GetComponents() },
				color = "#" .. part.Color:ToHex(),
				material = part.Material.Name,
			})
		end
	end
	return parts
end

-- Joints only move parts inside Roblox, so apply them by hand here.
local function pose(rig)
	Anim.Step(rig, 0.6, mode)
	local world = { [rig.root:GetFullName()] = rig.root.CFrame }
	local id = 0
	for _, part in rig.model:GetChildren() do
		id += 1
		part.Name ..= "#" .. id
	end
	world = { [rig.root.Name] = rig.root.CFrame }
	for _, part in rig.model:GetChildren() do
		local weld = part:FindFirstChildOfClass("Weld")
		if weld then
			part.CFrame = world[weld.Part0.Name] * weld.C0
			world[part.Name] = part.CFrame
		end
	end
end

local sheet = {}
if mode == "eggs" then
	for i = 1, 12 do
		table.insert(sheet, { title = "egg " .. i, parts = dump(Art.BuildEgg(first + i * 77)) })
	end
	fs.writeFile(process.args[1], serde.encode("json", sheet))
	return
end
for i = 0, 11 do
	local n = first + i
	local seed = Dragon.NewSeed(i % 6 + 1, (n * 7919421) % Dragon.MaxBase)
	local t = Dragon.FromSeed(seed)
	local rig = Art.Build(t)
	pose(rig)
	table.insert(sheet, { title = `{t.name} | {Dragon.Rarities[t.rarity].name} {t.element} {t.body}`, parts = dump(rig.model) })
end
fs.writeFile(process.args[1], serde.encode("json", sheet))
print("ok", #sheet[1].parts)
