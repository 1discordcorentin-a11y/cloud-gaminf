-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/windows/cl_patch.lua
MutinyWindows = MutinyWindows or {}

local function TopLevel(frame)
	local parent = frame:GetParent()
	if not parent then return true end

	return parent == vgui.GetWorldPanel()
end

function MutinyWindows.Setup(frame)
	if not IsValid(frame) then return end
	if frame.MutinyChrome then return end
	if not TopLevel(frame) then return end

	frame.MutinyBaseW, frame.MutinyBaseH = frame:GetSize()
	frame.MutinyBaseX, frame.MutinyBaseY = frame:GetPos()
	frame.MutinyKey = MutinyWindows.KeyFor(frame)

	MutinyWindows.Restore(frame)
	MutinyWindows.TrackRemove(frame)
	MutinyWindows.AttachChrome(frame)

	MutinyWindows.LastFrame = frame

	MutinyWindows.ApplyPendingZoom(frame)
end

local function Patch()
	local meta = vgui.GetControlTable("XeninUI.Frame")
	if not meta then return false end
	if meta.MutinyWindowsPatched then return true end

	meta.MutinyWindowsPatched = true

	local original = meta.Init

	function meta:Init(...)
		if original then original(self, ...) end

		local frame = self

		timer.Simple(0, function()
			if IsValid(frame) then
				MutinyWindows.Setup(frame)
			end
		end)
	end

	return true
end

if not Patch() then
	timer.Create("MutinyWindows.PatchPoll", 1, 30, function()
		if Patch() then
			timer.Remove("MutinyWindows.PatchPoll")
		end
	end)
end

