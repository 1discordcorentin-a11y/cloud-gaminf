-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_wanted.lua
local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "Wanted List", "Everyone the police are currently hunting" )

	UI.Search( self, "Search wanted players...", function( text )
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

	for _, target in ipairs( player.GetAll() ) do
		if IsValid( target ) and target:isWanted() then
			table.insert( list, target )
		end
	end

	table.sort( list, function( a, b )
		return string.lower( a:Nick() ) < string.lower( b:Nick() )
	end )

	local shown = 0

	for _, target in ipairs( list ) do
		local reason = UI.Clean( target:getWantedReason() )

		if UI.Match( self.Filter, target:Nick(), reason ) then
			shown = shown + 1

			local row = UI.Row( self.Scroll, UI.Scale( 40 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				if not IsValid( target ) then
					return
				end

				draw.SimpleText( UI.FitText( target:Nick(), "JobCreator:15B", w * 0.4 ), "JobCreator:15B", UI.Scale( 14 ), h / 2 - UI.Scale( 8 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( UI.FitText( reason, "JobCreator:13", w - UI.Scale( 140 ) ), "JobCreator:13", UI.Scale( 14 ), h / 2 + UI.Scale( 9 ), UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			end

			local cancel = UI.Btn( row, "Cancel", UI.Surface, function()
				if not IsValid( target ) then
					return
				end

				net.Start( "CH_Mayor_Net_MakeUnwanted" )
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
		UI.Empty( self.Scroll, self.Filter == "" and "Nobody is wanted right now." or "No wanted players match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabWanted", PANEL, "EditablePanel" )

function CH_Mayor.WantedMenu()
	CH_Mayor.OpenMenu( "Wanted" )
end

