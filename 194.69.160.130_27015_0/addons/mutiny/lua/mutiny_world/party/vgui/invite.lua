-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/invite.lua
local ScrW, ScrH = ScrW, ScrH
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local pairs = pairs

PARTY.Funcs:CreateFont( "PARTY.Invite.Search", 18, 0 )
PARTY.Funcs:CreateFont( "PARTY.Invite.Submit", 22, 0 )

local PANEL = {}

function PANEL:Init()
	self:SetSize( ScrW(), ScrH() )
	self:SetBackgroundWidth( 400 )
	self:SetBackgroundHeight( 600 )
	self:SetTitle( "Invite to party" )

	self:CreatePanels()
end

function PANEL:CreatePanels()
	self.container = self.background:Add( "XeninUI.Panel" )
	self.container:Dock( FILL )

	self.Submit = self.container:Add( "XeninUI.Button" )
	self.Submit:Dock( BOTTOM )
	self.Submit:SetTall( 45 )
	self.Submit:DockMargin( 8, 0, 8, 8 )
	self.Submit:SetText( "Select a player" )
	self.Submit:SetFont( "PARTY.Invite.Submit" )
	self.Submit:SetRoundness( 6 )
	self.Submit:SetTextColorOn( XeninUI.Theme.Navbar )
	self.Submit:SetTextColorOff( XeninUI.Theme.Red )
	self.Submit:SetBackgroundColorOn( XeninUI.Theme.Red )
	self.Submit:SetBackgroundColorOff( XeninUI.Theme.Navbar )
	self.Submit.DoClick = function( s )
		timer.Simple( 0, function()
			if s:GetAwaitingResponse() or !s:CanClick() then
				return
			end

			s:SetAwaitingResponse( true )
			s:SetText( "" )

			net.Start( "PARTY.Invite.New" )
				net.WriteEntity( self.PlayerList:GetSelected() )
			net.SendToServer()

			net.Receive( "PARTY.Invite.New", function()
				if !IsValid( self ) then return end

				local success = net.ReadBool()
				local error = net.ReadInt( 32 )

				if !success then
					self.container:Notification( PARTY.Config.InviteErrors[error], XeninUI.Theme.Red )

					s:SetText( "Select a player" )

					s:SetAwaitingResponse( false )
					s:SetTextColorOff( XeninUI.Theme.Red )
					s:SetBackgroundColorOn( XeninUI.Theme.Red )
					s:RefreshColors( true )

					self.PlayerList.selected = nil

					return
				end

				self:Remove()
			end )
		end )
	end
	self.Submit.CanClick = function( s )
		if !IsValid( self.PlayerList:GetSelected() ) then return false end
		return true
	end
	self.Submit:PostInit()

	self.Search = vgui.Create( "Panel", self.container )
	self.Search:Dock( TOP )
	self.Search:DockMargin( 8, 8, 8, 8 )
	self.Search:SetTall( 34 )

		self.Search.Text = vgui.Create( "DLabel", self.Search )
		self.Search.Text:Dock( FILL )
		self.Search.Text:SetText( "Search for a player" )
		self.Search.Text:SetFont( "PARTY.Invite.Search" )
		self.Search.Text:SetContentAlignment( TEXT_ALIGN_LEFT )
		self.Search.Text:SetTextColor( Color( 200, 200, 200 ) )

		self.Search.TextEntry = vgui.Create( "XeninUI.TextEntry", self.Search )
		self.Search.TextEntry:Dock( RIGHT )
		self.Search.TextEntry:SetWide( 200 )
		self.Search.TextEntry:SetPlaceholder( "Nick" )
		self.Search.TextEntry:SetIcon( XeninUI.Materials.Search )
		self.Search.TextEntry.textentry:SetUpdateOnType( true )
		self.Search.TextEntry.textentry.OnValueChange = function( s, val )
			if self.PlayerList.cache then
				self.PlayerList:Update( self.PlayerList.cache, val )
			end
		end

	self.PlayerList = vgui.Create( "XeninUI.Scrollpanel.Wyvern", self.container )
	self.PlayerList:Dock(FILL)
	self.PlayerList:DockMargin( 8, 0, 8, 8 )
	self.PlayerList:SetTall( 150 )
	self.PlayerList.GetSelected = function( s )
		return s.selected
	end
	self.PlayerList.UpdateSelected = function( s )
		for k, v in pairs( s:GetCanvas():GetChildren() ) do
			if v.GetPlayer then
				v:SetSelected( s.selected and s.selected == v:GetPlayer() )
			end
		end
	end
	self.PlayerList.Update = function( s, list, str )
		s:GetCanvas():Clear()

		for job, tbl in pairs( list ) do
			for k, v in pairs( tbl ) do
				if not IsValid(v) or not v:IsPlayer() then continue end
				if (!str or str and string.lower(v:Nick()):find( string.lower(str), 1, true )) then
					local p = vgui.Create( "PARTY.Party.Invite.Row", self.PlayerList )
					p.IsPlayerRow = true
					p:Dock( TOP )
					p:SetTall( 40 )
					p:SetPlayer( v )
					p:PostInit()

					p.DoClick = function( _s )
						if !IsValid( _s ) or _s:GetDisabled() then return end

						if IsValid( s.selected ) then

						end

						s.selected = _s:GetPlayer()
						s:UpdateSelected()

						self.Submit:SetText( "Invite " .. p:GetPlayer():Nick() )
						self.Submit:SetTextColorOff( XeninUI.Theme.Green )
						self.Submit:SetBackgroundColorOn( XeninUI.Theme.Green )
						self.Submit:RefreshColors( true )
					end
				end
			end
		end

		s:UpdateSelected()
	end

	local players = {}

	for k, v in pairs( player.GetAll() ) do
		if v != LocalPlayer() then
			local job = v:Team()
			local sid64 = v:SteamID64() or PARTY.Funcs:BotSteamID64( v:Nick() )
			local nick = v:Nick()

			if !players[job] then
				players[job] = {}
			end

			table.insert( players[job], v )
		end
	end

	for job, tbl in pairs( players ) do
		table.sort( tbl, function(a, b) return a:Nick() < b:Nick() end )
	end

	self.PlayerList.cache = players
	self.PlayerList:Update( players, false )

	self:FadeInChildrens()
end

function PANEL:FadeInChildrens()
	for k, v in pairs( self.container:GetChildren() ) do
		v:SetAlpha( 0 )
		v:AlphaTo( 255, .33 )
	end
end

vgui.Register("PARTY.Party.Invite", PANEL, "XeninUI.Popup")
