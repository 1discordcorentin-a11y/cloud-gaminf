-- oink.industries
-- lua source: addons/mutiny/lua/mines/ui/menu.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

function PANEL:Init()
    Mines.Frame = self

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuOpened then
        UnifiedGambling.NotifyStandaloneMenuOpened("mines")
    end

    self.sidebar = self:Add("XeninUI.SidebarV2")
    self.sidebar:Dock(LEFT)
    self.sidebar:SetBody(self)
    self.sidebar:CreatePanel("Game", nil, "Mines.Game", "dhGTf20")
    self.sidebar:CreatePanel("History", nil, "Mines.History", "rKPSnOg")
    self.sidebar:CreatePanel("Leaderboard", nil, "Mines.Leaderboard", "rFFulJK")

    if self.FromF4 then
        self.sidebar:CreateDivider()
        self.sidebar:CreatePanel("Back to F4", "Return to main menu", nil, "J7alB0X", {
            colors = {XeninUI.Theme.Primary, XeninUI.Theme.Primary},
            func = function()
                self:Remove()
                F4Menu:OpenMenu()
            end
        })
    end

    self.sidebar:SetActive(1)
end

function PANEL:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    self.sidebar:SetWide(200)
end

function PANEL:OnRemove()
    Mines.Frame = nil

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuClosed then
        UnifiedGambling.NotifyStandaloneMenuClosed("mines")
    end
end

vgui.Register("Mines.Frame", PANEL, "XeninUI.Frame")
