-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/functions/cl_functions.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

for i = 1, 100 do
    XeninUI:CreateFont("JobCreator:" .. i, i)
    XeninUI:CreateFont("JobCreator:" .. i .. "B", i)
end

JobCreator.GradLeft = JobCreator.GradLeft or Material("vgui/gradient-l")
JobCreator.GradDown = JobCreator.GradDown or Material("gui/gradient_down")

JobCreator.CurrentJob = JobCreator.CurrentJob or {}
JobCreator.CurrentJob.ActualModels = JobCreator.CurrentJob.ActualModels or {}
JobCreator.CurrentJob.Weapons = JobCreator.CurrentJob.Weapons or {}
JobCreator.CurrentJob.Extras = JobCreator.CurrentJob.Extras or {}
JobCreator.CurrentJob.People = JobCreator.CurrentJob.People or {}
function JobCreator:GetCredits(ply)
    if ply == LocalPlayer() and JobCreator.SyncedCredits then
        return JobCreator.SyncedCredits
    end
    return ply:GetNWInt("JobCreator:Credits", 0)
end

net.Receive("JobCreator:Credits", function()
    JobCreator.SyncedCredits = net.ReadInt(32)
end)

function JobCreator:LocalNotify(msg, kind, time)
    if XeninUI and XeninUI.PushNotify then
        XeninUI:PushNotify(msg, kind or "error", time or 4)
    else
        notification.AddLegacy(msg, kind == "error" and NOTIFY_ERROR or NOTIFY_GENERIC, time or 4)
    end
end

net.Receive("JobCreator:Notify", function()
    local kind = net.ReadString()
    local time = net.ReadUInt(5)
    local msg = net.ReadString()
    if msg == "" then return end
    JobCreator:LocalNotify(msg, kind, time)
end)

net.Receive("JobCreator:PurchaseFailed", function()
    local btn = JobCreator._activePurchaseButton
    if IsValid(btn) then
        btn._processing = false
    end
end)

function JobCreator:OpenMenu()
    if IsValid(JobCreator.Menu) then JobCreator.Menu:Remove() end

    JobCreator.Editing = nil
    JobCreator.CurrentJob = {}
    JobCreator.CurrentJob.ActualModels = {}
    JobCreator.CurrentJob.Weapons = {}
    JobCreator.CurrentJob.Extras = {}
    JobCreator.CurrentJob.People = {}

    JobCreator.Menu = vgui.Create("XeninUI.Frame")
    JobCreator.Menu.MtyHwWebOptOut = true
    local up = math.max(1, JobCreator.UI.K())
    local fw = math.min(ScrW(), math.Clamp(math.floor(ScrW() * 0.5), 694, math.floor(1000 * up)))
    local fh = math.min(ScrH(), math.Clamp(math.floor(ScrH() * 0.68), 608, math.floor(760 * up)))
    JobCreator.Menu:SetSize(fw, fh)
    JobCreator.Menu:MakePopup()
    JobCreator.Menu:Center()
    JobCreator.Menu:SetTitle("Job Creator")

    local panel = JobCreator.Menu:Add("JobCreator:MainPanel")
    panel:Dock(FILL)

    local x, y = JobCreator.Menu:GetPos()
    JobCreator.Menu:SetAlpha(0)
    JobCreator.Menu:SetPos(x, y + math.Round(16 * math.Clamp(ScrH() / 1080, 0.8, 1)))
    JobCreator.Menu:AlphaTo(255, 0.18, 0)
    JobCreator.Menu:MoveTo(x, y, 0.26, 0, 0.3)
end

function JobCreator:QuickText(parent, str, font, col, docktype)
    local text = parent:Add("DLabel")
    text:Dock(docktype or LEFT)
    text:SetText(str or "")
    text:SetTextColor(col or color_white)
    text:SetFont(font)
    text:SizeToContents()
    return text
end

function JobCreator:QuickBox(parent, docktype, tall, stoppaint, tbl)
    local box = parent:Add("DPanel")
    box:Dock(docktype or TOP)
    box:SetTall(tall or 20)
    if tbl then
        box:DockMargin(tbl.left or 0, tbl.top or 0, tbl.right or 0, tbl.bottom or 0)
    end
    if stoppaint then box.Paint = nil end
    return box
end

function JobCreator:QuickLine(parent, docktype, tall, tbl)
    local box = parent:Add("DPanel")
    box:Dock(docktype or TOP)
    box:SetTall(tall or 5)
    if tbl then
        box:DockMargin(tbl.left or 0, tbl.top or 0, tbl.right or 0, tbl.bottom or 0)
    end

    box.Paint = function(s, w, h)
        surface.SetDrawColor(50, 50, 50)
        surface.DrawRect(0, math.floor(h / 2), w, 1)
    end
    return box
end

function JobCreator:TextEntry(parent, placeholder, tall, docktype, func, tbl)
    tbl = tbl or {}
    local textentry = parent:Add("XeninUI.TextEntry")
    textentry:Dock(docktype or TOP)
    textentry:DockMargin(tbl.left or 0, tbl.top or 0, tbl.right or 0, tbl.bottom or 0)
    textentry:SetTall(tall or 35)
    textentry:SetPlaceholder(placeholder)
    textentry.textentry.OnChange = func
    return textentry
end

function JobCreator:Slider(parent, min, max, tall, docktype, func, val)
    local slider = parent:Add("XeninUI.SliderPad")
    slider:Dock(docktype or TOP)
    slider:SetTall(tall or 35)
    slider:SetMin(min)
    slider:SetMax(max)
    slider:SetValue(val or 0)
    slider.OnValueChanged = func
    return slider
end

function JobCreator:StyledButton(parent, text, color, wide)
    local btn = parent:Add("XeninUI.Button")
    btn:SetText("")
    if wide then btn:SetWide(wide) end
    btn._hoverLerp = 0
    local btnColor = color or XeninUI.Theme.Primary
    btn.Paint = function(s, w, h)
        s._hoverLerp = Lerp(FrameTime() * 8, s._hoverLerp, s:IsHovered() and 1 or 0)
        draw.RoundedBox(4, 0, 0, w, h, btnColor)
        if s._hoverLerp > 0 then
            draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color_white, s._hoverLerp * 30))
        end
        XeninUI:DrawShadowText(text, "JobCreator:15", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, 200)
    end
    return btn
end

