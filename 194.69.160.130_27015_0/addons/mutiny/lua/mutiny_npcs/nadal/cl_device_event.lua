-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_npcs/nadal/cl_device_event.lua
if SERVER then return end

MNadal = MNadal or {}
MNadal.EventHUD = MNadal.EventHUD or {}
local E = MNadal.EventHUD

local function ss() return ScrH() / 1080 end
local Font = MutinyUI.Font

local C_BG     = Color(46, 46, 46, 240)
local C_TRACK  = Color(16, 16, 19)
local C_AMBER  = Color(255, 176, 64)
local C_YELLOW = Color(255, 235, 59)
local C_WARN   = Color(255, 150, 150)
local C_GREEN  = Color(46, 204, 113)
local C_RED    = Color(244, 67, 54)
local C_TEXT   = Color(210, 210, 210)
local C_DIM    = Color(125, 125, 133)

local RAD_ICON = Material("mutiny_reactor/nadal_icon.png", "smooth mips")
local BEAM_MAT = Material("cable/redlaser")
local GLOW_MAT = Material("sprites/light_glow02_add")

local function rbox(r, x, y, w, h, col)
    if XeninUI and XeninUI.DrawRoundedBox then
        XeninUI:DrawRoundedBox(r, x, y, w, h, col)
    else
        draw.RoundedBox(r, x, y, w, h, col)
    end
end

local function flashCol(ct)
    local f = math.abs(math.sin(ct * 6))
    return Color(Lerp(f, 244, 255), Lerp(f, 67, 235), Lerp(f, 54, 59))
end

local function money(v)
    if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney(math.floor(v)) end
    return "$" .. string.Comma(math.floor(v))
end

local function shadowText(text, font, x, y, col, ax, ay)
    draw.SimpleText(text, font, x + 2 * ss(), y + 2 * ss(), Color(0, 0, 0, 220), ax, ay)
    draw.SimpleText(text, font, x, y, col, ax, ay)
end

local function metres(u)
    return math.Round(u / 52.49)
end

local suppressed = MutinyUI.Suppressed

local function removePanel()
    if IsValid(E.panel) then
        local p = E.panel
        p:AlphaTo(0, 0.4, 0, function() if IsValid(p) then p:Remove() end end)
    end
    E.panel = nil
end

local SCRAMBLE = "!<>-_\\/[]{}=+*^?#01"

