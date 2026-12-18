-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/sitbox/cl_hud.lua
local CHIP_ID = "mutiny_sitbox_editor"

local function chipIcon()
	if MutinyEvent and MutinyEvent.HQPath then
		local ok, path = pcall(MutinyEvent.HQPath, "icon16/brick.png")
		if ok and isstring(path) then return path end
	end
	return "icon16/brick.png"
end

net.Receive("MutinySitBox.EditState", function()
	if not MutinyEvent or not MutinyEvent.SetChip then return end

	if not net.ReadBool() then
		MutinyEvent.RemoveChip(CHIP_ID)
		return
	end

	local count = net.ReadUInt(8)
	local max = net.ReadUInt(8)
	local full = count >= max

	MutinyEvent.SetChip(CHIP_ID, {
		text = "Sit box editor: " .. count .. "/" .. max .. " props",
		color = full and Color(230, 90, 70) or Color(0, 190, 255),
		icon = chipIcon(),
		pulse = full,
		pulseSpeed = 3,
	})
end)