function JobCreator:DrawTypeIcon(jobType, cx, cy, size, col)
    if jobType == "police" then
        local outerR = size * 0.46
        local innerR = outerR * 0.42
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        draw.NoTexture()
        local pts = {}
        for i = 0, 9 do
            local rr = (i % 2 == 0) and outerR or innerR
            local a = math.rad(-90 + i * 36)
            pts[i + 1] = {  x = cx + math.cos(a) * rr, y = cy + math.sin(a) * rr, u = 0, v = 0 }
        end
        for i = 1, 10 do
            surface.DrawPoly({ {  x = cx, y = cy, u = 0, v = 0 }, pts[i], pts[(i % 10) + 1] })
        end
    else
        local headR = size * 0.18
        local headCY = cy - size * 0.14
        XeninUI:DrawCircle(cx, headCY, headR, 30, col)
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        draw.NoTexture()
        local bw, bh = size * 0.36, size * 0.30
        local byBottom = cy + size * 0.34
        local pts = {}
        for i = 0, 22 do
            local a = math.pi - (i / 22) * math.pi
            pts[#pts + 1] = {  x = cx + math.cos(a) * bw, y = byBottom - math.sin(a) * bh, u = 0, v = 0 }
        end
        surface.DrawPoly(pts)
    end
end

local chipBg = Color(35, 35, 38)
local matGlow = Material("sprites/light_glow02_add")

local function ClipRect(pnl)
    local l, t = pnl:LocalToScreen(0, 0)
    local r, b = pnl:LocalToScreen(pnl:GetWide(), pnl:GetTall())
    local p = pnl:GetParent()

    while IsValid(p) do
        local x1, y1 = p:LocalToScreen(0, 0)
        local x2, y2 = p:LocalToScreen(p:GetWide(), p:GetTall())
        l, t = math.max(l, x1), math.max(t, y1)
        r, b = math.min(r, x2), math.min(b, y2)
        p = p:GetParent()
    end

    return l, t, r, b
end

local function RevealLine(fx, h)
    return math.floor(math.Clamp((SysTime() - fx.start) / fx.dur, 0, 1) * (h + 46))
end

local function KitDraw(mp)
    if mp._kitDraw then return end
    mp._kitDraw = true

    local pre, post = mp.PreDrawModel, mp.PostDrawModel

    mp.PreDrawModel = function(pnl, e)
        local col = pnl.colColor
        local a = surface.GetAlphaMultiplier() * ((col and col.a or 255) / 255)
        if pnl.FadeAt then
            local t = math.Clamp((SysTime() - pnl.FadeAt) / 0.45, 0, 1)
            local k = 1 - (1 - t) ^ 3
            a = a * k
            pnl._basePos = pnl._basePos or e:GetPos()
            e:SetPos(pnl._basePos - Vector(0, 0, 10 * (1 - k)))
            if t >= 1 then
                pnl.FadeAt = nil
                pnl._basePos = nil
            end
        end
        if a <= 0.01 then return false end

        local fx = pnl._fx
        if fx and fx.reveal and SysTime() - fx.start < fx.dur then
            local _, sy = pnl:LocalToScreen(0, 0)
            local on, l, t, r, b

            if surface.GetScissorRect then
                on, l, t, r, b = surface.GetScissorRect()
            end

            if not on then
                l, t, r, b = ClipRect(pnl)
            end

            render.SetScissorRect(l, t, r, math.max(t, math.min(b, sy + RevealLine(fx, pnl:GetTall()))), true)
            pnl.RevealClip = true
        end

        if a < 0.995 then
            render.SetBlend(1)
            render.OverrideColorWriteEnable(true, false)
            e:DrawModel()
            render.OverrideColorWriteEnable(false, false)
        end
        render.SetBlend(a)

        if pre then return pre(pnl, e) end
    end

    mp.PostDrawModel = function(pnl, e)
        if post then post(pnl, e) end
        render.SetBlend(1)

        if pnl.RevealClip then
            pnl.RevealClip = nil
            render.SetScissorRect(0, 0, 0, 0, false)
        end
    end
end

function JobCreator:AttachModelFX(mp, col, cfg)
    cfg = cfg or {}
    mp._fx = {
        start = SysTime(),
        dur = cfg.dur or (cfg.reveal and 1.8 or 0.9),
        reveal = cfg.reveal or false,
        cover = cfg.coverColor,
        parts = {},
        nextAmbient = 0,
        ambientMax = cfg.ambientMax or 12,
        col = col or XeninUI.Theme.Primary,
    }
    KitDraw(mp)
    if mp._fxWrapped then return end
    mp._fxWrapped = true

    mp.PaintOver = function(pnl, w, h)
        local fx = pnl._fx
        if not fx then return end

        local now = SysTime()
        local dt = math.min(now - (fx.lastFrame or now), 0.05)
        fx.lastFrame = now
        local t = math.Clamp((now - fx.start) / fx.dur, 0, 1)
        local c = fx.col

        if fx.reveal and t < 1 then
            local lineY = RevealLine(fx, h)

            if lineY < h and fx.cover then
                surface.SetDrawColor(fx.cover.r, fx.cover.g, fx.cover.b, 255)
                surface.DrawRect(0, lineY, w, h - lineY)
            end

            surface.SetDrawColor(c.r, c.g, c.b, 70)
            surface.SetMaterial(JobCreator.GradDown)
            surface.DrawTexturedRectRotated(w / 2, lineY - 12, w - 8, 24, 180)
            surface.SetDrawColor(c.r, c.g, c.b, 45)
            surface.DrawTexturedRect(4, lineY, w - 8, 18)
            surface.SetDrawColor(255, 255, 255, 150)
            surface.DrawRect(4, lineY - 1, w - 8, 2)

            if lineY < h and #fx.parts < 40 and math.random() < math.min(dt * 18, 1) then
                fx.parts[#fx.parts + 1] = {
                    x = math.Rand(w * 0.1, w * 0.9),
                    y = lineY,
                    vx = math.Rand(-10, 10),
                    vy = math.Rand(-70, -25),
                    size = math.Rand(3, 7),
                    life = 1,
                    decay = math.Rand(1.4, 2.6),
                }
            end
        elseif now > fx.nextAmbient and #fx.parts < fx.ambientMax then
            fx.nextAmbient = now + math.Rand(0.3, 0.7)
            fx.parts[#fx.parts + 1] = {
                x = math.Rand(w * 0.16, w * 0.84),
                y = math.Rand(h * 0.5, h * 0.92),
                vx = math.Rand(-4, 4),
                vy = math.Rand(-16, -8),
                size = math.Rand(2, 5),
                life = 1,
                decay = math.Rand(0.2, 0.4),
            }
        end

        surface.SetMaterial(matGlow)
        for i = #fx.parts, 1, -1 do
            local p = fx.parts[i]
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.life = p.life - p.decay * dt
            if p.life <= 0 then
                table.remove(fx.parts, i)
            else
                local a = p.life > 1 and 1 or p.life
                local sz = p.size * (0.7 + a * 0.9) * 2
                surface.SetDrawColor(c.r, c.g, c.b, 140 * a)
                surface.DrawTexturedRect(p.x - sz / 2, p.y - sz / 2, sz, sz)
            end
        end
    end
end

function JobCreator:FitText(text, font, maxW)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end
    local out = text
    while #out > 1 do
        out = string.sub(out, 1, #out - 1)
        if surface.GetTextSize(out .. "...") <= maxW then break end
    end
    return out .. "..."
end

function JobCreator:DrawTypeChip(jobType, x, y, h)
    local police = jobType == "police"
    local col = police and XeninUI.Theme.Blue or XeninUI.Theme.Green
    local label = police and "POLICE" or "CIVILIAN"
    surface.SetFont("JobCreator:14B")
    local tw = surface.GetTextSize(label)
    local w = h + tw + math.floor(h * 0.45)
    local r = math.floor(h / 2)

    XeninUI:DrawRoundedBox(r, x, y, w, h, chipBg)
    XeninUI:DrawRoundedBox(r, x, y, w, h, ColorAlpha(col, 30))

    JobCreator:DrawTypeIcon(jobType, x + h * 0.55, y + h / 2 + 1, h * 0.6, col)
    draw.SimpleText(label, "JobCreator:14B", x + h * 0.55 + h * 0.45, y + h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    return w
end

function JobCreator:FindJobModel(patterns, fallback)
    for _, pat in ipairs(patterns) do
        for _, job in ipairs(RPExtraTeams or {}) do
            local name = string.lower(job.name or "")
            if string.find(name, pat, 1, true) then
                local m = istable(job.model) and job.model[1] or job.model
                if isstring(m) and m ~= "" and file.Exists(m, "GAME") then
                    return m
                end
            end
        end
    end
    return fallback
end

function JobCreator:PlayerPreview(parent, mdl, opts)
    opts = opts or {}
    local mp = parent:Add("DModelPanel")
    mp:SetMouseInputEnabled(false)
    mp:SetModel(mdl)
    mp:SetAnimSpeed(1)
    mp._baseFov = opts.fov or 30
    mp._zoomFov = opts.zoomFov or opts.fov or 30
    mp._zoom = 0
    mp._headYaw = 0
    mp._headPitch = 0
    mp._swayPhase = math.Rand(0, 6.28)
    mp._eyeVec = Vector(0, 0, 0)
    mp:SetFOV(mp._baseFov)

    local ent = mp.Entity
    if not IsValid(ent) then return mp end

    local mn, mx = ent:GetRenderBounds()
    local size = 0
    size = math.max(size, math.abs(mn.x) + math.abs(mx.x))
    size = math.max(size, math.abs(mn.y) + math.abs(mx.y))
    size = math.max(size, math.abs(mn.z) + math.abs(mx.z))
    local baseDist = size * (opts.dist or 2.05)
    local camZ = size * 0.62 + (opts.camUp or 0)
    mp:SetCamPos(Vector(baseDist, 0, camZ))
    mp:SetLookAt(Vector(0, 0, (mn.z + mx.z) * 0.5 + (opts.lookUp or 0)))
    ent:SetAngles(Angle(0, opts.yaw or 0, 0))

    mp.PerformLayout = function(pnl)
        local w, h = pnl:GetSize()
        if w <= 0 or h <= 0 then return end
        local aspect = math.Clamp(w / h, 0.42, 1)
        local factor = aspect < 1 and (aspect * 1.12) or 1
        pnl:SetCamPos(Vector(baseDist * math.min(factor, 1), 0, camZ))
    end

    local landedSeq
    for _, seqName in ipairs(opts.sequences or { "idle_all_01" }) do
        local seq = ent:LookupSequence(seqName)
        if seq and seq > 0 then
            ent:SetSequence(seq)
            landedSeq = seqName
            break
        end
    end
    ent:SetCycle(math.Rand(0, 1))

    if opts.weapon and opts.weaponSeqs and not opts.weaponSeqs[landedSeq or ""] then
        opts.weapon = nil
    end

    if opts.weapon then
        local wep = ClientsideModel(opts.weapon)
        if IsValid(wep) then
            wep:SetOwner(ent)
            local att = ent:LookupAttachment("anim_attachment_RH")
            local attData = att and att > 0 and ent:GetAttachment(att) or nil
            wep:SetPos(attData and attData.Pos or ent:GetPos())
            wep:SetSolid(SOLID_NONE)
            wep:SetParent(ent)
            wep:SetNoDraw(true)
            wep:SetIK(false)
            wep:AddEffects(EF_BONEMERGE)
            ent.Wep = wep
        end
    end

    if opts.onEnt then opts.onEnt(ent) end

    mp.OnRemove = function(pnl)
        local e = pnl.Entity
        if not IsValid(e) then return end
        if IsValid(e.Wep) then
            e.Wep:Remove()
        end
        e:Remove()
    end
    mp.PostDrawModel = function(pnl, e)
        if IsValid(e.Wep) then
            e.Wep:DrawModel()
        end
    end

    KitDraw(mp)

    if opts.fx then
        JobCreator:AttachModelFX(mp, opts.fxColor, { dur = opts.fxDur, ambientMax = opts.fxAmbient, reveal = opts.fxReveal, coverColor = opts.fxCover })
    end

    local ppYaw = ent:LookupPoseParameter("head_yaw")
    local ppPitch = ent:LookupPoseParameter("head_pitch")
    local yawMin, yawMax = -45, 45
    local pitchMin, pitchMax = -25, 25
    if ppYaw >= 0 then yawMin, yawMax = ent:GetPoseParameterRange(ppYaw) end
    if ppPitch >= 0 then pitchMin, pitchMax = ent:GetPoseParameterRange(ppPitch) end
    local eyeZ = mx.z * 0.9

    mp.LayoutEntity = function(pnl, e)
        pnl:RunAnimation()

        local w, h = pnl:GetSize()
        local cx, cy = pnl:CursorPos()
        local targetYaw, targetPitch
        local inRange = w > 0 and h > 0 and cx > -w * 0.35 and cx < w * 1.35 and cy > -h * 0.35 and cy < h * 1.35
        if inRange and (not opts.track or opts.track()) then
            targetYaw = math.Clamp((cx / w) * 2 - 1, -1.2, 1.2) * 38
            targetPitch = math.Clamp((cy / h) * 2 - 1, -1.2, 1.2) * 22
        else
            local t = CurTime() + pnl._swayPhase
            targetYaw = math.sin(t * 0.4) * 12
            targetPitch = math.sin(t * 0.27) * 5 + 2
        end

        local ft = math.min(FrameTime() * 7, 1)
        pnl._headYaw = Lerp(ft, pnl._headYaw, targetYaw)
        pnl._headPitch = Lerp(ft, pnl._headPitch, targetPitch)

        if ppYaw >= 0 then e:SetPoseParameter("head_yaw", math.Clamp(pnl._headYaw, yawMin, yawMax)) end
        if ppPitch >= 0 then e:SetPoseParameter("head_pitch", math.Clamp(pnl._headPitch, pitchMin, pitchMax)) end

        local worldYaw = math.rad((opts.yaw or 0) + pnl._headYaw)
        pnl._eyeVec:SetUnpacked(math.cos(worldYaw) * 64, math.sin(worldYaw) * 64, eyeZ - math.sin(math.rad(pnl._headPitch)) * 48)
        e:SetEyeTarget(pnl._eyeVec)
        e:InvalidateBoneCache()

        if pnl._zoomFov ~= pnl._baseFov then
            local zt = (opts.zoomWhen and opts.zoomWhen()) and 1 or 0
            pnl._zoom = Lerp(math.min(FrameTime() * 6, 1), pnl._zoom, zt)
            pnl:SetFOV(Lerp(pnl._zoom, pnl._baseFov, pnl._zoomFov))
        end
    end

    return mp
end

function JobCreator:SectionLabel(parent, text, accentColor, margins)
    local sh = ScrH()
    local lbl = parent:Add("Panel")
    lbl:Dock(TOP)
    lbl:SetTall(math.Round(sh * 0.028))
    local m = margins or {}
    lbl:DockMargin(m.left or 0, m.top or 0, m.right or 0, m.bottom or math.Round(sh * 0.005))
    local col = accentColor or XeninUI.Theme.Primary
    local accent = math.Round(sh * 0.005)
    lbl.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(38, 38, 42))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(col, 10))
        draw.RoundedBoxEx(4, 0, 0, accent, h, col, true, false, true, false)
        surface.SetMaterial(JobCreator.GradLeft)
        surface.SetDrawColor(ColorAlpha(col, 15))
        surface.DrawTexturedRect(accent, 0, w * 0.3, h)
        draw.SimpleText(string.upper(text), "JobCreator:16", accent + math.Round(sh * 0.012), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    return lbl
end

function JobCreator:ItemRow(parent, accentColor, tall)
    local row = parent:Add("DPanel")
    row:Dock(TOP)
    row:SetTall(tall or 52)
    row:DockMargin(0, 0, 0, 4)
    local col = accentColor or XeninUI.Theme.Primary
    row.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 38))
        draw.RoundedBoxEx(2, 0, 4, 4, h - 8, col, true, false, true, false)
        surface.SetMaterial(JobCreator.GradLeft)
        surface.SetDrawColor(ColorAlpha(col, 25))
        surface.DrawTexturedRect(0, 0, w * 0.7, h)
    end
    return row
