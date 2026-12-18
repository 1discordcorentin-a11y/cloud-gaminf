-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/harvest/cl_harvest.lua

if SERVER then return end

local IsValid = IsValid
local CurTime = CurTime
local RealTime = RealTime
local FrameTime = FrameTime
local math = math
local draw = draw
local surface = surface
local net = net
local hook = hook
local string = string
local vgui = vgui

zpn = zpn or {}
zpn.Harvest = zpn.Harvest or {}
zpn.Harvest.Client = zpn.Harvest.Client or { mine = 0, shown = 0 }

local S = zpn.Harvest.Client
S.kick = S.kick or 0
S.last = S.last or 0

if IsValid(S.banner) then
    MutinyHUD.BannerRelease(S.banner)
    S.banner:Remove()
    S.banner = nil
end

local MUTED = Color(166, 171, 176)
local MOON_DARK = Color(16, 16, 16, 240)

local SEG = 40
local RING = {}
for i = 1, SEG do
    local a = math.rad((i - 1) * (360 / SEG))
    RING[i] = { c = math.cos(a), s = math.sin(a) }
end

local COLS = 20
local COL = {}
for j = 0, COLS do
    local a = math.pi - math.pi * j / COLS
    COL[j] = { c = math.cos(a), s = math.sin(a), top = 0, bot = 0, cap = 0 }
end

local poly = {}
for i = 1, SEG do
    poly[i] = { x = 0, y = 0 }
end

local quad = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

local SOULS = {
    { x = -0.42, speed = 0.21, phase = 0.05, size = 1.0 },
    { x = 0.18, speed = 0.27, phase = 0.38, size = 0.8 },
    { x = -0.08, speed = 0.17, phase = 0.71, size = 1.15 },
    { x = 0.46, speed = 0.24, phase = 0.55, size = 0.9 },
    { x = -0.25, speed = 0.31, phase = 0.88, size = 0.75 },
    { x = 0.31, speed = 0.19, phase = 0.21, size = 1.05 },
}

local ORBIT = {
    { speed = 0.55, phase = 0.0, size = 1.0 },
    { speed = -0.38, phase = 0.4, size = 0.8 },
    { speed = 0.29, phase = 0.73, size = 0.9 },
}

local deep = Color(0, 0, 0)
local front = Color(0, 0, 0)
local crest = Color(0, 0, 0)
local soul = Color(0, 0, 0)
local track = Color(0, 0, 0)
local arc = Color(0, 0, 0)
local shadow = Color(0, 0, 0, 170)

local function Cfg()
    return zpn.config.Harvest
end

local function Suppressed()
    return Cfg().HideInBackrooms and MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
end

net.Receive("zpn_Harvest_Mine", function()
    S.mine = net.ReadUInt(24)
end)

local function Clock(left)
    return string.format("%02d:%02d", math.floor(left / 60), math.floor(left % 60))
end

local function Disc(cx, cy, radius, col)
    for i = 1, SEG do
        local p = poly[i]
        p.x = cx + RING[i].c * radius
        p.y = cy + RING[i].s * radius
    end

    surface.SetDrawColor(col)
    surface.DrawPoly(poly)
end

local function Quad(x1, y1, x2, y2, x3, y3, x4, y4)
    quad[1].x, quad[1].y = x1, y1
    quad[2].x, quad[2].y = x2, y2
    quad[3].x, quad[3].y = x3, y3
    quad[4].x, quad[4].y = x4, y4
    surface.DrawPoly(quad)
end

local function Surface(cx, r, level, amp, waves, phase, x)
    return level + amp * math.sin((x - cx) / r * waves * math.pi + phase)
end

local function Liquid(cx, cy, r, level, amp, waves, phase, col, crestCol, crestH)
    surface.SetDrawColor(col)

    local px, ptop, pbot
    for j = 0, COLS do
        local k = COL[j]
        local x = cx + k.c * r
        local half = k.s * r
        local cap = cy - half
        local bot = cy + half
        local top = math.Clamp(Surface(cx, r, level, amp, waves, phase, x), cap, bot)

        if j > 0 and (ptop < pbot or top < bot) then
            Quad(px, ptop, x, top, x, bot, px, pbot)
        end

        px, ptop, pbot = x, top, bot
        k.top, k.bot, k.cap = top, bot, cap
    end

    if not crestCol then return end

    surface.SetDrawColor(crestCol)
    for j = 1, COLS do
        local a, b = COL[j - 1], COL[j]
        if a.top > a.cap + 0.5 and b.top > b.cap + 0.5 and a.top < a.bot and b.top < b.bot then
            local ax, bx = cx + a.c * r, cx + b.c * r
            Quad(ax, a.top, bx, b.top, bx, math.min(b.top + crestH, b.bot), ax, math.min(a.top + crestH, a.bot))
        end
    end
end

