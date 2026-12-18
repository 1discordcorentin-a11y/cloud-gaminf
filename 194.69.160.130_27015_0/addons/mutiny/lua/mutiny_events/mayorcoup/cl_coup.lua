-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/mayorcoup/cl_coup.lua
MAYORCOUP = MAYORCOUP or {}
MAYORCOUP.CoupActive = false
MAYORCOUP.CoupEndTime = 0
MAYORCOUP.CoupBounty = 0
MAYORCOUP.CountdownEndTime = 0
MAYORCOUP.InCountdown = false
MAYORCOUP.Panel = nil

local col_background = Color(18, 18, 18)
local col_backgroundLight = Color(26, 26, 26)
local col_navbar = Color(32, 32, 32)
local col_primary = Color(40, 40, 40)
local col_accent = Color(59, 130, 246)
local col_success = Color(34, 197, 94)
local col_warning = Color(245, 158, 11)
local col_error = Color(239, 68, 68)
local col_text = Color(255, 255, 255)
local col_textMuted = Color(150, 150, 150)
local col_textDark = Color(100, 100, 100)
local col_gold = Color(255, 215, 0)
local col_disabled = Color(50, 50, 50)

local fontsCreated = false

local function CreateFonts()
    if fontsCreated then return end
    fontsCreated = true

    XeninUI:CreateFont("MayorCoup.Title", 24)
    XeninUI:CreateFont("MayorCoup.Header", 18)
    XeninUI:CreateFont("MayorCoup.Text", 15)
    XeninUI:CreateFont("MayorCoup.TextSmall", 13)
    XeninUI:CreateFont("MayorCoup.Money", 28)
    XeninUI:CreateFont("MayorCoup.Button", 14)
end

hook.Add("InitPostEntity", "MayorCoup_InitFonts", CreateFonts)
timer.Simple(0, CreateFonts)

