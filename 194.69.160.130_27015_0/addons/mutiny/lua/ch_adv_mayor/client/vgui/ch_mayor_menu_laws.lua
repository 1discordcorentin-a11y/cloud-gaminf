-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/vgui/ch_mayor_menu_laws.lua
local PANEL = {}

function PANEL:Init()
	local UI = CH_Mayor.UI

	self.Filter = ""

	UI.Header( self, "City Laws", "Laws are broadcast to the whole city and shown on law boards" )

	local bar = self:Add( "Panel" )
	bar:Dock( TOP )
	bar:SetTall( UI.Scale( 32 ) )
	bar:DockMargin( 0, 0, UI.Scale( 6 ), UI.Scale( 8 ) )

	local entry

	local add = UI.Btn( bar, "Add Law", UI.Green, function()
		local law = UI.Clean( UI.EntryText( entry ) )
		law = string.Trim( law )

		if law == "" then
			UI.Notify( "You must supply a new law", true )
			return
		end

		LocalPlayer():ConCommand( "say /addlaw " .. law )

		if IsValid( entry ) and entry.SetText then
			entry:SetText( "" )
		end
	end )
	add:Dock( RIGHT )
	add:SetWide( UI.Scale( 120 ) )

	entry = UI.Entry( bar, "Enter a new law...", false )
	entry:Dock( FILL )
	entry:DockMargin( 0, 0, UI.Scale( 8 ), 0 )

	UI.Search( self, "Search laws...", function( text )
		self.Filter = text
		self:Rebuild()
	end )

	self.Scroll = UI.Scroll( self )

	self.HookId = "CH_Mayor.TabLaws." .. tostring( self )

	local function refresh()
		timer.Simple( 0, function()
			if IsValid( self ) then
				self:Rebuild()
			end
		end )
	end

	hook.Add( "addLaw", self.HookId, refresh )
	hook.Add( "removeLaw", self.HookId, refresh )
	hook.Add( "resetLaws", self.HookId, refresh )

	self:Rebuild()
end

function PANEL:OnRemove()
	if self.HookId then
		hook.Remove( "addLaw", self.HookId )
		hook.Remove( "removeLaw", self.HookId )
		hook.Remove( "resetLaws", self.HookId )
	end
end

function PANEL:Rebuild()
	local UI = CH_Mayor.UI

	if not IsValid( self.Scroll ) then
		return
	end

	self.Scroll:Clear()

	local shown = 0

	for index, law in ipairs( CH_Mayor.Laws ) do
		local text = UI.Clean( law )

		if UI.Match( self.Filter, text ) then
			shown = shown + 1

			local row = UI.Row( self.Scroll, UI.Scale( 34 ) )
			row.Paint = function( s, w, h )
				XeninUI:DrawRoundedBox( UI.Scale( 6 ), 0, 0, w, h, UI.Card )

				draw.SimpleText( index, "JobCreator:13", UI.Scale( 20 ), h / 2, UI.SubMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
				draw.SimpleText( UI.FitText( text, "JobCreator:15", w - UI.Scale( 160 ) ), "JobCreator:15", UI.Scale( 40 ), h / 2, UI.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
			end

			local remove = UI.Btn( row, "Remove", UI.Red, function()
				LocalPlayer():ConCommand( "say /removelaw " .. index )
			end )
			remove:Dock( RIGHT )
			remove:SetWide( UI.Scale( 96 ) )
			remove:DockMargin( 0, UI.Scale( 4 ), UI.Scale( 8 ), UI.Scale( 4 ) )
		end
	end

	if shown == 0 then
		UI.Empty( self.Scroll, self.Filter == "" and "There are no laws in this city." or "No laws match that search." )
	end
end

function PANEL:OnSwitchedTo()
	self:Rebuild()
end

vgui.Register( "CH_Mayor.TabLaws", PANEL, "EditablePanel" )

function CH_Mayor.LawsMenu()
	CH_Mayor.OpenMenu( "Laws" )
end

function CH_Mayor.AddLawMenu()
	CH_Mayor.OpenMenu( "Laws" )
end

