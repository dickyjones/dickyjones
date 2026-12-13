-- Balloon rides: a big balloon lifts the player and carries them along an
-- arc to a destination (which may be moving, like a rising island).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Islands = require(script.Parent.Islands)

local Flight = {}

local flying: { [Player]: boolean } = {}

function Flight.IsFlying(player: Player): boolean
	return flying[player] == true
end

-- getTarget returns the landing CFrame; it's re-read every frame.
function Flight.Fly(player: Player, getTarget: () -> CFrame, onArrive: (() -> ())?)
	if flying[player] then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return false
	end
	flying[player] = true
	humanoid.Sit = false

	local attachment = Instance.new("Attachment")
	attachment.Name = "FlightAttachment"
	attachment.Parent = root

	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxForce = math.huge
	align.MaxVelocity = math.huge
	align.Responsiveness = 60
	align.Position = root.Position
	align.Parent = root

	local ride = Islands.MakeBalloon(Color3.fromRGB(255, 80, 90), 7)
	ride.Anchored = false
	ride.Massless = true
	ride.CFrame = root.CFrame * CFrame.new(0, 9, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = ride
	weld.Parent = ride
	ride.Parent = character

	local start = root.Position
	local started = os.clock()
	local duration = Config.FlightTime((getTarget().Position - start).Magnitude)
	local connection
	local function finish(arrived: boolean)
		connection:Disconnect()
		align:Destroy()
		attachment:Destroy()
		ride:Destroy()
		flying[player] = nil
		if arrived and character.Parent then
			character:PivotTo(getTarget())
			if onArrive then
				onArrive()
			end
		end
	end

	connection = RunService.Heartbeat:Connect(function()
		if not root.Parent or humanoid.Health <= 0 or player.Parent == nil then
			finish(false)
			return
		end
		local t = math.clamp((os.clock() - started) / duration, 0, 1)
		local target = getTarget().Position
		local distance = (target - start).Magnitude
		local peak = (start + target) / 2 + Vector3.new(0, 30 + distance * 0.15, 0)
		-- Quadratic Bezier arc with an eased t.
		local e = t * t * (3 - 2 * t)
		local a = start:Lerp(peak, e)
		local b = peak:Lerp(target, e)
		align.Position = a:Lerp(b, e)
		if t >= 1 then
			finish(true)
		end
	end)
	return true
end

return Flight
