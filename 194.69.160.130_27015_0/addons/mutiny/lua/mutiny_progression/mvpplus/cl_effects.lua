-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/mvpplus/cl_effects.lua
local function Wipe(t)
    if not t then return end
    for k in pairs(t) do t[k] = nil end
end

MVPPlus.ColorModes = MVPPlus.ColorModes or {}
MVPPlus.ColorModesByID = MVPPlus.ColorModesByID or {}
MVPPlus.Animations = MVPPlus.Animations or {}
MVPPlus.AnimationsByID = MVPPlus.AnimationsByID or {}
Wipe(MVPPlus.ColorModes)
Wipe(MVPPlus.ColorModesByID)
Wipe(MVPPlus.Animations)
Wipe(MVPPlus.AnimationsByID)

MVPPlus.EffectCategories = {
    {id = "classic", name = "Classic"},
    {id = "luxury", name = "Luxury"},
    {id = "glow", name = "Glow"},
    {id = "motion", name = "Motion"},
    {id = "elements", name = "Elements"},
    {id = "cosmic", name = "Cosmic"},
    {id = "digital", name = "Digital"},
    {id = "street", name = "Street"},
    {id = "casino", name = "Casino"},
    {id = "seasonal", name = "Seasonal"},
}

local sin, cos, floor, ceil, max, min, abs = math.sin, math.cos, math.floor, math.ceil, math.max, math.min, math.abs
local PI = math.pi

local surface_SetFont = surface.SetFont
local surface_GetTextSize = surface.GetTextSize
local surface_SetTextPos = surface.SetTextPos
local surface_SetTextColor = surface.SetTextColor
local surface_DrawText = surface.DrawText
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect
local surface_DrawLine = surface.DrawLine
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect
local surface_DrawTexturedRectRotated = surface.DrawTexturedRectRotated
local surface_SetTexture = surface.SetTexture
local surface_DrawPoly = surface.DrawPoly

local MAT_STREAK = Material("vgui/gradient-r")
local TEX_WHITE = surface.GetTextureID("vgui/white")

local VARIANTS = {}
local KIND = {}

local FACES = {
    serif = {"Georgia", 1, 700},
    mono = {"Consolas", 1, 700},
    impact = {"Impact", 1, 400, true},
    comic = {"Comic Sans MS", 0.94, 700},
    sign = {"Bahnschrift", 1.04, 600},
    hand = {"Ink Free", 1.12, 600},
}

local function FontDef(px, extra)
    local d = {font = "Roboto", size = px, weight = 500, antialias = true, extended = true}
    if extra then
        for k, v in pairs(extra) do d[k] = v end
    end
    return d
end

local function Family(base, px)
    surface.CreateFont(base, FontDef(px))
    surface.CreateFont(base .. ".Glow", FontDef(px, {blursize = max(3, math.Round(px / 6))}))
    surface.CreateFont(base .. ".Glow2", FontDef(px, {blursize = max(6, math.Round(px / 3))}))
    surface.CreateFont(base .. ".Outline", FontDef(px, {outline = true}))
    surface.CreateFont(base .. ".Italic", FontDef(px, {italic = true}))
    surface.CreateFont(base .. ".Scan", FontDef(px, {scanlines = 2}))
    surface.CreateFont(base .. ".Pixel", FontDef(px, {antialias = false}))
    surface.CreateFont(base .. ".Heavy", FontDef(px, {weight = 800}))
    surface.CreateFont(base .. ".Light", FontDef(px, {weight = 300}))
    surface.CreateFont(base .. ".Big", FontDef(math.Round(px * 1.25)))
    surface.CreateFont(base .. ".Tiny", FontDef(math.Round(px * 0.6), {weight = 700}))
    VARIANTS[base] = {
        glow = base .. ".Glow",
        glow2 = base .. ".Glow2",
        outline = base .. ".Outline",
        italic = base .. ".Italic",
        scan = base .. ".Scan",
        pixel = base .. ".Pixel",
        heavy = base .. ".Heavy",
        light = base .. ".Light",
        big = base .. ".Big",
        tiny = base .. ".Tiny",
    }
    KIND[base .. ".Glow"] = "glow"
    KIND[base .. ".Glow2"] = "glow2"
    KIND[base .. ".Outline"] = "outline"
    local vs = VARIANTS[base]
    for key, f in pairs(FACES) do
        local name = base .. "." .. key
        surface.CreateFont(name, {font = f[1], size = math.Round(px * f[2]), weight = f[3], antialias = true, extended = true, outline = f[4] or false})
        vs[key] = name
    end
end

local function SBSize()
    return math.Clamp(math.Round(ceil(16 / 900 * ScrH()) * 0.8), 12, 40)
end

local SB_PX = SBSize()
Family("MVPPlus.SBFont", SB_PX)
Family("MVPPlus.ChatFont", 18)

local FX_FONTS = {}
function MVPPlus.EffectFont(px)
    px = math.Clamp(math.Round(tonumber(px) or 18), 10, 64)
    local name = FX_FONTS[px]
    if name then return name end
    name = "MVPPlus.FX." .. px
    Family(name, px)
    FX_FONTS[px] = name
    return name
end

local function V(font, key)
    local v = VARIANTS[font]
    return v and v[key] or font
end

function MVPPlus.GetFont() return "MVPPlus.SBFont" end
function MVPPlus.GetFontGlow() return "MVPPlus.SBFont.Glow" end
function MVPPlus.GetChatFont() return "MVPPlus.ChatFont" end

local FH = {}
local CUR_FACE, FaceTX
local CUR_FIT = 1

local function RawTX(text, font, x, y, r, g, b, a)
    surface_SetFont(font)
    local fh = FH[font]
    if not fh then
        local _, h = surface_GetTextSize("|")
        fh = h or 0
        FH[font] = fh
    end
    surface_SetTextPos(ceil(x), ceil(y - fh * 0.5))
    surface_SetTextColor(r, g, b, a)
    surface_DrawText(text)
end

local function TX(text, font, x, y, r, g, b, a)
    if CUR_FACE then return FaceTX(CUR_FACE, text, font, x, y, r, g, b, a) end
    RawTX(text, font, x, y, r, g, b, a)
end

local FINFO = {}
local function FI(font)
    local fi = FINFO[font]
    if fi then return fi end
    surface_SetFont(font)
    local _, h = surface_GetTextSize("|")
    if not h or h <= 0 then h = 18 end
    local s = h / 18
    fi = {fh = h, s = s, o = max(1, floor(s + 0.5)), w = {}}
    FINFO[font] = fi
    return fi
end

local function CW(fi, font, char)
    local w = fi.w[char]
    if w then return w end
    surface_SetFont(font)
    w = surface_GetTextSize(char) or 0
    fi.w[char] = w
    return w
end

local function HS(n)
    local v = sin(n * 12.9898 + 4.1414) * 43758.5453
    return v - floor(v)
end

local function MX(c, r, g, b, t)
    return c.r + (r - c.r) * t, c.g + (g - c.g) * t, c.b + (b - c.b) * t
end

local function RC(x, y, w, h, r, g, b, a)
    surface_SetDrawColor(r, g, b, a)
    surface_DrawRect(floor(x + 0.5), floor(y + 0.5), w, h)
end

local function LN(x0, y0, x1, y1, r, g, b, a)
    surface_SetDrawColor(r, g, b, a)
    surface_DrawLine(floor(x0 + 0.5), floor(y0 + 0.5), floor(x1 + 0.5), floor(y1 + 0.5))
end

local function Bump(d, w)
    local v = 1 - abs(d) / w
    return v > 0 and v or 0
end

local function Smooth(v)
    return v * v * (3 - 2 * v)
end

local function HSV(h, s, v)
    h = (h % 360) / 60
    local i = floor(h)
    local f = h - i
    local p = v * (1 - s)
    local q = v * (1 - s * f)
    local t = v * (1 - s * (1 - f))
    local r, g, b
    if i == 0 then r, g, b = v, t, p
    elseif i == 1 then r, g, b = q, v, p
    elseif i == 2 then r, g, b = p, v, t
    elseif i == 3 then r, g, b = p, q, v
    elseif i == 4 then r, g, b = t, p, v
    else r, g, b = v, p, q end
    return r * 255, g * 255, b * 255
end

local function HueRot(c, ang)
    local ca, sa = cos(ang), sin(ang)
    local k = (1 - ca) / 3
    local q = 0.57735 * sa
    local m0, m1, m2 = ca + k, k - q, k + q
    local r = c.r * m0 + c.g * m1 + c.b * m2
    local g = c.r * m2 + c.g * m0 + c.b * m1
    local b = c.r * m1 + c.g * m2 + c.b * m0
    return min(255, max(0, r)), min(255, max(0, g)), min(255, max(0, b))
end

local function Sat(c)
    local hi = max(c.r, c.g, c.b)
    if hi <= 0 then return 0 end
    return (hi - min(c.r, c.g, c.b)) / hi
end

local function ToColor(c)
    if not c then return color_white end
    if c.r and c.g and c.b then return Color(c.r, c.g, c.b, c.a or 255) end
    return color_white
end
MVPPlus.ToColor = ToColor

local function LerpColor(frac, c1, c2)
    return Color(Lerp(frac, c1.r, c2.r), Lerp(frac, c1.g, c2.g), Lerp(frac, c1.b, c2.b), 255)
end
MVPPlus.LerpColor = LerpColor

MVPPlus:RegisterColorMode({
    id = "solid",
    name = "Solid",
    getColor = function(idx, total, c1, c2, time)
        return c1
    end,
})

local _grad = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "gradient",
    name = "Gradient",
    usesSecondary = true,
    getColor = function(idx, total, c1, c2, time)
        local f = total > 1 and idx / (total - 1) or 0
        _grad.r = c1.r + (c2.r - c1.r) * f
        _grad.g = c1.g + (c2.g - c1.g) * f
        _grad.b = c1.b + (c2.b - c1.b) * f
        return _grad
    end,
})

local _rainbow = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "rainbow",
    name = "Rainbow",
    getColor = function(idx, total, c1, c2, time)
        _rainbow.r, _rainbow.g, _rainbow.b = HSV(time * 70 + idx * 22, 0.95, 1)
        return _rainbow
    end,
})

local _fade = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "fade",
    name = "Fade",
    usesSecondary = true,
    getColor = function(idx, total, c1, c2, time)
        local f = 0.5 - 0.5 * cos(time * 1.6)
        _fade.r = c1.r + (c2.r - c1.r) * f
        _fade.g = c1.g + (c2.g - c1.g) * f
        _fade.b = c1.b + (c2.b - c1.b) * f
        return _fade
    end,
})

local _flow = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "flow",
    name = "Flow",
    usesSecondary = true,
    getColor = function(idx, total, c1, c2, time)
        local f = 0.5 + 0.5 * sin(idx * 0.55 - time * 2.4)
        _flow.r = c1.r + (c2.r - c1.r) * f
        _flow.g = c1.g + (c2.g - c1.g) * f
        _flow.b = c1.b + (c2.b - c1.b) * f
        return _flow
    end,
})

local _iri = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "iridescent",
    name = "Iridescent",
    getColor = function(idx, total, c1, c2, time)
        local ph = idx * 0.5 - time * 1.5
        local r, g, b = HueRot(c1, 0.62 * sin(ph))
        local w = (1 - Sat(c1)) * 0.55
        if w > 0.01 then
            local lum = max(c1.r, c1.g, c1.b) / 255
            local pr, pg, pb = HSV(250 + 70 * sin(ph), 0.4, lum)
            r = r + (pr - r) * w
            g = g + (pg - g) * w
            b = b + (pb - b) * w
        end
        _iri.r, _iri.g, _iri.b = r, g, b
        return _iri
    end,
})

local function Stops(t, st, out)
    t = min(1, max(0, t)) * (#st - 1)
    local i = min(#st - 2, floor(t))
    local k = t - i
    local a, b = st[i + 1], st[i + 2]
    out.r = a[1] + (b[1] - a[1]) * k
    out.g = a[2] + (b[2] - a[2]) * k
    out.b = a[3] + (b[3] - a[3]) * k
    return out
end

MVPPlus:RegisterColorMode({
    id = "alternate",
    name = "Alternate",
    usesSecondary = true,
    getColor = function(idx, total, c1, c2, time)
        if idx % 2 == 0 then return c1 end
        return c2
    end,
})

MVPPlus:RegisterColorMode({
    id = "split",
    name = "Split",
    usesSecondary = true,
    getColor = function(idx, total, c1, c2, time)
        if idx < total * 0.5 then return c1 end
        return c2
    end,
})

local SUNSET = {{255, 196, 70}, {255, 96, 110}, {150, 70, 215}}
local _sunset = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "sunset",
    name = "Sunset",
    getColor = function(idx, total, c1, c2, time)
        return Stops(total > 1 and idx / (total - 1) or 0, SUNSET, _sunset)
    end,
})

local OCEAN = {{70, 235, 205}, {40, 150, 255}, {95, 85, 235}}
local _ocean = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "ocean",
    name = "Ocean",
    getColor = function(idx, total, c1, c2, time)
        local f = total > 1 and idx / (total - 1) or 0
        return Stops(f * 0.75 + 0.25 * (0.5 + 0.5 * sin(time * 1.3 - idx * 0.45)), OCEAN, _ocean)
    end,
})

local PARTY = {{255, 85, 95}, {255, 190, 50}, {90, 225, 115}, {70, 175, 255}, {200, 105, 255}, {255, 125, 205}}
local _party = Color(255, 255, 255)
MVPPlus:RegisterColorMode({
    id = "party",
    name = "Party",
    getColor = function(idx, total, c1, c2, time)
        local p = PARTY[1 + floor(HS(idx * 1.37 + floor(time * 1.1 + HS(idx * 2.9) * 3) * 0.71) * 6) % 6]
        _party.r, _party.g, _party.b = p[1], p[2], p[3]
        return _party
    end,
})

local function Reg(data)
    MVPPlus:RegisterAnimation(data)
end

