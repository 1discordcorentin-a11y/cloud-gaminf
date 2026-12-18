-- oink.industries
-- lua source: addons/mutiny/lua/plinko/ui/history.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Plinko.History.Title", 28)

local PANEL = {}

function PANEL:Init()
    self.Title = self:Add("DLabel")
    self.Title:SetText("Game History")
    self.Title:SetFont("Plinko.History.Title")
    self.Title:SetTextColor(Color(220, 220, 220))
    self.Title:Dock(TOP)
    self.Title:DockMargin(16, 16, 16, 16)
    self.Title:SetTall(35)

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(16, 0, 16, 16)

    self.Loading = true
    self.History = {}
end

function PANEL:Refresh()
    self.Loading = true

    net.Start("Plinko.RequestHistory")
    net.SendToServer()

    hook.Add("Plinko.HistoryReceived", self, function(self, history)
        if !IsValid(self) then return end

        self.History = history
        self.Loading = false
        self:Populate()
    end)
end

function PANEL:Populate()
    self.Scroll:Clear()

    for i, game in ipairs(self.History) do
        local row = self.Scroll:Add("Plinko.HistoryRow")
        row:Dock(TOP)
        row:DockMargin(0, 0, 8, 8)
        row:SetTall(80)
        row:SetGame(game)
    end
end

function PANEL:OnSwitchedTo()
    self:Refresh()
end

function PANEL:Paint(w, h)
    if self.Loading then
        local x = w / 2
        local y = h / 2
        local size = 150

        XeninUI:DrawLoadingCircle(x, y, size)
    end
end

vgui.Register("Plinko.History", PANEL, "XeninUI.Panel")
