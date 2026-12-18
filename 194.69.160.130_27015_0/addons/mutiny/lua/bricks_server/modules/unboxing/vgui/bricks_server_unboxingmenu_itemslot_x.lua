-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_itemslot_x.lua
local LocalPlayer = LocalPlayer

local indicatorLabels = {
    equipped = "Equipped",
    default  = "Default Spawn",
    favorite = "Favorited",
    purge    = "Equipped for Purge",
    crystal  = "Can hold Crystals",
}

local itemSlotHoverText = nil
local shadowCol = Color(0, 0, 0, 200)

hook.Add("PostRenderVGUI", "BRS_ItemSlot_HoverText", function()
    if not itemSlotHoverText then return end
    local data = itemSlotHoverText
    itemSlotHoverText = nil

    if data.outline then
        for ox = -1, 1 do
            for oy = -1, 1 do
                if ox ~= 0 or oy ~= 0 then
                    draw.SimpleText(data.text, data.font, data.x + ox, data.y + oy, shadowCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
                end
            end
        end
    end
    draw.SimpleText(data.text, data.font, data.x, data.y, data.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
end)

local PANEL = {}

PANEL.SeasonPatterns = {
    Spooky = "halloween/hw4_hud_lattice_v1",
    Festive = "christmas/xmas_hud_pattern_v1",
}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end
local function Ease(rate) return 1 - math.exp(-FrameTime() * rate) end

local function InUnboxMenu(pnl)
    local menu = BRICKS_SERVER_UNBOXINGMENU
    if not IsValid(menu) then return false end

    local parent = pnl:GetParent()
    while IsValid(parent) do
        if parent == menu then return true end
        parent = parent:GetParent()
    end

    return false
end

local badgeCircleMat = nil
local function getBadgeCircleMat()
    if badgeCircleMat then return badgeCircleMat end

    local size = 128
    local rt = GetRenderTargetEx("brs_inv_badge_circle", size, size, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, 1, CREATERENDERTARGETFLAGS_UNFILTERABLE_OK, IMAGE_FORMAT_RGBA8888)

    render.PushRenderTarget(rt)
        render.OverrideAlphaWriteEnable(true, true)
        render.Clear(0, 0, 0, 0)
        cam.Start2D()
            local cx, cy, r = size / 2, size / 2, (size / 2) - 2
            surface.SetDrawColor(255, 255, 255, 255)
            draw.NoTexture()
            local poly = { { x = cx, y = cy, u = 0.5, v = 0.5 } }
            for i = 0, 128 do
                local a = math.rad((i / 128) * -360)
                poly[#poly + 1] = { x = cx + math.sin(a) * r, y = cy + math.cos(a) * r, u = math.sin(a) / 2 + 0.5, v = math.cos(a) / 2 + 0.5 }
            end
            surface.DrawPoly(poly)
        cam.End2D()
        render.OverrideAlphaWriteEnable(false)
    render.PopRenderTarget()

    badgeCircleMat = CreateMaterial("brs_inv_badge_circle_mat", "UnlitGeneric", {
        ["$basetexture"] = rt:GetName(),
        ["$translucent"] = "1",
        ["$vertexalpha"] = "1",
        ["$vertexcolor"] = "1",
    })
    badgeCircleMat:SetTexture("$basetexture", rt)

    return badgeCircleMat
end

local function drawDisc(x, y, radius, col)
    surface.SetMaterial(getBadgeCircleMat())
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawTexturedRect(x - radius, y - radius, radius * 2, radius * 2)
end

AccessorFunc( PANEL, "alwaysHovered", "AlwaysHovered", FORCE_BOOL )
AccessorFunc( PANEL, "cardColor", "CardColor" )

function PANEL:Init()
    self.Tags = {}
    self.Indicators = {}
    self:SetCardColor( Color( 49, 49, 49, 255 ) )
    self.DefaultTagColor = Color( 40, 40, 40, 255 )
    self.DefaultTagTextColor = Color( 255, 255, 255, 49 )
end

function PANEL:RemoveTag(textOrMat)
    for i, tag in ipairs(self.Tags) do
        if tag[1] == textOrMat then
            table.remove(self.Tags, i)
            return
        end
    end
end

function PANEL:AddTag(textOrMat, color, textColor, bold)
    table.insert(self.Tags, { textOrMat, color, textColor, bold })
end

function PANEL:AddIndicator(id, color)
    for i, ind in ipairs(self.Indicators) do
        if ind[1] == id then return end
    end
    table.insert(self.Indicators, { id, color })
end

function PANEL:RemoveIndicator(id)
    for i, ind in ipairs(self.Indicators) do
        if ind[1] == id then
            table.remove(self.Indicators, i)
            return
        end
    end
end

function PANEL:AddSaleTag(originalPrice, salePrice)
    self.SaleData = { original = originalPrice, sale = salePrice }
end

PANEL.AddTopInfo = PANEL.AddTag

local colEquip = Color(0, 255, 0)
local colPurge = Color(255, 60, 60)
local colDefault = Color(60, 150, 255)
local colFavorite = Color(255, 215, 0)
local optionTextCol = Color(200, 200, 200)
local statTrakColor = Color(255, 215, 0)
local tagGrey = Color(60, 60, 60)
local tagGreyText = Color(180, 180, 180)
local tagSale = Color(50, 180, 80)
local tagBoost = Color(158, 53, 210)

function PANEL:SetInstanceDataOverride(overrideData)
    self.instanceDataOverride = overrideData
end

local function resolveInstanceData(self, globalKey)
    if self.instanceDataOverride then return self.instanceDataOverride end
    return globalKey and (BRS_UNBOXING_INVENTORYDATA or {})[globalKey] or nil
end

function PANEL:FillPanel( data, amount, actions, isAdmin )
    local startName
    self:Clear()
    self:SetMouseInputEnabled(true)
    self.Tags = {}
    self.Indicators = {}
    self.CrystalKey = nil

    local globalKey, configItemTable, _, cType
    if (data) then
        if (not istable(data)) then
            globalKey = data
            configItemTable, _, cType = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
        else
            globalKey = data[1]
            configItemTable = data[2]
            cType = string.StartWith(globalKey, "CASE_") and "CASE" or string.StartWith(globalKey, "KEY_") and "KEY" or "ITEM"
        end
    end

    local scaled = InUnboxMenu(self)
    self.ScaledLayout = scaled

    local function Font(n) return scaled and BRICKS_SERVER.UNBOXING.Func.Font(n) or ("JobCreator:" .. n) end
    local function Px(n) return scaled and MutinyUI.M(n) or n end

    local textFonts = {
        { Font(18), Font(14) }
    }

    local x, y, w, h = 0, 0, self:GetSize()

    if (configItemTable) then
        if configItemTable.Type == "EasySkin" then startName = configItemTable.Name.." (Skin)"
        else
            startName = configItemTable.Name
        end
        local _ntData = resolveInstanceData(self, globalKey)
        if _ntData and _ntData.Nametag then
            startName = "\"" .. _ntData.Nametag .. "\""
        end
        if string.sub(globalKey, 1, 4) == "PET_" and GetPetGrowthNamePrefix then
            startName = GetPetGrowthNamePrefix(globalKey) .. startName
        end
        local crystalKey = BRS_CRYSTALS and BRS_CRYSTALS.FromInstance(_ntData) or nil
        local crystalPrefix = crystalKey and (BRS_CRYSTALS.GetPrefix(crystalKey) .. " ") or ""
        self.CrystalKey = crystalKey
        if cType == "CASE" and BRS_CRYSTALS and BRS_CRYSTALS.Cases[tonumber(string.match(globalKey, "%d+") or "")] then
            self:AddIndicator("crystal", BRS_CRYSTALS.Accent)
        end
        local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity)

        self.RarityBack = TDLib("bricks_server_raritybox", self)
        self.RarityBack:SetPos(Scale(1), Scale(1))
        self.RarityBack:SetSize(math.max(1, w - Scale(2)), math.max(1, h - Scale(2)))
        self.RarityBack:SetRarityName(configItemTable.Rarity or "")
        self.RarityBack:SetCornerRadius(4)

        local function TruncateName(name, font, maxW)
            surface.SetFont(font)
            local textW = surface.GetTextSize(name)
            if textW <= maxW then
                return name, false
            end
            local ellipsis = "..."
            local ellipsisW = surface.GetTextSize(ellipsis)
            local truncated = name
            while textW + ellipsisW > maxW and #truncated > 0 do
                truncated = string.sub(truncated, 1, -2)
                textW = surface.GetTextSize(truncated)
            end
            return truncated .. ellipsis, true
        end

        surface.SetFont(textFonts[1][1])
        local _, nameY = surface.GetTextSize(startName or "NIL")
        local fontNum = 1
        self.NameFont, self.RarityFont = textFonts[fontNum][1], textFonts[fontNum][2]
        local nameFont, rarityFont = self.NameFont, self.RarityFont

        local rarityY = draw.GetFontHeight(rarityFont)
        local infoH = (nameY + rarityY) - 4 - 4

        self.PanelInfo = TDLib("XeninUI.Panel", self)

        local textY = self:GetTall() * 0.20
        local hovering = false
        local frameTimeMultiplier = 20

        local function isHovering()
            return self:GetAlwaysHovered() or (IsValid(self.Button) and self.Button:IsHovered()) or (IsValid(self.TopBar) and self.TopBar:IsHovered())
        end

        local cacheName = startName
        local isStat = false
        local statTrakKills = 0

        if string.match(globalKey, "^BC_%d+S") then
            cacheName = "★ " .. cacheName
            isStat = true
            statTrakKills = playerStatTrakData[globalKey] or 0
        end

        local fullName = cacheName
        local displayName = cacheName
        local nameIsTruncated = false
        local boldFont = nameFont .. "B"
        local lastNameW = nil

        local function updateDisplayName(width)
            if width == lastNameW then return end
            lastNameW = width
            local prefixW = 0
            if crystalPrefix ~= "" then
                surface.SetFont(boldFont)
                prefixW = surface.GetTextSize(crystalPrefix)
            end
            displayName, nameIsTruncated = TruncateName(fullName or "NIL", boldFont, width - Px(20) - prefixW)
        end

        local function drawName(col, pw2)
            if crystalPrefix ~= "" then
                surface.SetFont(boldFont)
                local pw = surface.GetTextSize(crystalPrefix)
                local nw = surface.GetTextSize(displayName)
                local sx = pw2 / 2 - (pw + nw) / 2
                draw.SimpleText(crystalPrefix, boldFont, sx, textY + 2, BRS_CRYSTALS.GetTint(crystalKey), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
                draw.SimpleText(displayName, boldFont, sx + pw, textY + 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
            else
                draw.SimpleText(displayName, boldFont, pw2 / 2, textY + 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
            end
        end

        self.PanelInfo.Paint = function(s, w, h)
            local toScreenX, toScreenY = s:LocalToScreen(0, 0)
            if (x ~= toScreenX or y ~= toScreenY) then
                x, y = toScreenX, toScreenY
            end

            hovering = isHovering()

            self.rbx = self.rbx or 0
            self.rby = self.rby or 0
            self.rbw, self.rbh = self.rbw or w, self.rbh or h

            self.alpha = self.alpha or 255

            local col = self:GetCardColor()
            col.a = self.alpha

            draw.RoundedBox(4, self.rbx, self.rby, self.rbw, self.rbh, col)
            local seasonPattern = self.SeasonPatterns and self.SeasonPatterns[configItemTable.Rarity]
            if seasonPattern and MutinyHUD and MutinyHUD.Pattern then
                MutinyHUD.Pattern(MutinyHUD.Icon(seasonPattern), self.rbx, self.rby, self.rbw, self.rbh, nil, 8)
            end
            self.NameCol = self.NameCol or BRICKS_SERVER.Func.GetTheme(6, 75)

            if (IsValid(self.Button)) then
                local t = Ease(frameTimeMultiplier)
                local inset = hovering and Px(6) or 0
                self.alpha = math.min(Lerp(t, self.alpha, hovering and 240 or 256), 255)
                self.NameCol.a = Lerp(t, self.NameCol.a, hovering and 200 or 75)
                self.rbx = Lerp(t, self.rbx, inset)
                self.rby = Lerp(t, self.rby, inset)
                self.rbw = Lerp(t, self.rbw, w - inset * 2)
                self.rbh = Lerp(t, self.rbh, h - inset * 2)
            end

            updateDisplayName(w)

            draw.SimpleText(configItemTable.Rarity or "", rarityFont, w / 2, textY - 2, BRICKS_SERVER.Func.GetRarityColor(rarityInfo), TEXT_ALIGN_CENTER, 0)

            if nameIsTruncated and hovering then
                local screenX, screenY = s:LocalToScreen(0, 0)
                itemSlotHoverText = {
                    text = crystalPrefix .. fullName,
                    font = boldFont,
                    x = screenX + w / 2,
                    y = screenY + textY + 2,
                    color = isStat and statTrakColor or color_white,
                    outline = true, u = 0, v = 0 }
            else
                drawName(isStat and statTrakColor or self.NameCol, w)
            end
        end

        self.PanelInfo.PerformLayout = function( s, w, h )
            textY = self:GetTall() * 0.20

            surface.SetFont(textFonts[1][1])
            local _, tNameY = surface.GetTextSize(startName or "NIL")
            nameFont, rarityFont = textFonts[1][1], textFonts[1][2]

            local rarityY = draw.GetFontHeight( rarityFont )

            infoH = (tNameY + rarityY) - 4 - 4

            updateDisplayName(w)

            s.Divider:SetPos( 0, textY + Scale(20) )
            s.Divider:SetSize( w, Scale(2) )
        end

        self.PanelInfo.Divider = TDLib( "XeninUI.Panel", self.PanelInfo )
        self.PanelInfo.Divider.dx, self.PanelInfo.Divider.dw = Px(4), w-Px(8)
        self.PanelInfo.Divider.mindx, self.PanelInfo.Divider.maxdw = self.PanelInfo.Divider.dx, self.PanelInfo.Divider.dw
        self.PanelInfo.Divider.maxdx, self.PanelInfo.Divider.mindw = self.PanelInfo.Divider.dx + Px(8), self.PanelInfo.Divider.dw - Px(16)
        self.PanelInfo.Divider.Paint = function( s, w, h )
            local t = Ease(20)
            s.dx = Lerp(t, s.dx, hovering and s.maxdx or s.mindx)
            s.dw = Lerp(t, s.dw, hovering and s.mindw or s.maxdw)

            draw.RoundedBox( 4, s.dx, 0, s.dw, h, BRICKS_SERVER.Func.GetRarityColor( rarityInfo ) )
        end

        self.PanelInfo.Divider.PerformLayout = function( s, w, h )
            s.dx, s.dw = Px(4), w-Px(8)
            s.mindx, s.maxdw = s.dx, s.dw
            s.maxdx, s.mindw = s.dx + Px(8), s.dw - Px(16)

            s:SetPos( 0, textY + Scale(20) )
            s:SetSize( w, Scale(2) )
        end

        if (not isAdmin) then
            self.ItemDisplay = TDLib( "bricks_server_unboxing_itemdisplay_x", self.PanelInfo )
            self.ItemDisplay:SetPos( 0, self:GetTall() * 0.20 + Scale(25) )
            self.ItemDisplay:SetSize( self:GetWide(), self:GetTall() - (self:GetTall() * 0.20 + Scale(25)) )

            local _skinData = resolveInstanceData(self, globalKey)
            if _skinData and _skinData.Skin and _skinData.Skin.material then
                self.ItemDisplay:SetInstanceSkin(_skinData.Skin.material)
            end

            if globalKey and BRS_CHARMS and BRS_CHARMS.GetCharmForGlobalKey then
                local _charmData = BRS_CHARMS.GetCharmForGlobalKey(globalKey)
                if _charmData then
                    self.ItemDisplay:SetInstanceCharm(_charmData)
                end
            end

            if self.LazyDisplay and self.ItemDisplay.SetLazy then
                self.ItemDisplay:SetLazy(true)
            end
            self.ItemDisplay:SetItemData( cType or "", configItemTable )
            self.ItemDisplay:SetIconSizeAdjust( 0.75 )
            self.ItemDisplay.IsHovered = function(s)
                return isHovering()
            end
        end

        self.Button = TDLib( "DButton", self.PanelInfo )
        self.Button:SetText( "" )
        self.Button.Paint = function( s, w, h ) end
        self.Button.DoClick = function( s )
            if (actions) then
                if isMultiSelectMode and self.isInv then
                    if table.HasValue(invSelectedItems, globalKey) then
                        table.RemoveByValue(invSelectedItems, globalKey)
                        self:RemoveTag("✔")
                    else
                        table.insert(invSelectedItems, globalKey)
                        self:AddTag("✔", Color(2, 255, 0), color_white)
                    end
                    return
                end

                if (istable(actions) and #actions <= 0) then return end

                if (istable( actions )) then
                    local x, y = gui.MousePos()
                    local dropdown = XeninUI:DropdownPopup(x, y)

                    for k, v in ipairs(actions) do
                        local actionName = isfunction(v[1]) and v[1]() or v[1]
                        local actionFunc = v[2]

                        local accentColor = XeninUI.Theme.Accent
                        local icon = nil

                        if string.find(string.lower(actionName), "equip") and not string.find(string.lower(actionName), "unequip") then
                            accentColor = XeninUI.Theme.Green
                        elseif string.find(string.lower(actionName), "unequip") or string.find(string.lower(actionName), "remove") then
                            accentColor = XeninUI.Theme.Red
                        elseif string.find(string.lower(actionName), "view") or string.find(string.lower(actionName), "inspect") then
                            accentColor = XeninUI.Theme.Blue
                        elseif string.find(string.lower(actionName), "ranking") then
                            accentColor = XeninUI.Theme.Purple
                        elseif string.find(string.lower(actionName), "favorite") then
                            accentColor = Color(255, 215, 0)
                        elseif string.find(string.lower(actionName), "default") then
                            accentColor = Color(0, 150, 255)
                        elseif string.find(string.lower(actionName), "quick") then
                            accentColor = XeninUI.Theme.Orange
                        end

                        dropdown:AddChoice(actionName, function()
                            if not IsValid(self) then return end
                            if actionFunc then
                                actionFunc()
                            end
                        end, color_white, accentColor)
                    end
                else
                    actions( x, y, w, h )
                end
            end
        end

        if (amount > 1) then
            self:AddTag( string.Comma( amount ) .. "X" )
        end

        if (configItemTable.BoosterData) then
            if (self.isInv == true) then
                if (LocalPlayer():IsBoosterCardActive(globalKey) == true) then
                    self:AddIndicator("equipped", colEquip)
                end
            end
        end

        if (LocalPlayer().Unboxing_PurgeEquippedKey == globalKey) then
            self:AddIndicator("purge", colPurge)
        end

    end

    local tagFont = Font(13)
    local tagFontBold = tagFont .. "B"
    local tagPadW, tagPadH, tagGap = Px(10), Px(4), Px(2)
    local priceTall = scaled and math.max(Scale(18), draw.GetFontHeight(tagFont) + Px(2)) or Scale(18)
    self.tagMinHeight = draw.GetFontHeight(tagFont) + tagPadH

    local dotRadius = Scale(4, 4, 6)
    local dotSpacing = Scale(5)

    self.TopBar = TDLib("DPanel", self)
    self.TopBar:SetMouseInputEnabled(true)
    self.TopBar.Paint = function(s, w, h)
        local sale = self.SaleData
        if sale then
            sale.originalText = sale.originalText or BRICKS_SERVER.UNBOXING.Func.FormatCurrency(sale.original)
            sale.saleText = sale.saleText or BRICKS_SERVER.UNBOXING.Func.FormatCurrency(sale.sale)
            local originalText, saleText = sale.originalText, sale.saleText

            surface.SetFont(tagFont)
            local origW = surface.GetTextSize(originalText)
            local saleW = surface.GetTextSize(saleText)

            local totalW = origW + saleW + Scale(14)
            local startX = math.max(0, (w - totalW) / 2)

            draw.RoundedBox(4, startX - Scale(4), 0, origW + Scale(8), priceTall, tagGrey)
            draw.SimpleText(originalText, tagFont, startX + origW / 2, priceTall / 2, tagGreyText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            surface.SetDrawColor(255, 80, 80)
            surface.DrawLine(startX, priceTall / 2, startX + origW, priceTall / 2)

            local saleX = startX + origW + Scale(6)
            draw.RoundedBox(4, saleX - Scale(4), 0, saleW + Scale(8), priceTall, tagSale)
            draw.SimpleText(saleText, tagFont, saleX + saleW / 2, priceTall / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local boost = self.ScrapBoostData
        if boost then
            boost.originalText = boost.originalText or (string.Comma(boost.base) .. " Scrap")
            boost.boostText = boost.boostText or (string.Comma(boost.boosted) .. " Scrap")
            local originalText, boostText = boost.originalText, boost.boostText

            surface.SetFont(tagFont)
            local origW = surface.GetTextSize(originalText)
            local boostW = surface.GetTextSize(boostText)

            local totalW = origW + boostW + Scale(14)
            local startX = math.max(0, (w - totalW) / 2)

            draw.RoundedBox(4, startX - Scale(4), 0, origW + Scale(8), priceTall, tagGrey)
            draw.SimpleText(originalText, tagFont, startX + origW / 2, priceTall / 2, tagGreyText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            surface.SetDrawColor(255, 80, 80)
            surface.DrawLine(startX, priceTall / 2, startX + origW, priceTall / 2)

            local boostX = startX + origW + Scale(6)
            draw.RoundedBox(4, boostX - Scale(4), 0, boostW + Scale(8), priceTall, tagBoost)
            draw.SimpleText(boostText, tagFont, boostX + boostW / 2, priceTall / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        local tx = 0
        for i, tag in ipairs(self.Tags) do
            local tagText = isfunction(tag[1]) and tag[1]() or tag[1]
            local tagColor = (istable(tag[2] or "") and tag[2]) or self.DefaultTagColor
            local tagTextColor = tag[3] or self.DefaultTagTextColor
            local font = tag[4] and tagFontBold or tagFont

            surface.SetFont(font)
            local tagTextW, tagTextH = surface.GetTextSize(tagText)
            local tagW = tagTextW + tagPadW
            local tagH = tagTextH + tagPadH

            if tx + tagW > w then break end

            draw.RoundedBox(4, tx, 0, tagW, tagH, tagColor)
            draw.SimpleText(tagText, font, tx + tagW / 2, tagH / 2, tagTextColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            tx = tx + tagW + tagGap
        end

        local dotY = dotRadius + Scale(2)
        local dx = w - dotRadius - Scale(3)

        local mx, my = gui.MousePos()
        local hitR = dotRadius + Scale(4)

        for i = #self.Indicators, 1, -1 do
            local ind = self.Indicators[i]
            local col = ind[2]

            drawDisc(dx, dotY, dotRadius + Scale(1), shadowCol)
            drawDisc(dx, dotY, dotRadius, col)

            local sx, sy = s:LocalToScreen(dx, dotY)
            local dxm, dym = mx - sx, my - sy
            if dxm * dxm + dym * dym <= hitR * hitR then
                itemSlotHoverText = { 
                    text  = indicatorLabels[ind[1]] or ind[1],
                    font  = tagFontBold,
                    x     = sx,
                    y     = sy - 6,
                    color = col, u = 0, v = 0 }
            end

            dx = dx - (dotRadius * 2) - dotSpacing
        end
    end
end

function PANEL:PerformLayout(w,h)
    if (IsValid(self.PanelInfo)) then
        self.RarityBack:SetSize(w-Scale(2), h-Scale(2))
        self.RarityBack:SetPos(Scale(1), Scale(1))
        self.PanelInfo:SetSize(w, h)

        if IsValid(self.Button) then self.Button:SetSize(w, h) end
    end

    if (IsValid(self.TopBar)) then
        self.TopBar:SetPos(Scale(6), Scale(4))
        self.TopBar:SetSize(w - Scale(12), self.ScaledLayout and math.max(MutinyUI.M(24), self.tagMinHeight or 0) or 24)
    end

    if (IsValid(self.ItemDisplay)) then

        local itemY = self:GetTall() * 0.20 + Scale(25)
        self.ItemDisplay:SetSize(w, h - itemY)
        self.ItemDisplay:SetPos(0, itemY)
    end
end

vgui.Register( "bricks_server_unboxingmenu_itemslot_x", PANEL, "XeninUI.Panel" )
