-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/member_row.lua

local PlyMeta = FindMetaTable("Player")
local PlySteamID64 = PlyMeta.SteamID64
local PlyConCommand = PlyMeta.ConCommand
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local draw_SimpleText = draw.SimpleText
local draw_RoundedBox = draw.RoundedBox

PARTY.Funcs:CreateFont( "PARTY.Party.MemberRow.Name", 26, 100 )
PARTY.Funcs:CreateFont( "PARTY.Party.MemberRow.Job", 22, 0 )
PARTY.Funcs:CreateFont( "PARTY.Party.MemberRow.Empty", 24, 0 )
PARTY.Funcs:CreateFont( "PARTY.Party.MemberRow.Join", 32, 0 )
PARTY.Funcs:CreateFont( "PARTY.Party.MemberRow.Options", 20, 0 )
PARTY.Funcs:CreateFont( "PARTY.Party.MemberRow.Ready", 20, 1000 )
PARTY.Funcs:CreateFont( "PARTY.Party.MemberRow.ReadyOthers", 20, 1000 )

local PANEL = {}

AccessorFunc( PANEL, "player", "Player" )
AccessorFunc( PANEL, "internal_isowner", "Owner", FORCE_BOOL )
AccessorFunc( PANEL, "internal_owner", "OwnerView", FORCE_BOOL )
AccessorFunc( PANEL, "internal_sid64", "SteamID64", FORCE_STRING )
AccessorFunc( PANEL, "internal_nick", "Nick", FORCE_STRING )
AccessorFunc( PANEL, "internal_ready", "Ready", FORCE_BOOL )
AccessorFunc( PANEL, "internal_officer", "OfficerView", FORCE_BOOL )
AccessorFunc( PANEL, "internal_empty", "Empty", FORCE_BOOL )
AccessorFunc( PANEL, "internal_locked", "Locked", FORCE_BOOL )
AccessorFunc( PANEL, "internal_ready", "Ready" )

function PANEL:Init()

	self:Dock(TOP)
	self:DockMargin( 3, 0, 3, 3 )
	self.bg_filled = XeninUI.Theme.Navbar
	self.bg_empty = ColorAlpha( XeninUI.Theme.Navbar, 125 )
end

function PANEL:SetParty(party)
    self.Party = party
end