Reg({
    id = "none",
    name = "None",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "toon",
    name = "Toon",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local ol = V(font, "outline")
        TX(char, ol, x + o, y + o, 0, 0, 0, 235)
        TX(char, ol, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "pop",
    name = "Pop",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local s = FI(font).s
        local lift = (0.5 - 0.5 * cos(time * 2.4 - idx * 0.12)) * 2 * s
        local n = floor(lift / s + 1.5)
        local top = y - lift
        for j = n, 1, -1 do
            local d = 0.62 - 0.14 * j
            TX(char, font, x + j * 0.6 * s, top + j * s, col.r * d, col.g * d, col.b * d, 255)
        end
        TX(char, font, x, top, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "retro",
    name = "Retro",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local s = FI(font).s
        local r, g, b = HueRot(col, 2.5 + 0.3 * sin(time * 0.9 + idx * 0.35))
        local w = min(1, Sat(col) * 4)
        r = r * w
        g = 190 + (g - 190) * w
        b = 255 + (b - 255) * w
        TX(char, font, x + floor(2 * s + 0.5), y + max(1, floor(s + 0.5)), r, g, b, 255)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "hollow",
    name = "Hollow",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local r, g, b = col.r, col.g, col.b
        TX(char, font, x - o, y, r, g, b, 255)
        TX(char, font, x + o, y, r, g, b, 255)
        TX(char, font, x, y - o, r, g, b, 255)
        TX(char, font, x, y + o, r, g, b, 255)
        local sweep = (time * 0.28 * (total + 8)) % (total + 6) - 3
        local f = Smooth(Bump(idx - sweep, 2.6)) * 0.9
        TX(char, font, x, y, 14 + (r - 14) * f, 14 + (g - 14) * f, 14 + (b - 14) * f, 255)
    end,
})

local DX8 = {1, 1, 0, -1, -1, -1, 0, 1}
local DY8 = {0, 1, 1, 1, 0, -1, -1, -1}

Reg({
    id = "emboss",
    name = "Emboss",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local d = (time * 0.9 / (PI / 4)) % 8
        local i0 = floor(d)
        local f = d - i0
        local i1 = (i0 + 1) % 8
        local ax0, ay0 = DX8[i0 + 1] * o, DY8[i0 + 1] * o
        local ax1, ay1 = DX8[i1 + 1] * o, DY8[i1 + 1] * o
        local hr, hg, hb = MX(col, 255, 255, 255, 0.85)
        TX(char, font, x + ax0, y + ay0, col.r * 0.2, col.g * 0.2, col.b * 0.2, 255 * (1 - f))
        TX(char, font, x + ax1, y + ay1, col.r * 0.2, col.g * 0.2, col.b * 0.2, 255 * f)
        TX(char, font, x - ax0, y - ay0, hr, hg, hb, 255 * (1 - f))
        TX(char, font, x - ax1, y - ay1, hr, hg, hb, 255 * f)
        TX(char, font, x, y, col.r * 0.8, col.g * 0.8, col.b * 0.8, 255)
    end,
})

Reg({
    id = "flex",
    name = "Flex",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local o = fi.o
        local c = ((time - idx * 0.035) % 1.8) / 1.8
        local k = 0
        if c < 0.1 then k = Smooth(c / 0.1) elseif c < 0.5 then k = 1 elseif c < 0.65 then k = 1 - Smooth((c - 0.5) / 0.15) end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if k < 0.99 then TX(char, font, x, y, col.r, col.g, col.b, 255 * (1 - k)) end
        if k > 0.01 then
            local hv = V(font, "heavy")
            local dx = (CW(fi, font, char) - CW(FI(hv), hv, char)) * 0.5
            local r, g, b = MX(col, 255, 255, 255, 0.15 * k)
            TX(char, hv, x + dx, y, r, g, b, 255 * k)
        end
    end,
})

Reg({
    id = "elegant",
    name = "Elegant",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local o = fi.o
        local lt = V(font, "light")
        local dx = (CW(fi, font, char) - CW(FI(lt), lt, char)) * 0.5
        local br = 0.7 + 0.3 * sin(time * 0.8 + idx * 0.25)
        TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 80 * br)
        TX(char, lt, x + dx + o, y + o, 0, 0, 0, 140)
        TX(char, lt, x + dx, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "ransom",
    name = "Ransom",
    category = "classic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local ep = floor(time / 2.2 + HS(idx * 2.1))
        local h = HS(idx * 7.7 + ep * 1.37)
        local key
        if h < 0.2 then key = "light" elseif h < 0.42 then key = "heavy" elseif h < 0.62 then key = "italic" elseif h < 0.7 then key = "big" end
        local f = key and V(font, key) or font
        local fe = key and FI(f) or fi
        local dx = (CW(fi, font, char) - CW(fe, f, char)) * 0.5
        local dy = (HS(idx * 5.1 + ep) - 0.5) * 2 * s
        if key == "big" then dy = dy - 0.29 * (fe.fh - fi.fh) end
        local b = 0.82 + 0.3 * HS(idx * 9.3 + ep)
        TX(char, f, x + dx + o, y + dy + o, 0, 0, 0, 150)
        TX(char, f, x + dx, y + dy, min(255, col.r * b), min(255, col.g * b), min(255, col.b * b), 255)
    end,
})

Reg({
    id = "neon",
    name = "Neon",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local breath = 0.55 + 0.45 * sin(time * 1.4)
        TX(char, font, x + o, y + o, 0, 0, 0, 120)
        TX(char, V(font, "glow2"), x, y, col.r, col.g, col.b, 140 * breath)
        TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, min(255, 240 * breath))
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "flicker",
    name = "Broken Neon",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local on = true
        if HS(idx * 7.13 + total * 0.37) < 0.2 or idx == floor(total * 0.62) then
            local q = (time + HS(idx * 3.1) * 2.6) % 2.6
            if q < 0.07 or (q > 0.14 and q < 0.19) or (q > 0.3 and q < 1.1) or (q > 1.16 and q < 1.21) or (q > 1.9 and q < 1.94) then
                on = false
            end
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 130)
        if on then
            TX(char, V(font, "glow2"), x, y, col.r, col.g, col.b, 150)
            TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 230)
            TX(char, font, x, y, col.r, col.g, col.b, 255)
        else
            TX(char, font, x, y, col.r * 0.26, col.g * 0.26, col.b * 0.26, 255)
        end
    end,
})

Reg({
    id = "heartbeat",
    name = "Heartbeat",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local t = (time - idx * 0.045) % 1.1
        local p1 = t < 0.16 and (1 - t / 0.16) or 0
        local p2 = (t >= 0.26 and t < 0.42) and 0.75 * (1 - (t - 0.26) / 0.16) or 0
        local pulse = max(p1, p2)
        local b = 0.8 + 0.2 * pulse
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if pulse > 0.02 then
            TX(char, V(font, "glow2"), x, y, col.r, col.g, col.b, 120 * pulse)
            TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 190 * pulse)
        end
        local r, g, bb = MX(col, 255, 255, 255, 0.35 * pulse)
        TX(char, font, x, y, r * b, g * b, bb * b, 255)
    end,
})

Reg({
    id = "shimmer",
    name = "Shimmer",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local sweep = ((time * 0.55) % 1) * (total + 4) - 2
        local k = max(0, 1 - abs(idx - sweep) / 1.3)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if k > 0 then
            TX(char, V(font, "glow"), x, y, 255, 255, 255, 180 * k)
            local r, g, b = MX(col, 255, 255, 255, k * 0.85)
            TX(char, font, x, y, r, g, b, 255)
        else
            TX(char, font, x, y, col.r, col.g, col.b, 255)
        end
    end,
})

Reg({
    id = "gold",
    name = "Gold",
    category = "glow",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        TX(char, font, x + o, y + 2 * o, 0, 0, 0, 150)
        TX(char, font, x, y + o, 110, 60, 10, 255)
        TX(char, V(font, "glow"), x, y, 255, 230, 140, 80)
        TX(char, font, x, y, 240, 180, 50, 255)
        local sweep = ((time * 0.55) % 1) * (total + 5) - 2.5
        local k = max(0, 1 - abs(idx - sweep) / 1.2)
        if k > 0 then
            TX(char, V(font, "glow"), x, y, 255, 255, 220, 220 * k)
            TX(char, font, x, y, 240 + 15 * 0.9 * k, 180 + 75 * 0.9 * k, 50 + 205 * 0.9 * k, 255)
        end
    end,
})

Reg({
    id = "sparkle",
    name = "Sparkle",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local spark = sin(time * 12 + idx * 137.5)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if spark > 0.65 then
            local k = (spark - 0.65) / 0.35
            TX(char, V(font, "glow2"), x, y, 255, 255, 255, 200 * k)
            TX(char, V(font, "glow"), x, y, 255, 255, 255, 255 * k)
            TX(char, font, x, y, 255, 255, 255, 255)
            local r = floor((k - 0.3) / 0.7 * 3 * s + 0.5)
            if r >= 1 then
                local cx = floor(x + CW(fi, font, char) * 0.8 + 0.5)
                local cy = floor(y - 5 * s + 0.5)
                RC(cx - r, cy, 2 * r + 1, 1, 255, 255, 255, 235 * k)
                RC(cx, cy - r, 1, 2 * r + 1, 255, 255, 255, 235 * k)
            end
        else
            TX(char, font, x, y, col.r, col.g, col.b, 255)
        end
    end,
})

Reg({
    id = "spotlight",
    name = "Spotlight",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local sweep = ((time * 0.35) % 1) * (total + 5) - 2.5
        local b = max(0.55, 1 - abs(idx - sweep) / 3)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if b > 0.88 then
            TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 160)
        end
        TX(char, font, x, y, col.r * b, col.g * b, col.b * b, 255)
    end,
})

Reg({
    id = "police",
    name = "Police",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local left = idx < total * 0.5
        local ph = time % 1
        local k = 0
        if left and ph < 0.5 then
            k = Bump(ph - 0.25, 0.25)
        elseif not left and ph >= 0.5 then
            k = Bump(ph - 0.75, 0.25)
        end
        local r, g, b = 255, 40, 50
        if not left then r, g, b = 40, 110, 255 end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if k > 0.02 then
            TX(char, V(font, "glow2"), x, y, r, g, b, 190 * k)
            TX(char, V(font, "glow"), x, y, r, g, b, 230 * k)
        end
        local cr, cg, cb = MX(col, r, g, b, 0.3 * k)
        TX(char, font, x, y, cr, cg, cb, 255)
    end,
})

