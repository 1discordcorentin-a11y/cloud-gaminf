-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/player/cl_organize.lua
local TAB_NAME = "Organise"

local function OpenOrganize()
    if (not F4Menu or not F4Menu.OpenMenu) then return end

    F4Menu:OpenMenu()

    timer.Simple(0, function()
        if (IsValid(F4Menu.Frame) and F4Menu.Frame.Sidebar) then
            F4Menu.Frame.Sidebar:SetActiveByName(TAB_NAME)
        end
    end)
end

hook.Add("OnPlayerChat", "F4Menu.OrganizeCommand", function(ply, text)
    if (ply ~= LocalPlayer()) then return end

    local msg = string.lower(string.Trim(text or ""))
    if (msg == "!organize" or msg == "!organise" or msg == "/organize" or msg == "/organise") then
        OpenOrganize()
        return true
    end
end)

