-- Loose balloons floating over the hub and the wild islands, free for
-- anyone to grab. Each zone keeps its own count topped up.
local Players = game:GetService("Players")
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

local function spawnBalloon(zone)
	local golden = rng:NextNumber() < Config.GoldenChance
	local value = zone.value * (golden and Config.GoldenMultiplier or 1)
	local color = golden and Color3.fromRGB(255, 205, 50) or Config.BalloonColors[rng:NextInteger(1, #Config.BalloonColors)]
	local size = (golden and 4.5 or 3.5) + math.min(2, math.log10(zone.value))
	local balloon = Islands.MakeBalloon(color, size, golden and Enum.Material.Neon or nil)
	balloon.CanQuery = true
	balloon:SetAttribute("Value", value)

	local base = Islands.RandomPointOn(zone.center, zone.radius, 12, rng) + Vector3.new(0, 4, 0)
	balloon.Position = base
	balloon.Parent = folder

	local taken = false
	balloon.Touched:Connect(function(hit)
		if taken then
			return
		end
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and Field.OnGrab(player, value) then
			taken = true
			balloon:Destroy()
			task.delay(Config.FieldRespawnSeconds, spawnBalloon, zone)
		end
	end)
end

function Field.Init()
	folder = Instance.new("Folder")
	folder.Name = "FieldBalloons"
	folder.Parent = workspace

	local zones = {
		{ center = Config.HubCenter, radius = Config.HubRadius, count = Config.HubBalloons, value = 1 },
	}
	for _, wild in Islands.Wild() do
		table.insert(zones, {
			center = wild.center,
			radius = wild.radius,
			count = Config.WildBalloonsPerIsland,
			value = Config.WildTiers[wild.tier].balloonValue,
		})
	end
	for _, zone in zones do
		for _ = 1, zone.count do
			spawnBalloon(zone)
		end
	end

	-- Bobbing is done on each client (Effects), so 150 moving balloons
	-- don't flood the network.
end

return Field
