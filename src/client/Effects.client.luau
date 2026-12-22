-- Sounds, screen shake, which prompts you can see, and the beam that points
-- you home. All local.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dragon = require(Shared:WaitForChild("Dragon"))
local WorldMap = require(Shared:WaitForChild("WorldMap"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local NotifyEvent = Remotes:WaitForChild("Notify")
local RevealEvent = Remotes:WaitForChild("Reveal")

local player = Players.LocalPlayer
local rng = Random.new()

----------------------------------------------------------------------
-- Sound and shake
----------------------------------------------------------------------
local function play(id: string, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 3)
end

local shakeLeft, shakeLength, shakeStrength = 0, 1, 0
local function shake(strength: number, length: number)
	shakeStrength, shakeLength, shakeLeft = strength, length, length
end

local SOUNDS: { [string]: () -> () } = {
	good = function()
		play(Config.Sounds.Snap, 0.6, 1)
	end,
	gold = function()
		play(Config.Sounds.Ping, 0.7, 0.9)
	end,
	bad = function()
		play(Config.Sounds.Alert, 0.4, 1.3)
	end,
	alert = function()
		play(Config.Sounds.Alert, 1, 0.7)
		shake(0.25, 0.4)
	end,
	bonk = function()
		play(Config.Sounds.Swoosh, 0.9, 0.9)
		shake(0.2, 0.2)
	end,
	bonked = function()
		play(Config.Sounds.Swoosh, 1, 0.6)
		shake(0.6, 0.5)
	end,
}
NotifyEvent.OnClientEvent:Connect(function(_text, kind)
	local run = SOUNDS[kind]
	if run then
		run()
	end
end)
RevealEvent.OnClientEvent:Connect(function(seed)
	-- Rarer dragons get a longer climb of notes.
	local rarity = Dragon.RarityOf(seed)
	for i = 0, rarity do
		task.delay(i * 0.11, play, Config.Sounds.Ping, 0.7, 0.7 + i * 0.16)
	end
	shake(0.1 + rarity * 0.08, 0.3 + rarity * 0.1)
end)

RunService.RenderStepped:Connect(function(dt)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if shakeLeft > 0 then
		shakeLeft = math.max(0, shakeLeft - dt)
		local m = shakeStrength * shakeLeft / shakeLength
		humanoid.CameraOffset = Vector3.new(rng:NextNumber(-m, m), rng:NextNumber(-m, m), 0)
	elseif humanoid.CameraOffset ~= Vector3.zero then
		humanoid.CameraOffset = Vector3.zero
	end
end)

----------------------------------------------------------------------
-- Prompts: only show what this player can do. (The server checks anyway.)
----------------------------------------------------------------------
local function updatePrompts(anchor: Instance)
	local point = anchor:FindFirstChild("PromptPoint")
	if not point then
		return
	end
	local character = player.Character
	local mine = anchor:GetAttribute("OwnerId") == player.UserId
	local riding = character and character:GetAttribute("RideSeed") ~= nil
	local busy = character and (character:GetAttribute("LootSeed") ~= nil)
	for _, prompt in point:GetChildren() do
		if prompt:IsA("ProximityPrompt") then
			local show = true
			if prompt.Name == "Ride" then
				show = mine and not riding and not busy
			elseif prompt.Name == "Steal" then
				show = not mine and not busy
			elseif prompt.Name == "Rent" then
				show = not mine and not busy
			elseif prompt.Name == "Take" then
				show = not busy and not (character and character:GetAttribute("EggLook"))
			elseif prompt.Name == "Hatch" then
				show = mine and workspace:GetServerTimeNow() >= (anchor:GetAttribute("ReadyAt") or 0)
			end
			if prompt.Enabled ~= show then
				prompt.Enabled = show
			end
		end
	end
end

for _, tag in { "DragonAnchor", "EggAnchor" } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(anchor)
		task.defer(updatePrompts, anchor)
	end)
end

----------------------------------------------------------------------
-- The way home, while you're carrying an egg or a stolen dragon
----------------------------------------------------------------------
local beamEnd = Instance.new("Part")
beamEnd.Name = "GuideEnd"
beamEnd.Size = Vector3.new(1, 1, 1)
beamEnd.Transparency = 1
beamEnd.Anchored = true
beamEnd.CanCollide = false
beamEnd.CanQuery = false
beamEnd.CanTouch = false
local target = Instance.new("Attachment")
target.Parent = beamEnd
beamEnd.Parent = workspace

local beam = Instance.new("Beam")
beam.Attachment1 = target
beam.FaceCamera = true
beam.Width0 = 1.4
beam.Width1 = 1.4
beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
beam.TextureLength = 5
beam.TextureSpeed = 2
beam.LightEmission = 0.6
beam.Color = ColorSequence.new(Color3.fromRGB(255, 225, 100))
beam.Transparency = NumberSequence.new(0.25)
beam.Enabled = false
beam.Parent = beamEnd

task.spawn(function()
	while true do
		task.wait(0.25)
		for _, tag in { "DragonAnchor", "EggAnchor" } do
			for _, anchor in CollectionService:GetTagged(tag) do
				updatePrompts(anchor)
			end
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local index = player:GetAttribute("Lair")
		local carrying = character and (character:GetAttribute("EggLook") or character:GetAttribute("LootSeed"))
		if root and index and carrying then
			local from = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment")
			local home = WorldMap.LairSpot(index)
			-- Aim part of the way when home is far off, so the beam stays in view.
			local offset = home + Vector3.new(0, 4, 0) - root.Position
			beamEnd.Position = root.Position + (if offset.Magnitude > 160 then offset.Unit * 160 else offset)
			beam.Attachment0 = from :: Attachment?
			beam.Enabled = from ~= nil
		else
			beam.Enabled = false
		end
	end
end)
