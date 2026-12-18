-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/client/cl_hud.lua

local LocalPlayer = LocalPlayer
local IsValid = IsValid
local ipairs = ipairs
local CurTime = CurTime
local ScrW, ScrH = ScrW, ScrH
local math_Round = math.Round
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText
local surface_SetDrawColor = surface.SetDrawColor

local _shadowColor150 = Color(0, 0, 0, 150)
local _shadowColor100 = Color(0, 0, 0, 100)
local _xpGreenColor = Color(56, 255, 133)
local _reasonTextColor = Color(200, 200, 200)
local _bgDynColor = Color(0, 0, 0, 0)
local _xpGlowColor = Color(56, 255, 133, 255)

local _createdFonts = {}

HUD = HUD or {}
HUD.Panels = HUD.Panels or {}

function HUD:AddToPanel(name)
    if self.Panels[name] and IsValid(self.Panels[name]) then
        self.Panels[name]:Remove()
    end
    self.Panels[name] = vgui.Create(name)
    return self.Panels[name]
end

function HUD:RemovePanel(name)
    if self.Panels[name] and IsValid(self.Panels[name]) then
        self.Panels[name]:Remove()
        self.Panels[name] = nil
    end
end

function HUD:GetPanel(name)
    return self.Panels[name]
end

function HUD:GetScaledFont(size, scale)
    local px = math.Round(size * (scale or 1))
    local name = "Leveling_HUD_" .. px

    if not _createdFonts[name] then
        _createdFonts[name] = true

        surface.CreateFont(name, {
            font = "Montserrat Bold",
            size = math.Round(px * (ScrH() / 1080)),
            weight = 700,
            antialias = true
        })
    end

    return name
end

Level = Level or {}

for _, size in ipairs({14, 16, 17, 18, 20, 22, 24, 26, 28, 30, 32, 36, 40, 48, 56, 64}) do
    _createdFonts["Leveling_HUD_" .. size] = true

    surface.CreateFont("Leveling_HUD_" .. size, {
        font = "Montserrat Bold",
        size = math.Round(size * (ScrH() / 1080)),
        weight = 700,
        antialias = true
    })
end

local PANEL = {}

function PANEL:Init()
    self.Frac = 0
    self.DisplayFrac = 0
    self.Alpha = 0
    self.scale = 1
    self.FadingOut = nil
    self.FadeOut = CurTime() + 10

    self.PulseAlpha = 0
    self.LevelScale = 1
    self.ShakeX = 0
    self.ShakeY = 0
    self.Particles = {}

    local ss = ScrH() / 1080
    self.height = math.Round(10 * self.scale * ss)
    self.barHeight = 54 * self.scale * ss

    local ply = LocalPlayer()
    self.Level = ply:GetLevel()
    local xp = ply:GetXP()
    local requiredXP = Leveling:CalculateXPLimit(self.Level)
    self.Frac = requiredXP > 0 and (xp / requiredXP) or 0
    self.DisplayFrac = self.Frac
    self.DisplayXP = 0
    self.TotalXP = 0
    self.DisplayReason = ""

    self.LastXP = xp
    self.LastLevel = self.Level

    self.XPFont = HUD:GetScaledFont(17, self.scale)
    self.PercentageFont = HUD:GetScaledFont(16, self.scale)
    self.LevelFont = HUD:GetScaledFont(24, self.scale)
    self.LevelFontSmall = HUD:GetScaledFont(20, self.scale)
    self.ReasonFont = HUD:GetScaledFont(14, self.scale)

    self:SetScale(self.scale)
end

