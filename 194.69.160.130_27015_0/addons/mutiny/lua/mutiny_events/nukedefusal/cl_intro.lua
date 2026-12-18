-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/cl_intro.lua
local N = NUKEDEFUSAL
local Cfg = N.Config
local Col = Cfg.Colors
local P = Cfg.Prelude
local UI = N.UI

local E = P.ease or 0
local LCD = "DSEG14 Modern"
local GLYPHS = "0123456789ABCDEFKNUX$%*+/<>=?!@&^|~-:"
local WORDS = { "NUCLEAR", "LAUNCH", "ARMED", "88:88", "DEVICE", "ONLINE", "DETECTED", "00:00", "$$$$", "KILL", "CORE" }
local DIGITS = "0123456789"
local LOCK = 5.5
local SIREN = "nukedefusal/countdown_start.wav"
local THUMPS = { "ambient/atmosphere/cave_hit1.wav", "ambient/atmosphere/cave_hit2.wav", "ambient/atmosphere/cave_hit3.wav", "ambient/atmosphere/cave_hit4.wav", "ambient/atmosphere/cave_hit5.wav", "ambient/atmosphere/cave_hit6.wav" }
local BOOMS = { "ambient/explosions/explode_3.wav", "ambient/explosions/explode_8.wav", "ambient/levels/streetwar/building_rubble2.wav", "ambient/levels/streetwar/building_rubble4.wav" }
local CRUNCH = { "ambient/levels/labs/electric_explosion1.wav", "ambient/levels/labs/electric_explosion2.wav", "ambient/levels/labs/electric_explosion3.wav", "ambient/levels/labs/electric_explosion4.wav", "ambient/levels/labs/electric_explosion5.wav" }
local SCAN = { "npc/scanner/scanner_electric1.wav", "npc/scanner/scanner_electric2.wav", "npc/scanner/combat_scan1.wav", "npc/scanner/combat_scan3.wav", "npc/scanner/scanner_scan4.wav" }
local KEYS = { "ambient/machines/keyboard_fast1_1second.wav", "ambient/machines/keyboard_fast2_1second.wav", "ambient/machines/keyboard_fast3_1second.wav" }

