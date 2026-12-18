-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_officials.lua
local PANEL = {}

function CH_Mayor.PromotePlayerMenu( target )
	local UI = CH_Mayor.UI

	if not IsValid( target ) then
		return
	end

	if not XeninUI or not XeninUI.Frame then
		return
	end

	if IsValid( CH_Mayor.PromotePanel ) then
		CH_Mayor.PromotePanel:Remove()
	end

	local teams = CH_Mayor.Config.PromotableTeams[ team.GetName( target:Team() ) ]
	if not teams then
		UI.Notify( "That job cannot be promoted", true )
		return
	end

	local frame = vgui.Create( "XeninUI.Frame" )
	CH_Mayor.PromotePanel = frame

	frame:SetSize( UI.Scale( 420 ), UI.Scale( 300 ) )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "Promote Player" )

	local body = frame:Add( "Panel" )
	body:Dock( FILL )
	body:DockPadding( UI.Scale( 12 ), UI.Scale( 8 ), UI.Scale( 12 ), UI.Scale( 12 ) )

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

	local label = body:Add( "Panel" )
	label:Dock( TOP )
	label:SetTall( UI.Scale( 24 ) )
	label.Paint = function( s, w, h )
		draw.SimpleText( "Pick the job to promote them into", "JobCreator:14", 0, h / 2, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end

	local scroll = UI.Scroll( body )

	for _, jobName in pairs( teams ) do
		local btn = UI.Btn( scroll, jobName, UI.Green, function()
			if not IsValid( target ) then
				return
			end

			net.Start( "CH_Mayor_Net_PromotePlayer" )
				net.WriteEntity( target )
				net.WriteString( jobName )
			net.SendToServer()

			timer.Simple( 0.3, CH_Mayor.RefreshMenu )

			frame:Remove()
		end )
		btn:Dock( TOP )
		btn:SetTall( UI.Scale( 38 ) )
		btn:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 6 ) )
	end

	return frame
end

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "Government Officials", "Promote or demote the officials serving your city" )

	UI.Search( self, "Search officials...", function( text )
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
		if IsValid( target ) and target ~= ply and target:CH_Mayor_IsGovTeam() then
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

			local demote = UI.Btn( row, "Demote", UI.Red, function()
				if not IsValid( target ) then
					return
				end

				net.Start( "CH_Mayor_Net_DemotePlayer" )
					net.WriteEntity( target )
				net.SendToServer()

				timer.Simple( 0.3, function()
					if IsValid( self ) then
						self:Rebuild()
					end
				end )
			end )
			demote:Dock( RIGHT )
			demote:SetWide( UI.Scale( 100 ) )
			demote:DockMargin( 0, UI.Scale( 6 ), UI.Scale( 8 ), UI.Scale( 6 ) )

			if CH_Mayor.Config.PromotableTeams[ team.GetName( target:Team() ) ] then
				local promote = UI.Btn( row, "Promote", UI.Green, function()
					CH_Mayor.PromotePlayerMenu( target )
				end )
				promote:Dock( RIGHT )
				promote:SetWide( UI.Scale( 100 ) )
				promote:DockMargin( 0, UI.Scale( 6 ), UI.Scale( 8 ), UI.Scale( 6 ) )
			end
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "No government officials are on duty." or "No officials match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabOfficials", PANEL, "EditablePanel" )

function CH_Mayor.OfficialsMenu()
	CH_Mayor.OpenMenu( "Officials" )
end

