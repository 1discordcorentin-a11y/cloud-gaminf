-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/shared/sh_crystals.lua
BRICKS_SERVER.UNBOXING.Crystals = BRICKS_SERVER.UNBOXING.Crystals or {}
local Crystals = BRICKS_SERVER.UNBOXING.Crystals
BRS_CRYSTALS = Crystals

Crystals.Chance = 0.25
Crystals.Cases = {
    [7501] = true,
    [7503] = true
}
Crystals.MinRarity = "Glitched"
Crystals.DisenchantCost = 500
Crystals.Prefix = "CRYSTAL_"
Crystals.NWKey = "BRS_Crystal"
Crystals.Icon = "mty_gem"
Crystals.ArtPrefix = "mty_crystal_"
Crystals.ArtVersions = {
    cluster = 2
}
Crystals.Model = "models/props_lab/clipboard.mdl"
Crystals.Accent = Color(178, 102, 255)

Crystals.RarityRank = {
    Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Glitched = 6, Mythical = 7,
    Candy = 8, Festive = 9, Summer = 10, Spooky = 11, Anniversary = 12, Ethereal = 13, Royal = 14
}

function Crystals.Types()
    return ABT and ABT.Config and ABT.Config.Types or {}
end

function Crystals.GetType(key)
    if not isstring(key) or key == "" then return nil end
    local t = Crystals.Types()[key]
    if t and t.enabled then return t end
    return nil
end

function Crystals.GlobalKey(key)
    return Crystals.Prefix .. key
end

