-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/vgui/prefix.lua
local IsValid = IsValid
local draw_RoundedBox = draw.RoundedBox

PARTY.Funcs:CreateFont( "PARTY.Prefix", 26, 100 )

local PANEL = {}

AccessorFunc( PANEL, "text", "Text", FORCE_STRING )
AccessorFunc( PANEL, "font", "Font", FORCE_STRING )
AccessorFunc( PANEL, "clr_text", "TextColor" )
AccessorFunc( PANEL, "clr_bg", "BackgroundColor" )
AccessorFunc( PANEL, "enable_shadow", "EnableShadow", FORCE_BOOL )
AccessorFunc( PANEL, "shadow_alpha", "ShadowAlpha", FORCE_NUMBER )
AccessorFunc( PANEL, "round", "Roundness", FORCE_NUMBER )
AccessorFunc( PANEL, "w_add", "WidthAdd" )
AccessorFunc( PANEL, "h_add", "HeightAdd" )

function PANEL:Init()
	self:SetText( "" )
	self:SetFont( "PARTY.Prefix" )
	self:SetTextColor( color_white )
	self:SetBackgroundColor( color_black )
	self:SetEnableShadow( false )
	self:SetShadowAlpha( 100 )
	self:SetRoundness( 6 )
	self:SetWidthAdd( 16 )
	self:SetHeightAdd( false )
end

function PANEL:SetText( str )
	self.text = str

	if IsValid( self.label ) then
		self.label:SetText( self:GetText() )
	end
end

function PANEL:SetFont( font )
	self.font = font

	if IsValid( self.label ) then
		self.label:SetFont( self:GetFont() )
	end
end

function PANEL:SetTextColor( clr )
	self.clr_text = clr

	if IsValid( self.label ) then
		self.label:SetTextColor( self:GetTextColor() )
	end
end

function PANEL:PostInit()
	self.label = self:Add( "DLabel" )
	self.label:SetText( self:GetText() )
	self.label:SetFont( self:GetFont() )
	self.label:SetTextColor( self:GetTextColor() )
	self.label:SetContentAlignment( 5 )
	self.label:SizeToContents()

	self.DidPostInit = true
end

function PANEL:PerformLayout( w, h )
	if !self.DidPostInit then return end

	self.label:SizeToContents()
	self:SetSize( self.label:GetWide() + self:GetWidthAdd(), tonumber(self:GetHeightAdd()) and self.label:GetTall() + self:GetHeightAdd() or h )
	self.label:Center()
end

function PANEL:Paint( w, h )
	if !self.DidPostInit then return end

	if self:GetEnableShadow() then
		local x, y = self:LocalToScreen(0, 0)
		BSHADOWS.BeginShadow()
				draw.RoundedBox(self:GetRoundness(), x, y, w, h, self:GetBackgroundColor() )
		BSHADOWS.EndShadow(2, 2, 2, self:GetShadowAlpha(), 0, 0)
	else
		draw.RoundedBox( self:GetRoundness(), 0, 0, w, h, self:GetBackgroundColor() )
	end
end

vgui.Register("PARTY.Prefix", PANEL, "DPanel")
