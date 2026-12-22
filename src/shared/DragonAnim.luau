-- Moves a dragon rig's joints. Modes: "idle" (wings folded), "walk", "fly".
local DragonAnim = {}

local rad = math.rad
local sin = math.sin

-- Folded wings point back along the body.
local function wing(kind: string, side: number, mode: string, t: number, index: number): CFrame
	if mode == "fly" then
		local flap = sin(t * 7 - index * 0.7)
		if kind == "Wing" then
			return CFrame.Angles(0, 0, side * rad(12 + flap * 34))
		end
		return CFrame.Angles(0, side * rad(-6), side * rad(sin(t * 7 - 1 - index * 0.7) * 30 - 4))
	end
	local breathe = sin(t * 1.6 + index)
	if kind == "Wing" then
		return CFrame.Angles(0, side * rad(-18), side * rad(48 + breathe * 3))
	end
	return CFrame.Angles(0, side * rad(-48), side * rad(-34))
end

function DragonAnim.Step(rig: any, t: number, mode: string)
	for _, joint in rig.joints do
		local kind, side, index = joint.kind, joint.side, joint.index
		local offset
		if kind == "Wing" or kind == "WingTip" then
			offset = wing(kind, side, mode, t, index)
		elseif kind == "Leg" then
			if mode == "walk" then
				local phase = if (side > 0) == (index == 1) then 0 else math.pi
				offset = CFrame.Angles(rad(sin(t * 7 + phase) * 24), 0, 0)
			elseif mode == "fly" then
				offset = CFrame.Angles(rad(-38), 0, 0)
			else
				offset = CFrame.identity
			end
		elseif kind == "Tail" then
			offset = CFrame.Angles(rad(sin(t * 1.3 - index * 0.5) * 4 - 2), rad(sin(t * 1.9 - index * 0.8) * 13), 0)
		elseif kind == "Neck" then
			local lean = if mode == "fly" then -14 else 0
			offset = CFrame.Angles(rad(lean + sin(t * 1.4 + index * 1.7) * 4), rad(sin(t * 0.7 + index * 2.1) * 8), 0)
		else -- Head
			local lift = if mode == "fly" then 10 else 0
			offset = CFrame.Angles(rad(lift + sin(t * 1.4 + index * 1.7 + 1) * 4), rad(sin(t * 0.55 + index * 2.6) * 14), 0)
		end
		joint.weld.C0 = joint.base * offset
	end
end

-- Poses a rig by moving every part directly. ViewportFrames don't run
-- physics, so welds do nothing there.
function DragonAnim.Pose(rig: any, t: number, mode: string)
	DragonAnim.Step(rig, t, mode)
	local at: { [Instance]: CFrame } = { [rig.root] = rig.root.CFrame }
	for _, part in rig.model:GetChildren() do -- parents were added before children
		local weld = part:FindFirstChildOfClass("Weld")
		local parentAt = weld and at[weld.Part0]
		if parentAt then
			local cf = parentAt * weld.C0
			at[part] = cf
			part.Anchored = true
			part.CFrame = cf
		end
	end
end

return DragonAnim
