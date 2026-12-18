-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_taxes.lua
CH_Mayor.TeamTaxes = CH_Mayor.TeamTaxes or {}

net.Receive( "CH_Mayor_Net_NetworkTeamTaxes", function( len, ply )
	local amount_of_entries = net.ReadUInt( 12 )

	for i = 1, amount_of_entries do
		local team = net.ReadString()
		local salary = net.ReadUInt( 32 )
		local tax = net.ReadUInt( 32 )
		local model = net.ReadString()

		CH_Mayor.TeamTaxes[ team ] = {
			team_salary = salary,
			team_tax = tax,
			team_model = model,
		}
	end
end )

local PANEL = {}

local function setEntryValue( entry, value )
	if not IsValid( entry ) then
		return
	end

	if entry.SetText then
		entry:SetText( tostring( value ) )
	elseif IsValid( entry.textentry ) then
		entry.textentry:SetValue( tostring( value ) )
	end
end

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""
	self.Entries = {}

	UI.Header( self, "Taxes", "Set the income tax percentage each job pays into the city vault" )

	UI.Search( self, "Search jobs...", function( text )
		self.Filter = text
		self:Rebuild()
	end )

	local setAll = UI.Btn( self, "Set All Taxes", UI.Accent, function()
		self:SetAllTaxes()
	end )
	setAll:Dock( BOTTOM )
	setAll:SetTall( UI.Scale( 40 ) )
	setAll:DockMargin( 0, UI.Scale( 8 ), UI.Scale( 6 ), 0 )

	self.Scroll = UI.Scroll( self )

	self:Rebuild()

	self.SkipFirstSwitch = true
end

function PANEL:SendTax( teamName, entry )
	local UI = CH_Mayor.UI
	local tax = tonumber( UI.EntryText( entry ) )

	if not tax then
		UI.Notify( "You must insert a number to update the taxes", true )
		return
	end

	tax = math.floor( tax )

	if tax <= 0 or tax > 100 then
		UI.Notify( "The tax must be between 1 and 100", true )
		return
	end

	net.Start( "CH_Mayor_Net_UpdateTeamTax" )
		net.WriteString( teamName )
		net.WriteUInt( tax, 7 )
	net.SendToServer()

	UI.Notify( teamName .. " tax set to " .. tax .. " percent" )
end

function PANEL:SetAllTaxes()
	local UI = CH_Mayor.UI

	Derma_StringRequest( "Set Tax for All", "Enter the tax percentage you want to set for every job:", "", function( input )
		local tax = tonumber( input )

		if not tax then
			UI.Notify( "You must enter a valid number", true )
			return
		end

		tax = math.floor( tax )

		if tax <= 0 or tax > 100 then
			UI.Notify( "The tax must be between 1 and 100", true )
			return
		end

		net.Start( "CH_Mayor_Net_UpdateTeamTaxAll" )
			net.WriteUInt( tax, 7 )
		net.SendToServer()

		for teamName, data in pairs( CH_Mayor.TeamTaxes ) do
			data.team_tax = tax
		end

		for _, entry in pairs( self.Entries ) do
			setEntryValue( entry, tax )
		end
	end )
end

function PANEL:Rebuild()
	local UI = CH_Mayor.UI

	if not IsValid( self.Scroll ) then
		return
	end

	self.Scroll:Clear()
	self.Entries = {}

	local order = {}

	for teamName, data in pairs( CH_Mayor.TeamTaxes ) do
		table.insert( order, teamName )
	end

	table.sort( order, function( a, b )
		return string.lower( a ) < string.lower( b )
	end )

	local shown = 0

	for _, teamName in ipairs( order ) do
		local data = CH_Mayor.TeamTaxes[ teamName ]

		if data and UI.Match( self.Filter, teamName ) then
			shown = shown + 1

			local row = UI.Row( self.Scroll, UI.Scale( 54 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				draw.SimpleText( UI.FitText( teamName, "JobCreator:15B", w * 0.45 ), "JobCreator:15B", UI.Scale( 66 ), h / 2 - UI.Scale( 8 ), UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
				draw.SimpleText( "Salary " .. DarkRP.formatMoney( data.team_salary ), "JobCreator:13", UI.Scale( 66 ), h / 2 + UI.Scale( 9 ), UI.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			end

			local icon = UI.SpawnIcon( row, data.team_model, UI.Scale( 44 ) )
			icon:SetPos( UI.Scale( 10 ), UI.Scale( 5 ) )

			local percent = row:Add( "Panel" )
			percent:Dock( RIGHT )
			percent:SetWide( UI.Scale( 26 ) )
			percent.Paint = function( s, w, h )
				draw.SimpleText( "%", "JobCreator:16B", w / 2, h / 2, UI.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
			end

			local entry = UI.Entry( row, nil, true )
			entry:Dock( RIGHT )
			entry:SetWide( UI.Scale( 74 ) )
			entry:DockMargin( 0, UI.Scale( 9 ), 0, UI.Scale( 9 ) )

			setEntryValue( entry, data.team_tax )

			UI.EntryOnEnter( entry, function()
				self:SendTax( teamName, entry )
			end )

			self.Entries[ teamName ] = entry
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "No job taxes have been received yet." or "No jobs match that search." )
	end
end

function PANEL:OnSwitchedTo()
	if self.SkipFirstSwitch then
		self.SkipFirstSwitch = nil
		return
	end

	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabTaxes", PANEL, "EditablePanel" )

function CH_Mayor.TaxesMenu()
	CH_Mayor.OpenMenu( "Taxes" )
end

