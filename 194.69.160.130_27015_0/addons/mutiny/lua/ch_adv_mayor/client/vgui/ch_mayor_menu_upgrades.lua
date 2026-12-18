-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_upgrades.lua
local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "City Upgrades", "Spend city funds on permanent upgrades for your officials" )

	UI.Search( self, "Search upgrades...", function( text )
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

	local money = CH_Mayor.VaultMoney
	local order = {}

	for key, upgrade in pairs( CH_Mayor.Upgrades ) do
		table.insert( order, { key = key, upgrade = upgrade } )
	end

	table.sort( order, function( a, b )
		return string.lower( a.upgrade.Name or a.key ) < string.lower( b.upgrade.Name or b.key )
	end )

	local shown = 0

	for _, entry in ipairs( order ) do
		local key = entry.key
		local upgrade = entry.upgrade

		if UI.Match( self.Filter, upgrade.Name, upgrade.Description, key ) then
			shown = shown + 1

			local maxLevel = upgrade.MaxLevel or 1
			local level = CH_Mayor.UpgradeLevels[ key ] or 0
			local nextLevel = upgrade.Levels and upgrade.Levels[ math.Clamp( level + 1, 1, maxLevel ) ]
			local maxed = level >= maxLevel
			local price = nextLevel and nextLevel.Price or 0
			local affordable = money > price

			local row = UI.Row( self.Scroll, UI.Scale( 96 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				local textX = UI.Scale( 82 )
				local rightX = w - UI.Scale( 174 )

				if upgrade.Icon then
					surface.SetDrawColor( 230, 230, 230, 255 )
					surface.SetMaterial( upgrade.Icon )
					surface.DrawTexturedRect( UI.Scale( 14 ), h / 2 - UI.Scale( 26 ), UI.Scale( 52 ), UI.Scale( 52 ) )
				end

				draw.SimpleText( UI.FitText( upgrade.Name or key, "JobCreator:16B", rightX - textX ), "JobCreator:16B", textX, UI.Scale( 20 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( UI.FitText( UI.Clean( upgrade.Description ), "JobCreator:13", rightX - textX ), "JobCreator:13", textX, UI.Scale( 39 ), UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )

				local nextText = "Maxed out"
				if not maxed and nextLevel then
					nextText = "Next level: " .. UI.Clean( nextLevel.Description )
				end

				draw.SimpleText( UI.FitText( nextText, "JobCreator:13", rightX - textX ), "JobCreator:13", textX, UI.Scale( 57 ), maxed and UI.Green or UI.Accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )

				if not maxed then
					draw.SimpleText( DarkRP.formatMoney( price ), "JobCreator:17B", rightX, UI.Scale( 20 ), affordable and UI.Green or UI.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )
				end

				local barW = math.max( rightX - textX, UI.Scale( 40 ) )
				local barY = h - UI.Scale( 24 )
				local barH = UI.Scale( 12 )

				XeninUI:DrawRoundedBox( UI.Scale( 3 ), textX, barY, barW, barH, UI.Background )
				XeninUI:DrawRoundedBox( UI.Scale( 3 ), textX, barY, barW * math.Clamp( level / maxLevel, 0, 1 ), barH, maxed and UI.Green or UI.Accent )

				draw.SimpleText( "Level " .. level .. " / " .. maxLevel, "JobCreator:12", textX + barW / 2, barY + barH / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
			end

			local label = "Purchase Upgrade"
			local col = UI.Green

			if maxed then
				label = "Maxed Out"
				col = UI.Surface
			elseif not affordable then
				label = "Cannot Afford"
				col = UI.Red
			end

			local btn = UI.Btn( row, label, col, function()
				if maxed then
					UI.Notify( "This upgrade is already maxed out", true )
					return
				end

				if not affordable then
					UI.Notify( "The city cannot afford this upgrade", true )
					return
				end

				net.Start( "CH_Mayor_Net_BuyUpgrade" )
					net.WriteString( key )
				net.SendToServer()

				timer.Simple( 0.2, function()
					if IsValid( self ) then
						self:Rebuild()
					end
				end )
			end )
			btn:Dock( RIGHT )
			btn:SetWide( UI.Scale( 150 ) )
			btn:DockMargin( 0, UI.Scale( 26 ), UI.Scale( 12 ), UI.Scale( 26 ) )
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "No upgrades are configured." or "No upgrades match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabUpgrades", PANEL, "EditablePanel" )

function CH_Mayor.UpgradesMenu()
	CH_Mayor.OpenMenu( "Upgrades" )
end

