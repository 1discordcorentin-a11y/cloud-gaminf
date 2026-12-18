-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_snowball.lua
local X = MutinyXmas
local S = X.Snowball
local CFG = S.Config
local NET = CFG.Net

S.Client = S.Client or {}

local C = S.Client
C.hits = C.hits or 0
C.rank = C.rank or 0
C.markAt = C.markAt or 0
C.splats = C.splats or {}

local splats = C.splats

local SNOW = Color(238, 243, 247)
local MUTED = Color(166, 171, 176)
local SHADOW = Color(0, 0, 0, 180)
local CHIP_ID = "xmas_brawl"
local SEGMENTS = 64
local UP = Vector(0, 0, 1)

local function Font(size, ss)
    if MutinyHUD and MutinyHUD.Font then return MutinyHUD.Font(size, ss) end

    return "DermaDefault"
end

local function Rand(a, b)
    return a + math.random() * (b - a)
end

local function Blob(x, y, r, smooth)
    local ring = {}

    if smooth then
        local p1, p2 = Rand(0, math.pi * 2), Rand(0, math.pi * 2)
        local a1, a2 = Rand(0.06, 0.14), Rand(0.04, 0.09)

        for i = 0, 17 do
            local a = i / 18 * math.pi * 2
            local k = 1 + a1 * math.sin(2 * a + p1) + a2 * math.sin(3 * a + p2) + Rand(-0.035, 0.035)
            ring[#ring + 1] = { math.cos(a) * k, math.sin(a) * k }
        end
    else
        local rot = Rand(0, math.pi * 2)

        for i = 0, 6 do
            local a = rot + i / 7 * math.pi * 2
            local k = Rand(0.75, 1.1)
            ring[#ring + 1] = { math.cos(a) * k, math.sin(a) * k }
        end
    end

    return { x = x, y = y, r = r, ring = ring, drift = Rand(0.6, 1.4) }
end

local function NewSplat(rel)
    local blobs, crumbs, flakes = {}, {}, {}

    local function Side(left, heavy)
        local cy = Rand(0.3, 0.7)
        local x0 = left and 0 or 1
        local dir = left and 1 or -1

        for _ = 1, math.random(heavy and 6 or 4, heavy and 8 or 5) do
            blobs[#blobs + 1] = Blob(x0 + dir * Rand(-0.02, 0.03), cy + Rand(-0.13, 0.13), heavy and Rand(50, 100) or Rand(40, 80), true)
        end

        for _ = 1, math.random(10, 16) do
            crumbs[#crumbs + 1] = Blob(x0 + dir * Rand(0.035, 0.15), cy + Rand(-0.22, 0.22), Rand(2.5, 10), false)
        end

        for _ = 1, math.random(2, 4) do
            flakes[#flakes + 1] = { x = x0 + dir * Rand(0.03, 0.11), y = cy + Rand(-0.2, 0.2), r = Rand(6, 12), rot = Rand(0, 60) }
        end
    end

    local function Edge(y0, inward)
        local cx = Rand(0.25, 0.75)

        for _ = 1, math.random(4, 6) do
            blobs[#blobs + 1] = Blob(cx + Rand(-0.12, 0.12), y0 - inward * Rand(-0.02, 0.03), Rand(44, 86), true)
        end

        for _ = 1, math.random(8, 12) do
            crumbs[#crumbs + 1] = Blob(cx + Rand(-0.2, 0.2), y0 + inward * Rand(0.05, 0.16), Rand(2.5, 9), false)
        end

        for _ = 1, math.random(1, 3) do
            flakes[#flakes + 1] = { x = cx + Rand(-0.18, 0.18), y = y0 + inward * Rand(0.03, 0.1), r = Rand(6, 11), rot = Rand(0, 60) }
        end
    end

    if math.abs(rel) <= 50 then
        Side(true, false)
        Side(false, false)
        Edge(0, 1)
    elseif rel > 50 and rel <= 130 then
        Side(true, true)
    elseif rel < -50 and rel >= -130 then
        Side(false, true)
    else
        Edge(1, -1)
    end

    splats[#splats + 1] = { born = RealTime(), life = CFG.SlowTime + 0.5, blobs = blobs, crumbs = crumbs, flakes = flakes }

    while #splats > 3 do table.remove(splats, 1) end
end

local poly = {}

local function Poly(b, cx, cy, r)
    local n = #b.ring

    poly[1] = poly[1] or {}
    poly[1].x, poly[1].y = cx, cy

    for i = 1, n do
        local v = poly[i + 1] or {}
        poly[i + 1] = v
        v.x = cx + b.ring[i][1] * r
        v.y = cy + b.ring[i][2] * r
    end

    local close = poly[n + 2] or {}
    poly[n + 2] = close
    close.x, close.y = poly[2].x, poly[2].y

    for i = #poly, n + 3, -1 do poly[i] = nil end

    surface.DrawPoly(poly)
end

local function Flake(x, y, r, rot, w)
    for i = 0, 2 do
        surface.DrawTexturedRectRotated(x, y, r * 2, w, rot + i * 60)
    end

    for i = 0, 5 do
        local a = rot + i * 60
        local rad = math.rad(a)
        surface.DrawTexturedRectRotated(x + math.cos(rad) * r * 0.58, y - math.sin(rad) * r * 0.58, r * 0.5, w, a + 90)
    end
end

local function DrawSplat(sp, now, ss, w, h)
    local age = now - sp.born
    local alpha = math.Clamp((sp.life - age) / 0.55, 0, 1)
    if alpha <= 0 then return false end

    local pop = 0.86 + 0.14 * math.min(age / 0.07, 1)
    local slide = (age ^ 1.6) * 9 * ss

    surface.SetDrawColor(36, 46, 58, 70 * alpha)
    for _, b in ipairs(sp.blobs) do
        Poly(b, b.x * w, b.y * h + slide * b.drift + 2 * ss, b.r * ss * pop * 1.03)
    end

    surface.SetDrawColor(212, 221, 231, 240 * alpha)
    for _, b in ipairs(sp.blobs) do
        Poly(b, b.x * w, b.y * h + slide * b.drift, b.r * ss * pop)
    end

    surface.SetDrawColor(246, 248, 251, 245 * alpha)
    for _, b in ipairs(sp.blobs) do
        local r = b.r * ss * pop
        Poly(b, b.x * w - r * 0.1, b.y * h + slide * b.drift - r * 0.12, r * 0.74)
    end

    surface.SetDrawColor(240, 244, 248, 230 * alpha)
    for _, b in ipairs(sp.crumbs) do
        Poly(b, b.x * w, b.y * h + slide * 0.6 * b.drift, b.r * ss * pop)
    end

    surface.SetDrawColor(250, 252, 255, 220 * alpha)
    local fw = math.max(1.2, 1.5 * ss)
    for _, f in ipairs(sp.flakes) do
        Flake(f.x * w, f.y * h + slide * 0.4, f.r * ss, f.rot + age * 8, fw)
    end

    return true
end

hook.Add("HUDPaintBackground", "MutinyXmas.SnowSplat", function()
    if #splats == 0 then return end

    local now = RealTime()
    local ss = ScrH() / 1080
    local w, h = ScrW(), ScrH()

    draw.NoTexture()

    for i = #splats, 1, -1 do
        if not DrawSplat(splats[i], now, ss, w, h) then table.remove(splats, i) end
    end
end)

local MARK_LIFE = 0.28

local function DrawMark(ss)
    local age = RealTime() - C.markAt
    if age > MARK_LIFE or age < 0 then return end

    local a = 1 - age / MARK_LIFE
    local cx, cy = ScrW() * 0.5, ScrH() * 0.5
    local len = 7 * ss
    local gap = 7 * ss + age * 12 * ss
    local width = math.max(1.5, 2 * ss)

    draw.NoTexture()
    surface.SetDrawColor(SNOW.r, SNOW.g, SNOW.b, 235 * a)

    for i = 0, 3 do
        local ang = 45 + i * 90
        local rad = math.rad(ang)
        local d = gap + len * 0.5
        surface.DrawTexturedRectRotated(cx + math.cos(rad) * d, cy - math.sin(rad) * d, len, width, ang)
    end
end

local function Shadowed(text, font, x, y, col)
    draw.SimpleText(text, font, x + 1, y + 1, SHADOW, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, x, y, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function DrawPileHint(lp, ss)
    local tr = lp:GetEyeTrace()
    local ent = tr.Entity
    if not IsValid(ent) or ent:GetClass() ~= CFG.Pile then return end
    if tr.StartPos:DistToSqr(tr.HitPos) > 140 * 140 then return end

    local key = input.LookupBinding("+use") or "E"
    Shadowed(string.upper(key) .. "  Pack snowballs", Font(16, ss), ScrW() * 0.5, ScrH() * 0.5 + 56 * ss, SNOW)
end

hook.Add("HUDPaint", "MutinyXmas.Snowball", function()
    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() then return end

    local ss = ScrH() / 1080

    DrawMark(ss)
    DrawPileHint(lp, ss)
end)

net.Receive(NET, function()
    local kind = net.ReadUInt(3)

    if kind == 1 then
        NewSplat(net.ReadInt(10))
    elseif kind == 2 then
        C.hits = net.ReadUInt(12)
        C.rank = net.ReadUInt(8)
        C.active = net.ReadBool()
    elseif kind == 3 then
        C.markAt = RealTime()

        local lp = LocalPlayer()
        if IsValid(lp) then
            lp:EmitSound("physics/body/body_medium_impact_soft" .. math.random(1, 7) .. ".wav", 45, math.random(135, 150), 0.25, CHAN_STATIC)
        end
    end
end)

local ring

local function BuildRing(ev)
    local pts = {}
    local r = CFG.Brawl.Radius
    local tr = { mask = MASK_SOLID_BRUSHONLY }

    for i = 1, SEGMENTS do
        local a = (i - 1) / SEGMENTS * math.pi * 2
        local p = ev.pos + Vector(math.cos(a) * r, math.sin(a) * r, 0)

        tr.start = p + Vector(0, 0, 120)
        tr.endpos = p - Vector(0, 0, 400)

        local hit = util.TraceLine(tr)
        pts[i] = (hit.Hit and not hit.StartSolid and not hit.HitSky) and (hit.HitPos + hit.HitNormal * 1.5) or false
    end

    return { key = ev.start, pos = ev.pos, pts = pts }
end

local function Ring(ev)
    if not ring or ring.key ~= ev.start or ring.pos ~= ev.pos then
        ring = BuildRing(ev)
    end

    return ring.pts
end

local RING_COLOR = Color(238, 243, 247, 150)
local RING_WIDTH = 5

hook.Add("PostDrawTranslucentRenderables", "MutinyXmas.BrawlRing", function(depth, sky)
    if depth or sky then return end

    local ev = X.Events and X.Events.brawl
    if not ev or not ev.pos then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local reach = CFG.Brawl.Radius + 2500
    if lp:GetPos():DistToSqr(ev.pos) > reach * reach then return end

    local pts = Ring(ev)

    render.SetColorMaterial()

    for i = 1, SEGMENTS, 2 do
        local a, b = pts[i], pts[i % SEGMENTS + 1]

        if a and b then
            local side = (b - a):Cross(UP)
            side:Normalize()
            side:Mul(RING_WIDTH * 0.5)

            render.DrawQuad(a + side, b + side, b - side, a - side, RING_COLOR)
            render.DrawQuad(a - side, b - side, b + side, a + side, RING_COLOR)
        end
    end
end)

hook.Add("MutinyXmas.EventChanged", "MutinyXmas.Brawl", function(id, ev)
    if id ~= "brawl" then return end

    if not ev then
        ring = nil
        C.hits, C.rank, C.active, C.brawl = 0, 0, false, nil
        return
    end

    if C.brawl ~= ev.start then
        C.brawl = ev.start
        C.hits, C.rank = 0, 0
    end
end)

local chip = { text = "", color = SNOW, icon = "scb/emojis/dart.png" }

timer.Create("MutinyXmas.BrawlChip", 0.5, 0, function()
    if not MutinyEvent or not MutinyEvent.SetChip or not MutinyEvent.CustomChips then return end

    local ev = X.Events and X.Events.brawl
    local lp = LocalPlayer()
    local show = ev ~= nil and ev.pos ~= nil and IsValid(lp) and (C.hits > 0 or S.InRingPos(lp:GetPos(), ev.pos, 0))

    if not show then
        if MutinyEvent.CustomChips[CHIP_ID] then MutinyEvent.RemoveChip(CHIP_ID) end
        return
    end

    if MutinyEvent.CustomChips[CHIP_ID] ~= chip then
        MutinyEvent.SetChip(CHIP_ID, chip)
    end

    chip.text = "Your hits: " .. C.hits .. (C.rank > 0 and (", " .. S.Ordinal(C.rank)) or "")
end)

