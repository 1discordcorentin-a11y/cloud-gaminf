-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_keyview_popup_x.lua
local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local PlySteamID = PlyMeta.SteamID
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local editionNameCache = {}
local editionNamePending = {}
local editionLineColor = Color(214, 178, 255)

local function GetEditionLine(config, key)
    if not config or not config.Edition then return nil end

    local sid
    if isstring(key) and string.sub(key, 1, 3) == "BC_" and BoosterCards then
        local decoded = BoosterCards:DecodeItem(key)
        sid = decoded and decoded.UnboxerSteamID64
    end

    if not sid then
        return "Winner of " .. config.Edition
    end

    local cached = editionNameCache[sid]
    if not cached and not editionNamePending[sid] then
        editionNamePending[sid] = true
        steamworks.RequestPlayerInfo(sid, function(steamName)
            editionNameCache[sid] = steamName or "Unknown"
        end)
    end

    return "Unboxed by " .. (cached or "...") .. ", Winner of " .. config.Edition
end

local rarityPrices = {
	["Candy"] = 35000,
	["Festive"] = 35000,
	["Summer"] = 35000,
	["Spooky"] = 35000,
	["Anniversary"] = 35000,
	["Mythical"] = 20000,
	["Glitched"] = 15000,
	["Legendary"] = 10000,
	["Epic"] = 8000,
	["Rare"] = 5000,
	["Uncommon"] = 3000,
	["Common"] = 2000
}

function PANEL:Init()

end

