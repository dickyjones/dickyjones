-- Loose balloons floating over the hub, free for anyone to grab.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Islands = require(script.Parent.Islands)

local Field = {}

-- Main sets this: return true if the player picked the balloon up.
Field.OnGrab = function(_player: Player, _value: number): boolean
	return false
end

local rng = Random.new()
local folder: Folder
local balloons: { [BasePart]: { base: Vector3, phase: number } } = {}

local function spawnBalloon()
	local golden = rng:NextNumber() < Config.GoldenChance
	local color = golden and Color3.fromRGB(255, 205, 50) or Config.BalloonColors[rng:NextInteger(1, #Config.BalloonColors)]
	local balloon = Islands.MakeBalloon(color, golden and 4.5 or 3.5, golden and Enum.Material.Neon or nil)
	balloon.CanQuery = true
	balloon:SetAttribute("Value", golden and Config.GoldenValue or 1)

	local angle = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(8, Config.HubRadius - 14)
	local base = Config.HubCenter + Vector3.new(math.cos(angle) * r, 4, math.sin(angle) * r)
	balloon.Position = base
	balloon.Parent = folder
	balloons[balloon] = { base = base, phase = rng:NextNumber(0, math.pi * 2) }

	local taken = false
	balloon.Touched:Connect(function(hit)
		if taken then
			return
		end
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and Field.OnGrab(player, balloon:GetAttribute("Value")) then
			taken = true
			balloons[balloon] = nil
			balloon:Destroy()
			task.delay(Config.FieldRespawnSeconds, spawnBalloon)
		end
	end)
end

function Field.Init()
	folder = Instance.new("Folder")
	folder.Name = "FieldBalloons"
	folder.Parent = workspace
	for _ = 1, Config.FieldBalloons do
		spawnBalloon()
	end
	-- Gentle bobbing.
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for balloon, info in balloons do
			balloon.Position = info.base + Vector3.new(0, math.sin(now * 2 + info.phase) * 0.6, 0)
		end
	end)
end

return Field
