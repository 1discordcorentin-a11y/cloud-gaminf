-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/client/cl_gang_system.lua
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "gangVariables" ), "bricks_server_config_gangs", "gangs" )
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "gangUpgrades" ), "bricks_server_config_gang_upgrades", "gangs" )

function BRICKS_SERVER.Func.OpenGangMenuClient()
	if( IsValid( BRICKS_SERVER_GANGMENU ) and BRICKS_SERVER_GANGMENU.Xenin ) then
		if( MutinyWindows and MutinyWindows.IsPiP and MutinyWindows.IsPiP( BRICKS_SERVER_GANGMENU ) ) then
			MutinyWindows.ExitPiP( BRICKS_SERVER_GANGMENU )
		end

		if( not BRICKS_SERVER_GANGMENU:IsVisible() ) then
			BRICKS_SERVER_GANGMENU:SetVisible( true )
		end

		BRICKS_SERVER_GANGMENU:MakePopup()

		return
	end

	if( IsValid( BRICKS_SERVER_GANGMENU ) ) then
		BRICKS_SERVER_GANGMENU:Remove()
	end

	BRICKS_SERVER_GANGMENU = vgui.Create( "bricks_server_gangmenuxenin" )
end

net.Receive( "BRS.Net.OpenGangMenu", function()
	local new = net.ReadBool()
	if (not new) then
		if( not IsValid( BRICKS_SERVER_GANGMENU ) ) then
			BRICKS_SERVER_GANGMENU = vgui.Create( "bricks_server_gangmenu" )
		elseif( not BRICKS_SERVER_GANGMENU:IsVisible() ) then
			BRICKS_SERVER_GANGMENU:SetVisible( true )
		end
	else
		BRICKS_SERVER.Func.OpenGangMenuClient()
	end
end )

hook.Add( "PlayerButtonDown", "BricksServerHooks_PlayerButtonDown_OpenGangMenu", function( ply, button )
	local bindText, bindButton = BRICKS_SERVER.Func.GetClientBind( "GangMenuBind" )
	if( button == bindButton and CurTime() >= (BRS_GANGMENUCOOLDOWN or 0) ) then
		BRS_GANGMENUCOOLDOWN = CurTime()+1
		RunConsoleCommand( "gang" )
	end
end )

net.Receive( "BRS.Net.GangNetworkMessage", function()
	local gangID = LocalPlayer():GetGangID()

	if( not BRS_GANG_CHATS ) then
		BRS_GANG_CHATS = {}
	end

	if( not BRS_GANG_CHATS[gangID] ) then
		BRS_GANG_CHATS[gangID] = {}
	end

	local messageKey = table.insert( BRS_GANG_CHATS[gangID], { (net.ReadInt( 32 ) or 0), net.ReadString(), net.ReadString() } )

	hook.Run( "BRS.Hooks.InsertGangChat", messageKey )
end )

function BRICKS_SERVER.Func.RequestPlyGangInfo( plySteamID )
    if( CurTime() < (BRS_REQUEST_PLYGANGINFO_COOLDOWN or 0) ) then return end

    BRS_REQUEST_PLYGANGINFO_COOLDOWN = CurTime()+5

	net.Start( "BRS.Net.RequestPlyGangInfo" )
		net.WriteString( plySteamID )
    net.SendToServer()
end

net.Receive( "BRS.Net.SendPlyGangInfo", function()
    if( not BRS_PLYGANGINFO ) then
        BRS_PLYGANGINFO = {}
    end

	local plySteamID = net.ReadString()

	if( not plySteamID ) then return end

	local hasGang = net.ReadBool()
	if( hasGang ) then
		local gangName, gangIcon, groupName, groupColor = net.ReadString(), net.ReadString(), net.ReadString(), net.ReadColor()

		BRS_PLYGANGINFO[plySteamID] = {
			Name = gangName,
			GroupName = groupName,
			GroupColor = groupColor
		}

		if( gangIcon ) then
			BRICKS_SERVER.Func.GetImage( gangIcon, function( mat )
				if BRS_PLYGANGINFO[plySteamID] then
					BRS_PLYGANGINFO[plySteamID].Icon  = mat
				end
			end )
		end
	else
		BRS_PLYGANGINFO[plySteamID] = {}
	end

	timer.Simple( 60, function ()
		BRS_PLYGANGINFO[plySteamID] = nil
	end )
end )

local questionMat = Material( "bricks_server/question.png" )

local function RestoreGangCardMatrix( tx, ty, scale )
	local matrix = Matrix()
	matrix:SetScale( Vector( scale, scale, 1 ) )
	matrix:SetTranslation( Vector( tx, ty, 0 ) )
	cam.PushModelMatrix( matrix )
end

