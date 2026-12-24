-- Loads the game's shared modules under Lune, outside Roblox.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Loader = {}

-- Lune 0.10.4's CFrame.lookAt returns its rotation inverted and facing
-- backwards. This matches Roblox: -Z points at the target.
local CFrame = setmetatable({
	lookAt = function(at, target, up)
		local cf = roblox.CFrame.lookAt(at, target, up or roblox.Vector3.new(0, 1, 0))
		return roblox.CFrame.new(at) * (cf - cf.Position):Inverse() * roblox.CFrame.Angles(0, math.pi, 0)
	end,
}, { __index = roblox.CFrame })

Loader.globals = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = CFrame,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
}

local cache = {}
-- Forgets every module, so the next Shared() starts from nothing.
function Loader.Reset()
	table.clear(cache)
end

function Loader.Shared(name: string): any
	if cache[name] then
		return cache[name]
	end
	local path = if fs.isFile("src/shared/" .. name .. ".luau") then "src/shared/" .. name .. ".luau" else "src/server/" .. name .. ".luau"
	local env = table.clone(Loader.globals) :: any
	env.game = { GetService = function()
		return { Shared = env.script.Parent }
	end }
	env.script = { Parent = setmetatable({}, {
		__index = function(_, key)
			return key
		end,
	}) }
	env.require = Loader.Shared
	local result = luau.load(fs.readFile(path), { debugName = path, environment = env })()
	cache[name] = result
	return result
end

return Loader
