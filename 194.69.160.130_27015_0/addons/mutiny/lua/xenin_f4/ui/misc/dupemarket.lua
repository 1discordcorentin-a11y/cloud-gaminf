-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/misc/dupemarket.lua
local PANEL = {}

function PANEL:Init()
	local frame = F4Menu.Frame

	local opened = false
	if DupeMarket and DupeMarket.OpenMenu then
		local ok, err = pcall(DupeMarket.OpenMenu)
		if not ok then
			ErrorNoHalt("[DupeMarket] F4 open failed: " .. tostring(err) .. "\n")
		end
		opened = ok and DupeMarket and IsValid(DupeMarket.Frame)
	else
		RunConsoleCommand("dupemarketplace")
	end

	if opened and IsValid(frame) then
		frame:Hide()
	end

	timer.Simple(0, function()
		if not IsValid(frame) then return end
		if not IsValid(frame.Sidebar) then return end

		frame.Sidebar:SetActiveByName(F4Menu.Config.DefaultTab)
	end)
end

function PANEL:Paint(w, h)
end

vgui.Register("F4Menu.DupeMarket", PANEL, "Panel")

