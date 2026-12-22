-- Starts the game and dumps the world's parts and the HUD to JSON, so they
-- can be drawn outside Roblox. Usage: lune run tests/tools/scene <out.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local out = process.args[1]
local Fake = require("../fakeroblox")
local Dragon = Fake.Shared("Dragon")
local WorldMap = Fake.Shared("WorldMap")

Fake.StartServer()
local ada = Fake.Join(101, "Ada")
Fake.StartClient(ada)
Fake.Advance(15)
Fake.Request(ada, "Hatch", 1)
local data = Fake.live[101]
data.Levels.Space, data.Levels.Nests, data.Coins = 3, 3, 12345
for i = 1, 6 do
	table.insert(data.Dragons, { u = data.NextUid, s = Dragon.NewSeed(i % 6 + 1, i * 919393) })
	data.NextUid += 1
end
for i = 1, 3 do
	data.Eggs[i] = { s = 5, l = i * 99, t = 1, r = 1800000000 + math.floor(Fake.now) + i * 40 - 60 }
end
for _, i in { 1, 2, 3 } do
	data.Book[Dragon.Bodies[i] .. "_" .. Dragon.Elements[i * 2].id] = true
	data.Book["r" .. i] = true
end
local home = WorldMap.LairSpot(ada:GetAttribute("Lair"))
local ben = Fake.Join(102, "Ben")
Fake.Advance(2)
Fake.Request(ada, "Ready")
local uid = data.Dragons[3].u
Fake.Request(ada, "Offer", uid, 500, 10)
Fake.Request(ben, "Hatch", 1)
Fake.Advance(9)
Fake.Request(ben, "Hatch", 1)
Fake.Request(ben, "Offer", 1, 200, 5)
-- Look at the lair, then the stable, so dragons in both get drawn.
Fake.camera.CFrame = require("@lune/roblox").CFrame.new(home / 2)
Fake.Advance(5)

-- Welds don't move anything out here, so follow them by hand.
for _, model in Fake.workspace.ClientDragons:GetChildren() do
	local at = {}
	for _, part in model:GetChildren() do
		local weld = part:FindFirstChildOfClass("Weld")
		if weld then
			part.CFrame = at[weld.Part0] * weld.C0
		end
		at[part] = part.CFrame
	end
end

local parts = {}
for _, root in { Fake.workspace.World, Fake.workspace.ClientDragons } do
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local cf = part.CFrame
			table.insert(parts, {
				shape = if part.ClassName == "WedgePart" then "wedge" elseif part:FindFirstChildOfClass("SpecialMesh") then "ball" elseif part.ClassName == "Part" and part.Shape.Name == "Cylinder" then "rod" else "box",
				size = { part.Size.X, part.Size.Y, part.Size.Z }, cf = { cf:GetComponents() },
				color = "#" .. part.Color:ToHex(), material = part.Material.Name,
			})
		end
	end
end
local heights = {}
local map = WorldMap.New(Fake.workspace:GetAttribute("MapSeed"))
for z = -1600, 1600, 16 do
	local row = {}
	for x = -1600, 1600, 16 do
		table.insert(row, { math.round(WorldMap.HeightAt(map, x, z)), WorldMap.BiomeAt(map, x, z) })
	end
	table.insert(heights, row)
end

-- HUD: one snapshot per open panel.
local function dump(item)
	local node = { class = item.ClassName, name = item.Name, children = {} }
	local function dim(u)
		return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset }
	end
	if item:IsA("GuiObject") then
		node.visible = item.Visible
		node.position, node.size = dim(item.Position), dim(item.Size)
		node.anchor = { item.AnchorPoint.X, item.AnchorPoint.Y }
		node.bg, node.bgT, node.order, node.z = "#" .. item.BackgroundColor3:ToHex(), item.BackgroundTransparency, item.LayoutOrder, item.ZIndex
		if item:IsA("TextLabel") or item:IsA("TextButton") then
			node.text, node.textSize, node.textColor = item.Text, item.TextSize, "#" .. item.TextColor3:ToHex()
			node.align, node.valign = (item.TextXAlignment or { Name = "Center" }).Name, (item.TextYAlignment or { Name = "Center" }).Name
			node.wrapped = item.TextWrapped
		end
	elseif item.ClassName == "UIListLayout" then
		node.horizontal = item.FillDirection ~= nil and item.FillDirection.Name == "Horizontal"
		node.padding, node.h, node.v = item.Padding.Offset, (item.HorizontalAlignment or { Name = "Left" }).Name, (item.VerticalAlignment or { Name = "Top" }).Name
	elseif item.ClassName == "UICorner" then
		node.radius = item.CornerRadius.Offset
	elseif item.ClassName == "UIStroke" then
		node.color, node.thickness, node.border = "#" .. item.Color:ToHex(), item.Thickness, item.ApplyStrokeMode.Name == "Border"
	elseif item.ClassName == "UIScale" then
		node.scale = item.Scale
	end
	for _, child in item:GetChildren() do
		if child.ClassName ~= "Model" and child.ClassName ~= "Camera" then
			table.insert(node.children, dump(child))
		end
	end
	return node
end
local hud = ada.PlayerGui.HUD
Fake.Advance(15)
Fake.Request(ada, "Hatch", 1)
Fake.Advance(1)
local screens = { { name = "reveal", root = dump(hud) } }
Fake.Advance(15)
for _, name in { "Dragons", "Rent", "Lair", "Book" } do
	for _, item in hud:GetDescendants() do
		if item:IsA("TextButton") and item.Text == name then
			Fake.Fire(item, "Activated")
		end
	end
	Fake.Advance(1.2)
	table.insert(screens, { name = name, root = dump(hud) })
end
fs.writeFile(out, serde.encode("json", { parts = parts, heights = heights, home = { home.X, home.Y, home.Z }, screens = screens }))
print(#parts .. " parts")
