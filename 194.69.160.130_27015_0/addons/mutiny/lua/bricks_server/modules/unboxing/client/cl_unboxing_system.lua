-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_unboxing_system.lua
function BRICKS_SERVER.UNBOXING.Func.PaintCloseButton(s, w, h)
    s.changeAlpha = math.Approach(s.changeAlpha, (not s:IsDown() and s:IsHovered()) and 255 or 0, FrameTime() * 600)

    draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(5))

    surface.SetAlphaMultiplier(s.changeAlpha / 255)
    draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(4))
    surface.SetAlphaMultiplier(1)

    BRICKS_SERVER.Func.DrawClickCircle(s, w, h, BRICKS_SERVER.Func.GetTheme(4), 8)

    draw.SimpleText(BRICKS_SERVER.Func.L("close"), "BRS_X_Unboxing_18", w / 2, h / 2, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local arrowPoly = { { u = 0, v = 0 }, { u = 0, v = 0 }, { u = 0, v = 0 } }
function BRICKS_SERVER.UNBOXING.Func.DrawArrow(cx, cy, s, col)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    draw.NoTexture()
    arrowPoly[1].x, arrowPoly[1].y = cx - s * 0.35, cy - s * 0.5
    arrowPoly[2].x, arrowPoly[2].y = cx + s * 0.5, cy
    arrowPoly[3].x, arrowPoly[3].y = cx - s * 0.35, cy + s * 0.5
    surface.DrawPoly(arrowPoly)
end

local fontCache = {}

function BRICKS_SERVER.UNBOXING.Func.FontScale()
    return math.max(MutinyUI.MenuScale(), 0.8)
end

function BRICKS_SERVER.UNBOXING.Func.Font(size)
    local name = fontCache[size]
    if name then return name end

    name = "JobCreator:" .. math.Clamp(math.Round(size * BRICKS_SERVER.UNBOXING.Func.FontScale()), 1, 100)
    fontCache[size] = name

    return name
end

hook.Add("OnScreenSizeChanged", "BRS.Unboxing.FontCache", function()
    fontCache = {}
end)

function BRICKS_SERVER.UNBOXING.Func.OpenXeninMenu()
	if( IsValid( BRICKS_SERVER_UNBOXINGMENU ) and MutinyWindows and MutinyWindows.IsPiP and MutinyWindows.IsPiP( BRICKS_SERVER_UNBOXINGMENU ) ) then
		MutinyWindows.ExitPiP( BRICKS_SERVER_UNBOXINGMENU )

		return
	end

	if( not IsValid( BRICKS_SERVER_UNBOXINGMENU ) ) then
		BRICKS_SERVER_UNBOXINGMENU = vgui.Create( "bricks_server_unboxingmenuxenin" )
	elseif( not BRICKS_SERVER_UNBOXINGMENU:IsVisible() ) then
		BRICKS_SERVER_UNBOXINGMENU:SetVisible(true)
	end
end

net.Receive( "BRS.Net.OpenUnboxingMenu", function()
	BRICKS_SERVER.UNBOXING.Func.OpenXeninMenu()
end )

hook.Add("BRS.Hooks.RefreshUnboxMenu","refresh" , function()
	if(IsValid(BRICKS_SERVER_UNBOXINGMENU)) then
		BRICKS_SERVER_UNBOXINGMENU:Remove()
	end
end)

hook.Add( "PlayerButtonDown", "BricksServerHooks_PlayerButtonDown_OpenUnboxingMenu", function( ply, button )
	local bindText, bindButton = BRICKS_SERVER.Func.GetClientBind( "UnboxingMenuBind" )
	if( button == bindButton and CurTime() >= (BRS_UNBOXINGMENUCOOLDOWN or 0) ) then
		BRS_UNBOXINGMENUCOOLDOWN = CurTime()+1
		BRICKS_SERVER.UNBOXING.Func.OpenMenu()
	end
end )

net.Receive( "BRS.Net.UnboxCaseReturn", function()
	local globalKey = net.ReadString()
	local crystal = net.ReadString()
	if( crystal == "" or not BRS_CRYSTALS or not BRS_CRYSTALS.GetType( crystal ) ) then crystal = nil end

	if( not globalKey ) then return end

    hook.Run( "BRS.Hooks.UnboxingOpenCase", globalKey, crystal )
end )

function BRICKS_SERVER.UNBOXING.Func.GetAlertConVarName( rarityName )
	return "brs_unbox_alert_" .. string.lower( string.gsub( tostring( rarityName or "" ), "%W", "_" ) )
end

function BRICKS_SERVER.UNBOXING.Func.GetAlertConVar( rarityName )
	local name = BRICKS_SERVER.UNBOXING.Func.GetAlertConVarName( rarityName )
	local cv = GetConVar( name )
	if( not cv ) then
		cv = CreateClientConVar( name, "1", true, false )
	end
	return cv
end

function BRICKS_SERVER.UNBOXING.Func.ShouldShowAlert( rarityName )
	if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
	local cv = BRICKS_SERVER.UNBOXING.Func.GetAlertConVar( rarityName )
	return ( not cv ) or cv:GetBool()
end

net.Receive( "BRS.Net.UnboxCaseAlert", function()
	local plyEnt = net.ReadEntity()
	local sentName = net.ReadString()

	local globalKey = net.ReadString()

	local caseBattle = net.ReadBool()
	local crystal = net.ReadString()
	if( crystal == "" or not BRS_CRYSTALS or not BRS_CRYSTALS.GetType( crystal ) ) then crystal = nil end

	if( not globalKey or globalKey == "" ) then return end

	local plyValid = IsValid( plyEnt ) and plyEnt:IsPlayer()
	local plyName = (plyValid and plyEnt:Nick()) or (sentName ~= "" and sentName) or BRICKS_SERVER.Func.L( "unknown" )
	local ply = plyValid and plyEnt or plyName

	local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( globalKey )

	if( not configItemTable ) then return end

	local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo( configItemTable.Rarity or "" )
	local rarityColor = BRICKS_SERVER.Func.GetRarityColor( rarityInfo )
	rarityColor = Color(rarityColor.r, rarityColor.g, rarityColor.b)
    local rarityName = configItemTable.Rarity or "Unknown"

	local itemName = configItemTable.Name

	if string.match(globalKey, "^BC_%d+S") then
		itemName = "StatTrak | "..itemName
	end
	if string.sub(globalKey, 1, 4) == "PET_" and PetGrowth then
		itemName = PetGrowth.GetStage(0) .. " " .. itemName
	end

	local nameArgs
	if crystal then
		nameArgs = { rarityColor, "'", BRS_CRYSTALS.GetColor( crystal ), BRS_CRYSTALS.GetPrefix( crystal ) .. " ", rarityColor, itemName .. "'" }
		itemName = BRS_CRYSTALS.DisplayName( itemName, crystal )
	else
		nameArgs = { rarityColor, "'" .. itemName .. "'" }
	end

	local function Announce( ... )
		local args = { Color( 26, 188, 156 ), BRICKS_SERVER.Func.L( "unboxingChatTag" ) .. " ", ply, color_white, BRICKS_SERVER.Func.L( "unboxingUnboxedX" ) }
		for _, v in ipairs( nameArgs ) do args[#args + 1] = v end
		args[#args + 1] = color_white
		args[#args + 1] = " ("
		args[#args + 1] = rarityColor
		args[#args + 1] = rarityName
		args[#args + 1] = color_white
		args[#args + 1] = ")"
		for _, v in ipairs( { ... } ) do args[#args + 1] = v end
		chat.AddText( unpack( args ) )
	end

    if caseBattle then
		Announce( color_white, " in a ", rarityColor, "Case Battle!" )
	elseif( BRICKS_SERVER.UNBOXING.Func.ShouldShowAlert( rarityName ) ) then
		local luckMult = GetGlobalBool("MutinyLuckEvent", false) and GetGlobalInt("MutinyLuckMultiplier", 2) or 0
		if luckMult > 0 then
			Announce( color_white, " {*(" .. luckMult .. "x Case Luck)}" )
		else
			Announce()
		end
    end

	if( not BRS_UNBOXING_ACTIVITY ) then
		BRS_UNBOXING_ACTIVITY = {}
	end

	if( #BRS_UNBOXING_ACTIVITY >= (BRICKS_SERVER.CONFIG.UNBOXING["Activity Entry Limit"] or 25) ) then
		table.remove( BRS_UNBOXING_ACTIVITY, 1 )
	end

	local activityKey = table.insert( BRS_UNBOXING_ACTIVITY, { plyName, (configItemTable.Rarity or ""), itemName } )

	hook.Run( "BRS.Hooks.InsertUnboxingAlert", activityKey )
end )

net.Receive("BRS.Net.UnboxCaseAlertWinner", function()
    local winner = net.ReadEntity()
    if (not IsValid(winner)) then return end

    local winnerName = winner:Nick() or "Unknown"
    local numPlayers = net.ReadUInt(3)

    local opponents = {}
    for i = 1, numPlayers do
        local opponent = net.ReadEntity()
        if (IsValid(opponent)) then
            table.insert(opponents, opponent)
        end
    end

    local unboxingPrefixColor = Color(26, 188, 156)

    local message = BRICKS_SERVER.Func.L("unboxingChatTag") .. winnerName
    message = message .. " has won a case battle against "

    for i, opponent in ipairs(opponents) do
        local opponentName = opponent:Nick() or "Unknown"
        message = message .. opponentName
        if i < #opponents then
            message = message .. " "
        end
    end

    chat.AddText(unboxingPrefixColor, message)
end)

function BRICKS_SERVER.UNBOXING.Func.RequestLeaderboardStats()
    if( CurTime() < (BRS_REQUEST_UNBOXINGSTATS_COOLDOWN or 0) ) then return false, ((BRS_REQUEST_UNBOXINGSTATS_COOLDOWN or 0)-CurTime()) end

    BRS_REQUEST_UNBOXINGSTATS_COOLDOWN = CurTime()+10

    net.Start( "BRS.Net.RequestUnboxingLeaderboardStats" )
    net.SendToServer()

    return true
end

net.Receive( "BRS.Net.SendUnboxingLeaderboardStats", function()
	local statsTable = net.ReadTable()

	if( not statsTable ) then return end

	BRICKS_SERVER.TEMP.UnboxingLeaderboard = statsTable

	hook.Run( "BRS.Hooks.RefreshUnboxingLeaderboard" )
end )

net.Receive( "BRS.Net.PurchaseShopUnboxingItemsReturn", function()
	BRS_UNBOXING_CART = nil
	hook.Run( "BRS.Hooks.RefreshUnboxingCart" )
end )

function BRICKS_SERVER.Func.CreateUnboxingItemNotification( reason, price, ...)
	local argItems = { ... }
	local items = {}
	for k, v in ipairs( argItems ) do
		if( k % 2 == 0 ) then continue end

		items[v] = argItems[k+1] or 1
	end

	if( IsValid( BRS_UNBOXING_ITEMNOTIFICATION ) ) then
		BRS_UNBOXING_ITEMNOTIFICATION:Remove()
	end

	if( IsValid( BRS_TOPNOTIFICATION ) ) then
		BRS_TOPNOTIFICATION:Remove()
	end

	if( timer.Exists( "brs_unboxing_itemnotification_remove" ) ) then
		timer.Remove( "brs_unboxing_itemnotification_remove" )
	end

	local multipleItems = table.Count( items ) > 1
	local scaleW = math.min( ScrW(), math.ceil( ScrH()*16/9 ) )
	local popoutWide, popoutTall = scaleW*0.18, (not multipleItems and 72 or 88) * (scaleW/1500)

	local singleConfigItemTable
	local singleItemKey
	local amount = 0
	for k, v in pairs( items ) do
		local configItemTable, itemKey, ctype = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( k )

		if( not configItemTable ) then continue end

		if( not multipleItems ) then
			singleConfigItemTable = configItemTable
			singleItemKey = k
		end

		amount = amount+v
	end
	if amount == 0 or amount == 9999999999 then
		surface.PlaySound( "ambient/alarms/warningbell1.wav" )
	else
    	surface.PlaySound( "ui/buttonclick.wav" )
	end
	if( not multipleItems and not singleConfigItemTable ) then return end

	local highestRarityKey, highestRarity

	for k, v in pairs( items ) do
		local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( k )

		if ( not configItemTable ) then continue end

		local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo( configItemTable.Rarity or "" )

		if ( rarityKey > (highestRarityKey or 0) ) then
			highestRarityKey, highestRarity = rarityKey, rarityInfo
		end
	end

	local ss = ScrH() / 1080
	local accentH = math.max( math.Round( 2 * ss ), 1 )
	local pad = math.Round( 12 * ss )
	local rarityColor = BRICKS_SERVER.Func.GetRarityColor( highestRarity )
	local cardBg = Color( 13, 13, 13, 235 )
	local tileBg = Color( 255, 255, 255, 12 )
	local labelCol = Color( 150, 150, 150 )
	local shadowCol = Color( 0, 0, 0, 255 )

	local nameFont = "JobCreator:" .. math.Round( 17 * ss )
	local subFont = "JobCreator:" .. math.Round( 14 * ss )
	local labelFont = "JobCreator:" .. math.Round( 12 * ss )
	local countFont = "JobCreator:" .. math.Round( 20 * ss )

	local function ShadowText( text, font, x, y, col, ax, ay )
		draw.SimpleText( text, font, x + 1, y + 1, shadowCol, ax, ay )
		draw.SimpleText( text, font, x, y, col, ax, ay )
	end

	BRS_UNBOXING_ITEMNOTIFICATION = vgui.Create( "DPanel", vgui.GetWorldPanel() )
	BRS_UNBOXING_ITEMNOTIFICATION:SetSize( 0, popoutTall )
	BRS_UNBOXING_ITEMNOTIFICATION:SizeTo( popoutWide, popoutTall, 0.2 )
	BRS_UNBOXING_ITEMNOTIFICATION:SetDrawOnTop( true )
	BRS_UNBOXING_ITEMNOTIFICATION.Paint = function( self2, w, h )
		if( MutinyHUD and MutinyHUD.EventPlate ) then
			MutinyHUD.EventPlate( self2, w, h, rarityColor, { ss = ss, bar = 2 } )

			return
		end

		draw.RoundedBoxEx( 8 * ss, 0, 0, w, h, cardBg, true, true, false, false )
		draw.RoundedBox( 0, 0, h - accentH, w, accentH, rarityColor )
	end
	BRS_UNBOXING_ITEMNOTIFICATION.OnSizeChanged = function( self2 )
		self2:SetPos( ( ScrW() / 2 ) - ( self2:GetWide() / 2 ), math.Round( 100 * ss ) )
	end
	BRS_UNBOXING_ITEMNOTIFICATION.ClosePopout = function()
		if( IsValid( BRS_UNBOXING_ITEMNOTIFICATION ) ) then
			BRS_UNBOXING_ITEMNOTIFICATION:SizeTo( 0, popoutTall, 0.2, 0, -1, function()
				if( IsValid( BRS_UNBOXING_ITEMNOTIFICATION ) ) then
					BRS_UNBOXING_ITEMNOTIFICATION:Remove()
				end
			end )
		end
	end

	local iconSize = popoutTall - accentH - pad * 2
	local tileW = multipleItems and math.Round( iconSize * 0.75 ) or iconSize
	local textX = tileW + math.Round( 14 * ss )

	local itemInfo = vgui.Create( "DPanel", BRS_UNBOXING_ITEMNOTIFICATION )
	itemInfo:Dock( FILL )
	itemInfo:DockMargin( pad, pad, pad, pad + accentH )
	itemInfo.Paint = function( self2, w, h )
		if( amount == 0 or amount == 9999999999 ) then
			ShadowText( string.upper( reason or "" ), labelFont, textX, h * 0.5 - math.Round( 10 * ss ), labelCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			ShadowText( "NEW BID: " .. BRICKS_SERVER.UNBOXING.Func.FormatCurrency( price ), nameFont, textX, h * 0.5 + math.Round( 10 * ss ), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			ShadowText( "Auction", subFont, w, h * 0.5, rarityColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )

			return
		end

		if( multipleItems ) then
			ShadowText( string.upper( reason or "" ), labelFont, w, h * 0.5 - math.Round( 12 * ss ), labelCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
			ShadowText( amount .. "X", countFont, w, h * 0.5 + math.Round( 12 * ss ), color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )

			return
		end

		local itemName = singleConfigItemTable.Name

		if( string.match( singleItemKey, "^BC_%d+S" ) ) then
			itemName = "StatTrak | " .. itemName
		end

		if( string.sub( singleItemKey, 1, 4 ) == "PET_" and PetGrowth ) then
			itemName = PetGrowth.GetStage( 0 ) .. " " .. itemName
		end

		ShadowText( string.upper( reason or "" ), labelFont, textX, h * 0.5 - math.Round( 20 * ss ), labelCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		local crystal = BRS_CRYSTALS and BRS_CRYSTALS.GetForKey( singleItemKey ) or nil
		if( crystal ) then
			draw.SimpleText( BRS_CRYSTALS.DisplayName( itemName, crystal ), nameFont, textX + 1, h * 0.5 + 1, shadowCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			BRS_CRYSTALS.DrawPrefixedName( itemName, crystal, nameFont, textX, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		else
			ShadowText( itemName, nameFont, textX, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		end
		ShadowText( singleConfigItemTable.Rarity or "", subFont, textX, h * 0.5 + math.Round( 20 * ss ), rarityColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		ShadowText( amount .. "X", countFont, w, h * 0.5, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
	end

	for k, v in pairs( items ) do
		local configItemTable, itemKey, ctype = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( k )

		if( not configItemTable ) then continue end

		local itemBack = vgui.Create( "DPanel", itemInfo )
		itemBack:Dock( LEFT )
		itemBack:DockMargin( 0, 0, math.Round( 6 * ss ), 0 )
		itemBack:SetWide( tileW )
		itemBack.Paint = function( self2, w, h )
			draw.RoundedBox( 6 * ss, 0, 0, w, h, tileBg )
		end

		local displayType = ctype == "CASE" and "CASE" or ctype == "KEY" and "KEY" or "ITEM"

		local itemModel = vgui.Create( "bricks_server_unboxing_itemdisplay", itemBack )
		itemModel:Dock( FILL )
		itemModel:SetItemData( displayType, configItemTable )
		itemModel:SetIconSizeAdjust( 0.8 )
	end
    if amount == 0 or amount == 9999999999 then
		timer.Create( "brs_unboxing_itemnotification_remove", 5, 1, function()
			if( IsValid( BRS_UNBOXING_ITEMNOTIFICATION ) ) then
				BRS_UNBOXING_ITEMNOTIFICATION.ClosePopout()
			end
		end )
	else
	timer.Create( "brs_unboxing_itemnotification_remove", 3, 1, function()
		if( IsValid( BRS_UNBOXING_ITEMNOTIFICATION ) ) then
			BRS_UNBOXING_ITEMNOTIFICATION.ClosePopout()
		end
	end )
end
end

function BRICKS_SERVER.Func.CreateQuickOpenNotification(caseTab, totalCases, caseRare)
    if IsValid(BRS_QUICKOPEN_NOTIFICATION) then
        BRS_QUICKOPEN_NOTIFICATION:Remove()
    end

    local scale = math.max(0.8, math.min(ScrW(), math.ceil(ScrH() * 16 / 9)) / 1920)
    local padding, gap = math.Round(8 * scale), math.Round(10 * scale)
    local titleFont, statusFont = "BRS_X_Unboxing_14B", "BRS_X_Unboxing_12"
    local title = "Opening " .. totalCases .. "x " .. (caseTab.Name or "Case")
    surface.SetFont(titleFont)
    local titleWidth, titleHeight = surface.GetTextSize(title)
    surface.SetFont(statusFont)
    local statusWidth, statusHeight = surface.GetTextSize("Cases Left: " .. totalCases)
    local lineGap = math.max(3, math.Round(3 * scale))
    local popoutTall = math.max(math.Round(75 * scale), titleHeight + statusHeight + lineGap + padding * 2 + 12)
    local iconSize = popoutTall - padding * 2 - 12
    local reservedWidth = 12 + padding * 2 + iconSize + gap
    local popoutWide = math.min(ScrW() - 20, math.Clamp(reservedWidth + math.max(titleWidth, statusWidth), 340 * scale, 560 * scale))

    BRS_QUICKOPEN_NOTIFICATION = vgui.Create("DPanel", vgui.GetWorldPanel())
    local notification = BRS_QUICKOPEN_NOTIFICATION
    BRS_QUICKOPEN_NOTIFICATION:SetSize(0, popoutTall)
    BRS_QUICKOPEN_NOTIFICATION:SizeTo(popoutWide, popoutTall, 0.2)
    BRS_QUICKOPEN_NOTIFICATION:SetDrawOnTop(true)

	BRS_QUICKOPEN_NOTIFICATION.Paint = function(self, w, h)
	end

    BRS_QUICKOPEN_NOTIFICATION.OnSizeChanged = function(self2)
        self2:SetPos((ScrW() / 2) - (self2:GetWide() / 2), 10)
    end

    function BRS_QUICKOPEN_NOTIFICATION:ClosePopout()
        if IsValid(self) then
            self:SizeTo(0, popoutTall, 0.2, 0, -1, function()
                if IsValid(self) then
                    self:Remove()
                end
            end)
        end
    end

    local rarityBack = vgui.Create("bricks_server_raritybox", BRS_QUICKOPEN_NOTIFICATION)
    rarityBack:SetRarityName(caseRare)
    rarityBack:SetCornerRadius(4)
    rarityBack:Dock(FILL)
    rarityBack:DockMargin(2, 2, 2, 2)

    local itemInfo = vgui.Create("DPanel", rarityBack)
    itemInfo:Dock(FILL)
    itemInfo:DockMargin(4, 4, 4, 4)
    itemInfo:DockPadding(padding, padding, padding, padding)
    itemInfo.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end

    local itemBack = vgui.Create("DPanel", itemInfo)
    itemBack:Dock(LEFT)
    itemBack:SetWide(iconSize)
    itemBack.Paint = function(self2, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(0, 150))
    end

    local itemModel = vgui.Create("bricks_server_unboxing_itemdisplay", itemBack)
    itemModel:Dock(FILL)
    itemModel:SetItemData("CASE", caseTab)
    itemModel:SetIconSizeAdjust(0.8)

    local textPanel = vgui.Create("DPanel", itemInfo)
    textPanel:Dock(FILL)
    textPanel:DockMargin(gap, 0, 0, 0)
    textPanel.PerformLayout = function(self2, w, h)
        surface.SetFont(titleFont)
        local fittedTitle = title
        if surface.GetTextSize(fittedTitle) > w then
            local length = utf8.len(title) or #title
            repeat
                length = length - 1
                fittedTitle = utf8.sub(title, 1, length) .. "..."
            until length <= 0 or surface.GetTextSize(fittedTitle) <= w
            if surface.GetTextSize(fittedTitle) > w then fittedTitle = "" end
        end
        self2.Title = fittedTitle
    end
    textPanel.Paint = function(self2, w, h)
        local textY = math.floor((h - titleHeight - statusHeight - lineGap) / 2)
        draw.SimpleText(self2.Title or "", titleFont, 0, textY, BRICKS_SERVER.Func.GetTheme(6), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local casesLeft = notification.TotalCasesLeft or totalCases
        draw.SimpleText(casesLeft <= 0 and "Complete!" or ("Cases Left: " .. casesLeft), statusFont, 0, textY + titleHeight + lineGap, BRICKS_SERVER.Func.GetTheme(6, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    BRS_QUICKOPEN_NOTIFICATION.TotalCases = totalCases
    BRS_QUICKOPEN_NOTIFICATION.TotalCasesLeft = totalCases
end

function BRICKS_SERVER.Func.UpdateQuickOpenNotification()
    if not IsValid(BRS_QUICKOPEN_NOTIFICATION) then return end

    BRS_QUICKOPEN_NOTIFICATION.TotalCasesLeft = (BRS_QUICKOPEN_NOTIFICATION.TotalCasesLeft or 1) - 1

    if (BRS_QUICKOPEN_NOTIFICATION.TotalCasesLeft <= 0) then
        local notif = BRS_QUICKOPEN_NOTIFICATION
        timer.Simple(0.8, function()
            if (IsValid(notif)) then
                notif:ClosePopout()
            end
        end)
    end
end

net.Receive("BRS.Net.CreateQuickNotif", function()
 local caseTab = net.ReadTable()
 local caseNum = net.ReadUInt(16)
 local caseRare = net.ReadString()
 BRICKS_SERVER.Func.CreateQuickOpenNotification(caseTab, caseNum, caseRare)
end)

net.Receive("BRS.Net.UpdateQuickNotif", function()
	BRICKS_SERVER.Func.UpdateQuickOpenNotification()
end)

express.Receive("BRS.Net.SendPlayerInventoryView", function(data)
    if IsValid(BRICKS_SERVER_UNBOXINGMENU) then
        for k, v in pairs(BRICKS_SERVER_UNBOXINGMENU.Sidebar.Panels) do
            if IsValid(v) and v.DisplayPlayerInventory then
                v:DisplayPlayerInventory(data)
                break
            end
        end
    end
end)

net.Receive("BRS.Net.SendDatabaseSearchResults", function()
    local results = net.ReadTable()

    if IsValid(BRICKS_SERVER_UNBOXINGMENU) then
        for k, v in pairs(BRICKS_SERVER_UNBOXINGMENU.Sidebar.Panels) do
            if IsValid(v) and v.UpdateSearchResults then
                v:UpdateSearchResults(results)
                break
            end
        end
    end
end)

net.Receive("BRS.Net.SendPlayerName", function()
    local steamid = net.ReadString()
    local name = net.ReadString()

    if IsValid(BRICKS_SERVER_UNBOXINGMENU) then
        for k, v in pairs(BRICKS_SERVER_UNBOXINGMENU.Sidebar.Panels) do
            if IsValid(v) then
                local targetPanel = v.activePanel or v
                if targetPanel.popoutPanel and targetPanel.popoutPanel.UpdatePlayerName then
                    if targetPanel.popoutPanel.playerInfo and targetPanel.popoutPanel.playerInfo.steamid == steamid then
                        targetPanel.popoutPanel:UpdatePlayerName(name)
                    end
                end
            end
        end
    end
end)

local function HandleItemSearchResults(data)
    if IsValid(BRICKS_SERVER_UNBOXINGMENU) then
        for k, v in pairs(BRICKS_SERVER_UNBOXINGMENU.Sidebar.Panels) do
            if IsValid(v) and v.UpdateItemSearchResults then
                v:UpdateItemSearchResults(data)
                break
            end
        end
    end
end

express.Receive("BRS.Net.SendItemSearchResults", function(data)
    HandleItemSearchResults(data)
end)

net.Receive("BRS.Net.SendItemSearchResults", function()
    local data = net.ReadTable()
    HandleItemSearchResults(data)
end)

