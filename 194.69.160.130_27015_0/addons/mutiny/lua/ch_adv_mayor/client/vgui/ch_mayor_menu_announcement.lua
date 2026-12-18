-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_announcement.lua
CH_Mayor.AnnouncementText = CH_Mayor.AnnouncementText or "No announcement at the moment"

local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	UI.Header( self, "City Announcement", "Updating your announcement notifies every citizen of your city" )

	local box = self:Add( "Panel" )
	box:Dock( TOP )
	box:SetTall( UI.Scale( 190 ) )
	box:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )
	box.Paint = function( s, w, h )
		XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )
	end

	local entry = box:Add( "DTextEntry" )
	entry:Dock( FILL )
	entry:DockMargin( UI.Scale( 12 ), UI.Scale( 10 ), UI.Scale( 12 ), UI.Scale( 10 ) )
	entry:SetFont( "JobCreator:16" )
	entry:SetTextColor( UI.TextPrimary )
	entry:SetMultiline( true )
	entry:SetAllowNonAsciiCharacters( false )
	entry:SetDrawBackground( false )
	entry:SetValue( CH_Mayor.AnnouncementText )

	self.Entry = entry

	local update = UI.Btn( self, "Update Announcement", UI.Accent, function()
		if not IsValid( entry ) then
			return
		end

		local text = entry:GetValue()

		if not text or string.Trim( text ) == "" then
			text = "No announcement at the moment"

			entry:SetValue( text )
		end

		CH_Mayor.AnnouncementText = text

		net.Start( "CH_Mayor_Net_UpdateMayorAnnouncement" )
			net.WriteString( text )
		net.SendToServer()

		UI.Notify( "City announcement updated" )
	end )
	update:Dock( TOP )
	update:SetTall( UI.Scale( 44 ) )
	update:DockMargin( 0, 0, UI.Scale( 6 ), 0 )
end

vgui.Register( "CH_Mayor.TabAnnouncement", PANEL, "EditablePanel" )

function CH_Mayor.AnnouncementMenu()
	CH_Mayor.OpenMenu( "Announcement" )
end

