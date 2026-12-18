-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/vgui/ui_mgm_frame.lua
if not (MGM and MGM.Kit and MGM.UIState) then return end

local K = MGM.Kit
local S = K.S
local jf = K.Font
local C = K.C

local tabs = {
    { "Event", "Set up and run", "MGM.TabEvent", "mty_evt_lightning" },
    { "Players", "Teams and controls", "MGM.TabPlayers", "mty_evt_group" },
    { "Spawns", "Where players appear", "MGM.TabSpawns", "mty_evt_world" },
    { "Rules", "Damage and defaults", "MGM.TabRules", "mty_evt_shield" },
    { "Roster", "Names and SteamIDs", "MGM.TabRoster", "mty_evt_information" },
}

local function statusTall()
    local pad = S(10)
    return math.max(S(64), pad * 2 + K.LineH(jf(13)) * 2 + K.LineH(jf(16)))
end

local function statusLine(ev)
    if not ev then return "Nothing running", C.Faint end
    if ev.ending then return "Ending", C.Muted end
    if ev.joinsOpen then return "Joins open", C.Green end
    return "Joins locked", C.Red
end

local PANEL = {}

function PANEL:Init()
    self.KitVersion = K.Version

    self:SetSize(math.min(ScrW() - S(80), S(1200)), math.min(ScrH() - S(80), S(760)))
    self:Center()
    self:MakePopup()
    self:SetTitle("MUTINY Gamemaker")
    self:SetAlpha(0)
    self:AlphaTo(255, 0.18, 0)

    self.Sidebar = self:Add("XeninUI.SidebarV2F4")
    self.Sidebar:Dock(LEFT)
    self.Sidebar:SetWide(S(200))

    self.Body = self:Add("Panel")
    self.Body:Dock(FILL)
    self.Body:DockPadding(S(16), S(16), S(16), S(16))

    self.Sidebar:SetBody(self.Body)

    self.Status = self.Sidebar:Add("Panel")
    self.Status:Dock(BOTTOM)
    self.Status:SetTall(statusTall())
    self.Status:DockMargin(S(10), S(10), S(10), S(10))
    self.Status.Paint = function(pnl, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Background)

        local ev = K.Event()
        local pad = S(10)
        local x = S(12)
        local maxW = w - x * 2

        draw.SimpleText("EVENT", jf(13), x, pad, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local title = ev and ev.title or "No event"
        local top = pad + K.LineH(jf(13))
        local bottom = h - pad - K.LineH(jf(13))
        draw.SimpleText(K.Fit(title, jf(16), maxW), jf(16), x, math.floor((top + bottom) / 2), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local text, col = statusLine(ev)
        draw.SimpleText(K.Fit(text, jf(13), maxW), jf(13), x, h - pad, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end

    for _, tab in ipairs(tabs) do
        if vgui.GetControlTable(tab[3]) then
            self.Sidebar:CreatePanel(tab[1], tab[2], tab[3], tab[4], { colors = { Color(158, 53, 210), Color(109, 77, 213) } })
        end
    end

    self.Sidebar:SetActiveByName(MGM.UIState.tab or "Event")
    if not self.Sidebar.Active then
        self.Sidebar:SetActiveByName("Event")
    end
    if not self.Sidebar.Active and self.Sidebar.Sidebar[1] then
        self.Sidebar:SetActive(1)
    end
end

function PANEL:PerformLayout(w, h)
    if self.BaseClass.PerformLayout then
        self.BaseClass.PerformLayout(self, w, h)
    end

    if not IsValid(self.Sidebar) then return end

    local widest = 0
    for _, btn in ipairs(self.Sidebar.Sidebar or {}) do
        surface.SetFont("XeninUI.SidebarV2.Name")
        local nameW = surface.GetTextSize(btn.Name or "")
        surface.SetFont(btn.DescFont or "XeninUI.SidebarV2.Desc")
        local descW = surface.GetTextSize(btn.Desc or "")

        widest = math.max(widest, math.max(nameW, descW) + 8 + (btn.Icon and 68 or 0))
    end

    local want = math.max(S(200), widest)
    if self.Sidebar:GetWide() ~= want then
        self.Sidebar:SetWide(want)
    end
end

function PANEL:Think()
    if self.BaseClass.Think then
        self.BaseClass.Think(self)
    end
    if gui.IsGameUIVisible() and self:IsVisible() then
        gui.HideGameUI()
        self:Remove()
    end
end

function PANEL:OnRemove()
    if self.BaseClass.OnRemove then
        self.BaseClass.OnRemove(self)
    end
    if MGM.Frame == self then
        MGM.Frame = nil
    end
end

vgui.Register("MGM.Frame", PANEL, "XeninUI.Frame")

