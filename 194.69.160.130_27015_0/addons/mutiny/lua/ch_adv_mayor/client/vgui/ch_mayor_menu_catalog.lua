-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_catalog.lua
local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "City Catalog", "Buy city property with the vault, then look where you want it placed" )

	UI.Search( self, "Search the catalog...", function( text )
		self.Filter = text
		self:Rebuild()
	end )

	self.Scroll = UI.Scroll( self )

	self:Rebuild()

	self.SkipFirstSwitch = true
end

function PANEL:Rebuild()
	local UI = CH_Mayor.UI

	if not IsValid( self.Scroll ) then
		return
	end

	self.Scroll:Clear()

	local money = CH_Mayor.VaultMoney
	local order = {}

	for key, item in pairs( CH_Mayor.Catalog ) do
		table.insert( order, { key = key, item = item } )
	end

	table.sort( order, function( a, b )
		return string.lower( a.item.Name or a.key ) < string.lower( b.item.Name or b.key )
	end )

	local shown = 0

	for _, entry in ipairs( order ) do
		local key = entry.key
		local item = entry.item

		if UI.Match( self.Filter, item.Name, item.Description, key ) then
			shown = shown + 1

			local affordable = money > item.Price

			local row = UI.Row( self.Scroll, UI.Scale( 100 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				local textX = UI.Scale( 104 )
				local rightX = w - UI.Scale( 174 )

				draw.SimpleText( UI.FitText( item.Name or key, "JobCreator:16B", rightX - textX ), "JobCreator:16B", textX, UI.Scale( 22 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( DarkRP.formatMoney( item.Price ), "JobCreator:17B", rightX, UI.Scale( 22 ), affordable and UI.Green or UI.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER )

				local wrapped = DarkRP.textWrap( UI.Clean( item.Description ), "JobCreator:13", math.max( rightX - textX, UI.Scale( 60 ) ) )
				draw.DrawText( wrapped, "JobCreator:13", textX, UI.Scale( 36 ), UI.SubMuted, TEXT_ALIGN_LEFT )
			end

			local icon = UI.SpawnIcon( row, item.Model, UI.Scale( 84 ) )
			icon:SetPos( UI.Scale( 10 ), UI.Scale( 8 ) )

			local btn = UI.Btn( row, affordable and "Purchase Item" or "Cannot Afford", affordable and UI.Green or UI.Red, function()
				if not affordable then
					UI.Notify( "The city cannot afford this item", true )
					return
				end

				net.Start( "CH_Mayor_Net_BuyCatalogItem" )
					net.WriteString( key )
				net.SendToServer()

				CH_Mayor.CloseMenu()
			end )
			btn:Dock( RIGHT )
			btn:SetWide( UI.Scale( 150 ) )
			btn:DockMargin( 0, UI.Scale( 28 ), UI.Scale( 12 ), UI.Scale( 28 ) )
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "The catalog is empty." or "No items match that search." )
	end
end

function PANEL:OnSwitchedTo()
	if self.SkipFirstSwitch then
		self.SkipFirstSwitch = nil
		return
	end

	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabCatalog", PANEL, "EditablePanel" )

function CH_Mayor.CatalogMenu()
	CH_Mayor.OpenMenu( "Catalog" )
end

