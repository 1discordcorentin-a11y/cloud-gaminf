-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/vgui/bricks_server_unboxingmenu_battles_compact_roulette_x.lua
BRICKS_SERVER.UNBOXING.CASE_BATTLES = BRICKS_SERVER.UNBOXING.CASE_BATTLES or {}
CaseBattles = BRICKS_SERVER.UNBOXING.CASE_BATTLES
local CaseBattles = CaseBattles
local IsValid = IsValid
local pairs = pairs
local CurTime = CurTime
local math_floor = math.floor

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

AccessorFunc(PANEL, "m_SlotSize", "SlotSize", FORCE_NUMBER)
AccessorFunc(PANEL, "m_SlotSpacing", "SlotSpacing", FORCE_NUMBER)
AccessorFunc(PANEL, "m_TotalItems", "TotalItems", FORCE_NUMBER)
AccessorFunc(PANEL, "m_PinColor", "PinColor", FORCE_COLOR)

function PANEL:SetSlotSize(n) self.m_SlotSize = math.Round(n) end
function PANEL:SetSlotSpacing(n) self.m_SlotSpacing = math.Round(n) end

function PANEL:Init()
    self:SetSlotSize(math.Round(Scale(64)))
    self:SetSlotSpacing(math.Round(Scale(4)))
    self:SetPinColor(XeninUI.Theme.Accent)
    self:SetTotalItems(CaseBattles.CONFIG.RoulettePayloadItems or 60)

    self.RollBack = vgui.Create("DPanel", self)
    self.RollBack.Paint = function() end

    self.Pin = vgui.Create("DPanel", self)
    self.Pin.Paint = function(s, w, h)
        surface.SetDrawColor(self.m_PinColor)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(color_white)
        surface.DrawRect(0, 0, w, Scale(2))
        surface.DrawRect(0, h - Scale(2), w, Scale(2))
    end
end

function PANEL:SetCaseID(caseID)
    if type(caseID) ~= "number" then caseID = tonumber(string.sub(caseID, 6)) end
    self.CaseID = caseID
end

function PANEL:SetReel(reel, targetSlot)
    self.Reel = reel
    self.TargetSlot = targetSlot or math_floor((#reel) * 0.75)
    self:SetTotalItems(#reel)
end

function PANEL:FillPanel()
    self.RollBack:Stop()
    self.RollBack:Clear()
    self.RollBack:SetPos(0, 0)
    if IsValid(self.HighlightSlot) then self.HighlightSlot:SetAlwaysHovered(false) end
    self.HighlightSlot = nil
    self.CreatedSlots = {}
    self.FinalItemSlotX = 0
    self.FinalItemSlotKey = self.TargetSlot or math_floor(self.m_TotalItems * 0.75)

    local Resolve = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
    local validPool = {}
    if self.Reel then
        for i = 1, self.m_TotalItems do
            local key = self.Reel[i]
            if key and key ~= "" and Resolve(key) then
                validPool[#validPool + 1] = key
            end
        end
    end

    local foundFinal = false

    for i = 1, self.m_TotalItems do
        local slot = self.RollBack:Add("bricks_server_unboxingmenu_itemslot_x")
        slot:SetSize(self.m_SlotSize, self.m_SlotSize)
        slot:Dock(LEFT)
        slot:DockMargin(0, 0, self.m_SlotSpacing, 0)

        if i ~= self.FinalItemSlotKey then
            local key = self.Reel and self.Reel[i]
            if not (key and key ~= "" and Resolve(key)) then
                key = #validPool > 0 and validPool[math.random(#validPool)] or nil
            end
            if key then
                slot:FillPanel(key, 1)
                if IsValid(slot.Button) then
                    local pts = CaseBattles:GetPointsFromItem(key)
                    slot.Button:SetCooltip(pts .. " point" .. (pts == 1 and "" or "s"), 0)
                end
            end
        else
            foundFinal = true
        end

        if not foundFinal then
            self.FinalItemSlotX = self.FinalItemSlotX + self.m_SlotSize + self.m_SlotSpacing
        end

        self.CreatedSlots[i] = slot
    end
end

function PANEL:Roll(value, callback, noSound, crystal)
    local keySlot = self.CreatedSlots and self.CreatedSlots[self.FinalItemSlotKey]
    if not IsValid(keySlot) then return end

    if IsValid(self.HighlightSlot) then self.HighlightSlot:SetAlwaysHovered(false) end
    self.HighlightSlot = nil

    self.RollBack:SetPos(0, 0)
    self.RollBack.FinalSlot = keySlot
    if value and value ~= "" then
        keySlot:SetInstanceDataOverride(crystal and crystal ~= "" and { Crystal = crystal } or nil)
        keySlot:FillPanel(value, 1)
        if IsValid(keySlot.Button) then
            local pts = CaseBattles:GetPointsFromItem(value)
            keySlot.Button:SetCooltip(pts .. " point" .. (pts == 1 and "" or "s"), 0)
        end
    end

    local maxOffset = math_floor((self.m_SlotSize - Scale(20)) / 2)
    local centerOffset = maxOffset > 0 and math.random(-maxOffset, maxOffset) or 0
    local toX = -(self.FinalItemSlotX + ((self.m_SlotSize - self:GetWide()) / 2)) + centerOffset
    local startX = 0
    local duration = CaseBattles.CONFIG.RoundUnboxTime or 8
    local slotStep = self.m_SlotSize + self.m_SlotSpacing

    self.RollBack.AnimStart = SysTime()
    self.RollBack.AnimDuration = duration
    self.RollBack.AnimFromX = startX
    self.RollBack.AnimToX = toX
    self.RollBack.AnimDone = false
    self.RollBack.AnimLastSoundX = 0
    self.RollBack.AnimLastSoundAt = 0

    local pnlSelf = self
    self.RollBack.Think = function(s)
        if s.AnimDone then return end
        local now = SysTime()
        local t = (now - s.AnimStart) / s.AnimDuration
        if t >= 1 then
            t = 1
            s:SetPos(s.AnimToX, 0)
            s.AnimDone = true
            if IsValid(s.FinalSlot) then
                s.FinalSlot:SetAlwaysHovered(true)
                pnlSelf.HighlightSlot = s.FinalSlot
            end
            if not noSound then
                surface.PlaySound("bricks_server/ui_unboxing_open.wav")
            end
            if callback then callback(value, s.FinalSlot) end
            return
        end

        local eased = 1 - math.pow(1 - t, 3.2)
        local x = s.AnimFromX + (s.AnimToX - s.AnimFromX) * eased
        s:SetPos(x, 0)

        if noSound then return end

        if x < s.AnimLastSoundX - slotStep then
            surface.PlaySound("bricks_server/ui_unboxing_scroll.wav")
            s.AnimLastSoundX = s.AnimLastSoundX - slotStep
        end
    end
end

function PANEL:PerformLayout(w, h)
    self.RollBack:SetSize((self.m_TotalItems * (self.m_SlotSize + self.m_SlotSpacing)) - self.m_SlotSpacing, h)
    self.Pin:SetSize(Scale(4), h)
    self.Pin:SetPos((w - Scale(4)) / 2, 0)
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(4, 0, 0, w, h, XeninUI.Theme.Background)
end

vgui.Register("bricks_server_unboxingmenu_battles_compact_roulette_x", PANEL, "DPanel")

