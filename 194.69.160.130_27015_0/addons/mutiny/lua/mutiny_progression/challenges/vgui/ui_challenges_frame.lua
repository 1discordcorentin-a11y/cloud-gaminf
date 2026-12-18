-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/challenges/vgui/ui_challenges_frame.lua
local PANEL = {}

local metricIndexToCtype = {
    ["DailiesCompleted"] = "Daily",
    ["WeekliesCompleted"] = "Weekly",
    ["MonthliesCompleted"] = "Monthly"
}
local ordered = {"MonthliesCompleted", "WeekliesCompleted", "DailiesCompleted"}
function PANEL:Init()
    self:SetSize(800, 500)
    self:Center()
    self:MakePopup()
    self:SetTitle("MUTINY Challenges")

    self.Sidebar = self:Add("XeninUI.SidebarV2")
    self.Sidebar:Dock(LEFT)
    self.Sidebar:SetBody(self)

    self.Panels = {}

    local mainPanel = self.Sidebar:CreatePanel("Challenges", nil, "Challenges.Main", "0DZWUuH")
    self.Panels.Main = mainPanel

    local rerollsPanel = self.Sidebar:CreatePanel("Rerolls", nil, "Challenges.Rerolls", "kgAS8FC")
    self.Panels.Rerolls = rerollsPanel

    local settingsPanel = self.Sidebar:CreatePanel("Settings", nil, "Challenges.Settings", "rDzjHAH")
    self.Panels.Settings = settingsPanel

    self.Sidebar:SetActive(1)
    self.Sidebar.DoneIcon = "JbzUHgx"
    XeninUI:DownloadIcon(self.Sidebar, self.Sidebar.DoneIcon, "DoneIcon")
    self.Sidebar.PaintOver = function(pnl, w, h)
        local bh = w-16
        local y = h - bh - 10

        local rerollsY = y - bh - 10
        draw.RoundedBox(4, 8, rerollsY, w - 16, bh, ColorAlpha(Color(255, 165, 0), 200))
        draw.SimpleText("Rerolls", "XeninUI.SidebarV2.DescSmall", w/2, rerollsY + bh/3, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(Challenges.ChallengesData.RerollsAvailable or 0, "XeninUI.Frame.Title", w/2, rerollsY + bh*2/3, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        for k, ctype in pairs(ordered) do
            local count = Challenges.ChallengesData.Metrics[ctype] or 0
            draw.RoundedBox(4, 8, y, w - 16, bh, ColorAlpha(Challenges.Config.TypeColors[metricIndexToCtype[ctype]], 200))
            draw.SimpleText(count, "XeninUI.Frame.Title", w/2, y + bh/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            y = y - bh - 10
        end

        local iconSize = w*0.65
        XeninUI:DrawIcon(w/2-(bh*0.8)/2, y+10, iconSize, iconSize, pnl, color_white, nil, "DoneIcon")
    end

    F4Menu:AddNavigator(self)

    if IsValid(self.closeBtn) then
        self.closeBtn.DoClick = function()
            self:Hide()
        end
    end
end

function PANEL:Reopen()
    if MutinyWindows and MutinyWindows.IsPiP and MutinyWindows.IsPiP(self) then
        MutinyWindows.ExitPiP(self)
    end

    self:SetVisible(true)
    self:MakePopup()
    self:MoveToFront()

    if self.PanelsDirty then
        self:RefreshPanels()
    end
end

function PANEL:RefreshPanels()
    if not self:IsVisible() then
        self.PanelsDirty = true
        return
    end

    self.PanelsDirty = nil

    if IsValid(self.Sidebar.Panels[1]) and self.Sidebar.Panels[1].RefreshChallenges then
        self.Sidebar.Panels[1]:RefreshChallenges()
    end

    if IsValid(self.Sidebar.Panels[2]) and self.Sidebar.Panels[2].UpdateChallenges then
        self.Sidebar.Panels[2]:UpdateChallenges()
        self.Sidebar.Panels[2]:UpdateRerolls()
    end

    if IsValid(self.Sidebar) then
        self.Sidebar:InvalidateLayout()
    end
end

function PANEL:PerformLayout(w, h)
    self.BaseClass.PerformLayout(self, w, h)
end

vgui.Register("Challenges.Frame", PANEL, "XeninUI.Frame")
