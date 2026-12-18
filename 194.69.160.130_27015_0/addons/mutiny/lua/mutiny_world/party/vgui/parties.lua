-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/parties.lua
local pairs = pairs
local IsValid = IsValid
local draw_SimpleText = draw.SimpleText

PARTY.Funcs:CreateFont( "PARTY.Parties.Title", 30, 0 )
PARTY.Funcs:CreateFont( "PARTY.Parties.None", 24, 0 )

local PANEL = {}

AccessorFunc( PANEL, "parties", "Parties" )
AccessorFunc( PANEL, "parties_count", "PartiesCount" )
AccessorFunc( PANEL, "loading", "Loading", FORCE_BOOL )

function PANEL:Init()
	self:OnActivate()
end

function PANEL:OnActivate()
	self:SetParties( PARTY.List )

	self.CanLayout = false
	self:Clear()

	self:CreatePanels()
end

function PANEL:CreatePanels()
	self:DockPadding( 16, 16, 16, 16 )

	self.top = self:Add("Panel")
	self.top:Dock(TOP)
	self.top:SetTall( 40 )

	self.title = self.top:Add("DLabel")
	self.title:Dock(TOP)
	self.title:SetFont("PARTY.Parties.Title")
	self.title:SetTextColor(Color(210, 210, 210))

	self.scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
	self.scroll:Dock(FILL)
	self.scroll:DockMargin(0, 8, 0, 0)

	self.layout = self.scroll:Add("DListLayout")

	self.party_panels = {}

	for k, v in pairs( self:GetParties() ) do
		self.party_panels[k] = self.layout:Add( "PARTY.Parties.Row" )
		self.party_panels[k]:Dock( TOP )
		self.party_panels[k]:DockMargin( 0, 0, 16 + 16, 8 )
		self.party_panels[k]:SetPartyID( k )
		self.party_panels[k]:PostInit()
	end

	self:AddHook( "PARTY.CL.PostPartyCreated", "PARTY.Parties.RecreateRows", function( s, id )
		s:RecreateRows()
	end )

	self:AddHook( "PARTY.CL.PostPartyUpdate", "PARTY.Parties.RecreateRows", function( s, id )
		s:RecreateRows()
	end )

	self:AddHook( "PARTY.CL.PostPartyRemove", "PARTY.Parties.RecreateRows", function( s, id )
		s:RecreateRows()
	end )

	self:AddHook( "PARTY.CL.PostUpdateMembers", "PARTY.Parties.UpdateRow", function( s, id )
		s:UpdateRow( id )
	end )

	self:AddHook( "PARTY.CL.UpdatedJoinMode", "PARTY.Parties.UpdateRow", function( s, id )
		s:UpdateRow( id )
	end )

	self:AddHook( "PARTY.CL.UpdateName", "PARTY.Parties.UpdateName", function( s, id )
		s:UpdateRow( id )
	end )

	self:AddHook( "PARTY.CL.UpdateDesc", "PARTY.Parties.UpdateDesc", function( s, id )
		s:UpdateRow( id )
	end )

	self:RecreateRows()

	self.CanLayout = true
end

function PANEL:RecreateRows()
	self.layout:Clear()

	local scroll = self.scroll:GetVBar()
	local old_scroll = scroll and scroll:GetScroll()

	for k, v in pairs( self:GetParties() ) do
		self.party_panels[k] = self.layout:Add( "PARTY.Parties.Row" )
		self.party_panels[k]:Dock( TOP )
		self.party_panels[k]:DockMargin( 0, 0, 16 + 16, 8 )
		self.party_panels[k]:SetPartyID( k )
		self.party_panels[k]:PostInit()
	end

	if scroll then
		scroll:SetScroll( old_scroll )
	end

	self:SetPartiesCount( table.Count( self:GetParties() ) )
	self.title:SetText("Parties (" .. self:GetPartiesCount() .. ")")
	self.title:SizeToContentsY()
end

function PANEL:UpdateRow( id )
	local pnl = self.party_panels[id]

	if pnl then
		pnl:SetPartyID( id )
		pnl:PostInit()
	end
end

function PANEL:PerformLayout( w, h )
	if !self.CanLayout then return end

	self.layout:SetWide(w - 16)

	if IsValid( self.create ) then
		self.create:SizeToContentsX(32)
		self.create:SizeToContentsY(16)
		self.create:SetPos( self.top:GetWide() - self.create:GetWide(), self.top:GetTall()/2 - self.create:GetTall()/2 )
	end
end

function PANEL:OnForceRefresh()
	self.CanLayout = false

	for k, v in pairs( self:GetChildren() ) do
		v:Remove()
	end

	self:OnActivate()
end

function PANEL:FadeInChildrens()
	for k, v in pairs( self:GetChildren() ) do
		v:SetAlpha( 0 )
		v:AlphaTo( 255, .33 )
	end
end

function PANEL:Paint( w, h )
	if self:GetLoading() then

		return
	end

	if self:GetPartiesCount() == 0 then
		draw.SimpleText( "There are currently no parties listed.", "PARTY.Parties.None", w/2, h/2, Color( 200, 200, 200 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
end

vgui.Register("PARTY.Parties", PANEL, "Panel")
