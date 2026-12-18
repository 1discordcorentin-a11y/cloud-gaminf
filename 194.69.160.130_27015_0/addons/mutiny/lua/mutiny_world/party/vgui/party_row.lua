-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/party_row.lua
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local pairs = pairs
local draw_SimpleText = draw.SimpleText
local draw_RoundedBox = draw.RoundedBox

PARTY.Funcs:CreateFont( "PARTY.Parties.Row.InfoBox.Placeholder", 28, 0 )
PARTY.Funcs:CreateFont( "PARTY.Parties.Row.InfoBox.Text", 20, 0 )
PARTY.Funcs:CreateFont( "PARTY.Parties.Row.Name", 24, 500 )
PARTY.Funcs:CreateFont( "PARTY.Parties.Row.View", 18, 0 )
PARTY.Funcs:CreateFont( "PARTY.Parties.Row.Members.Placeholder", 28, 100 )
PARTY.Funcs:CreateFont( "PARTY.Parties.Row.Members.Text", 22, 1000 )

surface.CreateFont( "PARTY.Parties.Row.Desc", {
	font = "Trebuchet MS",
	size = 22,
	italic = true
})

local PANEL = {}

AccessorFunc( PANEL, "party_id", "PartyID", FORCE_NUMBER )

function PANEL:Init()

	self:SetTall( 64 )
end

function PANEL:PostInit()
	self.CanLayout = false
	self:Clear()

	local party = PARTY.Funcs:GetByID(self:GetPartyID())

	if !party then
		error( "this should never happen" )
		return
	end

	local owner = party:GetOwner()
	local avatarID
	if IsValid( owner ) then
		avatarID = !owner:IsBot() and owner:SteamID64() or PARTY.Funcs:BotSteamID64( owner:Nick() )
	else
		for sid64, member in pairs( party.pendingMembers or party:GetMembers() ) do
			if member.owner then
				avatarID = sid64
				break
			end
		end
	end

	self.avatar = vgui.Create( "XeninUI.Avatar", self )
	if avatarID then self.avatar:SetSteamID( avatarID, 64 ) end
	self.avatar:SetVertices( 80 )

	self.joinmode = self:Add("DLabel")
	self.joinmode:SetText( party:GetJoinMode() == PARTY_JOINMODE_PUBLIC and "Public" or "Private" )
	self.joinmode:SetFont( "PARTY.Parties.Row.InfoBox.Placeholder" )
	self.joinmode:SetTextColor( Color( 0, 0, 0, 0 ) )
	self.joinmode.Paint = function( s, w, h )
		if !s.CanLayout then return end

		draw.RoundedBox( 6, 0, 0, w, h, Color( 75, 75, 75 ) )
		draw.SimpleText( party:GetJoinMode() == PARTY_JOINMODE_PUBLIC and "Public" or "Private", "PARTY.Parties.Row.InfoBox.Text", w/2, h/2 - 1, Color( 200, 200, 200 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
	self.joinmode.Refresh = function( s )
		s:SetText( party:GetJoinMode() == PARTY_JOINMODE_PUBLIC and "Public" or "Private" )
		s:SizeToContents()
	end

	self.name = self:Add( "DLabel" )
	self.name:SetFont( "PARTY.Parties.Row.Name" )
	self.name:SetText( party:GetName() )
	self.name:SetTextColor( Color( 255, 255, 255 ) )

	local desc = party:GetDescription() != "" and ( party:GetDescription() ) or "(no description)"
	self.desc = self:Add( "DLabel" )
	self.desc:SetFont( "PARTY.Parties.Row.Desc" )
	self.desc:SetText( desc )

	self.slots = self:Add( "DLabel" )
	local members = table.Count(party:GetMembers()) + table.Count(party.pendingMembers or {})
	self.slots:SetText( members .. "/" .. party:GetMaxMembers() )
	self.slots:SetFont( "PARTY.Parties.Row.Members.Placeholder" )
	self.slots:SetTextColor( Color( 0, 0, 0, 0 ) )
	self.slots.color = members == party:GetMaxMembers() and XeninUI.Theme.Red or Color( 200, 200, 200 )
	self.slots.Paint = function( s, w, h )
		if !s.CanLayout then return end

		draw.RoundedBox( 6, 0, 0, w, h, XeninUI.Theme.Background )
		draw.SimpleText( s:GetText(), "PARTY.Parties.Row.Members.Text", w/2, h/2 - 1, s.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
	self.slots.Refresh = function( s )
		s:SetText( party:GetJoinMode() == PARTY_JOINMODE_PUBLIC and "Public" or "Private" )
		s:SizeToContents()
	end

	self.view = self:Add( "XeninUI.Button" )
	self.view:SetText( "View" )
	self.view:SetFont( "PARTY.Parties.Row.View" )
	self.view:SetTextColorOn( XeninUI.Theme.Background )
	self.view:SetTextColorOff( XeninUI.Theme.Green )
	self.view:SetBackgroundColorOn( XeninUI.Theme.Green )
	self.view:SetBackgroundColorOff( XeninUI.Theme.Background )
	self.view.DoClick = function( pnl )
		if party:IsMember( LocalPlayer() ) then
			PARTY.Interface.Frame.navbar:SetActive( "MY PARTY" )
			return
		end

		pnl.popup = vgui.Create( "PARTY.View" )
		pnl.popup.RealParent = self
		pnl.popup:SetPartyID( self:GetPartyID() )
		pnl.popup:Center()
		pnl.popup:MakePopup()
		pnl.popup:PostInit()
	end
	self.view:PostInit()

	self.CanLayout = true
end

function PANEL:PerformLayout( w, h )
	if !self.CanLayout then return end

	if self.avatar then
		self.avatar:SetSize( h - 16, h - 16 )
		self.avatar:SetPos( 8, 8 )
	end

	local left_gap = 8 + self.avatar:GetWide() + 8

	if self.joinmode then
		self.joinmode:SizeToContentsX()
		self.joinmode:SetPos( left_gap, h/2 - self.joinmode:GetTall()/2 - 12 )
		self.joinmode.CanLayout = true
		left_gap = left_gap + self.joinmode:GetWide() + 8
	end

	if self.name then
		self.name:SizeToContents()
		self.name:SetPos( left_gap, h/2 - self.name:GetTall()/2 - 2 - 12 )
	end

	if self.desc then
		self.desc:SizeToContents()
		self.desc:SetPos( 8 + self.avatar:GetWide() + 8, h/2 - self.desc:GetTall()/2 - 2 + 12 )
	end

	if self.view then
		self.view:SizeToContentsX(32)
		self.view:SizeToContentsY(18)
		self.view:SetPos( w - self.view:GetWide() - 8, h/2 - self.view:GetTall()/2 )
	end

	if self.slots then
		self.slots:SizeToContents()
		self.slots:MoveLeftOf( self.view, 8 )
		self.slots:CenterVertical()
		self.slots.CanLayout = true
	end
end

function PANEL:Paint( w, h )
	if !self.PostInit then return end
	draw.RoundedBox( 6, 0, 0, w, h, XeninUI.Theme.Navbar )
end

vgui.Register("PARTY.Parties.Row", PANEL, "DPanel")

