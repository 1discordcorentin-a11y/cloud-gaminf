-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/stat_knives/client/cl_stat_knives.lua
BRICKS_SERVER.UNBOXING = BRICKS_SERVER.UNBOXING or {}
BRICKS_SERVER.UNBOXING.StatKnives = BRICKS_SERVER.UNBOXING.StatKnives or {}
local StatKnives = BRICKS_SERVER.UNBOXING.StatKnives

StatKnives.RemoteState = StatKnives.RemoteState or {}

local function hsvToColor(h, s, v, a)
    local c = HSVToColor(h % 360, s, v)
    c.a = a or 255
    return c
end

local function getColorFromPct(pct)
    local clamped = math.Clamp(pct, 0, 1)
    local hue = clamped * 120
    return hsvToColor(hue, 1, 1)
end

net.Receive("BRS.StatKnife.State", function()
    local ply = net.ReadEntity()
    local pool = net.ReadFloat()
    local max  = net.ReadFloat()
    local armed = net.ReadBool()
    if not IsValid(ply) then return end
    local idx = ply:EntIndex()
    local s = StatKnives.RemoteState[idx]
    if not s then
        s = { displayPool = pool }
        StatKnives.RemoteState[idx] = s
    end
    s.pool = pool
    s.max = max
    s.armed = armed
end)

local localShatterAt = 0
net.Receive("BRS.StatKnife.Shatter", function()
    local ply = net.ReadEntity()
    if not IsValid(ply) then return end
    local idx = ply:EntIndex()
    local st = StatKnives.RemoteState[idx]
    if st then st.pool = 0 end

    local effData = EffectData()
    effData:SetEntity(ply)
    effData:SetOrigin(ply:WorldSpaceCenter())
    util.Effect("brs_stat_knife_shatter", effData, true, true)

    if ply == LocalPlayer() then
        localShatterAt = CurTime()
    end
end)

local shieldMaterial = CreateMaterial("brs_statknife_shield_v1", "VertexLitGeneric", {
    ["$basetexture"] = "models/debug/debugwhite",
    ["$additive"]    = "1",
    ["$model"]       = "1",
    ["$nocull"]      = "1",
    ["$ignorez"]     = "0",
    ["$vertexalpha"] = "1",
})

local outerScaleMatrix = Matrix()
outerScaleMatrix:SetScale(Vector(1.07, 1.07, 1.07))
outerScaleMatrix:SetTranslation(Vector(0, 0, -2.7))

local SHIELD_MAX_DIST_SQR = 2200 * 2200

local IsValid = IsValid
local LocalPlayer = LocalPlayer
local EyePos = EyePos
local CurTime = CurTime
local Entity = Entity
local pairs = pairs
local next = next
local math_sin = math.sin
local render_SetColorModulation = render.SetColorModulation
local render_SetBlend = render.SetBlend
local render_MaterialOverride = render.MaterialOverride

local visEnts = {}
local visStates = {}
local drawnAt = setmetatable({}, { __mode = "k" })
local FrameNumber = FrameNumber

hook.Add("PostPlayerDraw", "BRS.StatKnife.Seen", function(ply)
    drawnAt[ply] = FrameNumber()
end)

hook.Add("PostDrawTranslucentRenderables", "BRS.StatKnife.RenderShield", function(depth, sky, sky3d)
    if depth or sky or sky3d then return end
    if next(StatKnives.RemoteState) == nil then return end
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local visCount = 0
    local eyePos = EyePos()
    local frame = FrameNumber()
    for idx, st in pairs(StatKnives.RemoteState) do
        if not st.armed or st.pool <= 0 or st.max <= 0 then continue end
        local ent = Entity(idx)
        if not IsValid(ent) or drawnAt[ent] ~= frame or not ent:IsPlayer() then continue end
        if ent:GetPos():DistToSqr(eyePos) > SHIELD_MAX_DIST_SQR then continue end
        if ent:GetNoDraw() then continue end
        if select(4, ent:GetColor4Part()) < 50 then continue end
        visCount = visCount + 1
        visEnts[visCount] = ent
        visStates[visCount] = st
    end
    if visCount == 0 then return end

    local pulse = 0.65 + 0.35 * math_sin(CurTime() * 2.6)
    render_MaterialOverride(shieldMaterial)

    for i = 1, visCount do
        local ent = visEnts[i]
        local st  = visStates[i]
        local pct = st.pool / st.max
        if st.shieldPct ~= pct then
            local col = getColorFromPct(pct)
            st.shieldPct = pct
            st.shieldR = col.r * 0.003921569
            st.shieldG = col.g * 0.003921569
            st.shieldB = col.b * 0.003921569
        end
        local r = st.shieldR
        local g = st.shieldG
        local b = st.shieldB

        local shellI = (0.67 + 0.56 * pct) * pulse
        ent:EnableMatrix("RenderMultiply", outerScaleMatrix)
        render_SetColorModulation(r * shellI, g * shellI, b * shellI)
        render_SetBlend(0.65)
        ent:DrawModel()
        ent:DisableMatrix("RenderMultiply")
    end

    render_SetColorModulation(1, 1, 1)
    render_SetBlend(1)
    render_MaterialOverride(nil)
end)

local function isStatKnifeClass(cls)
    return StatKnives and StatKnives.IsStatKnifeWeaponClass and StatKnives:IsStatKnifeWeaponClass(cls)
end