end

function JobCreator:InfoPanel(parent, accentColor, tall)
    local panel = parent:Add("Panel")
    panel:Dock(TOP)
    panel:SetTall(tall or 30)
    local col = accentColor or XeninUI.Theme.Orange
    panel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 38))
        draw.RoundedBoxEx(2, 0, 0, 4, h, col, true, false, true, false)
        surface.SetMaterial(JobCreator.GradLeft)
        surface.SetDrawColor(ColorAlpha(col, 25))
        surface.DrawTexturedRect(4, 0, w * 0.5, h)
    end
    return panel
end

JobCreator.Celebrate = nil

JobCreator.UI = JobCreator.UI or {}
local UI = JobCreator.UI

UI.Version = 2026101102

function UI.K()
    return math.Clamp(ScrH() / 1080, 0.8, math.max(1, ScrW() / 1920))
end

function UI.S(v)
    return math.Round(v * UI.K())
end

function UI.Font(n)
    return "JobCreator:" .. math.Clamp(math.Round(n * UI.K()), 12, 100)
end

local S = UI.S
local Font = UI.Font

UI.C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Raised = Color(60, 60, 60),
    Stage = Color(24, 24, 24),
    Floor = Color(36, 36, 36),
    Contact = Color(0, 0, 0, 70),
    Ink = Color(21, 21, 21),
    Accent = Color(158, 53, 210),
    Green = Color(46, 204, 113),
    Red = Color(230, 58, 64),
    Credits = XeninUI.Theme.Orange,
    Civilian = XeninUI.Theme.Green,
    Police = XeninUI.Theme.Blue,
}
local C = UI.C

UI.Kinds = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), C.Ink },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), C.Body },
    raised = { Color(60, 60, 60), Color(68, 68, 68), C.Body },
    danger = { Color(230, 58, 64), Color(242, 78, 84), C.Text },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), C.Faint },
}

local STAGE_FLOOR = 0.86
local STAGE_HEAD = 0.1
local POPUP_TITLE = 40

local matTick = Material("xenin/tick.png", "smooth")
local lightAmbient = Color(70, 70, 70)
local lightTop = Color(215, 215, 215)
local lightFront = Color(170, 170, 170)
local lightRight = Color(90, 90, 90)
local lightLeft = Color(40, 40, 40)

local policeNames = {
    weapon_cuff_police = "Handcuffs",
    arrest_stick = "Arrest stick",
    unarrest_stick = "Unarrest stick",
    weaponchecker = "Weapon checker",
    weapon_seize = "Seizure tool",
    stungun = "Taser",
}

local function Attach(pnl, parent)
    if not IsValid(parent) then return pnl end

    if parent.AddItem and parent.GetCanvas then
        parent:AddItem(pnl)
    else
        pnl:SetParent(parent)
    end

    return pnl
end

local function Luma(col)
    return 0.299 * (col.r or 0) + 0.587 * (col.g or 0) + 0.114 * (col.b or 0)
end

local function MixColor(a, b, t)
    if t <= 0 then return a end
    if t >= 1 then return b end

    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b), Lerp(t, a.a or 255, b.a or 255))
end

local function Flag(v)
    if isfunction(v) then v = v() end

    return v and true or false
end

local function Light(mp)
    mp:SetAmbientLight(lightAmbient)
    mp:SetDirectionalLight(BOX_TOP, lightTop)
    mp:SetDirectionalLight(BOX_FRONT, lightFront)
    mp:SetDirectionalLight(BOX_RIGHT, lightRight)
    mp:SetDirectionalLight(BOX_LEFT, lightLeft)
end

function UI.TextW(text, font)
    surface.SetFont(font)

    return surface.GetTextSize(tostring(text or ""))
end

local fitCache, fitCount = {}, 0

function UI.Fit(text, font, maxW)
    text = tostring(text or "")
    maxW = math.floor(maxW or 0)

    local key = font .. "\n" .. maxW .. "\n" .. text
    local hit = fitCache[key]
    if hit then return hit end

    surface.SetFont(font)
    local out = text

    if surface.GetTextSize(text) > maxW then
        out = "..."
        local n = #text

        while n > 1 do
            n = n - 1
            local b = string.byte(text, n + 1)

            if b < 128 or b >= 192 then
                local cut = string.TrimRight(string.sub(text, 1, n)) .. "..."
                if surface.GetTextSize(cut) <= maxW then
                    out = cut
                    break
                end
            end
        end
    end

    if fitCount >= 1024 then
        fitCache, fitCount = {}, 0
    end
    fitCache[key] = out
    fitCount = fitCount + 1

    return out
end

