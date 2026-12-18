-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/cosmetics/cl_roll.lua
local curPitch = 0
local deg = 0
local inRoll = false

net.Receive("ClimbRoll", function()
	deg = net.ReadInt(16)
	inRoll = true
	curPitch = deg - 360
end)

hook.Add("CalcView", "ClimbRollEffect", function(ply, pos, ang, fov)
	if not inRoll then return end

	local view = GAMEMODE:CalcView(ply, pos, ang, fov)
	curPitch = math.Approach(curPitch, deg, FrameTime() * 625)
	if curPitch == deg then inRoll = false end
	view.angles.p = curPitch
	return view
end)
