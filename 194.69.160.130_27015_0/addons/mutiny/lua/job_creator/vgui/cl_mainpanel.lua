-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/cl_mainpanel.lua
local PANEL = {}

PANEL.UIVersion = 2026101101

local DEPTH = {
    ["JobCreator:MainPanel"] = 0,
    ["JobCreator:TypeSelector"] = 1,
    ["JobCreator:Inspect"] = 1,
    ["JobCreator:CreateJob"] = 2,
}

function PANEL:Init()
    self:ShowHome()
end

function PANEL:NewBackground()
    local old = self.Background

    local bg = self:Add("DPanel")
    bg.Paint = nil
    self.Background = bg

    return bg, old
end

function PANEL:Swap(bg, old, name)
    local dir = (DEPTH[name] or 1) >= (DEPTH[self.Page or "JobCreator:MainPanel"] or 0) and 1 or -1
    self.Page = name

    if IsValid(old) and JobCreator.UI.Transition then
        JobCreator.UI.Transition(self, bg, old, dir)
    else
        if IsValid(old) then old:Remove() end
        bg:Dock(FILL)
    end
end

function PANEL:ShowHome()
    local UI = JobCreator.UI
    local S, C = UI.S, UI.C
    local bg, old = self:NewBackground()

    self.Navbar = bg:Add("XeninUI.Navbar")
    self.Navbar:Dock(TOP)
    self.Navbar:SetTall(S(45))
    self.Navbar:SetBody(bg)
    self.Navbar:AddTab("Your Jobs", "JobCreator:YourJobs")
    self.Navbar:AddTab("Shared Jobs", "JobCreator:SharedJobs")
    self.Navbar.startHeight = S(45)
    self.Navbar:SetActive("Your Jobs")

    local badge = self.Navbar:Add("Panel")
    badge:Dock(RIGHT)
    badge:DockMargin(0, 0, S(14), 0)
    badge:SetMouseInputEnabled(false)
    self.CreditsBadge = badge

    badge.Think = function(s)
        local credits = JobCreator:GetCredits(LocalPlayer())

        if s.Target ~= credits then
            if s.Target ~= nil then s.FlashAt = RealTime() end
            s.Target = credits
        end

        local shown = s.Shown and Lerp(math.min(FrameTime() * 8, 1), s.Shown, credits) or credits
        if math.abs(shown - credits) < 0.5 then shown = credits end
        s.Shown = shown

        local text = JobCreator:FormatCurrency(math.Round(shown))
        if s.Text ~= text then
            s.Text = text
            local want = math.max(UI.TextW("CREDITS", UI.Font(14)), UI.NumWidth(text, UI.Font(20)))
            if s:GetWide() ~= want then s:SetWide(want) end
        end
    end

    badge.Paint = function(s, w, h)
        local flash = s.FlashAt and math.max(0, 1 - (RealTime() - s.FlashAt) / 0.8) or 0
        local col = flash > 0 and Color(Lerp(flash, C.Credits.r, 255), Lerp(flash, C.Credits.g, 255), Lerp(flash, C.Credits.b, 255)) or C.Credits
        local mid = math.floor(h / 2)

        UI.Kick("Credits", w, mid - S(1), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        UI.Num(s.Text or "", UI.Font(20), w, mid - S(3), col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    badge:Think()

    self:Swap(bg, old, "JobCreator:MainPanel")
end

function PANEL:SetPanel(str)
    if str == "JobCreator:MainPanel" then
        self:ShowHome()
        return self.Background
    end

    local bg, old = self:NewBackground()

    local panel = bg:Add(str)
    panel:Dock(FILL)

    self:Swap(bg, old, str)

    return panel
end

vgui.Register("JobCreator:MainPanel", PANEL, "EditablePanel")