Reg({
    id = "wave",
    name = "Wave",
    category = "motion",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local yo = (-0.85 + 1.75 * sin(time * 4 + idx * 0.6)) * fi.s
        TX(char, font, x + fi.o, y + yo + fi.o, 0, 0, 0, 150)
        TX(char, font, x, y + yo, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "velocity",
    name = "Velocity",
    category = "motion",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local it = V(font, "italic")
        local cyc = time % 1.6
        local dash = cyc < 0.4 and sin(cyc / 0.4 * PI) or 0
        local sx = x + dash * 1.5 * s
        local ep = floor(time * 4)
        local w = CW(fi, font, char)
        local th = max(1, floor(s + 0.5))
        surface_SetMaterial(MAT_STREAK)
        for j = 1, 2 do
            local ry = floor(y + (HS(idx * 3.3 + j * 1.7 + ep * 0.61) - 0.5) * 9 * s + 0.5)
            local len = floor((2 + 4 * HS(idx * 5.1 + j * 2.9 + ep * 0.37)) * s * (1 + 1.5 * dash) + 0.5)
            surface_SetDrawColor(col.r, col.g, col.b, 110 + 90 * dash)
            surface_DrawTexturedRect(floor(sx - len + w * 0.15 + 0.5), ry, len, th)
        end
        TX(char, it, sx + o, y + o, 0, 0, 0, 150)
        TX(char, it, sx, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "magnify",
    name = "Magnify",
    category = "motion",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local o = fi.o
        local sweep = (time * 0.4 * (total + 6)) % (total + 4) - 2
        if Bump(idx - sweep, 1.4) < 0.5 then
            TX(char, font, x + o, y + o, 0, 0, 0, 150)
            TX(char, font, x, y, col.r, col.g, col.b, 255)
            return
        end
        local big = V(font, "big")
        local bi = FI(big)
        local bx = x + (CW(fi, font, char) - CW(bi, big, char)) * 0.5
        local by = y - 0.29 * (bi.fh - fi.fh)
        TX(char, big, bx + o, by + o, 0, 0, 0, 150)
        TX(char, big, bx, by, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "magnetize",
    name = "Magnetize",
    category = "motion",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local cyc = (time + idx * 0.057) % 1.8
        local sc = 0
        if cyc < 0.34 then sc = 1 elseif cyc < 0.86 then sc = Smooth(1 - (cyc - 0.34) / 0.52) end
        local dx = sin(idx * 12.3 + 1.7) * 4 * s * sc
        local dy = cos(idx * 9.1 + 2.3) * 1.2 * s * sc
        local snap = Bump(cyc - 0.886, 0.17)
        TX(char, font, x + dx + o, y + dy + o, 0, 0, 0, 150 * (1 - 0.25 * sc))
        if snap > 0 then TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 170 * snap) end
        TX(char, font, x + dx, y + dy, col.r, col.g, col.b, 255 * (1 - 0.2 * sc))
    end,
})

Reg({
    id = "shake",
    name = "Shake",
    category = "motion",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local seed = idx * 73.1 + time * 40
        local jx = sin(seed) * 2 * fi.s
        local jy = cos(seed * 1.3) * 2 * fi.s
        TX(char, font, x + jx + fi.o, y + jy + fi.o, 0, 0, 0, 150)
        TX(char, font, x + jx, y + jy, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "fire",
    name = "Fire",
    category = "elements",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local t = time * 8 + idx * 1.3
        local flick = sin(t) * 0.35 + sin(t * 1.7) * 0.25 + 0.5
        local jx = sin(t * 2.3) * 0.9 * s
        local jy = -abs(sin(t * 1.9)) * 1.4 * s
        local tr, tg, tb = MX(col, 255, 220, 120, 0.4 + 0.35 * flick)
        TX(char, V(font, "glow2"), x + jx, y + jy, tr, tg, tb, 90 + 80 * flick)
        TX(char, V(font, "glow"), x + jx, y + jy, tr, tg, tb, 150 + 80 * flick)
        TX(char, font, x + jx + o, y + jy + o, 0, 0, 0, 150)
        local cr, cg, cb = MX(col, 255, 220, 120, 0.15 + 0.2 * flick)
        TX(char, font, x + jx, y + jy, cr, cg, cb, 255)
        local e = (time * 0.8 + HS(idx * 3.1)) % 1
        local ea = 255 * (1 - e) * min(1, e * 6)
        if ea > 12 then
            local ex = x + CW(fi, font, char) * (0.2 + 0.6 * HS(idx * 7.7)) + sin(time * 3 + idx) * 1.2 * s
            RC(ex, y - 5 * s - e * 3.8 * s, o, o, 255, 230, 150, ea)
        end
    end,
})

Reg({
    id = "ice",
    name = "Ice",
    category = "elements",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local sh = sin(time * 3 + idx * 0.9) * 0.5 + 0.5
        local tr, tg, tb = MX(col, 210, 240, 255, 0.4)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, V(font, "glow2"), x, y, 210, 240, 255, 35 + 55 * sh)
        TX(char, V(font, "glow"), x, y, tr, tg, tb, 80 + 70 * sh)
        TX(char, font, x, y, tr, tg, tb, 255)
        if sin(time * 7 + idx * 42.3) > 0.92 then
            local cx = floor(x + CW(fi, font, char) * (0.3 + 0.4 * HS(idx * 2.2)) + 0.5)
            local cy = floor(y - 6 * s + 0.5)
            RC(cx - o, cy, 2 * o + 1, 1, 255, 255, 255, 220)
            RC(cx, cy - o, 1, 2 * o + 1, 255, 255, 255, 220)
        end
    end,
})

Reg({
    id = "electric",
    name = "Electric",
    category = "elements",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local ep = floor(time * 7)
        local arc = idx < total - 1 and HS(idx * 3.7 + ep * 1.3) > 0.64
        local jy = arc and sin(time * 60 + idx) * 0.6 * s or 0
        local hr, hg, hb = MX(col, 255, 255, 255, arc and 0.6 or 0.25)
        TX(char, V(font, "glow2"), x, y + jy, col.r, col.g, col.b, 110)
        TX(char, V(font, "glow"), x, y + jy, col.r, col.g, col.b, 170)
        TX(char, font, x, y + jy, hr, hg, hb, 255)
        if arc then
            local w = CW(fi, font, char)
            local x0, y0 = x + w * 0.6, y - 7 * s + HS(idx + ep * 0.7) * 3 * s
            local x2, y2 = x + w + 2 * s, y - 7 * s + HS(idx + 1 + ep * 0.7) * 3 * s
            local x1, y1 = (x0 + x2) * 0.5, (y0 + y2) * 0.5 + (HS(idx * 9.1 + ep) - 0.5) * 4 * s
            LN(x0, y0 + o, x1, y1 + o, col.r, col.g, col.b, 150)
            LN(x1, y1 + o, x2, y2 + o, col.r, col.g, col.b, 150)
            LN(x0, y0, x1, y1, 255, 255, 255, 235)
            LN(x1, y1, x2, y2, 255, 255, 255, 235)
        end
    end,
})

Reg({
    id = "drip",
    name = "Drip",
    category = "elements",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        if HS(idx * 2.9 + 0.3) < 0.75 then
            local per = 2.4 + 1.2 * HS(idx * 5.1)
            local q = (time / per + HS(idx * 8.3)) % 1
            local dx = x + CW(fi, font, char) * (0.3 + 0.4 * HS(idx * 4.2))
            local base = y + 4 * s
            local dw = max(1, floor(1.5 * s + 0.5))
            if q < 0.55 then
                local k = q / 0.55
                local len = floor(k * k * 3.2 * s + 0.5)
                if len >= 1 then RC(dx, base, dw, len, col.r, col.g, col.b, 255) end
            elseif q < 0.7 then
                local k = (q - 0.55) / 0.15
                RC(dx, base + 3 * s + k * 1.4 * s, dw, dw, col.r, col.g, col.b, 255 * (1 - k))
            end
        end
    end,
})

Reg({
    id = "fracture",
    name = "Fracture",
    category = "elements",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local ep = floor(time / 2.6)
        local q = time % 2.6
        local cracked = HS(idx * 2.7 + ep * 0.93) < 0.5
        local jx = (cracked and q < 0.135) and (HS(idx + ep) - 0.5) * 2 * s or 0
        local fl = (cracked and q < 0.225) and (1 - q / 0.225) or 0
        TX(char, font, x + jx + o, y + o, 0, 0, 0, 150)
        local r, g, b = MX(col, 255, 255, 255, 0.7 * fl)
        TX(char, font, x + jx, y, r, g, b, 255)
        if cracked then
            local grow = min(1, q / 0.54)
            local a = 235 * (q > 1.7 and max(0, 1 - (q - 1.7) / 0.9) or 1)
            local w = CW(fi, font, char)
            local x0 = x + jx + w * (0.25 + 0.5 * HS(idx * 3.1 + ep))
            local y0 = y - 6 * s
            local x1 = x0 + (HS(idx * 5.3 + ep) - 0.5) * w * 0.7
            local y1 = y - 0.5 * s
            local x2 = x1 + (HS(idx * 7.7 + ep) - 0.5) * w * 0.7
            local y2 = y + 5 * s
            local g1 = min(1, grow * 2)
            LN(x0, y0, x0 + (x1 - x0) * g1, y0 + (y1 - y0) * g1, 16, 16, 16, a)
            if grow > 0.5 then
                local g2 = (grow - 0.5) * 2
                LN(x1, y1, x1 + (x2 - x1) * g2, y1 + (y2 - y1) * g2, 16, 16, 16, a)
            end
        end
    end,
})

Reg({
    id = "galaxy",
    name = "Galaxy",
    category = "cosmic",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        for j = 1, 2 do
            local tw = sin(time * (2.6 + j * 1.3) + idx * 47.1 + j * 2.3)
            if tw > 0.45 then
                RC(x + w * HS(idx * 5.3 + j * 1.9), y + (HS(idx * 9.7 + j * 3.1) - 0.5) * 15 * s, o, o, 255, 255, 255, 235 * (tw - 0.45) / 0.55)
            end
        end
        local f = total > 1 and idx / (total - 1) or 0
        f = min(1, max(0, f + 0.18 * sin(time * 0.8 + idx * 0.5)))
        local r, g, b = 80 + 150 * f, 30 + 50 * f, 140 + 60 * f
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, V(font, "glow2"), x, y, r, g, b, 90)
        TX(char, V(font, "glow"), x, y, r, g, b, 150)
        TX(char, font, x, y, r, g, b, 255)
    end,
})

local function AuroraDraw(char, font, x, y, hm, sm)
    local s = FI(font).s
    local mr, mg, mb = HSV(hm, sm, 1)
    local tr, tg, tb = HSV(hm + 50, sm + 0.05, 1)
    local br, bg, bb = HSV(hm - 30, sm + 0.05, 1)
    TX(char, V(font, "glow2"), x, y, mr, mg, mb, 90)
    TX(char, V(font, "glow"), x, y - 2 * s, tr, tg, tb, 150)
    TX(char, V(font, "glow"), x, y + 2 * s, br, bg, bb, 150)
    TX(char, font, x, y, mr, mg, mb, 255)
end

Reg({
    id = "aurora",
    name = "Aurora",
    category = "cosmic",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        AuroraDraw(char, font, x, y, 170 + 60 * sin(time * 0.45 + idx * 0.3), 0.7)
    end,
})

Reg({
    id = "eclipse",
    name = "Eclipse",
    category = "cosmic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local br = 0.85 + 0.15 * sin(time * 1.3 + idx * 0.7)
        local cr, cg, cb = MX(col, 255, 255, 255, 0.35)
        TX(char, V(font, "glow2"), x, y, col.r, col.g, col.b, 255 * br)
        TX(char, V(font, "glow"), x, y, cr, cg, cb, 235 * br)
        TX(char, font, x, y, col.r * 0.1, col.g * 0.1, col.b * 0.1, 255)
        local ep = floor(time / 1.6)
        local q = time % 1.6
        if q < 0.5 and idx == floor(HS(ep * 1.91) * total) then
            local k = 1 - abs(q - 0.25) / 0.25
            local dx = floor(x + CW(fi, font, char) * 0.85 + 0.5)
            local dy = floor(y - 4 * s + 0.5)
            local r = floor(k * 2.5 * s + 0.5)
            RC(dx, dy, o, o, 255, 255, 255, 255 * k)
            if r >= 1 then
                RC(dx - r, dy, 2 * r + 1, 1, 255, 255, 255, 220 * k)
                RC(dx, dy - r, 1, 2 * r + 1, 255, 255, 255, 220 * k)
            end
        end
    end,
})

local function CometHead(u, idx, x, y, w, s, o, col)
    local hx = x + (u - idx) * w
    local hy = y + sin(u * 2.1) * 4 * s
    local ang = math.atan2(cos(u * 2.1) * 8.4 * s, w)
    local len = 10 * s
    local tr, tg, tb = MX(col, 255, 255, 255, 0.45)
    surface_SetMaterial(MAT_STREAK)
    surface_SetDrawColor(tr, tg, tb, 200)
    surface_DrawTexturedRectRotated(hx - cos(ang) * len * 0.5, hy - sin(ang) * len * 0.5, len, max(1, floor(1.5 * s + 0.5)), -math.deg(ang))
    local r, g, b = MX(col, 255, 255, 255, 0.85)
    RC(hx - o, hy - o, 2 * o, 2 * o, r, g, b, 255)
end

Reg({
    id = "comet",
    name = "Comet",
    category = "cosmic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local u = (time * (total + 6) / (2.2 + total * 0.12)) % (total + 4) - 2
        local here = u >= idx and u < idx + 1
        local front = cos(u * 2.1) >= 0
        local w = here and CW(fi, font, char) or 0
        if here and not front then CometHead(u, idx, x, y, w, s, o, col) end
        local lit = Bump(u - (idx + 0.5), 1.3)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if lit > 0 then TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 150 * lit) end
        local r, g, b = MX(col, 255, 255, 255, 0.45 * lit)
        TX(char, font, x, y, r, g, b, 255)
        if here and front then CometHead(u, idx, x, y, w, s, o, col) end
    end,
})

Reg({
    id = "stardust",
    name = "Stardust",
    category = "cosmic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local q = time % 1.2
        local vis, d = 1, -1
        if q < 1.0 and idx == floor(HS(floor(time / 1.2) * 2.71 + 0.3) * total) then
            if q < 0.3 then
                vis = 1 - 0.85 * q / 0.3
                d = q / 0.3 * 0.6
            elseif q < 0.55 then
                vis = 0.15
                d = 0.6 + (q - 0.3) / 0.25 * 0.4
            else
                local k = (q - 0.55) / 0.45
                vis = 0.15 + 0.85 * Smooth(k)
                d = 1 - k
            end
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150 * vis)
        TX(char, font, x, y, col.r, col.g, col.b, 255 * vis)
        if d >= 0 then
            local w = CW(fi, font, char)
            local pr, pg, pb = MX(col, 255, 255, 255, 0.6)
            for j = 1, 4 do
                local bx = x + w * (0.15 + 0.7 * HS(idx * 3.1 + j * 1.3))
                local by = y + (HS(idx * 7.3 + j * 2.9) - 0.5) * 10 * s
                RC(bx + d * (3 + 4 * HS(idx + j * 4.1)) * s, by - d * (2 + 2 * HS(idx * 2 + j)) * s, o, o, pr, pg, pb, 255 * (1 - 0.5 * d))
            end
        end
    end,
})

Reg({
    id = "glitch",
    name = "Glitch",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local seed = (floor(time * 8) * 7 + idx * 31) % 100
        local yJit = (seed < 15) and (sin(time * 50 + idx * 5) * 3 * s) or 0
        local xJit = (seed > 88) and (cos(time * 35) * 2 * s) or 0
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if seed < 28 then
            local off = sin(time * 30) * 2.5 * s
            TX(char, font, x + xJit + off, y + yJit, 255, 0, 60, 140)
            TX(char, font, x + xJit - off, y + yJit, 0, 200, 255, 140)
        end
        if seed > 92 then
            TX(char, font, x + xJit, y + yJit, 255, 255, 255, 255)
        else
            TX(char, font, x + xJit, y + yJit, col.r, col.g, col.b, 255)
        end
    end,
})

local function CRTDraw(char, idx, font, x, y, col, time, lr, lg, lb, rr, rg, rb)
    local s = FI(font).s
    local tear = 0
    if time % 2 < 0.17 then
        tear = sin(idx * 13.1 + floor(time / 2) * 7) * 2 * s
    end
    local scan = 0.8 + 0.2 * sin(time * 9 + idx * 0.4)
    TX(char, font, x + tear - s, y, lr, lg, lb, 170)
    TX(char, font, x + tear + s, y, rr, rg, rb, 170)
    TX(char, V(font, "glow"), x + tear, y, col.r, col.g, col.b, 90 * scan)
    TX(char, V(font, "scan"), x + tear, y, col.r, col.g, col.b, 255 * scan)
end

Reg({
    id = "crt",
    name = "CRT",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        CRTDraw(char, idx, font, x, y, col, time, 255, 50, 50, 50, 150, 255)
    end,
})

local CIPHER = {"0", "1", "#", "$", "%", "&", "*", "+", "=", "<", ">", "?", "!", "/"}

Reg({
    id = "cipher",
    name = "Cipher",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local flicker = sin(time * 15 + idx * 7.3) * cos(time * 9 + idx * 3.1)
        TX(char, font, x + fi.o, y + fi.o, 0, 0, 0, 150)
        if flicker > 0.72 and char ~= " " then
            local sub = CIPHER[1 + (floor(time * 14) + idx * 17) % #CIPHER]
            local dx = (CW(fi, font, char) - CW(fi, font, sub)) * 0.5
            TX(sub, V(font, "glow"), x + dx, y, col.r, col.g, col.b, 150)
            TX(sub, font, x + dx, y, col.r, col.g, col.b, 255)
        else
            TX(char, font, x, y, col.r, col.g, col.b, 255)
        end
    end,
})

Reg({
    id = "typewriter",
    name = "Typewriter",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local per = 0.085
        local typeT = total * per
        local cycle = typeT + 1.4
        local q = time % cycle
        local age = q - idx * per
        local b, flash = 0.3, 0
        if age >= 0 then
            b = 0.3 + 0.7 * (q > cycle - 0.3 and (cycle - q) / 0.3 or 1)
            flash = max(0, 1 - age / 0.14)
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150 * b)
        if flash > 0 then TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 170 * flash) end
        local r, g, bb = MX(col, 255, 255, 255, 0.5 * flash)
        TX(char, font, x, y, r * b, g * b, bb * b, 255)
        if q < typeT and idx == floor(q / per) then
            RC(x, y + 6 * s, CW(fi, font, char), max(1, floor(1.5 * s + 0.5)), col.r, col.g, col.b, 235)
        end
    end,
})

Reg({
    id = "pixel",
    name = "Pixel",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local px = V(font, "pixel")
        local sx = floor(x + 0.5)
        local sy = floor(y + 0.5) - (((floor(time * 8) - idx) % 12 == 0) and o or 0)
        TX(char, px, sx + o, sy + o, 0, 0, 0, 230)
        TX(char, px, sx, sy, col.r, col.g, col.b, 255)
    end,
})

local PAC_A = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}
local PAC_B = {{x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}, {x = 0, y = 0}}
local function PacSector(t, cx, cy, r, a0, a1)
    t[1].x, t[1].y = cx, cy
    for i = 0, 4 do
        local a = a0 + (a1 - a0) * i / 4
        t[i + 2].x = cx + cos(a) * r
        t[i + 2].y = cy + sin(a) * r
    end
end

Reg({
    id = "chomp",
    name = "Chomp",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local q = time % 3.2
        local u = q / 1.9 * (total + 3) - 1.5
        local d = u - (idx + 0.5)
        local a = (d > 0 and d < 3.2) and 55 or 255
        local pop = (d >= 3.2 and d < 3.8) and (1 - (d - 3.2) / 0.6) or 0
        TX(char, font, x + o, y + o, 0, 0, 0, 150 * a / 255)
        if pop > 0 then TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 190 * pop) end
        TX(char, font, x, y, col.r, col.g, col.b, a)
        if q < 1.9 and u >= idx and u < idx + 1 then
            local cx = x + (u - idx) * CW(fi, font, char)
            local cy = y - 0.5 * s
            local r = 5.5 * s
            local m = 0.08 + 0.6 * abs(sin(time * 14))
            surface_SetTexture(TEX_WHITE)
            surface_SetDrawColor(255, 215, 0, 255)
            PacSector(PAC_A, cx, cy, r, m, PI)
            surface_DrawPoly(PAC_A)
            PacSector(PAC_B, cx, cy, r, PI, 2 * PI - m)
            surface_DrawPoly(PAC_B)
        end
    end,
})

