-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_dashboard.lua
local PANEL = {}

local function vaultCard( parent, title, amountFn, limitFn, label, col, netMessage )
	local UI = CH_Mayor.UI

	local card = parent:Add( "Panel" )
	card:Dock( TOP )
	card:SetTall( UI.Scale( 88 ) )
	card:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )
	card:DockPadding( UI.Scale( 12 ), UI.Scale( 30 ), UI.Scale( 12 ), UI.Scale( 12 ) )
	card.Paint = function( s, w, h )
		XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

		draw.SimpleText( title, "JobCreator:15B", UI.Scale( 12 ), UI.Scale( 16 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
		draw.SimpleText( DarkRP.formatMoney( amountFn() ) .. " of " .. DarkRP.formatMoney( limitFn() ) .. " used", "JobCreator:13", w - UI.Scale( 12 ), UI.Scale( 16 ), UI.SubMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
	end

	local row = card:Add( "Panel" )
	row:Dock( FILL )

	local entry

	local btn = UI.Btn( row, label, col, function()
		local amount = tonumber( UI.EntryText( entry ) )

		if not amount or amount <= 0 then
			UI.Notify( "You must supply a number higher than 0", true )
			return
		end

		amount = math.floor( amount )
		if amount > 4294967295 then
			UI.Notify( "That amount is too large", true )
			return
		end

		net.Start( netMessage )
			net.WriteUInt( amount, 32 )
		net.SendToServer()

		if IsValid( entry ) and entry.SetText then
			entry:SetText( "0" )
		end
	end )
	btn:Dock( RIGHT )
	btn:SetWide( UI.Scale( 140 ) )

	entry = UI.Entry( row, "0", true )
	entry:Dock( FILL )
	entry:DockMargin( 0, 0, UI.Scale( 8 ), 0 )

	return card
end

function PANEL:Init()
	local UI = CH_Mayor.UI
	local ply = LocalPlayer()

	UI.Header( self, "Welcome back, " .. ply:Nick(), "This is your mayoral dashboard. You manage your city from here." )

	local strip = self:Add( "Panel" )
	strip:Dock( TOP )
	strip:SetTall( UI.Scale( 86 ) )
	strip:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )

	local cards = {}

	cards[ 1 ] = UI.StatCard( strip, "City Funds", function()
		return DarkRP.formatMoney( CH_Mayor.VaultMoney )
	end, function()
		return "Maximum " .. DarkRP.formatMoney( CH_Mayor.MaxVaultMoney )
	end, UI.Green )

	cards[ 2 ] = UI.StatCard( strip, "Government Officials", function()
		return CH_Mayor.GetGovCount() .. " on duty"
	end )

	cards[ 3 ] = UI.StatCard( strip, "City Residents", function()
		return player.GetCount() .. " online"
	end )

	strip.PerformLayout = function( s )
		local w = s:GetWide()
		local h = s:GetTall()
		local gap = UI.Scale( 8 )
		local cw = ( w - gap * 2 ) / 3

		for i = 1, 3 do
			if IsValid( cards[ i ] ) then
				cards[ i ]:SetPos( math.Round( ( i - 1 ) * ( cw + gap ) ), 0 )
				cards[ i ]:SetSize( math.Round( cw ), h )
			end
		end
	end

	local scroll = UI.Scroll( self )

	if CH_Mayor.Config.EnableDeposit then
		vaultCard( scroll, "Deposit into the city vault", function()
			return CH_Mayor.DepositAmount
		end, function()
			return CH_Mayor.DepositLimit
		end, "Deposit", UI.Green, "CH_Mayor_Net_DepositMoneyVault" )
	end

	if CH_Mayor.Config.EnableWithdraw then
		vaultCard( scroll, "Withdraw from the city vault", function()
			return CH_Mayor.WithdrawAmount
		end, function()
			return CH_Mayor.WithdrawLimit
		end, "Withdraw", UI.Blue, "CH_Mayor_Net_WithdrawMoneyVault" )
	end

	if CH_Mayor.Economy and CH_Mayor.Economy.DashboardMenu then
		local eco = UI.Btn( scroll, "Economy Centre", UI.Accent, function()
			CH_Mayor.CloseMenu()

			CH_Mayor.Economy.DashboardMenu()
		end )
		eco:Dock( TOP )
		eco:SetTall( UI.Scale( 44 ) )
		eco:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )
	end

	if not CH_Mayor.Config.EnableDeposit and not CH_Mayor.Config.EnableWithdraw and not CH_Mayor.Economy then
		UI.Empty( scroll, "Nothing to manage here right now." )
	end
end

vgui.Register( "CH_Mayor.TabDashboard", PANEL, "EditablePanel" )

function CH_Mayor.DashboardMenu()
	CH_Mayor.OpenMenu( "Dashboard" )
end

