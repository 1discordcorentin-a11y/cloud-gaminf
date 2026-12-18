-- oink.industries
-- lua source: addons/mutiny/lua/crash/ui/history.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninUI:CreateFont("Crash.History.Title", 28)

local PANEL = {}

function PANEL:Init()
    self.Title = self:Add("DLabel")
    self.Title:SetTextInset(0, 2)
    self.Title:SetFont("Crash.History.Title")
    self.Title:SetTextColor(Color(220, 220, 220))

    self.Scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    self.Scroll:Dock(FILL)
    self.Scroll:DockMargin(16, 60, 16, 16)

    self.Loading = true
    self.History = {}
    self.RequestID = 0
end

function PANEL:Refresh()
    self.Loading = true
    self.Title:SetText("Loading...")
    self.RequestID = self.RequestID + 1
    local myRequestID = self.RequestID

    net.Start("Crash.RequestHistory")
    net.SendToServer()

    if self.HistoryHook then
        hook.Remove("Crash.HistoryReceived", self.HistoryHook)
    end

    self.HistoryHook = "CrashHistory_" .. tostring(self)

    hook.Add("Crash.HistoryReceived", self.HistoryHook, function(history)
        if !IsValid(self) then
            hook.Remove("Crash.HistoryReceived", self.HistoryHook)
            return
        end

        if myRequestID != self.RequestID then return end

        self.History = history
        self.Loading = false
        self:Populate()
    end)
end

function PANEL:Populate()
    self.Scroll:Clear()

    local amt = #self.History
    if amt == 0 then
        self.Title:SetText("No history available")
    else
        self.Title:SetText("Last " .. math.min(amt, 25) .. " rounds")
    end
    self.Title:SizeToContents()

    for i, round in ipairs(self.History) do
        local row = self.Scroll:Add("Crash.HistoryRow")
        row:Dock(TOP)
        row:DockMargin(0, 0, 8, 8)
        row:SetTall(80)
        row:SetRound(round)
    end
end

function PANEL:OnSwitchedTo()
    timer.Simple(0.1, function()
        if IsValid(self) then
            self:Refresh()
        end
    end)
end

function PANEL:OnRemove()
    if self.HistoryHook then
        hook.Remove("Crash.HistoryReceived", self.HistoryHook)
    end
end

function PANEL:Paint(w, h)
    if self.Loading then
        local x = w / 2
        local y = h / 2
        local size = 150

        XeninUI:DrawLoadingCircle(x, y, size)
    end
end

function PANEL:PerformLayout(w, h)
    self.Title:SetPos(16, 12)
    self.Title:SizeToContents()
end

vgui.Register("Crash.History", PANEL, "XeninUI.Panel")
