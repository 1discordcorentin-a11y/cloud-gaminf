-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_lockdown.lua
local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	UI.Header( self, "Lockdown", "Order every citizen off the streets, or call the lockdown back" )

	local status = self:Add( "Panel" )
	status:Dock( TOP )
	status:SetTall( UI.Scale( 62 ) )
	status:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )
	status.Paint = function( s, w, h )
		XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

		local active = GetGlobalBool( "DarkRP_LockDown" )

		draw.SimpleText( "Current status", "JobCreator:13", UI.Scale( 14 ), h / 2 - UI.Scale( 10 ), UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		draw.SimpleText( active and "Lockdown in effect" or "The city is open", "JobCreator:18B", UI.Scale( 14 ), h / 2 + UI.Scale( 10 ), active and UI.Red or UI.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end

	local label = self:Add( "Panel" )
	label:Dock( TOP )
	label:SetTall( UI.Scale( 22 ) )
	label.Paint = function( s, w, h )
		draw.SimpleText( "Reason", "JobCreator:13", 0, h / 2, UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end

	local entry = UI.Entry( self, "Enter a reason...", false )
	entry:Dock( TOP )
	entry:SetTall( UI.Scale( 32 ) )
	entry:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 10 ) )

	if entry.SetText then
		entry:SetText( "Reason" )
	end

	local btn = UI.Btn( self, "Start Lockdown", UI.Red, function()
		if GetGlobalBool( "DarkRP_LockDown" ) then
			net.Start( "CH_Mayor_Net_StopLockdown" )
			net.SendToServer()
		else
			local text = UI.Clean( UI.EntryText( entry ) )

			net.Start( "CH_Mayor_Net_StartLockdown" )
				net.WriteString( text )
			net.SendToServer()
		end
	end )
	btn:Dock( TOP )
	btn:SetTall( UI.Scale( 46 ) )
	btn:DockMargin( 0, 0, UI.Scale( 6 ), 0 )
	local baseThink = btn.Think

	btn.LockState = nil
	btn.Think = function( s )
		if baseThink then
			baseThink( s )
		end

		local active = GetGlobalBool( "DarkRP_LockDown" )

		if s.LockState ~= active then
			s.LockState = active

			s:SetText( active and "Stop Lockdown" or "Start Lockdown" )
			UI.SetBtnColor( s, active and UI.Green or UI.Red )
		end
	end
end

vgui.Register( "CH_Mayor.TabLockdown", PANEL, "EditablePanel" )

function CH_Mayor.LockdownMenu()
	CH_Mayor.OpenMenu( "Lockdown" )
end

