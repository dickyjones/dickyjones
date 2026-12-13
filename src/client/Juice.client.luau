-- Game feel: swing animation, particles, sound and screen shake on every
-- click, plus the guide arrow to the POST pad. All local, cosmetic only;
-- the server still decides every number.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateEvent = Remotes:WaitForChild("State")
local NotifyEvent = Remotes:WaitForChild("Notify")

local rng = Random.new()

----------------------------------------------------------------------
-- Sound
----------------------------------------------------------------------
local function playSound(soundId: string, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 3)
end

----------------------------------------------------------------------
-- Screen shake (nudges the camera through Humanoid.CameraOffset)
----------------------------------------------------------------------
local shakeTime, shakeDuration, shakeStrength = 0, 0, 0

local function shake(strength: number, duration: number)
	if strength >= shakeStrength * (shakeTime / math.max(shakeDuration, 0.001)) then
		shakeStrength, shakeDuration, shakeTime = strength, duration, duration
	end
end

RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if shakeTime > 0 then
		shakeTime = math.max(0, shakeTime - dt)
		local m = shakeStrength * (shakeTime / shakeDuration)
		humanoid.CameraOffset = Vector3.new(rng:NextNumber(-m, m), rng:NextNumber(-m, m), 0)
	elseif humanoid.CameraOffset ~= Vector3.zero then
		humanoid.CameraOffset = Vector3.zero
	end
end)

----------------------------------------------------------------------
-- Swings
----------------------------------------------------------------------
local lastSwing = 0
local hooked: { [Tool]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function makeSparks(head: BasePart): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.3, 0.6)
	emitter.Speed = NumberRange.new(8, 16)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 4
	emitter.LightEmission = 0.7
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 60)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 90, 200)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 200, 255)),
	})
	emitter.Parent = head
	return emitter
end

local function hookTool(tool: Tool)
	if hooked[tool] or tool.Name ~= "Pickaxe" then
		return
	end
	hooked[tool] = true
	local head = tool:WaitForChild("Head", 5)
	local sparks = head and makeSparks(head :: BasePart)

	tool.Activated:Connect(function()
		local now = os.clock()
		if now - lastSwing < Config.SwingCooldown then
			return -- the server would ignore this swing, so don't fake one
		end
		lastSwing = now

		-- The default Animate script plays a slash when it sees this value.
		local anim = Instance.new("StringValue")
		anim.Name = "toolanim"
		anim.Value = "Slash"
		anim.Parent = tool
		Debris:AddItem(anim, 0.5)

		if sparks then
			sparks:Emit(10)
		end
		playSound(Config.Sounds.Swing, 0.4, rng:NextNumber(0.9, 1.15))
		shake(0.12, 0.12)
	end)
end

local function onCharacter(character: Model)
	for _, child in character:GetChildren() do
		if child:IsA("Tool") then
			task.spawn(hookTool, child)
		end
	end
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			hookTool(child)
		end
	end)
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

----------------------------------------------------------------------
-- Guide arrow to the POST pad
----------------------------------------------------------------------
local pad = workspace:WaitForChild("Map"):WaitForChild("SellPad") :: BasePart

local padAttachment = Instance.new("Attachment")
padAttachment.Position = Vector3.new(0, 1, 0)
padAttachment.Parent = pad

local beam = Instance.new("Beam")
beam.Attachment1 = padAttachment
beam.Width0 = 1.2
beam.Width1 = 1.2
beam.FaceCamera = true
beam.LightEmission = 1
beam.Color = ColorSequence.new(Color3.fromRGB(120, 255, 150))
beam.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.8),
	NumberSequenceKeypoint.new(0.5, 0.3),
	NumberSequenceKeypoint.new(1, 0),
})
beam.Enabled = false
beam.Parent = pad

local marker = Instance.new("BillboardGui")
marker.Size = UDim2.fromOffset(220, 70)
marker.StudsOffset = Vector3.new(0, 9, 0)
marker.AlwaysOnTop = true
marker.Enabled = false
marker.Parent = pad
local markerText = Instance.new("TextLabel")
markerText.BackgroundTransparency = 1
markerText.Size = UDim2.fromScale(1, 1)
markerText.Font = Enum.Font.FredokaOne
markerText.TextScaled = true
markerText.Text = "POST HERE\n▼"
markerText.TextColor3 = Color3.fromRGB(120, 255, 150)
markerText.TextStrokeTransparency = 0
markerText.Parent = marker

-- Bob the marker up and down.
RunService.Heartbeat:Connect(function()
	if marker.Enabled then
		marker.StudsOffset = Vector3.new(0, 9 + math.sin(os.clock() * 5) * 0.8, 0)
	end
end)

local function attachBeamToCharacter(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		local attachment = Instance.new("Attachment")
		attachment.Name = "GuideBeam"
		attachment.Parent = root
		beam.Attachment0 = attachment
	end
end
player.CharacterAdded:Connect(attachBeamToCharacter)
if player.Character then
	task.spawn(attachBeamToCharacter, player.Character)
end

----------------------------------------------------------------------
-- React to the server's state
----------------------------------------------------------------------
local last = nil
StateEvent.OnClientEvent:Connect(function(s)
	-- New players get the arrow once their camera roll is half full;
	-- everyone gets it when it's completely full.
	local newPlayer = s.Rebirths == 0 and s.TotalOre < 2000
	local show = s.Ore >= s.Capacity or (newPlayer and s.Ore >= s.Capacity * 0.5)
	beam.Enabled = show
	marker.Enabled = show

	if last and s.Coins > last.Coins and s.Ore == 0 and last.Ore > 0 then
		playSound(Config.Sounds.Post, 0.6, 1)
		shake(0.3, 0.25)
	end
	last = s
end)

NotifyEvent.OnClientEvent:Connect(function(_text, kind)
	if type(kind) == "string" and string.sub(kind, 1, 5) == "meme:" then
		local rarity = tonumber(string.sub(kind, 6)) or 1
		playSound(Config.Sounds.Meme, 0.7, 0.8 + rarity * 0.15)
		shake(0.1 + rarity * 0.08, 0.2 + rarity * 0.1)
	end
end)
