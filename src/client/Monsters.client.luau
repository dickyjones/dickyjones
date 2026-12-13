-- Draws and animates every monster locally. The server only places
-- invisible anchors (tagged "MonsterAnchor"); here each one gets a cute
-- model that hops around its anchor. Stolen monsters ride behind thieves.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local MonsterArt = require(Shared:WaitForChild("MonsterArt"))

local TAG = "MonsterAnchor"
local rng = Random.new()
local holder = Instance.new("Folder")
holder.Name = "MonsterVisuals"
holder.Parent = workspace

local visuals: { [BasePart]: any } = {}

local function nameTag(model: Model, species, subtitle: string?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, subtitle and 46 or 26)
	gui.StudsOffset = Vector3.new(0, species.size * 0.9 + 1, 0)
	gui.MaxDistance = 70
	gui.Adornee = model.PrimaryPart
	local rarity = Config.Rarities[species.rarity]
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 26)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextStrokeTransparency = 0.2
	title.TextColor3 = rarity.color
	title.Text = species.name .. "  +" .. math.floor(species.bonus * 100) .. "%"
	title.Parent = gui
	if subtitle then
		local sub = title:Clone()
		sub.Position = UDim2.fromOffset(0, 26)
		sub.Size = UDim2.new(1, 0, 0, 20)
		sub.TextColor3 = Color3.new(1, 1, 1)
		sub.Text = subtitle
		sub.Parent = gui
	end
	gui.Parent = model
end

local function add(anchor: Instance)
	if not anchor:IsA("BasePart") or visuals[anchor] then
		return
	end
	local speciesId = anchor:GetAttribute("Species")
	local species = Config.MonstersById[speciesId]
	if not species then
		return
	end
	local model = MonsterArt.Build(speciesId)
	local wild = anchor:GetAttribute("Wild") == true
	local ownerId = anchor:GetAttribute("OwnerUserId")
	local subtitle = nil
	if wild then
		subtitle = "Tame: " .. Format.Number(Config.TameCost[species.rarity]) .. " coins"
	elseif ownerId == player.UserId then
		subtitle = "Yours"
	end
	nameTag(model, species, subtitle)
	model.Parent = holder

	-- You can't steal your own monster.
	local steal = anchor:FindFirstChild("StealPrompt") or anchor:WaitForChild("StealPrompt", 2)
	if steal and ownerId == player.UserId then
		(steal :: ProximityPrompt).Enabled = false
	end

	local feet = anchor.Position - Vector3.new(0, 1, 0)
	visuals[anchor] = {
		model = model,
		position = feet,
		wander = Vector3.zero,
		facing = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit,
		idle = rng:NextNumber(0, 2),
		phase = rng:NextNumber(0, 10),
		speed = wild and 7 or 4,
		radius = wild and 3 or 5,
	}
end

local function remove(anchor: Instance)
	local v = visuals[anchor :: BasePart]
	if v then
		v.model:Destroy()
		visuals[anchor :: BasePart] = nil
	end
end

for _, anchor in CollectionService:GetTagged(TAG) do
	task.spawn(add, anchor)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(function(anchor)
	task.spawn(add, anchor)
end)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)

----------------------------------------------------------------------
-- Stolen monsters riding behind thieves
----------------------------------------------------------------------
local carried: { [Player]: { model: Model, species: string } } = {}

local function updateCarried(now: number)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local speciesId = character and character:GetAttribute("CarryMonster")
		local current = carried[other]
		if current and (current.species ~= speciesId or not root) then
			current.model:Destroy()
			carried[other] = nil
			current = nil
		end
		if speciesId and root then
			if not current then
				current = { model = MonsterArt.Build(speciesId, 0.6), species = speciesId }
				current.model.Parent = holder
				carried[other] = current
			end
			local bob = math.sin(now * 4) * 0.4
			current.model:PivotTo(root.CFrame * CFrame.new(0, 2.2 + bob, 2.6))
		end
	end
	for other, current in carried do
		if not other.Parent then
			current.model:Destroy()
			carried[other] = nil
		end
	end
end

----------------------------------------------------------------------
-- Animation
----------------------------------------------------------------------
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local camera = workspace.CurrentCamera
	local cameraPos = camera and camera.CFrame.Position or Vector3.zero
	for anchor, v in visuals do
		if not anchor.Parent then
			remove(anchor)
			continue
		end
		local feet = anchor.Position - Vector3.new(0, 1, 0)
		local goal = feet + v.wander
		local flat = Vector3.new(goal.X - v.position.X, 0, goal.Z - v.position.Z)
		local distance = flat.Magnitude
		local moving = distance > 0.3
		if moving then
			local step = math.min(distance, v.speed * dt)
			v.facing = flat.Unit
			v.position += flat.Unit * step
		else
			v.idle -= dt
			if v.idle <= 0 then
				v.idle = rng:NextNumber(1, 3.5)
				local a = rng:NextNumber(0, math.pi * 2)
				local r = rng:NextNumber(0, v.radius)
				v.wander = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			end
		end
		-- Stay on the ground as islands float up and down.
		v.position = Vector3.new(v.position.X, feet.Y, v.position.Z)
		-- If the anchor jumped far away (respawned, island moved a lot), snap.
		if (v.position - feet).Magnitude > 60 then
			v.position = feet
		end
		if (v.position - cameraPos).Magnitude < 400 then
			-- Hop while walking, breathe gently while idle. The model's front is -Z,
			-- which is what CFrame.lookAt points at the target.
			local hop = moving and math.abs(math.sin((now + v.phase) * 10)) * 0.8 or (math.sin((now + v.phase) * 2) + 1) * 0.05
			local at = v.position + Vector3.new(0, hop, 0)
			v.model:PivotTo(CFrame.lookAt(at, at + v.facing))
		end
	end
	updateCarried(now)
end)
