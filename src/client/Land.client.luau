-- Builds the world round this player: fine blocks close by, coarser ones
-- further off, so you can see all ten rooms from the air. Nothing here needs
-- the server; it all comes out of the map's seed (see shared/WorldMap).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldMap = require(Shared.WorldMap)
local Land = require(Shared.Land)
local Scatter = require(Shared.Scatter)
local Landmarks = require(Shared.Landmarks)

local player = Players.LocalPlayer
local map = WorldMap.New()
local SIZE = WorldMap.ChunkSize
local PLASTIC = Enum.Material.SmoothPlastic

local folder = Instance.new("Folder")
folder.Name = "Land"
folder.Parent = workspace

----------------------------------------------------------------------
-- Parts are used over and over: making new ones is the slow bit.
----------------------------------------------------------------------
local spare: { BasePart } = {}
local MOST_SPARE = 5000

local function take(box: any, near: boolean, solid: boolean, prop: boolean): BasePart
	local part = table.remove(spare) :: BasePart?
	if not part then
		local new = Instance.new("Part")
		new.Anchored = true
		new.CanTouch = false
		new.TopSurface = Enum.SurfaceType.Smooth
		new.BottomSurface = Enum.SurfaceType.Smooth
		part = new
	end
	local p = part :: any
	p.Size = Vector3.new(box.sx, box.sy, box.sz)
	p.CFrame = CFrame.new(box.x, box.y, box.z)
	p.Color = box.color
	p.Material = box.material or PLASTIC
	p.Transparency = box.clear or 0
	p.CanCollide = solid and not box.soft
	p.CanQuery = solid and not box.soft
	p.CastShadow = near and (not prop or box.sy > 3) and not box.clear
	return p
end

local function give(parts: { BasePart })
	for _, part in parts do
		if #spare < MOST_SPARE then
			local lamp = part:FindFirstChildOfClass("PointLight")
			if lamp then
				lamp:Destroy()
			end
			part.Parent = nil
			table.insert(spare, part)
		else
			part:Destroy()
		end
	end
end

----------------------------------------------------------------------
-- Building one chunk
----------------------------------------------------------------------
type Chunk = { cx: number, cz: number, lod: number, parts: { BasePart }, ours: boolean }
local chunks: { Chunk } = {}
local byKey: { [number]: Chunk } = {}
local function keyOf(cx: number, cz: number): number
	return (cx + 512) * 1024 + cz + 512
end
for _, at in Land.Chunks(map) do
	-- The four in the middle are the town, which the server builds.
	local town = at[1] >= -1 and at[1] <= 0 and at[2] >= -1 and at[2] <= 0
	local chunk: Chunk = { cx = at[1], cz = at[2], lod = 0, parts = {}, ours = not town }
	table.insert(chunks, chunk)
	byKey[keyOf(at[1], at[2])] = chunk
end

local function build(chunk: Chunk, lod: number, breathe: () -> ())
	local parts: { BasePart } = {}
	if chunk.ours then
		for i, box in Land.Chunk(map, chunk.cx, chunk.cz, lod, breathe) do
			parts[i] = take(box, lod == 1, lod <= 2, false)
			breathe()
		end
	end
	if lod <= 2 then
		for _, prop in Scatter.InChunk(map, chunk.cx, chunk.cz) do
			if lod == 1 or prop.tall then
				local boxes: { any } = {}
				Scatter.Draw(prop, lod == 2, boxes)
				for _, box in boxes do
					local part = take(box, lod == 1, lod == 1, true)
					if box.light and lod == 1 then
						local lamp = Instance.new("PointLight")
						lamp.Color = box.light
						lamp.Range = 22
						lamp.Brightness = 0.9
						lamp.Parent = part
					end
					table.insert(parts, part)
				end
				breathe()
			end
		end
	end
	-- Swap the new for the old in one go, so there's never a hole.
	for _, part in parts do
		part.Parent = folder
	end
	give(chunk.parts)
	chunk.parts = parts
	chunk.lod = lod
end

