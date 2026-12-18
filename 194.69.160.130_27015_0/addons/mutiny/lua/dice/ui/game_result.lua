-- oink.industries
-- lua source: addons/mutiny/lua/dice/ui/game_result.lua
local Sc = MutinyUI.M
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local function CreateFonts()
    XeninUI:CreateFont("Dice.Result.Number", Sc(56))
    XeninUI:CreateFont("Dice.Result.Label", Sc(20))
    XeninUI:CreateFont("Dice.Result.Tick", Sc(13))
end
CreateFonts()
hook.Add("OnScreenSizeChanged", "Dice.Result.Fonts", CreateFonts)

local PANEL = {}

local greenColor = Color(46, 204, 113)
local redColor = Color(231, 76, 60)
local railColor = Color(35, 38, 45)
local outlineColor = Color(20, 22, 28)
local handleColor = Color(220, 220, 220)
local handleBorder = Color(150, 150, 150)
local mutedColor = Color(150, 150, 150)
local secondaryColor = Color(180, 180, 180)

local function easeOutCubic(t)
    return 1 - (1 - t) * (1 - t) * (1 - t)
end

function PANEL:Init()
    self.Target = 50.00
    self.Mode = "over"
    self.Result = nil
    self.Rolling = false
    self.AnimProgress = 0
    self.FlashResult = 50.00
    self.ShowResult = false
    self.Won = false
    self.MarkerAnimProgress = 1
    self.MarkerStartFrac = 0.5
    self.RecentResults = {}
    self.ResultFlashAlpha = 0
    self.Dragging = false
    self.ConvergeFrom = 50

    self.BarX = 50
    self.BarW = 400
    self.BarY = 200
    self.BarH = 30

    self:SetCursor("arrow")
end

function PANEL:SetTarget(target, mode)
    self.Target = target
    self.Mode = mode
end

function PANEL:StartRoll(result, won)
    self.Result = result
    self.Won = won
    self.Rolling = true
    self.AnimProgress = 0
    self.ShowResult = false
    self.ConvergeFrom = self.Target
    self.MarkerAnimProgress = 0
    self.MarkerStartFrac = self.Target / 100
    self.ResultFlashAlpha = 0
end

function PANEL:OnRollComplete(data)
    table.insert(self.RecentResults, 1, {
        result = data.rollResult,
        won = data.won,
        target = data.target,
        mode = data.mode
    })
    if #self.RecentResults > 20 then
        table.remove(self.RecentResults)
    end
end

function PANEL:OnMousePressed(mc)
    if mc != MOUSE_LEFT then return end
    local mx, my = self:ScreenToLocal(gui.MouseX(), gui.MouseY())

    local handleW = 16
    local handleH = self.BarH + 14
    local handleX = self.BarX + self.BarW * (self.Target / 100) - handleW / 2
    local handleY = self.BarY - 7

    if mx >= handleX - 6 and mx <= handleX + handleW + 6 and my >= handleY - 6 and my <= handleY + handleH + 6 then
        self.Dragging = true
        self:MouseCapture(true)
    end
end

function PANEL:OnMouseReleased(mc)
    if mc != MOUSE_LEFT then return end
    if self.Dragging then
        self.Dragging = false
        self:MouseCapture(false)
    end
end

function PANEL:Think()
    if self.Dragging then
        local mx = self:ScreenToLocal(gui.MouseX(), 0)
        local frac = math.Clamp((mx - self.BarX) / self.BarW, 0.02, 0.98)
        self.Target = math.floor(frac * 10000) / 100
        self.Target = math.Clamp(self.Target, 2, 98)
        if self.OnTargetChanged then
            self:OnTargetChanged(self.Target)
        end
    end

    if self.Rolling then
        self.AnimProgress = self.AnimProgress + FrameTime() * 1.0
        if self.AnimProgress < 0.5 then
            self.FlashResult = math.random(0, 10000) / 100
            self.ConvergeFrom = self.FlashResult
        elseif self.AnimProgress < 0.8 then
            local t = (self.AnimProgress - 0.5) / 0.3
            self.FlashResult = Lerp(easeOutCubic(t), self.ConvergeFrom, self.Result)
        else
            self.FlashResult = self.Result
            if !self.ShowResult then
                self.ShowResult = true
                self.ResultFlashAlpha = 1
                if self.OnReveal then
                    self:OnReveal()
                end
            end
            local markerT = (self.AnimProgress - 0.8) / 0.2
            self.MarkerAnimProgress = math.min(1, easeOutCubic(markerT))
        end

        if self.AnimProgress >= 1 then
            self.Rolling = false
            self.ShowResult = true
            self.AnimProgress = 1
            self.MarkerAnimProgress = 1
        end
    end

    if self.ResultFlashAlpha > 0 and !self.Rolling then
        self.ResultFlashAlpha = math.max(0, self.ResultFlashAlpha - FrameTime() * 2)
    end