local function randChar()
    local i = math.random(#SCRAMBLE)
    return string.sub(SCRAMBLE, i, i)
end

local INTRO_SCRAMBLE = 1.4
local INTRO_DECRYPT = 2.8
local INTRO_HOLD = 5.2
local INTRO_DONE = 6.0
local INTRO_DIM = 115

local function makeIntro()
    E.intro = { start = SysTime(), chars = {}, done = false }
    E.intro.target = "NUCLEAR DEVICE ARMED / DEFUSAL PAYS " .. money(E.reward or 0)

    for i = 1, #E.intro.target do
        E.intro.chars[i] = { cur = randChar(), done = false }
    end

    surface.PlaySound("buttons/button16.wav")
end

local function drawIntro()
    local intro = E.intro
    if not intro then return end

    local e = SysTime() - intro.start
    if e > INTRO_DONE then
        E.intro = nil
        return
    end

    local target = intro.target
    local n = #target

    local fade = 1
    if e < 0.5 then fade = e / 0.5
    elseif e > INTRO_HOLD then fade = 1 - (e - INTRO_HOLD) / (INTRO_DONE - INTRO_HOLD) end
    fade = math.Clamp(fade, 0, 1)

    surface.SetDrawColor(0, 0, 0, INTRO_DIM * fade)
    surface.DrawRect(0, 0, ScrW(), ScrH())

    local cx, cy = ScrW() / 2, ScrH() * 0.32

    if e < INTRO_SCRAMBLE then
        for i = 1, n do
            if math.random() < 0.25 then intro.chars[i].cur = randChar() end
        end
    elseif e < INTRO_DECRYPT then
        local perChar = (INTRO_DECRYPT - INTRO_SCRAMBLE) / n
        local upTo = math.floor((e - INTRO_SCRAMBLE) / perChar)
        for i = 1, n do
            if i <= upTo then
                if not intro.chars[i].done then
                    intro.chars[i].done = true
                    intro.chars[i].cur = string.sub(target, i, i)
                    if i % 4 == 0 then surface.PlaySound("buttons/lightswitch2.wav") end
                end
            elseif math.random() < 0.4 then
                intro.chars[i].cur = randChar()
            end
        end
    elseif not intro.done then
        intro.done = true
        for i = 1, n do
            intro.chars[i].cur = string.sub(target, i, i)
            intro.chars[i].done = true
        end
        surface.PlaySound("buttons/button9.wav")
        surface.PlaySound("ambient/alarms/klaxon1.wav")
    end

    local buf = {}
    for i = 1, n do buf[i] = intro.chars[i].cur end

    local col = intro.done and C_YELLOW or Color(90, 240, 120)
    shadowText(table.concat(buf), Font(34, 100, 6, true), cx, cy, ColorAlpha(col, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if e < INTRO_DECRYPT then return end

    local tp = math.Clamp((e - INTRO_DECRYPT) / 0.6, 0, 1)
    local ease = 1 - (1 - tp) ^ 4
    local a = 255 * fade * tp

    local rules = {
        (E.placer or "Someone") .. " planted it. It goes off in " .. math.floor(MNadal.Config.DetonateTime / 60) .. " minutes.",
        "Follow the beacon, then hold E on the casing for " .. MNadal.Config.DefuseHold .. " seconds.",
        "Anyone can help. The payout splits by how much you held.",
        "If it blows, everyone outdoors within " .. metres(MNadal.Config.BlastRadius) .. "m dies.",
    }

    local y = cy + 60 * ss() * ease
    for i, r in ipairs(rules) do
        shadowText(r, Font(19, 100, 6, true), cx, y + (i - 1) * 30 * ss(), ColorAlpha(C_TEXT, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local TIPS = {}

local function buildTips()
    TIPS = {
        "Hold E on the casing to defuse it",
        money(E.reward or 0) .. " split between everyone who helps defuse",
        "Planted by " .. (E.placer or "someone"),
        "Progress is shared - it never resets, so tag in and out",
        "The placer cannot defuse their own device",
    }
end

local function makePanel()
    if IsValid(E.panel) then E.panel:Remove() end

    local s = ss()
    local p = vgui.Create("DPanel")
    p:SetSize(math.Round(640 * s), math.Round(122 * s))
    MutinyHUD.BannerSlot(p, 50)
    p:SetAlpha(0)
    p:AlphaTo(255, 0.5)
    p:SetMouseInputEnabled(false)
    p.TipIndex = 1
    p.LastTip = CurTime()

    function p:Paint(w, h)
        local sc = ss()
        local ct = CurTime()
        local armLeft = (E.armEndTime or 0) - ct
        local arming = armLeft > 0
        local left = math.max(0, (E.endTime or 0) - ct)

        local accent
        if arming or left > 60 then accent = C_AMBER
        elseif left > 30 then accent = C_YELLOW
        else accent = flashCol(ct) end

        local frac
        if arming then
            frac = 1 - math.Clamp(armLeft / (E.armWindow or 1), 0, 1)
        else
            frac = math.Clamp(left / (E.window or 1), 0, 1)
        end

        MutinyHUD.EventPlate(self, w, h, accent, { ss = sc, frac = frac })

        E.spin = (E.spin or 0) + FrameTime() * (arming and 240 or 70)
        local pulse = arming and (0.7 + 0.3 * frac + 0.08 * math.abs(math.sin(ct * 8)))
            or (0.9 + 0.12 * math.abs(math.sin(ct * 3)))
        local isz = 26 * sc * pulse
        surface.SetMaterial(RAD_ICON)
        surface.SetDrawColor(accent.r, accent.g, accent.b, 255)
        surface.DrawTexturedRectRotated(32 * sc, 26 * sc, isz, isz, E.spin)

        draw.SimpleText("NUCLEAR DEVICE", Font(19, 100, 6, true), 54 * sc, 26 * sc, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if arming then
            draw.SimpleText("ARMING " .. math.floor(frac * 100) .. "%", Font(28, 100, 6, true), w - 20 * sc, 26 * sc, accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        else
            local tcol
            if left > 60 then tcol = color_white
            elseif left > 30 then tcol = C_YELLOW
            else tcol = flashCol(ct) end
            draw.SimpleText(string.format("%02d:%02d", math.floor(left / 60), math.floor(left % 60)),
                Font(28, 100, 6, true), w - 20 * sc, 26 * sc, tcol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        if ct - self.LastTip > 3.5 and #TIPS > 0 then
            self.TipIndex = self.TipIndex % #TIPS + 1
            self.LastTip = ct
        end
        draw.SimpleText(TIPS[self.TipIndex] or "", Font(14, 100, 6, true), w / 2, 52 * sc, C_DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local barX, barY = 20 * sc, 78 * sc
        local barW, barH = w - 40 * sc, 20 * sc

        draw.SimpleText("DEFUSAL", Font(12, 100, 6, true), barX, barY - 9 * sc, C_DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local status, statusCol
        if arming then
            status = "Casing is still arming"
            statusCol = C_DIM
        elseif IsValid(E.defuser) then
            status = E.defuser:Nick() .. " is defusing"
            statusCol = C_GREEN
        else
            status = "Nobody is defusing it"
            statusCol = ColorAlpha(C_WARN, 150 + 105 * (math.sin(ct * 6) * 0.5 + 0.5))
        end
        draw.SimpleText(status, Font(12, 100, 6, true), barX + barW, barY - 9 * sc, statusCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        rbox(math.Round(4 * sc), barX, barY, barW, barH, C_TRACK)

        local prog = math.Clamp(E.progressVal or 0, 0, 1)
        if prog > 0.004 then
            rbox(math.Round(4 * sc), barX, barY, barW * prog, barH, prog >= 1 and C_GREEN or C_YELLOW)
        end

        local pct = math.floor(prog * 100) .. "%"
        draw.SimpleText(pct, Font(13, 100, 6, true), barX + barW / 2 + 1 * sc, barY + barH / 2 + 1 * sc, Color(0, 0, 0, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(pct, Font(13, 100, 6, true), barX + barW / 2, barY + barH / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    E.panel = p
end

local function detonationFX()
    if NUKEDEFUSAL and NUKEDEFUSAL.ShowDetonationEffects then
        NUKEDEFUSAL.DefusalLocation = { pos = E.pos or LocalPlayer():GetPos(), name = "Nuclear Device" }
        local ok = pcall(function() NUKEDEFUSAL:ShowDetonationEffects() end)
        if ok then return end
    end

    local pos = E.pos or LocalPlayer():GetPos()
    util.ScreenShake(pos, 40, 12, 6, 9000)
    local em = ParticleEmitter(pos)
    if em then
        for i = 1, 60 do
            local pt = em:Add("particles/flamelet" .. math.random(1, 5), pos)
            if pt then
                local v = VectorRand() * 2000; v.z = math.abs(v.z)
                pt:SetVelocity(v)
                pt:SetDieTime(math.Rand(3, 6))
                pt:SetStartAlpha(255); pt:SetEndAlpha(0)
                pt:SetStartSize(300); pt:SetEndSize(1400)
                pt:SetColor(255, math.random(150, 200), 60)
                pt:SetGravity(Vector(0, 0, 120))
            end
        end
        em:Finish()
    end
    surface.PlaySound("ambient/explosions/explode_9.wav")
end

local RESULT_DONE = 5.4

local function drawResult()
    local r = E.result
    if not r then return end

    local e = SysTime() - r.start
    if e > RESULT_DONE then
        E.result = nil
        return
    end

    local fade = 1
    if e < 0.4 then fade = e / 0.4
    elseif e > RESULT_DONE - 1 then fade = (RESULT_DONE - e) / 1 end
    fade = math.Clamp(fade, 0, 1)

    local cx, cy = ScrW() / 2, ScrH() * 0.2
    local col = r.defused and C_GREEN or C_RED
    local title = r.defused and "DEVICE DEFUSED" or "THE CITY IS GLASS"

    local sub
    if r.defused then
        sub = r.name ~= "" and (r.name .. " did most of the work") or "The device is dead"
    else
        sub = (r.name ~= "" and r.name or "Someone") .. " got away with " .. money(MNadal.Config.DetonateReward)
    end

    local bob = math.sin(e * 2) * 3 * ss()
    shadowText(title, Font(44, 100, 6, true), cx, cy + bob, ColorAlpha(col, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    shadowText(sub, Font(20, 100, 6, true), cx, cy + 42 * ss(), ColorAlpha(C_TEXT, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

net.Receive("mnadal_evt_start", function()
    E.pos = net.ReadVector()
    E.endTime = net.ReadFloat()
    E.armEndTime = net.ReadFloat()
    E.placer = net.ReadString()
    E.reward = net.ReadDouble()
    local playIntro = net.ReadBool()
    E.progressVal = net.ReadFloat()

    E.armWindow = math.max(1, E.armEndTime - CurTime())
    E.window = math.max(1, E.endTime - E.armEndTime)
    E.active = true
    E.defuser = nil
    E.result = nil

    buildTips()

    if not playIntro or suppressed() then
        makePanel()
        return
    end

    makeIntro()
    surface.PlaySound("ambient/alarms/warningbell1.wav")

    timer.Create("mnadal_intro_done", INTRO_DONE, 1, function()
        if E.active then makePanel() end
    end)
end)

net.Receive("mnadal_evt_progress", function()
    E.progressVal = net.ReadFloat()
    E.defuser = net.ReadEntity()
end)

net.Receive("mnadal_evt_end", function()
    local outcome = net.ReadUInt(2)
    local name = net.ReadString()

    E.active = false
    E.intro = nil
    timer.Remove("mnadal_intro_done")
    removePanel()

    if outcome == 2 then
        detonationFX()
        E.result = { start = SysTime(), defused = false, name = name }
    elseif outcome == 1 then
        surface.PlaySound("buttons/button9.wav")
        surface.PlaySound("ui/achievement_earned.wav")
        E.result = { start = SysTime(), defused = true, name = name }
    end

    timer.Simple(2, function() E.pos = nil end)
end)

net.Receive("mnadal_chat", function()
    local n = net.ReadUInt(6)
    local parts = {}
    for i = 1, n do
        if net.ReadBool() then
            local ent = net.ReadEntity()
            parts[i] = IsValid(ent) and ent or "someone"
        else
            parts[i] = net.ReadString()
        end
    end
    chat.AddText(unpack(parts, 1, n))
end)

local MARKER_BG = Color(0, 0, 0, 210)
local markerPos = Vector()
local markerCol = Color(C_WARN.r, C_WARN.g, C_WARN.b)
local markerPoly = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }
local markerDist, markerText

hook.Add("HUDPaint", "MNadal.Event.Render", function()
    drawIntro()
    drawResult()

    if not E.active or not E.pos or E.intro then return end
    if suppressed() then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    markerPos:Set(E.pos)
    markerPos.z = markerPos.z + 45
    local sp = markerPos:ToScreen()
    if not sp.visible then return end

    local s = ss()
    local ct = CurTime()
    local pulse = 0.5 + 0.5 * math.abs(math.sin(ct * 4))
    local col = markerCol
    col.a = 170 + 85 * pulse
    local dist = metres(lp:GetPos():Distance(E.pos))
    if dist ~= markerDist then
        markerDist = dist
        markerText = "Nuclear device  " .. dist .. "m"
    end

    local txt = markerText
    local font = Font(18, 100, 6, true)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(txt)
    local isz = th
    local boxW = tw + isz + 28 * s
    local boxH = th + 10 * s
    local bx, by = sp.x - boxW / 2, sp.y - boxH - 12 * s

    draw.RoundedBox(4 * s, bx, by, boxW, boxH, MARKER_BG)
    surface.SetMaterial(RAD_ICON)
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    surface.DrawTexturedRect(bx + 8 * s, by + (boxH - isz) / 2, isz, isz)
    draw.SimpleText(txt, font, bx + 16 * s + isz, by + boxH / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    draw.NoTexture()
    surface.SetDrawColor(col)
    local a, b, c = markerPoly[1], markerPoly[2], markerPoly[3]
    a.x, a.y = sp.x - 9 * s, sp.y - 10 * s
    b.x, b.y = sp.x + 9 * s, sp.y - 10 * s
    c.x, c.y = sp.x, sp.y
    surface.DrawPoly(markerPoly)
end)

local BEAM_UP, BEAM_DOWN = Vector(0, 0, 60), Vector(0, 0, 600)
local beamTrace = { mask = MASK_SOLID_BRUSHONLY }
local beamTop = Vector()
local beamCol = Color(C_WARN.r, C_WARN.g, C_WARN.b)
local glowCol = Color(C_WARN.r, C_WARN.g, C_WARN.b)

hook.Add("PostDrawTranslucentRenderables", "MNadal.Event.Beam", function(depth, sky)
    if sky or not E.active then return end
    local pos = E.pos
    if not pos then return end

    local ct = CurTime()
    local ramp = 1
    if E.armEndTime and ct < E.armEndTime and E.armWindow then
        ramp = math.Clamp(1 - (E.armEndTime - ct) / E.armWindow, 0.15, 1)
    end

    local g = E.ground
    if E.groundFor ~= pos then
        beamTrace.start = pos + BEAM_UP
        beamTrace.endpos = pos - BEAM_DOWN
        local tr = util.TraceLine(beamTrace)
        g = tr.Hit and tr.HitPos or pos
        E.ground, E.groundFor = g, pos
    end

    beamTop:Set(g)
    beamTop.z = g.z + 700 * ramp
    beamCol.a = 150 * ramp
    glowCol.a = 120 * ramp
    render.SetMaterial(BEAM_MAT)
    render.DrawBeam(g, beamTop, 60, 0, 1, beamCol)
    render.SetMaterial(GLOW_MAT)
    render.DrawSprite(beamTop, 300 * ramp, 300 * ramp, glowCol)
end)