local REEL = {"7", "$", "*"}

Reg({
    id = "jackpot",
    name = "Jackpot",
    category = "casino",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o, fh = fi.s, fi.o, fi.fh
        local q = time % max(3, (total - 1) * 0.1 + 2)
        local t0 = idx * 0.07
        local t1 = t0 + 0.32 + idx * 0.03
        if q >= t0 and q < t1 then
            local rolls = (q - t0) * 10
            local m = floor(rolls)
            local f = rolls - m
            local last = floor((t1 - t0) * 10)
            local w = CW(fi, font, char)
            for k = 0, 1 do
                local n = m + k
                local sym = n >= last and char or REEL[1 + (n + idx) % 3]
                local dy = (f - k) * 0.6 * fh
                local a = 1 - abs(dy) / (0.5 * fh)
                if a > 0.02 then
                    TX(sym, font, x + (w - CW(fi, font, sym)) * 0.5, y + dy, col.r, col.g, col.b, 255 * a)
                end
            end
            return
        end
        local land = q - t1
        local yo, fl = 0, 0
        if land >= 0 and land < 0.3 then
            local k = land / 0.3
            yo = -sin(k * PI) * (1 - k) * 2.2 * s
            fl = 1 - k
        end
        local tEnd = (total - 1) * 0.1 + 0.62
        local gl = 0
        if q >= tEnd then gl = Bump(idx - ((q - tEnd) / 0.55 * (total + 4) - 2), 1.4) end
        local hi = max(fl * 0.5, gl * 0.8)
        TX(char, font, x + o, y + yo + o, 0, 0, 0, 150)
        if hi > 0 then TX(char, V(font, "glow"), x, y + yo, 255, 230, 140, 200 * hi) end
        local r, g, b = MX(col, 255, 240, 200, hi)
        TX(char, font, x, y + yo, r, g, b, 255)
    end,
})

Reg({
    id = "marquee",
    name = "Marquee",
    category = "casino",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local step = floor(time * 7)
        local sp = max(3, floor(3.5 * s + 0.5))
        local top = floor(y - 8.6 * s + 0.5)
        local bot = floor(y + 7.8 * s + 0.5)
        local lr, lg, lb = MX(col, 255, 255, 255, 0.55)
        local bx = ceil(x / sp) * sp
        while bx < x + w do
            local bn = floor(bx / sp + 0.5)
            if (bn + step) % 3 == 0 then RC(bx, top, o, o, lr, lg, lb, 255) end
            if (bn - step) % 3 == 0 then RC(bx, bot, o, o, lr, lg, lb, 255) end
            bx = bx + sp
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if (idx + floor(time * 3.5)) % 3 == 0 then
            TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 170)
            TX(char, font, x, y, col.r, col.g, col.b, 255)
        else
            TX(char, font, x, y, col.r * 0.82, col.g * 0.82, col.b * 0.82, 255)
        end
    end,
})

Reg({
    id = "money",
    name = "Money",
    category = "casino",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        if HS(idx * 3.9 + 0.4) < 0.55 then
            local per = 1.6 + 0.8 * HS(idx * 2.2)
            local q = (time / per + HS(idx * 6.6)) % 1
            if q < 0.7 then
                local k = q / 0.7
                local tiny = V(font, "tiny")
                local mx = x + CW(fi, font, char) * (0.1 + 0.5 * HS(idx * 1.9)) + sin(k * 5 + idx) * 1.2 * s
                TX("$", tiny, mx, y - 1 * s - k * 4.5 * s, 90, 230, 110, 255 * sin(k * PI))
            end
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

local CONF = {{255, 90, 90}, {255, 200, 60}, {90, 220, 120}, {80, 170, 255}, {220, 110, 255}}

Reg({
    id = "confetti",
    name = "Confetti",
    category = "casino",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        for j = 1, 2 do
            local seed = idx * 2 + j
            local per = 1.5 + 0.9 * HS(seed * 1.3)
            local q = (time / per + HS(seed * 7.7)) % 1
            local flip = floor(time * 6 + seed * 1.7) % 2 == 0
            local c = CONF[1 + floor(HS(seed * 5.3) * 5)]
            RC(x + w * HS(seed * 3.1) + sin(time * 5 + seed) * 1.5 * s, y - 9 * s + q * 17 * s, 2 * o, flip and o or 2 * o, c[1], c[2], c[3], 235 * min(1, (1 - q) * 5))
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "fireworks",
    name = "Fireworks",
    category = "casino",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local ep = floor(time / 1.35)
        local q = time % 1.35
        local mine = idx == (total >= 3 and (1 + floor(HS(ep * 3.77 + 0.2) * (total - 2))) or 0)
        local bp = (mine and q >= 0.25 and q < 1.15) and (q - 0.25) / 0.9 or -1
        local fr, fg, fb = HueRot(col, (HS(ep * 1.3) - 0.5) * 1.2)
        fr, fg, fb = fr + (255 - fr) * 0.4, fg + (255 - fg) * 0.4, fb + (255 - fb) * 0.4
        local w = mine and CW(fi, font, char) or 0
        local cx, cy = x + w * 0.5, y - 4 * s
        if mine and q < 0.25 then
            RC(cx, y + 5 * s - q / 0.25 * 9 * s, o, 2 * o, fr, fg, fb, 220)
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        local fl = (bp >= 0 and bp < 0.25) and (1 - bp / 0.25) or 0
        local r, g, b = MX(col, 255, 255, 255, 0.7 * fl)
        TX(char, font, x, y, r, g, b, 255)
        if bp >= 0 then
            local rad = (1 - (1 - bp) * (1 - bp)) * 9 * s
            local a = 255 * (1 - bp)
            local rot = HS(ep * 2.9) * PI
            local ds = max(2, floor(1.5 * s + 0.5))
            for j = 0, 7 do
                local ang = rot + j * PI / 4
                RC(cx + cos(ang) * rad - ds * 0.5, cy + sin(ang) * rad * 0.6 + bp * bp * 2 * s - ds * 0.5, ds, ds, fr, fg, fb, a)
            end
        end
    end,
})

Reg({
    id = "haunted",
    name = "Haunted",
    category = "seasonal",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local q = ((time + HS(idx * 5.9) * 3) % 3) / 3
        local ga, gx, gy = 0, x, y
        if HS(idx * 1.37 + 0.5) < 0.55 and q < 0.45 then
            local g = q / 0.45
            ga = sin(g * PI)
            gy = y - g * 3.5 * s
            gx = x + sin(g * 7 + idx) * 0.9 * s
        end
        local b = 1 - 0.35 * ga
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r * b, col.g * b, col.b * b, 255)
        if ga > 0.02 then
            local pr, pg, pb = MX(col, 255, 255, 255, 0.7)
            TX(char, V(font, "glow"), gx, gy, pr, pg, pb, 210 * ga)
            TX(char, font, gx, gy, pr, pg, pb, 95 * ga)
        end
    end,
})

Reg({
    id = "possessed",
    name = "Possessed",
    category = "seasonal",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local q = time % 1
        local k = 0
        if q < 0.6 and idx == floor(HS(floor(time) * 1.77 + 0.9) * total) then k = sin(q / 0.6 * PI) end
        local jx = k > 0 and sin(time * 70 + idx) * 2 * s * k or 0
        local jy = k > 0 and cos(time * 53 + idx * 2) * 1.2 * s * k or 0
        TX(char, font, x + jx + o, y + jy + o, 0, 0, 0, 150)
        if k > 0.02 then
            TX(char, V(font, "glow2"), x + jx, y + jy, 220, 20, 30, 200 * k)
            TX(char, V(font, "glow"), x + jx, y + jy, 255, 40, 40, 230 * k)
        end
        local r, g, b = MX(col, 255, 60, 50, 0.8 * k)
        TX(char, font, x + jx, y + jy, r, g, b, 255)
    end,
})

Reg({
    id = "pumpkin",
    name = "Pumpkin",
    category = "seasonal",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local ol = V(font, "outline")
        local fl = 0.5 + 0.3 * sin(time * 7.3 + idx * 1.7) + 0.2 * sin(time * 13.1 + idx * 0.6)
        TX(char, V(font, "glow2"), x, y, 255, 110, 0, 90 + 80 * fl)
        TX(char, ol, x + o, y + o, 0, 0, 0, 200)
        TX(char, ol, x, y, 255, 140 + 80 * fl, 20 + 60 * fl, 255)
    end,
})

Reg({
    id = "cauldron",
    name = "Cauldron",
    category = "seasonal",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local wob = sin(time * 2 + idx * 0.5) * 0.6 * s
        TX(char, font, x + wob, y + o, 20, 70, 20, 255)
        TX(char, V(font, "glow2"), x + wob, y, 120, 255, 90, 110)
        TX(char, font, x + wob, y, 120, 255, 90, 255)
        if HS(idx * 4.7) < 0.7 then
            local per = 1.4 + 0.6 * HS(idx * 3.3)
            local q = (time / per + HS(idx * 8.1)) % 1
            if q < 0.85 then
                local k = q / 0.85
                local bx = x + CW(fi, font, char) * (0.25 + 0.5 * HS(idx * 6.2)) + sin(k * 9 + idx) * s
                local by = y + 5 * s - k * 12 * s
                local r = (k < 0.35) and o or (o + floor(s + 0.5))
                local a = 235 * min(1, (1 - k) * 4)
                RC(bx, by - r, o, o, 200, 120, 255, a)
                RC(bx, by + r, o, o, 200, 120, 255, a)
                RC(bx - r, by, o, o, 200, 120, 255, a)
                RC(bx + r, by, o, o, 200, 120, 255, a)
            end
        end
    end,
})

Reg({
    id = "candy",
    name = "Candy Cane",
    category = "seasonal",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local r, g, b = 250, 250, 250
        if (idx + floor(time * 1.8)) % 2 == 0 then r, g, b = 230, 40, 60 end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, V(font, "glow"), x, y, r, g, b, 90)
        TX(char, font, x, y, r, g, b, 255)
    end,
})

local function FaceDX(fi, font, char, f)
    return (CW(fi, font, char) - CW(FI(f), f, char)) * 0.5
end

local MAT_SMOKE = Material("particle/smokesprites_0001")
local MAT_RISE = Material("vgui/gradient-u")

Reg({
    id = "chrome",
    name = "Chrome",
    category = "luxury",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local v = 0.5 + 0.5 * sin(idx * 0.85 - time * 2.1)
        local sweep = (time * 0.4 * (total + 6)) % (total + 4) - 2
        local k = Bump(idx - sweep, 1.2)
        local b = 150 + 80 * v
        TX(char, font, x + o, y + 2 * o, 0, 0, 0, 140)
        TX(char, font, x, y + o, 40, 44, 52, 255)
        TX(char, font, x, y - o, 255, 255, 255, 235)
        TX(char, font, x, y, min(255, b - 6 + 90 * k), min(255, b - 2 + 90 * k), min(255, b + 10 + 80 * k), 255)
        if k > 0.05 then TX(char, V(font, "glow"), x, y, 255, 255, 255, 140 * k) end
    end,
})

Reg({
    id = "opal",
    name = "Opal",
    category = "luxury",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local t = time * 0.55 + HS(idx * 3.3) * 4
        local k = sin((t % 1) * PI)
        k = k * k
        local hr, hg, hb = HSV(HS(idx * 1.7 + floor(t) * 2.3) * 360, 0.75, 1)
        TX(char, font, x + o, y + o, 0, 0, 0, 140)
        if k > 0.04 then TX(char, V(font, "glow"), x, y, hr, hg, hb, 170 * k) end
        local m = 0.6 * k
        TX(char, font, x, y, 236 + (hr - 236) * m, 234 + (hg - 234) * m, 242 + (hb - 242) * m, 255)
    end,
})

local GEMS = {{230, 35, 85}, {45, 115, 235}, {25, 180, 125}, {165, 95, 225}, {250, 190, 45}, {70, 215, 225}}

Reg({
    id = "gemstone",
    name = "Gemstone",
    category = "luxury",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local p = time / 2.6
        local i0 = floor(p)
        local f = p - i0
        local bl = f > 0.8 and Smooth((f - 0.8) / 0.2) or 0
        local g0 = GEMS[1 + (idx + i0) % 6]
        local g1 = GEMS[1 + (idx + i0 + 1) % 6]
        local r = g0[1] + (g1[1] - g0[1]) * bl
        local g = g0[2] + (g1[2] - g0[2]) * bl
        local b = g0[3] + (g1[3] - g0[3]) * bl
        local tw = sin(time * 3.1 + idx * 2.4)
        local gl = tw > 0.6 and (tw - 0.6) / 0.4 or 0
        TX(char, font, x + o, y + o, r * 0.28, g * 0.28, b * 0.28, 255)
        TX(char, V(font, "glow"), x, y, r, g, b, 110 + 90 * gl)
        TX(char, font, x, y, r + (255 - r) * 0.5 * gl, g + (255 - g) * 0.5 * gl, b + (255 - b) * 0.5 * gl, 255)
        if gl > 0 then
            RC(x + CW(fi, font, char) * 0.32, y - 4.2 * s, o, o, 255, 255, 255, 255 * gl)
        end
    end,
})

Reg({
    id = "royal",
    name = "Royal",
    category = "luxury",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local sweep = (time * 0.3 * (total + 6)) % (total + 4) - 2
        local k = Bump(idx - sweep, 1.6)
        TX(char, font, x + o, y + 2 * o, 0, 0, 0, 150)
        TX(char, V(font, "glow2"), x, y, 120, 40, 200, 110)
        TX(char, font, x, y - o, 255, 205 + 40 * k, 90 + 120 * k, 255)
        TX(char, font, x, y + o, 50, 10, 80, 255)
        TX(char, font, x, y, 122 + 40 * k, 46 + 30 * k, 188 + 30 * k, 255)
    end,
})

Reg({
    id = "champagne",
    name = "Champagne",
    category = "luxury",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        TX(char, font, x + o, y + o, 40, 30, 10, 170)
        TX(char, V(font, "glow"), x, y, 255, 220, 140, 90)
        TX(char, font, x, y, 247, 226, 160, 255)
        for j = 1, 2 do
            local seed = idx * 2 + j
            local q = (time / (0.9 + 0.7 * HS(seed * 1.9)) + HS(seed * 4.1)) % 1
            RC(x + w * (0.2 + 0.6 * HS(seed * 2.7)) + sin(q * 9 + seed) * 0.6 * s, y + 4.5 * s - q * 10 * s, o, o, 255, 250, 225, 230 * sin(q * PI))
        end
    end,
})