----------------------------------------------------------------------
-- Choosing what to build next
----------------------------------------------------------------------
local touch = UserInputService.TouchEnabled
local reach = if touch then 0.7 else 1 -- how far the fine detail goes
local LOWEST, HIGHEST = 0.55, if touch then 1 else 1.5

-- Once built, a chunk keeps its detail until you're a bit further off, so
-- hovering on a boundary doesn't rebuild it over and over.
local function wanted(chunk: Chunk, x: number, z: number): (number, number)
	local distance = Land.Distance(chunk.cx, chunk.cz, x, z)
	local lod = Land.Detail(distance, reach)
	if chunk.lod > 0 and lod > chunk.lod then
		lod = math.max(chunk.lod, Land.Detail(distance * 0.86, reach))
	end
	return lod, distance
end

local function nextJob(x: number, z: number): (Chunk?, number)
	local best, bestLod, bestCost = nil :: Chunk?, 0, math.huge
	for _, chunk in chunks do
		local lod, distance = wanted(chunk, x, z)
		if lod ~= chunk.lod then
			-- Bare gaps first, then sharpening, and tidying up last.
			local cost = distance + (if chunk.lod == 0 then 0 elseif lod < chunk.lod then 300 else 4000)
			if cost < bestCost then
				best, bestLod, bestCost = chunk, lod, cost
			end
		end
	end
	return best, bestLod
end

local function eye(): Vector3
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position else (workspace.CurrentCamera :: Camera).CFrame.Position
end

local function nothing() end

-- If you've been moved somewhere that isn't built yet, build it this instant,
-- and don't leave you standing inside a hill.
local function secureFooting(at: Vector3)
	local chunk = byKey[keyOf(math.floor(at.X / SIZE), math.floor(at.Z / SIZE))]
	if not chunk or not chunk.ours or (chunk.lod >= 1 and chunk.lod <= 2) then
		return
	end
	build(chunk, 1, nothing)
	local ground = WorldMap.GroundAt(map, at.X, at.Z)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local region = WorldMap.RegionAt(map, at.X, at.Z, at.Y)
	if character and root and region > 0 and at.Y < ground + 2 and at.Y > ground - 60 then
		character:PivotTo(root.CFrame.Rotation + Vector3.new(at.X, ground + 5, at.Z))
	end
end

local budget = 0.02 -- seconds a frame; generous until the first view is in
local frameBegan = os.clock()
local function breathe()
	if os.clock() - frameBegan > budget then
		coroutine.yield()
	end
end

local settled = false
local worker = coroutine.create(function()
	for index = 1, Landmarks.Count do
		for _, box in Landmarks.Draw(map, index, breathe) do
			local part = take(box, true, true, false)
			if box.light then
				local lamp = Instance.new("PointLight")
				lamp.Color = box.light
				lamp.Range = 60
				lamp.Parent = part
			end
			part.Parent = folder
			breathe()
		end
	end
	while true do
		local at = eye()
		local chunk, lod = nextJob(at.X, at.Z)
		if chunk then
			build(chunk, lod, breathe)
		elseif not settled then
			settled = true
			budget = 0.004
			folder:SetAttribute("Settled", true)
		else
			coroutine.yield()
		end
		breathe()
	end
end)

----------------------------------------------------------------------
-- Every frame
----------------------------------------------------------------------
local average, sinceTuned = 1 / 60, 0
RunService.Heartbeat:Connect(function(dt)
	secureFooting(eye())
	frameBegan = os.clock()
	local ok, problem = coroutine.resume(worker)
	if not ok then
		warn("Land: " .. tostring(problem))
	end
	-- Draw less if this computer is struggling, more if it's coping.
	average += (math.min(dt, 0.2) - average) * 0.03
	sinceTuned += dt
	if settled and sinceTuned > 4 then
		sinceTuned = 0
		if average > 1 / 32 and reach > LOWEST then
			reach = math.max(LOWEST, reach - 0.1)
		elseif average < 1 / 55 and reach < HIGHEST then
			reach = math.min(HIGHEST, reach + 0.05)
		end
	end
end)