function Crystals.IsCrystalKey(globalKey)
    return isstring(globalKey) and string.sub(globalKey, 1, #Crystals.Prefix) == Crystals.Prefix
end

function Crystals.TypeFromGlobalKey(globalKey)
    if not Crystals.IsCrystalKey(globalKey) then return nil end
    local key = string.sub(globalKey, #Crystals.Prefix + 1)
    if Crystals.GetType(key) then return key end
    return nil
end

function Crystals.GetPrefix(key)
    local t = Crystals.GetType(key)
    return t and t.prefix or ""
end

function Crystals.GetName(key)
    local t = Crystals.GetType(key)
    return t and t.crystal or "Crystal"
end

function Crystals.GetRarity(key)
    local t = Crystals.GetType(key)
    return t and t.rarity or "Common"
end

function Crystals.GetRarityInfo(key)
    return BRICKS_SERVER.Func.GetRarityInfo(Crystals.GetRarity(key))
end

function Crystals.GetColor(key)
    local t = Crystals.GetType(key)
    local col = t and t.color or Crystals.Accent
    return Color(col.r, col.g, col.b)
end

function Crystals.GetTint(key)
    local t = Crystals.GetType(key)
    return t and t.color or Crystals.Accent
end

function Crystals.GetRarityColor(key)
    local info = Crystals.GetRarityInfo(key)
    local col = info and BRICKS_SERVER.Func.GetRarityColor(info)
    if not col then return Color(Crystals.Accent.r, Crystals.Accent.g, Crystals.Accent.b) end
    return Color(math.min(col.r, 255), math.min(col.g, 255), math.min(col.b, 255))
end

function Crystals.IsEligibleRarity(rarity)
    return (Crystals.RarityRank[rarity or ""] or 0) >= (Crystals.RarityRank[Crystals.MinRarity] or 0)
end

function Crystals.IsWeaponKey(globalKey, configItemTable)
    if not isstring(globalKey) or string.sub(globalKey, 1, 3) ~= "BC_" then return false end
    configItemTable = configItemTable or BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
    return configItemTable ~= nil and configItemTable.Type == "BoosterCard"
end

function Crystals.FromInstance(instData)
    if not istable(instData) then return nil end
    local key = instData.Crystal
    if Crystals.GetType(key) then return key end
    return nil
end

function Crystals.DisplayName(baseName, key)
    local prefix = Crystals.GetPrefix(key)
    if prefix == "" then return baseName end
    return prefix .. " " .. baseName
end

function Crystals.MatchesGemSearch(key, text)
    local name = string.lower(Crystals.GetName(key))
    local alias = text:gsub("%f[%a]gems?%f[%A]", "crystal"):gsub("%f[%a]crystals%f[%A]", "crystal")
    return string.find(name, alias, 1, true) ~= nil
end

function Crystals.WeaponSearchSuffix(key, text)
    if text == "" then return end
    local prefix = string.lower(Crystals.GetPrefix(key))
    if prefix == "" then return end
    if string.find(prefix, text, 1, true) then return "" end
    if string.sub(text, 1, #prefix + 1) == prefix .. " " then
        return string.Trim(string.sub(text, #prefix + 2))
    end
end

function Crystals.OrderedTypes()
    local list = {}
    for key, t in pairs(Crystals.Types()) do
        if t.enabled then list[#list + 1] = key end
    end
    table.sort(list, function(a, b)
        local ra, rb = Crystals.RarityRank[Crystals.GetRarity(a)] or 0, Crystals.RarityRank[Crystals.GetRarity(b)] or 0
        if ra ~= rb then return ra < rb end
        return a < b
    end)
    return list
end

local itemConfigs = {}
function Crystals.GetItemConfig(key)
    local t = Crystals.GetType(key)
    if not t then return nil end

    if not itemConfigs[key] then
        itemConfigs[key] = {
            Name = t.crystal,
            Rarity = t.rarity,
            Type = "Crystal",
            Model = Crystals.Model,
            ReqInfo = { key },
            Description = t.description,
            CrystalType = key
        }
    end

    return itemConfigs[key]
end

if CLIENT then
    local holders = {}

    local function Holder(id)
        local h = holders[id]
        if not h then
            h = { IsValid = function() return true end, NextTry = 0, Attempts = 0 }
            holders[id] = h
        end
        local mat = h.Icon
        if type(mat) == "IMaterial" and not mat:IsError() then return mat end
        if mat ~= "Loading" and h.Attempts < 6 and h.NextTry <= CurTime() and XeninUI and XeninUI.DownloadIcon then
            h.Attempts = h.Attempts + 1
            h.NextTry = CurTime() + math.min(5 * h.Attempts * h.Attempts, 120)
            XeninUI:DownloadIcon(h, id)
        end
        return nil
    end

    function Crystals.GetIconMat()
        return Holder(Crystals.Icon)
    end

    function Crystals.GetArt(key)
        if not Crystals.GetType(key) then return nil end
        local ver = Crystals.ArtVersions[key]
        return Holder(Crystals.ArtPrefix .. key .. (ver and ("_v" .. ver) or ""))
    end

    function Crystals.GetForKey(globalKey, override)
        return Crystals.FromInstance(BRICKS_SERVER.UNBOXING.Func.ResolveItemInstanceData(globalKey, override))
    end

    function Crystals.DrawGem(x, y, size, col, alpha)
        local mat = Crystals.GetIconMat()
        if not mat then return false end
        surface.SetMaterial(mat)
        surface.SetDrawColor(col.r, col.g, col.b, alpha or 255)
        surface.DrawTexturedRect(x, y, size, size)
        return true
    end

    function Crystals.DrawArt(key, x, y, size, alpha, tint)
        local mat = Crystals.GetArt(key)
        if not mat then
            return Crystals.DrawGem(x, y, size, tint or Crystals.GetColor(key), alpha or 255)
        end
        surface.SetMaterial(mat)
        if tint then
            surface.SetDrawColor(tint.r, tint.g, tint.b, alpha or 255)
        else
            surface.SetDrawColor(255, 255, 255, alpha or 255)
        end
        surface.DrawTexturedRect(x, y, size, size)
        return true
    end

    local cropU0, cropV0, cropU1, cropV1 = 0.25, 0.05, 0.75, 0.95
    Crystals.ArtAspect = (cropU1 - cropU0) / (cropV1 - cropV0)

    function Crystals.DrawArtCropped(key, x, y, w, h, alpha)
        local mat = Crystals.GetArt(key)
        if not mat then
            return Crystals.DrawGem(x + w * 0.5 - h * 0.5, y, h, Crystals.GetTint(key), alpha or 255)
        end
        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, alpha or 255)
        surface.DrawTexturedRectUV(x, y, w, h, cropU0, cropV0, cropU1, cropV1)
        return true
    end

    function Crystals.MarkWidth(h)
        return math.ceil(h * Crystals.ArtAspect)
    end

    function Crystals.DrawMark(x, y, h, alpha)
        local w = Crystals.MarkWidth(h)
        local mat = Crystals.GetArt("cluster")
        if not mat then
            return Crystals.DrawGem(x, y + (h - w) * 0.5, w, Crystals.Accent, alpha or 255)
        end
        surface.SetMaterial(mat)
        surface.SetDrawColor(Crystals.Accent.r, Crystals.Accent.g, Crystals.Accent.b, alpha or 255)
        surface.DrawTexturedRectUV(x, y, w, h, cropU0, cropV0, cropU1, cropV1)
        return true
    end

    local shortNames = {}
    function Crystals.GetShortName(key)
        if not key then return "" end
        local name = shortNames[key]
        if not name then
            name = string.gsub(Crystals.GetName(key), "%s*Crystal$", "")
            shortNames[key] = name
        end
        return name
    end

    function Crystals.DrawPrefixedName(name, key, font, x, y, col, alignX, alignY)
        local prefix = Crystals.GetPrefix(key)
        if prefix == "" then
            draw.SimpleText(name, font, x, y, col, alignX, alignY)
            return
        end

        surface.SetFont(font)
        local pw = surface.GetTextSize(prefix .. " ")
        local nw = surface.GetTextSize(name)
        local total = pw + nw

        local startX = x
        if alignX == TEXT_ALIGN_CENTER then
            startX = x - total / 2
        elseif alignX == TEXT_ALIGN_RIGHT then
            startX = x - total
        end

        local pcol = Crystals.GetColor(key)
        pcol.a = col.a or 255
        draw.SimpleText(prefix .. " ", font, startX, y, pcol, TEXT_ALIGN_LEFT, alignY)
        draw.SimpleText(name, font, startX + pw, y, col, TEXT_ALIGN_LEFT, alignY)
    end

    local chipBg = Color(0, 0, 0, 120)
    local chipText = Color(255, 255, 255, 255)
    local gradBottom = Material("vgui/gradient_up")
    local CHIP_RADIUS, ARC_STEPS = 6, 6
    local function NewBand(n)
        local t = {}
        for i = 1, n do t[i] = {x = 0, y = 0, u = 0, v = 0} end
        return t
    end
    local fullBand, cornerBand = NewBand(4 + ARC_STEPS * 2), NewBand(2 + ARC_STEPS * 2)

    local function DrawBottomBand(x, y, w, h, top)
        local r = CHIP_RADIUS
        local bottom = y + h
        local cy = bottom - r
        local span = bottom - top
        local inCorner = top > cy
        local poly = inCorner and cornerBand or fullBand
        local a0 = inCorner and math.asin(math.min((top - cy) / r, 1)) or 0
        local n = 0
        local function add(px, py)
            n = n + 1
            local v = poly[n]
            v.x, v.y, v.u, v.v = px, py, (px - x) / w, (py - top) / span
        end
        if not inCorner then
            add(x, top)
            add(x + w, top)
        end
        for i = 0, ARC_STEPS do
            local a = a0 + (math.pi * 0.5 - a0) * i / ARC_STEPS
            add(x + w - r + r * math.cos(a), cy + r * math.sin(a))
        end
        for i = ARC_STEPS, 0, -1 do
            local a = a0 + (math.pi * 0.5 - a0) * i / ARC_STEPS
            add(x + r - r * math.cos(a), cy + r * math.sin(a))
        end
        surface.DrawPoly(poly)
    end

    function Crystals.DrawChip(cx, cy, key, font, alphaMul)
        alphaMul = alphaMul or 1
        local name = Crystals.GetName(key)
        local rarity = Crystals.GetRarity(key)
        local rar = Crystals.GetRarityColor(key)

        surface.SetFont(font)
        local nw, nh = surface.GetTextSize(name)
        local rw = surface.GetTextSize(rarity)
        local padY = math.Round(nh * 0.35)
        local h = nh + padY * 2
        local art = h - 4
        local gap = math.Round(nh * 0.45)
        local w = gap + art + gap + nw + gap * 1.5 + rw + gap
        local x, y = math.Round(cx - w / 2), math.Round(cy - h / 2)

        chipBg.a = 120 * alphaMul
        draw.RoundedBox(CHIP_RADIUS, x, y, w, h, chipBg)
        surface.SetMaterial(gradBottom)
        surface.SetDrawColor(rar.r, rar.g, rar.b, 25 * alphaMul)
        DrawBottomBand(x, y, w, h, y + math.floor(h * 0.4))
        draw.NoTexture()
        surface.SetDrawColor(rar.r, rar.g, rar.b, 255 * alphaMul)
        DrawBottomBand(x, y, w, h, y + h - 3)
        Crystals.DrawArt(key, x + gap, y + 2, art, 255 * alphaMul)
        chipText.a = 255 * alphaMul
        draw.SimpleText(name, font, x + gap + art + gap, cy, chipText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        rar.a = 255 * alphaMul
        draw.SimpleText(rarity, font, x + w - gap, cy, rar, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        return w, h
    end

    local ellipse, ellipseCos, ellipseSin = {}, {}, {}
    for i = 1, 32 do
        local a = (i - 1) / 32 * math.pi * 2
        ellipse[i] = { x = 0, y = 0 }
        ellipseCos[i], ellipseSin[i] = math.cos(a), math.sin(a)
    end

    local shadowCol = Color(0, 0, 0, 70)
    local function drawShadow(cx, cy, rx, ry)
        for i = 1, 32 do
            local v = ellipse[i]
            v.x = cx + ellipseCos[i] * rx
            v.y = cy + ellipseSin[i] * ry
        end
        draw.NoTexture()
        surface.SetDrawColor(shadowCol.r, shadowCol.g, shadowCol.b, shadowCol.a)
        surface.DrawPoly(ellipse)
    end

    local quad = {
        { x = 0, y = 0, u = 0, v = 0 },
        { x = 0, y = 0, u = 1, v = 0 },
        { x = 0, y = 0, u = 1, v = 1 },
        { x = 0, y = 0, u = 0, v = 1 }
    }

    function Crystals.PaintItem(panel, key, w, h)
        local size = math.floor(math.min(w, h) * 0.7)
        size = size - size % 2
        local cx = math.floor(w * 0.5)
        local top = math.floor(h * 0.5 - size * 0.55)
        local tipY = top + size * 0.941

        drawShadow(cx, tipY, size * 0.26, size * 0.055)

        local mat = Crystals.GetArt(key)
        if not mat then
            Crystals.DrawArt(key, cx - size * 0.5, top, size, 255)
            return
        end

        local target = 0
        local disp = panel:GetParent()
        if IsValid(disp) and disp:IsHovered() then
            local sx = panel:LocalToScreen(0, 0)
            target = math.Clamp((gui.MouseX() - sx) / w * 2 - 1, -1, 1) * 7
        end
        local lean = Lerp(FrameTime() * 20, panel.crystalLean or 0, target)
        panel.crystalLean = lean

        local rad = math.rad(lean)
        local c, s = math.cos(rad), math.sin(rad)
        local half = size * 0.5
        local upY = -size * 0.941
        local downY = size * 0.059

        quad[1].x, quad[1].y = cx - half * c - upY * s, tipY - half * s + upY * c
        quad[2].x, quad[2].y = cx + half * c - upY * s, tipY + half * s + upY * c
        quad[3].x, quad[3].y = cx + half * c - downY * s, tipY + half * s + downY * c
        quad[4].x, quad[4].y = cx - half * c - downY * s, tipY - half * s + downY * c

        surface.SetMaterial(mat)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawPoly(quad)
    end
end