Reg({
    id = "goldleaf",
    name = "Gold Leaf",
    category = "luxury",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        if char == " " then return end
        for j = 1, 3 do
            local seed = idx * 3 + j
            local tw = 0.45 + 0.55 * sin(time * (1.6 + HS(seed) * 1.8) + seed * 2.1)
            RC(x + w * (0.15 + 0.7 * HS(seed * 5.7)), y + (HS(seed * 3.9) - 0.55) * 9 * s, o, o, 255, 200 + 55 * tw, 80 + 120 * tw, 255 * (0.35 + 0.65 * tw))
        end
    end,
})

MVPPlus.FontCategories = {
    {id = "basic", name = "Basic"},
    {id = "bubbly", name = "Bubbly"},
    {id = "cartoon", name = "Cartoon"},
    {id = "modern", name = "Modern"},
    {id = "retro", name = "Retro"},
    {id = "spooky", name = "Spooky"},
    {id = "hand", name = "Handwritten"},
    {id = "classic", name = "Classic"},
}

MVPPlus.FontList = {
    {id = "default", name = "Default", cat = "basic"},
    {id = "bubble", name = "Bubble", cat = "bubbly"},
    {id = "bubblegum", name = "Bubblegum", cat = "bubbly"},
    {id = "rubikbubbles", name = "Bubbles", cat = "bubbly"},
    {id = "fredoka", name = "Fredoka", cat = "bubbly"},
    {id = "cherrybomb", name = "Cherry Bomb", cat = "bubbly"},
    {id = "chewy", name = "Chewy", cat = "cartoon"},
    {id = "titan", name = "Titan", cat = "cartoon"},
    {id = "lilita", name = "Lilita", cat = "cartoon"},
    {id = "luckiest", name = "Luckiest Guy", cat = "cartoon"},
    {id = "bangers", name = "Bangers", cat = "cartoon"},
    {id = "chicle", name = "Chicle", cat = "cartoon"},
    {id = "museo", name = "Museo", cat = "modern"},
    {id = "comfortaa", name = "Comfortaa", cat = "modern"},
    {id = "righteous", name = "Righteous", cat = "modern"},
    {id = "russo", name = "Russo", cat = "modern"},
    {id = "orbitron", name = "Orbitron", cat = "retro"},
    {id = "audiowide", name = "Audiowide", cat = "retro"},
    {id = "racing", name = "Racing", cat = "retro"},
    {id = "blackops", name = "Black Ops", cat = "retro"},
    {id = "pixelify", name = "Pixel", cat = "retro"},
    {id = "terminal", name = "Terminal", cat = "retro"},
    {id = "creepster", name = "Creepster", cat = "spooky"},
    {id = "wetpaint", name = "Wet Paint", cat = "spooky"},
    {id = "glitch", name = "Glitch", cat = "spooky"},
    {id = "marker", name = "Marker", cat = "hand"},
    {id = "graffiti", name = "Graffiti", cat = "hand"},
    {id = "kalam", name = "Handwriting", cat = "hand"},
    {id = "script", name = "Script", cat = "hand"},
    {id = "pacifico", name = "Pacifico", cat = "hand"},
    {id = "lobster", name = "Lobster", cat = "hand"},
    {id = "shrikhand", name = "Shrikhand", cat = "classic"},
    {id = "abril", name = "Abril", cat = "classic"},
    {id = "biorhyme", name = "BioRhyme", cat = "classic"},
    {id = "zilla", name = "Zilla Slab", cat = "classic"},
    {id = "cinzel", name = "Cinzel", cat = "classic"},
    {id = "gothic", name = "Gothic", cat = "classic"},
    {id = "western", name = "Western", cat = "classic"},
    {id = "typewriter", name = "Typewriter", cat = "classic"},
    {id = "coiny", name = "Coiny", cat = "bubbly"},
    {id = "dynapuff", name = "DynaPuff", cat = "bubbly"},
    {id = "baloo", name = "Baloo", cat = "bubbly"},
    {id = "bagelfat", name = "Bagel", cat = "bubbly"},
    {id = "gluten", name = "Gluten", cat = "bubbly"},
    {id = "mochiy", name = "Mochiy", cat = "bubbly"},
    {id = "sigmar", name = "Sigmar", cat = "cartoon"},
    {id = "spicyrice", name = "Spicy Rice", cat = "cartoon"},
    {id = "lemon", name = "Lemon", cat = "cartoon"},
    {id = "knewave", name = "Knewave", cat = "cartoon"},
    {id = "freckle", name = "Freckle Face", cat = "cartoon"},
    {id = "londrina", name = "Londrina", cat = "cartoon"},
    {id = "bowlby", name = "Bowlby", cat = "cartoon"},
    {id = "grandstander", name = "Grandstander", cat = "cartoon"},
    {id = "rammetto", name = "Rammetto", cat = "cartoon"},
    {id = "chango", name = "Chango", cat = "cartoon"},
    {id = "boogaloo", name = "Boogaloo", cat = "cartoon"},
    {id = "bebas", name = "Bebas", cat = "modern"},
    {id = "teko", name = "Teko", cat = "modern"},
    {id = "exo", name = "Exo", cat = "modern"},
    {id = "tiltwarp", name = "Tilt Warp", cat = "modern"},
    {id = "zendots", name = "Zen Dots", cat = "modern"},
    {id = "quicksand", name = "Quicksand", cat = "modern"},
    {id = "nunito", name = "Nunito", cat = "modern"},
    {id = "pressstart", name = "Arcade", cat = "retro"},
    {id = "bungee", name = "Bungee", cat = "retro"},
    {id = "jersey", name = "Jersey", cat = "retro"},
    {id = "turret", name = "Turret", cat = "retro"},
    {id = "nosifer", name = "Nosifer", cat = "spooky"},
    {id = "butcherman", name = "Butcherman", cat = "spooky"},
    {id = "eater", name = "Eater", cat = "spooky"},
    {id = "metalmania", name = "Metal Mania", cat = "spooky"},
    {id = "beastly", name = "Beastly", cat = "spooky"},
    {id = "jollylodger", name = "Jolly Lodger", cat = "spooky"},
    {id = "satisfy", name = "Satisfy", cat = "hand"},
    {id = "caveat", name = "Caveat", cat = "hand"},
    {id = "gochi", name = "Gochi", cat = "hand"},
    {id = "patrickhand", name = "Patrick Hand", cat = "hand"},
    {id = "kaushan", name = "Kaushan", cat = "hand"},
    {id = "yellowtail", name = "Yellowtail", cat = "hand"},
    {id = "gloria", name = "Gloria", cat = "hand"},
    {id = "indieflower", name = "Indie Flower", cat = "hand"},
    {id = "pirata", name = "Pirata", cat = "classic"},
    {id = "medievalsharp", name = "Medieval", cat = "classic"},
    {id = "playfair", name = "Playfair", cat = "classic"},
    {id = "alfaslab", name = "Alfa Slab", cat = "classic"},
    {id = "ultra", name = "Ultra", cat = "classic"},
    {id = "bevan", name = "Bevan", cat = "classic"},
    {id = "dmserif", name = "DM Serif", cat = "classic"},
    {id = "sancreek", name = "Sancreek", cat = "classic"},
    {id = "bodoni", name = "Bodoni", cat = "classic"},
    {id = "serif", name = "Serif", cat = "basic", sys = "serif"},
    {id = "mono", name = "Mono", cat = "basic", sys = "mono"},
    {id = "impact", name = "Impact", cat = "basic", sys = "impact"},
    {id = "comic", name = "Comic", cat = "basic", sys = "comic"},
    {id = "signage", name = "Signage", cat = "basic", sys = "sign"},
    {id = "handwritten", name = "Ink", cat = "basic", sys = "hand"},
}
MVPPlus.FontsByID = {}
for _, f in ipairs(MVPPlus.FontList) do MVPPlus.FontsByID[f.id] = f end

MVPPlus.FontEffectAlias = {bubbly = "bubble", serif = "serif", mono = "mono", impact = "impact", comic = "comic", signage = "signage", handwritten = "handwritten"}

local FONT_VER = 4
local FONT_META_URL = "https://cdn.mty.gg/mvpfonts_v" .. FONT_VER .. ".json"
local FONT_META_FILE = "mvpfonts/mvpfonts_v" .. FONT_VER .. ".txt"
local FONT_NAMES_ID = "mvpf_names_v2"
local surface_DrawTexturedRectUV = surface.DrawTexturedRectUV

local fontMeta, fontNames, fontNameIndex
local fontMetaBusy, fontMetaRetry = false, 0
local fontData = {}
local namesMat, namesRetry = nil, 0
local warmIds = {}
local OnFontMeta

local function ParseFontMeta(body)
    local t = isstring(body) and util.JSONToTable(body) or nil
    if not istable(t) or not istable(t.fonts) then return false end
    local by = {}
    for _, f in ipairs(t.fonts) do
        if isstring(f.id) and isstring(f.g) then by[f.id] = f end
    end
    by._w, by._h = tonumber(t.w) or 1024, tonumber(t.h) or 512
    fontMeta = by
    if istable(t.names) and istable(t.names.order) then
        fontNames = t.names
        fontNameIndex = {}
        for i, id in ipairs(t.names.order) do fontNameIndex[id] = i end
    end
    return true
end

local function LoadFontMeta()
    if fontMeta or fontMetaBusy or CurTime() < fontMetaRetry then return end
    local cached = file.Read(FONT_META_FILE, "DATA")
    if cached and ParseFontMeta(cached) then
        OnFontMeta()
        return
    end
    fontMetaBusy = true
    http.Fetch(FONT_META_URL, function(body, _, _, code)
        fontMetaBusy = false
        if code == 200 and ParseFontMeta(body) then
            file.CreateDir("mvpfonts")
            file.Write(FONT_META_FILE, body)
            OnFontMeta()
        else
            fontMetaRetry = CurTime() + 30
        end
    end, function()
        fontMetaBusy = false
        fontMetaRetry = CurTime() + 30
    end)
end

local function AtlasMat(id)
    if not (MutinyHUD and MutinyHUD.Icon and MutinyHUD.Icon(id)) then return nil end
    local m = Material("../data/mutiny_killicons/" .. id .. ".png", "smooth mips")
    if m and not m:IsError() then return m end
end

local function GetFace(id)
    if not id or id == "" or id == "default" then return nil end
    local d = fontData[id]
    if not d then
        local info = MVPPlus.FontsByID[id]
        if not info then return nil end
        if info.sys then
            d = {sys = info.sys}
            fontData[id] = d
            return d
        end
        if not fontMeta then
            LoadFontMeta()
            if not fontMeta then return nil end
        end
        local m = fontMeta[id]
        if not m then return nil end
        local W, H = fontMeta._w, fontMeta._h
        local hy0 = tonumber(m.hy0) or 256
        d = {g = {}, cap = tonumber(m.cap) or 28, ch = tonumber(m.ch) or 64, base = tonumber(m.base) or 48, vm = m.vm, atlas = "mvpf_" .. id .. "_v" .. (tonumber(m.av) or 1)}
        d.k = tonumber(m.k) or 1
        d.sp = tonumber(m.sp) or d.cap * 0.3
        local top, bot = tonumber(m.top) or d.cap, tonumber(m.bot) or d.cap
        d.lift = (bot - top) * 0.25
        d.ext = math.max(1, top + d.lift, bot - d.lift)
        d.tmin = tonumber(m.tmin) or 0.9
        d.ay = tonumber(m.ay) or 1
        d.sc, d.hr = {}, {}
        for code, gx, gy, gw, icx, icy, org, adv in string.gmatch(m.g, "(%d+),(%d+),(%d+),(%d+),(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)") do
            local x, y, w = tonumber(gx), tonumber(gy), tonumber(gw)
            d.g[string.char(tonumber(code))] = {
                x / W, y / H, (x + w) / W, (y + d.ch) / H,
                x * 0.5 / W, (hy0 + y * 0.5) / H, (x + w) * 0.5 / W, (hy0 + (y + d.ch) * 0.5) / H,
                w, tonumber(icx), tonumber(icy), tonumber(org), tonumber(adv),
            }
        end
        fontData[id] = d
    end
    if d.sys or d.mat then return d end
    local now = RealTime()
    if (d.retry or 0) > now then return nil end
    d.retry = now + 0.5
    local mat = AtlasMat(d.atlas)
    if mat then
        d.mat = mat
        return d
    end
end
MVPPlus.GetFace = GetFace

OnFontMeta = function()
    for id in pairs(warmIds) do
        warmIds[id] = nil
        GetFace(id)
    end
end

function MVPPlus.WarmFace(id)
    if not id or id == "" or id == "default" then return end
    if fontMeta then
        GetFace(id)
        return
    end
    warmIds[id] = true
    LoadFontMeta()
end

local function FaceScale(F, font)
    local s = F.sc[font]
    if s then return s end
    local fh = FI(font).fh
    local hs = fh * 0.7 / (F.ext * F.ay)
    s = math.min(fh * 0.611 * F.k / F.cap, hs)
    F.sc[font] = s
    F.hr[font] = hs / s
    return s
end

function MVPPlus.FontName(id)
    local f = MVPPlus.FontsByID[id or "default"]
    return f and f.name or "Default"
end

FaceTX = function(F, text, font, x, y, r, g, b, a)
    if F.sys then
        local f2 = V(font, F.sys)
        if f2 == font then return RawTX(text, font, x, y, r, g, b, a) end
        local dx = (CW(FI(font), font, text) - CW(FI(f2), f2, text)) * 0.5
        return RawTX(text, f2, x + dx, y, r, g, b, a)
    end
    local gl = F.g[text]
    if not gl then return RawTX(text, font, x, y, r, g, b, a) end
    local kind = KIND[font]
    local sx = FaceScale(F, font) * CUR_FIT
    local sy = sx * F.ay
    local gx = x - gl[12] * sx
    local gy
    if F.vm == "c" then
        gy = y - gl[11] * sy
    else
        gy = y - (F.base - F.cap * 0.5 + F.lift) * sy
    end
    if kind == "glow2" then
        gx = gx - gl[10] * sx * 0.18
        gy = gy - gl[11] * sy * 0.18
        sx, sy = sx * 1.18, sy * 1.18
    end
    local w, h = gl[9] * sx, F.ch * sy
    gx, gy = floor(gx + 0.5), floor(gy + 0.5)
    surface_SetMaterial(F.mat)
    if kind == "glow" or kind == "glow2" then
        surface_SetDrawColor(r, g, b, a)
        surface_DrawTexturedRectUV(gx, gy, w, h, gl[5], gl[6], gl[7], gl[8])
        return
    end
    if kind == "outline" then
        surface_SetDrawColor(0, 0, 0, a)
        surface_DrawTexturedRectUV(gx, gy, w, h, gl[5], gl[6], gl[7], gl[8])
    end
    surface_SetDrawColor(r, g, b, a)
    surface_DrawTexturedRectUV(gx, gy, w, h, gl[1], gl[2], gl[3], gl[4])
end

