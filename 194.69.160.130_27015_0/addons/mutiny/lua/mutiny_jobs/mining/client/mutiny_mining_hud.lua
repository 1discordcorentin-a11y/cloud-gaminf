-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/mutiny_mining_hud.lua
local cvDrawInventory = CreateClientConVar("MUTINY_Mining_DrawMiningInventory", "1", true, false, "", 0, 1)
local cvDrawLevel = CreateClientConVar("MUTINY_Mining_DrawMiningLevel", "1", true, false, "", 0, 1)
local cvInventoryX = CreateClientConVar("MUTINY_Mining_InventoryHUD_X", MUTINY_Mining.Config.InventoryXPos, true, false, "", 0, 1)
local cvInventoryY = CreateClientConVar("MUTINY_Mining_InventoryHUD_Y", MUTINY_Mining.Config.InventoryYPos, true, false, "", 0, 1)
local cvLevelX = CreateClientConVar("MUTINY_Mining_LevelHUD_X", MUTINY_Mining.Config.LevelXPos, true, false, "", 0, 1)
local cvLevelY = CreateClientConVar("MUTINY_Mining_LevelHUD_Y", MUTINY_Mining.Config.LevelYPos, true, false, "", 0, 1)

local blurMat = Material("pp/blurscreen")
local gradientMat = Material("gui/gradient")

local hideInventory = false
local hideLevel = false

local accent = Color(59, 130, 246)
local bg = Color(13, 13, 13, 220)
local textMuted = Color(156, 163, 175)

local RARITY_ORDER = {
    "Common", "Uncommon", "Rare", "Very Rare", "Epic", "Legendary"
}

local RARITY_COLORS = {
    Common = Color(156, 163, 175),
    Uncommon = Color(34, 197, 94),
    Rare = Color(59, 130, 246),
    ["Very Rare"] = Color(99, 102, 241),
    Epic = Color(59, 130, 246),
    Legendary = Color(245, 158, 11),
}

local function GetSortedMinerals()
    local sorted = {}
    local rarityIndex = {}
    for i, r in ipairs(RARITY_ORDER) do
        rarityIndex[r] = i
    end
    for name, rock in pairs(MUTINY_Mining.Rocks) do
        table.insert(sorted, {name = name, rock = rock, order = rarityIndex[rock.Rarity] or 99})
    end
    table.sort(sorted, function(a, b) return a.order < b.order end)
    return sorted
end

local sortedMinerals = nil
local cachedVisibleMinerals = nil
local cachedInvSnapshot = nil

local function EnsureSorted()
    if not sortedMinerals then
        sortedMinerals = GetSortedMinerals()
    end
    return sortedMinerals
end

local function GetVisibleMinerals(minerals, inv)
    if cachedVisibleMinerals and cachedInvSnapshot == inv then
        for i, m in ipairs(cachedVisibleMinerals) do
            local count = inv[m.rawName] or 0
            if count ~= m.count then
                m.count = count
                m.countText = string.Comma(count)
            end
        end
        return cachedVisibleMinerals
    end
    cachedInvSnapshot = inv
    cachedVisibleMinerals = {}
    for _, m in ipairs(minerals) do
        local count = inv[m.name] or 0
        local displayName = m.rock.DisplayName or m.name
        table.insert(cachedVisibleMinerals, {name = displayName, rawName = m.name, rock = m.rock, count = count, countText = string.Comma(count)})
    end
    return cachedVisibleMinerals
end

local function Scale(v)
    return math.Round(v * (ScrH() / 1080))
end

local darkBg = Color(10, 10, 10, 200)

local function DrawBlur(x, y, w, h)
    draw.RoundedBox(0, x, y, w, h, darkBg)
end

local function DrawPanel(x, y, w, h, accentCol)
    DrawBlur(x, y, w, h)
    if accentCol then
        surface.SetDrawColor(accentCol.r, accentCol.g, accentCol.b, 76)
        surface.SetMaterial(gradientMat)
        surface.DrawTexturedRectRotated(x + w * 0.5, y + h * 0.5, h, w, 90)
    end
    draw.RoundedBox(8, x, y, w, h, bg)
    if accentCol then
        draw.RoundedBox(0, x, y + h - 2, w, 2, accentCol)
    else
        surface.SetDrawColor(45, 45, 45, 255)
        surface.DrawOutlinedRect(x, y, w, h, 1)
    end
end

local shadowColor = Color(0, 0, 0, 200)
local levelCache = {}

local function ShadowText(text, font, x, y, col, xalign, yalign)
    draw.SimpleText(text, font, x + 1, y + 1, shadowColor, xalign, yalign)
    draw.SimpleText(text, font, x, y, col, xalign, yalign)
end