function MAYORCOUP.OpenSecretaryMenu(hasMayor, canCoup, reason, mayorTime, coupInProgress)
    if IsValid(MAYORCOUP.SecretaryMenu) then
        MAYORCOUP.SecretaryMenu:Remove()
    end

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(340, 300)
    frame:Center()
    frame:SetTitle("CITY HALL")
    frame:MakePopup()

    MAYORCOUP.SecretaryMenu = frame

    local content = frame:Add("Panel")
    content:Dock(FILL)
    content:DockMargin(12, 8, 12, 12)

    local statusColor = hasMayor and col_success or col_warning

    local statusCard = content:Add("Panel")
    statusCard:Dock(TOP)
    statusCard:SetTall(55)
    statusCard.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, col_backgroundLight)

        local statusText = hasMayor and "MAYOR IN OFFICE" or "NO MAYOR"

        draw.SimpleText(statusText, "MayorCoup.Text", 12, h/2 - 8, statusColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if hasMayor then
            local mins = math.floor(mayorTime / 60)
            local secs = math.floor(mayorTime % 60)
            draw.SimpleText("In office: " .. string.format("%02d:%02d", mins, secs), "MayorCoup.TextSmall", 12, h/2 + 12, col_textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local spacer1 = content:Add("Panel")
    spacer1:Dock(TOP)
    spacer1:SetTall(8)

    local electionCard = content:Add("Panel")
    electionCard:Dock(TOP)
    electionCard:SetTall(70)
    electionCard.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, col_backgroundLight)
    end

    local electionHeader = electionCard:Add("Panel")
    electionHeader:Dock(TOP)
    electionHeader:SetTall(28)
    electionHeader.Paint = function(pnl, w, h)
        draw.RoundedBoxEx(6, 0, 0, w, h, col_navbar, true, true, false, false)
        draw.SimpleText("ELECTION", "MayorCoup.TextSmall", 10, h/2, col_text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local electionContent = electionCard:Add("Panel")
    electionContent:Dock(FILL)
    electionContent:DockMargin(8, 6, 8, 8)

    local electionBtn = electionContent:Add("XeninUI.ButtonV2")
    electionBtn:Dock(FILL)
    electionBtn:SetText("ENTER ELECTION")
    electionBtn:SetRoundness(4)
    electionBtn:SetSolidColor(col_accent)
    electionBtn.Font = "MayorCoup.Button"
    electionBtn.DoClick = function()
        LocalPlayer():ConCommand("mayor_vote_enter")
        surface.PlaySound("UI/buttonclick.wav")
        frame:Remove()
    end

    local spacer2 = content:Add("Panel")
    spacer2:Dock(TOP)
    spacer2:SetTall(8)

    local coupCard = content:Add("Panel")
    coupCard:Dock(FILL)
    coupCard.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, col_backgroundLight)
    end

    local coupHeader = coupCard:Add("Panel")
    coupHeader:Dock(TOP)
    coupHeader:SetTall(28)
    coupHeader.Paint = function(pnl, w, h)
        draw.RoundedBoxEx(6, 0, 0, w, h, col_navbar, true, true, false, false)
        draw.SimpleText("COUP D'ETAT", "MayorCoup.TextSmall", 10, h/2, col_text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local coupContent = coupCard:Add("Panel")
    coupContent:Dock(FILL)
    coupContent:DockMargin(8, 6, 8, 8)

    local coupEnabled = hasMayor and canCoup and not coupInProgress

    local descText = "Overthrow the mayor"
    if coupInProgress then
        descText = "Coup already active"
    elseif not hasMayor then
        descText = "No mayor to overthrow"
    elseif not canCoup then
        descText = reason
    end

    local coupDesc = coupContent:Add("DLabel")
    coupDesc:Dock(TOP)
    coupDesc:SetTall(18)
    coupDesc:SetText(descText)
    coupDesc:SetFont("MayorCoup.TextSmall")
    coupDesc:SetTextColor(col_textMuted)

    local coupBtnPanel = coupContent:Add("Panel")
    coupBtnPanel:Dock(FILL)
    coupBtnPanel:DockMargin(0, 4, 0, 0)

    local coupBtnColor = coupEnabled and col_error or col_disabled

    local coupBtn = coupBtnPanel:Add("XeninUI.ButtonV2")
    coupBtn:Dock(FILL)
    coupBtn:SetText("START COUP")
    coupBtn:SetRoundness(4)
    coupBtn:SetSolidColor(coupBtnColor)
    coupBtn.Font = "MayorCoup.Button"
    coupBtn.DoClick = function()
        if not coupEnabled then
            surface.PlaySound("buttons/button10.wav")
            return
        end
        surface.PlaySound("UI/buttonclick.wav")
        frame:Remove()
        MAYORCOUP.OpenBountySelector()
    end
end

function MAYORCOUP.OpenBountySelector()
    if IsValid(MAYORCOUP.BountyMenu) then
        MAYORCOUP.BountyMenu:Remove()
    end

    local selectedBounty = MAYORCOUP.Config.MinBounty

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(380, 340)
    frame:Center()
    frame:SetTitle("SET BOUNTY")
    frame:MakePopup()

    MAYORCOUP.BountyMenu = frame

    local content = frame:Add("Panel")
    content:Dock(FILL)
    content:DockMargin(12, 8, 12, 12)

    local bountyCard = content:Add("Panel")
    bountyCard:Dock(TOP)
    bountyCard:SetTall(90)
    bountyCard.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, col_backgroundLight)
        draw.SimpleText(DarkRP.formatMoney(selectedBounty), "MayorCoup.Money", w/2, h/2 - 8, col_gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local attackerReward = math.floor(selectedBounty * MAYORCOUP.Config.AttackerReward)
        local defenderReward = math.floor(selectedBounty * MAYORCOUP.Config.DefenderReward)
        draw.SimpleText("Kill: " .. DarkRP.formatMoney(attackerReward) .. "  |  Defend: " .. DarkRP.formatMoney(defenderReward), "MayorCoup.TextSmall", w/2, h/2 + 20, col_textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local spacer1 = content:Add("Panel")
    spacer1:Dock(TOP)
    spacer1:SetTall(10)

    local sliderPanel = content:Add("Panel")
    sliderPanel:Dock(TOP)
    sliderPanel:SetTall(36)

    local decreaseBtn = sliderPanel:Add("XeninUI.ButtonV2")
    decreaseBtn:Dock(LEFT)
    decreaseBtn:SetWide(40)
    decreaseBtn:SetText("-")
    decreaseBtn:SetRoundness(4)
    decreaseBtn:SetSolidColor(col_primary)
    decreaseBtn.DoClick = function()
        selectedBounty = math.max(MAYORCOUP.Config.MinBounty, selectedBounty - MAYORCOUP.Config.BountyStep)
        surface.PlaySound("UI/buttonclick.wav")
    end

    local increaseBtn = sliderPanel:Add("XeninUI.ButtonV2")
    increaseBtn:Dock(RIGHT)
    increaseBtn:SetWide(40)
    increaseBtn:SetText("+")
    increaseBtn:SetRoundness(4)
    increaseBtn:SetSolidColor(col_primary)
    increaseBtn.DoClick = function()
        selectedBounty = math.min(MAYORCOUP.Config.MaxBounty, selectedBounty + MAYORCOUP.Config.BountyStep)
        surface.PlaySound("UI/buttonclick.wav")
    end

    local sliderBar = sliderPanel:Add("Panel")
    sliderBar:Dock(FILL)
    sliderBar:DockMargin(6, 6, 6, 6)
    sliderBar.Paint = function(pnl, w, h)
        draw.RoundedBox(4, 0, 0, w, h, col_background)
        local progress = (selectedBounty - MAYORCOUP.Config.MinBounty) / (MAYORCOUP.Config.MaxBounty - MAYORCOUP.Config.MinBounty)
        if progress > 0 then
            draw.RoundedBox(4, 0, 0, w * progress, h, col_gold)
        end
    end

    local spacer2 = content:Add("Panel")
    spacer2:Dock(TOP)
    spacer2:SetTall(8)

    local presetPanel = content:Add("Panel")
    presetPanel:Dock(TOP)
    presetPanel:SetTall(34)

    local presets = {
        {amount = 150000000, label = "$150M"},
        {amount = 500000000, label = "$500M"},
        {amount = 1000000000, label = "$1B"},
        {amount = 2000000000, label = "$2B"}
    }

    for i, preset in ipairs(presets) do
        local presetBtn = presetPanel:Add("XeninUI.ButtonV2")
        presetBtn:Dock(LEFT)
        presetBtn:DockMargin(0, 0, i < #presets and 6 or 0, 0)
        presetBtn:SetText(preset.label)
        presetBtn:SetRoundness(4)
        presetBtn:SetSolidColor(col_primary)
        presetBtn.PresetAmount = preset.amount
        presetBtn.Font = "MayorCoup.TextSmall"
        presetBtn.Think = function(pnl)
            local isSelected = selectedBounty == pnl.PresetAmount
            pnl:SetSolidColor(isSelected and col_gold or col_primary)
        end
        presetBtn.DoClick = function()
            selectedBounty = preset.amount
            surface.PlaySound("UI/buttonclick.wav")
        end
    end

    presetPanel.PerformLayout = function(pnl, w, h)
        local btnWidth = (w - (6 * 3)) / 4
        for i, child in ipairs(pnl:GetChildren()) do
            child:SetWide(btnWidth)
        end
    end

    local spacer3 = content:Add("Panel")
    spacer3:Dock(TOP)
    spacer3:SetTall(12)

    local startBtn = content:Add("XeninUI.ButtonV2")
    startBtn:Dock(TOP)
    startBtn:SetTall(45)
    startBtn:SetRoundness(6)
    startBtn:SetSolidColor(col_error)
    startBtn.Font = "MayorCoup.Header"
    startBtn.Think = function(pnl)
        pnl:SetText("START COUP  -  " .. DarkRP.formatMoney(selectedBounty))
    end
    startBtn.DoClick = function()
        net.Start("MayorCoup.StartCoup")
            net.WriteUInt(selectedBounty, 32)
        net.SendToServer()
        surface.PlaySound("UI/buttonclick.wav")
        frame:Remove()
    end
end

function MAYORCOUP.ShowResultScreen(attackersWon, killerName, reward, cancelled)
    if IsValid(MAYORCOUP.ResultFrame) then
        MAYORCOUP.ResultFrame:Remove()
    end

    if attackersWon then
        surface.PlaySound("ambient/explosions/explode_4.wav")
    else
        surface.PlaySound("ui/achievement_earned.wav")
    end
end

local bannerRed = Color(244, 67, 54)
local bannerWarn = Color(255, 150, 150)
local bannerLineFaded = Color(210, 210, 210)

local function bannerFont(n, ss)
    return "JobCreator:" .. math.Clamp(math.Round(n * ss), 6, 100)
end

local S0 = Color(12, 13, 17)
local S1 = Color(23, 25, 31)
local S2 = Color(34, 37, 45)
local S3 = Color(46, 50, 60)
local S4 = Color(64, 70, 84)
local S5 = Color(94, 102, 120)
local S6 = Color(140, 149, 168)
local G0 = Color(98, 71, 32)
local G1 = Color(146, 108, 50)
local G2 = Color(206, 164, 92)
local G3 = Color(243, 212, 146)
local matGradU = Material("vgui/gradient-u")

local function circ(x, y, r, c)
    draw.RoundedBox(r, x - r, y - r, r * 2, r * 2, c)
end

local function fill(pts, c)
    local area = 0
    for i = 1, #pts do
        local p, q = pts[i], pts[i % #pts + 1]
        area = area + (p[1] * q[2] - q[1] * p[2])
    end
    local v = {}
    if area < 0 then
        for i = #pts, 1, -1 do v[#v + 1] = { x = pts[i][1], y = pts[i][2], u = 0, v = 0 } end
    else
        for i = 1, #pts do v[i] = { x = pts[i][1], y = pts[i][2], u = 0, v = 0 } end
    end
    surface.SetDrawColor(c.r, c.g, c.b, c.a or 255)
    draw.NoTexture()
    surface.DrawPoly(v)
end

local function band(cx, cy, r0, r1, c)
    surface.SetDrawColor(c.r, c.g, c.b, c.a or 255)
    draw.NoTexture()
    for i = 0, 95 do
        local t0, t1 = i / 96 * math.pi * 2, (i + 1) / 96 * math.pi * 2
        local c0, s0, c1, s1 = math.cos(t0), math.sin(t0), math.cos(t1), math.sin(t1)
        surface.DrawPoly({
            { x = cx + c0 * r1, y = cy + s0 * r1, u = 0, v = 0 },
            { x = cx + c1 * r1, y = cy + s1 * r1, u = 0, v = 0 },
            { x = cx + c1 * r0, y = cy + s1 * r0, u = 0, v = 0 },
            { x = cx + c0 * r0, y = cy + s0 * r0, u = 0, v = 0 },
        })
    end
end

local function sheen(cx, cy, r, a, c)
    c = c or color_white
    local v = {}
    for i = 0, 63 do
        local t = i / 64 * math.pi * 2
        local y = cy + math.sin(t) * r
        v[#v + 1] = { x = cx + math.cos(t) * r, y = y, u = 0.5, v = math.Clamp((y - (cy - r)) / (r * 1.4), 0, 1) }
    end
    surface.SetMaterial(matGradU)
    surface.SetDrawColor(c.r, c.g, c.b, a)
    surface.DrawPoly(v)
end

local function hex(x, y, r, rot, c)
    local pts = {}
    for i = 0, 5 do
        local t = math.rad(rot + i * 60)
        pts[#pts + 1] = { x + math.cos(t) * r, y + math.sin(t) * r }
    end
    fill(pts, c)
end

local function raised(x, y, r, d, lo, hi, face)
    circ(x - d, y - d * 1.3, r, hi)
    circ(x + d, y + d * 1.3, r, lo)
    circ(x, y, r - d * 1.1, face)
end

local function sunken(x, y, r, d, lo, hi, face)
    circ(x - d, y - d * 1.3, r, lo)
    circ(x + d, y + d * 1.3, r, hi)
    circ(x, y, r - d * 1.1, face)
end

local EMBLEM = {}

EMBLEM.frame = { extent = 3.2, paint = function(cx, cy, u)
    circ(cx, cy + 0.08 * u, 1.49 * u, Color(0, 0, 0, 30))
    circ(cx, cy + 0.06 * u, 1.44 * u, Color(0, 0, 0, 62))

    for _, sy in ipairs({ -1, 1 }) do
        local hy = cy + sy * 0.52 * u
        draw.RoundedBox(0.03 * u, cx + 1.1 * u, hy - 0.09 * u, 0.3 * u, 0.18 * u, S0)
        draw.RoundedBox(0.025 * u, cx + 1.1 * u, hy - 0.072 * u, 0.28 * u, 0.144 * u, S3)
        draw.RoundedBox(0.09 * u, cx + 1.29 * u, hy - 0.225 * u, 0.18 * u, 0.45 * u, S0)
        draw.RoundedBox(0.075 * u, cx + 1.305 * u, hy - 0.21 * u, 0.15 * u, 0.42 * u, S4)
        draw.RoundedBox(0.02 * u, cx + 1.325 * u, hy - 0.17 * u, 0.04 * u, 0.34 * u, S6)
        draw.RoundedBox(0.015 * u, cx + 1.415 * u, hy - 0.17 * u, 0.028 * u, 0.34 * u, S2)
        draw.RoundedBox(0, cx + 1.305 * u, hy - 0.016 * u, 0.15 * u, 0.032 * u, S1)
    end

    circ(cx, cy, 1.4 * u, S0)
    raised(cx, cy, 1.385 * u, 0.012 * u, S1, S5, S3)
    sheen(cx, cy, 1.36 * u, 30)
    sunken(cx, cy, 1.1 * u, 0.012 * u, S0, S4, S2)
    circ(cx, cy, 1.05 * u, S0)

    for i = 0, 7 do
        local t = math.rad(i * 45 + 22.5)
        local bx, by = cx + math.cos(t) * 1.228 * u, cy + math.sin(t) * 1.228 * u
        circ(bx + 0.008 * u, by + 0.012 * u, 0.064 * u, Color(0, 0, 0, 110))
        hex(bx, by, 0.062 * u, 17 + i * 23, S1)
        hex(bx, by, 0.05 * u, 17 + i * 23, S5)
        circ(bx + 0.006 * u, by + 0.008 * u, 0.03 * u, S3)
        circ(bx, by, 0.026 * u, S4)
    end
end }

EMBLEM.door = { extent = 2.1, paint = function(cx, cy, u)
    raised(cx, cy, 1.0 * u, 0.012 * u, S0, S5, S2)
    circ(cx, cy, 0.945 * u, G0)
    raised(cx, cy, 0.94 * u, 0.006 * u, G1, G3, G2)
    sheen(cx, cy, 0.93 * u, 70, G3)
    sunken(cx, cy, 0.868 * u, 0.008 * u, S0, S4, S2)
    sheen(cx, cy, 0.85 * u, 22)
    circ(cx + 0.012 * u, cy + 0.018 * u, 0.61 * u, Color(0, 0, 0, 90))
    raised(cx, cy, 0.6 * u, 0.01 * u, S1, S5, S3)
    sheen(cx, cy, 0.585 * u, 26)
end }

EMBLEM.wheel = { extent = 1.4, paint = function(cx, cy, u)
    local function spoke(t, w0, w1, r0, r1, c)
        local ca, sa = math.cos(t), math.sin(t)
        local nx, ny = -sa, ca
        fill({
            { cx + ca * r0 * u + nx * w0 * u, cy + sa * r0 * u + ny * w0 * u },
            { cx + ca * r1 * u + nx * w1 * u, cy + sa * r1 * u + ny * w1 * u },
            { cx + ca * r1 * u - nx * w1 * u, cy + sa * r1 * u - ny * w1 * u },
            { cx + ca * r0 * u - nx * w0 * u, cy + sa * r0 * u - ny * w0 * u },
        }, c)
    end

    for k = 0, 4 do
        spoke(math.rad(-90 + k * 72), 0.062, 0.046, 0.05, 0.6, S0)
    end
    band(cx, cy, 0.41 * u, 0.515 * u, S0)
    for k = 0, 4 do
        local t = math.rad(-90 + k * 72)
        spoke(t, 0.048, 0.034, 0.05, 0.58, S4)
        spoke(t, 0.014, 0.01, 0.1, 0.56, S6)
    end
    band(cx, cy, 0.425 * u, 0.5 * u, S4)
    band(cx, cy, 0.452 * u, 0.468 * u, S6)
    for k = 0, 4 do
        local t = math.rad(-90 + k * 72)
        local kx, ky = cx + math.cos(t) * 0.6 * u, cy + math.sin(t) * 0.6 * u
        circ(kx, ky, 0.068 * u, S0)
        circ(kx, ky, 0.056 * u, G1)
        circ(kx, ky, 0.043 * u, G2)
        circ(kx, ky, 0.02 * u, G3)
    end
    circ(cx, cy, 0.17 * u, S0)
    circ(cx, cy, 0.155 * u, S4)
    circ(cx, cy, 0.118 * u, G0)
    circ(cx, cy, 0.106 * u, G2)
    circ(cx, cy, 0.052 * u, G3)
end }

local emblemBaked = {}

local function emblemMat(part, rad)
    local p = EMBLEM[part]
    local n = math.Clamp(math.ceil(p.extent * rad * 2 / 32) * 32, 64, 1024)
    local key = part .. n
    if emblemBaked[key] ~= nil then return emblemBaked[key] or nil end

    local name = "mtycoup_" .. part .. "_" .. n
    local rt = GetRenderTargetEx(name, n, n, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8, 256), 0, IMAGE_FORMAT_BGRA8888)
    if not rt then
        emblemBaked[key] = false
        return nil
    end
    render.PushRenderTarget(rt)
    render.OverrideAlphaWriteEnable(true, true)
    render.Clear(0, 0, 0, 0)
    cam.Start2D()
    render.OverrideBlend(true, BLEND_SRC_ALPHA, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD, BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
    local ok, err = pcall(p.paint, n * 0.5, n * 0.5, n / p.extent)
    render.OverrideBlend(false)
    cam.End2D()
    render.OverrideAlphaWriteEnable(false)
    render.PopRenderTarget()
    if not ok then
        ErrorNoHalt("[MayorCoup] " .. part .. ": " .. tostring(err) .. "\n")
        emblemBaked[key] = false
        return nil
    end

    local mat = CreateMaterial(name .. "_m", "UnlitGeneric", {
        ["$basetexture"] = name,
        ["$translucent"] = "1",
        ["$vertexcolor"] = "1",
        ["$vertexalpha"] = "1",
    })
    emblemBaked[key] = mat
    return mat
end

local function drawEmblem(mats, x, y, r, spin)
    if not mats then return end
    local fm, dm, wm = mats[1], mats[2], mats[3]
    if not (fm and dm and wm) then return end
    local k = surface.GetAlphaMultiplier and surface.GetAlphaMultiplier() or 1
    render.OverrideBlend(true, BLEND_ONE, BLEND_ONE_MINUS_SRC_ALPHA, BLENDFUNC_ADD)
    surface.SetMaterial(fm)
    surface.SetDrawColor(255 * k, 255 * k, 255 * k, 255)
    surface.DrawTexturedRectRotated(x, y, r * 3.2, r * 3.2, 0)
    surface.SetMaterial(dm)
    surface.DrawTexturedRectRotated(x, y, r * 2.1, r * 2.1, 0)
    surface.SetMaterial(wm)
    surface.SetDrawColor(0, 0, 0, 255 * 0.55)
    surface.DrawTexturedRectRotated(x + r * 0.03, y + r * 0.05, r * 1.4, r * 1.4, -spin)
    surface.SetDrawColor(255 * k, 255 * k, 255 * k, 255)
    surface.DrawTexturedRectRotated(x, y, r * 1.4, r * 1.4, -spin)
    render.OverrideBlend(false)
end

hook.Add("HUDPaint", "MayorCoup.Emblem", function()
    local panel = MAYORCOUP.Panel
    if IsValid(panel) and panel.EmblemR and not panel.EmblemMats then
        panel.EmblemMats = { emblemMat("frame", panel.EmblemR), emblemMat("door", panel.EmblemR), emblemMat("wheel", panel.EmblemR) }
    end
end)

hook.Add("OnScreenSizeChanged", "MayorCoup.Emblem", function()
    emblemBaked = {}
    if IsValid(MAYORCOUP.Panel) then
        MAYORCOUP.Panel.EmblemR = 17 * ScrH() / 1080
        MAYORCOUP.Panel.EmblemMats = nil
    end
end)

function MAYORCOUP:CreateCoupPanel(isCountdown, endTime, bounty, initiatorName, vaultCoup)

    if MutinyComp and MutinyComp.MatchActive then return end

    if GANGTURF and GANGTURF.IsLocalPlayerInInstance and GANGTURF:IsLocalPlayerInInstance() then return end

    if IsValid(self.Panel) then
        if MutinyHUD.BannerRelease then MutinyHUD.BannerRelease(self.Panel) end
        self.Panel:Remove()
    end

    self.InCountdown = isCountdown
    self.CoupActive = not isCountdown
    self.CoupEndTime = endTime
    self.CoupBounty = bounty

    local attackerReward = math.floor(bounty * (MAYORCOUP.Config and MAYORCOUP.Config.AttackerReward or 0.4))
    local defenderReward = math.floor(bounty * (MAYORCOUP.Config and MAYORCOUP.Config.DefenderReward or 0.6))

    local lines
    if vaultCoup then
        lines = {
            function()
                local held = UnifiedVault and UnifiedVault.GetPD and UnifiedVault.GetPD() or 0
                return DarkRP.formatMoney(held > 0 and held or bounty) .. " in the PD vault"
            end,
            function() return "Raiders press E on the vault to take it" end,
            function() return "Government cash out if the vault holds" end,
            function() return "No NLR raiding or defending PD" end,
        }
    else
        lines = {
            function() return DarkRP.formatMoney(attackerReward) .. " for killing the mayor" end,
            function() return DarkRP.formatMoney(defenderReward) .. " for defenders" end,
            function() return "No NLR raiding or defending PD" end,
        }
        if isCountdown and initiatorName and initiatorName ~= "" then
            table.insert(lines, 1, function() return "Started by " .. initiatorName end)
        end
    end

    local s = ScrH() / 1080
    local panel = vgui.Create("DPanel")
    panel:SetSize(560 * s, 88 * s)
    MutinyHUD.BannerSlot(panel, 30)
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.5)
    panel.EndTime = endTime
    panel.Window = math.max(1, endTime - CurTime())
    panel.EmblemR = 17 * s
    panel.Lines = lines
    panel.Index = 1
    panel.Switched = CurTime()

    local title = isCountdown and "COUP IMMINENT" or "COUP IN PROGRESS"

    function panel:Paint(w, h)
        local ss = ScrH() / 1080
        local ct = CurTime()
        local timeLeft = math.max(0, self.EndTime - ct)

        bannerRed.g = 67 * math.abs(math.sin(ct * 3))

        MutinyHUD.EventPlate(self, w, h, bannerRed, { ss = ss, frac = math.Clamp(timeLeft / self.Window, 0, 1) })

        local ey = (h - 4 * ss) * 0.5
        drawEmblem(self.EmblemMats, 46 * ss, ey, self.EmblemR, ct * 22)
        drawEmblem(self.EmblemMats, w - 46 * ss, ey, self.EmblemR, -ct * 22)

        draw.SimpleText(title, bannerFont(19, ss), w / 2, h * 0.21, bannerRed, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local timeColor = color_white
        if timeLeft < 30 then
            timeColor = bannerRed
        elseif timeLeft < 60 then
            timeColor = bannerWarn
        end
        draw.SimpleText(string.format("%02d:%02d", math.floor(timeLeft / 60), math.floor(timeLeft % 60)), bannerFont(32, ss), w / 2, h * 0.5, timeColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if ct - self.Switched >= 3.5 then
            self.Index = self.Index % #self.Lines + 1
            self.Switched = ct
        end
        local tin = ct - self.Switched
        bannerLineFaded.a = 255 * math.Clamp(math.min(tin / 0.3, (3.5 - tin) / 0.3), 0, 1)
        draw.SimpleText(self.Lines[self.Index](), bannerFont(14, ss), w / 2, h * 0.8, bannerLineFaded, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if timeLeft <= 0 then self:Remove() end
    end

    self.Panel = panel
end

function MAYORCOUP:RemoveCoupPanel()
    if IsValid(self.Panel) then
        local panel = self.Panel
        panel:AlphaTo(0, 0.5, 0, function()
            if IsValid(panel) then panel:Remove() end
        end)
    end
    self.Panel = nil
    self.CoupActive = false
    self.InCountdown = false
    self.CoupEndTime = 0
    self.CountdownEndTime = 0
end

net.Receive("MayorCoup.OpenMenu", function()
    local hasMayor = net.ReadBool()
    local canCoup = net.ReadBool()
    local reason = net.ReadString()
    local mayorTime = net.ReadFloat()
    local coupInProgress = net.ReadBool()

    MAYORCOUP.OpenSecretaryMenu(hasMayor, canCoup, reason, mayorTime, coupInProgress)
end)

net.Receive("MayorCoup.Countdown", function()
    local endTime = net.ReadFloat()
    local bounty = net.ReadUInt(32)
    local initiatorName = net.ReadString()
    local vaultCoup = net.ReadBool()

    MAYORCOUP.CountdownEndTime = endTime
    MAYORCOUP.CoupBounty = bounty
    MAYORCOUP.InitiatorName = initiatorName

    MAYORCOUP:CreateCoupPanel(true, endTime, bounty, initiatorName, vaultCoup)

    surface.PlaySound("npc/overwatch/cityvoice/f_localunrest_spkr.wav")
    surface.PlaySound("ambient/alarms/citadel_alert_loop2.wav")

    timer.Simple(8, function()
        surface.PlaySound("npc/overwatch/cityvoice/f_anticivilevidence_spkr.wav")
    end)
    timer.Simple(20, function()
        surface.PlaySound("npc/overwatch/cityvoice/f_trainaliensaliased.wav")
    end)
    timer.Simple(32, function()
        surface.PlaySound("npc/overwatch/cityvoice/f_evasionbehavior_spkr.wav")
    end)
    timer.Simple(44, function()
        surface.PlaySound("npc/overwatch/cityvoice/fprison_missionfailurereminder.wav")
    end)
    timer.Simple(56, function()
        surface.PlaySound("npc/overwatch/cityvoice/f_yourcivilrights.wav")
    end)
end)

net.Receive("MayorCoup.CoupState", function()
    local active = net.ReadBool()
    local endTime = net.ReadFloat()
    local bounty = net.ReadUInt(32)
    local vaultCoup = net.ReadBool()

    if active then
        MAYORCOUP:CreateCoupPanel(false, endTime, bounty, "", vaultCoup)
        surface.PlaySound("ambient/alarms/warningbell1.wav")
        surface.PlaySound("ambient/alarms/citadel_alert_loop2.wav")
    else
        MAYORCOUP:RemoveCoupPanel()
    end
end)

net.Receive("MayorCoup.CoupEnd", function()
    local mayorKilled = net.ReadBool()
    local killerName = net.ReadString()
    local reward = net.ReadUInt(32)

    if not mayorKilled then
        local defenderCount = net.ReadUInt(8)
    end

    local cancelled = net.ReadBool()

    MAYORCOUP:RemoveCoupPanel()
    surface.PlaySound("ambient/alarms/warningbell1.wav")

    if mayorKilled then
        MAYORCOUP.ShowResultScreen(true, killerName, reward, false)
    else
        MAYORCOUP.ShowResultScreen(false, "", reward, cancelled)
    end
end)

concommand.Add("mayorcoup_testmenu", function()
    MAYORCOUP.OpenSecretaryMenu(true, true, "", 400, false)
end)

concommand.Add("mayorcoup_testpanel", function()
    MAYORCOUP:CreateCoupPanel(false, CurTime() + 300, 500000000, "Test Player")
end)