local function FaceLayout(F, font, layout)
    local faces = layout.faces
    if not faces then
        faces = {}
        layout.faces = faces
    end
    local fl = faces[F]
    if fl then return fl end
    local fi = FI(font)
    local s0 = FaceScale(F, font)
    local offs, w, v = {}, 0, 0
    for i = 1, layout.total do
        local c = layout.chars[i]
        local gl = F.g[c]
        offs[i] = w
        if gl then
            v = gl[13] * s0
        elseif c == " " then
            v = F.sp * s0
        else
            v = CW(fi, font, c)
        end
        w = w + v
    end
    fl = {offs = offs, w = w, last = v, hr = F.hr[font] or 1}
    faces[F] = fl
    return fl
end

function MVPPlus.DrawFontName(id, cx, cy, maxW, maxH, col)
    local info = MVPPlus.FontsByID[id or "default"]
    if not info then return end
    local r, g, b, a = col.r, col.g, col.b, col.a or 255
    local idx = fontNameIndex and fontNameIndex[info.id]
    if not info.sys and info.id ~= "default" then
        if not fontMeta then LoadFontMeta() end
        if not namesMat and RealTime() >= namesRetry then
            namesRetry = RealTime() + 0.5
            namesMat = AtlasMat(FONT_NAMES_ID)
        end
    end
    if info.sys or info.id == "default" or not (idx and namesMat and fontNames) then
        local base = MVPPlus.EffectFont(math.Clamp(math.floor(maxH * 0.6), 10, 48))
        local f = info.sys and V(base, info.sys) or base
        surface_SetFont(f)
        local tw, th = surface_GetTextSize(info.name)
        surface_SetTextPos(floor(cx - tw * 0.5), floor(cy - th * 0.5))
        surface_SetTextColor(r, g, b, a)
        surface_DrawText(info.name)
        return
    end
    local cols, cw, rh = fontNames.cols, fontNames.cw, fontNames.rh
    local W, H = fontNames.w, fontNames.h
    local i = idx - 1
    local iw = math.min(cw, tonumber(fontNames.iw and fontNames.iw[idx]) or cw)
    local x0, y0 = (i % cols) * cw + (cw - iw) * 0.5, floor(i / cols) * rh
    local s = math.min(maxW / iw, maxH / rh)
    local w, h = iw * s, rh * s
    surface_SetMaterial(namesMat)
    surface_SetDrawColor(r, g, b, a)
    surface_DrawTexturedRectUV(floor(cx - w * 0.5), floor(cy - h * 0.5), w, h, x0 / W, y0 / H, (x0 + iw) / W, (y0 + rh) / H)
end

Reg({
    id = "signature",
    name = "Signature",
    category = "classic",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        local cyc = time % 2.4
        local pen = min(1, cyc / 1.1)
        local fade = cyc > 1.8 and max(0, 1 - (cyc - 1.8) / 0.6) or 1
        local u0, u1 = idx / total, (idx + 1) / total
        if pen <= u0 or fade <= 0 then return end
        local e = min(u1, pen)
        local base = y + 7 * s
        local y0 = base - sin(u0 * PI) * 1.8 * s
        local y1 = base - sin(e * PI) * 1.8 * s
        local x1 = x + w * (e - u0) / (u1 - u0)
        if idx == total - 1 and e >= u1 then y1 = y1 - 2.4 * s end
        local r, g, b = MX(col, 255, 255, 255, 0.25)
        LN(x, y0, x1, y1, r, g, b, 255 * fade)
        LN(x, y0 + o, x1, y1 + o, r, g, b, 150 * fade)
    end,
})

Reg({
    id = "highlighter",
    name = "Highlighter",
    category = "classic",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local cyc = time % 2.3
        local cover = min(1, max(0, min(1, cyc / 0.8) * (total + 0.5) - idx))
        local fade = cyc > 1.7 and max(0, 1 - (cyc - 1.7) / 0.6) or 1
        if cover > 0 and fade > 0 then
            local r, g, b = 255, 214, 0
            if Sat(col) > 0.3 then r, g, b = HueRot(col, 2.4) end
            local top = y - 3.8 * s + (HS(idx * 2.3) - 0.5) * s
            RC(x, top, (w + 1) * cover, 10.5 * s, r, g, b, 120 * fade)
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "underglow",
    name = "Underglow",
    category = "glow",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local p = 0.75 + 0.25 * sin(time * 2 + idx * 0.3)
        local ly = floor(y + 7 * s + 0.5)
        local lr, lg, lb = MX(col, 255, 255, 255, 0.5)
        surface_SetMaterial(MAT_RISE)
        surface_SetDrawColor(col.r, col.g, col.b, 120 * p)
        surface_DrawTexturedRect(floor(x + 0.5), ly - floor(10 * s + 0.5), ceil(w) + 1, floor(10 * s + 0.5))
        RC(x, ly, w + 1, max(1, floor(1.3 * s + 0.5)), lr, lg, lb, 255)
        TX(char, font, x, y + o, lr, lg, lb, 200 * p)
        TX(char, font, x, y, col.r * 0.82, col.g * 0.82, col.b * 0.82, 255)
    end,
})

Reg({
    id = "graffiti",
    name = "Graffiti",
    category = "street",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local ol = V(font, "outline")
        local hr, hg, hb = HueRot(col, 2.2)
        if char ~= " " then
            for j = 1, 3 do
                local seed = idx * 3 + j
                RC(x + w * (HS(seed * 2.3) * 1.2 - 0.1), y + (HS(seed * 4.1) - 0.5) * 14 * s, o, o, col.r, col.g, col.b, 110 + 90 * HS(seed))
            end
        end
        TX(char, ol, x + 2 * o, y + 2 * o, hr * 0.6, hg * 0.6, hb * 0.6, 255)
        TX(char, ol, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "sticker",
    name = "Sticker",
    category = "street",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local q = (time + HS(idx * 2.9) * 2.2) % 2.2
        local lift = q < 0.4 and sin(q / 0.4 * PI) * 1.3 * s or 0
        local gl = V(font, "glow")
        local ly = y - lift
        TX(char, gl, x + o, y + 2 * o + lift * 0.4, 0, 0, 0, 210)
        TX(char, gl, x, ly, 255, 255, 255, 255)
        TX(char, gl, x, ly, 255, 255, 255, 255)
        TX(char, font, x - o, ly, 255, 255, 255, 255)
        TX(char, font, x + o, ly, 255, 255, 255, 255)
        TX(char, font, x, ly, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "streetsign",
    name = "Street Sign",
    category = "street",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local top = floor(y - 7.5 * s + 0.5)
        local h = floor(15 * s + 0.5)
        local x0 = floor(x + 0.5)
        local x1 = floor(x + w + 0.5) + (idx == total - 1 and 0 or 1)
        RC(x0, top, x1 - x0, h, 0, 112, 66, 255)
        RC(x0, top + o, x1 - x0, o, 235, 245, 235, 255)
        RC(x0, top + h - 2 * o, x1 - x0, o, 235, 245, 235, 255)
        if idx == 0 then RC(x0 + o, top + o, o, h - 2 * o, 235, 245, 235, 255) end
        if idx == total - 1 then RC(x1 - 2 * o, top + o, o, h - 2 * o, 235, 245, 235, 255) end
        local f = V(font, "sign")
        TX(char, f, x + FaceDX(fi, font, char, f), y, 250, 252, 250, 255)
    end,
})

Reg({
    id = "chalk",
    name = "Chalk",
    category = "street",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local r, g, b = MX(col, 255, 255, 255, 0.55)
        local sc = V(font, "scan")
        local jx = (HS(idx * 5.3 + floor(time * 0.5)) - 0.5) * 0.8 * s
        TX(char, font, x, y, r, g, b, 70)
        TX(char, sc, x + jx + o * 0.6, y - o * 0.5, r, g, b, 120)
        TX(char, sc, x, y, r, g, b, 240)
        if char ~= " " and HS(idx * 1.3) < 0.6 then
            local q = (time * 0.5 + HS(idx * 3.7)) % 1
            RC(x + CW(fi, font, char) * (0.2 + 0.6 * HS(idx * 7.1)), y + 4 * s + q * 5 * s, o, o, r, g, b, 200 * (1 - q))
        end
    end,
})

Reg({
    id = "scanner",
    name = "Scanner",
    category = "digital",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local tri = (time * 0.55) % 2
        tri = tri > 1 and 2 - tri or tri
        local ly = floor(y + (Smooth(tri) - 0.5) * 13 * s + 0.5)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        RC(x, ly - o, w + 1, 3 * o, 255, 40, 40, 70)
        RC(x, ly, w + 1, o, 255, 80, 80, 245)
    end,
})

Reg({
    id = "redacted",
    name = "Redacted",
    category = "digital",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char) + 1
        local cyc = time % 3.6
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        local top, h = y - 6.6 * s, 13.2 * s
        if cyc < 0.9 then
            local b = 1 - min(1, max(0, cyc / 0.9 * (total + 1) - idx))
            if b > 0 then RC(x + w * (1 - b), top, w * b, h, 14, 14, 14, 255) end
        elseif cyc >= 2.4 and cyc < 3 then
            local b = min(1, max(0, (cyc - 2.4) / 0.6 * (total + 1) - idx))
            if b > 0 then RC(x, top, w * b, h, 14, 14, 14, 255) end
        elseif cyc >= 3 then
            RC(x, top, w, h, 14, 14, 14, 255)
        end
    end,
})

Reg({
    id = "hud",
    name = "HUD",
    category = "digital",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local q = time % 1.8
        local lock = q < 0.35 and (1 - Smooth(q / 0.35)) or 0
        local ba = (q > 0.35 and q < 0.65 and floor(q * 20) % 2 == 0) and 90 or 255
        TX(char, V(font, "glow"), x, y, col.r, col.g, col.b, 100)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        if idx ~= 0 and idx ~= total - 1 then return end
        local top = floor(y - 7.5 * s + 0.5)
        local bot = floor(y + 7.5 * s + 0.5)
        local L = max(2, floor(3 * s + 0.5))
        local sh = floor(lock * 5 * s + 0.5)
        if idx == 0 then
            local bx = floor(x + 0.5) - sh
            RC(bx, top, L, o, col.r, col.g, col.b, ba)
            RC(bx, top, o, L, col.r, col.g, col.b, ba)
            RC(bx, bot - o, L, o, col.r, col.g, col.b, ba)
            RC(bx, bot - L, o, L, col.r, col.g, col.b, ba)
        end
        if idx == total - 1 then
            local bx = floor(x + w + 0.5) + sh
            RC(bx - L, top, L, o, col.r, col.g, col.b, ba)
            RC(bx - o, top, o, L, col.r, col.g, col.b, ba)
            RC(bx - L, bot - o, L, o, col.r, col.g, col.b, ba)
            RC(bx - o, bot - L, o, L, col.r, col.g, col.b, ba)
        end
    end,
})

Reg({
    id = "outrun",
    name = "Outrun",
    category = "digital",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char) + 1
        local f = total > 1 and idx / (total - 1) or 0
        local r, g, b = 255, 205 - 145 * f, 70 + 110 * f
        TX(char, V(font, "glow"), x, y, 255, 60, 170, 120)
        TX(char, font, x, y, r, g, b, 255)
        local off = (time * 3 * s) % (2.6 * s)
        for j = 0, 2 do
            local sy = y + 0.6 * s + off + j * 2.6 * s
            if sy < y + 5.4 * s then RC(x, sy, w, o, 18, 12, 28, 255) end
        end
        RC(x, y + 7.2 * s, w, o, 60, 220, 255, 230)
    end,
})

Reg({
    id = "cascade",
    name = "Cascade",
    category = "motion",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local per = 0.07
        local cyc = 1.9 + total * per * 2
        local q = time % cyc
        local tin = q - idx * per
        local tout = q - (cyc - 0.45 - total * per) - idx * per
        local dy, a = 0, 1
        if tin < 0 then
            return
        elseif tin < 0.4 then
            local k = tin / 0.4 - 1
            dy = -10 * s * (1 - (1 + 2.70158 * k * k * k + 1.70158 * k * k))
            a = min(1, tin / 0.12)
        elseif tout > 0 then
            local k = min(1, tout / 0.3)
            dy = k * k * 10 * s
            a = 1 - k
        end
        if a <= 0.01 then return end
        TX(char, font, x + o, y + dy + o, 0, 0, 0, 150 * a)
        TX(char, font, x, y + dy, col.r, col.g, col.b, 255 * a)
    end,
})

Reg({
    id = "zipper",
    name = "Zipper",
    category = "motion",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local q = time % 2.5
        local k
        if q < 0.6 then k = 1 - q / 0.6
        elseif q < 1.7 then k = 0
        elseif q < 2.2 then k = (q - 1.7) / 0.5
        else k = 1 end
        k = Smooth(min(1, max(0, k * 1.6 - (total > 1 and idx / (total - 1) or 0) * 0.6)))
        local dy = (idx % 2 == 0 and -1 or 1) * k * 7 * s
        local a = 1 - 0.65 * k
        TX(char, font, x + o, y + dy + o, 0, 0, 0, 150 * a)
        TX(char, font, x, y + dy, col.r, col.g, col.b, 255 * a)
    end,
})

Reg({
    id = "float",
    name = "Float",
    category = "motion",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local sp = 0.7 + 0.5 * HS(idx * 1.9)
        local dx = sin(time * sp + HS(idx * 3.1) * 6.28) * 0.8 * s
        local dy = sin(time * sp * 1.3 + HS(idx * 7.7) * 6.28) * 1.6 * s
        TX(char, font, x + dx + o, y + dy * 0.4 + 2 * o, 0, 0, 0, 110)
        TX(char, V(font, "glow"), x + dx, y + dy, col.r, col.g, col.b, 60)
        TX(char, font, x + dx, y + dy, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "smoke",
    name = "Smoke",
    category = "elements",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        TX(char, font, x + o, y + o, 0, 0, 0, 160)
        TX(char, font, x, y, col.r * 0.9, col.g * 0.9, col.b * 0.9, 255)
        surface_SetMaterial(MAT_SMOKE)
        for j = 1, 2 do
            local seed = idx * 2 + j
            local q = (time / (1.8 + 1.0 * HS(seed * 1.3)) + HS(seed * 5.9)) % 1
            local sz = (7 + 8 * q) * s
            surface_SetDrawColor(190, 190, 196, 170 * sin(q * PI) * (0.65 + 0.35 * HS(seed)))
            surface_DrawTexturedRectRotated(x + w * (0.2 + 0.6 * HS(seed * 2.1)) + sin(q * 4 + seed) * 1.5 * s + q * 2.5 * s, y + 4 * s - q * 10 * s, sz, sz, (time * 25 + seed * 70) % 360)
        end
    end,
})

Reg({
    id = "sandstorm",
    name = "Sandstorm",
    category = "elements",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local gust = 0.5 + 0.5 * sin(time * 0.9)
        local er = 0.84 + 0.16 * sin(time * 5 + idx * 1.7) * gust
        local r, g, b = MX(col, 225, 190, 130, 0.25)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, r * er, g * er, b * er, 255)
        for j = 1, 3 do
            local seed = idx * 3 + j
            local q = (time * (0.8 + 0.6 * HS(seed * 2.2) + gust) + HS(seed * 6.1)) % 1
            RC(x + w * (1 - q), y + (HS(seed * 3.3) - 0.5) * 13 * s + sin(q * 6 + seed) * s, o, o, 230, 200, 140, 200 * sin(q * PI))
        end
    end,
})

