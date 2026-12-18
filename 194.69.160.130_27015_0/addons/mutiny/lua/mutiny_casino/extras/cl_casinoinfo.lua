-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/extras/cl_casinoinfo.lua
local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos
local EntGetClass = EntMeta.GetClass
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local FrameTime = FrameTime
local RealTime = RealTime
local ScrW, ScrH = ScrW, ScrH
local Lerp, Round, max = Lerp, math.Round, math.max
local SimpleText, RoundedBox = draw.SimpleText, draw.RoundedBox
local SetFont, GetTextSize = surface.SetFont, surface.GetTextSize

local COLOR_BG = Color(13, 13, 13, 220)
local COLOR_TEXT = Color(255, 255, 255)
local COLOR_GRAY = Color(150, 150, 150)
local COLOR_SERVER = Color(88, 209, 187)
local COLOR_PLAYER = Color(46, 204, 113)
local COLOR_OFF = Color(252, 29, 59)
local SHADOW = Color(0, 0, 0, 200)

local shadowColor = Color(0, 0, 0, 200)
local bgColor = Color(13, 13, 13, 220)
local accentColor = Color(255, 255, 255)
local textColor = Color(255, 255, 255)
local grayColor = Color(150, 150, 150)

local matGradient = Material("gui/gradient")
local matBlur = Material("pp/blurscreen")
local matIcon = Material("icon16/money.png", "smooth mips")

local ss, fontTitle, fontBody, shadowOffset
local box = { lines = {} }
local boxEnt, boxRefresh, hasBox = nil, 0, false

local function layout()
    ss = ScrH() / 1080
    fontTitle = "JobCreator:" .. Round(18 * ss)
    fontBody = "JobCreator:" .. Round(16 * ss)
    shadowOffset = Round(2 * ss)
    boxRefresh = 0
end
layout()
hook.Add("OnScreenSizeChanged", "CasinoMachine_DrawNotification", layout)

local function tint(target, source, alpha)
    target.r, target.g, target.b, target.a = source.r, source.g, source.b, alpha
    return target
end

