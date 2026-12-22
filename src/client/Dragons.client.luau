-- Draws every dragon and egg on this player's screen. The server only places
-- invisible tagged anchors and sets attributes on characters:
--   DragonAnchor  dragons in lairs, in the wild and at the stable
--   EggAnchor     eggs lying about and on nests
--   RideSeed / LootSeed / EggLook  what a character is riding or carrying
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dragon = require(Shared:WaitForChild("Dragon"))
local DragonArt = require(Shared:WaitForChild("DragonArt"))
local DragonAnim = require(Shared:WaitForChild("DragonAnim"))
local WorldMap = require(Shared:WaitForChild("WorldMap"))
local Format = require(Shared:WaitForChild("Format"))
local Config = require(Shared:WaitForChild("Config"))

local SHOW, HIDE = 340, 400 -- studs from the camera
local ANIMATE = 220
local WILD_SPEED = 7

local folder = Instance.new("Folder")
folder.Name = "ClientDragons"
folder.Parent = workspace

local map: WorldMap.Map? = nil
local function groundAt(x: number, z: number, fallback: number): number
	if not map then
		local seed = workspace:GetAttribute("MapSeed")
		if not seed then
			return fallback
		end
		map = WorldMap.New(seed)
	end
	return WorldMap.GroundAt(map :: WorldMap.Map, x, z)
end

local function make(className: string, props: { [string]: any }): any
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	inst.Parent = props.Parent
	return inst
end

----------------------------------------------------------------------
-- Labels and sparkle
----------------------------------------------------------------------
local function label(adornee: BasePart, height: number, distance: number, lines: { { text: string, color: Color3, size: number } }): BillboardGui
	local total = 0
	for _, line in lines do
		total += line.size
	end
	local gui = make("BillboardGui", {
		Name = "Label", Adornee = adornee, StudsOffsetWorldSpace = Vector3.new(0, height, 0),
		Size = UDim2.fromOffset(280, total + 4), MaxDistance = distance, LightInfluence = 0, Parent = adornee,
	})
	local y = 0
	for index, line in lines do
		make("TextLabel", {
			Name = "Line" .. index, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, line.size),
			BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextSize = line.size - 3, Text = line.text,
			TextColor3 = line.color, TextStrokeTransparency = 0.3, TextStrokeColor3 = Color3.fromRGB(30, 25, 50), Parent = gui,
		})
		y += line.size
	end
	return gui
end

local ELEMENT_SPARKLE = {
	Ember = "rbxasset://textures/particles/fire_main.dds",
	Shadow = "rbxasset://textures/particles/smoke_main.dds",
	Stone = "rbxasset://textures/particles/smoke_main.dds",
}

local function sparkle(parent: Instance, color: Color3, rate: number, size: number, texture: string?)
	make("ParticleEmitter", {
		Texture = texture or "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(color), Rate = rate, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180), LightEmission = 0.7,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Parent = parent,
	})
end

local function buildDragon(seed: number, scale: number): (DragonArt.Rig, Dragon.Traits)
	local traits = Dragon.FromSeed(seed)
	local rig = DragonArt.Build(traits, scale)
	if traits.rarity >= 3 then
		sparkle(rig.root, traits.accent, 3 + traits.rarity * 2, 0.9 * scale, ELEMENT_SPARKLE[traits.element])
	end
	rig.model.Parent = folder
	return rig, traits
end

----------------------------------------------------------------------
-- Dragons standing in the world
----------------------------------------------------------------------
type Standing = { anchor: BasePart, rig: DragonArt.Rig?, position: Vector3, yaw: number, phase: number }
local standing: { [Instance]: Standing } = {}

local function addDragon(anchor: Instance)
	if not anchor:IsA("BasePart") or not anchor:IsDescendantOf(workspace) then
		return
	end
	local _, yaw = anchor.CFrame:ToOrientation()
	standing[anchor] = { anchor = anchor, position = anchor.Position, yaw = yaw, phase = math.random() * 50 }
end

local function removeDragon(anchor: Instance)
	local item = standing[anchor]
	if item then
		if item.rig then
			item.rig.model:Destroy()
		end
		standing[anchor] = nil
	end
end

local function showDragon(item: Standing)
	local anchor = item.anchor
	local seed, kind = anchor:GetAttribute("Seed"), anchor:GetAttribute("Kind")
	if not seed then
		return
	end
	local rig, traits = buildDragon(seed, if kind == "Wild" then 1.15 else 0.8)
	item.rig = rig
	rig.root.CFrame = CFrame.new(item.position + Vector3.new(0, rig.height, 0)) * CFrame.Angles(0, item.yaw, 0)
	DragonAnim.Step(rig, 0, "idle")
	local rarity = Dragon.Rarities[traits.rarity]
	local lines = {
		{ text = traits.name, color = Color3.new(1, 1, 1), size = 25 },
		{ text = `{rarity.name} {traits.element} {traits.body}`, color = rarity.color, size = 22 },
	}
	if kind == "Lair" then
		table.insert(lines, { text = `+{Format.Number(traits.income)} coins/s`, color = Color3.fromRGB(255, 220, 110), size = 20 })
	else
		table.insert(lines, { text = `Speed {traits.speed}   Power {traits.power}`, color = Color3.fromRGB(190, 225, 255), size = 20 })
	end
	local price = anchor:GetAttribute("Price")
	if price then
		table.insert(lines, { text = `For rent: {Format.Number(price)} coins`, color = Color3.fromRGB(140, 255, 160), size = 22 })
	end
	label(rig.root, rig.saddle + 7, if kind == "Wild" then 130 else 60, lines)