local function Chars(s)
    local out, i, n = {}, 1, #s

    while i <= n do
        local b = string.byte(s, i)
        local len = b >= 240 and 4 or b >= 224 and 3 or b >= 192 and 2 or 1
        out[#out + 1] = string.sub(s, i, i + len - 1)
        i = i + len
    end

    return out
end

function UI.Wrap(text, font, maxW)
    surface.SetFont(font)
    text = string.gsub(tostring(text or ""), "%s", " ")

    local lines, cur = {}, ""

    for _, word in ipairs(string.Explode(" ", text)) do
        if word ~= "" then
            local try = cur == "" and word or (cur .. " " .. word)

            if surface.GetTextSize(try) <= maxW then
                cur = try
            else
                if cur ~= "" then lines[#lines + 1] = cur end
                cur = word

                if surface.GetTextSize(word) > maxW then
                    local piece = ""

                    for _, ch in ipairs(Chars(word)) do
                        if piece ~= "" and surface.GetTextSize(piece .. ch) > maxW then
                            lines[#lines + 1] = piece
                            piece = ch
                        else
                            piece = piece .. ch
                        end
                    end

                    cur = piece
                end
            end
        end
    end

    if cur ~= "" then lines[#lines + 1] = cur end

    return lines
end

local numAdv, numRuns, numRunCount = {}, {}, 0

local function Runs(text)
    local runs = numRuns[text]
    if runs then return runs end

    runs = {}
    local i, n = 1, #text

    while i <= n do
        local b = string.byte(text, i)
        local digit = b >= 48 and b <= 57
        local j = i

        while j < n do
            local nb = string.byte(text, j + 1)
            if (nb >= 48 and nb <= 57) ~= digit then break end
            j = j + 1
        end

        runs[#runs + 1] = { string.sub(text, i, j), digit }
        i = j + 1
    end

    if numRunCount >= 256 then
        numRuns, numRunCount = {}, 0
    end
    numRuns[text] = runs
    numRunCount = numRunCount + 1

    return runs
end

local function Advance(font)
    local adv = numAdv[font]

    if not adv then
        surface.SetFont(font)
        adv = surface.GetTextSize("0")
        numAdv[font] = adv
    end

    return adv
end

function UI.NumWidth(text, font)
    text = tostring(text or "")
    local adv = Advance(font)
    surface.SetFont(font)

    local total = 0
    for _, run in ipairs(Runs(text)) do
        total = total + (run[2] and #run[1] * adv or surface.GetTextSize(run[1]))
    end

    return total
end

function UI.Num(text, font, x, y, col, ax, ay)
    text = tostring(text or "")
    local total = UI.NumWidth(text, font)
    local adv = Advance(font)

    local sx = x
    if ax == TEXT_ALIGN_RIGHT then
        sx = x - total
    elseif ax == TEXT_ALIGN_CENTER then
        sx = x - total / 2
    end

    ay = ay or TEXT_ALIGN_TOP

    for _, run in ipairs(Runs(text)) do
        local str, digit = run[1], run[2]

        if digit then
            for i = 1, #str do
                draw.SimpleText(string.sub(str, i, i), font, sx + adv / 2, y, col, TEXT_ALIGN_CENTER, ay)
                sx = sx + adv
            end
        else
            local w = draw.SimpleText(str, font, sx, y, col, TEXT_ALIGN_LEFT, ay)
            sx = sx + w
        end
    end

    return total
end

function UI.Tooltip(pnl, text)
    if not IsValid(pnl) then return end

    if MutinyHUD and MutinyHUD.Tooltip then
        MutinyHUD.Tooltip(pnl, text)
    else
        pnl:SetTooltip(text)
    end
end

function UI.EaseOut(t)
    t = 1 - math.Clamp(t, 0, 1)

    return 1 - t * t * t
end

function UI.EaseBack(t)
    t = math.Clamp(t, 0, 1) - 1

    return 1 + 2.70158 * t * t * t + 1.70158 * t * t
end

function UI.Credits()
    local ply = LocalPlayer()
    if not IsValid(ply) then return 0 end

    return JobCreator:GetCredits(ply)
end

function UI.Money(n)
    return DarkRP.formatMoney(math.floor(tonumber(n) or 0))
end

function UI.Hover(pnl, on, speed)
    pnl.HoverAmt = Lerp(math.min(FrameTime() * (speed or 12), 1), pnl.HoverAmt or 0, on and 1 or 0)

    return pnl.HoverAmt
end

function UI.Press(pnl)
    local target = (pnl:IsHovered() and input.IsMouseDown(MOUSE_LEFT)) and 1 or 0
    pnl.PressAmt = target == 1 and 1 or Lerp(math.min(FrameTime() * 12, 1), pnl.PressAmt or 0, 0)

    return math.Round(pnl.PressAmt)
end

function UI.PaintCard(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
end

function UI.PaintWell(x, y, w, h, r)
    draw.RoundedBox(r or S(6), x, y, w, h, XeninUI.Theme.Background)
end

function UI.PaintRow(pnl, w, h, sel, hoverable)
    draw.RoundedBox(S(6), 0, 0, w, h, sel and C.RowSel or C.Row)

    if hoverable == false or sel then return end

    local a = UI.Hover(pnl, pnl:IsHovered() or (IsValid(pnl.HoverChild) and pnl.HoverChild:IsHovered()))
    if a > 0.01 then
        draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
    end
end

function UI.HoverOverlay(pnl, w, h, r)
    local a = UI.Hover(pnl, pnl:IsHovered())
    if a > 0.01 then
        draw.RoundedBox(r or S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
    end
end

function UI.Kick(text, x, y, ax, ay, col)
    draw.SimpleText(string.upper(tostring(text or "")), Font(14), x, y, col or C.Muted, ax or TEXT_ALIGN_LEFT, ay or TEXT_ALIGN_TOP)
end

function UI.PillWidth(text, font)
    surface.SetFont(font or Font(13))

    return surface.GetTextSize(tostring(text or "")) + S(16)
end

function UI.Pill(x, y, text, col, filled, h, font)
    h = h or S(20)
    font = font or Font(13)
    text = tostring(text or "")
    local w = UI.PillWidth(text, font)

    if filled then
        local fill = col or C.Accent
        draw.RoundedBox(h / 2, x, y, w, h, fill)
        draw.SimpleText(text, font, x + w / 2, y + h / 2, Luma(fill) > 130 and C.Ink or C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.RoundedBox(h / 2, x, y, w, h, XeninUI.Theme.Background)
        draw.SimpleText(text, font, x + w / 2, y + h / 2, col or C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    return w
end

function UI.TypePill(x, y, jobType, h)
    local police = jobType == "police"

    return UI.Pill(x, y, police and "Police" or "Civilian", police and C.Police or C.Civilian, false, h)
end

function UI.Readable(col)
    if not istable(col) or col.r == nil then return C.Text end
    if Luma(col) < 70 then return C.Text end

    return col
end

local unitCircles, scratchVerts = {}, {}

function UI.Ellipse(cx, cy, rx, ry, verts, col)
    verts = verts or 32
    local unit = unitCircles[verts]

    if not unit then
        unit = {}
        for i = 0, verts - 1 do
            local a = (i / verts) * math.pi * 2
            unit[i + 1] = { math.cos(a), math.sin(a) }
        end
        unitCircles[verts] = unit
    end

    local scratch = scratchVerts[verts]

    if not scratch then
        scratch = {}
        for i = 1, verts do
            scratch[i] = { x = 0, y = 0, u = 0, v = 0 }
        end
        scratchVerts[verts] = scratch
    end

    for i = 1, verts do
        local u = unit[i]
        local v = scratch[i]
        v.x = cx + u[1] * rx
        v.y = cy + u[2] * ry
    end

    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawPoly(scratch)
end

function UI.PaintStage(w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)
end

local pressCol = Color(0, 0, 0, 0)

local function StopColorAnims(pnl)
    for k, anim in pairs(pnl.m_AnimList or {}) do
        if anim.Color then pnl.m_AnimList[k] = nil end
    end
end

function UI.Button(parent, label, kind, onClick)
    local btn = Attach(vgui.Create("XeninUI.ButtonV2"), parent)
    btn:SetText("")
    btn.Label = label

    btn.SetKind = function(s, k)
        local def = UI.Kinds[k] or UI.Kinds.secondary
        local from = s.Kind ~= nil and s._cSolidColor or nil
        s.Kind = k
        StopColorAnims(s)
        s:SetSolidColor(def[1])
        s:SetHoverColor(def[2])
        s:SetTextColor(def[3])
        s.TextCol = def[3]

        local target = (k ~= "disabled" and s:IsHovered()) and def[2] or def[1]
        if from and s.LerpColor and s:IsVisible() then
            s._cSolidColor = from
            s:LerpColor("_cSolidColor", target, 0.16)
        else
            s._cSolidColor = target
        end

        s:SetCursor(k == "disabled" and "arrow" or "hand")
    end

    btn.SetLabel = function(s, text)
        s.Label = text
    end

    btn:SetKind(kind or "secondary")
    btn:SetRoundness(S(6))

    btn.PaintOver = function(s, w, h)
        local down = s.Kind ~= "disabled" and s:IsDown()
        local p = Lerp(math.min(FrameTime() * 20, 1), s.PressAmt or 0, down and 1 or 0)
        if p < 0.01 then p = 0 end
        s.PressAmt = p

        if p > 0 then
            pressCol.a = 50 * p
            draw.RoundedBox(S(6), 0, 0, w, h, pressCol)
        end

        local text = s.Label
        if isfunction(text) then text = text() end
        text = tostring(text or "")
        if text == "" then return end

        local font = h < S(34) and Font(14) or Font(16)
        draw.SimpleText(UI.Fit(text, font, w - S(12)), font, w / 2, h / 2 + math.Round(p), s.TextCol or C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    btn.FitWidth = function(s, pad)
        local text = s.Label
        if isfunction(text) then text = text() end
        s:SetWide(UI.TextW(text, Font(16)) + (pad or S(36)))

        return s
    end

    return btn
end

function UI.Card(parent, pad)
    local card = Attach(vgui.Create("Panel"), parent)
    pad = pad or S(12)
    card:DockPadding(pad, pad, pad, pad)
    card.Paint = function(s, w, h)
        UI.PaintCard(w, h)
    end

    return card
end

function UI.Scroll(parent)
    local scroll = Attach(vgui.Create("XeninUI.ScrollPanel"), parent)
    scroll:Dock(FILL)

    local bar = scroll.VBar
    local gap, barW = S(6), S(10)
    bar:SetWide(gap + barW)
    bar.Paint = function(s, w, h)
        draw.RoundedBox(barW / 2, gap, 0, barW, h, XeninUI.Theme.Background)
    end
    bar.btnGrip.Paint = function(s, w, h)
        draw.RoundedBox(barW / 2, gap, 0, barW, h, (s:IsHovered() or bar.Dragging) and C.Raised or C.Row)
    end

    return scroll
end

function UI.Section(parent, text, right, first)
    local pnl = Attach(vgui.Create("Panel"), parent)
    pnl:Dock(TOP)
    pnl:SetTall(S(22))
    pnl:DockMargin(0, first and 0 or S(10), 0, S(4))
    pnl.Paint = function(s, w, h)
        local t = text
        if isfunction(t) then t = t() end
        t = tostring(t or "")
        UI.Kick(t, S(2), h / 2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local r, rc
        if isfunction(right) then
            r, rc = right()
        else
            r = right
        end
        if r == nil or r == "" then return end

        local font = Font(14)
        local room = w - UI.TextW(string.upper(t), font) - S(16)
        draw.SimpleText(UI.Fit(tostring(r), font, math.max(S(20), room)), font, w - S(2), h / 2, rc or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    return pnl
end

function UI.Line(parent, label, value, col)
    local row = Attach(vgui.Create("Panel"), parent)
    row:Dock(TOP)
    row:SetTall(S(26))
    row.Paint = function(s, w, h)
        local font = Font(14)

        local v, vc = value, nil
        if isfunction(v) then v, vc = v() end
        v = v == nil and "" or tostring(v)

        local vw = 0
        if v ~= "" then
            local vt = UI.Fit(v, font, w * 0.6)
            vw = UI.TextW(vt, font)
            local c = vc or col
            if isfunction(c) then c = c() end
            draw.SimpleText(vt, font, w - S(2), h / 2, c or C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local l = label
        if isfunction(l) then l = l() end
        draw.SimpleText(UI.Fit(tostring(l or ""), font, math.max(S(20), w - vw - S(16))), font, S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

local function StyleEntry(entry, font)
    entry:SetFont(font)
    entry.backColor = XeninUI.Theme.Background
    entry:SetBackgroundColor(XeninUI.Theme.Background)
    entry:SetRounded(S(6))
    entry:SetTextColor(C.Body)

    local inner = entry.textentry
    inner.Paint = function(pnl, w, h)
        pnl:DrawTextEntryText(C.Body, C.Raised, C.Body)

        if #pnl:GetText() == 0 then
            draw.SimpleText(entry:GetPlaceholder() or "", pnl:GetFont(), 3, pnl:IsMultiline() and 8 or h / 2, entry:GetPlaceholderColor(), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    return inner
end

function UI.Entry(parent, placeholder, onChange, onEnter, maxLen)
    local entry = Attach(vgui.Create("XeninUI.TextEntry"), parent)
    entry:Dock(TOP)
    entry:SetTall(S(40))
    entry:SetPlaceholder(placeholder or "")

    local inner = StyleEntry(entry, Font(15))
    inner:DockMargin(S(10), S(4), S(10), S(4))

    if onChange then
        inner:SetUpdateOnType(true)
        inner.OnValueChange = function()
            onChange(entry:GetText() or "")
        end
    end

    if onEnter then
        inner.OnEnter = function()
            onEnter(entry:GetText() or "")
        end
    end

    if maxLen then
        local baseAllow = inner.AllowInput
        inner.AllowInput = function(s, char)
            if baseAllow and baseAllow(s, char) then return true end
            if string.len(s:GetText() or "") + string.len(char or "") > maxLen then return true end

            return false
        end
    end

    return entry
end

function UI.Slider(parent, min, max, value, onChange)
    min = tonumber(min) or 0
    max = math.max(tonumber(max) or 0, min)

    local pad = Attach(vgui.Create("XeninUI.SliderPad"), parent)
    pad:Dock(TOP)
    pad:SetTall(S(34))
    pad:SetMin(min)
    pad:SetMax(max)
    pad:SetRounding(0)

    local knob = S(8)
    local slider = pad.Slider
    local grip = slider.grip
    local box = pad.Textentry

    slider:DockMargin(0, 0, S(12), 0)
    slider:SetCursor("hand")

    grip:SetMouseInputEnabled(false)
    grip.startSize = knob
    grip.size = knob
    grip.outlineSize = knob
    grip:SetWide(knob * 2)
    grip.Paint = function(s, w, h)
        draw.RoundedBox(knob, 0, math.floor(h / 2 - knob), knob * 2, knob * 2, C.Text)
    end

    local function Fraction(v)
        if max <= min then return 0 end

        return (v - min) / (max - min)
    end

    local function Apply(v, fromText)
        v = math.Clamp(math.Round(tonumber(v) or min), min, max)
        slider.fraction = Fraction(v)
        slider:InvalidateLayout()
        if not fromText then box:SetText(tostring(v)) end
        if v == pad.Value then return end

        pad.Value = v
        if onChange then onChange(v) end
    end

    local function FromCursor()
        local x = slider:CursorPos()
        local track = math.max(1, slider:GetWide() - knob * 2)
        Apply(min + (max - min) * math.Clamp((x - knob) / track, 0, 1))
    end

    slider.Paint = function(s, w, h)
        local th = S(6)
        local y = math.floor((h - th) / 2)
        draw.RoundedBox(th / 2, 0, y, w, th, XeninUI.Theme.Background)

        if s.fraction > 0 then
            draw.RoundedBox(th / 2, 0, y, math.floor(knob + s.fraction * (w - knob * 2)), th, C.Accent)
        end
    end

    slider.PerformLayout = function(s, w, h)
        grip:SetSize(knob * 2, h)
        grip:SetPos(math.floor(s.fraction * math.max(0, w - knob * 2)), 0)
    end

    slider.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end
        s.Dragging = true
        s:MouseCapture(true)
        FromCursor()
    end

    slider.OnMouseReleased = function(s)
        s.Dragging = false
        s:MouseCapture(false)
    end

    slider.OnCursorMoved = function(s)
        if s.Dragging then FromCursor() end
    end

    box:SetWide(S(64))
    local inner = StyleEntry(box, Font(15))
    inner:DockMargin(S(8), S(4), S(8), S(4))

    inner.OnValueChange = function(s, text)
        local n = tonumber(text)
        if n then Apply(n, true) end
    end

    local baseLose = inner.OnLoseFocus
    inner.OnLoseFocus = function(s)
        s:SetText(tostring(pad.Value or min))
        if baseLose then baseLose(s) end
    end

    inner.OnEnter = function(s)
        s:SetText(tostring(pad.Value or min))
    end

    pad.SetValue = function(s, v)
        v = math.Clamp(math.Round(tonumber(v) or min), min, max)
        s.Value = v
        slider.fraction = Fraction(v)
        box:SetText(tostring(v))
        slider:InvalidateLayout()
    end

    pad.GetValue = function(s)
        return s.Value
    end

    pad:SetValue(value)

    return pad
end

function UI.Header(parent, opts)
    opts = opts or {}

    local header = Attach(vgui.Create("Panel"), parent)
    header:Dock(TOP)
    header:SetTall(S(60))
    header:DockMargin(0, 0, 0, S(10))
    header:DockPadding(S(12), S(12), S(12), S(12))
    header.Title = opts.title
    header.Sub = opts.sub
    header.Dot = opts.dot

    if opts.onBack then
        header.Back = UI.Button(header, opts.back or "Back", "secondary", function()
            opts.onBack()
        end)
        header.Back:Dock(LEFT)
        header.Back:FitWidth()
    end

    header.AddButton = function(s, label, kind, onClick, wide)
        local btn = UI.Button(s, label, kind, onClick)
        btn:Dock(RIGHT)
        btn:DockMargin(S(8), 0, 0, 0)

        if wide then
            btn:SetWide(wide)
        else
            btn:FitWidth()
        end

        return btn
    end

    header.AddStat = function(s, label, value, col)
        local stat = vgui.Create("Panel", s)
        stat:Dock(RIGHT)
        stat:DockMargin(S(16), 0, 0, 0)
        stat:SetMouseInputEnabled(false)

        local function Value()
            local v = value
            if isfunction(v) then v = v() end

            return tostring(v == nil and "" or v)
        end

        stat.Think = function(p)
            local want = math.max(UI.TextW(string.upper(label), Font(14)), UI.NumWidth(Value(), Font(20)))
            if p:GetWide() ~= want then p:SetWide(want) end
        end

        stat.Paint = function(p, w, h)
            local c = col
            if isfunction(c) then c = c() end
            UI.Kick(label, w, -S(2), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            UI.Num(Value(), Font(20), w, h - S(1), c or C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        end

        stat:Think()

        return stat
    end

    header.Paint = function(s, w, h)
        UI.PaintCard(w, h)

        local left = S(12)
        if IsValid(s.Back) and s.Back:IsVisible() then
            left = s.Back:GetX() + s.Back:GetWide() + S(12)
        end

        local reserve = S(12)
        for _, child in ipairs(s:GetChildren()) do
            if child ~= s.Back and child:IsVisible() and child:GetDock() == RIGHT then
                reserve = math.max(reserve, w - child:GetX() + S(12))
            end
        end

        local title = s.Title
        if isfunction(title) then title = title() end
        title = tostring(title or "")

        local sub = s.Sub
        if isfunction(sub) then sub = sub() end
        local hasSub = sub ~= nil and sub ~= ""

        local tf, sf = Font(22), Font(14)
        local _, th = UI.TextW("A", tf)
        local ty = hasSub and S(8) or math.floor((h - th) / 2)

        local dot = s.Dot
        if isfunction(dot) then dot = dot() end
        if istable(dot) and dot.r then
            local d = S(10)
            draw.RoundedBox(d / 2, left, math.floor(ty + th / 2 - d / 2), d, d, dot)
            left = left + d + S(8)
        end

        local maxW = math.max(S(60), w - left - reserve)
        draw.SimpleText(UI.Fit(title, tf, maxW), tf, left, ty, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        if hasSub then
            draw.SimpleText(UI.Fit(tostring(sub), sf, maxW), sf, left, S(34), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    if opts.credits then
        local shown, frame

        header:AddStat("Credits", function()
            local target = UI.Credits()

            if frame ~= FrameNumber() then
                frame = FrameNumber()
                shown = shown and Lerp(math.min(FrameTime() * 8, 1), shown, target) or target
                if math.abs(shown - target) < 0.5 then shown = target end
            end

            return JobCreator:FormatCurrency(math.Round(shown or target))
        end, C.Credits)
    end

    return header
end

function UI.Steps(parent, items, getActive, canPick, onPick)
    local bar = Attach(vgui.Create("Panel"), parent)
    bar:Dock(TOP)
    bar:SetTall(S(32))
    bar.Buttons = {}

    for i, item in ipairs(items or {}) do
        local label = istable(item) and tostring(item.label or item[1] or "") or tostring(item)

        local btn = vgui.Create("DButton", bar)
        btn:SetText("")

        local function Pickable()
            if getActive() == i then return false end

            return canPick == nil or canPick(i) and true or false
        end

        btn.Label = label
        btn.Pickable = Pickable

        btn.Paint = function(s, w, h)
            local pick = Pickable()
            draw.RoundedBox(S(6), 0, 0, w, h, (pick or getActive() == i) and C.Row or XeninUI.Theme.Navbar)

            if pick then
                UI.HoverOverlay(s, w, h, S(6))
            end
        end

        btn.Think = function(s)
            s:SetCursor(Pickable() and "hand" or "arrow")
        end

        btn.DoClick = function()
            if not Pickable() then return end
            if onPick then onPick(i) end
        end

        bar.Buttons[i] = btn
    end

    bar.PaintOver = function(s, w, h)
        local active = s.Buttons[getActive()]
        if not IsValid(active) then return end

        local tx, tw = active:GetX(), active:GetWide()
        if not s.PillX then s.PillX, s.PillW = tx, tw end

        local k = math.min(FrameTime() * 14, 1)
        s.PillX = math.abs(s.PillX - tx) < 0.5 and tx or Lerp(k, s.PillX, tx)
        s.PillW = math.abs(s.PillW - tw) < 0.5 and tw or Lerp(k, s.PillW, tw)

        local px, pw = math.Round(s.PillX), math.Round(s.PillW)
        draw.RoundedBox(S(6), px, 0, pw, h, C.Accent)

        local font = Font(14)
        for _, btn in ipairs(s.Buttons) do
            local bx, bw = btn:GetX(), btn:GetWide()
            local cover = math.Clamp((math.min(px + pw, bx + bw) - math.max(px, bx)) / math.max(bw, 1), 0, 1)
            local base = btn.Pickable() and C.Body or C.Muted
            local col = MixColor(base, C.Text, cover)
            draw.SimpleText(UI.Fit(btn.Label, font, bw - S(12)), font, bx + bw / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    bar.PerformLayout = function(s, w, h)
        local n = #s.Buttons
        if n == 0 then return end

        local gap = S(6)
        local bw = (w - gap * (n - 1)) / n

        for i, btn in ipairs(s.Buttons) do
            local x0 = math.floor((i - 1) * (bw + gap))
            local x1 = math.floor((i - 1) * (bw + gap) + bw)
            btn:SetPos(x0, 0)
            btn:SetSize(x1 - x0, h)
        end
    end

    return bar
end

function UI.Grid(parent, minW, tileH)
    local grid = Attach(vgui.Create("Panel"), parent)
    grid:Dock(TOP)
    grid.MinW = minW or S(200)
    grid.TileH = tileH or S(56)

    grid.PerformLayout = function(s, w, h)
        local gap = S(8)
        local cols = math.max(1, math.floor((w + gap) / (s.MinW + gap)))
        local tw = math.floor((w - gap * (cols - 1)) / cols)
        local i = 0

        for _, child in ipairs(s:GetChildren()) do
            if child:IsVisible() then
                local col = i % cols
                local row = math.floor(i / cols)
                child:SetPos(col * (tw + gap), row * (s.TileH + gap))
                child:SetSize(tw, s.TileH)
                i = i + 1
            end
        end

        local rows = math.ceil(i / cols)
        local tall = rows > 0 and (rows * s.TileH + (rows - 1) * gap) or 0
        if h ~= tall then s:SetTall(tall) end
    end

    return grid
end

local function ItemIcon(parent, mdl)
    if not file.Exists(mdl, "GAME") then return end

    local mp = vgui.Create("DModelPanel", parent)
    mp:SetMouseInputEnabled(false)
    mp:SetModel(mdl)

    local ent = mp.Entity
    if not IsValid(ent) then
        mp:Remove()
        return
    end

    Light(mp)

    local mn, mx = ent:GetRenderBounds()
    local size = math.max(math.abs(mn.x) + math.abs(mx.x), math.abs(mn.y) + math.abs(mx.y), math.abs(mn.z) + math.abs(mx.z))
    if size <= 0 then size = 24 end

    mp:SetFOV(50)
    mp:SetCamPos(Vector(size, size, size))
    mp:SetLookAt((mn + mx) * 0.5)
    ent:SetAngles(Angle(-8, 45, 0))
    mp.LayoutEntity = function() end

    return mp
end

function UI.Tile(grid, opts)
    opts = opts or {}

    local tile = Attach(vgui.Create("DButton"), grid)
    tile:SetText("")
    tile:SetSize(S(200), S(56))
    tile.Opts = opts

    local hasModel = isstring(opts.model) and opts.model ~= ""

    tile.Paint = function(s, w, h)
        local sel, dis = Flag(opts.selected), Flag(opts.disabled)
        local now = RealTime()

        if s.WasSel ~= sel then
            if s.WasSel ~= nil then s.SelAt = now end
            s.WasSel = sel
        end

        local st = s.SelAt and math.Clamp((now - s.SelAt) / 0.24, 0, 1) or 1
        local amt = sel and UI.EaseOut(st) or (1 - UI.EaseOut(st))

        if amt >= 0.99 then
            draw.RoundedBox(S(6), 0, 0, w, h, C.RowSel)
        else
            draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
            if amt > 0.01 then
                draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(C.RowSel, 255 * amt))
            end
        end

        if opts.onClick and not dis then
            UI.HoverOverlay(s, w, h, S(6))
        end

        local flash = s.FlashAt and (1 - (now - s.FlashAt) / 0.3) or 0
        if flash > 0 then
            draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 18 * flash))
        end

        local x = S(12)
        if hasModel then
            local size = S(40)
            UI.PaintWell(S(8), math.floor((h - size) / 2), size, size)
            x = S(8) + size + S(12)
        end

        local right = w - S(12)
        if amt > 0.01 then
            local full = S(20)
            local scale = sel and UI.EaseBack(st) or amt
            local d = math.max(2, math.Round(full * scale))
            local cx, cy = w - S(12) - full / 2, math.floor(h / 2)
            draw.RoundedBox(d / 2, math.Round(cx - d / 2), math.Round(cy - d / 2), d, d, C.Accent)

            local t = math.Round(S(12) * math.min(scale, 1.1))
            if t > 3 then
                surface.SetDrawColor(255, 255, 255, 255 * math.min(1, amt * 1.5))
                surface.SetMaterial(matTick)
                surface.DrawTexturedRect(math.Round(cx - t / 2), math.Round(cy - t / 2), t, t)
            end

            right = w - S(12) - full - S(8)
        end

        local price = opts.priceText
        if isfunction(price) then price = price() end
        if price == nil and opts.price ~= nil then
            local n = tonumber(opts.price) or 0
            price = n > 0 and JobCreator:FormatCurrency(n) or "Free"
        end
        price = price == nil and "" or tostring(price)

        local want = dis and 1 or 0
        local da = Lerp(math.min(FrameTime() * 12, 1), s.DisAmt or want, want)
        if math.abs(da - want) < 0.01 then da = want end
        s.DisAmt = da

        local maxW = math.max(S(24), right - x)
        local nf = Font(15)
        local ny = price ~= "" and (h / 2 - S(9)) or h / 2
        draw.SimpleText(UI.Fit(opts.name or "", nf, maxW), nf, x, ny, MixColor(sel and C.Text or C.Body, C.Faint, da), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if price ~= "" then
            local pc = opts.priceCol
            if isfunction(pc) then pc = pc() end
            local pf = Font(13)
            draw.SimpleText(UI.Fit(price, pf, maxW), pf, x, h / 2 + S(9), MixColor(pc or C.Credits, C.Faint, da), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    tile.PerformLayout = function(s, w, h)
        if not IsValid(s.Icon) then return end

        local size = S(40)
        s.Icon:SetPos(S(8), math.floor((h - size) / 2))
        s.Icon:SetSize(size, size)
    end

    tile.Think = function(s)
        s:SetCursor((opts.onClick and not Flag(opts.disabled)) and "hand" or "arrow")

        if not hasModel then return end

        local now = RealTime()
        if now < (s.NextGate or 0) then return end
        s.NextGate = now + 0.15

        if s.View == nil then
            local p = s:GetParent()
            while IsValid(p) and not (p.GetCanvas and p.VBar) do
                p = p:GetParent()
            end
            s.View = IsValid(p) and p or false
        end

        local inside = s:IsVisible()
        if inside and s.View and IsValid(s.View) then
            local _, sy = s:LocalToScreen(0, 0)
            local _, vy = s.View:LocalToScreen(0, 0)
            local th = s:GetTall()
            inside = sy + th > vy - th and sy < vy + s.View:GetTall() + th
        end

        if inside and not IsValid(s.Icon) then
            s.Icon = ItemIcon(s, opts.model)

            if IsValid(s.Icon) then
                s:InvalidateLayout(true)
            else
                s.NextGate = now + 2
            end
        elseif not inside and IsValid(s.Icon) then
            s.Icon:Remove()
            s.Icon = nil
        end
    end

    tile.DoClick = function(s)
        if not opts.onClick then return end
        if not Flag(opts.disabled) then s.FlashAt = RealTime() end

        opts.onClick(s)
    end

    if IsValid(grid) then grid:InvalidateLayout() end

    return tile
end

local function FrameFigure(pnl)
    local ent = pnl.Entity
    if not IsValid(ent) then return end

    local w, h = pnl:GetSize()
    if w <= 0 or h <= 0 then return end

    local _, maxs = ent:GetRenderBounds()
    local top = maxs and maxs.z or 72
    if top < 24 or top > 160 then top = 72 end

    local fov = pnl._baseFov or pnl:GetFOV() or 30
    local tv = math.tan(math.rad(fov / 2)) * h / w
    local a = 2 * STAGE_FLOOR - 1
    local b = 1 - 2 * STAGE_HEAD
    local dist = top / ((a + b) * tv)
    local camZ = a * top / (a + b)

    pnl:SetCamPos(Vector(dist, 0, camZ))
    pnl:SetLookAt(Vector(0, 0, camZ))
end

function UI.Stage(parent)
    local stage = Attach(vgui.Create("Panel"), parent)
    stage:SetMouseInputEnabled(false)

    stage.DropModel = function(s)
        if IsValid(s.Model) then s.Model:Remove() end
        s.Model = nil
        s.WaitUntil = nil
        s.Failed = nil
        s.Busy = nil
        s.EmptyTitle = nil
        s.EmptySub = nil
    end

    stage.BuildModel = function(s)
        local opts = table.Copy(s.RawOpts or {})
        opts.fx = nil

        local mp = JobCreator:PlayerPreview(s, s.Path, opts)
        if not IsValid(mp) or not IsValid(mp.Entity) then
            if IsValid(mp) then mp:Remove() end
            s.Failed = true
            return
        end

        Light(mp)
        mp.PerformLayout = FrameFigure
        mp:MoveToBack()

        local raw = s.RawOpts or {}
        mp.FadeAt = SysTime()

        if tonumber(raw.ambient) then
            JobCreator:AttachModelFX(mp, raw.fxColor or C.Accent, { ambientMax = tonumber(raw.ambient) })
        end

        s.Model = mp
        s:InvalidateLayout()
    end

    stage.SetModel = function(s, path, opts)
        if path == "models/cs_fix.mdl" then path = nil end
        if path ~= nil and path == s.Path and opts == s.RawOpts and (IsValid(s.Model) or s.WaitUntil) then return end

        s:DropModel()
        s.Path = path
        s.RawOpts = opts

        if not isstring(path) or path == "" then
            s.Failed = true
            return
        end

        if file.Exists(path, "GAME") then
            s:BuildModel()
            return
        end

        s.WaitUntil = RealTime() + 30
        s.NextPoll = RealTime() + 0.5

        if istable(opts) and opts.workshop and JobCreator.MountWorkshopModel then
            JobCreator.MountWorkshopModel(opts.workshop)
        end
    end

    stage.SetEmpty = function(s, title, sub)
        s:DropModel()
        s.Path, s.RawOpts = nil, nil
        s.EmptyTitle, s.EmptySub = title, sub
    end

    stage.SetBusy = function(s, text)
        s:DropModel()
        s.Path, s.RawOpts = nil, nil
        s.Busy = text
    end

    stage.Think = function(s)
        if not s.WaitUntil then return end

        local now = RealTime()
        if now < (s.NextPoll or 0) then return end
        s.NextPoll = now + 0.5

        if file.Exists(s.Path, "GAME") then
            s.WaitUntil = nil
            s:BuildModel()
        elseif now >= s.WaitUntil then
            s.WaitUntil = nil
            s.Failed = true
        end
    end

    stage.PerformLayout = function(s, w, h)
        if not IsValid(s.Model) then return end

        s.Model:SetPos(0, 0)
        s.Model:SetSize(w, h)
        FrameFigure(s.Model)
    end

    stage.Paint = function(s, w, h)
        UI.PaintStage(w, h)
        if IsValid(s.Model) then return end

        local maxW = w - S(24)
        local cy = math.floor(h * 0.45)
        local tf, sf = Font(16), Font(14)

        if s.Busy or s.WaitUntil then
            local size = S(30)
            XeninUI:DrawLoadingCircle(w / 2, cy - S(30), size, C.Accent)
            draw.SimpleText(UI.Fit(s.Busy and tostring(s.Busy) or "Preview downloading", tf, maxW), tf, w / 2, cy + S(4), s.Busy and C.Muted or C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        elseif s.Failed then
            draw.SimpleText(UI.Fit("No preview", tf, maxW), tf, w / 2, cy, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        elseif s.EmptyTitle then
            local sub = s.EmptySub

            if sub and sub ~= "" then
                draw.SimpleText(UI.Fit(tostring(s.EmptyTitle), tf, maxW), tf, w / 2, cy - S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(UI.Fit(tostring(sub), sf, maxW), sf, w / 2, cy + S(12), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.SimpleText(UI.Fit(tostring(s.EmptyTitle), tf, maxW), tf, w / 2, cy, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end
    end

    return stage
end

function UI.Empty(parent, title, sub, tall)
    local scroll = IsValid(parent) and parent.AddItem and parent.GetCanvas
    local pnl = Attach(vgui.Create("Panel"), parent)

    if scroll then
        pnl:Dock(TOP)
        pnl:SetTall(tall or S(140))
    else
        pnl:Dock(tall and TOP or FILL)
        if tall then pnl:SetTall(tall) end
    end

    pnl.Paint = function(s, w, h)
        local t = title
        if isfunction(t) then t = t() end
        local sb = sub
        if isfunction(sb) then sb = sb() end

        local tf, sf = Font(16), Font(14)
        local maxW = w - S(24)

        if sb and sb ~= "" then
            draw.SimpleText(UI.Fit(tostring(t or ""), tf, maxW), tf, w / 2, h / 2 - S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.Fit(tostring(sb), sf, maxW), sf, w / 2, h / 2 + S(12), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(UI.Fit(tostring(t or ""), tf, maxW), tf, w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    return pnl
end

function UI.PopupShell(title, width, height)
    local top = POPUP_TITLE + S(4)

    local popup = vgui.Create("XeninUI.Popup")
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15, 0)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(width)
    popup:SetBackgroundHeight(height)
    popup:SetTitle(title or "")
    popup:MakePopup()

    local body = vgui.Create("Panel", popup.background)
    body:SetPos(0, top)
    body:SetSize(width, height - top)
    body:DockPadding(S(16), S(6), S(16), S(14))

    local function Close()
        if not IsValid(popup) or popup.Closing then return end
        popup.Closing = true
        popup:AlphaTo(0, 0.15, 0, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    popup.KitClose = Close

    return popup, body, Close
end

local function TextBlock(body, text, maxW)
    local font = Font(15)
    local lines = UI.Wrap(text or "", font, maxW)

    local block = vgui.Create("Panel", body)
    block:Dock(TOP)
    block:SetTall(math.max(1, #lines) * S(20) + S(4))
    block:SetMouseInputEnabled(false)
    block.Paint = function(s, w, h)
        for i, line in ipairs(lines) do
            draw.SimpleText(line, font, S(2), (i - 1) * S(20), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    return block, #lines
end

local function TextLines(text, maxW)
    if not text or text == "" then return 0 end

    return math.max(1, #UI.Wrap(text, Font(15), maxW))
end

function UI.Confirm(title, text, confirmLabel, kind, onConfirm)
    local popW = S(420)
    local maxW = popW - S(36)
    local lines = math.max(1, TextLines(text, maxW))
    local popH = POPUP_TITLE + S(4) + S(6) + lines * S(20) + S(4) + S(16) + S(40) + S(14)

    local popup, body, Close = UI.PopupShell(title, popW, popH)
    TextBlock(body, text, maxW)

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))

    local cancel = UI.Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm = UI.Button(buttons, confirmLabel or "Confirm", kind or "confirm", function(s)
        if s.Sent then return end
        s.Sent = true

        if onConfirm then onConfirm() end
        Close()
    end)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)

    return popup
end

function UI.Notice(title, text, label)
    local popW = S(420)
    local maxW = popW - S(36)
    local lines = math.max(1, TextLines(text, maxW))
    local popH = POPUP_TITLE + S(4) + S(6) + lines * S(20) + S(4) + S(16) + S(40) + S(14)

    local popup, body, Close = UI.PopupShell(title, popW, popH)
    TextBlock(body, text, maxW)

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))

    local ok = UI.Button(buttons, label or "Got it", "secondary", Close)
    ok:Dock(FILL)

    return popup
end

function UI.Prompt(title, text, opts, onConfirm)
    opts = opts or {}

    local popW = S(420)
    local maxW = popW - S(36)
    local lines = TextLines(text, maxW)
    local textH = lines > 0 and (lines * S(20) + S(4) + S(10)) or 0
    local popH = POPUP_TITLE + S(4) + S(6) + textH + S(40) + S(16) + S(40) + S(14)

    local popup, body, Close = UI.PopupShell(title, popW, popH)
    if lines > 0 then TextBlock(body, text, maxW) end

    local entry = UI.Entry(body, opts.placeholder, nil, nil, opts.maxLen)
    entry:DockMargin(0, lines > 0 and S(10) or 0, 0, 0)
    if opts.numeric then entry.textentry:SetNumeric(true) end
    if opts.value ~= nil then entry:SetText(tostring(opts.value)) end

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))

    local cancel = UI.Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm

    local function Submit()
        if not IsValid(confirm) or confirm.Sent or confirm.Kind == "disabled" then return end

        local value = string.Trim(entry:GetText() or "")
        if opts.validate and not opts.validate(value) then return end

        confirm.Sent = true
        if onConfirm then onConfirm(value) end
        Close()
    end

    confirm = UI.Button(buttons, opts.confirm or "Confirm", opts.kind or "confirm", Submit)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)

    if opts.validate then
        confirm.Think = function(s)
            local ok, reason = opts.validate(string.Trim(entry:GetText() or ""))
            local want = ok and (opts.kind or "confirm") or "disabled"
            if s.Kind ~= want then s:SetKind(want) end

            local label = ok and (opts.confirm or "Confirm") or (reason or opts.confirm or "Confirm")
            if s.Label ~= label then s.Label = label end
        end
    end

    entry.textentry.OnEnter = function()
        Submit()
    end

    timer.Simple(0, function()
        if IsValid(entry) then entry.textentry:RequestFocus() end
    end)

    return popup, entry
end

function UI.PickPlayer(title, text, list, confirmLabel, onPick)
    local popW, popH = S(460), math.min(S(560), ScrH() - S(80))
    local popup, body, Close = UI.PopupShell(title, popW, popH)

    if text and text ~= "" then
        TextBlock(body, text, popW - S(36))
    end

    local entries = {}
    for _, e in ipairs(list or {}) do
        entries[#entries + 1] = e
    end
    table.sort(entries, function(a, b)
        return string.lower(tostring(a.name or "")) < string.lower(tostring(b.name or ""))
    end)

    local selected
    local Build

    local search = UI.Entry(body, "Search players", function()
        if Build then Build() end
    end)
    search:DockMargin(0, S(6), 0, S(8))

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))
    buttons:DockMargin(0, S(10), 0, 0)

    local listPanel = UI.Scroll(body)

    local cancel = UI.Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm = UI.Button(buttons, confirmLabel or "Confirm", "disabled", function(s)
        if not selected or s.Sent then return end
        s.Sent = true

        if onPick then onPick(selected.steam64, selected) end
        Close()
    end)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)
    confirm.Think = function(s)
        local want = selected and "confirm" or "disabled"
        if s.Kind ~= want then s:SetKind(want) end

        local label = selected and ((confirmLabel or "Confirm") .. " " .. tostring(selected.name or "")) or "Pick a player"
        if s.Label ~= label then s.Label = label end
    end

    Build = function()
        listPanel:Clear()

        local filter = string.lower(string.Trim(search:GetText() or ""))
        local count = 0

        for _, entry in ipairs(entries) do
            local name = tostring(entry.name or "")
            local sid = tostring(entry.steam64 or "")
            local match = filter == "" or string.find(string.lower(name), filter, 1, true) or string.find(sid, filter, 1, true)

            if match then
                count = count + 1

                local row = vgui.Create("DButton")
                listPanel:AddItem(row)
                row:Dock(TOP)
                row:DockMargin(0, 0, 0, S(6))
                row:SetTall(S(48))
                row:SetText("")

                local av = vgui.Create("XeninUI.Avatar", row)
                av:SetPos(S(7), S(7))
                av:SetSize(S(34), S(34))
                av:SetVertices(30)
                av:SetMouseInputEnabled(false)

                if IsValid(av.avatar) then
                    av.avatar:SetMouseInputEnabled(false)

                    local ply = player.GetBySteamID64(sid)
                    if IsValid(ply) then
                        av.avatar:SetPlayer(ply, 64)
                    elseif sid ~= "" then
                        av.avatar:SetSteamID(sid, 64)
                    end
                end

                row.Paint = function(s, w, h)
                    local sel = selected == entry
                    UI.PaintRow(s, w, h, sel)

                    local right = w - S(12)
                    if entry.note then
                        local nf = Font(13)
                        draw.SimpleText(tostring(entry.note), nf, right, h / 2, entry.noteCol or C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                        right = right - UI.TextW(tostring(entry.note), nf) - S(12)
                    end

                    local font = Font(16)
                    draw.SimpleText(UI.Fit(name, font, math.max(S(40), right - S(52))), font, S(52), h / 2, sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end

                row.DoClick = function()
                    selected = entry
                end

                row.DoDoubleClick = function()
                    selected = entry
                    confirm:DoClick()
                end
            end
        end

        if count == 0 then
            UI.Empty(listPanel, #entries == 0 and "Nobody to pick" or "No players match", nil, S(120))
        end
    end

    Build()

    return popup
end

function UI.Main(pnl)
    local p = pnl

    while IsValid(p) do
        if p.ShowHome and p.SetPanel then return p end
        p = p:GetParent()
    end
end

function UI.Wizard(pnl)
    local p = pnl

    while IsValid(p) do
        if p.IsWizard then return p end
        p = p:GetParent()
    end
end

function UI.Transition(holder, incoming, outgoing, dir)
    if not IsValid(holder) or not IsValid(incoming) then return end
    if IsValid(holder.Slide) then holder.Slide:Finish() end

    dir = dir or 1

    local w, h = holder:GetSize()
    local shift = S(30)
    local start, dur = SysTime(), 0.3
    local cut = IsValid(outgoing) and 0.36 or 0

    incoming:Dock(NODOCK)
    incoming:SetSize(w, h)
    incoming:SetPos(dir * shift, 0)
    incoming:SetAlpha(0)

    if IsValid(outgoing) then
        outgoing:Dock(NODOCK)
        outgoing:SetSize(w, h)
        outgoing:SetPos(0, 0)
        outgoing:SetMouseInputEnabled(false)
        outgoing:SetKeyboardInputEnabled(false)
    end

    local driver = vgui.Create("Panel", holder)
    driver:SetSize(0, 0)
    driver:SetMouseInputEnabled(false)
    driver.Paint = nil
    holder.Slide = driver

    driver.Finish = function(d)
        if d.Done then return end
        d.Done = true

        if IsValid(outgoing) then outgoing:Remove() end

        if IsValid(incoming) then
            incoming:SetAlpha(255)
            incoming:SetPos(0, 0)
            incoming:Dock(FILL)
        end

        if holder.Slide == d then holder.Slide = nil end
        d:Remove()
    end

    driver.Think = function(d)
        if not IsValid(incoming) then return d:Finish() end

        local t = math.Clamp((SysTime() - start) / dur, 0, 1)
        local hw, hh = holder:GetSize()

        if IsValid(outgoing) then
            local u = cut > 0 and math.Clamp(t / cut, 0, 1) or 1
            local o = u * u
            outgoing:SetSize(hw, hh)
            outgoing:SetPos(math.Round(-dir * shift * o), 0)
            outgoing:SetAlpha(math.Round(255 * (1 - o)))
            if u >= 1 then outgoing:SetVisible(false) end
        end

        local e = UI.EaseOut((t - cut) / (1 - cut))
        incoming:SetSize(hw, hh)
        incoming:SetPos(math.Round(dir * shift * (1 - e)), 0)
        incoming:SetAlpha(math.Round(255 * e))

        if t >= 1 then d:Finish() end
    end

    return driver
end

local confettiCols = {
    Color(158, 53, 210),
    Color(46, 204, 113),
    Color(230, 153, 58),
    Color(52, 152, 219),
    Color(231, 76, 60),
    Color(241, 196, 15),
    Color(26, 188, 156),
    Color(236, 236, 236),
}

function UI.Confetti(parent, opts)
    if not IsValid(parent) then return end
    opts = opts or {}

    local w, h = parent:GetSize()
    local k = UI.K()
    local cols = table.Copy(confettiCols)
    if istable(opts.color) and opts.color.r and Luma(opts.color) > 40 then
        cols[#cols + 1] = opts.color
        cols[#cols + 1] = opts.color
    end

    local now = SysTime()
    local parts = {}

    local function Spawn(n, x, y, angle, spread, vmin, vmax, delay)
        for _ = 1, n do
            local a = math.rad(angle + math.Rand(-spread, spread))
            local v = math.Rand(vmin, vmax) * k

            parts[#parts + 1] = {
                x = x, y = y,
                vx = math.cos(a) * v, vy = math.sin(a) * v,
                rot = math.Rand(0, 360), spin = math.Rand(-480, 480),
                flip = math.Rand(0, 6.28), flipSpeed = math.Rand(5, 12),
                sway = math.Rand(0, 6.28), swaySpeed = math.Rand(1.6, 3.2),
                w = math.Rand(5, 9) * k, h = math.Rand(9, 15) * k,
                col = cols[math.random(#cols)],
                born = now + (delay or 0),
                life = math.Rand(2.4, 3.4),
            }
        end
    end

    local cx, cy = opts.x or w / 2, opts.y or h * 0.4
    Spawn(70, cx, cy, -90, 80, 260, 640, 0)
    Spawn(36, -S(10), h + S(10), -62, 14, 700, 1000, 0.08)
    Spawn(36, w + S(10), h + S(10), -118, 14, 700, 1000, 0.08)

    local overlay = vgui.Create("Panel", parent)
    overlay:SetPos(0, 0)
    overlay:SetSize(w, h)
    overlay:SetMouseInputEnabled(false)
    overlay:SetKeyboardInputEnabled(false)
    overlay:MoveToFront()

    local last = now
    local gravity, terminal = 620 * k, 280 * k

    overlay.Paint = function(s, pw, ph)
        local t = SysTime()
        local dt = math.min(t - last, 0.05)
        last = t

        local since = t - now
        if since < 0.14 then
            surface.SetDrawColor(255, 255, 255, 36 * (1 - since / 0.14))
            surface.DrawRect(0, 0, pw, ph)
        end

        draw.NoTexture()
        local alive = 0

        for _, p in ipairs(parts) do
            local age = t - p.born

            if age >= 0 and age < p.life and p.y < ph + S(40) then
                alive = alive + 1

                p.vy = math.min(p.vy + gravity * dt, terminal)
                p.vx = p.vx * (1 - math.min(1.8 * dt, 1))
                p.x = p.x + (p.vx + math.sin(t * p.swaySpeed + p.sway) * 26 * k) * dt
                p.y = p.y + p.vy * dt
                p.rot = p.rot + p.spin * dt
                p.flip = p.flip + p.flipSpeed * dt

                local face = math.abs(math.cos(p.flip))
                local shade = 0.6 + 0.4 * face
                local fade = math.Clamp((p.life - age) / 0.6, 0, 1)
                local c = p.col

                surface.SetDrawColor(c.r * shade, c.g * shade, c.b * shade, 255 * fade)
                surface.DrawTexturedRectRotated(p.x, p.y, math.max(1, p.w * face), p.h, p.rot)
            elseif age < 0 then
                alive = alive + 1
            end
        end

        if alive == 0 or since > 5 then s:Remove() end
    end

    return overlay
end

function UI.IncludedPoliceItems()
    local out = {}

    for _, class in ipairs(JobCreator.PoliceDefaultWeapons or {}) do
        local name = policeNames[class]

        if not name then
            local stored = weapons.GetStored(class)
            name = stored and stored.PrintName or class
            if isstring(name) and string.sub(name, 1, 1) == "#" then
                name = language.GetPhrase(name)
            end
        end

        out[#out + 1] = tostring(name)
    end

    return out
end

function UI.ParseWorkshopID(text)
    text = tostring(text or "")

    return string.match(text, "[?&]id=(%d+)") or string.match(text, "^%s*(%d+)%s*$")
end

net.Receive("JobCreator:PurchaseResult", function()
    local isEdit = net.ReadBool()
    local wiz = JobCreator.ActiveWizard

    if IsValid(wiz) and wiz.ShowSuccess then
        wiz:ShowSuccess(isEdit)
    end
end)

JobCreator.OurJobs = JobCreator.OurJobs or {}
net.Receive("JobCreator:NetworkJob", function()
    local len = net.ReadUInt(32)
    local data = net.ReadData(len)
    data = util.Decompress(data)
    data = util.JSONToTable(data)
    local bool = net.ReadBool()
    if bool then
        JobCreator.CurrentJob = {}
        JobCreator.CurrentJob.ActualModels = {}
        JobCreator.CurrentJob.Weapons = {}
        JobCreator.CurrentJob.Extras = {}
        JobCreator.CurrentJob.People = {}

        JobCreator.CurrentJob.IsDisabled = net.ReadBool()
        JobCreator.CurrentJob.DisableReason = net.ReadString()
        JobCreator.CurrentJob.ownersteamid = data.ownersteamid
        JobCreator.CurrentJob.ActualModels = data.actualmodels
        JobCreator.CurrentJob.ExtraArmor = data.armor
        JobCreator.CurrentJob.Color = Color(data.color.r, data.color.g, data.color.b)
        JobCreator.CurrentJob.ExtraHealth = data.health
        JobCreator.CurrentJob.Model = data.model
        JobCreator.CurrentJob.Name = data.name
        JobCreator.CurrentJob.Description = data.description or ""
        JobCreator.CurrentJob.People = data.owners
        JobCreator.CurrentJob.Salary = data.salary
        JobCreator.CurrentJob.JobType = data.jobtype or "civilian"

        for k,v in ipairs(data.extras) do
            JobCreator.CurrentJob.Extras[v] = true
        end

        local isPolice = JobCreator.CurrentJob.JobType == "police"
        for k,v in ipairs(data.guns) do
            JobCreator.CurrentJob.Weapons[JobCreator:NormalizeWepID(v, isPolice)] = true
        end
        hook.Run("JobCreator:AdminRefresh")
    else
        local int = false
        for k, v in ipairs(JobCreator.OurJobs) do
            if v.id == data.id then
                int = k
            end
        end
        if int then table.remove(JobCreator.OurJobs, int) end

        table.Add(JobCreator.OurJobs, {data})
    end
end)

hook.Add("InitPostEntity", "JobCreator:GetData", function()
    net.Start("JobCreator:RequestData")
    net.SendToServer()
end)

net.Receive("JobCreator:NetworkRemovedUser", function()
    local id, steamid64 = net.ReadString(), net.ReadString()
    for k, v in ipairs(JobCreator.OurJobs) do
        if v.id ~= id then continue end
        local tbl = {}
        for k, v in ipairs(v.owners) do
            if v == steamid64 then continue end
            table.insert(tbl, v)
        end
        JobCreator.OurJobs[k].owners = tbl
    end

    hook.Run("JobCreator:RemovedPlayer", id, steamid64)
end)

JobCreator.SharedJobs = JobCreator.SharedJobs or {}
local function PruneSharedJob(id)
    for k, v in ipairs(JobCreator.SharedJobs) do
        if v.id == id then
            table.remove(JobCreator.SharedJobs, k)
            return PruneSharedJob(id)
        end
    end
end

net.Receive("JobCreator:RemovedFromJob", function()
    local id = net.ReadString()
    PruneSharedJob(id)
end)

net.Receive("JobCreator:NetworkSharedJob", function()
    local len = net.ReadUInt(32)
    local data = net.ReadData(len)
    data = util.Decompress(data)
    data = util.JSONToTable(data)

    PruneSharedJob(data.id)

    table.Add(JobCreator.SharedJobs, {data})
end)

net.Receive("JobCreator:OpenMenu", function()
    JobCreator:OpenMenu()
end)

net.Receive("JobCreator:PlayerAdded", function()
    local steamid, job = net.ReadString(), net.ReadString()
    for k, v in ipairs(JobCreator.OurJobs) do
        if v.id == job then
            table.insert(JobCreator.OurJobs[k].owners, steamid)
        end
    end
    hook.Run("JobCreator:Added")
end)

local function PruneOwnedJob(id)
    for k, v in ipairs(JobCreator.OurJobs) do
        if v.id == id then
            table.remove(JobCreator.OurJobs, k)
            return PruneOwnedJob(id)
        end
    end
end
net.Receive("JobCreator:JobDeleted", function()
    local id = net.ReadString()
    PruneOwnedJob(id)
end)
net.Receive("JobCreator:NetworkFull", function()
    local len = net.ReadUInt(32)
    local data = net.ReadData(len)
    data = util.Decompress(data)
    data = util.JSONToTable(data)

    if not JobCreator:ApplyRuntimeJobs(data) then
        JobCreator:LocalNotify("Your custom job list is out of sync. Reconnect to update it.", "error", 10)
        return
    end
    if F4Menu then F4Menu.JobNameLookup = nil end
    hook.Run("F4Menu.Jobs.Rebuild")
end)

JobCreator.MountState = JobCreator.MountState or { mounted = {}, attempts = {} }

local mountedIDs = JobCreator.MountState.mounted
local queuedIDs = {}
local mountQueue = {}
local mountAttempts = JobCreator.MountState.attempts
local mountBusy = false

local REFRESH_PLACEHOLDER = "models/player/kleiner.mdl"

local function CollectBrokenModels()
    local broken = {}
    for _, p in ipairs(player.GetAll()) do
        if not IsValid(p) then continue end
        local mdl = p:GetModel()
        if not mdl or mdl == "" then continue end
        if util.IsValidModel(mdl) then continue end
        broken[p] = mdl
    end
    return broken
end

local function ReapplyModels(broken, mdlSet)
    for p, mdl in pairs(broken) do
        if not IsValid(p) then continue end
        if not mdlSet[mdl] then continue end
        if not util.IsValidModel(mdl) then continue end

        p:SetModel(REFRESH_PLACEHOLDER)

        local ent, target = p, mdl
        timer.Simple(0.1, function()
            if not IsValid(ent) then return end
            ent:SetModel(target)
            ent:SetupBones()
        end)
    end
end

local RunMountQueue

local function RetryMount(modelID, delay)
    timer.Simple(delay, function()
        if mountedIDs[modelID] then return end
        mountQueue[#mountQueue + 1] = modelID
        RunMountQueue()
    end)
end

local function MountStepDone()
    mountBusy = false
    timer.Simple(0.3, RunMountQueue)
end

function RunMountQueue()
    if mountBusy then return end

    local modelID = table.remove(mountQueue, 1)
    if not modelID then return end
    if mountedIDs[modelID] then return RunMountQueue() end

    mountBusy = true
    mountAttempts[modelID] = (mountAttempts[modelID] or 0) + 1
    local tries = mountAttempts[modelID]

    steamworks.DownloadUGC(modelID, function(path)
        if not path then
            if tries < 6 then
                RetryMount(modelID, 15 * tries)
            else
                queuedIDs[modelID] = nil
                print("[JobCreator] Gave up downloading workshop pack " .. modelID)
            end
            return MountStepDone()
        end

        local broken = CollectBrokenModels()
        local ok, files = game.MountGMA(path)
        if not ok then
            print("[JobCreator] Failed to mount workshop pack " .. modelID .. " (attempt " .. tries .. ")")
            if tries < 6 then
                RetryMount(modelID, 60 * tries)
            else
                queuedIDs[modelID] = nil
            end
            return MountStepDone()
        end

        mountedIDs[modelID] = true
        queuedIDs[modelID] = nil

        if istable(files) then
            local mdlSet = {}
            for _, f in ipairs(files) do
                if string.sub(f, -4) == ".mdl" then
                    mdlSet[f] = true
                end
            end

            timer.Simple(0.5, function()
                ReapplyModels(broken, mdlSet)
            end)
        end

        MountStepDone()
    end)
end

local clearedIDs, clearWaiters, askIDs = {}, {}, {}

local function PackCleared(modelID)
    clearedIDs[modelID] = true
    local waiters = clearWaiters[modelID]
    clearWaiters[modelID] = nil
    for _, cb in ipairs(waiters or {}) do cb(true) end
end

local function SendPackAsks()
    for i = 1, #askIDs, 30 do
        net.Start("JobCreator:RequestPacks")
        net.WriteString(table.concat(askIDs, " ", i, math.min(#askIDs, i + 29)))
        net.SendToServer()
    end
    askIDs = {}
end

function JobCreator.WhenPackCleared(modelID, cb)
    modelID = tostring(modelID)
    if clearedIDs[modelID] then return cb(true) end
    local waiters = clearWaiters[modelID]
    if not waiters then
        waiters = {}
        clearWaiters[modelID] = waiters
        askIDs[#askIDs + 1] = modelID
        timer.Create("JobCreator:AskPacks", 0.25, 1, SendPackAsks)
        timer.Simple(60, function()
            if clearWaiters[modelID] ~= waiters then return end
            clearWaiters[modelID] = nil
            for _, f in ipairs(waiters) do f(false) end
        end)
    end
    waiters[#waiters + 1] = cb
end

function JobCreator.MountWorkshopModel(modelID)
    modelID = tostring(modelID)
    if not tonumber(modelID) then return end
    if mountedIDs[modelID] then return end
    if queuedIDs[modelID] then return end
    if not clearedIDs[modelID] then
        return JobCreator.WhenPackCleared(modelID, function(ok)
            if ok then JobCreator.MountWorkshopModel(modelID) end
        end)
    end

    queuedIDs[modelID] = true
    mountQueue[#mountQueue + 1] = modelID

    RunMountQueue()
end

net.Receive("JobCreator:BroadcastDynamicModel", function()
    for _, modelID in ipairs(string.Explode(" ", net.ReadString())) do
        if tonumber(modelID) then
            PackCleared(modelID)
            JobCreator.MountWorkshopModel(modelID)
        end
    end
end)

net.Receive("JobCreator:PacksCleared", function()
    for _, modelID in ipairs(string.Explode(" ", net.ReadString())) do
        if tonumber(modelID) then PackCleared(modelID) end
    end
end)

