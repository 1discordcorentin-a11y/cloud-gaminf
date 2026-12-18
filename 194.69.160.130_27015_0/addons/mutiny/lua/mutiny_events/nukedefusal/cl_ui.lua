-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/cl_ui.lua
local N = NUKEDEFUSAL
local Cfg = N.Config
local Col = Cfg.Colors
local P = Cfg.Prelude

N.UI = N.UI or {}
local UI = N.UI

local faces = {}
local fxvar = CreateClientConVar("mutiny_nuke_fx", "1", true, false)

for _, key in ipairs({ "EncryptedPanel", "CountdownPanel", "ProgressPanel", "SafePanel" }) do
    if IsValid(N[key]) then
        if MutinyHUD and MutinyHUD.BannerRelease then MutinyHUD.BannerRelease(N[key]) end
        N[key]:Remove()
    end
    N[key] = nil
end

function UI.Scale()
    return ScrH() / 1080
end

function UI.Face(family, px, weight, blur)
    local size = math.Clamp(math.Round(px * ScrH() / 1080), 6, 200)
    local name = "MutinyNuke." .. family .. "." .. size .. "." .. (weight or 400) .. "." .. (blur or 0)

    if not faces[name] then
        faces[name] = true
        surface.CreateFont(name, { font = family, size = size, weight = weight or 400, antialias = true, extended = true, blursize = blur or 0 })
    end

    return name
end

function UI.Flashy()
    return fxvar:GetInt() >= 1
end

function UI.Suppressed()
    if MutinyComp and MutinyComp.MatchActive then return true end
    if GANGTURF and GANGTURF.IsLocalPlayerInInstance and GANGTURF:IsLocalPlayerInInstance() then return true end
    if MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.inside == true then return true end
    return false
end

function UI.Hash(a, b)
    local x = math.sin(a * 12.9898 + (b or 0) * 78.233) * 43758.5453
    return x - math.floor(x)
end

local pool, poolIndex = {}, 0
for i = 1, 48 do pool[i] = Color(255, 255, 255, 255) end

function UI.Tint(col, alpha)
    poolIndex = poolIndex % 48 + 1
    local c = pool[poolIndex]
    c.r, c.g, c.b = col.r, col.g, col.b
    c.a = math.Clamp((alpha or 1) * 255, 0, 255)
    return c
end

function UI.Mix(a, b, k, alpha)
    poolIndex = poolIndex % 48 + 1
    local c = pool[poolIndex]
    k = math.Clamp(k, 0, 1)
    c.r = a.r + (b.r - a.r) * k
    c.g = a.g + (b.g - a.g) * k
    c.b = a.b + (b.b - a.b) * k
    c.a = math.Clamp((alpha or 1) * 255, 0, 255)
    return c
end

function UI.Play(path, volume, pitch, level)
    if UI.Suppressed() then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    ply:EmitSound(path, level or 75, pitch or 100, math.Clamp(volume or 1, 0, 1))
end

function UI.Money(amount)
    if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney(amount) end
    return "$" .. string.Comma(math.floor(amount))
end

function UI.Clock(seconds)
    seconds = math.max(0, math.floor(seconds))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

function UI.Glowing(text, family, px, x, y, col, ax, ay, glow, blur)
    if glow and glow > 0 then
        draw.SimpleText(text, UI.Face(family, px, 400, blur or 6), x, y, UI.Tint(col, glow * (col.a or 255) / 255), ax, ay)
    end

    draw.SimpleText(text, UI.Face(family, px, 400), x, y, col, ax, ay)
end

local quad = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }
local disc = {}
for i = 1, 24 do disc[i] = { x = 0, y = 0 } end

function UI.Trefoil(x, y, r, col, rot)
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)

    local inner = r * 0.36

    for k = 0, 2 do
        local a0 = (rot or 0) + k * 120 - 30

        for s = 0, 3 do
            local s0 = math.rad(a0 + s * 15)
            local s1 = math.rad(a0 + (s + 1) * 15)
            quad[1].x, quad[1].y = x + math.cos(s1) * inner, y - math.sin(s1) * inner
            quad[2].x, quad[2].y = x + math.cos(s1) * r, y - math.sin(s1) * r
            quad[3].x, quad[3].y = x + math.cos(s0) * r, y - math.sin(s0) * r
            quad[4].x, quad[4].y = x + math.cos(s0) * inner, y - math.sin(s0) * inner
            surface.DrawPoly(quad)
        end
    end

    local rr = r * 0.22

    for i = 1, #disc do
        local a = (i - 1) / #disc * math.pi * 2
        disc[i].x, disc[i].y = x + math.cos(a) * rr, y + math.sin(a) * rr
    end

    surface.DrawPoly(disc)