Reg({
    id = "rain",
    name = "Rain",
    category = "elements",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local hr, hg, hb = MX(col, 255, 255, 255, 0.6)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y - o, hr, hg, hb, 120)
        TX(char, font, x, y, col.r * 0.92, col.g * 0.92, col.b * 0.95, 255)
        for j = 1, 2 do
            local seed = idx * 2 + j
            local q = (time * (1.6 + 0.6 * HS(seed)) + HS(seed * 4.4)) % 1
            local rx = x + w * HS(seed * 7.3) + q * 3 * s
            local ry = y - 9 * s + q * 18 * s
            LN(rx, ry, rx + 1.2 * s, ry + 3.5 * s, 170, 200, 255, 160)
        end
    end,
})

Reg({
    id = "overgrown",
    name = "Overgrown",
    category = "elements",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        local cyc = time % 3.6
        local grow = min(1, cyc / 2.2) * (total + 1)
        local fade = cyc > 3 and (1 - (cyc - 3) / 0.6) or 1
        local f = min(1, max(0, grow - idx))
        if f <= 0 then return end
        local by = y + 6.4 * s
        local y0 = by + sin(idx * 1.3) * 1.1 * s
        local y1 = by + sin((idx + 1) * 1.3) * 1.1 * s
        LN(x, y0, x + w * f, y0 + (y1 - y0) * f, 70, 175, 60, 255 * fade)
        if f >= 1 and char ~= " " and HS(idx * 3.7) < 0.7 then
            local L = min(1, (grow - idx - 1) * 2) * 2.6 * s
            if L >= 1 then
                local lx = x + w * (0.3 + 0.4 * HS(idx * 2.1))
                local ly = by + sin((idx + 0.5) * 1.3) * 1.1 * s
                local d = HS(idx * 5.5) < 0.5 and -1 or 1
                LN(lx, ly, lx + L, ly + d * L, 95, 205, 75, 255 * fade)
                LN(lx + o, ly, lx + L + o, ly + d * L, 95, 205, 75, 255 * fade)
            end
        end
    end,
})

Reg({
    id = "blackhole",
    name = "Black Hole",
    category = "cosmic",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local q = time % 2.7
        local k = 0
        if q < 0.9 then k = Smooth(q / 0.9) elseif q < 1.4 then k = 1 elseif q < 1.9 then k = 1 - Smooth((q - 1.4) / 0.5) end
        local c = (total - 1) * 0.5
        local d = c - idx
        local fr = c > 0 and abs(d) / c or 0
        local dx = d * w * 0.38 * k * k
        local dy = sin(time * 7 + idx) * 0.9 * s * k * fr
        local a = 1 - 0.6 * k * fr
        TX(char, font, x + dx + o, y + dy + o, 0, 0, 0, 150 * a)
        TX(char, font, x + dx, y + dy, col.r, col.g, col.b, 255 * a)
        if k > 0.05 and idx == floor(c + 0.5) then
            local cx = x + w * 0.5 + (c - idx) * w
            local rx, ry = (5 + 5 * k) * s, (1 + 1.6 * k) * s
            local rr, rg, rb = MX(col, 255, 225, 170, 0.6)
            local rot = time * 2.5
            for j = 0, 7 do
                local a0 = rot + j * PI / 4
                local a1 = a0 + PI / 4
                LN(cx + cos(a0) * rx, y + sin(a0) * ry, cx + cos(a1) * rx, y + sin(a1) * ry, rr, rg, rb, (140 + 100 * (0.5 + 0.5 * sin(a0))) * k)
            end
        end
    end,
})

Reg({
    id = "roulette",
    name = "Roulette",
    category = "casino",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local ep = floor(time / 5)
        local q = time % 5
        local win = floor(HS(ep * 2.17 + 0.3) * total)
        local u = win + 0.5
        if q < 3 then
            local k = 1 - q / 3
            local p = (1 - k * k * k) * (4 * total + win + 0.5)
            p = p % (2 * total)
            u = p > total and 2 * total - p or p
        end
        local r, g, b = 235, 235, 235
        if idx == 0 then r, g, b = 40, 185, 95 elseif idx % 2 == 1 then r, g, b = 230, 45, 55 end
        local won = q >= 3 and idx == win
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        if won then TX(char, V(font, "glow"), x, y, 255, 215, 90, 220) end
        TX(char, font, x, y, won and 255 or r, won and 225 or g, won and 120 or b, 255)
        if u >= idx and u < idx + 1 then
            local bs = max(2, floor(2 * s + 0.5))
            RC(x + (u - idx) * w - bs * 0.5, y + 6.6 * s, bs, bs, 255, 255, 255, 255)
        end
    end,
})

Reg({
    id = "cardflip",
    name = "Card Flip",
    category = "casino",
    isNew = true,
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        if char == " " then return end
        local q = (time - idx * 0.09) % 2.4
        local c = q < 0.6 and cos(q / 0.6 * 2 * PI) or 1
        local cw = max(1, (w - o) * abs(c))
        local top = y - 7.6 * s
        local h = 15.2 * s
        local cx = x + w * 0.5
        local x0 = cx - cw * 0.5
        if c < 0 then
            RC(x0, top + o, cw, h - 2 * o, 180, 30, 45, 255)
            RC(x0 + o, top, max(1, cw - 2 * o), h, 180, 30, 45, 255)
            if cw > 4 * o then RC(x0 + 2 * o, top + 2 * o, cw - 4 * o, h - 4 * o, 140, 18, 32, 255) end
            return
        end
        RC(x0, top + o, cw, h - 2 * o, 246, 244, 238, 255)
        RC(x0 + o, top, max(1, cw - 2 * o), h, 246, 244, 238, 255)
        if abs(c) > 0.85 then
            if idx % 2 == 0 then
                TX(char, font, x, y, 28, 28, 32, 255)
            else
                TX(char, font, x, y, 205, 30, 45, 255)
            end
        end
    end,
})

Reg({
    id = "cobweb",
    name = "Cobweb",
    category = "seasonal",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local r, g, b = MX(col, 150, 150, 150, 0.35)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, r, g, b, 255)
        local first, last = idx == 0, idx == total - 1 and total > 1
        if not first and not last then return end
        local cx = first and x or x + w
        local d = first and 1 or -1
        local cy = y - 8.6 * s
        local L = 9 * s
        local sw = sin(time * 1.3 + idx) * 0.4 * s
        LN(cx, cy, cx + d * L, cy, 225, 225, 230, 150)
        LN(cx, cy, cx + d * L * 0.71, cy + L * 0.71 + sw, 225, 225, 230, 150)
        LN(cx, cy, cx, cy + L, 225, 225, 230, 150)
        LN(cx + d * L * 0.5, cy, cx + d * L * 0.36, cy + L * 0.36 + sw, 225, 225, 230, 130)
        LN(cx + d * L * 0.36, cy + L * 0.36 + sw, cx, cy + L * 0.5, 225, 225, 230, 130)
        LN(cx + d * L * 0.85, cy, cx + d * L * 0.6, cy + L * 0.6 + sw, 225, 225, 230, 110)
        LN(cx + d * L * 0.6, cy + L * 0.6 + sw, cx, cy + L * 0.85, 225, 225, 230, 110)
    end,
})

local BULBS = {{255, 70, 70}, {80, 220, 110}, {255, 200, 60}, {80, 160, 255}, {220, 110, 255}}

Reg({
    id = "fairylights",
    name = "Fairy Lights",
    category = "seasonal",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local wy = y - 8.3 * s
        local mx = x + w * 0.5
        local sag = 1.6 * s
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        LN(x, wy, mx, wy + sag, 90, 100, 90, 255)
        LN(mx, wy + sag, x + w, wy, 90, 100, 90, 255)
        local bc = BULBS[1 + idx % 5]
        local tw = 0.4 + 0.6 * max(0, sin(time * 2.4 - idx * 0.9))
        local bs = max(2, floor(2 * s + 0.5))
        RC(mx - bs, wy + sag - o, bs * 2, bs * 2 + o, bc[1], bc[2], bc[3], 70 * tw)
        RC(mx - bs * 0.5, wy + sag, bs, bs + o, min(255, bc[1] + 40 * tw), min(255, bc[2] + 40 * tw), min(255, bc[3] + 40 * tw), 140 + 115 * tw)
    end,
})

Reg({
    id = "snowfall",
    name = "Snowfall",
    category = "seasonal",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        local tall = char:find("[%u%dbdfhklt]") ~= nil
        if tall or char:find("[acemnorsuvwxz]") ~= nil then
            local cyc = time % 9
            local cap = min(1, cyc / 6) * (cyc > 8.3 and (9 - cyc) / 0.7 or 1)
            local cw = w * 0.72 * cap
            if cw >= 1 then
                local ch = max(1, floor(1.4 * s + 0.5))
                RC(x + (w - cw) * 0.5, y + (tall and -5.8 or -2.9) * s - ch, cw, ch, 245, 250, 255, 245)
            end
        end
        for j = 1, 2 do
            local seed = idx * 2 + j
            local q = (time * (0.25 + 0.15 * HS(seed)) + HS(seed * 3.7)) % 1
            RC(x + w * HS(seed * 9.1) + sin(q * 8 + seed) * 1.5 * s, y - 9 * s + q * 18 * s, o, o, 240, 245, 255, 220 * sin(q * PI))
        end
    end,
})

Reg({
    id = "stitched",
    name = "Stitched",
    category = "seasonal",
    isNew = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        local q = time % 1
        local jolt = q < 0.14 and idx == floor(HS(floor(time) * 1.3) * total)
        local jx = jolt and sin(time * 90) * 1.2 * s or 0
        local r, g, b = MX(col, 120, 170, 110, 0.3)
        TX(char, font, x + jx + o, y + o, 0, 0, 0, 150)
        if jolt then TX(char, V(font, "glow"), x + jx, y, 140, 255, 140, 200) end
        TX(char, font, x + jx, y, r, g, b, 255)
        if char == " " or w < 6 * s or HS(idx * 4.3) >= 0.4 then return end
        local sy = y + 1.5 * s + (HS(idx * 2.2) - 0.5) * 2 * s
        local x0, x1 = x + w * 0.15 + jx, x + w * 0.85 + jx
        local tilt = (HS(idx * 6.6) - 0.5) * 1.5 * s
        LN(x0, sy, x1, sy + tilt, 30, 30, 34, 220)
        for k = 1, 2 do
            local f = k / 3
            local tx = x0 + (x1 - x0) * f
            local ty = sy + tilt * f
            LN(tx, ty - 1.1 * s, tx, ty + 1.1 * s, 30, 30, 34, 220)
        end
    end,
})

Reg({
    id = "rosegold",
    name = "Rose Gold",
    category = "luxury",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local sweep = (time * 0.35 * (total + 6)) % (total + 4) - 2
        local k = Bump(idx - sweep, 1.5)
        TX(char, font, x + o, y + 2 * o, 40, 14, 18, 170)
        TX(char, font, x, y + o, 150, 78, 78, 255)
        TX(char, font, x, y - o, 255, 228, 216, 230)
        TX(char, font, x, y, 232 + 23 * k, 162 + 70 * k, 150 + 70 * k, 255)
        if k > 0.05 then TX(char, V(font, "glow"), x, y, 255, 222, 208, 130 * k) end
    end,
})

Reg({
    id = "diamond",
    name = "Diamond",
    category = "luxury",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local tw = sin(time * (1.3 + HS(idx * 2.7)) + idx * 1.9 + HS(idx * 5.3) * 6)
        local gl = tw > 0.94 and (tw - 0.94) / 0.06 or 0
        local hr, hg, hb = HSV(time * 60 + idx * 40, 0.35, 1)
        TX(char, font, x + o, y + o, 10, 20, 40, 160)
        TX(char, V(font, "glow"), x, y, 190, 225, 255, 70 + 90 * gl)
        TX(char, font, x, y, 228 + (hr - 228) * 0.3, 240 + (hg - 240) * 0.3, 255 + (hb - 255) * 0.3, 255)
        if gl > 0 and char ~= " " then
            local cx, cy = x + CW(fi, font, char) * 0.7, y - 5 * s
            local L = (1.5 + 2 * gl) * s
            LN(cx - L, cy, cx + L, cy, 255, 255, 255, 255 * gl)
            LN(cx, cy - L, cx, cy + L, 255, 255, 255, 255 * gl)
        end
    end,
})

Reg({
    id = "prism",
    name = "Prism",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local r = 0.65 * fi.s
        local a = time * 2 + idx * 0.4
        TX(char, font, x + cos(a) * r, y + sin(a) * r, 255, 60, 90, 120)
        TX(char, font, x + cos(a + 2.094) * r, y + sin(a + 2.094) * r, 60, 255, 140, 120)
        TX(char, font, x + cos(a + 4.189) * r, y + sin(a + 4.189) * r, 70, 120, 255, 120)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "tube",
    name = "Tube",
    category = "glow",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local r, g, b = col.r, col.g, col.b
        local f = 0.85 + 0.15 * sin(time * 9 + idx * 1.3)
        TX(char, V(font, "glow2"), x, y, r, g, b, 110 * f)
        TX(char, V(font, "glow"), x, y, r, g, b, 120 * f)
        TX(char, font, x - o, y, r, g, b, 255)
        TX(char, font, x + o, y, r, g, b, 255)
        TX(char, font, x, y - o, r, g, b, 255)
        TX(char, font, x, y + o, r, g, b, 255)
        TX(char, font, x, y, r * 0.12, g * 0.12, b * 0.12, 255)
    end,
})

