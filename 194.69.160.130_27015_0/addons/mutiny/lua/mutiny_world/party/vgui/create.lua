-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/create.lua
local ScrW, ScrH = ScrW, ScrH
local IsValid = IsValid

PARTY.Funcs:CreateFont( "PARTY.Create.Advert", 20, 0 )
PARTY.Funcs:CreateFont( "PARTY.Create.Submit", 24, 0 )

local PANEL = {}

function PANEL:Init()
	self:SetTitle( "Create a party" )
	self:SetSize( ScrW(), ScrH() )
	self:SetBackgroundWidth( 400 )
	self:SetBackgroundHeight( 180 )

	self:CreatePanels()

	net.Receive( "PARTY.NameDesc.Check", function()
		if !IsValid( self ) then return end

		local target = net.ReadInt(32) == PARTY_CHANGETYPE_NAME and self.NameEntry or self.DescEntry

		if net.ReadBool() then
			target:Allow()
		else
			target:Deny( net.ReadInt( 32 ) )
		end

		self.NameEntry.textentry:SetEditable( true )
		self.DescEntry.textentry:SetEditable( true )

		self.create:Check()
	end )
end

function PANEL:CreatePanels()
	self.NameEntry = vgui.Create( "XeninUI.TextEntry", self.background )
	self.NameEntry:Dock( TOP )
	self.NameEntry:DockMargin( 8, 8, 8, 0 )
	self.NameEntry:SetTall( 32 )
	self.NameEntry:SetPlaceholder( "Name" )
	self.NameEntry.textentry:SetUpdateOnType( true )
	self.NameEntry.textentry.OnValueChange = function( s, val )
		self.NameEntry:Checking()
		self.create:Check()

		XeninUI:Debounce( "PARTY.NameDesc.Check", .333, function()
			if !IsValid( self ) then return end

			self.NameEntry.textentry:SetEditable( false )
			self.DescEntry.textentry:SetEditable( false )

			net.Start( "PARTY.NameDesc.Check" )
				net.WriteInt( PARTY_CHANGETYPE_NAME, 32 )
				net.WriteString( val or "" )
			net.SendToServer()
		end )
	end
	self.NameEntry.textentry.OnFocusChanged = function( s, gained )
	end
	self.NameEntry.Checking = function( s )
		s:SetTextColor( XeninUI.Theme.Yellow )
		s.textentry:RemoveCooltip()

		s.ready = false
	end
	self.NameEntry.Allow = function( s )
		s:SetTextColor( Color( 205, 205, 205 ) )
		s.textentry:RemoveCooltip()

		s.ready = true
	end
	self.NameEntry.Deny = function( s, err )
		s:SetTextColor( XeninUI.Theme.Red )
		s.textentry:RemoveCooltip()
		s.textentry:SetCooltip( PARTY.Config.NameErrors[err] or "?", 0 )
	end
	self.NameEntry:Allow()

	self.DescEntry = vgui.Create( "XeninUI.TextEntry", self.background )
	self.DescEntry:Dock( TOP )
	self.DescEntry:DockMargin( 8, 8, 8, 0 )
	self.DescEntry:SetTall( 32 )
	self.DescEntry:SetPlaceholder( "Description" )
	self.DescEntry.textentry:SetUpdateOnType( true )
	self.DescEntry.textentry.OnValueChange = function( s, val )
		self.DescEntry:Checking()
		self.create:Check()

		XeninUI:Debounce( "PARTY.NameDesc.Check", .333, function()
			if !IsValid( self ) then return end

			s:SetEditable( false )

			net.Start( "PARTY.NameDesc.Check" )
				net.WriteInt( PARTY_CHANGETYPE_DESC, 32 )
				net.WriteString( val or "" )
			net.SendToServer()
		end )
	end
	self.DescEntry.textentry.OnFocusChanged = function( s, gained )
	end
	self.DescEntry.Checking = function( s )
		s:SetTextColor( XeninUI.Theme.Yellow )
		s.textentry:RemoveCooltip()

		s.ready = false
	end
	self.DescEntry.Allow = function( s )
		s:SetTextColor( Color( 205, 205, 205 ) )
		s.textentry:RemoveCooltip()

		s.ready = true
	end
	self.DescEntry.Deny = function( s, err )
		s:SetTextColor( XeninUI.Theme.Red )
		s.textentry:RemoveCooltip()
		s.textentry:SetCooltip( PARTY.Config.DescErrors[err] or "?", 0 )
	end
	self.DescEntry:Allow()

	self.create = self.background:Add( "XeninUI.Button" )
	self.create:SetText( "Submit" )
	self.create:SetFont( "PARTY.Create.Submit" )
	self.create:SetTextColor( XeninUI.Theme.Green )
	self.create:Dock( FILL )
	self.create:DockMargin( 8, 8, 8, 8 )
	self.create:SetTextColorOn( XeninUI.Theme.Background )
	self.create:SetTextColorOff( XeninUI.Theme.Red )
	self.create:SetBackgroundColorOn( XeninUI.Theme.Red )
	self.create:SetBackgroundColorOff( XeninUI.Theme.Navbar )
	self.create:SetRoundness( 8 )
	self.create:SetLoadingImageSizeSub( 22 )
	self.create.Allow = function( s )
		s:SetTextColorOff( XeninUI.Theme.Green )
		s:SetBackgroundColorOn( XeninUI.Theme.Green )
		s:SetDisabled( false )
		s:RefreshColors( true )
	end
	self.create.Deny = function( s )
		s:SetTextColorOff( XeninUI.Theme.Red )
		s:SetBackgroundColorOn( XeninUI.Theme.Red )
		s:SetDisabled( true )
		s:RefreshColors( true )
	end
	self.create.Check = function(s)
		local name, desc = self.NameEntry.ready, self.DescEntry.ready

		if !name or !desc then
			s:Deny()
			return
		end

		s:Allow()
	end
	self.create.DoClick = function(s)
		if s:GetDisabled() or s:GetAwaitingResponse() then return end

		s:SetDisabled( true )
		s:SetAwaitingResponse( true )

		self.DescEntry.textentry:SetEditable( false )

		local name = self.NameEntry.textentry:GetText()
		local desc = self.DescEntry.textentry:GetText()

		net.Start( "PARTY.Create" )
			net.WriteString( name )
			net.WriteString( desc )
		net.SendToServer()
	end
	self.create:PostInit()
	self.create:Deny()
end

vgui.Register("PARTY.Create", PANEL, "XeninUI.Popup")