local rowHighlightColor = Color(255, 255, 255, 6)
local mvpBgColor = Color(245, 158, 11, 30)
local goldColor = Color(245, 158, 11)
local fallbackRarityColor = Color(156, 163, 175)
local reusableSpinnerColor = Color(34, 197, 94, 0)

local miningWeapons = {
    ["mutiny_mining_pickaxe"] = true,
    ["mutiny_mining_jackhammer"] = true,
}

local function IsHoldingMiningWeapon(ply)
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return false end
    return miningWeapons[wep:GetClass()] or false
end

function MUTINY_Mining.DrawMiningHUD()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    if MUTINY_Mining.Config.HUDShowTime then
        if not ply.MUTINY_Mining_ShowHUD or ply.MUTINY_Mining_ShowHUD < CurTime() then
            return
        end
    else
        if not IsHoldingMiningWeapon(ply) then return end
    end

    local minerals = EnsureSorted()
    local inv = ply.MUTINY_Mining_Inventory
    if not inv then return end

    local should_show_inventory = cvDrawInventory:GetInt()
    local should_show_level = cvDrawLevel:GetInt()

    if should_show_inventory == 1 and not hideInventory and MutinyHUD.BeginOpacity("mining.inventory") then
        local pad = Scale(12)
        local rowH = Scale(30)
        local iconSz = Scale(18)
        local cardW = Scale(240)
        local headerH = Scale(32)
        local gap = Scale(2)

        local visibleMinerals = GetVisibleMinerals(minerals, inv)

        local cardH = headerH + (#visibleMinerals * (rowH + gap)) + pad

        local posX = ScrW() * cvInventoryX:GetFloat()
        local posY = ScrH() * cvInventoryY:GetFloat()

        DrawPanel(posX, posY, cardW, cardH)

        ShadowText("MINING INVENTORY", "Mutiny.Mining.Body", posX + cardW / 2, posY + headerH / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        surface.SetDrawColor(45, 45, 45, 255)
        surface.DrawRect(posX, posY + headerH, cardW, 1)

        local startY = posY + headerH + gap

        for i, m in ipairs(visibleMinerals) do
            local rowY = startY + (i - 1) * (rowH + gap)
            local rock = m.rock
            local rarityCol = RARITY_COLORS[rock.Rarity] or fallbackRarityColor
            local mineralCol = rock.Color or color_white

            if i % 2 == 0 then
                draw.RoundedBox(0, posX + 1, rowY, cardW - 2, rowH, rowHighlightColor)
            end

            draw.RoundedBox(1, posX + 5, rowY + 5, 3, rowH - 10, rarityCol)

            surface.SetDrawColor(mineralCol)
            surface.SetMaterial(MUTINY_Mining.Materials.Diamond)
            surface.DrawTexturedRect(posX + pad + 4, rowY + (rowH - iconSz) / 2, iconSz, iconSz)

            local nameX = posX + pad + 4 + iconSz + Scale(6)
            ShadowText(m.name, "Mutiny.Mining.Small", nameX, rowY + rowH / 2, mineralCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            ShadowText(m.countText, "Mutiny.Mining.Small", posX + cardW - pad, rowY + rowH / 2, textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
        MutinyHUD.End()
    end

    if should_show_level == 1 and not hideLevel and MutinyHUD.BeginOpacity("mining.levelbar") then
        local xp_pos_x = ScrW() * cvLevelX:GetFloat()
        local xp_pos_y = ScrH() * cvLevelY:GetFloat()

        local ply_xp = ply:MUTINY_Mining_GetXP() or 0
        local ply_xp_for_level = ply:MUTINY_Mining_XPRequiredForLevel() or 1
        local ply_level = ply:MUTINY_Mining_GetLevel() or 1

        local barW = Scale(320)
        local barH = Scale(14)
        local cardW = barW + Scale(32)
        local cardH = Scale(68)
        local cardX = xp_pos_x - cardW / 2
        local cardY = xp_pos_y

        DrawPanel(cardX, cardY, cardW, cardH, accent)

        if ply_level ~= levelCache.level then
            levelCache.level = ply_level
            levelCache.text = "Level " .. ply_level
        end
        local levelText = levelCache.text
        ShadowText(levelText, "Mutiny.Mining.Subtitle", cardX + Scale(16), cardY + Scale(12), accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local xpMulti = ply:MUTINY_Mining_GetXPMultiplier()
        if xpMulti > 1 then
            surface.SetFont("Mutiny.Mining.Subtitle")
            local lvlW = surface.GetTextSize(levelText)
            local bonusPct = math.Round((xpMulti - 1) * 100)
            if bonusPct ~= levelCache.bonus then
                levelCache.bonus = bonusPct
                levelCache.bonusText = "MVP +" .. bonusPct .. "% XP"
            end
            local mvpText = levelCache.bonusText
            local tagX = cardX + Scale(16) + lvlW + Scale(8)
            local tagY = cardY + Scale(12)

            surface.SetFont("Mutiny.Mining.Small")
            local tagW = surface.GetTextSize(mvpText) + Scale(24)
            local tagH = Scale(24)
            draw.RoundedBox(tagH / 2, tagX, tagY - tagH / 2, tagW, tagH, mvpBgColor)
            ShadowText(mvpText, "Mutiny.Mining.Small", tagX + tagW / 2, tagY, goldColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        local frac = math.Clamp(ply_xp / math.max(ply_xp_for_level, 1), 0, 1)
        local pct = math.floor(frac * 100)
        if ply_xp ~= levelCache.xp or ply_xp_for_level ~= levelCache.need then
            levelCache.xp, levelCache.need = ply_xp, ply_xp_for_level
            levelCache.xpText = string.Comma(ply_xp) .. " / " .. string.Comma(ply_xp_for_level) .. " XP"
        end
        local xpText = levelCache.xpText
        ShadowText(xpText, "Mutiny.Mining.Small", cardX + cardW - Scale(16), cardY + Scale(12), textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local barX = cardX + Scale(16)
        local barY = cardY + Scale(38)
        local xpBarBg = accent._xpBarBg
        if not xpBarBg then
            xpBarBg = Color(accent.r * 0.2, accent.g * 0.2, accent.b * 0.2)
            accent._xpBarBg = xpBarBg
        end
        draw.RoundedBox(barH / 2, barX, barY, barW, barH, xpBarBg)

        local fillW = barW * frac
        if fillW > 0 then
            draw.RoundedBox(barH / 2, barX, barY, fillW, barH, accent)
        end

        if pct ~= levelCache.pct then
            levelCache.pct = pct
            levelCache.pctText = pct .. "%"
        end
        ShadowText(levelCache.pctText, "Mutiny.Mining.Small", barX + barW / 2, barY + barH / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyHUD.End()
    end
end
hook.Add("HUDPaint", "MUTINY_Mining.DrawMiningHUD", MUTINY_Mining.DrawMiningHUD)

local invBaseX, invBaseY
local lvlBaseX, lvlBaseY

MutinyHUD.Bind("mining.inventory", function(x, y, w, h, scale, hidden)
    hideInventory = hidden

    local state = MutinyHUD.Get("mining.inventory")
    if not state then return end

    local cvarX, cvarY = cvInventoryX, cvInventoryY

    local fx = (x - state.dx) / math.max(ScrW(), 1)
    local fy = (y - state.dy) / math.max(ScrH(), 1)

    if not invBaseX then
        invBaseX = cvarX:GetFloat() - fx
        invBaseY = cvarY:GetFloat() - fy
    end

    cvarX:SetFloat(math.Clamp(invBaseX + fx, 0, 1))
    cvarY:SetFloat(math.Clamp(invBaseY + fy, 0, 1))
end)

MutinyHUD.Bind("mining.levelbar", function(x, y, w, h, scale, hidden)
    hideLevel = hidden

    local state = MutinyHUD.Get("mining.levelbar")
    if not state then return end

    local cvarX, cvarY = cvLevelX, cvLevelY

    local fx = (x - state.dx) / math.max(ScrW(), 1)
    local fy = (y - state.dy) / math.max(ScrH(), 1)

    if not lvlBaseX then
        lvlBaseX = cvarX:GetFloat() - fx
        lvlBaseY = cvarY:GetFloat() - fy
    end

    cvarX:SetFloat(math.Clamp(lvlBaseX + fx, 0, 1))
    cvarY:SetFloat(math.Clamp(lvlBaseY + fy, 0, 1))
end)

local markerMat = Material("sprites/glow04_noz", "noclamp smooth")

hook.Add("PostDrawTranslucentRenderables", "MUTINY_Mining.DrawMineMarker", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    if not IsHoldingMiningWeapon(ply) then return end

    local tr = ply:GetEyeTrace()
    if not MUTINY_Mining.IsMinableSurface(tr) then return end
    if tr.HitPos:DistToSqr(ply:GetShootPos()) > (MUTINY_Mining.Config.DistanceToRockMining or 10000) then return end

    local pos = tr.HitPos + tr.HitNormal * 0.5
    local ang = tr.HitNormal:Angle()
    ang:RotateAroundAxis(ang:Right(), -90)

    local size = 8

    cam.Start3D2D(pos, ang, 1)
        surface.SetDrawColor(accent.r, accent.g, accent.b, 180)
        surface.SetMaterial(markerMat)
        surface.DrawTexturedRect(-size, -size, size * 2, size * 2)

        surface.SetDrawColor(255, 255, 255, 220)
        local inner = 2
        surface.DrawTexturedRect(-inner, -inner, inner * 2, inner * 2)
    cam.End3D2D()
end)