function PANEL:PostInit()
	self.CanLayout = true

	local p = self:GetPlayer()

	if !self:GetEmpty() and !self:GetLocked() then
		local party = self.Party

		self.avatar = vgui.Create( "XeninUI.Avatar", self )
		self.avatar:SetSteamID( self:GetSteamID64(), 64 )
		self.avatar:SetVertices( 80 )
		self.nick = self:Add( "DLabel" )
		self.nick:SetFont( "PARTY.Party.MemberRow.Name" )
		local nameText = self:GetNick()
		if party:GetOwner() == p then
            nameText = nameText.." ♛"
		elseif party:IsOfficer(p) then
		 nameText = nameText.." ★"
	end
		self.nick:SetText( nameText)

		self.job = vgui.Create( "DLabel", self )
		self.job:SetFont( "PARTY.Party.MemberRow.Job" )
		local ply = self:GetPlayer()
		if IsValid(ply) then
			self.job:SetText( team.GetName(ply:Team()) )
			self.job:SetTextColor( team.GetColor(ply:Team()) )
		else
			self.job:SetText( "Unknown" )
			self.job:SetTextColor( Color(150, 150, 150) )
		end

		self.options = self:Add( "XeninUI.Button" )
		self.options:SetText( "Options" )
		self.options:SetFont( "PARTY.Party.MemberRow.Options" )
		self.options:SetTextColorOn( XeninUI.Theme.Background )
		self.options:SetTextColorOff( Color( 150, 150, 150 ) )
		self.options:SetBackgroundColorOn( Color( 220, 220, 220 ) )
		self.options:SetBackgroundColorOff( XeninUI.Theme.Background )
		self.options.DoClick = function( s )
			if s:GetAwaitingResponse() then return end

			local pos_x, pos_y = s:LocalToScreen()
			local popup = XeninUI:DropdownPopup( pos_x - 12, pos_y - 12 )
			popup:AddChoice( "Open steam profile", function()
				local p = player.GetBySteamID64( self:GetSteamID64() )

				if IsValid( p ) then
					p:ShowProfile()
				else
					gui.OpenURL( "https://steamcommunity.com/profiles/" .. self:GetSteamID64() )
				end
			end )

			if self:GetOwnerView() then
				if self:GetSteamID64() != PlySteamID64(LocalPlayer()) then
					popup:AddChoice( "Promote to leader", function()
						net.Start( "PARTY.Option.Promote" )
							net.WriteString( self:GetSteamID64() )
						net.SendToServer()

						s:SetAwaitingResponse( true )
					end, XeninUI.Theme.Red )

					popup:AddChoice( "Promote to Officer", function()
						net.Start( "PARTY.Option.OfficerPromote" )
							net.WriteString( self:GetSteamID64() )
						net.SendToServer()

						s:SetAwaitingResponse( true )
					end, XeninUI.Theme.Red )
				end
			end
			local viewer = LocalPlayer()
			local target = self:GetPlayer()
			if IsValid(target) and target != viewer and !party:IsOwner(target) and
				(party:IsOwner(viewer) or party:IsOfficer(viewer)) then
				popup:AddChoice( "Kick", function()
					net.Start( "PARTY.Option.Kick" )
						net.WriteString( self:GetSteamID64() )
					net.SendToServer()

					s:SetAwaitingResponse( true )
				end, XeninUI.Theme.Red )

		end
		end
		self.options:PostInit()

		return
	end
end

function PANEL:PerformLayout( w, h )
	if !self.CanLayout then return end

	if self.avatar then
		self.avatar:SetSize( h - 12, h - 12 )
		self.avatar:SetPos( 6, 6 )
	end

	if IsValid( self.ready_prefix ) then
		self.ready_prefix:SetPos( 6 + self.avatar:GetWide() + 8, h/2 - self.ready_prefix:GetTall()/2 - 10 )
	end

	if IsValid( self.nick ) then
		self.nick:SizeToContents()
		self.nick:SetPos( 6 + self.avatar:GetWide() + 8 + (self.ready_prefix and self.ready_prefix:GetWide() + 8 or 0), h/2 - self.nick:GetTall()/2 - 12 )
	end

	if IsValid( self.job ) then
		self.job:SizeToContents()
		self.job:SetPos( 6 + self.avatar:GetWide() + 8, h/2 - self.job:GetTall()/2 + 14 )
	end

	if IsValid( self.join ) then
		self.join:SizeToContentsX(32)
		self.join:SizeToContentsY(18)
		self.join:SetPos( self:GetWide()/2 - self.join:GetWide()/2, self:GetTall()/2 - self.join:GetTall()/2 )
	end

	if IsValid( self.options ) then
		self.options:SizeToContentsX(32)
		self.options:SizeToContentsY(18)
		self.options:SetPos( self:GetWide() - self.options:GetWide() - 8, h/2 - self.options:GetTall()/2 )
	end
end

function PANEL:OnMousePressed()
	if self:GetLocked() then
		PlyConCommand(LocalPlayer(), "store")
	end
end

function PANEL:Paint( w, h )
	if !self.PostInit then return end

	draw.RoundedBox( 6, 0, 0, w, h, !self:GetEmpty() and !self:GetLocked() and self.bg_filled or self.bg_empty )

	if self:GetEmpty() then
		draw.SimpleText( "Empty slot", "PARTY.Party.MemberRow.Empty", w/2, h/2, Color( 150, 150, 150 ), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
	end
end

vgui.Register("PARTY.Party.MemberRow", PANEL, "DPanel")

