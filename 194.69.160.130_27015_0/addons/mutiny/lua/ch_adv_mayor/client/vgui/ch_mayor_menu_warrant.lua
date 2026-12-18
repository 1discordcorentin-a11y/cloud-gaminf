-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_warrant.lua
CH_Mayor.WarrantedPlayers = CH_Mayor.WarrantedPlayers or {}

net.Receive( "CH_Mayor_Net_RemoveWarrantedPlayer", function( len, ply )
	local target = net.ReadEntity()

	CH_Mayor.WarrantedPlayers[ target ] = nil
end )

net.Receive( "CH_Mayor_Net_UpdateWarrants", function( len, ply )
	local amount_of_entries = net.ReadUInt( 6 )

	for i = 1, amount_of_entries do
		local target = net.ReadEntity()
		local reason = net.ReadString()
		local time = net.ReadDouble()

		CH_Mayor.WarrantedPlayers[ target ] = {
			warrant_reason = reason,
			warrant_time = time,
		}
	end
end )

local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "Search Warrants", "Active search warrants and the time they have left" )

	UI.Search( self, "Search warrants...", function( text )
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

	local list = {}

	for target, data in pairs( CH_Mayor.WarrantedPlayers ) do
		if IsValid( target ) and data and math.Round( data.warrant_time - CurTime() ) > 0 then
			table.insert( list, { ply = target, data = data } )
		end
	end

	table.sort( list, function( a, b )
		return string.lower( a.ply:Nick() ) < string.lower( b.ply:Nick() )
	end )

	local shown = 0

	for _, entry in ipairs( list ) do
		local target = entry.ply
		local data = entry.data
		local reason = UI.Clean( data.warrant_reason )

		if UI.Match( self.Filter, target:Nick(), reason ) then
			shown = shown + 1

			local row = UI.Row( self.Scroll, UI.Scale( 40 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				if not IsValid( target ) then
					return
				end

				draw.SimpleText( UI.FitText( target:Nick(), "JobCreator:15B", w * 0.4 ), "JobCreator:15B", UI.Scale( 14 ), h / 2 - UI.Scale( 8 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( UI.FitText( reason, "JobCreator:13", w - UI.Scale( 210 ) ), "JobCreator:13", UI.Scale( 14 ), h / 2 + UI.Scale( 9 ), UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )

				local left = math.Round( data.warrant_time - CurTime() )
				if left > 0 then
					draw.SimpleText( string.ToMinutesSeconds( left ), "JobCreator:15", w - UI.Scale( 124 ), h / 2, UI.TextSecondary, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
				else
					draw.SimpleText( "Expired", "JobCreator:15", w - UI.Scale( 124 ), h / 2, UI.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
				end
			end

			local cancel = UI.Btn( row, "Cancel", UI.Surface, function()
				if not IsValid( target ) then
					return
				end

				net.Start( "CH_Mayor_Net_MakeUnwarrant" )
					net.WriteEntity( target )
				net.SendToServer()

				timer.Simple( 0.3, function()
					if IsValid( self ) then
						self:Rebuild()
					end
				end )
			end )
			cancel:Dock( RIGHT )
			cancel:SetWide( UI.Scale( 100 ) )
			cancel:DockMargin( 0, UI.Scale( 6 ), UI.Scale( 8 ), UI.Scale( 6 ) )
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "There are no active search warrants." or "No warrants match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabWarrant", PANEL, "EditablePanel" )

function CH_Mayor.WarrantMenu()
	CH_Mayor.OpenMenu( "Warrants" )
end

