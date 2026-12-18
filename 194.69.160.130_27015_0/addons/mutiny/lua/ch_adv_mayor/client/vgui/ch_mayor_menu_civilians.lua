-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_civilians.lua
local PANEL = {}

local function targetHeader( body, target )
	local UI = CH_Mayor.UI

	local head = body:Add( "Panel" )
	head:Dock( TOP )
	head:SetTall( UI.Scale( 58 ) )
	head:DockMargin( 0, 0, 0, UI.Scale( 8 ) )
	head.Paint = function( s, w, h )
		XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

		if not IsValid( target ) then
			return
		end

		draw.SimpleText( UI.FitText( target:Nick(), "JobCreator:17B", w - UI.Scale( 80 ) ), "JobCreator:17B", UI.Scale( 68 ), h / 2 - UI.Scale( 9 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		draw.SimpleText( team.GetName( target:Team() ), "JobCreator:14", UI.Scale( 68 ), h / 2 + UI.Scale( 10 ), team.GetColor( target:Team() ), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end

	local icon = UI.SpawnIcon( head, target:GetModel(), UI.Scale( 46 ) )
	icon:SetPos( UI.Scale( 10 ), UI.Scale( 6 ) )

	return head
end

local function fieldLabel( body, text )
	local UI = CH_Mayor.UI

	local pnl = body:Add( "Panel" )
	pnl:Dock( TOP )
	pnl:SetTall( UI.Scale( 22 ) )
	pnl.Paint = function( s, w, h )
		draw.SimpleText( text, "JobCreator:13", 0, h / 2, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end

	return pnl
end

function CH_Mayor.WantedPlayerMenu( target )
	local UI = CH_Mayor.UI

	if not IsValid( target ) then
		return
	end

	if not XeninUI or not XeninUI.Frame then
		return
	end

	if IsValid( CH_Mayor.SubPanel ) then
		CH_Mayor.SubPanel:Remove()
	end

	local frame = vgui.Create( "XeninUI.Frame" )
	CH_Mayor.SubPanel = frame

	frame:SetSize( UI.Scale( 430 ), UI.Scale( 300 ) )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "Wanted Player" )

	local body = frame:Add( "Panel" )
	body:Dock( FILL )
	body:DockPadding( UI.Scale( 12 ), UI.Scale( 8 ), UI.Scale( 12 ), UI.Scale( 12 ) )

	targetHeader( body, target )

	fieldLabel( body, "Wanted time in seconds" )

	local timeEntry = UI.Entry( body, "30", true )
	timeEntry:Dock( TOP )
	timeEntry:SetTall( UI.Scale( 30 ) )
	timeEntry:DockMargin( 0, 0, 0, UI.Scale( 8 ) )

	if timeEntry.SetText then
		timeEntry:SetText( "30" )
	end

	fieldLabel( body, "Reason" )

	local reasonEntry = UI.Entry( body, "Enter reason...", false )
	reasonEntry:Dock( TOP )
	reasonEntry:SetTall( UI.Scale( 30 ) )
	reasonEntry:DockMargin( 0, 0, 0, UI.Scale( 12 ) )

	local confirm = UI.Btn( body, "Make Wanted", UI.Red, function()
		local reason = string.Trim( UI.Clean( UI.EntryText( reasonEntry ) ) )
		local time = tonumber( UI.EntryText( timeEntry ) )

		if reason == "" then
			UI.Notify( "You must supply a reason", true )
			return
		end

		if not time or time <= 0 then
			UI.Notify( "You must supply a time", true )
			return
		end

		time = math.Clamp( math.floor( time ), 1, 255 )

		net.Start( "CH_Mayor_Net_WantedPlayer" )
			net.WriteEntity( target )
			net.WriteString( reason )
			net.WriteUInt( time, 8 )
		net.SendToServer()

		timer.Simple( 0.3, CH_Mayor.RefreshMenu )

		frame:Remove()
	end )
	confirm:Dock( TOP )
	confirm:SetTall( UI.Scale( 40 ) )

	return frame
end

function CH_Mayor.WarrantPlayerMenu( target )
	local UI = CH_Mayor.UI

	if not IsValid( target ) then
		return
	end

	if not XeninUI or not XeninUI.Frame then
		return
	end

	if IsValid( CH_Mayor.SubPanel ) then
		CH_Mayor.SubPanel:Remove()
	end

	local frame = vgui.Create( "XeninUI.Frame" )
	CH_Mayor.SubPanel = frame

	frame:SetSize( UI.Scale( 430 ), UI.Scale( 260 ) )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "Warrant Player" )

	local body = frame:Add( "Panel" )
	body:Dock( FILL )
	body:DockPadding( UI.Scale( 12 ), UI.Scale( 8 ), UI.Scale( 12 ), UI.Scale( 12 ) )

	targetHeader( body, target )

	fieldLabel( body, "Reason" )

	local reasonEntry = UI.Entry( body, "Enter reason...", false )
	reasonEntry:Dock( TOP )
	reasonEntry:SetTall( UI.Scale( 30 ) )
	reasonEntry:DockMargin( 0, 0, 0, UI.Scale( 12 ) )

	local confirm = UI.Btn( body, "Search Warrant", UI.Red, function()
		local reason = string.Trim( UI.Clean( UI.EntryText( reasonEntry ) ) )

		if reason == "" then
			UI.Notify( "You must supply a reason", true )
			return
		end

		net.Start( "CH_Mayor_Net_WarrantPlayer" )
			net.WriteEntity( target )
			net.WriteString( reason )
		net.SendToServer()

		timer.Simple( 0.3, CH_Mayor.RefreshMenu )

		frame:Remove()
	end )
	confirm:Dock( TOP )
	confirm:SetTall( UI.Scale( 40 ) )

	return frame
end

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "Civilians", "Mark citizens as wanted or issue a search warrant" )

	UI.Search( self, "Search civilians...", function( text )
		self.Filter = text
		self:Rebuild()
	end )

	self.Scroll = UI.Scroll( self )

	self:Rebuild()
end

function PANEL:Rebuild()
	local UI = CH_Mayor.UI

	if not IsValid( self.Scroll ) then
		return
	end

	self.Scroll:Clear()

	local ply = LocalPlayer()
	local list = {}

	for _, target in ipairs( player.GetAll() ) do
		if IsValid( target ) and target ~= ply and not target:CH_Mayor_IsGovTeam() then
			table.insert( list, target )
		end
	end

	table.sort( list, function( a, b )
		return string.lower( a:Nick() ) < string.lower( b:Nick() )
	end )

	local shown = 0

	for _, target in ipairs( list ) do
		if UI.Match( self.Filter, target:Nick(), team.GetName( target:Team() ) ) then
			shown = shown + 1

			local row = UI.Row( self.Scroll, UI.Scale( 40 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				if not IsValid( target ) then
					return
				end

				draw.SimpleText( UI.FitText( target:Nick(), "JobCreator:15B", w * 0.4 ), "JobCreator:15B", UI.Scale( 14 ), h / 2 - UI.Scale( 8 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( team.GetName( target:Team() ), "JobCreator:13", UI.Scale( 14 ), h / 2 + UI.Scale( 9 ), team.GetColor( target:Team() ), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			end

			if not ( CH_Mayor.WarrantedPlayers or {} )[ target ] then
				local warrant = UI.Btn( row, "Warrant", UI.Red, function()
					CH_Mayor.WarrantPlayerMenu( target )
				end )
				warrant:Dock( RIGHT )
				warrant:SetWide( UI.Scale( 100 ) )
				warrant:DockMargin( 0, UI.Scale( 6 ), UI.Scale( 8 ), UI.Scale( 6 ) )
			end

			if not target:isWanted() then
				local wanted = UI.Btn( row, "Wanted", UI.Red, function()
					CH_Mayor.WantedPlayerMenu( target )
				end )
				wanted:Dock( RIGHT )
				wanted:SetWide( UI.Scale( 100 ) )
				wanted:DockMargin( 0, UI.Scale( 6 ), UI.Scale( 8 ), UI.Scale( 6 ) )
			end
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "There are no civilians in the city." or "No civilians match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabCivilians", PANEL, "EditablePanel" )

function CH_Mayor.CiviliansMenu()
	CH_Mayor.OpenMenu( "Civilians" )
end