local hudClrText = Color(255, 255, 255)
local hudClrSlash = Color(255, 255, 255, 230)
local hudClrBlack = Color(0, 0, 0)

local hudAnim = {
    lastPool = 0,
    digitFlashUntil = 0,
}
local DIGIT_FLASH_DURATION = 0.35

local textWidthCache = {}
local function getTextWidth(font, text)
    local fc = textWidthCache[font]
    if not fc then
        fc = {}
        textWidthCache[font] = fc
    end
    local w = fc[text]
    if not w then
        surface.SetFont(font)
        w = surface.GetTextSize(text)
        fc[text] = w
    end
    return w
end

hook.Add("OnScreenSizeChanged", "BRS.StatKnife.TextWidthCache", function()
    textWidthCache = {}
end)

hook.Add("HUDPaint", "BRS.StatKnife.AmmoBar", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end
    if not isStatKnifeClass(wep:GetClass()) then return end

    local st = StatKnives.RemoteState[ply:EntIndex()]
    if not st or not st.armed or st.max <= 0 then return end

    if not MutinyHUD.Begin("statknife.charge") then return end

    local sw, sh = ScrW(), ScrH()

    st.displayPool = st.displayPool or st.pool
    st.displayPool = Lerp(FrameTime() * 30, st.displayPool, st.pool)

    local poolSmooth = st.displayPool
    local pct = math.Clamp(poolSmooth / st.max, 0, 1)
    local poolColor = getColorFromPct(pct)
    local poolNow = math.floor(poolSmooth + 0.0001)
    local maxNow  = math.floor(st.max)

    local class = wep:GetClass()
    local name = wep:GetPrintName() or wep.PrintName or "Stat Knife"
    local nameColor = poolColor
    if playerHUDRarity and playerHUDRarity[class] then
        name = playerHUDRarity[class].rarity .. " " .. name
        nameColor = playerHUDRarity[class].color or nameColor
    end

    local nameW = getTextWidth("JobCreator:24", name)

    local digitW = getTextWidth("JobCreator:36", tostring(poolNow))
    local digitMaxW = getTextWidth("JobCreator:36", tostring(maxNow))
    digitW = math.max(digitW, digitMaxW)

    local slashStr = "/" .. maxNow
    local slashW = getTextWidth("JobCreator:20", slashStr)

    local now = CurTime()
    if poolNow > hudAnim.lastPool then
        hudAnim.digitFlashUntil = now + DIGIT_FLASH_DURATION
    end
    hudAnim.lastPool = poolNow

    local baseX = sw - 20
    local baseY = sh - 20

    local rightTextW = digitW + slashW + 8
    local totalBarWidth = math.max(220, nameW + rightTextW + 20)
    local barH = 6
    local barX = baseX - totalBarWidth
    local barY = baseY - 1

    surface.SetDrawColor(20, 20, 20, 220)
    surface.DrawRect(barX, barY, totalBarWidth, barH)

    local fillW = math.floor(totalBarWidth * pct)
    if fillW > 0 then
        surface.SetDrawColor(poolColor.r, poolColor.g, poolColor.b, 240)
        surface.DrawRect(barX, barY, fillW, barH)

        local highlightH = math.max(1, math.floor(barH * 0.45))
        surface.SetDrawColor(255, 255, 255, 90)
        surface.DrawRect(barX, barY, fillW, highlightH)
    end

    if poolNow > 0 and poolNow < maxNow and fillW > 0 then
        local breath = 0.5 + 0.5 * math.sin(now * 3.2)
        local glowA = math.floor(70 + 90 * breath)
        surface.SetDrawColor(255, 255, 255, glowA)
        surface.DrawRect(barX, barY, fillW, math.max(1, math.floor(barH * 0.5)))

        local edgeA = math.floor(140 + 90 * breath)
        surface.SetDrawColor(255, 255, 255, edgeA)
        surface.DrawRect(barX + fillW - 2, barY, 2, barH)
    end

    local textY = baseY - 5

    local digitColor = poolColor
    if hudAnim.digitFlashUntil > now then
        local k = (hudAnim.digitFlashUntil - now) / DIGIT_FLASH_DURATION
        digitColor = Color(
            math.min(255, poolColor.r + math.floor(80 * k)),
            math.min(255, poolColor.g + math.floor(80 * k)),
            math.min(255, poolColor.b + math.floor(80 * k))
        )
    end

    if XeninUI and XeninUI.DrawShadowText then
        XeninUI:DrawShadowText(poolNow, "JobCreator:36",
            baseX - slashW, textY,
            digitColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM, 1, 200)
        XeninUI:DrawShadowText(slashStr, "JobCreator:20",
            baseX, textY,
            hudClrSlash, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM, 1, 200)
        XeninUI:DrawShadowText(name, "JobCreator:24",
            baseX - 2 - totalBarWidth, textY,
            nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM, 2, 200)
    else
        draw.SimpleText(poolNow, "JobCreator:36", baseX - slashW, textY, digitColor,
            TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(slashStr, "JobCreator:20", baseX, textY, hudClrSlash,
            TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        draw.SimpleText(name, "JobCreator:24", baseX - 2 - totalBarWidth, textY, nameColor,
            TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    end

    MutinyHUD.End()
end)

hook.Add("EntityRemoved", "BRS.StatKnife.RemoveCleanup", function(ent)
    if IsValid(ent) and ent:IsPlayer() then
        StatKnives.RemoteState[ent:EntIndex()] = nil
    end
end)

