-- Game feel and guidance, all local and cosmetic: sounds, screen shake,
-- floating "+N", the right prompts on each island, and a guide beam.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateEvent = Remotes:WaitForChild("State")
local NotifyEvent = Remotes:WaitForChild("Notify")
local RevealEvent = Remotes:WaitForChild("Reveal")

local rng = Random.new()
local world = workspace:WaitForChild("World")

----------------------------------------------------------------------
-- Sound and shake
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

local shakeTime, shakeDuration, shakeStrength = 0, 0.001, 0
local function shake(strength: number, duration: number)
	shakeStrength, shakeDuration, shakeTime = strength, duration, duration
end

RunService.RenderStepped:Connect(function(dt)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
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

NotifyEvent.OnClientEvent:Connect(function(_text, kind)
	if kind == "pop" then
		playSound(Config.Sounds.Pop, 0.5, rng:NextNumber(1.1, 1.4))
	elseif kind == "gold" then
		playSound(Config.Sounds.Pop, 0.8, 0.8)
		shake(0.15, 0.25)
	elseif kind == "good" then
		playSound(Config.Sounds.Tie, 0.6, 1)
	elseif kind == "alert" then
		playSound(Config.Sounds.Alert, 1, 0.7)
		shake(0.25, 0.4)
	elseif kind == "bonk" then
		playSound(Config.Sounds.Bonk, 0.8, 0.9)
		shake(0.2, 0.2)
	elseif kind == "bonked" then
		playSound(Config.Sounds.Bonk, 1, 0.6)
		shake(0.6, 0.5)
	end
end)

NotifyEvent.OnClientEvent:Connect(function(_text, kind)
	if type(kind) == "string" and string.sub(kind, 1, 5) == "tame:" then
		local rarity = tonumber(string.sub(kind, 6)) or 1
		playSound(Config.Sounds.Tie, 0.9, 0.7 + rarity * 0.12)
		shake(0.1 + rarity * 0.06, 0.3)
	end
end)

RevealEvent.OnClientEvent:Connect(function(_skinId, rarity)
	playSound(Config.Sounds.Pop, 0.9, 0.6 + rarity * 0.15)
	shake(0.1 + rarity * 0.08, 0.3 + rarity * 0.1)
end)

----------------------------------------------------------------------
-- Loose balloons bob gently. Done here so the server doesn't have to
-- send 150 moving balloons over the network.
----------------------------------------------------------------------
local fieldFolder = workspace:WaitForChild("FieldBalloons")
local bobbing: { [BasePart]: { base: Vector3, phase: number } } = {}
local function addBobber(balloon: Instance)
	if balloon:IsA("BasePart") then
		bobbing[balloon] = { base = balloon.Position, phase = rng:NextNumber(0, math.pi * 2) }
	end
end
for _, balloon in fieldFolder:GetChildren() do
	addBobber(balloon)
end
fieldFolder.ChildAdded:Connect(addBobber)
fieldFolder.ChildRemoved:Connect(function(balloon)
	bobbing[balloon :: BasePart] = nil
end)
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for balloon, info in bobbing do
		balloon.Position = info.base + Vector3.new(0, math.sin(now * 2 + info.phase) * 0.6, 0)
	end
end)

----------------------------------------------------------------------
-- Floating "+N" over your head when you grab balloons
----------------------------------------------------------------------
local function floatAboveHead(text: string, color: Color3)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 50)
	gui.StudsOffset = Vector3.new(rng:NextNumber(-1, 1), 3, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextStrokeTransparency = 0
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffset = gui.StudsOffset + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 1)
end

----------------------------------------------------------------------
-- Prompts: "Tie" on your own island, "Steal" on everyone else's
----------------------------------------------------------------------
local function setupKnob(knob: Instance)
	if knob.Name ~= "PostKnob" then
		return
	end
	local mine = knob:GetAttribute("OwnerUserId") == player.UserId
	local tie = knob:WaitForChild("TiePrompt", 5)
	local steal = knob:WaitForChild("StealPrompt", 5)
	if tie then
		tie.Enabled = mine
	end
	if steal then
		steal.Enabled = not mine
	end
end
for _, descendant in world:GetDescendants() do
	task.spawn(setupKnob, descendant)
end
world.DescendantAdded:Connect(function(descendant)
	task.spawn(setupKnob, descendant)
end)

----------------------------------------------------------------------
-- Guide beam: when you're carrying balloons, it points to your post
-- (on your island) or to your launcher (anywhere else).
----------------------------------------------------------------------
local beam = Instance.new("Beam")
beam.Width0 = 1
beam.Width1 = 1
beam.FaceCamera = true
beam.LightEmission = 1
beam.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90))
beam.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.8),
	NumberSequenceKeypoint.new(0.5, 0.3),
	NumberSequenceKeypoint.new(1, 0),
})
beam.Enabled = false
beam.Parent = workspace
local targetAttachment = Instance.new("Attachment")
targetAttachment.Parent = workspace.Terrain
beam.Attachment1 = targetAttachment

local function attachToCharacter(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		local attachment = Instance.new("Attachment")
		attachment.Name = "GuideBeam"
		attachment.Parent = root
		beam.Attachment0 = attachment
	end
end
player.CharacterAdded:Connect(attachToCharacter)
if player.Character then
	task.spawn(attachToCharacter, player.Character)
end

local state = nil

local function myKnob(): BasePart?
	for _, descendant in world:GetDescendants() do
		if descendant.Name == "PostKnob" and descendant:GetAttribute("OwnerUserId") == player.UserId then
			return descendant :: BasePart
		end
	end
	return nil
end

RunService.Heartbeat:Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not state or not root or state.Carry <= 0 or not state.PlotIndex then
		beam.Enabled = false
		return
	end
	local knob = myKnob()
	local target: Vector3? = nil
	if knob then
		local flat = Vector3.new(root.Position.X - knob.Position.X, 0, root.Position.Z - knob.Position.Z)
		if flat.Magnitude < Config.PlotRadius + 6 then
			target = knob.Position
		end
	end
	if not target then
		local hub = world:FindFirstChild("Hub")
		local launcher = hub and hub:FindFirstChild("Launcher" .. state.PlotIndex) :: BasePart?
		target = launcher and launcher.Position + Vector3.new(0, 1, 0)
	end
	if target then
		targetAttachment.WorldPosition = target
		beam.Enabled = true
	else
		beam.Enabled = false
	end
end)

local last = nil
StateEvent.OnClientEvent:Connect(function(s)
	if last and s.Carry > last.Carry then
		floatAboveHead("+" .. (s.Carry - last.Carry), Color3.fromRGB(255, 120, 140))
	end
	if last and s.Balloons > last.Balloons and s.Carry == 0 and last.Carry > 0 then
		floatAboveHead("+" .. (s.Balloons - last.Balloons) .. " tied!", Color3.fromRGB(255, 220, 80))
	end
	last = s
	state = s
end)
