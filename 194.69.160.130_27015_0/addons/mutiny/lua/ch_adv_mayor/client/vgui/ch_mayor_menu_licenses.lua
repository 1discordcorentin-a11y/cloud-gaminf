-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_licenses.lua
local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "Gun Licenses", "Grant or revoke gun licenses for anyone in the city" )

	UI.Search( self, "Search players...", function( text )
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
		if IsValid( target ) and target ~= ply then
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

			local hasLicense = target:getDarkRPVar( "HasGunlicense" )

			local row = UI.Row( self.Scroll, UI.Scale( 40 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				if not IsValid( target ) then
					return
				end

				draw.SimpleText( UI.FitText( target:Nick(), "JobCreator:15B", w * 0.34 ), "JobCreator:15B", UI.Scale( 14 ), h / 2 - UI.Scale( 8 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( team.GetName( target:Team() ), "JobCreator:13", UI.Scale( 14 ), h / 2 + UI.Scale( 9 ), team.GetColor( target:Team() ), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )

				local licensed = target:getDarkRPVar( "HasGunlicense" )
				draw.SimpleText( licensed and "Licensed" or "No license", "JobCreator:14", w - UI.Scale( 130 ), h / 2, licensed and UI.Green or UI.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
			end

			local btn = UI.Btn( row, hasLicense and "Revoke" or "Grant", hasLicense and UI.Red or UI.Green, function()
				if not IsValid( target ) then
					return
				end

				net.Start( "CH_Mayor_Net_ManageLicense" )
					net.WriteEntity( target )
					net.WriteBool( not target:getDarkRPVar( "HasGunlicense" ) )
				net.SendToServer()

				timer.Simple( 0.3, function()
					if IsValid( self ) then
						self:Rebuild()
					end
				end )
			end )
			btn:Dock( RIGHT )
			btn:SetWide( UI.Scale( 100 ) )
			btn:DockMargin( 0, UI.Scale( 6 ), UI.Scale( 8 ), UI.Scale( 6 ) )
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "Nobody else is in the city." or "No players match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabLicenses", PANEL, "EditablePanel" )

function CH_Mayor.LicensesMenu()
	CH_Mayor.OpenMenu( "Licenses" )
end

