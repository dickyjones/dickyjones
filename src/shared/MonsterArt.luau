-- Builds a cute monster model out of parts. Used on the client only (the
-- server just places invisible anchors), so it costs no network traffic.
-- The model's pivot is at its feet, facing -Z.
local Config = require(script.Parent.Config)

local MonsterArt = {}

local function ball(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * math.max(size.X, size.Y, size.Z)
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	-- A mesh lets balls be squashed into ovals.
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	local m = math.max(size.X, size.Y, size.Z)
	mesh.Scale = size / m
	mesh.Parent = p
	p.Parent = parent
	return p
end

local function wedge(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = parent
	return p
end

function MonsterArt.Build(speciesId: string, scale: number?): Model
	local species = Config.MonstersById[speciesId] or Config.Monsters[1]
	local s = species.size * (scale or 1)
	local model = Instance.new("Model")
	model.Name = species.name

	local slime = species.look == "slime"
	local bodyHeight = slime and s * 0.75 or s
	local center = CFrame.new(0, bodyHeight / 2 + (slime and 0 or s * 0.12), 0)
	local material = if species.look == "yeti" then Enum.Material.Fabric elseif slime then Enum.Material.Glass else Enum.Material.SmoothPlastic

	local body = ball(model, "Body", Vector3.new(s, bodyHeight, s), center, species.body, material)
	if slime then
		body.Transparency = 0.15
	end
	model.PrimaryPart = body

	-- Belly
	ball(model, "Belly", Vector3.new(s * 0.62, bodyHeight * 0.55, s * 0.3), center * CFrame.new(0, -bodyHeight * 0.12, -s * 0.36), species.accent)

	-- Big shiny eyes
	for side = -1, 1, 2 do
		local eye = center * CFrame.new(side * s * 0.2, bodyHeight * 0.14, -s * 0.44)
		ball(model, "Eye", Vector3.new(s * 0.2, s * 0.24, s * 0.12), eye, Color3.fromRGB(30, 25, 40))
		ball(model, "Shine", Vector3.one * s * 0.07, eye * CFrame.new(s * 0.03, s * 0.05, -s * 0.05), Color3.new(1, 1, 1), Enum.Material.Neon)
		ball(model, "Cheek", Vector3.new(s * 0.14, s * 0.08, s * 0.05), center * CFrame.new(side * s * 0.33, -bodyHeight * 0.02, -s * 0.38), Color3.fromRGB(255, 140, 170))
	end

	-- Little feet
	if not slime then
		for side = -1, 1, 2 do
			ball(model, "Foot", Vector3.new(s * 0.26, s * 0.16, s * 0.32), CFrame.new(side * s * 0.22, s * 0.08, -s * 0.12), species.accent)
		end
	end

	local look = species.look
	local top = center * CFrame.new(0, bodyHeight * 0.42, 0)
	if look == "cat" then
		for side = -1, 1, 2 do
			wedge(model, "Ear", Vector3.new(s * 0.08, s * 0.3, s * 0.24), top * CFrame.new(side * s * 0.25, s * 0.08, 0) * CFrame.Angles(0, math.rad(90 * side), math.rad(-12 * side)), species.accent)
		end
	elseif look == "bear" then
		for side = -1, 1, 2 do
			ball(model, "Ear", Vector3.one * s * 0.28, top * CFrame.new(side * s * 0.3, 0, 0), species.accent)
		end
	elseif look == "bunny" then
		for side = -1, 1, 2 do
			ball(model, "Ear", Vector3.new(s * 0.16, s * 0.6, s * 0.1), top * CFrame.new(side * s * 0.16, s * 0.25, 0) * CFrame.Angles(0, 0, math.rad(-10 * side)), species.accent)
		end
	elseif look == "dog" then
		for side = -1, 1, 2 do
			ball(model, "Ear", Vector3.new(s * 0.12, s * 0.42, s * 0.22), center * CFrame.new(side * s * 0.46, bodyHeight * 0.08, 0) * CFrame.Angles(0, 0, math.rad(15 * side)), species.accent)
		end
	elseif look == "wings" or look == "drake" then
		for side = -1, 1, 2 do
			ball(model, "Wing", Vector3.new(s * 0.08, s * 0.5, s * 0.7), center * CFrame.new(side * s * 0.55, bodyHeight * 0.1, s * 0.1) * CFrame.Angles(0, 0, math.rad(-30 * side)), species.accent, Enum.Material.Neon).Transparency = 0.2
		end
		if look == "drake" then
			for side = -1, 1, 2 do
				wedge(model, "Horn", Vector3.new(s * 0.06, s * 0.24, s * 0.12), top * CFrame.new(side * s * 0.18, s * 0.06, 0) * CFrame.Angles(0, math.rad(90 * side), 0), species.accent)
			end
		end
	elseif look == "yeti" then
		for side = -1, 1, 2 do
			wedge(model, "Horn", Vector3.new(s * 0.08, s * 0.3, s * 0.16), top * CFrame.new(side * s * 0.26, s * 0.06, 0) * CFrame.Angles(0, math.rad(90 * side), math.rad(-15 * side)), species.accent)
		end
		-- A rainbow stripe on its tummy
		for i = 1, 3 do
			ball(model, "Stripe", Vector3.new(s * 0.5, s * 0.06, s * 0.08), center * CFrame.new(0, -bodyHeight * (0.05 + i * 0.08), -s * 0.48), Color3.fromHSV(i / 4, 0.7, 1), Enum.Material.Neon)
		end
	elseif look == "slime" then
		ball(model, "Drop", Vector3.new(s * 0.2, s * 0.3, s * 0.2), top * CFrame.new(0, s * 0.05, 0), species.accent)
	end

	model.WorldPivot = CFrame.new()
	return model
end

return MonsterArt
