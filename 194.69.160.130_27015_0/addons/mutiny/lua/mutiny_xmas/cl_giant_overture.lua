-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_overture.lua
local X = MutinyXmas
local G = X.Giant
local ID = "MutinyXmas.Overture"
local TAU = math.pi * 2

local ICE = Color(234, 248, 255)
local FACE = Color(150, 210, 236)
local DEEP = Color(36, 92, 142)

local SKIN = "zerochain/props_christmas/snowboss/zpn_snowboss_ice_diff"
local skin = CreateMaterial("mutiny_overture_ice", "UnlitGeneric", {
    ["$basetexture"] = file.Exists("materials/" .. SKIN .. ".vtf", "GAME") and SKIN or "color/white",
    ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1", ["$nocull"] = "1",
})
local NIGHT = Color(8, 20, 36)
local LOW = Color(112, 186, 232)

local ORDER = { "X", "IX", "VIII", "VII", "VI", "V", "IV", "III", "II", "I" }
local GLYPH = {
    I = { width = 0.16, { 0.08, -0.5, 0.08, 0.5 } },
    V = { width = 0.66, { 0, -0.5, 0.33, 0.5 }, { 0.66, -0.5, 0.33, 0.5 } },
    X = { width = 0.66, { 0, -0.5, 0.66, 0.5 }, { 0.66, -0.5, 0, 0.5 } },
}
local CUTS = { 0, 0.12, 0.4, 0.68, 0.88, 1 }
local WIDTHS = { 0.014, 0.086, 0.08, 0.076, 0.07, 0.01 }
local BREAKS = { "physics/glass/glass_sheet_break1.wav", "physics/glass/glass_sheet_break2.wav", "physics/glass/glass_sheet_break3.wav" }
local TICKS = { 4.5, 3.15, 2.3, 1.75, 1.35, 1.15 }

local show

if G.StopOverture then G.StopOverture() end

local function hash(a, b)
    local x = math.sin(a * 12.9898 + (b or 0) * 78.233) * 43758.5453
    return x - math.floor(x)
end

local function ramp(a, b, x)
    return math.Clamp((x - a) / (b - a), 0, 1)
end

local function smooth(a, b, x)
    local t = ramp(a, b, x)
    return t * t * (3 - 2 * t)
end

local function settle(u)
    u = math.Clamp(u, 0, 1) - 1
    return 1 + 2.4 * u * u * u + 1.4 * u * u
end

local function hidden()
    if G.Sidelined then return G.Sidelined() end
    if MutinyComp and MutinyComp.MatchActive then return true end
    if MutinyBackrooms and MutinyBackrooms.Client and MutinyBackrooms.Client.inside == true then return true end
    return false
end

local numerals = {}

local function build(text)
    if numerals[text] then return numerals[text] end

    local width = 0
    for i = 1, #text do width = width + GLYPH[text:sub(i, i)].width + (i > 1 and 0.2 or 0) end

    local pieces, pen, seed = {}, -width * 0.5, 0
    for i = 1, #text do
        local glyph = GLYPH[text:sub(i, i)]
        for _, line in ipairs(glyph) do
            local ax, ay, bx, by = pen + line[1], line[2], pen + line[3], line[4]
            local dx, dy = bx - ax, by - ay
            local len = math.sqrt(dx * dx + dy * dy)
            local nx, ny = dy / len, -dx / len

            for k = 1, #CUTS - 1 do
                seed = seed + 1
                local t0, t1, w0, w1 = CUTS[k], CUTS[k + 1], WIDTHS[k], WIDTHS[k + 1]
                local x0, y0, x1, y1 = ax + dx * t0, ay + dy * t0, ax + dx * t1, ay + dy * t1
                local cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
                local ridge = 0.22
                pieces[seed] = {
                    x = cx, y = cy, k = k, seed = seed,
                    { x0 - nx * w0 - cx, y0 - ny * w0 - cy }, { x0 - nx * w0 * ridge - cx, y0 - ny * w0 * ridge - cy },
                    { x1 - nx * w1 * ridge - cx, y1 - ny * w1 * ridge - cy }, { x1 - nx * w1 - cx, y1 - ny * w1 - cy },
                    { x0 + nx * w0 - cx, y0 + ny * w0 - cy }, { x1 + nx * w1 - cx, y1 + ny * w1 - cy },
                    { x0 - nx * w0 * 0.08 - cx, y0 - ny * w0 * 0.08 - cy }, { x1 - nx * w1 * 0.08 - cx, y1 - ny * w1 * 0.08 - cy },
                }
            end
        end
        pen = pen + glyph.width + 0.2
    end

    numerals[text] = pieces
    return pieces
