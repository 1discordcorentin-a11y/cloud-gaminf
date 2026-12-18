-- oink.industries
-- lua source: addons/mutiny/lua/crash/ui/bet_row.lua
local Sc = MutinyUI.M

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local function CreateFonts()
    XeninUI:CreateFont("Crash.BetRow.Name", Sc(18))
    XeninUI:CreateFont("Crash.BetRow.Bet", Sc(14))
    XeninUI:CreateFont("Crash.BetRow.Status", Sc(16))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Crash.BetRow.Fonts", CreateFonts)

local STATUS_WON = Color(100, 255, 100)
local STATUS_LIVE = Color(255, 165, 0)
local STATUS_WAITING = Color(150, 150, 150)
local BACKGROUND_WON = Color(30, 60, 30)
local LOCAL_ROW_OVERLAY = Color(255, 255, 255, 10)

local PANEL = {}

function PANEL:Init()
    self.background = XeninUI.Theme.Background

    self.Avatar = self:Add("XeninUI.Avatar")
    self.Avatar:SetVertices(90)

    self.Name = self:Add("DLabel")
    self.Name:SetFont("Crash.BetRow.Name")
    self.Name:SetTextColor(Color(220, 220, 220))

    self.Bet = self:Add("DLabel")
    self.Bet:SetFont("Crash.BetRow.Bet")
    self.Bet:SetTextColor(Color(175, 175, 175))
end

function PANEL:SetBet(sid64, data)
    self.SteamID64 = sid64
    self.BetData = data

    local ply = player.GetBySteamID64(sid64)
    if IsValid(ply) then
        self.Avatar:SetPlayer(ply, 64)
    else
        self.Avatar.avatar:SetSteamID(sid64, 64)
    end

    self.Name:SetText(data.nick)
    self.Name:SizeToContents()

    local curr = Crash:GetCurrency(data.currency)
    self.Bet:SetText(curr:Format(data.bet))
    self.Bet:SizeToContents()

    self:UpdateStatus()
end

function PANEL:UpdateStatus()
    local data = self.BetData
    if !data then return end

    if data.cashedOut then
        local curr = Crash:GetCurrency(data.currency)
        local winnings = math.floor(data.bet * data.cashoutMultiplier)
        self.StatusText = string.format("x%.2f - %s", data.cashoutMultiplier, curr:Format(winnings))
        self.StatusColor = STATUS_WON
        self.background = BACKGROUND_WON
    elseif Crash.GameState == "crashed" then
        self.StatusText = nil
        self.background = XeninUI.Theme.Background
    elseif Crash.GameState == "active" then
        local curr = Crash:GetCurrency(data.currency)
        self.StatusText = curr:Format(math.floor(data.bet * Crash.CurrentMultiplier))
        self.StatusColor = STATUS_LIVE
        self.background = XeninUI.Theme.Background
    else
        self.StatusText = "Waiting"
        self.StatusColor = STATUS_WAITING
        self.background = XeninUI.Theme.Background
    end
end

function PANEL:Think()
    if CurTime() < (self.NextStatusUpdate or 0) then return end
    self.NextStatusUpdate = CurTime() + 0.1
    self:UpdateStatus()
end

function PANEL:Paint(w, h)
    draw.RoundedBox(Sc(6), 0, 0, w, h, self.background)

    if self.SteamID64 == LocalPlayer():SteamID64() then
        draw.RoundedBox(Sc(6), 0, 0, w, h, LOCAL_ROW_OVERLAY)
    end
end

function PANEL:PaintOver(w, h)
    if self.StatusText then
        draw.SimpleText(self.StatusText, "Crash.BetRow.Status", w - Sc(12), h / 2, self.StatusColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:PerformLayout(w, h)
    self.Avatar:SetPos(Sc(8), Sc(8))
    self.Avatar:SetSize(h - Sc(16), h - Sc(16))

    self.Name:SetPos(self.Avatar.x + self.Avatar:GetWide() + Sc(10), Sc(8))
    self.Bet:SetPos(self.Name.x, self.Name.y + self.Name:GetTall() + Sc(2))
end

vgui.Register("Crash.BetRow", PANEL)