hook.Add( "HUDPaint", "BricksServerHooks_HUDPaint_DrawGangInfo", function()
    if( not LocalPlayer():Alive() ) then return end

	if MutinyComp and MutinyComp.IsInTeam and MutinyComp.IsInTeam() then return end

	local ply = LocalPlayer():GetEyeTrace().Entity

	if( not IsValid( ply ) or not ply:IsPlayer() ) then return end

    local Distance = LocalPlayer():GetPos():DistToSqr( ply:GetPos() )
	if( Distance > (BRICKS_SERVER.CONFIG.GANGS["Gang Display Distance"] or 10000) ) then return end

	if( ply:GetGangID() <= 0 ) then return end

	local plyGangInfo = (BRS_PLYGANGINFO or {})[(not ply:IsBot() and ply:SteamID()) or ""]
	if( not plyGangInfo and not ply:IsBot() ) then
		BRICKS_SERVER.Func.RequestPlyGangInfo( ply:SteamID() )
		return
	end

	if( not MutinyHUD.Begin( "bricks.gangcard" ) ) then return end

	local ss = ScrH() / 1080

	local gangName = (plyGangInfo or {}).Name or BRICKS_SERVER.Func.L( "gangNone" )
	local groupName = (plyGangInfo or {}).GroupName or "None"

	surface.SetFont( "GangX_18" )
	local nameX, nameY = surface.GetTextSize( gangName )

	surface.SetFont( "GangX_14" )
	local groupNameX, groupNameY = surface.GetTextSize( groupName )

	local h = 65 * ss
	local w = h+10 * ss+math.max( nameX, groupNameX )+20 * ss
	local x, y = (ScrW()/2)-(w/2), (ScrH()*0.9)-(h/2)

	draw.SimpleText( BRICKS_SERVER.Func.L( "gangInfo" ), "GangX_16", x+w/2, y-5 * ss, BRICKS_SERVER.Func.GetTheme( 6 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM )

	local matrixX, matrixY, matrixScale = MutinyHUD.Transform()
	local transformed = matrixX ~= 0 or matrixY ~= 0 or matrixScale ~= 1

	local cardX, cardY, cardW, cardH = MutinyHUD.ToScreenRect( x, y, w, h )

	if( transformed ) then
		cam.PopModelMatrix()
	end

	BRICKS_SERVER.BSHADOWS.BeginShadow()
	draw.RoundedBox( MutinyHUD.ScaleVal( 4 * ss ), cardX, cardY, cardW, cardH, ColorAlpha(BRICKS_SERVER.Func.GetTheme( 1 ), 225) )
	BRICKS_SERVER.BSHADOWS.EndShadow( 1, 2, 2, 255, 0, 0, false )

	if( transformed ) then
		RestoreGangCardMatrix( matrixX, matrixY, matrixScale )
	end

	local iconSize = h-8 * ss

	draw.RoundedBox(4 * ss, x+4 * ss, y+4 * ss, h-8 * ss, h-8 * ss, BRICKS_SERVER.Func.GetTheme( 3 ))

	local circleX, circleY = MutinyHUD.ToScreen( x+(h/2), y+(h/2) )
	local circleRadius = MutinyHUD.ScaleVal( iconSize/2 )

	if( transformed ) then
		cam.PopModelMatrix()
	end

	render.ClearStencil()
	render.SetStencilEnable( true )

	render.SetStencilWriteMask( 1 )
	render.SetStencilTestMask( 1 )

	render.SetStencilFailOperation( STENCILOPERATION_REPLACE )
	render.SetStencilPassOperation( STENCILOPERATION_ZERO )
	render.SetStencilZFailOperation( STENCILOPERATION_ZERO )
	render.SetStencilCompareFunction( STENCILCOMPARISONFUNCTION_NEVER )
	render.SetStencilReferenceValue( 1 )

	draw.NoTexture()
	surface.SetDrawColor( 0, 0, 0, 255 )
	BRICKS_SERVER.Func.DrawCircle( circleX, circleY, circleRadius, 45 )

	render.SetStencilFailOperation( STENCILOPERATION_ZERO )
	render.SetStencilPassOperation( STENCILOPERATION_REPLACE )
	render.SetStencilZFailOperation( STENCILOPERATION_ZERO )
	render.SetStencilCompareFunction( STENCILCOMPARISONFUNCTION_EQUAL )
	render.SetStencilReferenceValue( 1 )

	iconSize = (not (plyGangInfo or {}).Icon and 32 * ss) or iconSize

	local iconX, iconY, iconW, iconH = MutinyHUD.ToScreenRect( x+(h-iconSize)/2, y+(h-iconSize)/2, iconSize, iconSize )

	surface.SetDrawColor( 255, 255, 255, 255 )
	surface.SetMaterial( (plyGangInfo or {}).Icon or questionMat )
	surface.DrawTexturedRect( iconX, iconY, iconW, iconH )

	render.SetStencilEnable( false )
	render.ClearStencil()

	if( transformed ) then
		RestoreGangCardMatrix( matrixX, matrixY, matrixScale )
	end

	draw.SimpleText( gangName, "GangX_18", x+h+10 * ss, y+h/2+2 * ss, BRICKS_SERVER.Func.GetTheme( 6 ), 0, TEXT_ALIGN_BOTTOM )
	draw.SimpleText( groupName, "GangX_14", x+h+10 * ss, y+h/2-2 * ss, ((plyGangInfo or {}).GroupColor or BRICKS_SERVER.Func.GetTheme( 6 )), 0, 0 )

	MutinyHUD.End()
end )

CachedTerritories = {}

local function CacheTerritories()
    CachedTerritories = ents.FindByClass("bricks_server_territory")
end

hook.Add("OnEntityCreated", "BRS.UpdateTerritoriesCache", function(ent)
    if ent:GetClass() == "bricks_server_territory" then
        table.insert(CachedTerritories, ent)
    end
end)

hook.Add("EntityRemoved", "BRS.RemoveTerritoryFromCache", function(ent)
    if ent:GetClass() == "bricks_server_territory" then
        for i = #CachedTerritories, 1, -1 do
            if CachedTerritories[i] == ent then
                table.remove(CachedTerritories, i)
                break
            end
        end
    end
end)
