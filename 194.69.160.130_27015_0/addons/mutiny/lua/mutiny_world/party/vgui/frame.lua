-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/frame.lua

local PlyMeta = FindMetaTable("Player")
local PlyGetParty = PlyMeta.GetParty
local LocalPlayer = LocalPlayer

local PANEL = {}

function PANEL:Init()
	self:SetSize( 550, 575 )
	self:SetTitle( "Party" )

	self.topNavbar = vgui.Create( "Panel", self )
	self.topNavbar:Dock( TOP )

	self.navbar = vgui.Create( "XeninUI.Navbar", self.topNavbar )
	self.navbar:Dock( FILL )
	self.navbar:SetBody( self )
	self.navbar:AddTab( "MY PARTY", "PARTY.Party" )
	self.navbar:AddTab( "PARTIES", "PARTY.Parties" )
	self.navbar:AddTab( "SETTINGS", "PARTY.Config" )

	self.navbar.panels["MY PARTY"]:LoadParty( nil )

	if PlyGetParty(LocalPlayer()) then
		self.navbar:SetActive( "MY PARTY" )
	else
		self.navbar:SetActive( "PARTIES" )
	end

	self.bindDown = true

	self:Center()
	self:MakePopup()
end

local bind
function PANEL:Think()
	bind = bind or input.KeyNameToNumber(input.LookupBinding("gm_showteam"))

	if (!bind) then return end

	if (self.bindDown and !input.IsKeyDown(bind)) then
		self.bindDown = false
		return
	elseif (!self.bindDown and input.IsKeyDown(bind)) then
		self.bindDown = true
		PARTY.Interface:Close()
	end
end

function PANEL:PerformLayout(w, h)
	self.BaseClass.PerformLayout( self, w, h )
	self.topNavbar:SetTall( 56 )
end

vgui.Register( "PARTY.Frame", PANEL, "XeninUI.Frame" )
