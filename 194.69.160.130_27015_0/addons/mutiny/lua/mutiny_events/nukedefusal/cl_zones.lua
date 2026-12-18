-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/cl_zones.lua
local N = NUKEDEFUSAL
local Cfg = N.Config
local Col = Cfg.Colors

local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime

local TAU = math.pi * 2
local SEG = 72
local WALL_H = 90
local DROP_T = 0.95
local DROP_H = 2400
local UP = Vector(0, 0, 1)

local DESK = "models/props_interiors/furniture_desk01a.mdl"
local PARTS = {
    { key = "monitor", model = "models/props_lab/monitor01a.mdl", pos = Vector(-4, 0, 30.3) },
    { key = "keyboard", model = "models/props_c17/computer01_keyboard.mdl", pos = Vector(13.4, 1.8, 18.65) },
    { key = "tower", model = "models/props_lab/harddrive02.mdl", pos = Vector(-6, -26, 28.65) },
}
local PC_MINS, PC_MAXS = Vector(-20, -36, -21), Vector(20, 36, 50)
local PC_DROP_MAXS = PC_MAXS + Vector(0, 0, DROP_H + 200)
local SCREEN_POS = Vector(11.79, -9.08, 11.26)
local SCREEN_ANG = Angle(0, 90, 85.5)
local SCREEN_GLOW = Vector(14, 0, 3.8)
local SCREEN_LIGHT = Vector(34, 0, 2)
local TOWER_BACK = Vector(-10.5, 0, 2)
local SW, SH = 726, 598
local SCREEN_SCALE = 0.025
local SCREEN_RANGE = 1400
local HOLO_PC = 60
local HOLO_BOMB = 56
local TAG_RANGE = 1200
local TAG_TIERS = { 0.75, 1, 1.25, 1.5, 2, 2.5, 3, 4, 5, 6, 7 }
local BOOT = 2.6
local PREVIEW_LIGHT = 8190