local function Wisp(x, y, size, dx, dy, col)
    local len = size * 2.4
    local nx, ny = -dy, dx
    local w = size * 0.65
    surface.SetDrawColor(col)
    Quad(x + dx * size, y + dy * size, x + nx * w, y + ny * w, x - dx * len, y - dy * len, x - nx * w, y - ny * w)
end

local function Souls(cx, cy, r, level, amp, waves, phase, t, ss, col)
    for i = 1, #SOULS do
        local s = SOULS[i]
        local p = (t * s.speed + s.phase) % 1
        local x = cx + s.x * r + math.sin(t * 1.7 + i * 2.1) * 2 * ss
        local y = cy + r * 0.92 - p * r * 1.9
        local top = Surface(cx, r, level, amp, waves, phase, x)
        local dx, dy = x - cx, y - cy
        if y > top + 2 * ss and dx * dx + dy * dy < (r - 3 * ss) ^ 2 then
            col.a = 235 * math.min(p * 5, 1) * math.Clamp((y - top) / (8 * ss), 0, 1)
            local sway = math.cos(t * 1.7 + i * 2.1) * 0.25
            local len = math.sqrt(1 + sway * sway)
            Wisp(x, y, math.max(1.5, 2.6 * ss * s.size), sway / len, -1 / len, col)
        end
    end
end

local function Arc(cx, cy, r0, r1, from, to, col)
    local steps = math.max(1, math.ceil((to - from) / 18))
    surface.SetDrawColor(col)
    for i = 1, steps do
        local a0 = math.rad(from + (to - from) * (i - 1) / steps)
        local a1 = math.rad(from + (to - from) * i / steps)
        local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
        Quad(cx + c0 * r1, cy + s0 * r1, cx + c1 * r1, cy + s1 * r1, cx + c1 * r0, cy + s1 * r0, cx + c0 * r0, cy + s0 * r0)
    end
end

local function Streak(cx, cy, orbit, head, dir, size, col)
    local tail = 34
    local parts = 4
    for k = 1, parts do
        local a0 = math.rad(head - dir * tail * (k - 1) / parts)
        local a1 = math.rad(head - dir * tail * k / parts)
        local w0 = size * 0.5 * (1 - (k - 1) / parts)
        local w1 = size * 0.5 * (1 - k / parts)
        col.a = 220 * (1 - (k - 1) / parts)
        surface.SetDrawColor(col)
        local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
        if dir > 0 then
            Quad(cx + c1 * (orbit + w1), cy + s1 * (orbit + w1), cx + c0 * (orbit + w0), cy + s0 * (orbit + w0), cx + c0 * (orbit - w0), cy + s0 * (orbit - w0), cx + c1 * (orbit - w1), cy + s1 * (orbit - w1))
        else
            Quad(cx + c0 * (orbit + w0), cy + s0 * (orbit + w0), cx + c1 * (orbit + w1), cy + s1 * (orbit + w1), cx + c1 * (orbit - w1), cy + s1 * (orbit - w1), cx + c0 * (orbit - w0), cy + s0 * (orbit - w0))
        end
    end

    local hr = math.rad(head)
    col.a = 255
    surface.SetDrawColor(col)
    surface.DrawTexturedRectRotated(cx + math.cos(hr) * orbit, cy + math.sin(hr) * orbit, size * 1.15, size * 1.15, 45 - head)
end

local function Tones(accent)
    deep.r, deep.g, deep.b, deep.a = accent.r * 0.36 + 6, accent.g * 0.36 + 6, accent.b * 0.36 + 6, 255
    front.r, front.g, front.b, front.a = accent.r * 0.86 + 2, accent.g * 0.86 + 2, accent.b * 0.86 + 2, 255
    crest.r, crest.g, crest.b, crest.a = Lerp(0.55, accent.r, 255), Lerp(0.55, accent.g, 255), Lerp(0.55, accent.b, 255), 255
    soul.r, soul.g, soul.b = Lerp(0.75, accent.r, 255), Lerp(0.75, accent.g, 255), Lerp(0.75, accent.b, 255)
    track.r, track.g, track.b, track.a = accent.r * 0.3 + 10, accent.g * 0.3 + 10, accent.b * 0.3 + 10, 255
    arc.r, arc.g, arc.b, arc.a = accent.r, accent.g, accent.b, 255
end