function PANEL:CreatePopout(key)
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()

    local sortedItems = {}
    for k, v in pairs( BRICKS_SERVER.CONFIG.UNBOXING.Cases ) do
        if( not v.Keys or not v.Keys[key] ) then continue end

        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo( v.Rarity or "" )

        table.insert( sortedItems, { rarityKey, "CASE_" .. k } )
    end

    local mult = .3

    if (not table.IsEmpty(sortedItems)) then
        table.SortByMember( sortedItems, 1, false )
        self.cases = sortedItems

        mult = .7
    end

    self.popoutWide, self.popoutTall = self.panelWide*0.4, self.panelTall*mult

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel( self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall )
    self.popoutPanel.Paint = function( self2, w, h )
		draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 2 ) )
	end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib( "XeninUI.Panel", self.popoutPanel )
    self.mainPanel:Stick( FILL )

    self.closeButton = vgui.Create( "DButton", self.mainPanel )
    self.closeButton:Dock( BOTTOM )
    self.closeButton:SetTall( Scale(40) )
    self.closeButton:SetText( "" )
    self.closeButton:DockMargin( Scale(25), 0, Scale(25), Scale(25) )
    local changeAlpha = 0
    self.closeButton.Paint = function( self2, w, h )
        if( not self2:IsDown() and self2:IsHovered() ) then
            changeAlpha = math.Clamp( changeAlpha+10, 0, 255 )
        else
            changeAlpha = math.Clamp( changeAlpha-10, 0, 255 )
        end

        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 5 ) )

        surface.SetAlphaMultiplier( changeAlpha/255 )
        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 4 ) )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 4 ), 8 )

        draw.SimpleText( BRICKS_SERVER.Func.L( "close" ), "BRS_X_Unboxing_18", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

end

function PANEL:FillPanel( keyTable, buttonFunc, inventoryView )

    if( not keyTable ) then return end

    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo( keyTable.Rarity )

    self.buttonFunc = buttonFunc
    self.inventoryView = inventoryView

    if( not self.inventoryView ) then
        surface.SetFont( "BRS_X_Unboxing_18" )
        local textX, textY = surface.GetTextSize( BRICKS_SERVER.Func.L( "unboxingAddToCart" ) )
        local totalContentW = Scale(16)+Scale(5)+textX

        local addToCart = vgui.Create( "DButton", self.mainPanel )
        addToCart:Dock( BOTTOM )
        addToCart:DockMargin( Scale(25), 0, Scale(25), Scale(10) )
        addToCart:SetTall( Scale(40) )
        addToCart:SetText( "" )
        local alpha = 0
        local addToCartMat = Material( "bricks_server/unboxing_cart_16.png" )
        addToCart.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                alpha = math.Clamp( alpha+10, 0, 125 )
            else
                alpha = math.Clamp( alpha-10, 0, 125 )
            end

            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1 ) )

            surface.SetAlphaMultiplier( alpha/255 )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 0 ) )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 0 ), 8 )

            surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme( 6 ) )
            surface.SetMaterial( addToCartMat )
            local iconSize = Scale(16)
            surface.DrawTexturedRect( (w/2)-(totalContentW/2), (h/2)-(iconSize/2), iconSize, iconSize )

            draw.SimpleText( BRICKS_SERVER.Func.L( "unboxingAddToCart" ), "BRS_X_Unboxing_18", (w/2)-(totalContentW/2)+iconSize+Scale(5), h/2-Scale(1), BRICKS_SERVER.Func.GetTheme( 6 ), 0, TEXT_ALIGN_CENTER )
        end
        addToCart.DoClick = function()
            self.buttonFunc()
        end
    end

    self.rarityBack = TDLib( "bricks_server_raritybox", self.mainPanel )
    self.rarityBack:Stick( TOP )
    self.rarityBack:SetTall(Scale(100))
    self.rarityBack:DockMargin( Scale(25), Scale(25), Scale(25), Scale(10) )
    self.rarityBack:SetRarityName( keyTable.Rarity or "" )
    self.rarityBack:SetCornerRadius( 4 )

    local panelCol = Color(49, 49, 49, 240)

    self.panelInfo = TDLib( "XeninUI.Panel", self.rarityBack )
    self.panelInfo:Stick(FILL)
    self.panelInfo:DockMargin( Scale(10), Scale(10), Scale(10), Scale(10) )
    self.panelInfo.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)
    end

    self.itemDisplay = TDLib( "bricks_server_unboxing_itemdisplay_x", self.panelInfo )
    self.itemDisplay:SetPos(-Scale(10), -Scale(10))
    self.itemDisplay:SetSize( Scale(100), Scale(100) )
    self.itemDisplay:SetIconSizeAdjust( .75 )
    self.itemDisplay:SetItemData( "KEY", keyTable )
    self.itemDisplay:SetAmbientLight(color_black)

    self.itemName = TDLib("DPanel", self.panelInfo)
    self.itemName:Stick(RIGHT)
    self.itemName:SetWide(Scale(200))
    self.itemName:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.itemName.Paint = function(s,w,h)
        draw.SimpleText("Key", "BRS_X_Unboxing_24", w/2, h/3, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        draw.SimpleText(keyTable.Rarity, "BRS_X_Unboxing_22", w/2, h/3*2, BRICKS_SERVER.Func.GetRarityColor(rarityInfo), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    if not (self.cases) then return end

    local openPanel = TDLib( "XeninUI.Panel", self.mainPanel )
    openPanel:Stick( FILL )
    openPanel:DockMargin( Scale(25), 0, Scale(25), Scale(10) )
    openPanel:DockPadding(0, Scale(30), 0, 0)
    openPanel.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

        draw.RoundedBoxEx(4, 0, 0, w, Scale(30), BRICKS_SERVER.Func.GetTheme(3, 125), true, true, false, false)
        draw.SimpleText("THIS KEY OPENS:", "BRS_X_Unboxing_18", w/2, Scale(15), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local scroll = TDLib( "XeninUI.ScrollPanel", openPanel )
    scroll:Stick(FILL)

    local grid = TDLib( "DIconLayout", scroll )
    grid:Stick(FILL)
    grid:SetSpaceY( Scale(10) )
    grid:SetSpaceX( Scale(10) )
    grid:DockPadding(Scale(4), Scale(4), Scale(4), Scale(4))

    local slotSize = Scale(95)
    for k, v in pairs( self.cases ) do
        local slotBack = grid:Add( "bricks_server_unboxingmenu_itemslot_x" )
        slotBack:SetSize( slotSize, slotSize*1.2 )
        slotBack:FillPanel( v[2], 1 )
        slotBack.themeNum = 1
    end

end

function PANEL:Paint( w, h )

end

vgui.Register( "bricks_server_unboxingmenu_keyview_popup_x", PANEL, "DPanel" )

local PANEL = {}

function PANEL:Init()
    self.name = "NIL"
    self.rarity = "NIL"
    self.config = {}
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()

    self.popoutWide, self.popoutTall = self.panelWide * 0.4, self.panelTall * 0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)

    self.buttons = TDLib("XeninUI.Panel", self.mainPanel)
    self.buttons:Stick(BOTTOM)
    self.buttons:SetTall(Scale(40))
    self.buttons:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.buttons.PerformLayout = function(s, w, h)
        self.closeButton:SetPos(0, 0)
        self.closeButton:SetSize(w - Scale(45), h)

        self.infoButton:SetPos(w - Scale(40), 0)
        self.infoButton:SetSize(Scale(40), h)
    end

    self.closeButton = vgui.Create("DButton", self.buttons)
    self.closeButton:SetText("")
    self.closeButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.closeButton.changeAlpha = 0
    self.closeButton.Paint = BRICKS_SERVER.UNBOXING.Func.PaintCloseButton
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.infoButton = vgui.Create("DButton", self.buttons)
    self.infoButton:SetText("")
    self.infoButton.changeAlpha = 0
    self.infoButton.Icon = "DKtsh2V"
    XeninUI:DownloadIcon(self.infoButton, self.infoButton.Icon)

    local activeCol, inactiveCol = Color(255, 255, 0), color_white
    self.infoButton.Paint = function(s, w, h)
        if (not s:IsDown() and s:IsHovered()) then
            s.changeAlpha = math.Clamp(s.changeAlpha + 10, 180, 255)
        else
            s.changeAlpha = math.Clamp(s.changeAlpha - 10, 180, 255)
        end

        local col = ColorAlpha(self.stats.DrawingStats and inactiveCol or activeCol, s.changeAlpha)

        local size = h
        XeninUI:DrawIcon(0, h / 2 - size / 2, size, size, s, col)
    end

    local switching = false
    self.infoButton.DoClick = function()
        if (switching) then return end
        switching = true
        self.stats:SizeTo(self.stats:GetWide(), 0, 0.2, 0, 1.5, function()
            self.stats.DrawingStats = not self.stats.DrawingStats
            self.stats.extraInfo:SetVisible(not self.stats.DrawingStats)

            self.stats:SizeTo(self.stats:GetWide(), Scale(200), 0.2, 0, 0.5, function()
                switching = false
            end)
        end)
    end

    self.rarityBack = TDLib("bricks_server_raritybox", self.mainPanel)
    self.rarityBack:Stick(FILL)
    self.rarityBack:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.rarityBack:SetRarityName(self.rarity or "")
    self.rarityBack:SetCornerRadius(4)

    local panelCol = Color(49, 49, 49, 240)

    self.panelInfo = TDLib("XeninUI.Panel", self.rarityBack)
    self.panelInfo:Stick(FILL)
    self.panelInfo:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.panelInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)
    end

    self.itemDisplay = TDLib("bricks_server_unboxing_itemdisplay_x", self.panelInfo)
    self.itemDisplay:SetPos(-Scale(20), Scale(10))
    self.itemDisplay:SetSize(self.popoutWide, self.popoutTall / 2)
    self.itemDisplay:SetIconSizeAdjust(4)

    local _inspectSkinData = self.instanceDataOverride or (self.key and (BRS_UNBOXING_INVENTORYDATA or {})[self.key])
    if _inspectSkinData and _inspectSkinData.Skin and _inspectSkinData.Skin.material then
        self.itemDisplay:SetInstanceSkin(_inspectSkinData.Skin.material)
    end

    if self.key and BRS_CHARMS and BRS_CHARMS.GetCharmForGlobalKey then
        local _inspectCharmData = BRS_CHARMS.GetCharmForGlobalKey(self.key)
        if _inspectCharmData then
            self.itemDisplay:SetInstanceCharm(_inspectCharmData)
        end
    end

    self.itemDisplay:SetItemData("ITEM", self.config)
    self.itemDisplay:SetAmbientLight(color_black)

    local topInfo = TDLib("DPanel", self.panelInfo)
    topInfo:Stick(TOP)
    topInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))

    local cacheName = self.name
    local isStat = false
    if string.match(self.key, "^BC_%d+S") then
        cacheName = "StatTrak | "..cacheName
        isStat = true
    end
    local ntData = self.instanceDataOverride or (self.key and (BRS_UNBOXING_INVENTORYDATA or {})[self.key])
    local nametag = ntData and ntData.Nametag or nil
    local skinName = ntData and ntData.Skin and ntData.Skin.name or nil
    local crystal = BRS_CRYSTALS and BRS_CRYSTALS.FromInstance(ntData) or nil
    local displayName = cacheName
    if skinName then
        displayName = cacheName .. " | " .. skinName
    end
    local hasEdition = GetEditionLine(self.config, self.key) ~= nil
    topInfo:SetTall(Scale(60) + (nametag and Scale(20) or 0) + (crystal and Scale(34) or 0) + (hasEdition and Scale(18) or 0))

    topInfo.Paint = function(s, w, h)
        local y = Scale(12)
        if nametag then
            draw.SimpleText("\"" .. nametag .. "\"", "BRS_X_Unboxing_18", w / 2, y, Color(255, 170, 50), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            y = y + Scale(20)
        end
        local nameCol = isStat and Color(255, 215, 0) or color_white
        if crystal then
            BRS_CRYSTALS.DrawPrefixedName(displayName, crystal, "BRS_X_Unboxing_20", w / 2, y, nameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(displayName, "BRS_X_Unboxing_20", w / 2, y, nameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        y = y + Scale(22)
        draw.SimpleText(self.rarity, "BRS_X_Unboxing_18", w / 2, y, BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        y = y + Scale(21)

        if crystal then
            BRS_CRYSTALS.DrawChip(w / 2, y + Scale(12), crystal, "BRS_X_Unboxing_14")
            y = y + Scale(32)
        end

        local editionLine = GetEditionLine(self.config, self.key)
        if editionLine then
            draw.SimpleText(editionLine, "BRS_X_Unboxing_14", w / 2, y, editionLineColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.stats = TDLib("DPanel", self.panelInfo)
    self.stats:Stick(BOTTOM)
    self.stats:SetTall(Scale(200))
    self.stats.DrawingStats = true
    self.stats.font = "BRS_X_Unboxing_14"

    local backCol = Color(90, 90, 90)
    local statsTbl = {
        damage = {"DAMAGE", Color(255, 0, 0)},
        rpm = {"RPM", Color(6, 204, 46)},
        accuracy = {"ACCURACY", Color(255, 0, 208)},
        mag = {"MAG SIZE", Color(0, 255, 251)},
        recoil = {"RECOIL", Color(255, 165, 0)}
    }

    local statsOrder = {"damage", "rpm", "mag", "accuracy", "recoil"}

    self.stats.Paint = function(s, w, h)
        draw.RoundedBox(4, 4, 4, w - 8, h - 8, ColorAlpha(color_black, 80))

        if not s.DrawingStats then return end

        local y = Scale(34)
        for _, key in ipairs(statsOrder) do
            local data = statsTbl[key]
            local boosts = self.config.BoosterData.Boosts[key] or 1
            local name, col = data[1], data[2]

            local yuzde = ((boosts - BoosterCards.RarityBoostLimits["Common"][key].min) * 100) / (BoosterCards.RarityBoostLimits["Mythical"][key].max - BoosterCards.RarityBoostLimits["Common"][key].min)

            yuzde = math.Clamp(yuzde, 1, 100)
            boyama = (100 * 1.08) / yuzde

            local icon = key == "recoil" and "-" or "+"
            if (boosts < 1) then
                icon = key == "recoil" and "+" or "-"
            end

            draw.SimpleText(name .. ": " .. icon .. math.floor((boosts - 1) / 1 * 100) .. "%", s.font, w / 2, y - Scale(12), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.RoundedBox(4, Scale(10), y, w - Scale(20), Scale(12), backCol)

            draw.RoundedBox(4, Scale(10), y, w / boyama, Scale(12), col)
            y = y + Scale(36)
        end
    end

    self.statTrakPanel = TDLib("DPanel", self.panelInfo)
    self.statTrakPanel:Stick(BOTTOM)
    self.statTrakPanel:SetTall(Scale(45))
    self.statTrakPanel:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))
    self.statTrakPanel.Paint = function(s, w, h)
        if isStat and playerStatTrakData[self.key] then
            local kills = playerStatTrakData[self.key]

            local boxWidth, boxHeight = w - 8, h - 8
            local boxX = 4
            local boxY = 4

            draw.SimpleText("StatTrak Kills","BRS_X_Unboxing_18", w / 2, boxY + Scale(10), Color(255, 215, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(kills, "BRS_X_Unboxing_24", w / 2, boxY + Scale(30), Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.stats.extraInfo = TDLib("RichText", self.stats)
    self.stats.extraInfo:Stick(FILL)
    self.stats.extraInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))
    self.stats.extraInfo:SetVerticalScrollbarEnabled(false)
    self.stats.extraInfo:SetVisible(false)
    self.stats.extraInfo.PerformLayout = function(s)
        s:SetFontInternal("BRS_X_Unboxing_12")
    end

    self.stats.extraInfo.InitText = function(s)
        local boosterID = self.key
        local uuid = self.config.BoosterData.UUID or "unknown"
        local time = tonumber(self.config.BoosterData.CreatedAt) or 0
        local unboxerSteamID64 = self.config.BoosterData.UnboxerSteamID64

        local col = BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo)

        local price = rarityPrices[self.rarityinfo[1]] or 0

        s:InsertColorChange(255, 255, 255, 255)
        s:AppendText("Booster ID: ")

        s:InsertColorChange(col.r, col.g, col.b, 255)
        s:AppendText(boosterID .. "\n")

        s:InsertColorChange(255, 255, 255, 255)
        s:AppendText("UUID: ")

        s:InsertColorChange(col.r, col.g, col.b, 255)
        s:AppendText(uuid .. "\n")

        if unboxerSteamID64 then
            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("Unboxed by: ")

            steamworks.RequestPlayerInfo(unboxerSteamID64, function(steamName)
                if IsValid(s) then
                    s:InsertColorChange(col.r, col.g, col.b, 255)
                    s:AppendText((steamName or "Unknown") .. "\n")

                    s:InsertColorChange(255, 255, 255, 255)
                    s:AppendText("Unboxer SteamID64: ")

                    s:InsertColorChange(col.r, col.g, col.b, 255)
                    s:AppendText(unboxerSteamID64 .. "\n")

                    if (time > 0) then
                        local strTime = os.date("%d/%m/%Y %H:%M:%S", time)

                        s:InsertColorChange(255, 255, 255, 255)
                        s:AppendText("Unboxed at: ")

                        s:InsertColorChange(col.r, col.g, col.b, 255)
                        s:AppendText(strTime)

                        s:InsertColorChange(255, 255, 255, 255)
                        s:AppendText("\n\nThis item's stats have been randomised at the time of unboxing. Time is in the server's timezone.")
                    end
                end
            end)
        elseif (time > 0) then
            local strTime = os.date("%d/%m/%Y %H:%M:%S", time)

            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("Unboxed at: ")

            s:InsertColorChange(col.r, col.g, col.b, 255)
            s:AppendText(strTime)

            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("\n\nThis item's stats have been randomised at the time of unboxing. Time is in the server's timezone.")

        else
            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("\nThis is a ")

            s:InsertColorChange(col.r, col.g, col.b, 255)
            s:AppendText("LEGACY ")

            s:InsertColorChange(255, 255, 255, 255)
            s:AppendText("item. Its stats have been set before the Unboxing rework.")

        end
    end

    self.stats.extraInfo:InitText()

    local gridWide = self.popoutWide - 50 - 20 - 20
    local slotsWide = math.floor(gridWide / 125)
    local spacing = 10
    self.slotSize = (gridWide - ((slotsWide - 1) * spacing)) / slotsWide
end

function PANEL:FillPanel(itemTable, buttonFunc, inventoryView, globalKey)
    self.key = globalKey
    self.name = itemTable.Name
    self.rarity = itemTable.Rarity
    self.config = itemTable
    self.rarityinfo = BRICKS_SERVER.Func.GetRarityInfo(self.rarity)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_boosterview_popup_x", PANEL, "DPanel")

local PANEL = {}

function PANEL:Init()
    self.name = "NIL"
    self.rarity = "NIL"
    self.config = {}
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()

    self.popoutWide, self.popoutTall = self.panelWide * 0.4, self.panelTall * 0.9

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)

    self.buttons = TDLib("XeninUI.Panel", self.mainPanel)
    self.buttons:Stick(BOTTOM)
    self.buttons:SetTall(Scale(40))
    self.buttons:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.buttons.PerformLayout = function(s, w, h)
        self.closeButton:SetPos(0, 0)
        self.closeButton:SetSize(w, h)
    end

    self.closeButton = vgui.Create("DButton", self.buttons)
    self.closeButton:SetText("")
    self.closeButton:DockMargin(Scale(25), 0, Scale(25), Scale(25))
    self.closeButton.changeAlpha = 0
    self.closeButton.Paint = BRICKS_SERVER.UNBOXING.Func.PaintCloseButton
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.rarityBack = TDLib("bricks_server_raritybox", self.mainPanel)
    self.rarityBack:Stick(FILL)
    self.rarityBack:DockMargin(Scale(25), Scale(25), Scale(25), Scale(25))
    self.rarityBack:SetRarityName(self.rarity or "")
    self.rarityBack:SetCornerRadius(4)

    local panelCol = Color(49, 49, 49, 240)

    self.panelInfo = TDLib("XeninUI.Panel", self.rarityBack)
    self.panelInfo:Stick(FILL)
    self.panelInfo:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    self.panelInfo.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)
    end

    self.itemDisplay = TDLib("bricks_server_unboxing_itemdisplay_x", self.panelInfo)
    self.itemDisplay:SetPos(-Scale(20), Scale(10))
    self.itemDisplay:SetSize(self.popoutWide, self.popoutTall / 2)
    self.itemDisplay:SetIconSizeAdjust(4)

    local _inspectSkinData2 = self.instanceDataOverride or (self.keytest and (BRS_UNBOXING_INVENTORYDATA or {})[self.keytest])
    if _inspectSkinData2 and _inspectSkinData2.Skin and _inspectSkinData2.Skin.material then
        self.itemDisplay:SetInstanceSkin(_inspectSkinData2.Skin.material)
    end

    if self.keytest and BRS_CHARMS and BRS_CHARMS.GetCharmForGlobalKey then
        local _inspectCharmData2 = BRS_CHARMS.GetCharmForGlobalKey(self.keytest)
        if _inspectCharmData2 then
            self.itemDisplay:SetInstanceCharm(_inspectCharmData2)
        end
    end

    local isStatKnifeKey = isstring(self.key) and string.sub(self.key, 1, 3) == "SK_"
    self.itemDisplay:SetItemData(isStatKnifeKey and "SK" or "ITEM", self.config)
    self.itemDisplay:SetAmbientLight(color_black)

    local topInfo = TDLib("DPanel", self.panelInfo)
    topInfo:Stick(TOP)
    topInfo:SetTall(Scale(90))
    topInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))
    local ntData2 = self.instanceDataOverride or (self.keytest and (BRS_UNBOXING_INVENTORYDATA or {})[self.keytest])
    local nametag2 = ntData2 and ntData2.Nametag or nil
    local skinName2 = ntData2 and ntData2.Skin and ntData2.Skin.name or nil
    local displayName2 = self.name
    if skinName2 then
        displayName2 = self.name .. " | " .. skinName2
    end
    topInfo.Paint = function(s, w, h)
        local yOff = 0
        if nametag2 then
            draw.SimpleText("\"" .. nametag2 .. "\"", "BRS_X_Unboxing_18", w / 2, h / 6, Color(255, 170, 50), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            yOff = Scale(14)
        end
        draw.SimpleText(displayName2, "BRS_X_Unboxing_20", w / 2, h / 4 + yOff, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(self.rarity, "BRS_X_Unboxing_18", w / 2, h / 2 + yOff, BRICKS_SERVER.Func.GetRarityColor(self.rarityinfo), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local editionLine2 = GetEditionLine(self.config, self.key)
        if editionLine2 then
            draw.SimpleText(editionLine2, "BRS_X_Unboxing_14", w / 2, h / 2 + yOff + Scale(19), editionLineColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    self.rankingsPanel = TDLib("DPanel", self.panelInfo)
    self.rankingsPanel:Stick(BOTTOM)
    self.rankingsPanel:SetTall(Scale(200))
    self.rankingsPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 4, 4, w - 8, h - 8, ColorAlpha(color_black, 80))
    end

    self.rankingsInfo = TDLib("RichText", self.rankingsPanel)
    self.rankingsInfo:Stick(FILL)
    self.rankingsInfo:DockMargin(Scale(4), Scale(4), Scale(4), Scale(4))
    self.rankingsInfo:SetVerticalScrollbarEnabled(false)
    self.rankingsInfo.PerformLayout = function(s)
        s:SetFontInternal("BRS_X_Unboxing_12")
    end

    self.rankingsInfo.InitText = function(s)
        s:InsertColorChange(255, 255, 255, 255)

        local loadingPanel = vgui.Create("DPanel", s)
    loadingPanel:SetSize(Scale(300), Scale(300))
    loadingPanel:SetPos(s:GetWide() / 2 - loadingPanel:GetWide() / 2, s:GetTall() / 2 - loadingPanel:GetTall() / 2)
    loadingPanel.Think = function(pnl)
        pnl:SetPos(s:GetWide() / 2 - pnl:GetWide() / 2, s:GetTall() / 2 - pnl:GetTall() / 2)
    end
    loadingPanel:SetPaintBackground(false)

    loadingPanel.Paint = function(pnl, w, h)
        local x = w / 2
        local y = h / 2
        local size = h / 2

        XeninUI:DrawLoadingCircle(x, y, size, color_white)
    end

        net.Start("RequestBoosterStats")
        net.WriteString(self.key)
        net.SendToServer()

        net.Receive("SendBoosterStats", function()
            local data = net.ReadString()

            if IsValid(loadingPanel) then
                loadingPanel:Remove()
            end

            if string.StartWith(data, "Error:") then

                s:Clear()
                s:InsertColorChange(255, 0, 0, 255)
                s:AppendText(data)
                return
            end

            local stats = util.JSONToTable(data)

            if not stats then
                s:Clear()
                s:InsertColorChange(255, 0, 0, 255)
                s:AppendText("Failed to parse the rankings data.")
                return
            end

            s:Clear()

            s:InsertColorChange(0, 255, 0, 255)
            s:AppendText((stats.type == "stat_knife" and "Stat Knife Rankings:\n\n") or "Booster Rankings:\n\n")

            local statColors = {
                rpm = Color(6, 204, 46),
                recoil = Color(255, 165, 0),
                accuracy = Color(255, 0, 208),
                damage = Color(255, 0, 0),
                mag = Color(0, 255, 251),
                speed = Color(6, 204, 46),
                absorb = Color(0, 255, 251),
                recharge = Color(255, 165, 0),
            }

            for statName, statData in pairs(stats.rankings) do
                local rank = statData.rank or "N/A"
                local percentile = statData.percentile or "N/A"

                local color = statColors[statName] or color_white

                s:InsertColorChange(color.r, color.g, color.b, 255)
                s:AppendText(string.format("%s:", string.upper(statName)))

                s:InsertColorChange(255, 255, 255, 255)
                s:AppendText(string.format("  Rank: %s |", rank))

                local percColor = percentile >= 90 and Color(0, 255, 0) or (percentile <= 10 and Color(255, 0, 0) or color)

                s:InsertColorChange(percColor.r, percColor.g, percColor.b, 255)
                s:AppendText(string.format("  Percentile: %.2f%%\n", percentile))
            end
        end)
    end

    self.rankingsInfo:InitText()
end

function PANEL:FillPanel(itemTable, buttonFunc, inventoryView, globalKey)
    self.key = globalKey
    self.name = itemTable.Name
    self.rarity = itemTable.Rarity
    self.config = itemTable
    self.rarityinfo = BRICKS_SERVER.Func.GetRarityInfo(self.rarity)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_rankings_popup_x", PANEL, "DPanel")

local PANEL = {}

function PANEL:Init()
    self.name = "NIL"
    self.rarity = "NIL"
    self.config = {}
end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()

    self.popoutWide, self.popoutTall = self.panelWide*0.4, self.panelTall*0.4

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel( self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall )
    self.popoutPanel.Paint = function( self2, w, h )
		draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 2 ) )
	end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = vgui.Create( "DPanel", self.popoutPanel )
    self.mainPanel:Dock( FILL )
    self.mainPanel.Paint = function( self2, w, h ) draw.SimpleText( "Are you sure you want to delete this item? (It cannot be recovered)", "BRICKS_SERVER_Font20", w/2, h/2.9, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER ) end
    self.deleteButton = vgui.Create( "DButton", self.mainPanel )
    self.deleteButton:Dock( BOTTOM )
    self.deleteButton:SetTall( Scale(40) )
    self.deleteButton:SetText( "" )
    self.deleteButton:DockMargin( Scale(25), 0, Scale(25), Scale(25) )
    local changeAlpha = 0
    self.deleteButton.Paint = function( self2, w, h )
        if( not self2:IsDown() and self2:IsHovered() ) then
            changeAlpha = math.Clamp( changeAlpha+10, 0, 255 )
        else
            changeAlpha = math.Clamp( changeAlpha-10, 0, 255 )
        end

        draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 5 ) )

        surface.SetAlphaMultiplier( changeAlpha/255 )
        draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 4 ) )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 4 ), 8 )

        draw.SimpleText( "Delete Item", "BRICKS_SERVER_Font20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

    end
    self.deleteButton.DoClick = function(self2)
     local conStr = tonumber(string.sub(self.keytest, 6))
     net.Start("BRS.Net.RemoveWep")
     net.WriteInt(conStr, 32)
     net.SendToServer()
     timer.Simple( 1, function() self.popoutPanel:ClosePopout() end )
     end

    self.closeButton = vgui.Create( "DButton", self.mainPanel )
    self.closeButton:Dock( BOTTOM )
    self.closeButton:SetTall( Scale(40) )
    self.closeButton:SetText( "" )
    self.closeButton:DockMargin( Scale(25), 0, Scale(25), Scale(25) )
    local changeAlpha = 0
    self.closeButton.Paint = function( self2, w, h )
        if( not self2:IsDown() and self2:IsHovered() ) then
            changeAlpha = math.Clamp( changeAlpha+10, 0, 255 )
        else
            changeAlpha = math.Clamp( changeAlpha-10, 0, 255 )
        end

        draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 5 ) )

        surface.SetAlphaMultiplier( changeAlpha/255 )
        draw.RoundedBox( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 8 ), 8 )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 8 ), 8 )

        draw.SimpleText( BRICKS_SERVER.Func.L( "close" ), "BRICKS_SERVER_Font20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    self.closeButton.DoClick = self.popoutPanel.ClosePopout

    self.topPanel = vgui.Create( "DPanel", self.mainPanel )
    self.topPanel:Dock( TOP )
    self.topPanel:SetTall( self.popoutTall*0.2 )
    self.topPanel.Paint = function( self2, w, h )
        draw.RoundedBoxEx( 8, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), true, true, false, false )

        draw.SimpleText( self.name, "BRICKS_SERVER_Font20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

        draw.SimpleText( self.rarity, "BRICKS_SERVER_Font20", w/2, h/1.5, BRICKS_SERVER.Func.GetRarityColor( self.rarityinfo ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    local gridWide = self.popoutWide-50-20-20
    local slotsWide = math.floor( gridWide/125 )
    local spacing = 10
    self.slotSize = (gridWide-((slotsWide-1)*spacing))/slotsWide
end

function PANEL:FillPanel( itemKey, buttonFunc, inventoryView, globalKey )
    self.name = itemKey.Name
    self.rarity = itemKey.Rarity
    self.config = itemKey
    self.rarityinfo = BRICKS_SERVER.Func.GetRarityInfo( self.rarity )
    self.keytest = globalKey
end

function PANEL:Paint( w, h )

end

vgui.Register( "bricks_server_unboxingmenu_deleteview_popup_x", PANEL, "DPanel" )

local PANEL = {}

function PANEL:Init()

end

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()

    self.popoutWide, self.popoutTall = self.panelWide*0.75, self.panelTall*0.95

    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel( self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall )
    self.popoutPanel.Paint = function( self2, w, h )
		draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 2 ) )
	end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end

    self.mainPanel = TDLib( "XeninUI.Panel", self.popoutPanel )
    self.mainPanel:Stick( FILL )
    self.mainPanel:DockPadding( 25, 25, 25, 25 )

    self.buttonsPanel = TDLib( "XeninUI.Panel", self.mainPanel )
    self.buttonsPanel:Stick( BOTTOM )
    self.buttonsPanel:SetTall( Scale(40) )
    self.buttonsPanel:DockMargin( 0, Scale(10), 0, 0 )

    self.sellerPanel = TDLib( "DPanel", self.mainPanel )
    self.sellerPanel:Stick( TOP )
    self.sellerPanel:SetTall( self.panelTall * 0.15 )
    self.sellerPanel:DockMargin( 0, 0, 0, Scale(10) )

    local backCol = Color(68, 68, 68, 125)
    local opaqueBackCol = Color(68, 68, 68, 255)
    self.sellerPanel.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, backCol)
    end

    self.sellerPanel.avatar = TDLib( "bricks_server_circle_avatar", self.sellerPanel )
    self.sellerPanel.avatar:SetPos( Scale(15), Scale(10))
    self.sellerPanel.avatar:SetSize( self.sellerPanel:GetTall() - Scale(20), self.sellerPanel:GetTall() - Scale(20) )

    local name, nameCol, itemName, itemAmount, rarity, rarityColor
    self.sellerPanel.info = TDLib( "DPanel", self.sellerPanel )
    self.sellerPanel.info:Stick( FILL )
    self.sellerPanel.info:DockMargin( self.sellerPanel:GetTall() + Scale(10), Scale(10), Scale(10), Scale(10) )
    self.sellerPanel.info.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, backCol)

        name = s.name or "Player"
        nameCol = s.nameColor or color_white
        itemName = s.itemName or "Item"
        itemAmount = s.itemAmount or 1
        rarity = s.rarity and s.rarity[1] or "Common"
        rarityColor = s.rarity and BRICKS_SERVER.Func.GetRarityColor(s.rarity) or color_white

        local nameX = h/4

        draw.SimpleText(name, "BRS_X_Unboxing_30", Scale(10), nameX, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("is selling their", "BRS_X_Unboxing_14", Scale(10), nameX + Scale(30), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText((itemAmount > 1 and itemAmount .. "x " or "") .. rarity .. " " .. itemName, "BRS_X_Unboxing_20", Scale(10), nameX + Scale(55), rarityColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    self.itemPanel = TDLib("XeninUI.Panel", self.mainPanel)
    self.itemPanel:Stick(LEFT)
    self.itemPanel:SetWide( self.popoutWide * 0.4 )
    self.itemPanel:DockMargin( 0, 0, Scale(10), 0 )

    self.itemPanel.time = TDLib( "DPanel", self.itemPanel )
    self.itemPanel.time:Stick( BOTTOM )
    self.itemPanel.time:SetTall( Scale(40) )
    self.itemPanel.time:DockMargin( 0, Scale(10), 0, 0 )
    local borderCol = Color(68, 68, 68, 255)
    self.itemPanel.time.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, color_white)
        draw.RoundedBox(4, 4, 4, w - 8, h - 8, opaqueBackCol)

        if (not self.marketItemTable) then return end

        draw.SimpleText("Time left: " .. BRICKS_SERVER.Func.FormatTime( math.max( 0, (self.marketItemTable.StartTime+self.marketItemTable.Duration)-BRICKS_SERVER.UNBOXING.ServerUnix ) ), "BRS_X_Unboxing_18", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.itemPanel.rarityBack = TDLib( "bricks_server_raritybox", self.itemPanel )
    self.itemPanel.rarityBack:Stick( FILL )
    self.itemPanel.rarityBack:DockMargin( 0, 0, 0, 0 )
    self.itemPanel.rarityBack:SetCornerRadius( 4 )

    self.instantBuyContainer = TDLib("DPanel", self.mainPanel)
    self.instantBuyContainer:Stick(BOTTOM)
    self.instantBuyContainer:SetTall(Scale(40))
    self.instantBuyContainer:ClearPaint()

    self.bidsPanel = TDLib("DPanel", self.mainPanel)
    self.bidsPanel:Stick(FILL)
    self.bidsPanel:DockMargin( 0, 0, 0, 0 )
    self.bidsPanel:DockPadding(0, Scale(30), 0, 0)

    self.bidsPanel.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, backCol)

        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))

        draw.RoundedBoxEx(4, 0, 0, w, Scale(30), BRICKS_SERVER.Func.GetTheme(3, 125), true, true, false, false)
        draw.SimpleText((s.bidsAmount and (s.bidsAmount .. " ") or "") .. "BID(S) FOR THIS ITEM:", "BRS_X_Unboxing_18", w/2, Scale(15), BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    self.bidsPanel.scroll = TDLib( "XeninUI.ScrollPanel", self.bidsPanel )
    self.bidsPanel.scroll:Stick(FILL)
end

function PANEL:FillPanel(globalKey, amount, actions, marketItemTable, marketKey)
    local configItemTable, itemKey, cType = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( globalKey )

    self.marketItemTable = marketItemTable
    self.globalKey = globalKey
    self.configItemTable = configItemTable

    local boosterTax = 0
    if string.StartsWith(globalKey, "BC_") then
        if configItemTable and configItemTable.Rarity then
            local price = BRICKS_SERVER.UNBOXING.BoosterPrices[configItemTable.Rarity] or 0
            boosterTax = price * (amount or 1)
        end
    end

    steamworks.RequestPlayerInfo( marketItemTable.OwnerSteamID64, function( steamName )
        if (not IsValid(self.sellerPanel) or not IsValid(self.sellerPanel.info)) then return end
        self.sellerPanel.info.name = steamName
    end )

    local owner = player.GetBySteamID64( marketItemTable.OwnerSteamID64 )
    if( IsValid( owner ) and IsValid( self.sellerPanel ) and IsValid( self.sellerPanel.info ) ) then
        local jobTbl = owner.getJobTable and owner:getJobTable()
        if jobTbl and jobTbl.color then
            self.sellerPanel.info.nameColor = jobTbl.color
        end
    end

    self.sellerPanel.avatar:SetSteamID( marketItemTable.OwnerSteamID64, 64 )

    local rarity = BRICKS_SERVER.Func.GetRarityInfo( configItemTable.Rarity )
    local rarityName = rarity[1]

    self.itemPanel.rarityBack:SetRarityName( rarityName )

    self.itemPanel.panelInfo = TDLib( "XeninUI.Panel", self.itemPanel.rarityBack )
    self.itemPanel.panelInfo:Stick(FILL)
    self.itemPanel.panelInfo:DockMargin( Scale(10), Scale(10), Scale(10), Scale(10) )

    self.itemPanel.itemDisplay = TDLib( "bricks_server_unboxing_itemdisplay_x", self.itemPanel.panelInfo )
    self.itemPanel.itemDisplay:SetPos(-Scale(20), Scale(10))
    self.itemPanel.itemDisplay:SetIconSizeAdjust( 4 )

    local auctionInstanceData = self.instanceDataOverride or marketItemTable.InstanceData
    if auctionInstanceData and auctionInstanceData.Skin and auctionInstanceData.Skin.material then
        self.itemPanel.itemDisplay:SetInstanceSkin(auctionInstanceData.Skin.material)
    end

    local name = configItemTable.Name
    if string.match(globalKey, "^BC_%d+S") then
      name = "StatTrak "..name
    end
    local auctionSkinName = auctionInstanceData and auctionInstanceData.Skin and auctionInstanceData.Skin.name or nil
    local auctionNametag = auctionInstanceData and auctionInstanceData.Nametag or nil
    local auctionCrystal = BRS_CRYSTALS and BRS_CRYSTALS.FromInstance(auctionInstanceData) or nil
    local displayItemName = name
    if auctionSkinName then
        displayItemName = name .. " | " .. auctionSkinName
    end
    self.sellerPanel.info.itemName = auctionCrystal and BRS_CRYSTALS.DisplayName(displayItemName, auctionCrystal) or displayItemName
    self.sellerPanel.info.itemAmount = amount
    self.sellerPanel.info.rarity = rarity

    self.itemPanel.itemDisplay:SetSize( self.itemPanel:GetWide() - (isCase and Scale(40) or 0), self.itemPanel:GetWide())
    self.itemPanel.itemDisplay:SetItemData( cType, configItemTable )

    local panelCol = Color(49, 49, 49, 240)
    self.itemPanel.panelInfo.Paint = function(s,w,h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)

        local yOff = 0
        if auctionNametag then
            draw.SimpleText("\"" .. auctionNametag .. "\"", "BRS_X_Unboxing_18", w/2, 14, Color(255, 170, 50), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            yOff = 14
        end
        if auctionCrystal then
            BRS_CRYSTALS.DrawPrefixedName(displayItemName, auctionCrystal, "BRS_X_Unboxing_20", w/2, 30 + yOff, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(displayItemName, "BRS_X_Unboxing_20", w/2, 30 + yOff, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        draw.SimpleText(rarityName, "BRS_X_Unboxing_18", w/2, 50 + yOff, BRICKS_SERVER.Func.GetRarityColor(rarity), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if auctionCrystal then
            BRS_CRYSTALS.DrawChip(w/2, 76 + yOff, auctionCrystal, "BRS_X_Unboxing_14")
        end
    end

    if configItemTable.BoosterData then
        local compareBtn = TDLib("DButton", self.itemPanel.panelInfo)
        compareBtn:Dock(BOTTOM)
        compareBtn:DockMargin(Scale(10), 0, Scale(10), Scale(10))
        compareBtn:SetTall(Scale(40))
        compareBtn:SetText("")
        local alpha = 0
        compareBtn.Paint = function(self2, w, h)
            if(not self2:IsDown() and self2:IsHovered()) then
                alpha = math.Clamp(alpha+10, 0, 255)
            else
                alpha = math.Clamp(alpha-10, 0, 255)
            end

            draw.RoundedBox(4, 0, 0, w, h, Color(75, 50, 150))

            surface.SetAlphaMultiplier(alpha/255)
            draw.RoundedBox(4, 0, 0, w, h, Color(100, 75, 175))
            surface.SetAlphaMultiplier(1)

            BRICKS_SERVER.Func.DrawClickCircle(self2, w, h, Color(100, 75, 175), 4)

            draw.SimpleText("Compare", "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        compareBtn.DoClick = function()
            self:ShowWeaponComparison()
        end

        local seeStats = TDLib("DButton", self.itemPanel.panelInfo)
        seeStats:Dock(BOTTOM)
        seeStats:DockMargin(Scale(10), 0, Scale(10), Scale(10))
        seeStats:SetTall(Scale(40))
        seeStats:SetText( "" )
        local alpha = 0
        seeStats.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                alpha = math.Clamp( alpha+10, 0, 255 )
            else
                alpha = math.Clamp( alpha-10, 0, 255 )
            end

            draw.RoundedBox( 4, 0, 0, w, h, panelCol )

            surface.SetAlphaMultiplier( alpha/255 )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3 ) )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), 4 )

            draw.SimpleText( "View Stats", "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
        seeStats.DoClick = function(self2)
            self.popoutPanel:ClosePopout()

            local parent = self:GetParent()
            parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_boosterview_popup_x", parent:GetParent() )
            parent.popoutPanel:SetPos( 0, 0 )
            parent.popoutPanel:SetSize( parent.panelWide, parent:GetTall() )
            parent.popoutPanel:FillPanel( configItemTable, false, true, globalKey )
            parent.popoutPanel:CreatePopout()
        end
        local seeRanks = TDLib("DButton", self.itemPanel.panelInfo)
        seeRanks:Dock(BOTTOM)
        seeRanks:DockMargin(Scale(10), 0, Scale(10), Scale(10))
        seeRanks:SetTall(Scale(40))
        seeRanks:SetText( "" )
        local alpha = 0
        seeRanks.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                alpha = math.Clamp( alpha+10, 0, 255 )
            else
                alpha = math.Clamp( alpha-10, 0, 255 )
            end

            draw.RoundedBox( 4, 0, 0, w, h, panelCol )

            surface.SetAlphaMultiplier( alpha/255 )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3 ) )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), 4 )

            draw.SimpleText( "View Rankings", "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
        seeRanks.DoClick = function(self2)
            self.popoutPanel:ClosePopout()

            local parent = self:GetParent()
            parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_rankings_popup_x", parent:GetParent() )
            parent.popoutPanel:SetPos( 0, 0 )
            parent.popoutPanel:SetSize( parent.panelWide, parent:GetTall() )
            parent.popoutPanel:FillPanel( configItemTable, false, true, globalKey )
            parent.popoutPanel:CreatePopout()
        end
    elseif cType == "SK" and BRICKS_SERVER.UNBOXING.StatKnives then
        local seeStats = TDLib("DButton", self.itemPanel.panelInfo)
        seeStats:Dock(BOTTOM)
        seeStats:DockMargin(Scale(10), 0, Scale(10), Scale(10))
        seeStats:SetTall(Scale(40))
        seeStats:SetText( "" )
        local alpha = 0
        seeStats.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                alpha = math.Clamp( alpha+10, 0, 255 )
            else
                alpha = math.Clamp( alpha-10, 0, 255 )
            end

            draw.RoundedBox( 4, 0, 0, w, h, panelCol )

            surface.SetAlphaMultiplier( alpha/255 )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3 ) )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), 4 )

            draw.SimpleText( "View Stats", "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
        seeStats.DoClick = function(self2)
            self.popoutPanel:ClosePopout()

            local parent = self:GetParent()
            parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_statknife_popup_x", parent:GetParent() )
            parent.popoutPanel:SetPos( 0, 0 )
            parent.popoutPanel:SetSize( parent.panelWide, parent:GetTall() )
            parent.popoutPanel:FillPanel( configItemTable, false, true, globalKey )
            parent.popoutPanel:CreatePopout()
        end

        if isstring(globalKey) and string.sub(globalKey, 1, 3) == "SK_" then
            local seeRanks = TDLib("DButton", self.itemPanel.panelInfo)
            seeRanks:Dock(BOTTOM)
            seeRanks:DockMargin(Scale(10), 0, Scale(10), Scale(10))
            seeRanks:SetTall(Scale(40))
            seeRanks:SetText( "" )
            local alpha = 0
            seeRanks.Paint = function( self2, w, h )
                if( not self2:IsDown() and self2:IsHovered() ) then
                    alpha = math.Clamp( alpha+10, 0, 255 )
                else
                    alpha = math.Clamp( alpha-10, 0, 255 )
                end

                draw.RoundedBox( 4, 0, 0, w, h, panelCol )

                surface.SetAlphaMultiplier( alpha/255 )
                draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3 ) )
                surface.SetAlphaMultiplier( 1 )

                BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), 4 )

                draw.SimpleText( "View Rankings", "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
            end
            seeRanks.DoClick = function(self2)
                self.popoutPanel:ClosePopout()

                local parent = self:GetParent()
                parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_rankings_popup_x", parent:GetParent() )
                parent.popoutPanel:SetPos( 0, 0 )
                parent.popoutPanel:SetSize( parent.panelWide, parent:GetTall() )
                parent.popoutPanel:FillPanel( configItemTable, false, true, globalKey )
                parent.popoutPanel:CreatePopout()
            end
        end
    elseif isCase then
        local viewContents = TDLib("DButton", self.itemPanel.panelInfo)
        viewContents:Dock(BOTTOM)
        viewContents:DockMargin(Scale(10), 0, Scale(10), Scale(10))
        viewContents:SetTall(Scale(40))
        viewContents:SetText( "" )
        local alpha = 0
        viewContents.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                alpha = math.Clamp( alpha+10, 0, 255 )
            else
                alpha = math.Clamp( alpha-10, 0, 255 )
            end

            draw.RoundedBox( 4, 0, 0, w, h, panelCol )

            surface.SetAlphaMultiplier( alpha/255 )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3 ) )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), 4 )

            draw.SimpleText( "View", "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
        viewContents.DoClick = function(self2)
            self.popoutPanel:ClosePopout()

            local parent = self:GetParent()
            parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_caseview_popup_x", parent:GetParent() )
            parent.popoutPanel:SetPos( 0, 0 )
            parent.popoutPanel:SetSize( parent.panelWide, parent:GetTall() )
            parent.popoutPanel:CreatePopout()
            parent.popoutPanel:FillPanel( itemKey, false, true, true )

        end
    elseif isKey then
        local viewKey = TDLib("DButton", self.itemPanel.panelInfo)
        viewKey:Dock(BOTTOM)
        viewKey:DockMargin(Scale(10), 0, Scale(10), Scale(10))
        viewKey:SetTall(Scale(40))
        viewKey:SetText( "" )
        local alpha = 0
        viewKey.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                alpha = math.Clamp( alpha+10, 0, 255 )
            else
                alpha = math.Clamp( alpha-10, 0, 255 )
            end

            draw.RoundedBox( 4, 0, 0, w, h, panelCol )

            surface.SetAlphaMultiplier( alpha/255 )
            draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 3 ) )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 1 ), 4 )

            draw.SimpleText( "View", "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
        viewKey.DoClick = function(self2)
            self.popoutPanel:ClosePopout()

            local parent = self:GetParent()
            parent.popoutPanel = vgui.Create( "bricks_server_unboxingmenu_keyview_popup_x", parent:GetParent() )
            parent.popoutPanel:SetPos( 0, 0 )
            parent.popoutPanel:SetSize( parent.panelWide, parent:GetTall() )
            parent.popoutPanel:CreatePopout()
            parent.popoutPanel:FillPanel( configItemTable, false, true, true )

        end
    end

    local auctionActive = BRICKS_SERVER.UNBOXING.ServerUnix < marketItemTable.StartTime + marketItemTable.Duration

    if (not marketItemTable.InstantBuyPrice or marketItemTable.InstantBuyPrice < 1 or not auctionActive) then
        self.instantBuyContainer:Remove()
    else
        local boosterTax = 0
        local totalCost = marketItemTable.InstantBuyPrice or 0

        if string.StartsWith(marketItemTable.ItemGlobalKey, "BC_") then
            local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(marketItemTable.ItemGlobalKey)
            if configItemTable and configItemTable.Rarity then
                local price = BRICKS_SERVER.UNBOXING.BoosterPrices[configItemTable.Rarity] or 0
                boosterTax = price * (marketItemTable.ItemAmount or 1)
                totalCost = marketItemTable.InstantBuyPrice + boosterTax
            end
        end
        local instantBuyButton = TDLib( "DButton", self.instantBuyContainer )
        instantBuyButton:Dock( FILL )
        instantBuyButton:SetWide( buttonWide )
        instantBuyButton:SetText( "" )
        local changeAlpha = 0

        local canAfford = LocalPlayer():canAfford(totalCost)
        local enable = canAfford and marketItemTable.OwnerSteamID64 ~= PlySteamID64(LocalPlayer())
        local formattedPrice = BRICKS_SERVER.UNBOXING.Func.FormatCurrency(marketItemTable.InstantBuyPrice)
        local formattedTotal = BRICKS_SERVER.UNBOXING.Func.FormatCurrency(totalCost)

        instantBuyButton.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                changeAlpha = math.Clamp( changeAlpha+10, 0, 255 )
            else
                changeAlpha = math.Clamp( changeAlpha-10, 0, 255 )
            end

            if (enable) then
                draw.RoundedBox( 4, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Accent, 125) )
                surface.SetAlphaMultiplier( changeAlpha/255 )
            else
                self2:SetCursor("no")
            end

            draw.RoundedBox( 4, 0, 0, w, h, XeninUI.Theme.Accent )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, ColorAlpha(XeninUI.Theme.Accent, 80), 8 )

            local buttonText = boosterTax > 0 and ("Buy for " .. formattedTotal) or ("Buy for " .. formattedPrice)
            draw.SimpleText( buttonText, "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end

        instantBuyButton.DoClick = function()
            local str
            if boosterTax > 0 then
                str = string.format(
                    "Are you sure you want to instantly buy %dx %s?",
                    marketItemTable.ItemAmount,
                    configItemTable.Name,
                    formattedPrice,
                    DarkRP.formatMoney(boosterTax),
                    formattedTotal
                )
            else
                str = string.format(
                    "Are you sure you want to instantly buy %dx %s for %s?",
                    marketItemTable.ItemAmount,
                    configItemTable.Name,
                    formattedPrice
                )
            end

            XeninUI:SimpleQuery("Instantly Buy Item", str, "Yes", function()
                net.Start("BRS.Net.InstantBuyUnboxingAuction")
                net.WriteUInt(marketKey, 32)
                net.SendToServer()
            end, "Cancel")

            self.popoutPanel:ClosePopout()
        end

        if (not enable) then
            instantBuyButton:SetEnabled(false)

            if (not canAfford) then
                local tooltipText = boosterTax > 0 and
                    string.format("You cannot afford this item. (Price: %s + Tax: %s = %s)",
                        formattedPrice,
                        DarkRP.formatMoney(boosterTax),
                        formattedTotal) or
                    "You cannot afford to instantly buy this item."
                instantBuyButton:SetCooltip(tooltipText, 0)
            else
                instantBuyButton:SetCooltip("This item is yours.", 0)
            end
        elseif boosterTax > 0 then
            instantBuyButton:SetCooltip(
                string.format("Price: %s + Tax: %s", formattedPrice, DarkRP.formatMoney(boosterTax)),
                0
            )
        end
    end

    local barWide = self.popoutWide - 25
    local buttonCount = table.Count(actions) + 1
    local buttonSpacing = 10
    local buttonWide = barWide / buttonCount - buttonSpacing

    local button
    for k, v in pairs(actions) do
        button = TDLib( "DButton", self.buttonsPanel )
        button:Dock( LEFT )
        button:SetWide( buttonWide )
        button:SetText( "" )
        button:DockMargin( 0, 0, buttonSpacing, 0 )
        local alpha = 0
        local buttonCol = (v[1] == "Collect Auction" or v[1] == "Place Bid") and {Color(50, 150, 50), Color(25, 100, 25)} or {BRICKS_SERVER.Func.GetTheme( 1 ), BRICKS_SERVER.Func.GetTheme( 3 )}
        button.Paint = function( self2, w, h )
            if( not self2:IsDown() and self2:IsHovered() ) then
                alpha = math.Clamp( alpha+10, 0, 255 )
            else
                alpha = math.Clamp( alpha-10, 0, 255 )
            end

            draw.RoundedBox( 4, 0, 0, w, h, buttonCol[1] )

            surface.SetAlphaMultiplier( alpha/255 )
            draw.RoundedBox( 4, 0, 0, w, h, buttonCol[2] )
            surface.SetAlphaMultiplier( 1 )

            BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, buttonCol[1], 4 )

            draw.SimpleText( v[1], "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
        end
        button.DoClick = function()
            v[2]()
            self.popoutPanel:ClosePopout()
        end
          if boosterTax > 0 and button and v[1] == "Collect Auction" then
            local isWinner = false
            if marketItemTable.Bidders and marketItemTable.Bidders[PlySteamID(LocalPlayer())] then
                isWinner = marketItemTable.Bidders[PlySteamID(LocalPlayer())][1] == marketItemTable.CurrentBid
            end

            if isWinner then
                button:SetCooltip(
                    string.format("Collecting this gun will cost %s in tax", DarkRP.formatMoney(boosterTax)),
                    0
                )
            end
        end
    end

    local closeButton = TDLib( "DButton", self.buttonsPanel )
    closeButton:Dock( LEFT )
    closeButton:SetWide( buttonWide )
    closeButton:SetText( "" )
    local changeAlpha = 0
    closeButton.Paint = function( self2, w, h )
        if( not self2:IsDown() and self2:IsHovered() ) then
            changeAlpha = math.Clamp( changeAlpha+10, 0, 255 )
        else
            changeAlpha = math.Clamp( changeAlpha-10, 0, 255 )
        end

        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 5 ) )
        surface.SetAlphaMultiplier( changeAlpha/255 )
        draw.RoundedBox( 4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme( 4 ) )
        surface.SetAlphaMultiplier( 1 )

        BRICKS_SERVER.Func.DrawClickCircle( self2, w, h, BRICKS_SERVER.Func.GetTheme( 4 ), 8 )

        draw.SimpleText( BRICKS_SERVER.Func.L( "close" ), "BRS_X_Unboxing_20", w/2, h/2, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
    end
    closeButton.DoClick = function()
        self.popoutPanel:ClosePopout()
    end

    local sortedBidders = {}
    for k, v in pairs( marketItemTable.Bidders ) do
        table.insert( sortedBidders, { k, v[1] } )
    end

    table.SortByMember( sortedBidders, 2 )

    local topBidderColor = Color( 255, 215, 0 )
    local topBidderBack = Color( 255, 215, 0, 5 )
    local bidderColor = Color( 148, 148, 148)

    self.bidsPanel.bidsAmount = #sortedBidders

    for k,v in ipairs(sortedBidders) do
        local sid = v[1]
        sid = util.SteamIDTo64(sid)

        local bidderName = "Player"
        steamworks.RequestPlayerInfo( sid, function( steamName )
            bidderName = steamName
        end )

        local bidAmount = v[2]
        local formattedBid = BRICKS_SERVER.UNBOXING.Func.FormatCurrency(bidAmount)

        local bidderPanel = TDLib("XeninUI.Panel", self.bidsPanel.scroll)
        bidderPanel:Dock(TOP)
        bidderPanel:SetTall(Scale(40))
        bidderPanel:DockMargin(0, 0, 0, Scale(4))
        bidderPanel:SetTooltip(bidderName .. " bid " .. formattedBid .. " on this item")
        bidderPanel.Paint = function(s,w,h)
            draw.RoundedBox(4, 0, 0, w-4, h, panelCol)
            draw.RoundedBox(2, 4, 0, 4, h, k == 1 and topBidderColor or color_white)

            if k == 1 then
                surface.SetDrawColor(topBidderBack)
                surface.DrawRect(4, 0, w-8, h)
            end

            surface.SetFont("BRS_X_Unboxing_20")
            local name = bidderName
            local nameW = surface.GetTextSize(name)

            local bid = formattedBid
            local bidW = surface.GetTextSize(bid)

            if (nameW > w - 20 - bidW) then
                name = string.sub(name, 1, 5) .. "..."
            end

            draw.SimpleText(name, "BRS_X_Unboxing_20", Scale(55), h/2, k == 1 and topBidderColor or bidderColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(bid, "BRS_X_Unboxing_20", w - Scale(10), h/2, k == 1 and topBidderColor or color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local bidderAvatar = TDLib("bricks_server_circle_avatar", bidderPanel)
        bidderAvatar:SetPos(Scale(15), Scale(6))
        bidderAvatar:SetSize(Scale(30), Scale(30))
        bidderAvatar:SetSteamID(sid, 64)
    end

end

function PANEL:ShowWeaponComparison()
    local parent = self:GetParent():GetParent()
    local selectorPanel = vgui.Create("bricks_server_unboxingmenu_weapon_selector_x", parent)
    selectorPanel:SetPos(0, 0)
    selectorPanel:SetSize(parent:GetWide(), parent:GetTall())
    selectorPanel:CreatePopout(self.globalKey, self.configItemTable)

    self.popoutPanel:ClosePopout()
end

function PANEL:Paint(w,h)

end

vgui.Register( "bricks_server_unboxingmenu_auction_popup_x", PANEL, "DPanel")