local function ShadowText(text, font, x, y, col, alpha)
    shadowColor.a = SHADOW.a * (alpha or 1)
    SimpleText(text, font, x + shadowOffset, y + shadowOffset, shadowColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    SimpleText(text, font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

local function DrawBlur(x, y, w, h, alpha)
    surface.SetDrawColor(255, 255, 255, 255 * (alpha or 1))
    surface.SetMaterial(matBlur)
    matBlur:SetFloat("$blur", 3)
    matBlur:Recompute()
    render.UpdateScreenEffectTexture()
    render.SetScissorRect(x, y, x + w, y + h, true)
    surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
    render.SetScissorRect(0, 0, 0, 0, false)
end

local function DrawIcon(x, y, w, h, color, icon)
    surface.SetMaterial(icon)
    surface.SetDrawColor(color)
    render.PushFilterMag(TEXFILTER.ANISOTROPIC)
    render.PushFilterMin(TEXFILTER.ANISOTROPIC)
    surface.DrawTexturedRect(Round(x), Round(y), Round(w), Round(h))
    render.PopFilterMag()
    render.PopFilterMin()
end

local function Money(n)
    return DarkRP.formatMoney(n)
end

local function CostOr(ent, fallback)
    local v = ent.GetPCCost and ent:GetPCCost() or 0
    if v <= 0 then v = fallback end
    return v
end
local entitySettings = {
    ["double_or_nothing"] = {
        formattedName = "Double or Nothing",
        info = function(ent)
            return { "Cost: " .. Money(CostOr(ent, 5000)), "Press [E] to Spin!" }
        end,
    },
    ["wheel_of_luck"] = {
        formattedName = "Wheel of Luck",
        info = function(ent)
            return { "Cost: " .. Money(CostOr(ent, 25000)), "Press [E] to Spin!" }
        end,
    },
    ["pcasino_blackjack_table"] = {
        formattedName = "Blackjack Table",
        info = function(ent)
            local win = ent.GetPCWinPayout and ent:GetPCWinPayout() or 0
            local bj = ent.GetPCBlackjackPayout and ent:GetPCBlackjackPayout() or 0
            if win <= 0 then win = 2 end
            if bj <= 0 then bj = 2.5 end
            return { "Normal Payout: " .. win .. "x", "Blackjack Payout: " .. bj .. "x" }
        end,
    },
    ["redsushi_slot"] = {
        formattedName = "Red Sushi",
        info = function(ent)
            return { "Credit Value: " .. Money(CostOr(ent, 750)), "Press [E] to Spin!" }
        end,
    },
    ["pcasino_wheel_slot_machine"] = {
        formattedName = "High Roller Wheel Slot",
        info = function(ent)
            return { "Cost: " .. Money(CostOr(ent, 100000)), "Press [E] to Spin!" }
        end,
    },
    ["pcasino_roulette_table"] = {
        formattedName = "Roulette Table",
        info = function(ent)
            local minBet = ent.GetPCMinBet and ent:GetPCMinBet() or 0
            local maxBet = ent.GetPCMaxBet and ent:GetPCMaxBet() or 0
            if minBet <= 0 then minBet = 100000 end
            if maxBet <= 0 then maxBet = 7500000 end
            return { "Minimum Bet: " .. Money(minBet), "Maximum Bet: " .. Money(maxBet) }
        end,
    },
}

local maxDistanceSqr = 200 * 200
local slideX = ScrW() + 8
local boxAlpha = 0

local function GetLookedAtMachine()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local ent = ply:GetEyeTrace().Entity

    if not IsValid(ent) then return end
    if not entitySettings[EntGetClass(ent)] then return end
    if EntGetPos(ply):DistToSqr(EntGetPos(ent)) > maxDistanceSqr then return end

    return ent
end

local function Rebuild(ent)
    local settings = entitySettings[EntGetClass(ent)]
    local lines = settings.info(ent)

    local managed = ent:GetNWBool("pcasino_managed", false)
    if ent.GetPCManaged then managed = ent:GetPCManaged() end
    local enabled = ent:GetNWBool("pcasino_enabled", false)
    if ent.GetPCEnabled then enabled = ent:GetPCEnabled() end

    local status, accent
    if managed and not enabled then
        status, accent = "Turned Off", COLOR_OFF
    elseif managed then
        status, accent = "Player Operated", COLOR_PLAYER
    else
        status, accent = "Server Operated", COLOR_SERVER
    end

    local pad = 14 * ss
    SetFont(fontTitle)
    local wide = GetTextSize(settings.formattedName)
    SetFont(fontBody)
    wide = max(wide, (GetTextSize(status)))
    for i = 1, #lines do
        wide = max(wide, GetTextSize(lines[i]))
    end

    box.boxW = max(210 * ss, wide + 38 * ss + pad * 2)
    box.boxH = pad + 46 * ss + #lines * 21 * ss + pad
    box.title, box.status, box.accent, box.lines, box.pad = settings.formattedName, status, accent, lines, pad
    hasBox = true
end

hook.Add("HUDPaint", "CasinoMachine_DrawNotification", function()
    local ent = GetLookedAtMachine()
    local visible = ent ~= nil

    boxAlpha = Lerp(FrameTime() * 10, boxAlpha, visible and 1 or 0)
    if boxAlpha < 0.01 then
        slideX = ScrW() + 8
        return
    end

    if visible then
        local now = RealTime()
        if ent ~= boxEnt or now >= boxRefresh then
            boxEnt, boxRefresh = ent, now + 0.2
            Rebuild(ent)
        end
    end
    if not hasBox then return end

    local boxW, boxH = box.boxW, box.boxH
    local margin = Round(20 * ss)
    local targetX = ScrW() - boxW - margin
    local hiddenX = ScrW() + 8

    slideX = Lerp(FrameTime() * 10, slideX, visible and targetX or hiddenX)
    local x = Round(slideX)
    local y = Round(ScrH() * 0.4)

    local a = boxAlpha

    DrawBlur(x, y, boxW, boxH, a)

    local accent = box.accent
    surface.SetDrawColor(accent.r, accent.g, accent.b, 255 * 0.3 * a)
    surface.SetMaterial(matGradient)
    surface.DrawTexturedRectRotated(x + boxW * 0.5, y + boxH * 0.5, boxH, boxW, 90)

    RoundedBox(8 * ss, x, y, boxW, boxH, tint(bgColor, COLOR_BG, COLOR_BG.a * a))
    tint(accentColor, accent, 255 * a)
    RoundedBox(0, x, y + boxH - 2 * ss, boxW, 2 * ss, accentColor)

    local pad = box.pad
    local textX = x + 38 * ss

    DrawIcon(x + 12 * ss, y + pad + 2 * ss, 16 * ss, 16 * ss, accentColor, matIcon)
    ShadowText(box.title, fontTitle, textX, y + pad, tint(textColor, COLOR_TEXT, 255 * a), a)
    ShadowText(box.status, fontBody, textX, y + pad + 24 * ss, accentColor, a)

    local lineY = y + pad + 24 * ss + 22 * ss
    local lines = box.lines
    tint(grayColor, COLOR_GRAY, 255 * a)
    for i = 1, #lines do
        ShadowText(lines[i], fontBody, textX, lineY, grayColor, a)
        lineY = lineY + 21 * ss
    end
end)