end

local function stepDragon(item: Standing, dt: number, now: number, camera: Vector3, canBuild: boolean): boolean
	local anchor = item.anchor
	local kind = anchor:GetAttribute("Kind")
	local goal = anchor.Position
	local mode = "idle"
	if kind == "Wild" then
		local flat = (goal - item.position) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 120 then
			item.position = goal
		elseif flat.Magnitude > 0.5 then
			mode = "walk"
			local step = flat.Unit * math.min(flat.Magnitude, WILD_SPEED * dt)
			local x, z = item.position.X + step.X, item.position.Z + step.Z
			-- Up and down the steps without popping.
			local y = item.position.Y
			item.position = Vector3.new(x, y + (groundAt(x, z, goal.Y) - y) * math.min(1, dt * 8), z)
			local wanted = math.atan2(-flat.X, -flat.Z)
			local turn = (wanted - item.yaw + math.pi) % (math.pi * 2) - math.pi
			item.yaw += turn * math.min(1, dt * 3)
		end
	else
		item.position = goal
	end

	local distance = (item.position - camera).Magnitude
	if item.rig and distance > HIDE then
		item.rig.model:Destroy()
		item.rig = nil
	elseif not item.rig and distance < SHOW and canBuild then
		showDragon(item)
		canBuild = false
	end
	local rig = item.rig
	if rig and (distance < ANIMATE or mode == "walk") then
		rig.root.CFrame = CFrame.new(item.position + Vector3.new(0, rig.height, 0)) * CFrame.Angles(0, item.yaw, 0)
		DragonAnim.Step(rig, now + item.phase, mode)
	end
	return canBuild
end

----------------------------------------------------------------------
-- Eggs
----------------------------------------------------------------------
type EggItem = { anchor: BasePart, model: Model?, timer: TextLabel? }
local eggs: { [Instance]: EggItem } = {}
local STRAW = Color3.fromRGB(190, 150, 90)

local function showEgg(item: EggItem)
	local anchor = item.anchor
	local kind = anchor:GetAttribute("Kind")
	local model = DragonArt.BuildEgg(anchor:GetAttribute("Look") or 1, if kind == "Nest" then 1.35 else 1.1)
	model:PivotTo(anchor.CFrame * CFrame.new(0, if kind == "Nest" then 2 else 1.7, 0))
	if kind ~= "Dropped" then
		for i = 1, 4 do
			local twig = make("Part", {
				Name = "Twig", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
				Size = Vector3.new(4.4, 0.9, 1.1), Color = STRAW:Lerp(Color3.fromRGB(120, 85, 50), (i % 2) / 3), Material = Enum.Material.SmoothPlastic, Parent = model,
			})
			twig.CFrame = anchor.CFrame * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0.55, 0.45, 1.65)
		end
	end
	local shell = model.PrimaryPart :: BasePart
	if kind == "Nest" then
		local gui = label(shell, 3.6, 70, { { text = "", color = Color3.new(1, 1, 1), size = 28 } })
		item.timer = gui:FindFirstChild("Line1") :: TextLabel
	else
		-- A twinkle, so sharp eyes can spot them from the air.
		local biome = Config.Biomes[anchor:GetAttribute("Biome") or 1]
		sparkle(shell, if kind == "Cave" then Color3.fromRGB(255, 120, 220) else biome.color, 9, 1.6)
		local light = make("PointLight", { Color = biome.color, Range = 12, Brightness = 1, Parent = shell })
		light.Shadows = false
	end
	model.Parent = folder
	item.model = model
end

local function removeEgg(anchor: Instance)
	local item = eggs[anchor]
	if item then
		if item.model then
			item.model:Destroy()
		end
		eggs[anchor] = nil
	end
end

local function stepEgg(item: EggItem, now: number, camera: Vector3)
	local anchor = item.anchor
	local distance = (anchor.Position - camera).Magnitude
	if item.model and distance > HIDE then
		item.model:Destroy()
		item.model, item.timer = nil, nil
	elseif not item.model and distance < SHOW then
		showEgg(item)
	end
	local readyAt = anchor:GetAttribute("ReadyAt")
	if item.model and readyAt then
		local left = math.ceil(readyAt - workspace:GetServerTimeNow())
		local timer = item.timer
		if timer then
			timer.Text = if left > 0 then Format.Time(left) else "Ready to hatch!"
			timer.TextColor3 = if left > 0 then Color3.new(1, 1, 1) else Color3.fromRGB(255, 225, 90)
		end
		if left <= 0 and distance < ANIMATE then
			local shake = math.max(0, math.sin(now * 3)) * math.sin(now * 40) * 0.09
			item.model:PivotTo(anchor.CFrame * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, shake))
		end
	end