end

local quad = { {}, {}, {}, {} }
local tri = { {}, {}, {} }

local function corner(v, p, at, ox, oy, size, cs, sn)
    local x, y = p[at][1], p[at][2]
    v.x, v.y = ox + (x * cs - y * sn) * size, oy + (x * sn + y * cs) * size
    v.u, v.v = 0.5 + (p.x + x) * 0.55, 0.5 + (p.y + y) * 0.55
end

local function facet(p, a, b, c, d, ox, oy, size, cs, sn)
    corner(quad[1], p, a, ox, oy, size, cs, sn)
    corner(quad[2], p, b, ox, oy, size, cs, sn)
    corner(quad[3], p, c, ox, oy, size, cs, sn)
    corner(quad[4], p, d, ox, oy, size, cs, sn)
    surface.DrawPoly(quad)
end

local function wedge(ax, ay, bx, by, cx, cy)
    if (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) < 0 then bx, by, cx, cy = cx, cy, bx, by end
    tri[1].x, tri[1].y, tri[2].x, tri[2].y, tri[3].x, tri[3].y = ax, ay, bx, by, cx, cy
    surface.DrawPoly(tri)
end

local function ink(from, to, k, heat, alpha)
    local r, g, b = from.r + (to.r - from.r) * k, from.g + (to.g - from.g) * k, from.b + (to.b - from.b) * k
    surface.SetDrawColor(r + (255 - r) * heat, g + (255 - g) * heat, b + (255 - b) * heat, math.Clamp(alpha, 0, 255))
end

