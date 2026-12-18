-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/pumpkin/cl_pumpkin.lua
MutinyPumpkin = MutinyPumpkin or {}

local MP = MutinyPumpkin
local C = MP.Config
local COL = C.Colors

if MP.loops then
    for _, patch in pairs(MP.loops) do
        if patch then patch:Stop() end
    end
end

if MP.played then
    local ply = LocalPlayer()

    for path in pairs(MP.played) do
        if IsValid(ply) then ply:StopSound(path) end
    end
end

MP.played = {}

MP.loops = {}
MP.S = nil
MP.Broken = nil
MP.sparks = {}

local fxvar = CreateClientConVar("mutiny_pumpkin_fx", "1", true, false)
local faces = {}
local widths = {}
MP.GLOW = Material("sprites/light_glow02_add")
MP.ELECTRIC = Material("trails/electric")
local GLOW = MP.GLOW
local TAU = math.pi * 2
local tint = Color(255, 255, 255, 255)
local mixed = Color(255, 255, 255, 255)

local WHISPERS = {
    "ambient/levels/citadel/strange_talk1.wav",
    "ambient/levels/citadel/strange_talk3.wav",
    "ambient/levels/citadel/strange_talk5.wav",
    "ambient/levels/citadel/strange_talk8.wav",
    "ambient/levels/citadel/strange_talk10.wav",
}
local CHIMES = { "ambient/levels/canals/windchime2.wav", "ambient/levels/canals/windchime4.wav", "ambient/levels/canals/windchime5.wav" }
local GUSTS = { "ambient/wind/windgust.wav", "ambient/nature/wind_leaves_mild_gust_1.wav" }
local CHANTS = { "npc/vort/ol02singlechant01.wav", "npc/vort/ol02singlechant02.wav", "npc/vort/ol02singlechant03.wav", "npc/vort/ol02dblchant02.wav" }
local GROWLS = { "ambient/levels/caves/dist_growl1.wav", "ambient/levels/caves/dist_growl2.wav", "ambient/levels/caves/dist_growl3.wav", "ambient/levels/caves/dist_growl4.wav" }
local PRE = {
    ["ambient/wind/windgust_strong.wav"] = true,
    ["ambient/wind/wind_moan4.wav"] = true,
    ["ambient/wind/wind_moan2.wav"] = true,
    ["zpn/sfx/zpn_boss_howl_fast.wav"] = true,
}

for _, list in ipairs({ WHISPERS, CHANTS, GROWLS, CHIMES, GUSTS }) do
    for _, path in ipairs(list) do
        PRE[path] = true
    end
end

local GUST_AT = { 16, 24, 33, 42, 51, 60, 69, 78, 87, 96, 105, 113 }
local BATS_AT = { 20, 30, 41, 53, 66, 81, 97, 109 }
local SWARMS_AT = { 27, 39, 50, 62, 76, 92, 107 }
local LANTERNS_AT = { 30, 33, 36, 39, 42 }
local WOO_AT = { 45, 57, 70, 84, 98, 111 }

function MP.Scale()
    return ScrH() / 1080
end

function MP.Face(family, px, weight, blur)
    local size = math.Clamp(math.Round(px * ScrH() / 1080), 6, 200)
    local name = "MutinyPumpkin." .. family .. "." .. size .. "." .. (weight or 400) .. "." .. (blur or 0)

    if not faces[name] then
        faces[name] = true
        surface.CreateFont(name, { font = family, size = size, weight = weight or 400, antialias = true, extended = true, blursize = blur or 0 })
    end

    return name
end

function MP.Face3D(family, px, blur)
    local name = "MutinyPumpkin.3D." .. family .. "." .. px .. "." .. (blur or 0)

    if not faces[name] then
        faces[name] = true
        surface.CreateFont(name, { font = family, size = px, weight = 400, antialias = true, extended = true, blursize = blur or 0 })
    end

    return name
end

function MP.Flashy()
    return fxvar:GetInt() >= 1
end

