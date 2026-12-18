-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/notifdisplay.lua
local IsValid = IsValid
local ipairs = ipairs
local CurTime = CurTime
local FrameTime = FrameTime
local Lerp = Lerp

local PANEL = {}
local PANELS = {}

AccessorFunc( PANEL, "text", "Text" )
AccessorFunc( PANEL, "duration", "Duration" )
AccessorFunc( PANEL, "icon", "Icon" )

function PANEL:Init()
	self:SetAlpha( 0 )

	self.last_change = 0

	self.lerpval_alpha = 1
	self.lerpval_fire = 0

	self.fire_mat = Material( "xenin/party/fire_indicator.png", "smooth" )
	self.skull = Material( "xenin/party/skull.png", "smooth" )
	self:UpdateVisibility()

    cvars.AddChangeCallback("party_disable_hud", function(cvarName, oldValue, newValue)
		for _, panel in ipairs(PANELS) do
			if panel:IsValid() then
				panel:UpdateVisibility()
			end
		end
	end, "HidePARTYHUD")
end

function PANEL:PostInit()
	if not IsValid(self:GetIcon()) then return end
	self.avatar = vgui.Create( "XeninUI.Avatar", self )
	self.avatar:SetSteamID( "76561198117251209", 64 )
	self.avatar:SetVertices( 80 )
	local gap = 18
	self.avatar:SetSize( self:GetTall() - gap, self:GetTall() - gap )
	self.avatar:SetPos( gap/2, gap/2 )

	self.nick = vgui.Create( "DLabel", self )
	self.nick:SetText( self:GetPlayer():Nick() )
	self.nick:SetTextColor( color_white )
	self.nick:SetFont( "PARTY.TeamDisplay.Nick" )
	self.nick:SizeToContents()
	self.nick:SetPos( gap/2 + self.avatar:GetWide() + gap/2, self:GetTall()/2 - self.nick:GetTall()/2 - 9 )

	self.bar_hp = vgui.Create( "Panel", self )
	self.bar_hp:SetSize( self:GetWide() - gap - self.avatar:GetWide() - gap/2 - 8, 10 )
	self.bar_hp:SetPos( gap/2 + self.avatar:GetWide() + gap/2, self:GetTall()/2 - self.bar_hp:GetTall()/2 + 9 )
	self.bar_hp.Paint = function( s, w, h )
		local frac = (self:GetPlayer():Health()/self:GetPlayer():GetMaxHealth())
		local clr = XeninUI:LerpColor(frac, XeninUI.Theme.Red, XeninUI.Theme.Green )

		XeninUI:DrawRoundedBox( h / 2, 0, 0, w*frac, h, clr )
	end

end

function PANEL:SetDead( b )
	if b and b != self.dead then
		self:SetAlpha( 255 )
		self:AlphaTo( 100, .5, 0 )
		self.bar_hp:Hide()
		self.nick:CenterVertical( .5 )
		self.avatar:Hide()
	end

	self.dead = b
end

function PANEL:DoFireIndicator()
	self.lerpval_fire = 1
	self.last_change = CurTime()
end

function PANEL:Paint( w, h )
	XeninUI:Mask(function()
		XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, color_black)
	end, function()
		XeninUI:DrawBlur(self, 2)

		XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Navbar, 175))
	end)

	XeninUI:MaskInverse(function()
		XeninUI:DrawRoundedBox(h / 2, 1, 1, w - 2, h - 2, color_black)
	end, function()
		XeninUI:DrawRoundedBox(h / 2, 0, 0, w, h, ColorAlpha(XeninUI.Theme.Navbar, 150))
	end)

		surface.SetMaterial( self.skull )
		surface.SetDrawColor( color_white )
		surface.DrawTexturedRect( 8, h/2 - (h-18)/2, h - 18, h - 18 )

	local fadein = self.last_change + 1 > CurTime()
	self.lerpval_alpha = Lerp( FrameTime()*(fadein and 20 or 1), self.lerpval_alpha, fadein and 1 or 0 )
	self:SetAlpha( Lerp( self.lerpval_alpha, 150, 255 ) )

	self.last_hp = self.last_hp or p:Health()
	if p:Health() != self.last_hp then
		self.last_change = CurTime()
		self.last_hp = p:Health()
	end

	self.lerpval_fire = Lerp( FrameTime() * 15, self.lerpval_fire, 0 )

	local _w, _h = 60, 60
	DisableClipping( true )
		surface.SetMaterial( self.fire_mat )
		surface.SetDrawColor( 255, 255, 255, 255*self.lerpval_fire )
		surface.DrawTexturedRect( w, h/2 - _h/2, _w, _h )
	DisableClipping( false )
end

function PANEL:UpdateVisibility()
    local shouldShow = GetConVar("party_disable_hud"):GetBool()
    self:SetVisible(shouldShow)
end

vgui.Register( "NotifDisplay", PANEL, "DPanel" )