local ringMat = CreateMaterial("mutiny_nuke_ring", "UnlitGeneric", { ["$basetexture"] = "effects/laser1", ["$additive"] = "1", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$nocull"] = "1" })
local wallMat = CreateMaterial("mutiny_nuke_wall", "UnlitGeneric", { ["$basetexture"] = "vgui/gradient_up", ["$additive"] = "1", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$nocull"] = "1" })
local BEAM = Material("effects/lamp_beam")
local GLOW = Material("sprites/light_glow02_add")
local PLASMA = Material("trails/plasma")
local SMOKE = Material("trails/smoke")
local SHEEN = Material("vgui/gradient-u")

local red = Color(255, 58, 42)
local white = Color(255, 255, 255)
local black = Color(0, 0, 0)
local phosphor = Color(118, 255, 150)
local phosphorDim = Color(64, 160, 92)
local alarm = Color(255, 84, 64)
local tagYellow = Color(255, 222, 74)
local tagTrack = Color(13, 13, 13, 200)

local function Guard(fn)
    return function(...)
        if N.ZonesBroken then return end

        local ok, err = pcall(fn, ...)

        if not ok then
            N.ZonesBroken = tostring(err)
            ErrorNoHalt("[NukeDefusal] zone: " .. N.ZonesBroken .. "\n")
        end
    end
end

N.ZonesBroken = nil
local cos, sin = {}, {}

for i = 0, SEG do
    local a = i / SEG * TAU
    cos[i], sin[i] = math.cos(a), math.sin(a)
end

local v1, v2, v3, v4 = Vector(), Vector(), Vector(), Vector()
local drawCol = Color(255, 255, 255, 255)
local textCol = Color(255, 255, 255, 255)
local fonts

local function Fonts()
    if fonts then return fonts end

    fonts = {
        clock = "MutinyNuke.Term.Clock",
        clockGlow = "MutinyNuke.Term.ClockGlow",
        text = "MutinyNuke.Term.Text",
        textGlow = "MutinyNuke.Term.TextGlow",
        small = "MutinyNuke.Term.Small",
    }

    surface.CreateFont(fonts.clock, { font = "Lucida Console", size = 150, weight = 400, antialias = true })
    surface.CreateFont(fonts.clockGlow, { font = "Lucida Console", size = 150, weight = 400, antialias = true, blursize = 8 })
    surface.CreateFont(fonts.text, { font = "Lucida Console", size = 30, weight = 400, antialias = true })
    surface.CreateFont(fonts.textGlow, { font = "Lucida Console", size = 30, weight = 400, antialias = true, blursize = 4 })
    surface.CreateFont(fonts.small, { font = "Lucida Console", size = 24, weight = 400, antialias = true })

    return fonts
end

local tagFonts = {}

local function TagFonts(i)
    local f = tagFonts[i]
    if f then return f end

    local t = TAG_TIERS[i]
    f = {
        name = "MutinyNuke.Tag.Name." .. i,
        line = "MutinyNuke.Tag.Line." .. i,
        small = "MutinyNuke.Tag.Small." .. i,
    }

    surface.CreateFont(f.name, { font = "Open Sans SemiBold", size = math.Round(18 * t), weight = 500, extended = true, antialias = true })
    surface.CreateFont(f.line, { font = "Open Sans SemiBold", size = math.Round(16 * t), weight = 500, extended = true, antialias = true })
    surface.CreateFont(f.small, { font = "Open Sans SemiBold", size = math.Round(11 * t), weight = 500, extended = true, antialias = true })

    tagFonts[i] = f
    return f
end

local live = {}
local frozen = {}

local function LiveState(now)
    local st = live
    st.now = now
    st.left = math.max(0, (N.EndTime or now) - now)
    st.progress = math.Clamp(N.DefusalProgress or 0, 0, 1)

    if st.progress >= 1 then
        if frozen.key ~= N.EndTime then
            frozen.key = N.EndTime
            frozen.left = st.left
        end

        st.left = frozen.left
    end

    st.defuser = N.DefusingPlayer
    st.name = N.SiteName or (N.DefusalLocation and N.DefusalLocation.name) or ""
    st.booted = N.LiveAt and (N.LiveAt + DROP_T) or nil
    st.active = N.Active
    st.light = nil
    return st
end

local function AccentFor(st)
    if st.progress >= 1 then return Col.Safe end
    if st.left < 30 then return N.UI.Mix(red, Col.Nuclear, math.abs(math.sin(st.now * 3))) end
    if IsValid(st.defuser) then return Col.Hazard end

    return red
end

local function Accent(now)
    return AccentFor(LiveState(now))
end

local function BeepGap(left)
    if left > 60 then return 1 end
    if left > 30 then return 0.6 end
    if left > 10 then return 0.35 end
    return 0.18
end

local function BlinkFor(st)
    local gap = BeepGap(st.left)
    local phase = (st.now % gap) / gap

    return math.exp(-phase * 7)
end

local function Blink(now)
    return BlinkFor(LiveState(now))
end

function N.DropOffset(now)
    local at = N.LiveAt
    if not at then return 0 end

    local k = (now - at) / DROP_T
    if k >= 1 or k < 0 then return 0 end

    return DROP_H * (1 - k * k)
end

function N:CreateZonePing()
    if not self.DefusalLocation then return end

    local pos = self.DefusalLocation.pos

    local tr = util.TraceLine({
        start = pos + Vector(0, 0, 100),
        endpos = pos - Vector(0, 0, 1000),
        mask = MASK_SOLID_BRUSHONLY,
    })

    self.ZonePing = {
        pos = pos,
        groundPos = tr.Hit and tr.HitPos or pos,
        name = self.DefusalLocation.name,
        startTime = CurTime(),
    }
end

function N:RemoveZonePing()
    self.ZonePing = nil
end

local function Ring(center, radius, width, col, z, dashed, rot)
    render.SetMaterial(ringMat)

    local ro, ri = radius + width * 0.5, radius - width * 0.5

    for i = 0, SEG - 1 do
        if not dashed or i % 3 ~= 0 then
            local a0 = i / SEG * TAU + (rot or 0)
            local a1 = (i + 1) / SEG * TAU + (rot or 0)
            local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)

            v1:SetUnpacked(center.x + c0 * ro, center.y + s0 * ro, center.z + z)
            v2:SetUnpacked(center.x + c0 * ri, center.y + s0 * ri, center.z + z)
            v3:SetUnpacked(center.x + c1 * ri, center.y + s1 * ri, center.z + z)
            v4:SetUnpacked(center.x + c1 * ro, center.y + s1 * ro, center.z + z)
            render.DrawQuad(v1, v2, v3, v4, col)
        end
    end
end

local function Wall(center, radius, height, col)
    render.SetMaterial(wallMat)

    for i = 0, SEG - 1 do
        local x0, y0 = center.x + cos[i] * radius, center.y + sin[i] * radius
        local x1, y1 = center.x + cos[i + 1] * radius, center.y + sin[i + 1] * radius

        v1:SetUnpacked(x0, y0, center.z + height)
        v2:SetUnpacked(x1, y1, center.z + height)
        v3:SetUnpacked(x1, y1, center.z + 2)
        v4:SetUnpacked(x0, y0, center.z + 2)
        render.DrawQuad(v1, v2, v3, v4, col)
    end
end

local function Scaled(col, k, a)
    drawCol.r, drawCol.g, drawCol.b, drawCol.a = col.r * k, col.g * k, col.b * k, a or 255
    return drawCol
end

local function Ink(col, a)
    textCol.r, textCol.g, textCol.b, textCol.a = col.r, col.g, col.b, math.Clamp(a, 0, 1) * 255
    return textCol
end

hook.Add("PostDrawTranslucentRenderables", "NUKEDEFUSAL.Draw3DZone", Guard(function(depth, sky)
    if depth or sky then return end
    if not N.Active or not N.ZonePing then return end
    if N.UI and N.UI.Suppressed and N.UI.Suppressed() then return end

    local ping = N.ZonePing
    local ground = ping.groundPos or ping.pos
    local now = CurTime()
    local landed = N.DropOffset(now) <= 0
    local grow = landed and math.Clamp((now - (N.LiveAt or ping.startTime) - DROP_T) / 0.6, 0, 1) or 0

    if not N.LiveAt then grow = 1 end
    if grow <= 0 then return end

    local accent = Accent(now)
    local radius = Cfg.DefusalRadius * (0.2 + 0.8 * (1 - (1 - grow) ^ 3))
    local eyeDist = EyePos():DistToSqr(ground)
    local pulse = 0.75 + 0.25 * math.sin(now * 2.2)

    if eyeDist < 7000 * 7000 then
        Wall(ground, radius, WALL_H * grow, Scaled(accent, 0.28 * pulse))
        Ring(ground, radius, 26, Scaled(accent, 0.95), 3)
        Ring(ground, radius - 40, 12, Scaled(accent, 0.5), 3, true, now * 0.25)

        local wave = (now * 0.45) % 1
        Ring(ground, radius * wave, 18, Scaled(accent, 0.35 * (1 - wave)), 3)
    end

    local height = 1600 * grow

    render.SetMaterial(BEAM)
    render.DrawBeam(ground, ground + UP * height, 260, 0, 1, Scaled(accent, 0.45 * pulse))
    render.SetMaterial(ringMat)
    render.DrawBeam(ground, ground + UP * height, 16, 0, 1, Scaled(accent, 0.8))
end))

local tagAngle = Angle(0, 0, 90)

local function ShadowText(text, font, x, y, col, a, o)
    surface.SetFont(font)
    surface.SetTextColor(0, 0, 0, 200 * a)
    surface.SetTextPos(math.ceil(x + o), math.ceil(y + o))
    surface.DrawText(text)
    surface.SetTextColor(col.r, col.g, col.b, 255 * a)
    surface.SetTextPos(math.ceil(x), math.ceil(y))
    surface.DrawText(text)
end

local function TagTier(ent, dist)
    local ply = LocalPlayer()
    local fov = IsValid(ply) and ply:GetFOV() or 75
    local px = ScrH() * 0.25 / (2 * math.tan(math.rad(math.max(fov, 10)) * 0.5) * 0.75) / math.max(dist, 1)
    local ti = ent.MutinyTagTier
    local f = ti and TAG_TIERS[ti]

    if not f or f < px * 0.9 or f > px * 1.4 then
        ti = #TAG_TIERS

        for i = 1, #TAG_TIERS do
            if TAG_TIERS[i] >= px * 0.97 then
                ti = i
                break
            end
        end

        ent.MutinyTagTier = ti
    end

    return ti
end

local function DrawHolo(ent, st, accent, lift)
    local eye = EyePos()
    local pos = ent:GetPos() + UP * lift
    local dist = eye:Distance(pos)
    if dist > TAG_RANGE then return end

    local a = math.Clamp((TAG_RANGE - dist) / 250, 0, 1)
    local ti = TagTier(ent, dist)
    local f = TAG_TIERS[ti]
    local fonts = TagFonts(ti)
    local progress = st.progress
    local working = IsValid(st.defuser)
    local line, col

    if progress >= 1 then
        line, col = "Defused", Col.Safe
    elseif working then
        line, col = st.defuser:Nick() .. " is defusing", Col.Hazard
    else
        line, col = "Hold E to defuse", tagYellow
    end

    tagAngle.y = EyeAngles().y - 90

    local oldClip = DisableClipping(true)

    cam.Start3D2D(pos, tagAngle, 0.25 / f)
        local y = 0

        if progress > 0 or working then
            local bw, bh = 118 * f, 5 * f
            local pct = math.floor(progress * 100 + 1e-6) .. "%"

            surface.SetFont(fonts.small)
            local pw, ph = surface.GetTextSize(pct)
            local x = -(bw + 6 * f + pw) * 0.5

            y = -math.max(bh, ph)
            draw.RoundedBox(bh * 0.5, x, y + (ph - bh) * 0.5, bw, bh, Color(tagTrack.r, tagTrack.g, tagTrack.b, tagTrack.a * a))

            if progress > 0 then
                draw.RoundedBox(bh * 0.5, x, y + (ph - bh) * 0.5, math.max(bh, bw * progress), bh, Color(col.r, col.g, col.b, 255 * a))
            end

            ShadowText(pct, fonts.small, x + bw + 6 * f, y, white, a, 0.6 * f)
            y = y - 4 * f
        end

        surface.SetFont(fonts.line)
        local lw, lh = surface.GetTextSize(line)
        y = y - lh
        ShadowText(line, fonts.line, -lw * 0.5, y, col, a, f)

        surface.SetFont(fonts.name)
        local title = "Nuclear device"
        local tw, th = surface.GetTextSize(title)
        local icon = 15 * f
        local x = -(tw + icon + 5 * f) * 0.5
        y = y - 2 * f - th

        if N.UI and N.UI.Trefoil then
            N.UI.Trefoil(x + icon * 0.5 + 0.6 * f, y + th * 0.5 + 0.6 * f, icon * 0.5, Color(0, 0, 0, 120 * a), 30)
            N.UI.Trefoil(x + icon * 0.5, y + th * 0.5, icon * 0.5, Color(accent.r, accent.g, accent.b, 255 * a), 30)
        end

        ShadowText(title, fonts.name, x + icon + 5 * f, y, white, a, f)
    cam.End3D2D()

    DisableClipping(oldClip)
end

local TERM_X = 40
local TERM_LINE = 36

local function Term(f, text, x, y, col, a, big)
    local font, glow = f.text, f.textGlow

    if big then font, glow = f.clock, f.clockGlow end

    draw.SimpleText(text, glow, x, y, Ink(col, 0.45 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(text, font, x, y, Ink(col, a), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

local function Cursor(f, st, x, y)
    if (st.now * 2) % 1 >= 0.55 then return end

    surface.SetDrawColor(phosphor.r, phosphor.g, phosphor.b, 230)
    surface.DrawRect(x, y + 4, 16, 26)
end

local function ScreenBoot(f, st, k)
    local lines = {
        "> mutiny strike control",
        "> linking to aircraft... ok",
        "> target locked: " .. (st.name ~= "" and st.name or "unknown"),
        "> uplink live",
    }
    local shown = math.min(#lines, math.floor(k * (#lines + 1)))

    for i = 1, shown do
        Term(f, lines[i], TERM_X, 50 + (i - 1) * TERM_LINE, phosphor, 1)
    end

    surface.SetFont(f.text)
    local w = shown > 0 and surface.GetTextSize(lines[shown]) or 0
    Cursor(f, st, TERM_X + w + 8, 50 + math.max(0, shown - 1) * TERM_LINE)
end

local function Dots(name, width)
    return name .. " " .. string.rep(".", math.max(2, width - #name - 1))
end

local function ScreenLive(f, st)
    local now = st.now
    local left = st.left
    local progress = st.progress
    local working = IsValid(st.defuser)
    local complete = progress >= 1
    local released = left <= 30 and not complete
    local steps = #Cfg.Stages
    local blink = (now * 2) % 1 < 0.6

    Term(f, "MUTINY STRIKE CONTROL", TERM_X, 30, phosphorDim, 1)
    draw.SimpleText(string.upper(st.name), f.text, SW - TERM_X, 30, Ink(phosphorDim, 1), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    surface.SetDrawColor(phosphorDim.r, phosphorDim.g, phosphorDim.b, 150)
    surface.DrawRect(TERM_X, 72, SW - TERM_X * 2, 2)

    local clockCol = released and alarm or phosphor
    local label = complete and "STOPPED AT" or "IMPACT IN"

    Term(f, label, TERM_X, 92, complete and phosphor or phosphorDim, 1)
    Term(f, N.UI.Clock(left), TERM_X - 6, 124, clockCol, released and (blink and 1 or 0.55) or 1, true)

    if complete then
        Term(f, "WEAPON DISARMED", TERM_X + 330, 168, phosphor, 1)
    elseif released then
        Term(f, "WEAPON RELEASED", TERM_X + 330, 168, alarm, blink and 1 or 0.35)
    end

    local cells = 20
    local filled = math.floor(progress * cells + 1e-6)
    local bar = "[" .. string.rep("#", filled) .. string.rep(".", cells - filled) .. "] " .. math.floor(progress * 100 + 1e-6) .. "%"
    Term(f, "DEFUSE  " .. bar, TERM_X, 286, complete and Col.Safe or phosphor, 1)

    for i, name in ipairs(Cfg.Stages) do
        local lo, hi = (i - 1) / steps, i / steps
        local state, col

        if progress >= hi - 1e-6 then
            state, col = "DONE", phosphor
        elseif progress > lo and working then
            state, col = "WORKING", Col.Hazard
        elseif progress > lo then
            state, col = "HALTED", phosphorDim
        else
            state, col = "LOCKED", phosphorDim
        end

        Term(f, string.format("%02d ", i) .. Dots(name, 14) .. " " .. state, TERM_X, 330 + (i - 1) * 32, col, 1)
    end

    local line, col

    if complete then
        line, col = "> device defused", Col.Safe
    elseif working then
        line, col = "> " .. st.defuser:Nick() .. " is defusing", Col.Hazard
    else
        line, col = "> hold E to defuse", phosphor
    end

    Term(f, line, TERM_X, 506, col, 1)

    if not complete then
        surface.SetFont(f.text)
        Cursor(f, st, TERM_X + surface.GetTextSize(line) + 8, 506)
    end
end

local function DrawScreen(mon, st)
    local f = Fonts()
    local pos = mon:LocalToWorld(SCREEN_POS)
    local ang = mon:LocalToWorldAngles(SCREEN_ANG)
    local boot = st.booted and math.Clamp((st.now - st.booted) / BOOT, 0, 1) or 1

    cam.Start3D2D(pos, ang, SCREEN_SCALE)
        surface.SetDrawColor(4, 9, 6, 255)
        surface.DrawRect(0, 0, SW, SH)

        if boot < 1 then
            ScreenBoot(f, st, boot)
        else
            ScreenLive(f, st)
        end

        surface.SetDrawColor(0, 0, 0, 70)
        for y = 0, SH, 3 do
            surface.DrawRect(0, y, SW, 1)
        end

        surface.SetMaterial(SHEEN)
        surface.SetDrawColor(200, 255, 210, 7)
        surface.DrawTexturedRect(0, 0, SW, SH * 0.5)
    cam.End3D2D()
end

local function Parts(ent)
    local parts = ent.MutinyParts
    if parts then return parts end

    parts = {}

    for _, def in ipairs(PARTS) do
        local mdl = ClientsideModel(def.model, RENDERGROUP_OPAQUE)

        if IsValid(mdl) then
            mdl:SetNoDraw(true)
            parts[def.key] = mdl
        end
    end

    ent.MutinyParts = parts
    ent:CallOnRemove("NUKEDEFUSAL.Parts", function()
        for _, mdl in pairs(parts) do
            if IsValid(mdl) then mdl:Remove() end
        end
    end)

    return parts
end

local function PlaceParts(ent, parts, lift)
    local ang = ent:GetAngles()

    for _, def in ipairs(PARTS) do
        local mdl = parts[def.key]

        if IsValid(mdl) then
            local pos = ent:LocalToWorld(def.pos)
            pos.z = pos.z + lift
            mdl:SetPos(pos)
            mdl:SetAngles(ang)
            mdl:SetupBones()
            mdl:DrawModel()
        end
    end
end

local function Trail(drawPos)
    render.SetMaterial(SMOKE)
    render.DrawBeam(drawPos + UP * 30, drawPos + UP * 700, 60, 0, 3, Color(150, 140, 135, 170))
    render.SetMaterial(PLASMA)
    render.DrawBeam(drawPos + UP * 25, drawPos + UP * 260, 26, 0, 1, Color(255, 170, 80, 255))
    render.SetMaterial(GLOW)
    render.DrawSprite(drawPos + UP * 20, 160, 160, Color(255, 150, 60, 255))
end

local function DrawComputer(ent, st, off)
    local parts = Parts(ent)
    local dropping = off > 0

    if ent.MutinyBounds ~= (dropping and 2 or 1) then
        ent:SetRenderBounds(PC_MINS, dropping and PC_DROP_MAXS or PC_MAXS)
        ent.MutinyBounds = dropping and 2 or 1
    end

    if dropping then
        local drawPos = ent:GetPos() + UP * off
        ent:SetRenderOrigin(drawPos)
        ent:SetupBones()
        ent:DrawModel()
        ent:SetRenderOrigin(nil)
        ent:SetupBones()
        PlaceParts(ent, parts, off)
        Trail(drawPos)
        return
    end

    ent:DrawModel()
    PlaceParts(ent, parts, 0)

    if not st.active then return end

    local mon = parts.monitor
    if not IsValid(mon) then return end

    local now = st.now
    local accent = AccentFor(st)
    local blink = BlinkFor(st)
    local glowPos = mon:LocalToWorld(SCREEN_GLOW)
    local screen = st.progress >= 1 and Col.Safe or (st.left <= 30 and alarm or phosphor)
    local pulse = st.left <= 30 and st.progress < 1 and blink or 0.3

    render.SetMaterial(GLOW)
    render.DrawSprite(glowPos, 46 + 30 * pulse, 40 + 26 * pulse, Color(screen.r, screen.g, screen.b, 70 + 60 * pulse))

    local dl = DynamicLight(st.light or ent:EntIndex())
    if dl then
        dl.pos = mon:LocalToWorld(SCREEN_LIGHT)
        dl.r, dl.g, dl.b = screen.r, screen.g, screen.b
        dl.brightness = 0.8 + 2 * pulse
        dl.decay = 2000
        dl.size = 260
        dl.dietime = now + 0.1
    end

    local tower = parts.tower

    if IsValid(st.defuser) and IsValid(tower) and now >= (ent.MutinyNextSpark or 0) then
        ent.MutinyNextSpark = now + math.Rand(0.25, 0.6)

        local data = EffectData()
        data:SetOrigin(tower:LocalToWorld(TOWER_BACK + Vector(0, math.Rand(-3, 3), math.Rand(-6, 8))))
        data:SetNormal(-tower:GetForward())
        data:SetMagnitude(1)
        data:SetScale(1)
        data:SetRadius(2)
        util.Effect("Sparks", data)
    end

    if EyePos():DistToSqr(glowPos) < SCREEN_RANGE * SCREEN_RANGE then
        DrawScreen(mon, st, accent)
    end

    DrawHolo(ent, st, accent, HOLO_PC)
end

local function DrawBomb(ent, st, off)
    local now = st.now
    local base = ent:GetPos()

    if off > 0 then
        if not ent.MutinyDropBounds then
            local mins, maxs = ent:GetModelBounds()
            ent:SetRenderBounds(mins, maxs + Vector(0, 0, DROP_H + 200))
            ent.MutinyDropBounds = true
        end

        local drawPos = base + UP * off
        ent:SetRenderOrigin(drawPos)
        ent:SetupBones()
        ent:DrawModel()
        ent:SetRenderOrigin(nil)
        ent:SetupBones()
        Trail(drawPos)
        return
    end

    if ent.MutinyDropBounds then
        local mins, maxs = ent:GetModelBounds()
        ent:SetRenderBounds(mins, maxs)
        ent.MutinyDropBounds = nil
    end

    ent:DrawModel()

    if not st.active then return end

    local accent = AccentFor(st)
    local blink = BlinkFor(st)
    local top = base + ent:GetUp() * 34

    render.SetMaterial(GLOW)
    render.DrawSprite(top, 26 + 70 * blink, 26 + 70 * blink, Color(accent.r, accent.g, accent.b, 255))
    render.DrawSprite(top, 10, 10, Color(255, 240, 220, 200 + 55 * blink))

    local dl = DynamicLight(ent:EntIndex())
    if dl then
        dl.pos = top
        dl.r, dl.g, dl.b = accent.r, accent.g, accent.b
        dl.brightness = 1 + 3 * blink
        dl.decay = 2000
        dl.size = 260
        dl.dietime = now + 0.1
    end

    if IsValid(st.defuser) and now >= (ent.MutinyNextSpark or 0) then
        ent.MutinyNextSpark = now + math.Rand(0.25, 0.6)

        local data = EffectData()
        data:SetOrigin(base + ent:GetUp() * math.Rand(12, 28) + VectorRand() * 10)
        data:SetNormal(VectorRand():GetNormalized())
        data:SetMagnitude(1)
        data:SetScale(1)
        data:SetRadius(2)
        util.Effect("Sparks", data)
    end

    DrawHolo(ent, st, accent, HOLO_BOMB)
end

local function DrawDeviceRaw(ent)
    local now = CurTime()
    local st = LiveState(now)
    local off = N.DropOffset(now)

    if ent:GetModel() == DESK then
        DrawComputer(ent, st, off)
    else
        DrawBomb(ent, st, off)
    end
end

function N.DrawDevice(ent)
    if N.ZonesBroken then
        ent:DrawModel()
        return
    end

    local ok, err = pcall(DrawDeviceRaw, ent)

    if not ok then
        N.ZonesBroken = tostring(err)
        ErrorNoHalt("[NukeDefusal] device: " .. N.ZonesBroken .. "\n")
        ent:SetRenderOrigin(nil)
        ent:DrawModel()
    end
end

local stored = scripted_ents.GetStored("nuke_defusal_computer")
if stored and stored.t then
    stored.t.Draw = function(self) N.DrawDevice(self) end
end

for _, ent in ipairs(ents.FindByClass("nuke_defusal_computer")) do
    ent.Draw = function(self) N.DrawDevice(self) end
end

local function Landed(ground)
    if N.UI.Suppressed() then return end

    N.UI.Play("ambient/explosions/explode_9.wav", 0.75, 78)
    N.UI.Play("ambient/levels/labs/teleport_postblast_thunder1.wav", 0.55, 90)
    sound.Play("physics/metal/metal_solid_impact_hard1.wav", ground, 95, 70, 1)
    sound.Play("ambient/machines/wall_crash1.wav", ground, 110, 85, 1)
    util.ScreenShake(ground, 14, 25, 1.4, 5000)

    if N.Atmos and N.Atmos.Flash then
        local d = ground - EyePos()
        N.Atmos.Flash(1.1, math.deg(math.atan2(d.y, d.x)), 2, 0, { "ambient/explosions/exp2.wav" })
    end

    if EyePos():DistToSqr(ground) > 6000 * 6000 then return end

    local fx = EffectData()
    fx:SetOrigin(ground)
    fx:SetScale(420)
    util.Effect("ThumperDust", fx)

    local em = ParticleEmitter(ground, false)
    if not em then return end

    for i = 1, 40 do
        local a = i / 40 * TAU
        local dir = Vector(math.cos(a), math.sin(a), 0)
        local p = em:Add("particle/particle_smokegrenade", ground + dir * 40 + UP * 12)

        if p then
            p:SetVelocity(dir * math.Rand(650, 1000) + UP * math.Rand(10, 60))
            p:SetAirResistance(170)
            p:SetDieTime(math.Rand(2.5, 4))
            p:SetStartAlpha(170)
            p:SetEndAlpha(0)
            p:SetStartSize(math.Rand(50, 80))
            p:SetEndSize(math.Rand(150, 220))
            p:SetRoll(math.Rand(0, 360))
            p:SetRollDelta(math.Rand(-0.6, 0.6))
            p:SetColor(125, 115, 105)
        end
    end

    em:Finish()
end

function N:BeginLanding(pos)
    self.LiveAt = CurTime()
    self.LandPos = pos

    if not N.UI.Suppressed() then
        N.UI.Play("weapons/mortar/mortar_shell_incomming1.wav", 0.8, 92)
    end

    timer.Create("NUKEDEFUSAL.Landing", DROP_T, 1, function()
        if not self.Active then return end

        local ground = self.ZonePing and self.ZonePing.groundPos or pos
        Landed(ground)
    end)

    timer.Create("NUKEDEFUSAL.LandingSounds", DROP_T + 0.4, 1, function()
        if self.Active then N.UI.GoLiveSounds() end
    end)
end

hook.Add("HUDPaint", "NUKEDEFUSAL.Draw2DPing", Guard(function()
    if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
    if not N.Active or not N.ZonePing then return end
    if N.UI.Suppressed() then return end

    local ping = N.ZonePing
    local now = CurTime()
    if N.DropOffset(now) > 0 then return end

    local ground = ping.groundPos or ping.pos
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local distance = EntGetPos(ply):Distance(ground)
    if distance < Cfg.DefusalRadius then return end

    local screen = (ground + UP * 70):ToScreen()
    if not screen.visible then return end

    local UI = N.UI
    local ss = ScrH() / 1080
    local accent = Accent(now)
    local fade = math.Clamp((distance - Cfg.DefusalRadius) / 300, 0, 1)
    local text = math.Round(distance / 52.49) .. " m"
    local font = UI.Face("Purista", 18)
    local shade = UI.Face("Purista", 18, 400, 6)
    local x, y = screen.x, screen.y

    UI.Trefoil(x, y - 16 * ss, 11 * ss, UI.Tint(accent, fade * (0.75 + 0.25 * Blink(now))), 30)
    draw.SimpleText(text, shade, x, y + 6 * ss, UI.Tint(black, 0.8 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    draw.SimpleText(text, font, x, y + 6 * ss, UI.Tint(white, fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end))

local function DropPreview(p)
    if not p or not IsValid(p.desk) then return end

    for _, mdl in pairs(p.desk.MutinyParts or {}) do
        if IsValid(mdl) then mdl:Remove() end
    end

    p.desk:Remove()
end

DropPreview(N.DevicePreview)
N.DevicePreview = nil

local preview = {}

local function PreviewDrop(p, now)
    local k = (now - p.start) / DROP_T
    if k >= 1 or k < 0 then return 0 end

    return DROP_H * (1 - k * k)
end

local function PreviewState(p, now)
    local st = preview
    st.now = now
    st.left = math.max(0, p.impact - now)
    st.progress = p.progress

    if p.progress >= 1 then
        p.doneLeft = p.doneLeft or st.left
        st.left = p.doneLeft
    end

    st.defuser = p.working and LocalPlayer() or nil
    st.name = p.name
    st.booted = p.start + DROP_T
    st.active = true
    st.light = PREVIEW_LIGHT
    return st
end

function N:StopDevicePreview()
    local p = N.DevicePreview
    N.DevicePreview = nil
    timer.Remove("NUKEDEFUSAL.DevicePreviewLand")

    DropPreview(p)
end

function N:PreviewDevice(seconds, name)
    self:StopDevicePreview()

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local fwd = ply:EyeAngles():Forward()
    fwd.z = 0
    if fwd:LengthSqr() < 0.01 then fwd = Vector(1, 0, 0) end
    fwd:Normalize()

    local spot = ply:GetPos() + fwd * 130
    local tr = util.TraceLine({ start = spot + UP * 64, endpos = spot - UP * 400, mask = MASK_SOLID_BRUSHONLY })
    local ground = tr.Hit and tr.HitPos or spot

    local desk = ClientsideModel(DESK, RENDERGROUP_OPAQUE)
    if not IsValid(desk) then return end

    desk:SetNoDraw(true)
    desk:SetAngles(Angle(0, (ply:GetPos() - ground):Angle().y, 0))
    desk:SetPos(ground - UP * desk:OBBMins().z)

    local now = CurTime()

    N.DevicePreview = {
        desk = desk,
        ground = ground,
        start = now,
        impact = now + seconds,
        finish = now + seconds + 4,
        name = name or "",
        progress = 0,
        working = false,
    }

    timer.Create("NUKEDEFUSAL.DevicePreviewLand", DROP_T, 1, function()
        if N.DevicePreview and N.DevicePreview.desk == desk then Landed(ground) end
    end)

    if not N.UI.Suppressed() then
        N.UI.Play("weapons/mortar/mortar_shell_incomming1.wav", 0.8, 92)
    end

    return ground
end

function N.DevicePreviewProgress()
    local p = N.DevicePreview
    return p and p.progress or 0
end

function N.DevicePreviewBusy()
    local p = N.DevicePreview
    return p ~= nil and p.working
end

function N.DevicePreviewAlive()
    return N.DevicePreview ~= nil
end

hook.Add("Think", "NUKEDEFUSAL.DevicePreview", Guard(function()
    local p = N.DevicePreview
    if not p then return end

    local now = CurTime()

    if p.progress >= 1 and not p.doneAt then
        p.doneAt = now
        p.finish = math.min(p.finish, now + 6)
    end

    if now > p.finish or not IsValid(p.desk) or (p.progress < 1 and now > p.impact + 0.2) then
        N:StopDevicePreview()
        return
    end

    local ply = LocalPlayer()
    local working = false

    if IsValid(ply) and ply:Alive() and ply:KeyDown(IN_USE) and now < p.impact and now > p.start + DROP_T + BOOT then
        local center = p.desk:GetPos()
        if ply:GetPos():DistToSqr(center) < 150 * 150 then
            working = true
        end
    end

    p.working = working and p.progress < 1

    if p.working then
        p.progress = math.min(1, p.progress + FrameTime() / 14)
    end
end))

hook.Add("PostDrawOpaqueRenderables", "NUKEDEFUSAL.DevicePreview", Guard(function(depth, sky)
    if depth or sky then return end

    local p = N.DevicePreview
    if not p or not IsValid(p.desk) then return end

    local now = CurTime()
    DrawComputer(p.desk, PreviewState(p, now), PreviewDrop(p, now))
end))