end

function PANEL:Paint(w, h)
    XeninUI:DrawRoundedBox(Sc(6), 0, 0, w, h, XeninUI.Theme.Navbar)

    local barPad = Sc(50)
    local barX = barPad
    local barW = w - barPad * 2
    local barY = math.floor(h * 0.5)
    local barH = Sc(30)
    local barR = barH / 2
    local outlineSize = Sc(4)
    local targetFrac = self.Target / 100

    self.BarX = barX
    self.BarW = barW
    self.BarY = barY
    self.BarH = barH

    local resultY = barY - Sc(60)
    local shadow = Sc(1)

    local displayResult = self.FlashResult
    local resultColor = secondaryColor

    if self.ShowResult or self.Rolling then
        if self.ShowResult then
            displayResult = self.Result
            resultColor = self.Won and greenColor or secondaryColor
        end

        draw.SimpleText(string.format("%.2f", displayResult), "Dice.Result.Number",
            w / 2 + shadow, resultY + shadow, Color(0, 0, 0, 80), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(string.format("%.2f", displayResult), "Dice.Result.Number",
            w / 2, resultY, resultColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText("Roll to play", "Dice.Result.Label",
            w / 2 + shadow, resultY + shadow, Color(0, 0, 0, 40), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Roll to play", "Dice.Result.Label",
            w / 2, resultY, mutedColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    for i = 0, 4 do
        local frac = i / 4
        local tickX = barX + barW * frac
        draw.SimpleText(tostring(i * 25), "Dice.Result.Tick", tickX, barY - Sc(18), mutedColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end

    draw.RoundedBox(barR + outlineSize, barX - outlineSize, barY - outlineSize, barW + outlineSize * 2, barH + outlineSize * 2, outlineColor)

    draw.RoundedBox(barR, barX, barY, barW, barH, railColor)

    local leftW = math.max(0, math.floor(barW * targetFrac))
    local rightW = math.max(0, barW - leftW)

    if self.Mode == "over" then
        if leftW > 0 then
            draw.RoundedBoxEx(barR, barX, barY, leftW, barH, redColor, true, false, true, false)
        end
        if rightW > 0 then
            draw.RoundedBoxEx(barR, barX + leftW, barY, rightW, barH, greenColor, false, true, false, true)
        end
    else
        if leftW > 0 then
            draw.RoundedBoxEx(barR, barX, barY, leftW, barH, greenColor, true, false, true, false)
        end
        if rightW > 0 then
            draw.RoundedBoxEx(barR, barX + leftW, barY, rightW, barH, redColor, false, true, false, true)
        end
    end

    if self.ResultFlashAlpha > 0 and self.ShowResult and self.Won then
        draw.RoundedBox(barR, barX, barY, barW, barH, Color(greenColor.r, greenColor.g, greenColor.b, self.ResultFlashAlpha * 40))
    end

    local handleW = Sc(16)
    local handleH = barH + Sc(14)
    local hx = barX + barW * targetFrac - handleW / 2
    local hy = barY - Sc(7)
    local edge = Sc(1)

    draw.RoundedBox(Sc(4), hx - edge, hy - edge, handleW + edge * 2, handleH + edge * 2, handleBorder)
    draw.RoundedBox(Sc(4), hx, hy, handleW, handleH, handleColor)

    local gripH = handleH * 0.35
    local gripY = hy + (handleH - gripH) / 2
    for i = -1, 1 do
        surface.SetDrawColor(handleBorder.r, handleBorder.g, handleBorder.b, 180)
        surface.DrawRect(hx + handleW / 2 + i * Sc(3), gripY, edge, gripH)
    end

    if self.ShowResult or self.AnimProgress > 0.8 then
        local markerFrac
        if self.MarkerAnimProgress < 1 then
            markerFrac = Lerp(self.MarkerAnimProgress, self.MarkerStartFrac, self.Result / 100)
        else
            markerFrac = self.Result / 100
        end
        local mx = barX + barW * markerFrac
        local lineTop = barY - Sc(10)
        local lineBot = barY + barH + Sc(10)
        local lineW = Sc(3)
        local capW, capH = Sc(11), Sc(3)

        surface.SetDrawColor(0, 0, 0, 100)
        surface.DrawRect(mx - lineW / 2 + edge, lineTop + edge, lineW, lineBot - lineTop)

        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawRect(mx - lineW / 2, lineTop, lineW, lineBot - lineTop)

        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawRect(mx - (capW - 1) / 2, lineTop, capW, capH)

        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawRect(mx - (capW - 1) / 2, lineBot - capH, capW, capH)
    end
end

vgui.Register("Dice.GameResult", PANEL, "XeninUI.Panel")