function MP.Suppressed()
    if MutinyComp and MutinyComp.MatchActive then return true end
    if GANGTURF and GANGTURF.IsLocalPlayerInInstance and GANGTURF:IsLocalPlayerInInstance() then return true end
    if MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.inside == true then return true end
    return false
end

function MP.Hash(a, b)
    local x = math.sin(a * 12.9898 + (b or 0) * 78.233) * 43758.5453
    return x - math.floor(x)
end

function MP.Noise(a, t)
    local k = math.floor(t)
    local f = t - k
    local h = MP.Hash(a, k)
    f = f * f * (3 - 2 * f)
    return h + (MP.Hash(a, k + 1) - h) * f
end

function MP.Smooth(a, b, x)
    local t = math.Clamp((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
end

function MP.Ramp(a, b, x)
    return math.Clamp((x - a) / (b - a), 0, 1)
end

function MP.T()
    local S = MP.S
    if not S then return nil end

    return CurTime() - S.t0
end

function MP.Level(T)
    if not T then return 0 end

    return MP.Smooth(0, 10, T) * (1 - MP.Smooth(C.Erupt + 3, C.Erupt + 12, T))
end

function MP.SiteDir()
    local S = MP.S
    if not S then return nil end

    local d = S.site - EyePos()
    d.z = 0

    if d:LengthSqr() < 1 then return Vector(1, 0, 0) end

    d:Normalize()

    return d
end

MP.played = MP.played or {}

function MP.Play(path, volume, pitch)
    if MP.Suppressed() then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    ply:EmitSound(path, 75, math.Clamp(pitch or 100, 1, 255), math.Clamp(volume or 1, 0, 1))
    MP.played[path] = true
end

function MP.Hush(only)
    local ply = LocalPlayer()

    for path in pairs(MP.played) do
        if not only or only[path] then
            if IsValid(ply) then ply:StopSound(path) end
            MP.played[path] = nil
        end
    end
end

function MP.Toward(path, volume, pitch, dist)
    if MP.Suppressed() then return end

    local dir = MP.SiteDir()
    if not dir then return MP.Play(path, volume, pitch) end

    sound.Play(path, EyePos() + dir * (dist or 260), 90, math.Clamp(pitch or 100, 1, 255), math.Clamp(volume or 1, 0, 1))
end

function MP.Loop(key, path, volume, pitch, fade)
    if MP.Suppressed() then return end

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local patch = MP.loops[key]

    if not patch then
        patch = CreateSound(ply, path)
        if not patch then return end

        MP.loops[key] = patch
        patch:PlayEx(0, math.Clamp(pitch or 100, 1, 255))
    end

    patch:ChangeVolume(math.Clamp(volume or 0, 0, 1), fade or 0)

    if pitch then
        patch:ChangePitch(math.Clamp(pitch, 1, 255), fade or 0)
    end
end

function MP.StopLoops(fade)
    for key, patch in pairs(MP.loops) do
        if fade and fade > 0 then
            patch:FadeOut(fade)
        else
            patch:Stop()
        end

        MP.loops[key] = nil
    end
end

MP.FLAT = CreateMaterial("mutiny_pumpkin_flat", "UnlitGeneric", {
    ["$basetexture"] = "color/white",
    ["$vertexcolor"] = "1",
    ["$vertexalpha"] = "1",
    ["$translucent"] = "1",
    ["$nocull"] = "1",
})

MP.ADD = CreateMaterial("mutiny_pumpkin_add", "UnlitGeneric", {
    ["$basetexture"] = "color/white",
    ["$vertexcolor"] = "1",
    ["$vertexalpha"] = "1",
    ["$additive"] = "1",
    ["$nocull"] = "1",
})

MP.SpriteCol = Color(255, 255, 255, 255)
MP.Scratch = Vector(0, 0, 0)

do
    local vx, vy, vz, vr, vg, vb, va = {}, {}, {}, {}, {}, {}, {}
    local vn = 0
    local scratch = Vector(0, 0, 0)

    local function Clamp255(v)
        if v < 0 then return 0 end
        if v > 255 then return 255 end
        return v
    end

    function MP.V3(x, y, z, r, g, b, a)
        vn = vn + 1
        vx[vn], vy[vn], vz[vn] = x, y, z
        vr[vn], vg[vn], vb[vn], va[vn] = Clamp255(r), Clamp255(g), Clamp255(b), Clamp255(a)
    end

    function MP.Flush(mat)
        if vn < 3 then
            vn = 0
            return
        end

        local count = vn - vn % 3
        local first = 1

        render.SetMaterial(mat)

        while first <= count do
            local last = math.min(first + 5999, count)

            mesh.Begin(MATERIAL_TRIANGLES, (last - first + 1) / 3)

            for i = first, last do
                scratch:SetUnpacked(vx[i], vy[i], vz[i])
                mesh.Position(scratch)
                mesh.Color(vr[i], vg[i], vb[i], va[i])
                mesh.AdvanceVertex()
            end

            mesh.End()
            first = last + 1
        end

        vn = 0
    end
end

local function Call(name, ...)
    local fn = MP[name]
    if isfunction(fn) then return fn(...) end
end

local UP = Vector(0, 0, 1)

function MP.Pick(list)
    return list[math.random(#list)]
end

function MP.Near(pos, range)
    return pos:DistToSqr(EyePos()) < range * range
end

function MP.Emitter(owner)
    local em = owner.emitter
    if em and em:IsValid() then
        em:SetPos(EyePos())
        return em
    end

    em = ParticleEmitter(EyePos(), false)
    owner.emitter = em

    return em
end

function MP.Outdoors(owner, now)
    if now < owner.nextSky then return owner.outdoors end

    owner.nextSky = now + 0.5

    local eye = EyePos()
    local tr = util.TraceLine({ start = eye, endpos = eye + UP * 4000, mask = MASK_SOLID_BRUSHONLY })

    owner.outdoors = (not tr.Hit) or tr.HitSky

    return owner.outdoors
end

local Pick = MP.Pick
local function Tint(col, a, k)
    k = k or 1
    tint.r, tint.g, tint.b, tint.a = math.min(col.r * k, 255), math.min(col.g * k, 255), math.min(col.b * k, 255), math.Clamp(a, 0, 255)
    return tint
end

local function Mix(a, b, k)
    mixed.r = a.r + (b.r - a.r) * k
    mixed.g = a.g + (b.g - a.g) * k
    mixed.b = a.b + (b.b - a.b) * k
    mixed.a = 255
    return mixed
end

MP.Tint = Tint
MP.Mix = Mix

local function Bell(i)
    local last = i == C.Tolls
    local pitch = last and 50 or (62 - i * 0.55)

    MP.Toward("ambient/misc/brass_bell_c.wav", 1, pitch, 220)
    MP.Play("ambient/misc/brass_bell_e.wav", last and 0.75 or 0.4, pitch * 0.8)
    MP.Play("ambient/atmosphere/hole_hit1.wav", last and 0.7 or 0.28, last and 55 or 72)

    if last then
        MP.Play("ambient/misc/brass_bell_d.wav", 0.85, 40)
        MP.Play("ambient/atmosphere/cave_hit2.wav", 0.6, 60)
    end

    Call("Toll", i)
    hook.Run("MutinyPumpkin.Toll", i)
end

local function Build(S)
    local cues = {}

    local function At(t, fn)
        cues[#cues + 1] = { at = t, fn = fn }
    end

    At(0, function()
        MP.Play("ambient/wind/wind_moan4.wav", 0.55, 85)
        MP.Loop("drone", "ambient/atmosphere/tone_quiet.wav", 0.35, 64, 8)
        MP.Loop("howl", "ambient/levels/caves/cave_howl_loop1.wav", 0.2, 88, 6)
    end)

    At(0.6, function() MP.Play(CHIMES[1], 0.3, 70) end)
    At(1.6, function() MP.Play(WHISPERS[2], 0.28, 82) end)
    At(5, function() MP.Play(GROWLS[2], 0.22, 58) end)
    At(8.5, function() MP.Play("ambient/wind/wind_moan2.wav", 0.4, 80) end)
    At(12, function() MP.Loop("howl", "ambient/levels/caves/cave_howl_loop1.wav", 0.3, 84, 6) end)

    At(16, function()
        MP.Play(WHISPERS[1], 0.26, 76)
        MP.Play(CHANTS[1], 0.28, 58)
    end)

    for i, t in ipairs(C.TollAt) do
        At(t, function() Bell(i) end)
    end

    for k, t in ipairs(GUST_AT) do
        At(t, function()
            MP.Play(GUSTS[k % 2 + 1], 0.4, math.random(92, 108))
            Call("Gust", 0.4 + 0.6 * k / #GUST_AT)
        end)
    end

    for k, t in ipairs(BATS_AT) do
        At(t, function() Call("Bats", 9 + k * 2) end)
    end

    for k, t in ipairs(SWARMS_AT) do
        At(t, function()
            Call("BatSwarm", 16 + k * 3)
            MP.Play("ambient/wind/windgust.wav", 0.28, 150)
        end)
    end

    for _, t in ipairs(LANTERNS_AT) do
        At(t, function() Call("Lantern") end)
    end

    for _, t in ipairs(WOO_AT) do
        At(t, function() Call("LanternWoo") end)
    end

    for _, s in ipairs(C.Strikes) do
        At(s.at, function() Call("Strike", s.power, s.spread) end)
    end

    local t = C.SproutFrom
    local sprouts = 0

    while t < C.SproutTo and sprouts < 9 do
        sprouts = sprouts + 1
        At(t, function() Call("Sprout") end)
        t = t + math.Rand(0.5, 1.1)
    end

    At(C.TollAt[3] + 0.4, function() MP.Play(WHISPERS[3], 0.3, 78) end)

    t = 38
    while t < C.TollAt[11] do
        At(t, function() MP.Play(Pick(WHISPERS), math.Rand(0.16, 0.26), math.random(72, 90)) end)
        t = t + math.Rand(5, 7)
    end

    t = 32
    while t < C.TollAt[11] do
        At(t, function() MP.Play(Pick(CHIMES), math.Rand(0.14, 0.24), math.random(58, 80)) end)
        t = t + math.Rand(3, 4.4)
    end

    local chant = 0
    t = C.Stir + 3
    while t < C.TollAt[11] + 2 do
        chant = chant + 1
        local vol = math.min(0.14 + 0.035 * chant, 0.55)
        At(t, function() MP.Play(Pick(CHANTS), vol, math.random(52, 62)) end)
        t = t + math.Rand(6, 7.5)
    end

    At(C.Stir, function()
        MP.Play("zpn/sfx/zpn_boss_howl_slow.wav", 0.35, 56)
        MP.Play(GROWLS[4], 0.4, 62)
        MP.Play("ambient/atmosphere/hole_hit1.wav", 0.5, 60)
        Call("Stir")
    end)

    At(C.TollAt[6] + 0.3, function() MP.Play(WHISPERS[4], 0.32, 70) end)

    for k, at in ipairs(C.Carve) do
        At(at + 0.1, function()
            MP.Toward("ambient/fire/ignite.wav", 0.7, 74 - k * 4, 300)
            MP.Play("ambient/fire/gascan_ignite1.wav", 0.45, 58)
        end)
    end

    At(C.TollAt[7] + 0.3, function() Call("IgnitePumpkins") end)

    At(C.TollAt[8] + 0.35, function()
        MP.Play(GROWLS[1], 0.5, 70)
        MP.Loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.25, 62, 3)
    end)

    At(C.TollAt[9] + 0.35, function()
        MP.Loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.38, 60, 2)
    end)

    At(C.TollAt[10] + 0.35, function()
        MP.Play(GROWLS[3], 0.55, 64)
        MP.Loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.5, 57, 2)
    end)

    At(C.TollAt[10] + 1.8, function() MP.Play("zpn/sfx/zpn_boss_howl_fast.wav", 0.3, 68) end)

    At(C.Inhale + 0.25, function()
        MP.Play("ambient/wind/windgust_strong.wav", 0.5, 78)
        MP.Play(GROWLS[4], 0.45, 60)
        MP.Play(WHISPERS[5], 0.35, 60)
        MP.Loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.65, 54, 2)
        MP.Loop("drone", "ambient/atmosphere/tone_quiet.wav", 0.55, 50, 2)
        Call("Gust", 1)
    end)

    At(C.Inhale + 1.6, function() Call("Gust", 1) end)

    At(C.TollAt[12] - 1, function() MP.StopLoops(0.9) end)

    At(C.Erupt, function()
        MP.Hush(PRE)
        MP.Toward("ambient/explosions/explode_9.wav", 0.8, 68, 260)
        MP.Toward("ambient/explosions/explode_5.wav", 0.45, 80, 400)
        MP.Play("ambient/levels/labs/teleport_postblast_thunder1.wav", 0.5, 88)
        MP.Play("ambient/machines/thumper_hit.wav", 0.55, 70)
        MP.Play("zpn/sfx/zpn_boss_howl_slow.wav", 0.7, 92)
        Call("EruptFX")
        hook.Run("MutinyPumpkin.Erupt", S)
    end)

    At(C.Erupt + 0.12, function()
        MP.Play("ambient/fire/mtov_flame2.wav", 0.35, 72)
        MP.Play("ambient/fire/ignite.wav", 0.28, 90)
    end)

    At(C.Erupt + 6, function() MP.Hush(PRE) end)

    table.sort(cues, function(a, b) return a.at < b.at end)

    return cues
end

function MP.Begin(t0, site, yaw, where, preview)
    local S = MP.S

    if S and math.abs(S.t0 - t0) < 0.1 then
        if where and where ~= "" then S.where = where end
        if yaw then S.yaw = yaw end
        if preview ~= nil then S.preview = preview end
        return
    end

    MP.End(true)
    MP.lastT0 = t0
    MP.Broken = nil
    MP.sparks = {}
    MP.S = { t0 = t0, site = site, yaw = yaw or 0, where = where or "", preview = preview and true or false }
    MP.S.cues = Build(MP.S)

    hook.Run("MutinyPumpkin.Begin", MP.S)
end

function MP.End(quiet)
    local S = MP.S
    if not S then return end

    MP.StopLoops(quiet and 0 or 1.5)
    MP.Hush()
    MP.S = nil

    hook.Run("MutinyPumpkin.End", S, quiet)
end

net.Receive("MutinyPumpkin.Summon", function()
    local t0 = net.ReadFloat()
    local site = net.ReadVector()
    local yaw = net.ReadFloat()
    local where = net.ReadString()
    local preview = net.ReadBool()

    MP.Begin(t0, site, yaw, where, preview)
end)

net.Receive("MutinyPumpkin.Abort", function()
    MP.End()
    hook.Run("MutinyPumpkin.Abort")
end)

local function Guard(name, fn)
    return function(...)
        if MP.Broken then return end

        local ok, a, b = pcall(fn, ...)

        if not ok then
            MP.Broken = name .. ": " .. tostring(a)
            ErrorNoHalt("[MutinyPumpkin] " .. MP.Broken .. "\n")
            render.SetScissorRect(0, 0, 0, 0, false)
            MP.StopLoops()
            MP.Hush()
            return
        end

        return a, b
    end
end

MP.Guard = Guard

local function Director()
    local S = MP.S

    if not S then
        local t0 = GetGlobal2Float("msl_pumpkin", 0)

        if t0 > 0 and t0 ~= MP.lastT0 and CurTime() - t0 < C.Erupt - 3 then
            MP.Begin(t0, GetGlobal2Vector("msl_pumpkin_pos", vector_origin), 0, GetGlobal2String("mp_where", ""), false)
        end

        return
    end

    local T = CurTime() - S.t0

    for _, cue in ipairs(S.cues) do
        if not cue.done and T >= cue.at then
            cue.done = true

            if T - cue.at < 0.75 then
                cue.fn()
            end
        end
    end

    if T >= C.Total then
        MP.End()
    end
end

local function Prefix(font, text)
    local key = font .. "\0" .. text
    local list = widths[key]
    if list then return list end

    surface.SetFont(font)
    list = { [0] = 0 }

    for i = 1, #text do
        list[i] = surface.GetTextSize(string.sub(text, 1, i))
    end

    widths[key] = list

    return list
end

local sparkDebt = 0

local function Spark(x, y, vx, vy, life, size)
    if #MP.sparks >= 160 then return end

    MP.sparks[#MP.sparks + 1] = { x = x, y = y, vx = vx, vy = vy, born = CurTime(), life = life, size = size, ph = math.Rand(0, TAU) }
end

local function Shower(x0, x1, y, rate, s)
    sparkDebt = sparkDebt + rate * math.min(FrameTime(), 0.1)

    while sparkDebt >= 1 do
        sparkDebt = sparkDebt - 1
        Spark(math.Rand(x0, x1), y + math.Rand(-6, 6) * s, math.Rand(-30, 30) * s, -math.Rand(30, 110) * s, math.Rand(0.8, 1.8), math.Rand(2, 4.5))
    end
end

local function Sparks(s)
    local now = CurTime()
    local dt = math.min(FrameTime(), 0.1)
    local list = MP.sparks

    if #list == 0 then return end

    surface.SetMaterial(GLOW)

    for i = #list, 1, -1 do
        local p = list[i]
        local age = (now - p.born) / p.life

        if age >= 1 then
            table.remove(list, i)
        else
            p.vy = p.vy - 26 * s * dt
            p.x = p.x + (p.vx + math.sin(now * 3 + p.ph) * 16 * s) * dt
            p.y = p.y + p.vy * dt

            local k = 1 - age
            local size = p.size * s * (0.5 + 0.5 * k)

            surface.SetDrawColor(255, 120 + 110 * k, 40 * k, 255 * k * k)
            surface.DrawTexturedRect(p.x - size * 2, p.y - size * 2, size * 4, size * 4)
        end
    end
end

local function Glow(text, family, px, x, y, col, a, glowA, s)
    if a <= 0.004 then return end

    draw.SimpleText(text, MP.Face(family, px, 400, 5), x + 2 * s, y + 3 * s, Tint(COL.shadow, 230 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, MP.Face(family, px, 400, 14), x, y, Tint(COL.ember, 255 * a * (glowA or 0.6)), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, MP.Face(family, px), x, y, Tint(col, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function Whisper(text, t, dur, y, s)
    if t < 0 or t > dur then return end

    local sharp = MP.Face("Jolly Lodger", 44)
    local soft = MP.Face("Jolly Lodger", 44, 400, 12)
    local shade = MP.Face("Jolly Lodger", 44, 400, 4)
    local pre = Prefix(sharp, text)
    local x0 = ScrW() * 0.5 - pre[#text] * 0.5
    local out = MP.Smooth(dur - 1.4, dur, t)
    local now = CurTime()

    for i = 1, #text do
        local ch = string.sub(text, i, i)

        if ch ~= " " then
            local appear = MP.Smooth(0.045 * i, 0.045 * i + 0.6, t)
            local a = appear * (1 - out)

            if a > 0.004 then
                local x = x0 + pre[i - 1]
                local dy = (1 - appear) * 12 * s - out * (10 + 16 * MP.Hash(i, #text)) * s
                local flick = 0.8 + 0.2 * MP.Noise(i, now * 5)

                draw.SimpleText(ch, shade, x + 1.5 * s, y + dy + 2.5 * s, Tint(COL.shadow, 220 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(ch, soft, x, y + dy, Tint(COL.ember, 150 * a * flick), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(ch, sharp, x, y + dy, Tint(COL.bone, 255 * a * flick), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
    end
end

local function Ring(cx, cy, radius, thick, r, g, b, a)
    if a <= 0.5 or radius <= 1 then return end

    draw.NoTexture()
    surface.SetDrawColor(r, g, b, math.min(a, 255))

    local segs = 56
    local inner = math.max(radius - thick, 0)

    for k = 0, segs - 1 do
        local a0, a1 = k / segs * TAU, (k + 1) / segs * TAU
        local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)

        surface.DrawPoly({
            { x = cx + c0 * radius, y = cy + s0 * radius },
            { x = cx + c1 * radius, y = cy + s1 * radius },
            { x = cx + c1 * inner, y = cy + s1 * inner },
            { x = cx + c0 * inner, y = cy + s0 * inner },
        })
    end
end

local function Numerals(T, w, h, s)
    local S = MP.S
    local struck = MP.Struck(T)
    if struck == 0 then return end

    local now = CurTime()

    for i = math.max(1, struck - 1), struck do
        local t = T - C.TollAt[i]
        local last = i == C.Tolls
        local life = last and (C.Strike + 0.45) or 2.3

        if t >= 0 and t < life then
            local a

            if last then
                a = MP.Smooth(0, 0.1, t) * (1 - MP.Smooth(C.Strike - 0.02, C.Strike + 0.4, t))
            else
                a = MP.Smooth(0, 0.1, t) * (1 - MP.Smooth(0.85, 2.3, t))
            end

            local px = last and 156 or 118
            local cy = h * 0.26 - t * (last and 0 or 7) * s
            local hot = 1 - MP.Smooth(0.05, 0.8, t)
            local flick = 0.84 + 0.16 * MP.Noise(i * 7, now * 6)
            local u = math.Clamp(t / 1.1, 0, 1)

            Ring(w * 0.5, cy, (56 + 130 * (1 - (1 - u) ^ 3)) * s, 2 * s, 255, 150, 70, 110 * (1 - u) ^ 2 * a)

            local text = C.Numerals[i]
            draw.SimpleText(text, MP.Face("Jolly Lodger", px, 400, 6), w * 0.5 + 2 * s, cy + 4 * s, Tint(COL.shadow, 230 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(text, MP.Face("Jolly Lodger", px, 400, 20), w * 0.5, cy, Tint(COL.ember, 255 * a * flick), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(text, MP.Face("Jolly Lodger", px), w * 0.5, cy, Tint(Mix(COL.ember, COL.bone, hot), 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if last and t >= C.Strike and not S.burst then
                S.burst = true

                for k = 1, 70 do
                    local ang = math.Rand(0, TAU)
                    local speed = math.Rand(80, 420) * s
                    Spark(w * 0.5 + math.cos(ang) * 30 * s, cy + math.sin(ang) * 40 * s, math.cos(ang) * speed, math.sin(ang) * speed - 60 * s, math.Rand(0.7, 1.6), math.Rand(2.5, 5.5))
                end
            end
        end
    end
end

local function Burn(text, family, px, cx, cy, t, dur, A, base, s)
    if t <= 0 or A <= 0.004 then return 0, 0 end

    local sharp = MP.Face(family, px)
    local soft = MP.Face(family, px, 400, 18)
    local shade = MP.Face(family, px, 400, 5)

    surface.SetFont(sharp)

    local tw, th = surface.GetTextSize(text)
    local x0 = cx - tw * 0.5
    local p = math.Clamp(t / dur, 0, 1)
    p = 1 - (1 - p) * (1 - p)

    local edge = x0 + tw * p
    local top, bottom = math.floor(cy - th), math.ceil(cy + th)
    local flick = 0.86 + 0.14 * MP.Noise(px, CurTime() * 4)

    render.SetScissorRect(math.floor(x0 - 40 * s), top, math.ceil(edge), bottom, true)
    draw.SimpleText(text, shade, cx + 2 * s, cy + 4 * s, Tint(COL.shadow, 235 * A), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, soft, cx, cy, Tint(COL.ember, 220 * A * flick), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, sharp, cx, cy, Tint(base, 255 * A), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    render.SetScissorRect(0, 0, 0, 0, false)

    if p < 1 then
        render.SetScissorRect(math.floor(edge - 90 * s), top, math.ceil(edge), bottom, true)
        draw.SimpleText(text, sharp, cx, cy, Tint(COL.bone, 245 * A), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        render.SetScissorRect(0, 0, 0, 0, false)

        surface.SetMaterial(GLOW)
        surface.SetDrawColor(255, 170, 70, 235 * A)
        surface.DrawTexturedRect(edge - 50 * s, cy - th * 0.9, 100 * s, th * 1.8)

        Shower(edge - 8 * s, edge + 4 * s, cy + th * 0.1, 90, s)
    end

    return tw, th
end

local function Title(T, w, h, s)
    local S = MP.S
    local tt = T - C.Erupt - 0.1
    if tt <= 0 or tt > C.After then return end

    local out = MP.Smooth(C.After - 1.9, C.After - 0.3, tt)
    local A = 1 - out
    local cy = h * 0.27 - out * 28 * s
    local base = Mix(COL.flame, COL.ember, MP.Smooth(0.7, 2.6, tt))
    local title = S.title or C.Title
    local tw, th = Burn(title, "Jolly Lodger", 132, w * 0.5, cy, tt, 0.95, A, base, s)

    if out > 0 and tw > 0 then
        local smoke = math.sin(out * math.pi)
        draw.SimpleText(title, MP.Face("Jolly Lodger", 132, 400, 24), w * 0.5, cy - out * 40 * s, Tint(COL.ember, 150 * smoke), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local rise = MP.Smooth(0.85, 1.4, tt)

    if rise > 0 then
        local y = cy + 92 * s - (1 - rise) * 14 * s
        Glow(S.risen or C.Risen, "Vampire95", 66, w * 0.5, y, COL.blood, rise * A, 0.45, s)
    end

    if S.where ~= "" then
        Glow(S.where, "Jolly Lodger", 44, w * 0.5, cy + 152 * s, COL.bone, MP.Smooth(1.5, 2, tt) * A, 0.5, s)
    end

    if tt > 1 and out < 0.6 and tw > 0 then
        Shower(w * 0.5 - tw * 0.45, w * 0.5 + tw * 0.45, cy + th * 0.3, 14, s)
    end
end

local function HUD()
    local S = MP.S
    if not S or MP.Suppressed() then return end
    if MutinyHUD and isfunction(MutinyHUD.Hidden) and MutinyHUD.Hidden() then return end

    local T = CurTime() - S.t0
    local w, h = ScrW(), ScrH()
    local s = h / 1080

    for _, line in ipairs(S.lines or C.Lines) do
        local at = line.at or (C.TollAt[line.toll] + 0.45)
        Whisper(line.text, T - at, 4.8, h * 0.345, s)
    end

    Numerals(T, w, h, s)
    Title(T, w, h, s)
    Sparks(s)
end

local function Watchdog()
    local S = MP.S
    if not S then return end

    local T = CurTime() - S.t0

    if MP.Broken or T >= C.Total + 2 then
        pcall(MP.End, true)
        return
    end

    if T >= C.TollAt[C.Tolls] - 0.5 and not S.cut then
        S.cut = true
        MP.StopLoops(0.9)
    end

    if T >= C.Erupt + 6.5 and not S.hushed then
        S.hushed = true
        MP.Hush(PRE)
    end
end

hook.Add("Think", "MutinyPumpkin.Director", Guard("director", Director))
hook.Add("Think", "MutinyPumpkin.Watchdog", Watchdog)
hook.Add("HUDPaint", "MutinyPumpkin.HUD", Guard("hud", HUD))

