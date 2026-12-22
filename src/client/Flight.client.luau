-- Flying. The server decides whether you're on a dragon (the RideSeed
-- attribute on your character); this moves you while you are.
--   Move: usual controls, and you go where the camera looks
--   Up: jump    Down: C, Left Ctrl, or gamepad B    Get off: F, or the button
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Dragon = require(Shared:WaitForChild("Dragon"))
local RequestFunction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Request")

local player = Players.LocalPlayer
local SIT_R15 = "rbxassetid://2506281703"
local SIT_R6 = "rbxassetid://178130996"

type Flight = {
	character: Model, root: BasePart, humanoid: Humanoid, speed: number,
	attachment: Attachment, push: LinearVelocity, turn: AlignOrientation,
	velocity: Vector3, sit: AnimationTrack?,
}
local flight: Flight? = nil
local lastJump = 0

local function stop()
	local f = flight
	if not f then
		return
	end
	flight = nil
	f.push:Destroy()
	f.turn:Destroy()
	f.attachment:Destroy()
	if f.sit then
		f.sit:Stop()
	end
	if f.humanoid.Parent then
		f.humanoid.PlatformStand = false
		f.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	player.CameraMinZoomDistance = 0.5
end

local function start(character: Model, seed: number)
	stop()
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "RideAttachment"
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.MaxForce = math.huge
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VectorVelocity = Vector3.zero
	push.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.MaxTorque = math.huge
	turn.Responsiveness = 18
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = root
	humanoid.PlatformStand = true

	local sit: AnimationTrack? = nil
	pcall(function()
		local animator = humanoid:FindFirstChildOfClass("Animator") :: Animator
		local animation = Instance.new("Animation")
		animation.AnimationId = if humanoid.RigType == Enum.HumanoidRigType.R15 then SIT_R15 else SIT_R6
		local track = animator:LoadAnimation(animation)
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action
		track:Play()
		sit = track
	end)
	player.CameraMinZoomDistance = 16
	flight = {
		character = character, root = root, humanoid = humanoid, speed = Dragon.FromSeed(seed).speed,
		attachment = attachment, push = push, turn = turn, velocity = Vector3.zero, sit = sit,
	}
end

local function onCharacter(character: Model)
	stop()
	local function check()
		local seed = character:GetAttribute("RideSeed")
		if seed then
			start(character, seed)
		else
			stop()
		end
	end
	character:GetAttributeChangedSignal("RideSeed"):Connect(check)
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Humanoid")
	check()
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

UserInputService.JumpRequest:Connect(function()
	lastJump = os.clock()
end)
UserInputService.InputBegan:Connect(function(input, typing)
	if not typing and input.KeyCode == Enum.KeyCode.F and flight then
		RequestFunction:InvokeServer("Land")
	end
end)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

RunService.Heartbeat:Connect(function(dt)
	local f = flight
	local camera = workspace.CurrentCamera
	if not f or not camera then
		return
	end
	if not f.root.Parent then
		stop()
		return
	end
	-- Something may have knocked us out of it (being bonked does).
	f.humanoid.PlatformStand = true

	local look = camera.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	flatLook = if flatLook.Magnitude > 0.01 then flatLook.Unit else Vector3.new(0, 0, -1)
	local move = f.humanoid.MoveDirection
	local forward = move:Dot(flatLook)
	local wanted = move + Vector3.new(0, look.Y * forward * 1.25, 0)
	if wanted.Magnitude > 1 then
		wanted = wanted.Unit
	end
	wanted *= f.speed

	local climb = f.speed * 0.6
	if os.clock() - lastJump < 0.15 or UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA) then
		wanted += Vector3.new(0, climb, 0)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.C) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonB) then
		wanted -= Vector3.new(0, climb, 0)
	end

	-- Stay over the island and under the sky.
	local at = f.root.Position
	local flat = Vector3.new(at.X, 0, at.Z)
	if flat.Magnitude > Config.FlightRadius and wanted:Dot(flat) > 0 then
		wanted -= flat.Unit * wanted:Dot(flat.Unit)
	end
	if at.Y > Config.FlightCeiling then
		wanted = Vector3.new(wanted.X, math.min(wanted.Y, -10), wanted.Z)
	end

	-- Keep the dragon's feet on or above whatever is below, water included.
	local clearance = f.character:GetAttribute("RideClearance") or 8
	rayParams.FilterDescendantsInstances = { f.character, workspace:FindFirstChild("ClientDragons") :: any }
	local hit = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -clearance - 34, 0), rayParams)
	local lift: number? = nil
	if hit then
		local gap = at.Y - hit.Position.Y - clearance
		if gap < 0 then
			lift = math.min(-gap * 9, 160)
		elseif wanted.Y < 0 then
			wanted = Vector3.new(wanted.X, math.max(wanted.Y, -gap * 6), wanted.Z)
		end
	end

	f.velocity = f.velocity:Lerp(wanted, 1 - math.exp(-dt * 4))
	if lift then
		f.velocity = Vector3.new(f.velocity.X, math.max(f.velocity.Y, lift), f.velocity.Z)
	end
	f.push.VectorVelocity = f.velocity

	-- Face the way we're going, nose up in climbs, leaning into turns.
	local heading = Vector3.new(f.velocity.X, 0, f.velocity.Z)
	if heading.Magnitude > 4 then
		local pitch = math.clamp(math.atan2(f.velocity.Y, heading.Magnitude), -0.7, 0.7) * 0.7
		local direction = heading.Unit
		local right = f.root.CFrame.RightVector
		local lean = math.clamp(direction:Dot(Vector3.new(right.X, 0, right.Z)), -0.6, 0.6)
		f.turn.CFrame = CFrame.lookAt(Vector3.zero, direction) * CFrame.Angles(pitch, 0, -lean)
	else
		local _, yaw = f.root.CFrame:ToOrientation()
		f.turn.CFrame = CFrame.Angles(0, yaw, 0)
	end
end)
