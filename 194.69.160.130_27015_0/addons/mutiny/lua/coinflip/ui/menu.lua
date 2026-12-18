-- oink.industries
-- lua source: addons/mutiny/lua/coinflip/ui/menu.lua
local Sc = MutinyUI.M
local PANEL = {}

function PANEL:Init()
    Coinflip.Frame = self

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuOpened then
        UnifiedGambling.NotifyStandaloneMenuOpened("coinflip")
    end

    self.sidebar = self:Add("XeninUI.SidebarV2")
    self.sidebar:Dock(LEFT)
    self.sidebar:SetBody(self)
    self.sidebar:CreatePanel(Coinflip.i18n:get("ui.tabs.standalone.flips", nil, "Flips"), nil, "Coinflip.Games", "C3MyKJE")
    self.sidebar:CreatePanel(Coinflip.i18n:get("ui.tabs.standalone.history", nil, "History"), nil, "Coinflip.History", "rKPSnOg")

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

    local sw = 0
    for i, v in ipairs(self.sidebar.Sidebar) do
        surface.SetFont("XeninUI.SidebarV2.Name")
        local nameTw = surface.GetTextSize(v.Name or "")
        surface.SetFont("XeninUI.SidebarV2.Desc")
        local descTw = surface.GetTextSize(v.Desc or "")

        local tw = math.max(nameTw, descTw) + 8
        if (v.Icon) then
            tw = tw + 68
        end

        sw = math.max(sw, tw)
    end

    self.sidebar:SetWide(math.max(140, sw))
end

function PANEL:OnRemove()
    Coinflip.Frame = nil

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuClosed then
        UnifiedGambling.NotifyStandaloneMenuClosed("coinflip")
    end
end

vgui.Register("Coinflip.Frame", PANEL, "XeninUI.Frame")

local PANEL = {}

function PANEL:Init()
    self.topNavbar = vgui.Create("Panel", self)
    self.topNavbar:Dock(TOP)

    self.navbar = vgui.Create("XeninUI.Navbar", self.topNavbar)
    self.navbar:Dock(FILL)
    self.navbar:SetBody(self)
    self.navbar:AddTab(Coinflip.i18n:get("ui.tabs.f4.flips", nil, "FLIPS"), "Coinflip.Games")
    self.navbar:AddTab(Coinflip.i18n:get("ui.tabs.f4.history", nil, "HISTORY"), "Coinflip.History")
    self.navbar:SetActive(Coinflip.i18n:get("ui.tabs.f4.flips", nil, "FLIPS"))
end

function PANEL:PerformLayout(w, h)
    self.topNavbar:SetTall(Sc(56))
end

vgui.Register("Coinflip.Frame.F4", PANEL)
