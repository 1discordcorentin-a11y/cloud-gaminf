-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/password.lua
local ScrW, ScrH = ScrW, ScrH

PARTY.Funcs:CreateFont( "PARTY.Create.Submit", 24, 0 )

local PANEL = {}

function PANEL:Init()
	self:SetTitle( "Set Party Password" )
	self:SetSize( ScrW(), ScrH() )
	self:SetBackgroundWidth( 400 )
	self:SetBackgroundHeight( 120 )

	self:CreatePanels()
end

function PANEL:CreatePanels()

	self.PasswordEntry = vgui.Create( "XeninUI.TextEntry", self.background )
	self.PasswordEntry:Dock( TOP )
	self.PasswordEntry:DockMargin( 8, 8, 8, 0 )
	self.PasswordEntry:SetTall( 32 )
	self.PasswordEntry:SetPlaceholder( "Enter Password" )

	self.create = self.background:Add( "XeninUI.Button" )
	self.create:SetText( "Submit" )
	self.create:SetFont( "PARTY.Create.Submit" )
	self.create:SetTextColor( XeninUI.Theme.Green )
	self.create:Dock( FILL )
	self.create:DockMargin( 8, 8, 8, 8 )
	self.create:SetTextColorOn( XeninUI.Theme.Background )
	self.create:SetTextColorOff( XeninUI.Theme.Red )
	self.create:SetBackgroundColorOn( XeninUI.Theme.Green )
	self.create:SetBackgroundColorOff( XeninUI.Theme.Red )
	self.create:SetRoundness( 8 )

	self.create.DoClick = function(s)
		local password = self.PasswordEntry.textentry:GetText() or ""

		net.Start( "PARTY.Update.Password" )
			net.WriteString( password )
		net.SendToServer()

		self:Remove()
	end
end

vgui.Register("PARTY.CreatePassword", PANEL, "XeninUI.Popup")