Reg({
    id = "hop",
    name = "Hop",
    category = "motion",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local c = (time - idx * 0.07) % 2.1
        local h = 0
        if c < 1.44 then
            local p = c / 1.44
            h = abs(sin(p * PI * 2.5)) * (1 - p) * 6 * s
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y - h, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "sway",
    name = "Sway",
    category = "motion",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local reach = total > 1 and idx / (total - 1) or 0
        local dx = sin(time * 2.2) * 2.2 * fi.s * reach
        local dy = (1 - cos(time * 4.4)) * 0.4 * fi.s * reach
        TX(char, font, x + dx + fi.o, y + dy + fi.o, 0, 0, 0, 150)
        TX(char, font, x + dx, y + dy, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "molten",
    name = "Molten",
    category = "elements",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local heat = 0.5 + 0.5 * sin(time * 1.7 + idx * 0.9 + sin(time * 0.6 + idx) * 2)
        TX(char, V(font, "glow2"), x, y, 255, 90, 20, 70 + 90 * heat)
        TX(char, font, x + o, y + o, 0, 0, 0, 170)
        TX(char, font, x, y, 150 + 105 * heat, 52 + 130 * heat * heat, 20 + 60 * heat * heat * heat, 255)
    end,
})

Reg({
    id = "toxic",
    name = "Toxic",
    category = "elements",
    fixedPalette = true,
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local p = 0.5 + 0.5 * sin(time * 3 + idx * 0.7)
        TX(char, V(font, "glow2"), x, y, 120, 255, 60, 60 + 50 * p)
        TX(char, font, x + o, y + o, 0, 0, 0, 160)
        TX(char, font, x, y, 150 + 60 * p, 255, 70, 255)
        if char == " " or HS(idx * 5.1) >= 0.6 then return end
        local q = (time * 0.6 + HS(idx * 2.3)) % 1
        local bx = x + CW(fi, font, char) * (0.2 + 0.6 * HS(idx * 3.7)) + sin(q * 10 + idx) * s
        local bs = max(1, floor((1 + q * 1.5) * s + 0.5))
        RC(bx, y - 4 * s - q * 8 * s, bs, bs, 170, 255, 120, 220 * (1 - q))
    end,
})

Reg({
    id = "constellation",
    name = "Constellation",
    category = "cosmic",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        local w = CW(fi, font, char)
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        if char == " " then return end
        local sx, sy = x + w * 0.5, y - 8 * s + HS(idx * 2.1) * 2.5 * s
        local tw = 0.5 + 0.5 * sin(time * 2 + idx * 1.7)
        if idx < total - 1 then
            LN(sx, sy, x + w * 1.5, y - 8 * s + HS((idx + 1) * 2.1) * 2.5 * s, 190, 210, 255, 55)
        end
        RC(sx - o * 0.5, sy - o * 0.5, o, o, 230, 240, 255, 150 + 105 * tw)
        if tw > 0.9 then
            RC(sx - o * 1.5, sy, 3 * o, 1, 230, 240, 255, 130)
            RC(sx, sy - o * 1.5, 1, 3 * o, 230, 240, 255, 130)
        end
    end,
})

Reg({
    id = "binary",
    name = "Binary",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local o = fi.o
        local p = (time % 2.6) / 1.2
        if char == " " or p >= 1 or idx / total <= p then
            TX(char, font, x + o, y + o, 0, 0, 0, 150)
            TX(char, font, x, y, col.r, col.g, col.b, 255)
            return
        end
        local mono = V(font, "mono")
        local c = HS(idx + floor(time * 12)) > 0.5 and "1" or "0"
        local dx = (CW(fi, font, char) - CW(FI(mono), mono, c)) * 0.5
        TX(c, mono, x + dx + o, y + o, 0, 0, 0, 150)
        TX(c, mono, x + dx, y, 90, 255, 140, 255)
    end,
})

Reg({
    id = "equalizer",
    name = "Equalizer",
    category = "digital",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        if char ~= " " then
            local w = CW(fi, font, char)
            local bh = max(1, floor((0.25 + 0.75 * abs(sin(time * 6 + idx * 1.3 + sin(time * 2.1 + idx) * 1.5))) * 3.5 * s + 0.5))
            RC(x + w * 0.15, y + 9.5 * s - bh, max(1, floor(w * 0.7)), bh, col.r, col.g, col.b, 190)
        end
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
    end,
})

Reg({
    id = "bats",
    name = "Bats",
    category = "seasonal",
    drawChar = function(char, idx, total, font, x, y, col, time)
        local fi = FI(font)
        local s, o = fi.s, fi.o
        TX(char, font, x + o, y + o, 0, 0, 0, 150)
        TX(char, font, x, y, col.r, col.g, col.b, 255)
        if char == " " or (HS(idx * 7.3) > 0.35 and idx ~= floor(total * 0.5)) then return end
        local q = (time * 0.45 + HS(idx * 3.1)) % 1
        local a = 235 * sin(q * PI)
        if a < 10 then return end
        local bx = x + CW(fi, font, char) * 0.5 + sin(q * PI * 2 + idx) * 6 * s
        local by = y - 8 * s - q * 6 * s + sin(q * PI * 6) * 1.5 * s
        local flap = sin(time * 18 + idx * 3) * 1.6 * s
        local flap2 = flap * 0.5
        RC(bx - o, by - o * 0.5, o * 2 + 1, o * 2 + 1, 120, 95, 150, a)
        for side = -1, 1, 2 do
            local ex = side > 0 and bx + o or bx - o
            LN(ex, by, ex + side * 3.5 * s, by - flap, 140, 112, 170, a)
            LN(ex + side * 3.5 * s, by - flap, ex + side * 6 * s, by - flap2 + 1.2 * s, 140, 112, 170, a)
            LN(ex, by + o, ex + side * 3.5 * s, by - flap + o, 140, 112, 170, a * 0.8)
            LN(ex + side * 3.5 * s, by - flap + o, ex + side * 6 * s, by - flap2 + 1.2 * s + o, 140, 112, 170, a * 0.8)
        end
    end,
})

local RETIRED = {
    pulse = "neon",
    radioactive = "neon",
    ledticker = "neon",
    chromatic = "crt",
    hologram = "crt",
    vaporwave = "crt",
    static = "glitch",
    matrix = "sparkle",
    bounce = "wave",
    rainbow_outline = "toon",
    wanted = "toon",
    lava = "fire",
    ember = "fire",
    slime = "drip",
    crystal = "shimmer",
    foil = "shimmer",
    bubble = "aurora",
    scribble = "shake",
    phase = "velocity",
    echo = "velocity",
    fog = "haunted",
}
local function Tinted(id, r, g, b)
    local c = Color(r, g, b)
    local draw = MVPPlus.AnimationsByID[id].drawChar
    return function(char, idx, total, font, x, y, col, time)
        draw(char, idx, total, font, x, y, c, time)
    end
end

local HOLO = Color(120, 220, 255)
local WHITE = Color(255, 255, 255)

local PALETTE_ALIAS = {
    radioactive = Tinted("neon", 130, 255, 60),
    ledticker = Tinted("neon", 255, 140, 40),
    lava = Tinted("fire", 255, 80, 20),
    ember = Tinted("fire", 255, 150, 60),
    slime = Tinted("drip", 80, 220, 60),
    static = Tinted("glitch", 220, 220, 220),
    wanted = Tinted("toon", 210, 170, 110),
    hologram = function(char, idx, total, font, x, y, col, time)
        CRTDraw(char, idx, font, x, y, HOLO, time, 255, 100, 180, 100, 255, 220)
    end,
    vaporwave = function(char, idx, total, font, x, y, col, time)
        CRTDraw(char, idx, font, x, y, WHITE, time, 255, 110, 200, 110, 230, 255)
    end,
    rainbow_outline = function(char, idx, total, font, x, y, col, time)
        local o = FI(font).o
        local r, g, b = HSV(time * 80 + idx * 30, 1, 1)
        TX(char, font, x - o, y, r, g, b, 255)
        TX(char, font, x + o, y, r, g, b, 255)
        TX(char, font, x, y - o, r, g, b, 255)
        TX(char, font, x, y + o, r, g, b, 255)
        TX(char, font, x, y, 255, 255, 255, 255)
    end,
    bubble = function(char, idx, total, font, x, y, col, time)
        AuroraDraw(char, font, x, y, time * 40 + idx * 25, 0.45)
    end,
}

for old, new in pairs(RETIRED) do
    local src = MVPPlus.AnimationsByID[new]
    local fn = PALETTE_ALIAS[old]
    if fn then
        MVPPlus.AnimationsByID[old] = {id = src.id, name = src.name, category = src.category, fixedPalette = true, drawChar = fn}
    else
        MVPPlus.AnimationsByID[old] = src
    end
end

local NEW_EFFECTS = {rosegold = true, diamond = true, prism = true, tube = true, hop = true, sway = true, molten = true, toxic = true, constellation = true, binary = true, equalizer = true, bats = true}
for _, a in ipairs(MVPPlus.Animations) do
    a.isNew = NEW_EFFECTS[a.id] or nil
end

local layoutCache = {}
local layoutCount = 0
local charWidthCache = {}

local function GetLayout(text, font)
    local fontLayouts = layoutCache[font]
    if not fontLayouts then
        fontLayouts = {}
        layoutCache[font] = fontLayouts
    end
    local layout = fontLayouts[text]
    if layout then return layout end
    if layoutCount >= 512 then
        layoutCache = {}
        layoutCount = 0
        fontLayouts = {}
        layoutCache[font] = fontLayouts
    end
    surface_SetFont(font)
    local fh = FH[font]
    if not fh then
        local _, h = surface_GetTextSize("|")
        fh = h or 0
        FH[font] = fh
    end
    local widthCache = charWidthCache[font]
    if not widthCache then
        widthCache = {}
        charWidthCache[font] = widthCache
    end
    local charPattern = (utf8 and utf8.charpattern) or "[\0-\127\194-\244][\128-\191]*"
    local chars = {}
    local offs = {}
    local totalW = 0
    for char in string.gmatch(text, charPattern) do
        local n = #chars + 1
        chars[n] = char
        local w = widthCache[char]
        if not w then
            w = surface_GetTextSize(char)
            widthCache[char] = w
        end
        offs[n] = totalW
        totalW = totalW + w
    end
    layout = {chars = chars, offs = offs, total = #chars, totalW = totalW, fh = fh}
    fontLayouts[text] = layout
    layoutCount = layoutCount + 1
    return layout
end

function MVPPlus.ResolveFace(animation, face)
    local alias = MVPPlus.FontEffectAlias[animation or ""]
    if alias then
        if not face or face == "default" then face = alias end
        animation = "none"
    end
    return animation, face
end

function MVPPlus.FaceWidth(text, font, face)
    if not text or text == "" then return nil end
    local F = GetFace(face)
    if not F or F.sys then return nil end
    return FaceLayout(F, font, GetLayout(text, font)).w
end

function MVPPlus.DrawText(text, x, y, colorMode, animation, color1, color2, ax, ay, font, face, maxW, fill)
    if not text or text == "" then return end
    font = font or "MVPPlus.SBFont"
    animation, face = MVPPlus.ResolveFace(animation, face)

    local cmData = MVPPlus.ColorModesByID[colorMode] or MVPPlus.ColorModesByID["solid"]
    local animData = MVPPlus.AnimationsByID[animation] or MVPPlus.AnimationsByID["none"]
    if not cmData or not animData then return end
    local time = UnPredictedCurTime()

    local layout = GetLayout(text, font)
    local total = layout.total
    local chars = layout.chars
    local offs = layout.offs
    local width = layout.totalW

    local F = GetFace(face)
    local fit, step = 1, 1
    if F and not F.sys then
        local fl = FaceLayout(F, font, layout)
        local nat, last = fl.w, fl.last
        local limit = maxW or width
        if nat > limit and nat > last then
            local track = math.max(F.tmin, (limit - last) / (nat - last))
            fit = math.min(1, limit / (track * (nat - last) + last))
            step = track * fit
        elseif fill and nat > 0 then
            fit = math.min(limit / nat, fl.hr, 1.1)
            step = fit
        end
        offs, width = fl.offs, (nat - last) * step + last * fit
    end

    local startX = x
    if ax == 1 then
        startX = x - width / 2
    elseif ax == 2 then
        startX = x - width
    end

    local cy = y
    if ay == 0 then
        cy = y + layout.fh / 2
    elseif ay == 2 then
        cy = y - layout.fh / 2
    end

    local getColor = cmData.getColor
    local drawChar = animData.drawChar
    CUR_FACE = F
    CUR_FIT = fit
    for i = 1, total do
        drawChar(chars[i], i - 1, total, font, startX + offs[i] * step, cy, getColor(i - 1, total, color1, color2, time), time)
    end
    CUR_FACE = nil
end

MVPPlus.RenderScoreboard = MVPPlus.DrawText

function MVPPlus.GetAnimation(id)
    return MVPPlus.AnimationsByID[id] or MVPPlus.AnimationsByID["none"]
end

function MVPPlus.GetColorMode(id)
    return MVPPlus.ColorModesByID[id] or MVPPlus.ColorModesByID["solid"]
end

hook.Add("OnScreenSizeChanged", "MVPPlus.SBFont", function()
    local px = SBSize()
    if px == SB_PX then return end
    SB_PX = px
    Family("MVPPlus.SBFont", px)
    Wipe(FH)
    Wipe(FINFO)
    layoutCache, layoutCount, charWidthCache = {}, 0, {}
end)

net.Receive("MVPPlus.SyncData", function()
    local sid64 = net.ReadString()
    local sbColorMode = net.ReadString()
    local sbEffect = net.ReadString()
    local sb1r = net.ReadUInt(8)
    local sb1g = net.ReadUInt(8)
    local sb1b = net.ReadUInt(8)
    local sb2r = net.ReadUInt(8)
    local sb2g = net.ReadUInt(8)
    local sb2b = net.ReadUInt(8)
    local chatColorMode = net.ReadString()
    local chatEffect = net.ReadString()
    local ch1r = net.ReadUInt(8)
    local ch1g = net.ReadUInt(8)
    local ch1b = net.ReadUInt(8)
    local ch2r = net.ReadUInt(8)
    local ch2g = net.ReadUInt(8)
    local ch2b = net.ReadUInt(8)
    local firstSub = net.ReadUInt(32)
    local rankEmoji = net.ReadString()
    local sbFont = net.ReadString()
    local chatFont = net.ReadString()
    MVPPlus.WarmFace(sbFont ~= "" and sbFont or MVPPlus.FontEffectAlias[sbEffect])
    MVPPlus.WarmFace(chatFont ~= "" and chatFont or MVPPlus.FontEffectAlias[chatEffect])

    MVPPlus.PlayerData[sid64] = {
        scoreboardColorMode = sbColorMode ~= "" and sbColorMode or "solid",
        scoreboardEffect = sbEffect ~= "" and sbEffect or "none",
        scoreboardColor1 = Color(sb1r, sb1g, sb1b),
        scoreboardColor2 = Color(sb2r, sb2g, sb2b),
        chatColorMode = chatColorMode ~= "" and chatColorMode or "solid",
        chatEffect = chatEffect ~= "" and chatEffect or "none",
        chatColor1 = Color(ch1r, ch1g, ch1b),
        chatColor2 = Color(ch2r, ch2g, ch2b),
        firstSub = firstSub > 0 and firstSub or nil,
        rankEmoji = rankEmoji ~= "" and rankEmoji or nil,
        scoreboardFont = sbFont ~= "" and sbFont ~= "default" and sbFont or nil,
        chatFont = chatFont ~= "" and chatFont ~= "default" and chatFont or nil,
    }
end)

net.Receive("MVPPlus.WipeData", function()
    local sid64 = net.ReadString()
    if MVPPlus and MVPPlus.PlayerData then
        MVPPlus.PlayerData[sid64] = nil
    end
end)

MVPPlus.EffectsVersion = 2026101508

