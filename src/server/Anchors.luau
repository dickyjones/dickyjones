-- Dragons and eggs on the server are just invisible points in the world with
-- some attributes and prompts. Clients see the tag and draw the real thing
-- (see client/Dragons.client.luau), so all the art and animation is free of
-- network cost.
local CollectionService = game:GetService("CollectionService")

local World = require(script.Parent.World)

local Anchors = {}

export type PromptInfo = {
	name: string,
	text: string,
	key: Enum.KeyCode,
	hold: number?,
	range: number?,
	offset: number?, -- pixels up, so several prompts don't cover each other
	onTriggered: (Player) -> (),
}

-- tag is "DragonAnchor" or "EggAnchor".
function Anchors.New(tag: string, cf: CFrame, attributes: { [string]: any }, title: string, prompts: { PromptInfo }): BasePart
	local part = Instance.new("Part")
	part.Name = tag
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = cf
	for key, value in attributes do
		part:SetAttribute(key, value)
	end
	-- Prompts float at chest height.
	local attachment = Instance.new("Attachment")
	attachment.Name = "PromptPoint"
	attachment.Position = Vector3.new(0, 4, 0)
	attachment.Parent = part
	for _, info in prompts do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = info.name
		prompt.ActionText = info.text
		prompt.ObjectText = title
		prompt.KeyboardKeyCode = info.key
		prompt.HoldDuration = info.hold or 0
		prompt.MaxActivationDistance = info.range or 14
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = Vector2.new(0, -(info.offset or 0))
		prompt.Triggered:Connect(info.onTriggered)
		prompt.Parent = attachment
	end
	CollectionService:AddTag(part, tag)
	part.Parent = World.Anchors
	return part
end

return Anchors
