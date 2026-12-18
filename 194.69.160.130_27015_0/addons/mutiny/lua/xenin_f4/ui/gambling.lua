-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/gambling.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

function PANEL:Init()
    local frame = F4Menu.Frame

    if IsValid(frame) then
        frame:Hide()
    end

    UnifiedGambling.OpenMenu()

    timer.Simple(0, function()
        if not IsValid(frame) then return end
        if not IsValid(frame.Sidebar) then return end

        frame.Sidebar:SetActiveByName(F4Menu.Config.DefaultTab)
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("F4Menu.Gambling", PANEL)