function PANEL:CreateLevelUpAnimation()
    local skillPointsEarned = Leveling.Config.PerkPointsPerLevel or 1
    if LocalPlayer():GetNW2Int("Leveling:Prestige", 0) > 0 and self.Level % Leveling.Config.PrestigePointEvery ~= 0 then
        skillPointsEarned = 0
    end

    local levelUp = vgui.GetWorldPanel():Add("DPanel")
    levelUp:SetSize(ScrW(), math.Round(200 * (ScrH() / 1080)))
    levelUp:SetPos(0, ScrH() * 0.35)
    levelUp.Alpha = 0
    levelUp.Scale = 0.8
    levelUp.StartTime = CurTime()

    levelUp.Paint = function(pnl, w, h)

        local alpha = pnl.Alpha

        local matrix = Matrix()
        matrix:Translate(Vector(w/2, h/2, 0))
        matrix:Scale(Vector(pnl.Scale, pnl.Scale, 1))
        matrix:Translate(Vector(-w/2, -h/2, 0))

        cam.PushModelMatrix(matrix)

        draw.SimpleText("LEVEL " .. self.Level, "Leveling_HUD_48", w/2, 40,
            ColorAlpha(Color(255, 215, 0), alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if skillPointsEarned > 0 then
            local spText = "+" .. skillPointsEarned .. " Skill Point" .. (skillPointsEarned > 1 and "s" or "")
            draw.SimpleText(spText, "Leveling_HUD_28", w/2, 90,
                ColorAlpha(Color(255, 255, 255), alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            draw.SimpleText("Press F6 to spend", "Leveling_HUD_20", w/2, 125,
                ColorAlpha(Color(200, 200, 200), alpha * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        cam.PopModelMatrix()
    end

    levelUp:LerpAlpha(255, 0.4)
    levelUp:Lerp("Scale", 1, 0.4)

    timer.Simple(3, function()
        if IsValid(levelUp) then
            levelUp:LerpAlpha(0, 0.6)
            levelUp:Lerp("Scale", 0.9, 0.6, function()
                if IsValid(levelUp) then
                    levelUp:Remove()
                end
            end)
        end
    end)

    surface.PlaySound("buttons/button15.wav")

    self.ShakeX = 2
    self.ShakeY = 2
    self.LevelScale = 1.1
end

function PANEL:CreatePrestigeAnimation()
    local prestige = vgui.GetWorldPanel():Add("DPanel")
    prestige:SetSize(ScrW(), math.Round(300 * (ScrH() / 1080)))
    prestige:SetPos(0, ScrH() * 0.25)
    prestige.Alpha = 0
    prestige.Scale = 0.1
    prestige.Rotation = 0
    prestige.StartTime = CurTime()

    prestige.Paint = function(pnl, w, h)
        local time = CurTime() - pnl.StartTime
        pnl.Rotation = time * 50

        local hue = (time * 100) % 360
        local rainbowColor = HSVToColor(hue, 1, 1)

        local matrix = Matrix()
        matrix:Translate(Vector(w/2, h/2, 0))
        matrix:Scale(Vector(pnl.Scale, pnl.Scale, 1))
        matrix:Translate(Vector(-w/2, -h/2, 0))

        cam.PushModelMatrix(matrix)

        for i = 1, 8 do
            local offset = i * 3
            draw.SimpleText("PRESTIGE!", "Leveling_HUD_64", w/2 + math.sin(time * 2 + i) * offset, h/2 - 40 + math.cos(time * 2 + i) * offset,
                ColorAlpha(rainbowColor, pnl.Alpha * (0.8 - i * 0.1)), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        draw.SimpleText("PRESTIGE!", "Leveling_HUD_64", w/2, h/2 - 40,
            ColorAlpha(Color(255, 255, 255), pnl.Alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local prestigeLevel = LocalPlayer():GetPrestige()
        draw.SimpleText("Prestige " .. prestigeLevel, "Leveling_HUD_36", w/2, h/2 + 30,
            ColorAlpha(rainbowColor, pnl.Alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        cam.PopModelMatrix()
    end

    prestige:LerpAlpha(255, 0.3)
    prestige:Lerp("Scale", 1.2, 0.5, function()
        prestige:Lerp("Scale", 1, 0.2)
    end)

    timer.Simple(5, function()
        if IsValid(prestige) then
            prestige:LerpAlpha(0, 1)
            prestige:Lerp("Scale", 2, 1)
            timer.Simple(1, function()
                if IsValid(prestige) then
                    prestige:Remove()
                end
            end)
        end
    end)

    for i = 1, 50 do
        timer.Simple(i * 0.02, function()
            if not IsValid(self) then return end

            local angle = math.random() * math.pi * 2
            local speed = math.random(200, 400)

            local star = self:Add("DPanel")
            local starSs = ScrH() / 1080
            star:SetSize(math.Round(20 * starSs), math.Round(20 * starSs))
            star:SetPos(self:GetWide() / 2, math.Round(27 * starSs))
            star.vx = math.cos(angle) * speed
            star.vy = math.sin(angle) * speed
            star.lifetime = 3
            star.startTime = CurTime()
            star.rotation = math.random(0, 360)

            star.Paint = function(pnl, w, h)
                local age = CurTime() - pnl.startTime
                local alpha = math.max(0, 1 - (age / pnl.lifetime))

                pnl.rotation = pnl.rotation + 200 * FrameTime()

                local matrix = Matrix()
                matrix:Translate(Vector(w/2, h/2, 0))
                matrix:Rotate(Angle(0, pnl.rotation, 0))
                matrix:Translate(Vector(-w/2, -h/2, 0))

                cam.PushModelMatrix(matrix)
                draw.SimpleText("★", "Leveling_HUD_20", w/2, h/2,
                    ColorAlpha(Color(255, 215, 0), alpha * 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                cam.PopModelMatrix()
            end

            star.Think = function(pnl)
                if CurTime() - pnl.startTime > pnl.lifetime then
                    pnl:Remove()
                    return
                end
                local x, y = pnl:GetPos()
                pnl:SetPos(x + pnl.vx * FrameTime(), y + pnl.vy * FrameTime())
                pnl.vx = pnl.vx * 0.98
                pnl.vy = pnl.vy * 0.98
            end
        end)
    end

    surface.PlaySound("garrysmod/save_load4.wav")
    timer.Simple(0.2, function()
        surface.PlaySound("garrysmod/content_downloaded.wav")
    end)

    self.ShakeX = 20
    self.ShakeY = 20
    self.LevelScale = 3
end

local paintPanel, paintW, paintBarH = nil, 0, 0
local blurMat, gradientMat
local pulseColor = Color(0, 0, 0, 0)
local scaleMatrix = Matrix()
local scaleVec = Vector()
local PERCENT = { "25%", "50%", "75%" }

local function maskCircle()
    XeninUI:DrawCachedCircle(paintPanel.maskCircle, color_white)
end

local function blurBackdrop()
    local self = paintPanel
    if not blurMat then blurMat = Material("pp/blurscreen") end
    if blurMat then
        local x, y = self:LocalToScreen(0, 0)
        surface.SetDrawColor(255, 255, 255, self:GetAlpha())
        surface.SetMaterial(blurMat)
        render.SetScissorRect(x, y, x + paintW, y + paintBarH, true)
        surface.DrawTexturedRect(x * -1, y * -1, ScrW(), ScrH())
        render.SetScissorRect(0, 0, 0, 0, false)
    end
    surface.SetDrawColor(0, 0, 0, (self.Alpha / 255) * 150)
    surface.DrawRect(0, 0, paintW, paintBarH)
end

local function backgroundCircle()
    XeninUI:DrawCachedCircle(paintPanel.circle, XeninUI.Theme.Background)
end

local function progressArc()
    XeninUI:DrawCachedArc(paintPanel.ArcPoly, XeninUI.Theme.Purple)
end

local function pulse(alpha)
    local c = XeninUI.Theme.Purple
    pulseColor.r, pulseColor.g, pulseColor.b, pulseColor.a = c.r, c.g, c.b, alpha
    return pulseColor
end

function PANEL:Paint(w, h)
    if self:GetAlpha() <= 0 then return end

    local ss = ScrH() / 1080
    local barHeight = 54 * self.scale * ss

    self.DisplayFrac = Lerp(FrameTime() * 5, self.DisplayFrac, self.Frac)
    self.PulseAlpha = math.max(0, self.PulseAlpha - FrameTime() * 200)
    self.LevelScale = Lerp(FrameTime() * 10, self.LevelScale, 1)
    self.ShakeX = Lerp(FrameTime() * 10, self.ShakeX, 0)
    self.ShakeY = Lerp(FrameTime() * 10, self.ShakeY, 0)

    paintPanel, paintW, paintBarH = self, w, barHeight

    if self.PulseAlpha > 0 then

        local circleGlowSize = barHeight/2 + 5
        draw.RoundedBox(circleGlowSize, -5, barHeight/2 - circleGlowSize, circleGlowSize * 2, circleGlowSize * 2, pulse(self.PulseAlpha * 0.3))

        local barLineHeight = self.height or 8
        local barY = barHeight / 2 - barLineHeight / 2
        draw.RoundedBox(barLineHeight/2, barHeight - 5, barY - 5, w - barHeight + 10, barLineHeight + 10, pulse(self.PulseAlpha * 0.3))
    end

    XeninUI:Mask(maskCircle, blurBackdrop)
    XeninUI:MaskInverse(maskCircle, backgroundCircle)

    local levelX = barHeight/2 + self.ShakeX * math.sin(CurTime() * 50)
    local levelY = barHeight/2 + self.ShakeY * math.sin(CurTime() * 45)
    local levelFont = self.Level >= 100 and self.LevelFontSmall or self.LevelFont

    draw.SimpleText(self.Level, levelFont, levelX + 1, levelY + 1, _shadowColor150, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if self.LevelScale > 1.01 then
        scaleMatrix:Identity()
        scaleVec:SetUnpacked(levelX, levelY, 0)
        scaleMatrix:Translate(scaleVec)
        scaleVec:SetUnpacked(self.LevelScale, self.LevelScale, 1)
        scaleMatrix:Scale(scaleVec)
        scaleVec:SetUnpacked(-levelX, -levelY, 0)
        scaleMatrix:Translate(scaleVec)

        cam.PushModelMatrix(scaleMatrix)
        draw.SimpleText(self.Level, levelFont, levelX, levelY, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.PopModelMatrix()
    else
        draw.SimpleText(self.Level, levelFont, levelX, levelY, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local height = self.height or 8
    local x = barHeight
    local y = barHeight / 2 - height / 2
    XeninUI:DrawRoundedBoxEx(height / 2, x - 1, y, w - x, height, XeninUI.Theme.Background, false, true, false, true)

    local frac = self.DisplayFrac
    local total = w - barHeight
    local fracEndCircle = barHeight / total
    local angCircle = math.Clamp(frac / fracEndCircle, 0, 1)
    angCircle = angCircle * 360

    local arcKey = math.floor(angCircle * 2 + 0.5)
    if self.ArcKey ~= arcKey or self.ArcH ~= barHeight then
        self.ArcKey, self.ArcH = arcKey, barHeight
        self.ArcPoly = XeninUI:CalculateArc(barHeight / 2, barHeight / 2, 98, arcKey / 2, barHeight / 2, 90)
    end

    XeninUI:MaskInverse(maskCircle, progressArc)

    local barFrac = 0

    if angCircle >= 360 then
        barFrac = (frac - fracEndCircle) / (1 - fracEndCircle)
    end

    local aX, aY = self:LocalToScreen()
    render.SetScissorRect(aX + x - 1, aY + y, aX + x - 1 + ((w - x) * barFrac), aX + y + height, true)
    XeninUI:DrawRoundedBoxEx(height / 2, x - 1, y, w - x, height, XeninUI.Theme.Purple, false, true, false, true)
    render.SetScissorRect(0, 0, ScrW(), ScrH(), false)

    if barFrac > 0 then

        local barWidth = w - barHeight
        local filledBarWidth = barWidth * barFrac

        local shimmerSpeed = 200
        local shimmerWidth = 100
        local shimmerCycle = (CurTime() * shimmerSpeed) % (filledBarWidth + shimmerWidth)
        local shimmerX = shimmerCycle - shimmerWidth

        if shimmerX < filledBarWidth and shimmerX + shimmerWidth > 0 then

            local clipStart = aX + x
            local clipEnd = aX + x + math.min(shimmerX + shimmerWidth, filledBarWidth)
            render.SetScissorRect(clipStart, aY + y, clipEnd, aY + y + height, true)

            surface.SetDrawColor(255, 255, 255, 30)
            if not gradientMat then gradientMat = Material("gui/center_gradient") end
            surface.SetMaterial(gradientMat)
            surface.DrawTexturedRect(x + math.max(0, shimmerX), y - 2, shimmerWidth, height + 4)

            render.SetScissorRect(0, 0, ScrW(), ScrH(), false)
        end
    end

    local thickness = 4 * self.scale
    for i = 1, 3 do
        local x = (0.25 * i) * w
        surface.SetDrawColor(65, 65, 65)
        surface.DrawRect(x - thickness, y, thickness, height)
        draw.SimpleText(PERCENT[i], self.PercentageFont, x - thickness + 1, y - thickness + 1, _shadowColor150, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(PERCENT[i], self.PercentageFont, x - thickness, y - thickness, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
    end

    if self.DisplayXP > 0 then
        local shown = math.Round(self.DisplayXP)
        if self.XPShown ~= shown or self.XPShownFont ~= self.XPFont then
            self.XPShown, self.XPShownFont = shown, self.XPFont
            self.XPText = "+" .. string.Comma(shown) .. " XP"
            surface.SetFont(self.XPFont)
            self.XPTextW = surface.GetTextSize(self.XPText)
        end
        local str = self.XPText
        local x = math.max(barHeight, frac * w - self.XPTextW)

        if self.PulseAlpha > 0 then
            _xpGlowColor.a = self.PulseAlpha
            draw.SimpleText(str, self.XPFont, x, y + height, _xpGlowColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        draw.SimpleText(str, self.XPFont, x + 1, y + height + 1, _shadowColor150, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        _xpGreenColor.a = 255
        draw.SimpleText(str, self.XPFont, x, y + height, _xpGreenColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        if self.DisplayReason and self.DisplayReason ~= "" then
            local reasonFont = self.ReasonFont or HUD:GetScaledFont(14, self.scale)
            if self.ReasonShown ~= self.DisplayReason or self.ReasonShownFont ~= reasonFont then
                self.ReasonShown, self.ReasonShownFont = self.DisplayReason, reasonFont
                self.ReasonText = "for " .. self.DisplayReason
                surface.SetFont(reasonFont)
                self.ReasonW, self.ReasonH = surface.GetTextSize(self.ReasonText)
            end
            local reasonStr, rw, rh = self.ReasonText, self.ReasonW, self.ReasonH
            _bgDynColor.a = math.min(100, self.PulseAlpha * 0.4)
            draw.RoundedBox(4, x - 2, y + height + 16, rw + 4, rh + 4, _bgDynColor)

            if self.PulseAlpha > 0 then
                _xpGlowColor.a = self.PulseAlpha * 0.7
                draw.SimpleText(reasonStr, reasonFont, x, y + height + 18, _xpGlowColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end

            draw.SimpleText(reasonStr, reasonFont, x + 1, y + height + 18 + 1, _shadowColor100, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(reasonStr, reasonFont, x, y + height + 18, _reasonTextColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end
end

function PANEL:CalculateCached()
    local w = self:GetWide()
    local ss = ScrH() / 1080
    local h = self.barHeight or (54 * self.scale * ss)
    local height = self.height or 8
    self.maskCircle = XeninUI:CalculateCircle(h / 2, h / 2, h / 2 - height, 90)
    self.circle = XeninUI:CalculateCircle(h / 2, h / 2, h / 2, 90)
end

function PANEL:Think()

    local ply = LocalPlayer()
    if IsValid(ply) then
        local currentXP = ply:GetXP()
        local currentLevel = ply:GetLevel()
        local currentPrestige = ply:GetPrestige()

        self.LastPrestige = self.LastPrestige or currentPrestige

        if currentXP ~= self.LastXP or currentLevel ~= self.LastLevel or currentPrestige ~= self.LastPrestige then

            if currentPrestige > self.LastPrestige then

                self:CreatePrestigeAnimation()
                self.FadeOut = CurTime() + 15
            elseif currentLevel > self.LastLevel then

                hook.Run("HUD.Level.Changed")
                self:CreateLevelUpAnimation()
                self.FadeOut = CurTime() + 15
            end

            self.Level = currentLevel
            local requiredXP = Leveling:CalculateXPLimit(currentLevel)
            self.Frac = requiredXP > 0 and (currentXP / requiredXP) or 0

            self.LastXP = currentXP
            self.LastLevel = currentLevel
            self.LastPrestige = currentPrestige
        end
    end

    if self.FadingOut then return end

    if (self.FadeOut or 0) < CurTime() then
        self.FadingOut = true
        hook.Run("HUD.Level.StartedFadedOut", self)

        self:LerpAlpha(0, 1, function()
            self.TotalXP = 0
            self.DisplayXP = 0
            self.DisplayReason = ""
            self.Frac = 0
            self.DisplayFrac = 0
            hook.Run("HUD.Level.FadedOut", self)
        end)
    end
end

function PANEL:SetScale(scale, boundX, boundY, boundW, boundH)
    local ss = ScrH() / 1080
    local width = boundW or 700 * scale * ss
    local height = boundH or 80 * scale * ss
    local x = boundX or ScrW() / 2 - width / 2
    local y = boundY or 16 * ss
    self.XPFont = HUD:GetScaledFont(17, scale)
    self.PercentageFont = HUD:GetScaledFont(16, scale)
    self.LevelFont = HUD:GetScaledFont(24, scale)
    self.LevelFontSmall = HUD:GetScaledFont(20, scale)
    self.ReasonFont = HUD:GetScaledFont(14, scale)
    self.height = math.Round(10 * scale * ss)
    self.barHeight = 54 * scale * ss
    self.scale = scale
    self:SetSize(math.Round(width), math.Round(height))
    self:SetPos(math.Round(x), math.Round(y))
    self:CalculateCached()
end

do
    local paint = PANEL.Paint
    PANEL.Paint = function(self, w, h)
        if not MutinyHUD.BeginOpacity("leveling.xpbar") then return end
        local result = paint(self, w, h)
        MutinyHUD.End()
        return result
    end
end

vgui.Register("HUD.XP", PANEL)

local function XPBarLayout()
    local ss = ScrH() / 1080
    local pnl = HUD:GetPanel("HUD.XP")

    if not IsValid(pnl) then
        return ScrW() / 2 - 350 * ss, 16 * ss, 700 * ss, 80 * ss, 1, false
    end

    local scale = pnl.scale or 1
    local x, y = pnl:GetPos()

    return x, y, 700 * scale * ss, 80 * scale * ss, scale, true
end

local BOOST = {}

function BOOST:Init()
    self.Alpha = 0
    self.scale = 1
    self.Boost = nil
    self.GlowAlpha = 0

    self:AddHook("HUD.Level.Changed", "HUD.XP.Boost", function()
        local barX, barY, barW, barH, barScale, valid = XPBarLayout()
        if not valid then return end
        self:LerpMoveY(barY + barH + 4 * barScale * (ScrH() / 1080), 0.5)
    end)

    self:AddHook("HUD.Level.StartedFadedOut", "HUD.XP.Boost", function()
        local _, barY = XPBarLayout()
        self:LerpMoveY(barY, 1.3)
    end)

    self:AddTimer("HUD.XP.Boost", 0.5, 0, function()
        local ply = LocalPlayer()
        if IsValid(ply) and ply.GetXPBonus then

            local groupBonus = ply:GetXPBonus() or 1
            local xpBoostLevel = ply:GetPerkLevel("xp_boost") or 0
            local perkBonus = 1 + (xpBoostLevel * 0.03)
            local totalBonus = groupBonus * perkBonus

            Level.Boost = totalBonus > 1 and (totalBonus - 1) or nil
        end

        local alpha = Level.Boost and 255 or 0
        if self:GetAlpha() == alpha then return end
        self:LerpAlpha(alpha, 0.5)

        if alpha > 0 then
            local barX, barY, barW, barH, barScale, valid = XPBarLayout()
            if valid then
                self:SetPos(self:GetX(), barY + barH + 4 * barScale * (ScrH() / 1080))
            end
        end
    end)

    self:AddTimer("HUD.XP.Boost.RecalculateUI", 1, 0, function()
        if self.Boost == Level.Boost then return end
        self.Boost = Level.Boost
        self:CalculateUI()
    end)

    self:SetAlpha(self.Alpha)
    self:SetScale(self.scale)
end

function BOOST:Paint(w, h)
    if self:GetAlpha() <= 0 then return end

    self.GlowAlpha = math.sin(CurTime() * 2) * 50 + 200

    draw.RoundedBox(8, -2, -2, w + 4, h + 4, ColorAlpha(XeninUI.Theme.Green, self.GlowAlpha * 0.2))

    local function DrawPanelBlur(panel, alpha)
        alpha = alpha or panel:GetAlpha()
        if not self._blurMat then self._blurMat = Material("pp/blurscreen") end
        local mat = self._blurMat
        if not mat then return end
        local x, y = panel:LocalToScreen(0, 0)
        local scrW, scrH = ScrW(), ScrH()
        surface.SetDrawColor(255, 255, 255, alpha)
        surface.SetMaterial(mat)
        render.SetScissorRect(x, y, x + w, y + h, true)
        surface.DrawTexturedRect(x * -1, y * -1, scrW, scrH)
        render.SetScissorRect(0, 0, 0, 0, false)
    end

    XeninUI:Mask(function()
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)
    end, function()
        DrawPanelBlur(self)
    end)

    XeninUI:DrawRoundedBox(6, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Primary, 150))
    if not self.Markup then return end
    self.Markup:Draw(w / 2, h / 2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function BOOST:CalculateUI()
    if not Level or not Level.Boost then return end
    local str = ":boost% XP boost active"
    str = str:Replace(":boost", math.Round(Level.Boost * 100))
    self.Text = str
    local bss = ScrH() / 1080
    local scale = self.scale
    self.Font = HUD:GetScaledFont(18, scale)
    surface.SetFont(self.Font)
    local tW, tH = surface.GetTextSize(self.Text)
    local barX, barY, barW, barH, barScale, valid = XPBarLayout()
    tW = tW + 48 * bss * barScale
    tH = tH + 24 * bss * barScale
    local x = barX + barW / 2 - tW / 2
    local y = valid and (barY + barH + 4 * bss * barScale) or barY

    self:SetSize(math.Round(tW), math.Round(tH))
    self:SetPos(math.Round(x), math.Round(y))
    local parsingStr = "<font=:font></color><color=:green>:boost% </color><color=255,255,255>XP boost active</color></font>"
    parsingStr = parsingStr:Replace(":font", self.Font)
    parsingStr = parsingStr:Replace(":green", XeninUI.Theme.Green.r .. "," .. XeninUI.Theme.Green.g .. "," .. XeninUI.Theme.Green.b)
    parsingStr = parsingStr:Replace(":boost", math.Round(Level.Boost * 100))
    self.Markup = markup.Parse(parsingStr, tW)
end

function BOOST:SetScale(scale)
    self.scale = scale
    self:CalculateUI()
end

do
    local paint = BOOST.Paint
    BOOST.Paint = function(self, w, h)
        if not MutinyHUD.BeginOpacity("leveling.xpbar") then return end
        local result = paint(self, w, h)
        MutinyHUD.End()
        return result
    end
end

vgui.Register("HUD.XP.Boost", BOOST)

local function ApplyXPBar(x, y, w, h, scale, hidden)
    local pnl = HUD:GetPanel("HUD.XP")

    if IsValid(pnl) then
        pnl:SetVisible(not hidden)
        pnl:SetScale(scale, x, y, w, h)
    end

    local boost = HUD:GetPanel("HUD.XP.Boost")

    if IsValid(boost) then
        boost:SetVisible(not hidden)
        boost:SetScale(scale)
    end
end

hook.Add("InitPostEntity", "Leveling.HUD.Init", function()
    timer.Simple(0.5, function()
        HUD:AddToPanel("HUD.XP")
        HUD:AddToPanel("HUD.XP.Boost")
        MutinyHUD.Bind("leveling.xpbar", ApplyXPBar)
    end)
end)

net.Receive("Leveling:XPGained", function()
    local amount = net.ReadUInt(32)
    local reason = net.ReadString()

    local panel = HUD:GetPanel("HUD.XP")
    if IsValid(panel) then
        panel.TotalXP = panel.TotalXP + amount
        panel.DisplayXP = amount
        panel.DisplayReason = reason
        panel.FadingOut = false
        panel.PulseAlpha = 255
        panel.FadeOut = CurTime() + 10

        if panel:GetAlpha() < 255 then
            panel:LerpAlpha(255, 0.3)
        end
    end
end)

hook.Add("Leveling:Prestige", "HUD.PrestigeAnimation", function(ply, newPrestige)
    if ply == LocalPlayer() then
        local panel = HUD:GetPanel("HUD.XP")
        if IsValid(panel) then
            panel:CreatePrestigeAnimation()
        end
    end
end)

if HUD and HUD.GetPanel then
    local panel = HUD:GetPanel("HUD.XP")
    if IsValid(panel) then
        panel.Paint = PANEL.Paint
    end
end