local function numeral(text, cx, cy, size, age, gone, alpha, stress, s)
    draw.NoTexture()
    local heat = 0.42 * (1 - smooth(0.02, 0.5, age))
    local leave = gone > 0 and (1 - ramp(0, 1, gone)) or 1
    if leave <= 0 then return end
    if gone > 0 then alpha = leave * leave * 0.85 heat = 0 end

    for _, p in ipairs(build(text)) do
        local h, j, q = hash(p.seed, #text), hash(p.seed + 31, #text), hash(p.seed + 67, #text)
        local grow = settle((age - (p.k - 1) * 0.028 - 0.02 * h) / 0.17)
        if grow > 0.01 then
            local x, y, turn = p.x, p.y, 0
            if gone > 0 then
                x = x + (p.x * 2.2 + (h - 0.5) * 2) * gone
                y = y + (p.y * 1.4 + (j - 0.5) * 1.2) * gone + 2.4 * gone * gone
                turn = (q - 0.5) * 8 * gone
            elseif stress > 0 then
                x = x + (h - 0.5) * 0.045 * stress
                y = y + (p.k - 3) * 0.013 * stress + (j - 0.5) * 0.02 * stress
                turn = (q - 0.5) * 0.14 * stress
            end

            local cs, sn = math.cos(turn), math.sin(turn)
            local ox, oy = cx + x * size, cy + y * size
            local scale = size * grow
            local low = (p.y + 0.5) * 0.5

            draw.NoTexture()
            surface.SetDrawColor(NIGHT.r, NIGHT.g, NIGHT.b, 170 * alpha)
            facet(p, 1, 5, 6, 4, ox + 1.5 * s, oy + 4 * s, scale * 1.07, cs, sn)
            facet(p, 1, 5, 6, 4, ox, oy, scale * 1.13, cs, sn)
            surface.SetMaterial(skin)
            ink(ICE, FACE, low, heat, 255 * alpha)
            facet(p, 1, 2, 3, 4, ox, oy, scale, cs, sn)
            ink(FACE, DEEP, 0.35 + low, heat, 255 * alpha)
            facet(p, 2, 5, 6, 3, ox, oy, scale, cs, sn)
            draw.NoTexture()
            ink(ICE, FACE, low * 1.1, heat, 178 * alpha)
            facet(p, 1, 2, 3, 4, ox, oy, scale, cs, sn)
            ink(FACE, DEEP, 0.25 + low, heat, 148 * alpha)
            facet(p, 2, 5, 6, 3, ox, oy, scale, cs, sn)
            surface.SetDrawColor(255, 255, 255, (70 + 150 * heat) * alpha)
            facet(p, 2, 7, 8, 3, ox, oy, scale, cs, sn)
        end
    end
end

local function spur(x, y, dir, len, wide)
    local dx, dy = math.cos(dir), math.sin(dir)
    wedge(x - dy * wide, y + dx * wide, x + dy * wide, y - dx * wide, x + dx * len, y + dy * len)
end

local function bloom(cx, cy, size, age, power, s)
    local u = age / 1.7
    if u < 0 or u >= 1 then return end
    local grow = 1 - (1 - u) ^ 4
    local alpha = (1 - u) ^ 2 * (46 + 60 * power)
    draw.NoTexture()
    surface.SetDrawColor(ICE.r, ICE.g, ICE.b, alpha)
    for arm = 0, 5 do
        local dir = arm * TAU / 6 + TAU / 12
        local dx, dy = math.cos(dir), math.sin(dir)
        local from, reach = size * 0.62, size * (0.35 + 0.75 * power) * grow
        spur(cx + dx * from, cy + dy * from, dir, reach, 1.6 * s)
        for k = 1, 3 do
            local at = from + reach * k * 0.23
            local branch = reach * (0.34 - k * 0.07) * ramp(k * 0.1, k * 0.1 + 0.3, u)
            spur(cx + dx * at, cy + dy * at, dir + TAU / 6, branch, 1.1 * s)
            spur(cx + dx * at, cy + dy * at, dir - TAU / 6, branch, 1.1 * s)
        end
    end
end

local function burst(cx, cy, age, w, h, s, count, power)
    if age >= 1.6 then return end
    count, power = count or 84, power or 1
    draw.NoTexture()
    local carry = (1 - math.exp(-2.6 * age)) / 2.6
    for i = 1, count do
        local p, q, k = hash(i, 3), hash(i, 7), hash(i, 11)
        local life = 0.75 + 0.8 * k
        if age < life then
            local dir = i / count * TAU + (p - 0.5) * 0.5
            local speed = h * (0.35 + 2.1 * q * q) * power
            local x = cx + math.cos(dir) * speed * carry * 1.25
            local y = cy + math.sin(dir) * speed * carry + h * 0.34 * age * age
            local size = (7 + 30 * k * k) * s * (0.55 + 0.45 * power)
            local turn = dir + (p - 0.5) * 11 * age
            local fade = (1 - age / life) ^ 1.3
            local c, d = math.cos(turn), math.sin(turn)
            local tx, ty = x + c * size * 1.5, y + d * size * 1.5
            local bx, by = x - c * size * 0.9, y - d * size * 0.9
            local ux, uy = -d * size * 0.38, c * size * 0.38
            surface.SetDrawColor(NIGHT.r, NIGHT.g, NIGHT.b, 90 * fade)
            wedge(tx + 1.5 * s, ty + 3 * s, x + ux * 1.25, y + uy * 1.25 + 2 * s, bx, by + 3 * s)
            wedge(tx + 1.5 * s, ty + 3 * s, x - ux * 1.25, y - uy * 1.25 + 2 * s, bx, by + 3 * s)
            surface.SetDrawColor(ICE.r, ICE.g, ICE.b, 235 * fade)
            wedge(tx, ty, x + ux, y + uy, bx, by)
            surface.SetDrawColor(DEEP.r + 40, DEEP.g + 50, DEEP.b + 50, 225 * fade)
            wedge(tx, ty, x - ux, y - uy, bx, by)
        end
    end
end

local rim, rimW, rimH = {}, 0, 0

local function edges(w, h)
    if rimW == w and rimH == h then return end
    rim, rimW, rimH = {}, w, h
    local total, at, i = 2 * (w + h), 0, 0
    while at < total do
        i = i + 1
        local p = { base = h * (0.018 + 0.034 * hash(i, 5)), len = 0.22 + 0.78 * hash(i, 9) ^ 2, lean = (hash(i, 13) - 0.5) * 0.9, seed = hash(i, 17) }
        local d = at
        if d < w then p.x, p.y, p.nx, p.ny = d, 0, 0, 1
        elseif d < w + h then p.x, p.y, p.nx, p.ny = w, d - w, -1, 0
        elseif d < 2 * w + h then p.x, p.y, p.nx, p.ny = w - (d - w - h), h, 0, -1
        else p.x, p.y, p.nx, p.ny = 0, h - (d - 2 * w - h), 1, 0 end
        local corner = 1 - math.min(1, math.min(p.x + p.y, w - p.x + p.y, p.x + h - p.y, w - p.x + h - p.y) / (h * 0.55))
        p.len = p.len * (0.5 + 0.8 * corner)
        rim[i] = p
        at = at + p.base * 1.15
    end
end

local function frost(w, h, level, gone)
    if level <= 0.01 or gone >= 1 then return end
    edges(w, h)
    draw.NoTexture()
    local fade = (1 - gone) ^ 2
    for _, p in ipairs(rim) do
        local len = h * 0.115 * level * p.len
        local push = gone > 0 and -h * 0.06 * gone * (0.4 + p.seed) or 0
        local tx, ty = -p.ny, p.nx
        local x, y = p.x + p.nx * push, p.y + p.ny * push + (gone > 0 and h * 0.05 * gone * gone or 0)
        local ex, ey = x + p.nx * len + tx * p.lean * p.base, y + p.ny * len + ty * p.lean * p.base
        surface.SetDrawColor(ICE.r, ICE.g, ICE.b, (34 + 22 * p.seed) * fade)
        wedge(x - tx * p.base, y - ty * p.base, x, y, ex, ey)
        surface.SetDrawColor(FACE.r, FACE.g, FACE.b, (18 + 12 * p.seed) * fade)
        wedge(x, y, x + tx * p.base, y + ty * p.base, ex, ey)
    end
end

local faces = {}

local function font(px, weight)
    local size = math.Clamp(math.Round(px * ScrH() / 1080), 8, 160)
    local name = ID .. size .. "." .. weight
    if not faces[name] then
        faces[name] = true
        surface.CreateFont(name, { font = weight > 700 and "Montserrat Bold" or "Montserrat SemiBold", size = size, weight = weight, antialias = true, extended = true })
    end
    return name
end

local shade = Color(0, 0, 0)

local function tint(c, a)
    shade.r, shade.g, shade.b, shade.a = c.r, c.g, c.b, math.Clamp(a, 0, 255)
    return shade
end

local function title(t, a, w, h, s)
    local age = t - a.Plant
    if age < 0 then return end
    local out = smooth(a.Combat + 0.5, a.Combat + 1.5, t)
    local alpha = 255 * (1 - out)
    if alpha <= 1 then return end

    local face = font(112, 800)
    local text = G.Cfg().Title or "Frost Giant"
    surface.SetFont(face)
    local tw, th = surface.GetTextSize(text)
    local cx, cy = w * 0.5, h * 0.255 - out * 18 * s
    local open = (1 - (1 - ramp(0, 0.42, age)) ^ 3) * (tw * 0.5 + 30 * s)
    local slam = (1 - ramp(0, 0.16, age)) ^ 2 * 14 * s
    local y = cy - slam

    local l, r = math.floor(cx - open), math.ceil(cx + open)
    local top, bottom = math.floor(y - th * 0.7), math.ceil(y + th * 0.7)
    local mid = math.floor(y + th * 0.03)
    local heat = 1 - smooth(0, 0.9, age)

    render.SetScissorRect(l, top, r, bottom, true)
    for k = 0, 7 do
        local ang = k * TAU / 8
        draw.SimpleText(text, face, cx + math.cos(ang) * 3 * s, y + math.sin(ang) * 3 * s + 2 * s, tint(NIGHT, alpha * 0.55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    render.SetScissorRect(l, top, r, mid, true)
    draw.SimpleText(text, face, cx, y, tint(ICE, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    render.SetScissorRect(l, mid, r, bottom, true)
    draw.SimpleText(text, face, cx, y, tint(LOW, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    if heat > 0.01 then draw.SimpleText(text, face, cx, y, tint(color_white, alpha * heat), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
    render.SetScissorRect(0, 0, 0, 0, false)

    draw.NoTexture()
    local line, ly = (tw * 0.5 + 60 * s) * (1 - (1 - ramp(0.1, 0.75, age)) ^ 3), y + th * 0.56
    ink(ICE, FACE, 0.3, heat, alpha * 0.9)
    wedge(cx, ly - 2.4 * s, cx + line, ly, cx, ly + 2.4 * s)
    wedge(cx, ly - 2.4 * s, cx - line, ly, cx, ly + 2.4 * s)

    local ev = X.Events and X.Events.giant
    if ev and ev.line and ev.line ~= "" then
        local show2 = smooth(0.55, 1.1, age)
        local small = font(34, 600)
        local sy = ly + 34 * s + (1 - show2) * 10 * s
        draw.SimpleText(ev.line, small, cx + 1.5 * s, sy + 2.5 * s, tint(NIGHT, alpha * show2 * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(ev.line, small, cx, sy, tint(ICE, alpha * show2), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function struck(t)
    local n = 0
    for i, at in ipairs(show.strikes) do
        if t < at then break end
        n = i
    end
    return n
end

local function paint()
    if not show or hidden() then return end
    if MutinyHUD and isfunction(MutinyHUD.Hidden) and MutinyHUD.Hidden() then return end

    local scene = G.ArrivalScene()
    if not scene or not scene.t then return end

    local t, a = scene.t, G.Cfg().Arrival
    local w, h = ScrW(), ScrH()
    local s = h / 1080
    local n = struck(t)
    if n == 0 then return end

    local cx, cy, size = w * 0.5, h * 0.235, 172 * s
    local after = t - a.Breach
    local since = t - show.strikes[n]
    local level = (n - 1 + (1 - (1 - ramp(0, 0.45, since)) ^ 3)) / #show.strikes
    frost(w, h, level * (0.55 + 0.45 * level), after > 0 and ramp(0, 0.9, after) or 0)

    if after < 0 then
        local last = n == #show.strikes
        bloom(cx, cy, size, since, n / #show.strikes, s)
        if n > 1 then burst(cx, cy, since, w, h, s, 22, 0.5) end
        if n > 1 and since < 0.8 then numeral(ORDER[n - 1], cx, cy, size, 9, since + 0.0001, 1, 0, s) end
        local stress = 0
        if last then
            for i, left in ipairs(TICKS) do
                if t >= a.Breach - left then stress = i / #TICKS end
            end
        end
        local alpha = last and 1 or (1 - 0.6 * smooth(1.1, 2.2, since))
        numeral(ORDER[n], cx, cy, size * (last and 1.3 or 1), since, 0, alpha, stress, s)
    else
        if after < 1 then numeral(ORDER[#ORDER], cx, cy, size * 1.3, 9, after + 0.0001, 1, 1, s) end
        burst(cx, cy, after, w, h, s)
        if after < 0.4 then
            local u = 1 - after / 0.4
            surface.SetDrawColor(232, 246, 255, 120 * u * u)
            surface.DrawRect(0, 0, w, h)
        end
        title(t, a, w, h, s)
    end
end

local function voice(path, volume, pitch)
    local ply = LocalPlayer()
    if hidden() or not IsValid(ply) then return end
    ply:EmitSound(path, 75, math.Clamp(pitch or 100, 1, 255), math.Clamp(volume, 0, 1))
    if show then show.played[path] = true end
end

local function toward(path, volume, pitch, dist)
    if hidden() or not show then return end
    local dir = show.site - EyePos()
    dir.z = 0
    if dir:LengthSqr() < 1 then dir = Vector(1, 0, 0) end
    dir:Normalize()
    sound.Play(path, EyePos() + dir * (dist or 260), 90, math.Clamp(pitch or 100, 1, 255), math.Clamp(volume, 0, 1))
end

local function loop(key, path, volume, pitch, fade)
    local ply = LocalPlayer()
    if not show or hidden() or not IsValid(ply) then return end
    local patch = show.loops[key]
    if not patch then
        patch = CreateSound(ply, path)
        if not patch then return end
        show.loops[key] = patch
        patch:PlayEx(0, pitch)
    end
    patch:ChangeVolume(volume, fade or 1)
    patch:ChangePitch(pitch, fade or 1)
end

local function release(key, fade)
    local patch = show and show.loops[key]
    if not patch then return end
    patch:FadeOut(fade)
    show.loops[key] = nil
end

local function quiet(fade)
    for key, patch in pairs(show.loops) do
        patch:FadeOut(fade)
        show.loops[key] = nil
    end
end

local function still()
    local ply = LocalPlayer()
    for path in pairs(show.played) do
        if IsValid(ply) then ply:StopSound(path) end
    end
    show.played = {}
end

local function shake(power, freq, time)
    if not hidden() then util.ScreenShake(EyePos(), power, freq or 5, time or 1, 400) end
end

local function near()
    return 1 - ramp(500, 4200, EyePos():Distance(show.site))
end

local function heading()
    local dir = show.site - EyePos()
    dir.z = 0
    if dir:LengthSqr() < 1 then return Vector(1, 0, 0) end
    dir:Normalize()
    return dir
end

local function outside()
    local scene = show and G.ArrivalScene()
    return scene and scene.outside and not hidden()
end

local function kick(power)
    if not outside() then return end
    local eye = EyePos()
    local emitter = ParticleEmitter(eye)
    if not emitter then return end
    for i = 1, math.floor(26 + 34 * power) do
        local ang, dist = math.Rand(0, TAU), 70 + 830 * math.Rand(0, 1) ^ 0.8
        local from = eye + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 50)
        local tr = util.TraceLine({ start = from, endpos = from - Vector(0, 0, 420), mask = MASK_SOLID_BRUSHONLY })
        if tr.Hit and not tr.StartSolid and tr.HitNormal.z > 0.6 then
            local p = emitter:Add("particle/snow", tr.HitPos + Vector(0, 0, 2))
            if p then
                p:SetVelocity(Vector(math.Rand(-45, 45), math.Rand(-45, 45), math.Rand(60, 130 + 170 * power)))
                p:SetGravity(Vector(0, 0, -330))
                p:SetDieTime(math.Rand(0.6, 1.15))
                p:SetStartAlpha(215)
                p:SetEndAlpha(0)
                p:SetStartSize(math.Rand(1.6, 3.6))
                p:SetEndSize(0.6)
                p:SetColor(236, 246, 255)
            end
            if i % 3 == 0 then
                local puff = emitter:Add("particle/particle_smokegrenade", tr.HitPos + Vector(0, 0, 6))
                if puff then
                    puff:SetVelocity(Vector(math.Rand(-26, 26), math.Rand(-26, 26), 18 + 34 * power))
                    puff:SetDieTime(math.Rand(0.9, 1.5))
                    puff:SetStartAlpha(22 + 26 * power)
                    puff:SetEndAlpha(0)
                    puff:SetStartSize(8)
                    puff:SetEndSize(34 + 44 * power)
                    puff:SetRoll(math.Rand(0, 360))
                    puff:SetColor(222, 236, 248)
                    puff:SetAirResistance(40)
                end
            end
        end
    end
    emitter:Finish()
end

local function streaks(count, low, high, sign, life)
    if not outside() then return end
    local eye, dir = EyePos(), heading()
    local side = Vector(-dir.y, dir.x, 0)
    local emitter = ParticleEmitter(eye)
    if not emitter then return end
    for _ = 1, count do
        local pos = eye + dir * math.Rand(-120, 420) * sign * -1 + side * math.Rand(-460, 460) + Vector(0, 0, math.Rand(-55, 230))
        local p = emitter:Add("particle/snow", pos)
        if p then
            p:SetVelocity(dir * math.Rand(low, high) * sign + Vector(0, 0, math.Rand(-40, 90)))
            p:SetDieTime(math.Rand(life * 0.6, life))
            p:SetStartAlpha(0)
            p:SetEndAlpha(170)
            p:SetStartSize(1.1)
            p:SetEndSize(1.5)
            p:SetStartLength(8)
            p:SetEndLength(26)
            p:SetColor(236, 246, 255)
        end
    end
    emitter:Finish()
end

local function blast()
    local current = show
    timer.Simple(math.min(5, EyePos():Distance(show.site) / 1750), function()
        if not show or show ~= current then return end
        kick(1)
        streaks(110, 900, 1900, -1, 0.75)
        voice("ambient/wind/windgust_strong.wav", 0.75, 88)
    end)
end

local function strike(i, total)
    local k = i / total
    local last = i == total
    local gain = 1 - 0.26 * k
    toward("ambient/machines/thumper_hit.wav", (0.5 + 0.45 * k) * gain, 70 - 18 * k, 240)
    voice("ambient/atmosphere/hole_hit1.wav", (0.42 + 0.48 * k) * gain, 76 - 18 * k)
    voice("zpn/sfx/zpn_ice_explo.wav", (0.24 + 0.4 * k) * gain, 62 - 20 * k)
    voice("ambient/levels/canals/windchime5.wav", 0.2 + 0.18 * k, 58 - 8 * k)
    if i > 1 then voice(BREAKS[i % 3 + 1], 0.34 + 0.22 * k, 112 - 26 * k) end
    voice("ambient/levels/canals/windchime2.wav", 0.16 + 0.1 * k, 124 - 4 * i)
    if i >= 6 then toward("ambient/atmosphere/cave_hit2.wav", (0.3 + 0.4 * k) * gain, 74 - 12 * k, 420) end
    shake(1 + 3.5 * k + 3 * k * near(), 4.5, 0.9 + 0.7 * k)
    kick(0.15 + 0.65 * k)
    if last then voice("ambient/atmosphere/cave_hit5.wav", 0.7, 52) end
end

local function score(a, strikes)
    local cues = {}
    local function at(time, fn) cues[#cues + 1] = { time = time, fn = fn } end
    local B = a.Breach

    at(0, function()
        voice("ambient/wind/wind_moan4.wav", 0.5, 78)
        loop("drone", "ambient/atmosphere/tone_quiet.wav", 0.34, 62, 9)
    end)
    at(a.Aurora, function()
        voice("ambient/levels/canals/windchime4.wav", 0.34, 84)
        loop("howl", "ambient/levels/caves/cave_howl_loop1.wav", 0.16, 92, 8)
    end)
    at(a.Aurora + 3.2, function() voice("ambient/levels/canals/windchime5.wav", 0.28, 70) end)
    at(a.Aurora + 8, function() toward("ambient/materials/icegrind1.wav", 0.5, 62, 420) end)

    at(a.Fracture, function()
        toward("physics/glass/glass_largesheet_break1.wav", 0.75, 58, 320)
        voice("ambient/atmosphere/hole_hit2.wav", 0.5, 66)
        toward("ambient/atmosphere/cave_hit1.wav", 0.5, 70, 420)
        shake(2.2 + 3 * near(), 4, 1.4)
    end)
    for k, dt in ipairs({ 2.6, 5.4, 8.8, 11.2, 14.6, 17 }) do
        at(a.Fracture + dt, function()
            toward("physics/glass/glass_strain" .. (k % 4 + 1) .. ".wav", 0.34 + 0.03 * k, 74 - k * 2, 340)
        end)
    end
    at(a.Fracture + 10, function() loop("growl1", "npc/antlion_guard/growl_idle.wav", 0.34, 46, 0.4) end)
    at(a.Fracture + 14, function() release("growl1", 1.2) end)

    at(a.Procession, function()
        toward("zpn/sfx/zpn_ice_explo.wav", 0.62, 66, 340)
        voice("ambient/atmosphere/cave_hit5.wav", 0.42, 72)
        loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.2, 64, 6)
        loop("howl", "ambient/levels/caves/cave_howl_loop1.wav", 0.26, 84, 8)
        shake(2 + 4 * near(), 4, 1.6)
    end)
    at(a.Procession + 8, function() toward("zpn/sfx/zpn_boss_howl_slow.wav", 0.3, 48, 420) end)
    for _, time in ipairs(a.Pulses) do
        if time < strikes[1] then
            at(time, function()
                toward("ambient/machines/thumper_hit.wav", 0.42, 58, 320)
                voice("ambient/atmosphere/hole_hit1.wav", 0.3, 62)
                shake(1.2 + 2 * near(), 4, 1)
            end)
        end
    end

    at(strikes[1] - 2.4, function() voice("ambient/wind/windgust_strong.wav", 0.34, 72) end)
    for i, time in ipairs(strikes) do at(time, function() strike(i, #strikes) end) end

    at(strikes[2] + 0.3, function() toward("zpn/sfx/zpn_ice_explo.wav", 0.5, 78, 340) end)
    at(strikes[3] + 2, function() loop("growl2", "npc/antlion_guard/growl_high.wav", 0.4, 48, 0.3) end)
    at(strikes[3] + 5, function() release("growl2", 1) end)
    at(strikes[4] + 0.4, function()
        loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.34, 61, 3)
        toward("zpn/sfx/zpn_boss_howl_slow.wav", 0.42, 52, 360)
    end)
    at(strikes[5] + 1.8, function() voice("ambient/materials/icegrind1.wav", 0.5, 70) end)
    at(strikes[6] + 0.5, function()
        loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.48, 58, 3)
        loop("drone", "ambient/atmosphere/tone_quiet.wav", 0.5, 54, 4)
        toward("npc/antlion_guard/angry1.wav", 0.45, 50, 340)
    end)
    at(strikes[7] + 0.5, function()
        voice("ambient/wind/windgust_strong.wav", 0.42, 82)
        voice("ambient/materials/icegrind1.wav", 0.6, 64)
    end)
    at(strikes[8] + 0.4, function()
        loop("rumble", "ambient/atmosphere/city_rumble_loop1.wav", 0.66, 55, 2)
        toward("zpn/sfx/zpn_boss_howl_fast.wav", 0.5, 56, 320)
    end)
    at(strikes[9] + 0.3, function()
        voice("ambient/wind/windgust_strong.wav", 0.6, 92)
        loop("growl3", "npc/antlion_guard/growl_high.wav", 0.5, 50, 0.15)
        shake(2.5 + 3 * near(), 9, 2.4)
    end)
    at(strikes[9] + 3, function() release("growl3", 0.8) end)

    at(strikes[10] - 0.04, function()
        still()
        quiet(0.35)
    end)
    for i, left in ipairs(TICKS) do
        at(B - left, function()
            voice("physics/glass/glass_impact_bullet" .. (i % 2 == 0 and 1 or 4) .. ".wav", 0.16 + 0.055 * i, 92 - 4 * i)
            if i > 2 then shake(0.4 + 0.25 * i, 12, 0.25) end
        end)
    end
    at(B - 1.05, function()
        still()
    end)

    at(B, function()
        toward("ambient/explosions/explode_9.wav", 0.95, 60, 240)
        toward("ambient/explosions/explode_5.wav", 0.6, 72, 380)
        voice("physics/glass/glass_largesheet_break3.wav", 0.8, 72)
        voice("ambient/levels/labs/teleport_postblast_thunder1.wav", 0.6, 78)
        voice("ambient/machines/thumper_hit.wav", 0.8, 52)
        shake(5 + 16 * near(), 5, 2.4)
    end)
    at(B + 0.45, function()
        toward("zpn/sfx/zpn_boss_spawn.wav", 0.9, 84, 260)
        toward("zpn/sfx/zpn_boss_howl_slow.wav", 0.85, 74, 300)
    end)
    for step = 0, 40 do
        at(strikes[9] + 0.45 + step * 0.06, function() streaks(2 + math.floor(step / 8), 420 + step * 18, 760 + step * 26, 1, 0.55) end)
    end
    at(B + 0.02, blast)
    at(a.Plant, function()
        toward("zpn/sfx/zpn_boss_smash.wav", 0.9, 68, 240)
        voice("ambient/explosions/explode_5.wav", 0.5, 54)
        voice("physics/glass/glass_largesheet_break1.wav", 0.6, 66)
        shake(4 + 12 * near(), 6, 1.6)
    end)
    at(a.Combat, function()
        toward("npc/antlion_guard/angry3.wav", 0.85, 62, 260)
        voice("ambient/wind/windgust_strong.wav", 0.5, 70)
    end)

    table.sort(cues, function(x, y) return x.time < y.time end)
    return cues
end

function G.StopOverture()
    if not show then return end
    still()
    quiet(0.4)
    show = nil
end

local turnSeen = GetGlobal2Float("MutinyXmas.GiantStageAt", 0)

local function boss()
    if IsValid(G.OvertureBoss) then return G.OvertureBoss end
    G.OvertureBoss = ents.FindByClass("mutiny_xmas_giant")[1]
    return G.OvertureBoss
end

local function turn()
    local at = GetGlobal2Float("MutinyXmas.GiantStageAt", 0)
    if at == turnSeen then return end
    turnSeen = at
    local stage, ent = GetGlobal2Int("MutinyXmas.GiantStage", 0), boss()
    local ply = LocalPlayer()
    if stage < 2 or CurTime() - at > 2 or not IsValid(ent) or not IsValid(ply) or hidden() then return end
    local pos = ent:GetPos()
    if pos:DistToSqr(EyePos()) > 4200 ^ 2 then return end
    sound.Play("zpn/sfx/zpn_boss_howl_slow.wav", pos + Vector(0, 0, 140), 105, 72, 1)
    sound.Play("ambient/materials/icegrind1.wav", pos + Vector(0, 0, 60), 100, 88, 1)
    ply:EmitSound("ambient/atmosphere/hole_hit1.wav", 75, 58, 0.6)
    timer.Simple(1.2, function()
        if not IsValid(ply) or hidden() then return end
        ply:EmitSound("ambient/machines/thumper_hit.wav", 75, 56, 0.7)
        util.ScreenShake(EyePos(), 7, 5, 1.1, 400)
    end)
end

local function direct()
    turn()
    local scene = G.ArrivalScene and G.ArrivalScene()
    if not scene or not scene.t then
        if show then G.StopOverture() end
        return
    end

    if not show or show.scene ~= scene then
        G.StopOverture()
        local a = G.Cfg().Arrival
        local strikes = {}
        for i, left in ipairs(G.ArrivalStrikes) do strikes[i] = a.Breach - left end
        show = { scene = scene, site = scene.site, strikes = strikes, cues = score(a, strikes), cursor = 1, loops = {}, played = {} }
        while show.cues[show.cursor] and show.cues[show.cursor].time < scene.t - 0.4 do show.cursor = show.cursor + 1 end
    end

    while show and show.cues[show.cursor] and show.cues[show.cursor].time <= scene.t do
        local cue = show.cues[show.cursor]
        show.cursor = show.cursor + 1
        if scene.t - cue.time < 0.65 then cue.fn() end
    end
end

hook.Add("Think", ID, direct)
hook.Add("HUDPaint", ID, paint)
hook.Add("ShutDown", ID, G.StopOverture)
hook.Add("PreCleanupMap", ID, G.StopOverture)