local Hash = UI.Hash
local screenGrab = CreateMaterial("mutiny_nuke_screen", "UnlitGeneric", { ["$basetexture"] = "_rt_FullFrameFB", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$ignorez"] = "1" })
local screenAdd = CreateMaterial("mutiny_nuke_screen_add", "UnlitGeneric", { ["$basetexture"] = "_rt_FullFrameFB", ["$vertexcolor"] = "1", ["$additive"] = "1", ["$ignorez"] = "1" })
local grade = {}

local white = Color(255, 255, 255)
local soft = Color(214, 214, 214)
local muted = Color(150, 150, 150)
local red = Color(255, 40, 28)
local hot = Color(255, 226, 212)

local S

local function Atmos()
    return N.Atmos
end

local function Pick(list)
    return list[math.random(#list)]
end

local function Ramp(t, a, b)
    return math.Clamp((t - a) / (b - a), 0, 1)
end

local function Smooth(t, a, b)
    local k = Ramp(t, a, b)
    return k * k * (3 - 2 * k)
end

local function Lerp2(k, a, b)
    return a + (b - a) * k
end

local function Loop(path, volume, pitch)
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end

    local patch = CreateSound(ply, path)
    if patch then
        patch:PlayEx(volume, pitch)
    end

    return patch
end

local function Fade(patch, seconds)
    if patch then
        patch:FadeOut(seconds or 0.5)
    end
end

local function Kill(patch)
    if patch then
        patch:Stop()
    end
end

local function Shake(amount, seconds)
    local ply = LocalPlayer()
    if not IsValid(ply) or UI.Suppressed() then return end

    util.ScreenShake(ply:GetPos(), amount, 60, seconds or 0.5, 300)
end

local function Siren()
    if UI.Suppressed() then return end
    surface.PlaySound(SIREN)
end

local function Flash(power, yaw, pitch, hue)
    local A = Atmos()
    if A and A.Flash and not UI.Suppressed() then
        A.Flash(power, yaw, pitch, hue)
    end
end

local function SiteYaw()
    local A = Atmos()
    local pos = A and A.SitePos and A.SitePos()
    if not pos then return nil end

    local d = pos - EyePos()
    return math.deg(math.atan2(d.y, d.x))
end

local function Escalation(T)
    if T < E then
        return 0.15 * Smooth(T, 0, E)
    end

    local main = math.Clamp((T - E) / math.max(P.buildup - E, 1), 0, 1)
    return E > 0 and (0.15 + 0.85 * main) or main
end

local function Thumps()
    local list = {}
    local t = math.max(5, E * 0.35)

    while t < P.buildup - 3 do
        list[#list + 1] = t
        local e = Escalation(t) ^ 1.4
        t = t + Lerp2(e, E > 0 and 9 or 7, 0.7)
    end

    return list
end

local function Cues()
    local B = P.buildup
    local storm = P.stormAt
    local reveal = P.revealAt
    local arming = P.armingAt
    local list = {
        { at = 0.4, fn = function() UI.Play("ambient/levels/prison/radio_random3.wav", E > 0 and 0.18 or 0.3, 90) end },
        { at = E + 0.9, fn = function() UI.Play("npc/overwatch/cityvoice/fcitadel_1minutetosingularity.wav", 0.3, 92) end },
        { at = 2.2, fn = function() UI.Play("ambient/atmosphere/terrain_rumble1.wav", E > 0 and 0.2 or 0.35, 90) end },
        { at = E + 7.5, fn = function() UI.Play("ambient/levels/streetwar/heli_distant1.wav", 0.35, 100) end },
        { at = E + 14, fn = function() UI.Play("npc/turret_floor/ping.wav", 0.18, 95) end },
        { at = E + 24, fn = function() UI.Play("ambient/levels/streetwar/city_riot1.wav", 0.18, 95) end },
        { at = E + 29.6, fn = function() UI.Play("ambient/levels/prison/radio_random8.wav", 0.35, 95) end },
        { at = E + 30.2, fn = function() UI.Play("npc/overwatch/cityvoice/fcitadel_30sectosingularity.wav", 0.4, 96) end },
        { at = E + 36, fn = function() UI.Play("npc/turret_floor/ping.wav", 0.28, 105) end },
        { at = E + 38, fn = function() UI.Play(Pick(BOOMS), 0.45, 60) Shake(2, 0.8) Flash(1, nil, 3) end },
        { at = E + 40, fn = Siren },
        { at = E + 43.5, fn = function() UI.Play("ambient/levels/streetwar/city_scream3.wav", 0.2, 100) end },
        { at = E + 44.7, fn = function() UI.Play("ambient/levels/prison/radio_random12.wav", 0.4, 100) end },
        { at = E + 45.2, fn = function() UI.Play("npc/overwatch/cityvoice/fcitadel_15sectosingularity.wav", 0.5, 100) end },
        { at = E + 47, fn = function() UI.Play(Pick(BOOMS), 0.55, 55) Shake(3, 0.9) Flash(1.1, nil, 3) end },
        { at = E + 48, fn = function() UI.Play("npc/turret_floor/ping.wav", 0.4, 115) end },
        { at = E + 50.2, fn = function() UI.Play("npc/overwatch/cityvoice/fcitadel_10sectosingularity.wav", 0.6, 104) end },
        { at = E + 54, fn = function() UI.Play("npc/turret_floor/ping.wav", 0.5, 125) end },
        { at = E + 55.2, fn = function() UI.Play("npc/env_headcrabcanister/incoming.wav", 0.7, 100) end },
        { at = B - 3, fn = function()
            Fade(S.rumble, 0.3)
            Kill(S.whine)
            S.rumble, S.whine = nil, nil
            UI.Play("ambient/energy/powerdown2.wav", 0.9, 100)
            Shake(5, 1.2)
        end },
        { at = B - 1.6, fn = function() UI.Play("ambient/levels/labs/teleport_preblast_suckin1.wav", 0.8, 100) end },
        { at = storm, fn = function()
            UI.Play("ambient/energy/whiteflash.wav", 0.9, 100)
            UI.Play("ambient/machines/teleport1.wav", 0.7, 100)
            UI.Play(Pick(CRUNCH), 0.7, 100)
            Shake(6, 0.8)
            Flash(1.4, nil, 4, 1)
            S.hitAt = CurTime()
            S.stormLoop = Loop("ambient/levels/labs/teleport_active_loop1.wav", 0.35, 125)
            S.stormHum = Loop("ambient/energy/electric_loop.wav", 0.3, 90)
        end },
        { at = reveal - 3.5, fn = function() UI.Play("ambient/levels/labs/teleport_winddown1.wav", 0.6, 100) end },
        { at = reveal - 2.6, fn = function() UI.Play("ambient/levels/citadel/zapper_warmup1.wav", 0.55, 100) end },
        { at = reveal - 1.4, fn = function() UI.Play("ambient/levels/labs/teleport_preblast_suckin1.wav", 0.75, 105) end },
        { at = reveal - 0.3, fn = function()
            Kill(S.stormLoop)
            Kill(S.stormHum)
            S.stormLoop, S.stormHum = nil, nil
        end },
        { at = reveal, fn = function()
            UI.Play("ambient/levels/labs/teleport_postblast_thunder1.wav", 0.9, 100)
            UI.Play("ambient/machines/thumper_hit.wav", 0.6, 80)
            UI.Play("ambient/explosions/exp2.wav", 0.45, 70)
            Shake(5, 0.9)
            Flash(1.3, nil, 4)
            if not UI.Suppressed() then
                S.drone = Loop("ambient/levels/citadel/citadel_drone_loop2.wav", 0.05, 100)
            end
        end },
        { at = reveal + 2.2, fn = function() UI.Play("buttons/latchunlocked2.wav", 0.6, 100) Shake(2, 0.3) end },
        { at = reveal + 2.5, fn = function() UI.Play("buttons/combine_button5.wav", 0.5, 100) end },
        { at = reveal + LOCK, fn = function()
            UI.Play("ambient/levels/labs/coinslot1.wav", 0.8, 100)
            UI.Play("ambient/machines/thumper_hit.wav", 0.75, 100)
            Shake(4, 0.6)
            Flash(1.3, SiteYaw(), 3)
        end },
        { at = reveal + 6.5, fn = function() UI.Play("ambient/machines/keyboard_slow_1second.wav", 0.5, 110) end },
        { at = reveal + 7.0, fn = function() UI.Play("npc/attack_helicopter/aheli_charge_up.wav", 0.5, 100) end },
    }

    if E > 0 then
        list[#list + 1] = { at = E * 0.3, fn = function() UI.Play("ambient/levels/prison/radio_random1.wav", 0.18, 92) end }
        list[#list + 1] = { at = E * 0.5, fn = function() UI.Play("ambient/levels/streetwar/heli_distant1.wav", 0.2, 92) end }
        list[#list + 1] = { at = E * 0.72, fn = function() UI.Play("ambient/levels/prison/radio_random5.wav", 0.22, 95) end }
        list[#list + 1] = { at = E * 0.85, fn = function() UI.Play("ambient/atmosphere/terrain_rumble1.wav", 0.3, 92) end }
    end

    if P.arming > 0 then
        list[#list + 1] = { at = arming, fn = function()
            UI.Banner()
            Siren()
        end }

        for i = 1, math.min(4, math.floor(P.arming)) do
            local at = arming + P.arming - i
            list[#list + 1] = { at = at, fn = function() UI.Play("buttons/blip1.wav", 0.45, 110 + (4 - i) * 8) end }
        end
    end

    table.sort(list, function(a, b) return a.at < b.at end)

    return list
end

function N:BeginIntro(start, initiator, preview)
    self:EndIntro()

    S = {
        start = start,
        preview = preview == true,
        initiator = initiator or "",
        cues = Cues(),
        cue = 1,
        thumps = Thumps(),
        thump = 1,
        thumpAt = -10,
        hitAt = -10,
        nextGlitch = E + 22,
        glitchUntil = -1,
        nextKeys = 0,
        nextScan = 0,
        nextCrunch = 0,
        nextTick = 0,
        locked = 0,
    }

    local T = CurTime() - start

    while S.cue <= #S.cues and S.cues[S.cue].at < T - 2 do
        S.cue = S.cue + 1
    end

    while S.thump <= #S.thumps and S.thumps[S.thump] < T - 1 do
        S.thump = S.thump + 1
    end

    self.ArmedAt = start + P.total
    self.Intro = S

    if P.arming > 0 and T >= P.armingAt then
        UI.Banner()
    end
end

function N:EndIntro()
    if not S then return end

    for _, key in ipairs({ "rumble", "whine", "stormLoop", "stormHum" }) do
        Kill(S[key])
    end

    Fade(S.drone, 1.6)

    if IsValid(self.EncryptedPanel) then
        self.EncryptedPanel:Remove()
    end

    self.EncryptedPanel = nil
    self.Intro = nil
    S = nil
end

function N:SetReveal(name, reward, armedAt)
    self.SiteName = name
    self.RevealReward = reward
    self.ArmedAt = armedAt

    if S then
        S.reveal = { name = name, reward = reward, armedAt = armedAt }
    end
end

local function RandomGlyphs(n, seed)
    local out = {}

    for i = 1, n do
        local k = math.floor(Hash(seed + i * 1.7, seed * 0.13) * #GLYPHS) + 1
        out[i] = string.sub(GLYPHS, k, k)
    end

    return table.concat(out)
end

local function BuildStorm(w, h)
    local font = UI.Face(LCD, 17)
    surface.SetFont(font)
    local cw, ch = surface.GetTextSize("8")
    cw, ch = math.max(cw, 6), math.max(ch, 10)

    local st = { font = font, cw = cw, ch = ch, cols = {}, rows = {}, frags = {}, flyers = {}, nextFrag = 0 }
    local band = math.floor(w * 0.085)
    local step = math.floor(cw * 1.5)
    local n = math.max(3, math.floor(band / step))

    for side = 0, 1 do
        for i = 1, n do
            local x = side == 0 and (8 + (i - 1) * step) or (w - 8 - cw - (i - 1) * step)
            st.cols[#st.cols + 1] = {
                x = x,
                depth = (i - 1) / n,
                y = math.Rand(-h * 0.5, h * 1.2),
                speed = math.Rand(260, 780) * (math.random() < 0.75 and 1 or -1),
                len = math.random(5, 15),
                seed = math.random(1, 997),
            }
        end
    end

    local tape = {}
    for i = 1, 4096 do
        local k = math.random(#GLYPHS)
        tape[i] = string.sub(GLYPHS, k, k)
    end
    st.tape = table.concat(tape)

    local line = math.floor(ch * 1.3)

    for side = 0, 1 do
        for i = 1, 2 do
            local y = side == 0 and (8 + (i - 1) * line) or (h - 8 - ch - (i - 1) * line)
            st.rows[#st.rows + 1] = {
                y = y,
                depth = (i - 1) / 2,
                off = math.random(1, 3000),
                x = 0,
                speed = math.Rand(120, 480) * (math.random() < 0.5 and -1 or 1),
            }
        end
    end

    st.chars = math.ceil(w / cw) + 4

    local sizes = { 64, 88, 120 }

    for i = 1, 11 do
        local k = math.random(#GLYPHS)
        local size = sizes[math.random(#sizes)]
        st.flyers[i] = {
            x = math.random(0, w),
            y = math.random(0, h),
            vx = math.Rand(-1, 1) * math.Rand(400, 1300),
            vy = math.Rand(-1, 1) * math.Rand(300, 900),
            size = size,
            glyph = string.sub(GLYPHS, k, k),
            spin = math.Rand(2, 8),
        }
    end

    return st
end

local function Outside(x, y, w, h)
    local dx = (x - w * 0.5) / (w * 0.36)
    local dy = (y - h * 0.5) / (h * 0.36)
    return dx * dx + dy * dy > 1
end

local function DrawStorm(st, w, h, T, dt)
    local storm = T - P.stormAt
    local collapse = Ramp(T, P.total - 0.9, P.total - 0.1)
    local calm = Smooth(T, P.revealAt - 0.6, P.revealAt + 0.6)
    local gather = Ramp(T, P.revealAt - 1.75, P.revealAt - 1.0)
    local grow = Smooth(storm, 0, 0.7) * (1 - 0.45 * calm) * (1 - collapse)
    local flashy = UI.Flashy()
    local real = RealTime()
    local beat = storm / 0.42
    local pulse = flashy and math.max(0, 1 - (beat - math.floor(beat)) / 0.22) or 0
    local slot = math.floor(real * 14)

    if flashy and S.hitAt and CurTime() - S.hitAt < 0.35 then
        local k = 1 - (CurTime() - S.hitAt) / 0.35
        surface.SetDrawColor(255, 70, 50, 45 * k)
        surface.DrawRect(0, 0, w, h)
    end

    surface.SetFont(st.font)

    for _, c in ipairs(st.cols) do
        if c.depth < grow then
            c.y = c.y + c.speed * dt

            local span = (c.len + 2) * st.ch

            if c.speed > 0 and c.y > h + span then c.y = -st.ch end
            if c.speed < 0 and c.y < -span then c.y = h + st.ch end

            local dir = c.speed > 0 and -1 or 1
            local edge = 1 - c.depth / math.max(grow, 0.01) * 0.5

            for k = 0, c.len - 1 do
                local y = c.y + dir * k * st.ch

                if y > -st.ch and y < h then
                    local g = math.floor(Hash(c.seed + k, slot + k) * #GLYPHS) + 1
                    local fade = (1 - k / c.len) * edge
                    local a = (0.25 + 0.55 * fade + 0.3 * pulse) * 255

                    if k == 0 then
                        surface.SetTextColor(hot.r, hot.g, hot.b, math.min(255, a + 40))
                    else
                        surface.SetTextColor(red.r, red.g + 40 * pulse, red.b + 30 * pulse, math.min(255, a))
                    end

                    surface.SetTextPos(c.x, y)
                    surface.DrawText(string.sub(GLYPHS, g, g))
                end
            end
        end
    end

    local tapeLen = #st.tape

    for _, r in ipairs(st.rows) do
        if r.depth < grow then
            r.x = r.x + r.speed * dt

            if r.x > st.cw then
                r.x = r.x - st.cw
                r.off = r.off - 1
            elseif r.x < -st.cw then
                r.x = r.x + st.cw
                r.off = r.off + 1
            end

            if Hash(r.y, slot) < 0.2 then
                r.off = r.off + math.random(-40, 40)
            end

            local off = ((r.off - 1) % (tapeLen - st.chars - 1)) + 1
            local a = (0.3 + 0.35 * (1 - r.depth) + 0.3 * pulse) * 255

            surface.SetTextColor(red.r, red.g + 30 * pulse, red.b + 20 * pulse, math.min(255, a))
            surface.SetTextPos(r.x - st.cw * 2, r.y)
            surface.DrawText(string.sub(st.tape, off, off + st.chars))
        end
    end

    if T < P.total - 1.2 and real >= st.nextFrag then
        st.nextFrag = real + math.Rand(0.025, 0.07) * (1 + 1.5 * calm)

        if #st.frags < 16 then
            for attempt = 1, 6 do
                local x, y = math.Rand(0, w * 0.92), math.Rand(0, h * 0.94)

                if Outside(x, y, w, h) then
                    local text = math.random() < 0.3 and Pick(WORDS) or RandomGlyphs(math.random(3, 9), math.random(1, 9999))
                    st.frags[#st.frags + 1] = { x = x, y = y, text = text, size = ({ 16, 22, 30 })[math.random(3)], dies = real + math.Rand(0.08, 0.35), white = math.random() < 0.25 }
                    break
                end
            end
        end
    end

    for i = #st.frags, 1, -1 do
        local f = st.frags[i]

        if real > f.dies then
            table.remove(st.frags, i)
        else
            local a = f.white and 0.9 or (0.55 + 0.35 * pulse)
            draw.SimpleText(f.text, UI.Face(LCD, f.size), f.x, f.y, UI.Tint(f.white and hot or red, a * (1 - collapse)), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    local cx, cy = w * 0.5, h * 0.25

    for i, f in ipairs(st.flyers) do
        if gather > 0 then
            f.vx = f.vx + (cx - f.x) * dt * 7 * gather
            f.vy = f.vy + (cy - f.y) * dt * 7 * gather
        end

        f.x = f.x + f.vx * dt
        f.y = f.y + f.vy * dt

        if f.x < -150 then f.x, f.vx = w + 150, -math.abs(f.vx) end
        if f.x > w + 150 then f.x, f.vx = -150, math.abs(f.vx) end
        if f.y < -150 then f.y, f.vy = h + 150, -math.abs(f.vy) end
        if f.y > h + 150 then f.y, f.vy = -150, math.abs(f.vy) end

        if Hash(i, math.floor(real * f.spin)) < 0.3 then
            local k = math.random(#GLYPHS)
            f.glyph = string.sub(GLYPHS, k, k)
        end

        local a = 0.5 * math.min(grow * 2, 1) * (1 - gather)

        if a > 0.01 then
            draw.SimpleText(f.glyph, UI.Face(LCD, f.size, 400, 10), f.x, f.y, UI.Tint(red, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(f.glyph, UI.Face(LCD, f.size), f.x, f.y, UI.Tint(pulse > 0.5 and hot or red, a * 0.9), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    if flashy and pulse > 0 and grow > 0.2 then
        local t = math.max(2, math.Round(3 * UI.Scale()))
        surface.SetDrawColor(red.r, red.g, red.b, 190 * pulse * grow * (1 - 0.5 * calm))
        surface.DrawRect(0, 0, w, t)
        surface.DrawRect(0, h - t, w, t)
        surface.DrawRect(0, 0, t, h)
        surface.DrawRect(w - t, 0, t, h)
    end
end

local function Odometer(text, locked, slot)
    local out = {}
    local digit = 0

    for i = 1, #text do
        local ch = string.sub(text, i, i)

        if string.find(DIGITS, ch, 1, true) then
            digit = digit + 1

            if digit > locked then
                local k = math.floor(Hash(i * 3.1, slot) * 10) + 1
                ch = string.sub(DIGITS, k, k)
            end
        end

        out[i] = ch
    end

    return table.concat(out)
end

local function CountDigits(text)
    local n = 0

    for i = 1, #text do
        if string.find(DIGITS, string.sub(text, i, i), 1, true) then n = n + 1 end
    end

    return n
end

local shadow = Color(0, 0, 0)

local function Shade(text, family, px, x, y, ax, ay, alpha)
    local font = UI.Face(family, px, 400, 10)
    local c = UI.Tint(shadow, 0.85 * alpha)
    local dy = 2 * UI.Scale()

    draw.SimpleText(text, font, x, y + dy, c, ax, ay)
    draw.SimpleText(text, font, x, y + dy, c, ax, ay)
end

local TITLE = "NUCLEAR LAUNCH DETECTED"
local COALESCE = 1.75

local function TitleLayout(w, h)
    if S.title and S.title.w == w then return S.title end

    local font = UI.Face("Bebas Neue", 60)
    surface.SetFont(font)
    local total = surface.GetTextSize(TITLE)
    local x0 = w * 0.5 - total * 0.5
    local start = P.revealAt - COALESCE
    local lay = { w = w, chars = {} }
    local n = 0

    for i = 1, #TITLE do
        local ch = string.sub(TITLE, i, i)

        if ch ~= " " then
            n = n + 1

            local px = i > 1 and surface.GetTextSize(string.sub(TITLE, 1, i - 1)) or 0
            local cw = surface.GetTextSize(ch)
            local side = math.random(4)
            local sx, sy

            if side == 1 then
                sx, sy = math.Rand(0, w * 0.1), math.Rand(0, h)
            elseif side == 2 then
                sx, sy = math.Rand(w * 0.9, w), math.Rand(0, h)
            elseif side == 3 then
                sx, sy = math.Rand(0, w), math.Rand(0, h * 0.06)
            else
                sx, sy = math.Rand(0, w), math.Rand(h * 0.94, h)
            end

            lay.chars[#lay.chars + 1] = {
                ch = ch,
                x = x0 + px,
                cw = cw,
                sx = sx,
                sy = sy,
                ts = start + (n - 1) * 0.022 + math.Rand(0, 0.12),
                dur = math.Rand(0.95, 1.15),
                curve = math.Rand(-180, 180),
                seed = math.random(1, 997),
                idx = n,
            }
        end
    end

    S.title = lay
    return lay
end

local function Coalesce(w, h, T, ty, alpha)
    local ss = UI.Scale()
    local lay = TitleLayout(w, h)
    local font = UI.Face("Bebas Neue", 60)
    local glow = UI.Face("Bebas Neue", 60, 400, 12)
    local shade = UI.Face("Bebas Neue", 60, 400, 10)
    local slot = math.floor(RealTime() * 20)

    for _, c in ipairs(lay.chars) do
        local k = (T - c.ts) / c.dur

        if k >= 1 then
            local landedAt = c.ts + c.dur

            if not c.landed then
                c.landed = true

                if T - landedAt < 0.3 and c.idx % 2 == 0 then
                    UI.Play("buttons/blip1.wav", 0.16, 115 + c.idx * 3)
                end
            end

            local pop = math.max(0, 1 - (T - landedAt) / 0.35)
            local sc = UI.Tint(shadow, 0.85 * alpha)

            draw.SimpleText(c.ch, shade, c.x, ty + 2 * ss, sc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(c.ch, shade, c.x, ty + 2 * ss, sc, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(c.ch, glow, c.x, ty, UI.Mix(red, hot, pop, (0.55 + 0.45 * pop) * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(c.ch, font, c.x, ty, UI.Mix(white, hot, pop, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        elseif k > 0 then
            local e = k * k * (3 - 2 * k)
            local x = c.sx + (c.x + c.cw * 0.5 - c.sx) * e + math.sin(k * math.pi) * c.curve * ss
            local y = c.sy + (ty - c.sy) * e
            local g = math.floor(Hash(c.seed, slot + c.seed) * #GLYPHS) + 1
            local glyph = string.sub(GLYPHS, g, g)
            local size = math.floor((24 + 32 * e) / 4) * 4

            draw.SimpleText(glyph, UI.Face(LCD, size, 400, 8), x, y, UI.Tint(red, 0.55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(glyph, UI.Face(LCD, size), x, y, UI.Tint(k > 0.8 and hot or red, 0.95), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

local function DrawReveal(w, h, T)
    local ss = UI.Scale()
    local r = T - P.revealAt
    local out = 1 - Ramp(r, P.reveal - 0.5, P.reveal)
    local cx = w * 0.5
    local top = h * 0.25

    Coalesce(w, h, T, top, out)

    local alpha = Smooth(r, -0.2, 0.35) * out

    if alpha <= 0.01 then return end

    local slot = math.floor(RealTime() * 24)
    local reveal = S.reveal

    if r >= 2.5 then
        local money = UI.Money(reveal and reveal.reward or Cfg.DefusalReward)
        local digits = CountDigits(money)
        local lockProg = Ramp(r, 2.6, LOCK)
        local locked = math.floor(lockProg * digits + 0.0001)

        if locked > S.locked then
            S.locked = locked
            if locked < digits then UI.Play("npc/turret_floor/click1.wav", 0.45, 100 + locked * 6) end
        end

        if lockProg < 1 and RealTime() >= S.nextTick then
            S.nextTick = RealTime() + 0.11
            UI.Play("buttons/blip2.wav", 0.22, 130 + locked * 5)
        end

        local sign, figures = string.match(money, "^(%D*)(.-)$")
        local text = Odometer(figures, locked, slot)
        local lockedAll = lockProg >= 1
        local punch = lockedAll and math.max(0, 1 - (r - LOCK) / 0.4) or 0
        local my = top + 104 * ss
        local amber = Col.Hazard
        local col = lockedAll and UI.Mix(amber, white, punch, alpha) or UI.Mix(red, amber, lockProg, alpha)
        local lcdFont = UI.Face(LCD, 54)
        local signFont = UI.Face("Bebas Neue", 60)

        surface.SetFont(lcdFont)
        local lw = surface.GetTextSize(string.gsub(figures, "%d", "8"))
        surface.SetFont(signFont)
        local sw = sign ~= "" and surface.GetTextSize(sign) or 0
        local gap = sign ~= "" and 8 * ss or 0
        local lx = cx - (sw + gap + lw) * 0.5

        Shade("DEFUSAL REWARD", "Purista", 18, cx, top + 52 * ss, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, alpha)
        draw.SimpleText("DEFUSAL REWARD", UI.Face("Purista", 18), cx, top + 52 * ss, UI.Tint(amber, 0.95 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if sign ~= "" then
            Shade(sign, "Bebas Neue", 60, lx, my + 2 * ss, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, alpha)
            draw.SimpleText(sign, signFont, lx, my + 2 * ss, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        Shade(text, LCD, 54, lx + sw + gap, my, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, alpha)
        UI.Glowing(text, LCD, 54, lx + sw + gap, my, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, lockedAll and (0.5 + 0.5 * punch) or 0.3, 10)
    end

    if r >= 6.5 then
        local by = top + 166 * ss
        local site = string.upper(reveal and reveal.name or "Unknown")
        local typed = Ramp(r, 6.5, 7.6)
        local shown = string.sub(site, 1, math.floor(#site * typed + 0.5))
        local siteFont = UI.Face("Bebas Neue", 34)
        local labelFont = UI.Face("Purista", 18)
        local clockFont = UI.Face(LCD, 24)
        local armedAt = reveal and reveal.armedAt or (S.start + P.total)
        local clock = UI.Clock(armedAt + Cfg.DefusalTime - CurTime())
        local label = "Detonation in"
        local iconW = 30 * ss

        surface.SetFont(siteFont)
        local siteW = surface.GetTextSize(site)
        surface.SetFont(labelFont)
        local labelW = surface.GetTextSize(label)
        surface.SetFont(clockFont)
        local clockW = surface.GetTextSize(clock)

        local spacer = 34 * ss
        local total = iconW + siteW + spacer + labelW + 10 * ss + clockW
        local x = cx - total * 0.5

        UI.Trefoil(x + 12 * ss, by, 12 * ss, UI.Tint(red, alpha), 30)
        Shade(shown, "Bebas Neue", 34, x + iconW, by, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, alpha)
        draw.SimpleText(shown, siteFont, x + iconW, by, UI.Tint(white, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if r >= 7.8 then
            local lx = x + iconW + siteW + spacer
            local k = alpha * Smooth(r, 7.8, 8.2)

            Shade(label, "Purista", 18, lx, by, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, k)
            draw.SimpleText(label, labelFont, lx, by, UI.Tint(soft, k), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            Shade(clock, LCD, 24, lx + labelW + 10 * ss, by, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, k)
            UI.Glowing(clock, LCD, 24, lx + labelW + 10 * ss, by, UI.Tint(Col.Hazard, k), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 0.35, 6)
        end
    end
end

local function Loops(T)
    local e = Escalation(T)

    if UI.Suppressed() then
        for _, key in ipairs({ "rumble", "whine", "drone" }) do
            Kill(S[key])
            S[key] = nil
        end

        return
    end

    if S.drone and T >= P.revealAt then
        S.drone:ChangeVolume(Lerp2(Ramp(T, P.revealAt, P.revealAt + 1.5), 0.05, 0.35), 0.2)
    end

    if T < P.buildup - 3 then
        if T >= 2 and not S.rumble then
            S.rumble = Loop("ambient/atmosphere/city_rumble_loop1.wav", 0.04, 90)
        end

        if S.rumble then
            S.rumble:ChangeVolume(Lerp2(e, 0.04, 0.45), 0.25)
            S.rumble:ChangePitch(Lerp2(e, 90, 120), 0.25)
        end

        if T >= E + 46 and not S.whine then
            S.whine = Loop("ambient/energy/force_field_loop1.wav", 0.05, 60)
        end

        if S.whine then
            S.whine:ChangeVolume(Lerp2(Ramp(T, E + 46, E + 57), 0.05, 0.32), 0.2)
            S.whine:ChangePitch(Lerp2(Ramp(T, E + 46, E + 57), 60, 170), 0.2)
        end
    end
end

local function Think()
    if not S then return end

    local now = CurTime()
    local T = now - S.start

    if T >= P.total + (S.preview and 0 or 1.5) then
        local preview = S.preview
        N:EndIntro()

        if preview then
            N:PreviewLiveSim()
        end

        return
    end

    while S.cue <= #S.cues and S.cues[S.cue].at <= T do
        local cue = S.cues[S.cue]
        S.cue = S.cue + 1

        if T - cue.at < 2 then
            cue.fn()
        end
    end

    Loops(T)

    local e = Escalation(T)

    if T < P.buildup then
        while S.thump <= #S.thumps and S.thumps[S.thump] <= T do
            local at = S.thumps[S.thump]
            S.thump = S.thump + 1

            if T - at < 1 then
                S.thumpAt = now
                UI.Play(Pick(THUMPS), Lerp2(e, E > 0 and 0.15 or 0.25, 0.85), math.random(70, 100))
                Shake(Lerp2(e, E > 0 and 0.3 or 0.5, 4), 0.5)

                local A = Atmos()
                if A and A.Thump then A.Thump(e, T) end
            end
        end

        if T >= S.nextGlitch then
            S.glitchUntil = now + Lerp2(e, 0.04, 0.14)
            S.nextGlitch = T + Lerp2(e ^ 1.5, 10, 1.1) * math.Rand(0.6, 1.4)
        end
    elseif T < P.revealAt then
        if now >= S.nextKeys then
            S.nextKeys = now + 1
            UI.Play(Pick(KEYS), 0.4, math.random(100, 135))
        end

        if now >= S.nextScan then
            S.nextScan = now + math.Rand(0.5, 1.1)
            UI.Play(Pick(SCAN), 0.3, math.random(90, 120))
        end

        if now >= S.nextCrunch then
            S.nextCrunch = now + math.Rand(1.8, 3.2)
            UI.Play(Pick(CRUNCH), 0.35, math.random(90, 110))
            Shake(1.5, 0.3)
            S.glitchUntil = now + 0.1
        end
    elseif T < P.armingAt then
        local r = T - P.revealAt

        if (r > 2.1 and r < 2.25) or (r > LOCK and r < LOCK + 0.15) then
            S.glitchUntil = now + 0.12
        end
    end
end

local function ScreenEffects()
    if not S or UI.Suppressed() then return end

    local now = CurTime()
    local T = now - S.start
    local w, h = ScrW(), ScrH()
    local e = Escalation(T)
    local thump = math.exp(-(now - S.thumpAt) * 3.5)
    local A = Atmos()
    local flash = A and math.min(A.flash or 0, 1) or 0

    if T < P.buildup then
        local drop = Ramp(T, P.buildup - 3, P.buildup - 2.6)
        grade["$pp_colour_addr"] = 0.04 * e * thump
        grade["$pp_colour_addg"] = 0
        grade["$pp_colour_addb"] = 0
        grade["$pp_colour_brightness"] = -0.03 * e - 0.1 * drop + 0.035 * flash
        grade["$pp_colour_contrast"] = 1 + 0.18 * e
        grade["$pp_colour_colour"] = 1 - 0.3 * e
        grade["$pp_colour_mulr"] = 0.1 * e
        grade["$pp_colour_mulg"] = 0
        grade["$pp_colour_mulb"] = 0
        DrawColorModify(grade)
    elseif T < P.armingAt then
        local since = T - P.revealAt - LOCK
        local gold = since > 0 and math.max(0, 1 - since / 0.5) or 0
        local storm = T < P.revealAt and (1 - Ramp(T, P.revealAt - 3, P.revealAt)) or 0
        grade["$pp_colour_addr"] = 0.08 * gold
        grade["$pp_colour_addg"] = 0.05 * gold
        grade["$pp_colour_addb"] = 0
        grade["$pp_colour_brightness"] = -0.05 * (1 - gold) - 0.04 * storm + 0.03 * flash
        grade["$pp_colour_contrast"] = 1.1 + 0.06 * storm
        grade["$pp_colour_colour"] = 0.9 - 0.2 * storm
        grade["$pp_colour_mulr"] = 0.08 * storm
        grade["$pp_colour_mulg"] = 0
        grade["$pp_colour_mulb"] = 0
        DrawColorModify(grade)
    end

    if now < S.glitchUntil and UI.Flashy() and T < P.armingAt then
        local slot = math.floor(RealTime() * 40)
        local shift = Lerp2(e, 3, 10) * (T >= P.stormAt and 1.4 or 1)

        render.UpdateScreenEffectTexture()
        cam.Start2D()
            surface.SetDrawColor(0, 0, 0, 255)
            surface.DrawRect(0, 0, w, h)
            surface.SetMaterial(screenAdd)
            surface.SetDrawColor(255, 0, 0, 255)
            surface.DrawTexturedRect(-shift, 0, w, h)
            surface.SetDrawColor(0, 255, 0, 255)
            surface.DrawTexturedRect(0, 0, w, h)
            surface.SetDrawColor(0, 0, 255, 255)
            surface.DrawTexturedRect(shift, 0, w, h)

            surface.SetMaterial(screenGrab)
            surface.SetDrawColor(255, 255, 255, 255)

            for i = 1, 2 do
                local y = math.floor(Hash(i, slot) * h)
                local bh = math.floor(h * (0.008 + 0.03 * Hash(i + 3, slot)))
                local dx = (Hash(i + 6, slot) - 0.5) * w * 0.08 * (1 + e)
                surface.DrawTexturedRectUV(dx, y, w, bh, 0, y / h, 1, (y + bh) / h)
            end
        cam.End2D()
    end
end

local function HudLayer()
    if not S or UI.Suppressed() then return end

    local T = CurTime() - S.start
    if T < P.stormAt or T >= P.armingAt then return end

    local w, h = ScrW(), ScrH()
    local dt = math.min(FrameTime(), 0.1)

    S.storm = S.storm or BuildStorm(w, h)
    DrawStorm(S.storm, w, h, T, dt)

    if T >= P.revealAt - COALESCE - 0.1 then
        DrawReveal(w, h, T)
    end
end

local function Guard(fn)
    return function(...)
        if N.IntroBroken then return end

        local ok, err = pcall(fn, ...)

        if not ok then
            N.IntroBroken = tostring(err)
            ErrorNoHalt("[NukeDefusal] intro: " .. N.IntroBroken .. "\n")
            N:EndIntro()
        end
    end
end

N.IntroBroken = nil

hook.Add("Think", "NUKEDEFUSAL.Intro", Guard(Think))
hook.Add("RenderScreenspaceEffects", "NUKEDEFUSAL.IntroScreen", Guard(ScreenEffects))
hook.Add("HUDPaint", "NUKEDEFUSAL.IntroHUD", Guard(HudLayer))

local sim

function N:StopPreview()
    if sim then
        timer.Remove("NUKEDEFUSAL.PreviewSim")
        sim = nil
    end

    if self.PreviewLive then
        self.PreviewLive = nil
        self.Active = false
        self.DefusingPlayer = nil
        self.DefusalProgress = 0
        UI.DropBanner()
        UI.DropProgress()
        self:RemoveZonePing()
    end

    self:EndIntro()
end

function N:PreviewLiveSim()
    if self.Active and not self.PreviewLive then return end

    local locations = self:GetDefusalLocations()
    local loc = locations[1]
    if not loc then return end

    self.PreviewLive = true
    self.Active = true
    self.EndTime = CurTime() + Cfg.DefusalTime
    self.DefusalLocation = { pos = loc.pos, name = loc.name }
    self.DefusalProgress = 0
    self.DefusingPlayer = nil
    UI.stagesDone = 0
    UI.Banner()
    UI.Progress()
    self:CreateZonePing()
    self:BeginLanding(loc.pos)

    sim = { start = CurTime() }

    timer.Create("NUKEDEFUSAL.PreviewSim", 0.1, 0, function()
        if not sim or not self.PreviewLive then return end

        local t = CurTime() - sim.start
        local ply = LocalPlayer()

        if t < 3 then
            self.DefusingPlayer = nil
        elseif t < 14 then
            self.DefusingPlayer = ply
            self.DefusalProgress = (t - 3) / 25
        elseif t < 17 then
            self.DefusingPlayer = nil
        elseif t < 31 then
            self.DefusingPlayer = ply
            self.DefusalProgress = math.min((t - 6) / 25, 1)
        elseif t < 31.5 then
            self.DefusingPlayer = nil
            UI.ShowSafe(IsValid(ply) and ply:Nick() or "", 100)
            sim.done = true
        elseif t > 33 then
            self:StopPreview()
        end
    end)
end

function N:Preview(what)
    if what == "stop" then
        self:StopPreview()
        return
    end

    if what == "progress" then
        self:StopPreview()
        self:PreviewLiveSim()
        return
    end

    if what == "safe" then
        UI.ShowSafe(IsValid(LocalPlayer()) and LocalPlayer():Nick() or "", 62)
        return
    end
end

hook.Add("InitPostEntity", "NUKEDEFUSAL.Sync", function()
    timer.Simple(4, function()
        net.Start("NUKEDEFUSAL.Sync")
        net.SendToServer()
    end)
end)