end

local function PaintArming(self, w, h)
    local ss = ScrH() / 1080
    local nuclear_flash = Color(255, 255 * math.abs(math.sin(CurTime() * 3)), 0, 255)

    surface.SetDrawColor(nuclear_flash)
    surface.DrawRect(0, 0, w, h)

    draw.RoundedBox(0, 0, 0, w, h, Color(39, 42, 49, 220))
    draw.RoundedBox(0, 0, h - 3, w, 3, nuclear_flash)

    draw.SimpleText("☢", "JobCreator:" .. math.Round(70 * ss), 50, h * 0.5, nuclear_flash, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("☢", "JobCreator:" .. math.Round(70 * ss), w - 50, h * 0.5, nuclear_flash, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local timeLeft = math.max(0, (N.ArmedAt or CurTime()) - CurTime())

    draw.SimpleText("NUCLEAR EVENT STARTING", "JobCreator:" .. math.Round(25 * ss), w * 0.5, h * 0.22,
        Col.Nuclear, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    if N.InitiatorName and N.InitiatorName ~= "" then
        draw.SimpleText("Started by " .. N.InitiatorName, "JobCreator:" .. math.Round(20 * ss), w * 0.5, h * 0.42,
            Color(200, 200, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    draw.SimpleText(string.format("%02d:%02d", math.floor(timeLeft / 60), math.floor(timeLeft % 60)),
        "JobCreator:" .. math.Round(25 * ss), w * 0.5, h * 0.72, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function PaintLive(self, w, h)
    local ss = ScrH() / 1080
    local nuclear_flash = Color(255, 255 * math.abs(math.sin(CurTime() * 3)), 0, 255)

    MutinyHUD.EventPlate(self, w, h, nuclear_flash, { ss = ss })

    local symbolSize = 30 + math.sin(CurTime() * 3) * 5
    draw.SimpleText("☢", "JobCreator:" .. math.Round(symbolSize * ss), 40 * ss, h / 2, nuclear_flash, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("☢", "JobCreator:" .. math.Round(symbolSize * ss), w - 40 * ss, h / 2, nuclear_flash, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local timeLeft = math.max(0, N.EndTime - CurTime())

    draw.SimpleText("NUCLEAR DETONATION", "JobCreator:" .. math.Round(20 * ss), w / 2, h * 0.3, Col.Nuclear, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local timeColor = color_white
    if timeLeft < 30 then
        timeColor = nuclear_flash
    elseif timeLeft < 60 then
        timeColor = Color(255, 200, 0)
    end

    draw.SimpleText(string.format("%02d:%02d", math.floor(timeLeft / 60), math.floor(timeLeft % 60)),
        "JobCreator:" .. math.Round(40 * ss), w / 2, h * 0.65, timeColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function UI.Banner()
    if IsValid(N.CountdownPanel) then return N.CountdownPanel end

    local ss = UI.Scale()
    local panel = vgui.Create("DPanel")
    panel:SetSize(576 * ss, 80 * ss)
    MutinyHUD.BannerSlot(panel, 10)
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.5)
    N.CountdownPanel = panel

    function panel:Paint(w, h)
        local live = N.Active

        if self.live ~= live then
            self.live = live
            self:SetSize(576 * ss, (live and 80 or 100) * ss)
            return
        end

        if live or P.arming <= 0 then
            PaintLive(self, w, h)
        else
            PaintArming(self, w, h)
        end
    end

    return panel
end

function UI.GoLiveSounds()
    if UI.Suppressed() then return end

    surface.PlaySound("ambient/alarms/klaxon1.wav")
    surface.PlaySound("npc/overwatch/cityvoice/fprison_missionfailurereminder.wav")

    for _, delay in ipairs({ 5, 35 }) do
        timer.Simple(delay, function()
            if N.Active and not UI.Suppressed() then
                surface.PlaySound("ambient/alarms/citadel_alert_loop2.wav")
            end
        end)
    end
end

function UI.DropBanner()
    local panel = N.CountdownPanel
    if not IsValid(panel) then return end

    N.CountdownPanel = nil
    panel:AlphaTo(0, 0.5, 0, function()
        if IsValid(panel) then
            MutinyHUD.BannerRelease(panel)
            panel:Remove()
        end
    end)
end

local function ApplyProgressLayout(x, y, w, h, scale, hidden)
    local panel = N.ProgressPanel
    if not IsValid(panel) then return end

    panel:SetSize(w, h)
    panel:SetPos(x, y)
    panel:SetVisible(not hidden)
end

MutinyHUD.Bind("nuke.progress", ApplyProgressLayout)

UI.stagesDone = UI.stagesDone or 0
UI.stageFlash = UI.stageFlash or 0
UI.spin = UI.spin or 0

function UI.Progress()
    if IsValid(N.ProgressPanel) then return N.ProgressPanel end

    local panel = vgui.Create("DPanel")
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.3)
    panel:SetMouseInputEnabled(false)
    N.ProgressPanel = panel
    UI.stagesDone = math.floor(math.Clamp(N.DefusalProgress or 0, 0, 1) * #Cfg.Stages + 1e-6)

    MutinyHUD.Resolve("nuke.progress")

    function panel:Paint(w, h)
        if not MutinyHUD.BeginOpacity("nuke.progress") then return end
        UI.PaintProgress(self, w, h)
        MutinyHUD.End()
    end

    return panel
end

function UI.DropProgress()
    local panel = N.ProgressPanel
    if not IsValid(panel) then return end

    N.ProgressPanel = nil
    panel:AlphaTo(0, 0.5, 0, function()
        if IsValid(panel) then panel:Remove() end
    end)
end

local blurMat = Material("pp/blurscreen")
local washMat = Material("gui/gradient")
local plateBg = Color(13, 13, 13, 225)

function UI.Plate(panel, x, y, w, h, accent, wash, s, alpha)
    alpha = alpha or 1

    if alpha > 0.5 then
        local sx, sy = x, y

        if IsValid(panel) then
            sx, sy = panel:LocalToScreen(x, y)
        end

        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(blurMat)

        for i = 1, 3 do
            blurMat:SetFloat("$blur", i)
            blurMat:Recompute()
            render.UpdateScreenEffectTexture()
            render.SetScissorRect(sx, sy, sx + w, sy + h, true)
            surface.DrawTexturedRect(x - sx, y - sy, ScrW(), ScrH())
            render.SetScissorRect(0, 0, 0, 0, false)
        end
    end

    plateBg.a = 225 * alpha
    draw.RoundedBox(math.Round(8 * s), x, y, w, h, plateBg)

    if MutinyHUD.SeasonPattern then
        MutinyHUD.SeasonPattern(x, y, w, h, s, 6 * alpha)
    end

    if wash > 0 then
        surface.SetMaterial(washMat)
        surface.SetDrawColor(accent.r, accent.g, accent.b, 255 * wash * alpha)
        surface.DrawTexturedRectRotated(x + w * 0.5, y + h * 0.5, h, w, 90)
    end
end

local white = Color(255, 255, 255)
local soft = Color(214, 214, 214)
local track = Color(0, 0, 0, 150)
local red = Color(255, 58, 42)

function UI.PaintProgress(self, w, h)
    local s = h / 140
    local now = CurTime()
    local progress = math.Clamp(N.DefusalProgress or 0, 0, 1)
    local steps = #Cfg.Stages
    local done = math.floor(progress * steps + 1e-6)
    local defuser = N.DefusingPlayer
    local working = IsValid(defuser)
    local complete = progress >= 1
    local left = math.max(0, (N.EndTime or now) - now)

    if done > UI.stagesDone then
        UI.stagesDone = done
        UI.stageFlash = now
        UI.Play(complete and "plats/elevbell1.wav" or "buttons/latchunlocked2.wav", 0.55, complete and 100 or 95 + done * 4)
    elseif done < UI.stagesDone then
        UI.stagesDone = done
    end

    local accent

    if complete then
        accent = Col.Safe
    elseif working then
        accent = Col.Hazard
    else
        accent = red
    end

    if not complete and left < 30 then
        accent = UI.Mix(red, Col.Nuclear, math.abs(math.sin(now * 3)))
    end

    local flash = math.Clamp(1 - (now - UI.stageFlash) / 0.7, 0, 1)
    local pw, ph = math.Round(540 * s), math.Round(100 * s)
    local px, py = math.Round((w - pw) * 0.5), h - ph

    UI.Plate(self, px, py, pw, ph, accent, 0.2 + 0.25 * flash, s)

    local pad = math.Round(20 * s)
    local iconR = 25 * s
    local ix, iy = px + pad + iconR, py + 38 * s

    if working and not complete then
        UI.spin = (UI.spin + FrameTime() * 90) % 360
    end

    local pulse = working and 1 or (0.55 + 0.45 * math.abs(math.sin(now * 2.5)))

    UI.Trefoil(ix, iy, iconR, UI.Tint(accent, pulse), 30 + UI.spin)

    local tx = ix + iconR + 16 * s
    local site = N.DefusalLocation and N.DefusalLocation.name or "Unknown site"

    draw.SimpleText(string.upper(site), UI.Face("Bebas Neue", 34 * s / UI.Scale()), tx, py + 27 * s, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local status, statusCol

    if complete then
        status, statusCol = "Device defused", Col.Safe
    elseif working then
        status, statusCol = defuser:Nick() .. " is defusing", soft
    else
        status, statusCol = "Nobody is defusing  -  hold E on the device", UI.Tint(red, 0.6 + 0.4 * math.abs(math.sin(now * 3)))
    end

    local statusFont = UI.Face("Purista", 17 * s / UI.Scale())
    surface.SetFont(statusFont)
    local maxW = pw - (tx - px) - 130 * s
    local text = status

    while #text > 4 and surface.GetTextSize(text) > maxW do
        text = string.sub(text, 1, #text - 2)
    end

    if text ~= status then text = text .. "..." end

    if working and not complete then
        local dot = 0.5 + 0.5 * math.abs(math.sin(now * 4))
        surface.SetDrawColor(Col.Safe.r, Col.Safe.g, Col.Safe.b, 255 * dot)
        surface.DrawRect(tx, py + 55 * s - 3 * s, 6 * s, 6 * s)
        draw.SimpleText(text, statusFont, tx + 12 * s, py + 55 * s, statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText(text, statusFont, tx, py + 55 * s, statusCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local pct = math.floor(progress * 100 + 1e-6)
    local lcd = "DSEG14 Modern"
    local lcdPx = 40 * s / UI.Scale()
    local rx, ry = px + pw - pad, py + 38 * s
    local ghost = pct >= 100 and "888%" or "88%"

    draw.SimpleText(ghost, UI.Face(lcd, lcdPx), rx, ry, UI.Tint(accent, 0.12), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    UI.Glowing(pct .. "%", lcd, lcdPx, rx, ry, UI.Mix(accent, white, 0.15 + 0.6 * flash, working and 1 or 0.8), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, working and 0.55 or 0.3, 7)

    local bx, by = px + pad, py + ph - 24 * s
    local bw, bh = pw - pad * 2, math.max(4, math.Round(9 * s))
    local fill = math.Round(bw * progress)

    draw.RoundedBox(math.Round(3 * s), bx, by, bw, bh, track)

    if fill > 0 then
        draw.RoundedBox(math.Round(3 * s), bx, by, math.max(fill, bh), bh, UI.Mix(accent, white, 0.5 * flash))

        if working and not complete then
            local edge = math.max(2, math.Round(3 * s))
            surface.SetDrawColor(255, 255, 255, 120 + 100 * math.abs(math.sin(now * 5)))
            surface.DrawRect(bx + math.max(fill, bh) - edge, by, edge, bh)
        end
    end
end

function UI.ShowSafe(topName, topPercent)
    if IsValid(N.SafePanel) then N.SafePanel:Remove() end

    local ss = UI.Scale()
    local panel = vgui.Create("DPanel")
    panel:SetSize(ScrW(), ScrH())
    panel:SetPos(0, 0)
    panel:SetZPos(20000)
    panel:SetMouseInputEnabled(false)
    panel.StartTime = CurTime()
    N.SafePanel = panel

    UI.Play("ambient/machines/thumper_shutdown1.wav", 0.6, 110)
    timer.Simple(0.35, function() UI.Play("plats/elevbell1.wav", 0.7, 100) end)

    function panel:Paint(w, h)
        local t = CurTime() - self.StartTime

        if t > 6 then
            self:Remove()
            return
        end

        local alpha = math.min(t / 0.3, 1) * math.Clamp((6 - t) / 0.8, 0, 1)
        local grow = 1 - (1 - math.min(t / 0.35, 1)) ^ 3
        local pw, ph = math.Round(520 * ss), math.Round(112 * ss * grow)
        local x0, y0 = math.Round((w - pw) * 0.5), math.Round(h * 0.3 - ph * 0.5)

        if ph < 4 then return end

        UI.Plate(self, x0, y0, pw, ph, Col.Safe, 0.3 * alpha, ss, alpha)

        if grow < 1 then return end

        local cx = x0 + 60 * ss
        local cy = y0 + ph * 0.5

        UI.Trefoil(cx, cy, 30 * ss, UI.Tint(Col.Safe, alpha), 30)

        local tx = cx + 48 * ss
        UI.Glowing("DEVICE SAFE", "Bebas Neue", 58, tx, y0 + 40 * ss, UI.Tint(white, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 0.25 * alpha, 8)

        local line = topName ~= "" and (topName .. " did " .. topPercent .. "% of the work") or "The city is still standing"
        draw.SimpleText(line, UI.Face("Purista", 19), tx, y0 + 80 * ss, UI.Tint(soft, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