end

----------------------------------------------------------------------
-- What characters are riding and carrying
----------------------------------------------------------------------
type Carried = {
	rideSeed: number?, ride: DragonArt.Rig?,
	lootSeed: number?, loot: DragonArt.Rig?, tag: Instance?, glow: Instance?,
	eggLook: number?, egg: Model?,
}
local carried: { [Player]: Carried } = {}

local function clearCarried(item: Carried)
	if item.ride then
		item.ride.model:Destroy()
	end
	if item.loot then
		item.loot.model:Destroy()
	end
	if item.egg then
		item.egg:Destroy()
	end
	if item.tag then
		item.tag:Destroy()
	end
	if item.glow then
		item.glow:Destroy()
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function stepCarried(player: Player, now: number)
	local item = carried[player]
	if not item then
		item = {} :: Carried
		carried[player] = item
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rideSeed = root and (character :: Model):GetAttribute("RideSeed")
	local lootSeed = root and (character :: Model):GetAttribute("LootSeed")
	local eggLook = root and (character :: Model):GetAttribute("EggLook")

	if rideSeed ~= item.rideSeed then
		if item.ride then
			item.ride.model:Destroy()
			item.ride = nil
		end
		item.rideSeed = rideSeed
		if rideSeed then
			local rig = buildDragon(rideSeed, 1)
			item.ride = rig;
			-- Flight.client uses this to keep the dragon's feet off the floor.
			(character :: Model):SetAttribute("RideClearance", rig.height + rig.saddle + 0.9)
		end
	end
	if lootSeed ~= item.lootSeed then
		if item.loot then
			item.loot.model:Destroy()
			item.loot = nil
		end
		if item.tag then
			item.tag:Destroy()
			item.tag = nil
		end
		if item.glow then
			item.glow:Destroy()
			item.glow = nil
		end
		item.lootSeed = lootSeed
		if lootSeed and root then
			item.loot = buildDragon(lootSeed, 0.42)
			local tag = label(root, 8.5, 1000, { { text = "THIEF!", color = Color3.fromRGB(255, 80, 80), size = 34 } })
			tag.AlwaysOnTop = true
			item.tag = tag
			item.glow = make("Highlight", {
				Adornee = character, FillColor = Color3.fromRGB(255, 60, 60), FillTransparency = 0.6,
				OutlineColor = Color3.fromRGB(255, 200, 80), Parent = folder,
			})
		end
	end
	if eggLook ~= item.eggLook then
		if item.egg then
			item.egg:Destroy()
			item.egg = nil
		end
		item.eggLook = eggLook
		if eggLook then
			local egg = DragonArt.BuildEgg(eggLook, 0.75)
			egg.Parent = folder
			item.egg = egg
		end
	end

	if not root then
		return
	end
	local rig = item.ride
	if rig then
		rig.root.CFrame = root.CFrame * CFrame.new(0, -(rig.saddle + 0.9), 0.3)
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		rayParams.FilterDescendantsInstances = { character :: Model, folder }
		local hit = workspace:Raycast(rig.root.Position, Vector3.new(0, -(rig.height + 3), 0), rayParams)
		DragonAnim.Step(rig, now, if not hit then "fly" elseif speed > 3 then "walk" else "idle")
	end
	if item.loot then
		item.loot.root.CFrame = root.CFrame * CFrame.new(0, 3.4 + item.loot.height, 0.4)
		DragonAnim.Step(item.loot, now * 1.6, "fly")
	end
	if item.egg then
		-- Riders hold it in front of them, everyone else on their head.
		item.egg:PivotTo(root.CFrame * (if rig then CFrame.new(0, 0.6, -1.7) else CFrame.new(0, 3.5, 0)))
	end
end

Players.PlayerRemoving:Connect(function(player)
	local item = carried[player]
	if item then
		clearCarried(item)
		carried[player] = nil
	end
end)

----------------------------------------------------------------------
CollectionService:GetInstanceAddedSignal("DragonAnchor"):Connect(addDragon)
CollectionService:GetInstanceRemovedSignal("DragonAnchor"):Connect(removeDragon)
for _, anchor in CollectionService:GetTagged("DragonAnchor") do
	addDragon(anchor)
end
local function addEgg(anchor: Instance)
	if anchor:IsA("BasePart") and anchor:IsDescendantOf(workspace) then
		eggs[anchor] = { anchor = anchor }
	end
end
CollectionService:GetInstanceAddedSignal("EggAnchor"):Connect(addEgg)
CollectionService:GetInstanceRemovedSignal("EggAnchor"):Connect(removeEgg)
for _, anchor in CollectionService:GetTagged("EggAnchor") do
	addEgg(anchor)
end

local time = 0
RunService.RenderStepped:Connect(function(dt)
	time += dt
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local canBuild = true -- at most one new dragon a frame, so nothing stutters
	for _, item in standing do
		canBuild = stepDragon(item, dt, time, eye, canBuild)
	end
	for _, item in eggs do
		stepEgg(item, time, eye)
	end
	for _, player in Players:GetPlayers() do
		stepCarried(player, time)
	end
end)
