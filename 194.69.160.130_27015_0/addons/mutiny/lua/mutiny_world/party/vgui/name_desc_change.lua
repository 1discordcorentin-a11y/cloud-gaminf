-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/name_desc_change.lua

local PlyMeta = FindMetaTable("Player")
local PlyGetPartyID = PlyMeta.GetPartyID
local LocalPlayer = LocalPlayer
local IsValid = IsValid
local ScrW, ScrH = ScrW, ScrH

PARTY.Funcs:CreateFont( "PARTY.Change.Msg", 20, 0 )

local PANEL = {}

AccessorFunc( PANEL, "_type", "ChangeType", FORCE_NUMBER )

function PANEL:Init()
	self:SetTitle( "" )
	self:SetSize( ScrW(), ScrH() )
	self:SetBackgroundWidth( 300 )
	self:SetBackgroundHeight( 175 )
end

function PANEL:PostInit()
	self.status = self.background:Add( "DLabel" )
	self.status:Dock( TOP )
	self.status:DockMargin( 8, 8, 8, 0 )
	self.status:SetTall( 30 )
	self.status:SetText( self:GetChangeType() == PARTY_CHANGETYPE_NAME and "Please enter a name" or "Please enter a description" )
	self.status:SetFont( "PARTY.Change.Msg" )
	self.status:SetContentAlignment( 5 )
	self.status:SetTextColor( color_white )
	self.status.Think = function(s)
		s:UpdateFGColor()
	end
	self.status.SetChecking = function(s)
		s:SetText( "Checking" )
		s:LerpColor( "m_colText", XeninUI.Theme.Yellow )

		self.submit:SetDisabled( true )
		self.submit:SetTextColorOff( XeninUI.Theme.Red )
		self.submit:SetBackgroundColorOn( XeninUI.Theme.Red )
		self.submit:RefreshColors( true )
	end
	self.status.SetError = function(s, err)
		s:SetText( self:GetChangeType() == PARTY_CHANGETYPE_NAME and PARTY.Config.NameErrors[err] or PARTY.Config.DescErrors[err] or "?" )
		s:LerpColor( "m_colText", XeninUI.Theme.Red )

		self.submit:SetDisabled( true )
		self.submit:SetTextColorOff( XeninUI.Theme.Red )
		self.submit:SetBackgroundColorOn( XeninUI.Theme.Red )
		self.submit:RefreshColors( true )
	end
	self.status.SetSuccess = function(s)
		s:SetText( (self:GetChangeType() == PARTY_CHANGETYPE_NAME and "Name" or "Description") .. " is available" )
		s:LerpColor( "m_colText", color_white )

		self.submit:SetDisabled( false )
		self.submit:SetTextColorOff( XeninUI.Theme.Green )
		self.submit:SetBackgroundColorOn( XeninUI.Theme.Green )
		self.submit:RefreshColors( true )
	end

	self.text = self.background:Add( "XeninUI.TextEntry" )
	self.text:Dock( TOP )
	self.text:DockMargin( 8, 8, 8, 0 )
	self.text:SetTall( 35 )
	self.text:SetPlaceholder( self:GetChangeType() == PARTY_CHANGETYPE_NAME and "New party name" or "New party description" )
	self.text.textentry:SetUpdateOnType( true )
	self.text.textentry.AllowInput = function( s, val )
		return self.submit:GetAwaitingResponse()
	end
	self.text.textentry.OnValueChange = function( s, val )
		self.status:SetChecking()

		XeninUI:Debounce( "PARTY.NameDesc.Check", .5, function()
			if !IsValid( self ) then return end

			net.Start( "PARTY.NameDesc.Check" )
				net.WriteInt( self:GetChangeType(), 32 )
				net.WriteString( val or "" )
			net.SendToServer()
		end )
	end

	net.Receive( "PARTY.NameDesc.Check", function()
		if !IsValid( self ) then return end

		local _ = net.ReadInt( 32 )

		if net.ReadBool() then
			self.status:SetSuccess()
		else
			self.status:SetError( net.ReadInt( 32 ) )
		end
	end )

	self.submit = self.background:Add( "XeninUI.Button" )
	self.submit:Dock( FILL )
	self.submit:DockMargin( 8, 8, 8, 8 )
	self.submit:SetText( "Submit " .. (self:GetChangeType() == PARTY_CHANGETYPE_NAME and "name" or "description") )
	self.submit:SetFont( "PARTY.Party.Leave" )
	self.submit:SetTextColor( XeninUI.Theme.Navbar )
	self.submit:SetTextColorOn( XeninUI.Theme.Background )
	self.submit:SetTextColorOff( XeninUI.Theme.Green )
	self.submit:SetBackgroundColorOn( XeninUI.Theme.Green )
	self.submit:SetBackgroundColorOff( XeninUI.Theme.Navbar )
	self.submit:SetRoundness( 6 )
	self.submit.DoClick = function( s )
		if s:GetDisabled() then return end

		net.Start( "PARTY.NameDesc.Submit" )
			net.WriteInt( self:GetChangeType(), 32 )
			net.WriteString( self.text.textentry:GetText() )
		net.SendToServer()

		s:SetAwaitingResponse( true )
		s:SetDisabled( true )
	end
	self.submit:PostInit()

	local function check_remove( id )
		if PlyGetPartyID(LocalPlayer()) == id then
			self:Remove()
		end
	end

	self:AddHook( "PARTY.CL.UpdateName", "PARTY.NameDescChange.UpdateName", function( s, id, name )
		check_remove( id )
	end )

	self:AddHook( "PARTY.CL.UpdateDesc", "PARTY.NameDescChange.UpdateDesc", function( s, id, name )
		check_remove( id )
	end )
end

vgui.Register("PARTY.ChangeNameDesc", PANEL, "XeninUI.Popup")