local function Moon(h, ss, accent, frac, kick, t)
    local radius = math.Round(30 * ss)
    local cx = math.Round(22 * ss) + radius
    local cy = h * 0.5
    local inner = radius - math.max(1, math.Round(2 * ss))
    local ring = math.max(2, math.Round(3 * ss))
    local outer = inner + ring

    draw.NoTexture()
    Tones(accent)
    Disc(cx, cy, outer, track)
    Disc(cx, cy, inner, MOON_DARK)

    if frac > 0 then
        local edge = math.Clamp(math.min(frac, 1 - frac) * 8, 0.25, 1)
        local amp = (1.6 + kick * 2.6) * ss * edge
        local level = cy + inner - inner * 2 * frac
        local speed = 1 + kick * 1.5
        local phase = t * 2.6 * speed

        Liquid(cx, cy, inner, level - 1.5 * ss, amp * 0.8, 1.6, -t * 1.9 * speed + 1.3, deep)
        Liquid(cx, cy, inner, level, amp, 2.2, phase, front, crest, math.max(1, math.Round(1.5 * ss)))
        Souls(cx, cy, inner, level, amp, 2.2, phase, t, ss, soul)

        local to = -90 + 360 * frac
        Arc(cx, cy, inner, outer, -90, to, arc)

        crest.a = 255 * (0.55 + 0.45 * math.sin(t * 6))
        Arc(cx, cy, inner - 1, outer + 1, math.max(-90, to - 6), to, crest)
    end

    local orbit = outer + 5 * ss
    for i = 1, #ORBIT do
        local o = ORBIT[i]
        Streak(cx, cy, orbit, (t * o.speed + o.phase) * 360, o.speed > 0 and 1 or -1, math.max(2, 3 * ss * o.size), soul)
    end

    local font = MutinyHUD.Font(17, ss)
    local text = math.floor(frac * 100) .. "%"
    local o = math.max(1, math.Round(ss))
    draw.SimpleText(text, font, cx + o, cy + o, shadow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, cx, cy, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    return cx + radius + math.Round(18 * ss)
end

local function CreateBanner()
    if IsValid(S.banner) then return end

    local cfg = Cfg()
    local ss = ScrH() / 1080

    local panel = vgui.Create("DPanel")
    panel:SetSize(cfg.Banner.Width * ss, cfg.Banner.Height * ss)
    MutinyHUD.BannerSlot(panel, cfg.Banner.Priority)
    panel:SetMouseInputEnabled(false)
    panel:SetAlpha(0)
    panel:AlphaTo(255, 0.5)

    S.banner = panel

    function panel:Paint(w, h)
        local c = Cfg()
        local accent = c.Accent
        local s = ScrH() / 1080

        local target = zpn.Harvest.Target()
        local shown = math.floor(S.shown + 0.5)
        local active = zpn.Harvest.IsActive()
        local frac = target > 0 and math.Clamp(S.shown / target, 0, 1) or 0
        local met = target > 0 and zpn.Harvest.Total() >= target

        MutinyHUD.EventPlate(self, w, h, accent, { ss = s, frac = frac })

        local pad = math.Round(22 * s)
        local lineFont = MutinyHUD.Font(15, s)
        local left = Moon(h, s, accent, frac, S.kick, RealTime())

        draw.SimpleText(c.Banner.Title, MutinyHUD.Font(22, s), left, h * 0.30, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local line
        if active and met then
            line = "Goal reached, keep earning to share it"
        elseif active then
            line = string.Comma(shown) .. " of " .. string.Comma(target) .. " candy"
        elseif not zpn.Harvest.Won() then
            line = "Short by " .. string.Comma(math.max(target - shown, 0)) .. " candy"
        elseif S.mine >= c.Qualify then
            line = "Goal reached, your case is on the way"
        else
            line = "Goal reached by the server"
        end

        draw.SimpleText(line, lineFont, left, h * 0.62, MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local right = active and Clock(zpn.Harvest.Remaining()) or (met and "Reaped" or "Missed")
        draw.SimpleText(right, MutinyHUD.Font(28, s), w - pad, h * 0.30, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local mine
        if S.mine <= 0 then
            mine = "Earn candy to take part"
        elseif S.mine >= c.Qualify then
            mine = "You are in with " .. string.Comma(S.mine)
        else
            mine = "You gave " .. string.Comma(S.mine) .. " of " .. string.Comma(c.Qualify)
        end

        draw.SimpleText(mine, lineFont, w - pad, h * 0.62, S.mine >= c.Qualify and accent or MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
end

local function RemoveBanner()
    local panel = S.banner
    if not IsValid(panel) then return end

    S.banner = nil

    panel:AlphaTo(0, 0.4, 0, function()
        if IsValid(panel) then
            MutinyHUD.BannerRelease(panel)
            panel:Remove()
        end
    end)
end

hook.Add("Think", "zpn_Harvest_Client", function()
    if MutinyHUD == nil then return end

    if not zpn.Harvest.Showing() or Suppressed() then
        if IsValid(S.banner) then
            RemoveBanner()
        end

        return
    end

    local total = zpn.Harvest.Total()

    if not IsValid(S.banner) then
        S.shown = total
        S.last = total
        S.kick = 0
        CreateBanner()
    end

    if total > S.last then
        S.kick = 1
    end
    S.last = total

    if S.kick > 0 then
        S.kick = S.kick * math.exp(-3 * FrameTime())
        if S.kick < 0.01 then S.kick = 0 end
    end

    if math.abs(total - S.shown) < 1 then
        S.shown = total
    else
        S.shown = Lerp(math.min(FrameTime() * 8, 1), S.shown, total)
    end
end)

