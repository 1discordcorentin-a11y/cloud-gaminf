-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_statistics.lua
local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "Your Statistics", "Everything you have done across every term as mayor" )

	UI.Search( self, "Search statistics...", function( text )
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

	local stats = LocalPlayer().CH_Mayor_Stats

	if not stats then
		UI.Empty( self.Scroll, "Your statistics have not loaded yet." )
		return
	end

	local rows = {
		{ label = "Total warrants placed", value = string.Comma( stats[ "WarrantsPlaced" ] or 0 ) .. " warrants" },
		{ label = "Total players wanted", value = string.Comma( stats[ "PlayersWanted" ] or 0 ) .. " players" },
		{ label = "Total times elected as mayor", value = string.Comma( stats[ "TimesElected" ] or 0 ) .. " times" },
		{ label = "Total successful vault robberies during your terms", value = string.Comma( stats[ "VaultRobbed" ] or 0 ) .. " robberies" },
		{ label = "Total playtime as mayor", value = CH_Mayor.FormatPlaytime( stats[ "TotalPlaytime" ] or 0 ) },
		{ label = "Total players demoted", value = string.Comma( stats[ "PlayersDemoted" ] or 0 ) .. " players" },
		{ label = "Total players promoted", value = string.Comma( stats[ "PlayersPromoted" ] or 0 ) .. " players" },
		{ label = "Total capital you added to the mayor vault", value = DarkRP.formatMoney( stats[ "CapitalAdded" ] or 0 ) },
		{ label = "Total lockdowns initiated", value = string.Comma( stats[ "LockdownsInitiated" ] or 0 ) .. " lockdowns" },
		{ label = "Total lotteries started", value = string.Comma( stats[ "LotteriesStarted" ] or 0 ) .. " lotteries" },
	}

	local shown = 0

	for _, entry in ipairs( rows ) do
		if UI.Match( self.Filter, entry.label, entry.value ) then
			shown = shown + 1

			local row = UI.Row( self.Scroll, UI.Scale( 36 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				draw.SimpleText( UI.FitText( entry.label, "JobCreator:15", w * 0.66 ), "JobCreator:15", UI.Scale( 14 ), h / 2, UI.TextSecondary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( entry.value, "JobCreator:15B", w - UI.Scale( 14 ), h / 2, UI.TextPrimary, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
			end
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, "No statistics match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabStatistics", PANEL, "EditablePanel" )

function CH_Mayor.StatisticsMenu()
	CH_Mayor.OpenMenu( "Statistics" )
end

