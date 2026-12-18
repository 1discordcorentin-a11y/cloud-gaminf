-- oink.industries
-- lua source: addons/mutiny/lua/crash/ui/menu.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

function PANEL:Init()
    Crash.Frame = self

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuOpened then
        UnifiedGambling.NotifyStandaloneMenuOpened("crash")
    end

    self.sidebar = self:Add("XeninUI.SidebarV2")
    self.sidebar:Dock(LEFT)
    self.sidebar:SetBody(self)
    self.sidebar:CreatePanel("Game", nil, "Crash.Game", "PFRyItg")
    self.sidebar:CreatePanel("History", nil, "Crash.History", "rKPSnOg")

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

    net.Start("Crash.Menu")
    net.SendToServer()
end

function PANEL:OnRemove()
    net.Start("Crash.MenuClosed")
    net.SendToServer()

    Crash.Frame = nil

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuClosed then
        UnifiedGambling.NotifyStandaloneMenuClosed("crash")
    end
end

function PANEL:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
    self.sidebar:SetWide(200)
end

vgui.Register("Crash.Frame", PANEL, "XeninUI.Frame")
