-- oink.industries
-- lua source: addons/mutiny/lua/russianroulette/ui/menu.lua
local PANEL = {}

function PANEL:Init()
    RussianRoulette.Frame = self

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuOpened then
        UnifiedGambling.NotifyStandaloneMenuOpened("russianroulette")
    end

    self.sidebar = self:Add("XeninUI.SidebarV2")
    self.sidebar:Dock(LEFT)
    self.sidebar:SetBody(self)
    self.sidebar:CreatePanel(RussianRoulette.i18n:get("ui.tabs.games", nil, "Games"), nil, "RussianRoulette.Games", "gTzXWGa")
    self.sidebar:CreatePanel(RussianRoulette.i18n:get("ui.tabs.history", nil, "History"), nil, "RussianRoulette.History", "rKPSnOg")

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

    self.sidebar:SetWide(math.max(180, sw))
end

function PANEL:OnRemove()
    RussianRoulette.Frame = nil

    if UnifiedGambling and UnifiedGambling.NotifyStandaloneMenuClosed then
        UnifiedGambling.NotifyStandaloneMenuClosed("russianroulette")
    end
end

vgui.Register("RussianRoulette.Frame", PANEL, "XeninUI.Frame")
