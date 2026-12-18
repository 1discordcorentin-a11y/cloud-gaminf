-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/libraries/derma.lua
local PANEL = {}

local matRotLeft = Material( "materials/winemaking_system/rot_left.png", "smooth" )
local matRotRight = Material( "materials/winemaking_system/rot_right.png", "smooth" )

function PANEL:Init()
    self.iYaw = 0
    self.fLerpYaw = self.iYaw

    self.fLerpIconH = 0
end

function PANEL:AdjustModelPos()
    local tMinB, tMaxB = self.Entity:GetModelBounds()

    self:SetCamPos( tMinB:Distance( tMaxB ) * Vector( .6, .6, .6 ) )
    self:SetLookAt( ( tMaxB + tMinB ) / 2 + Vector( 0, 0, 7 ) )

    self.Entity:SetAngles( Angle( 0, 0, 0 ) )
    self.Entity:SetPos( Vector( 0, 0, 7 ) )
end

function PANEL:OnMouseWheeled( iScroll )
    self:SetFOV( math.Clamp( ( self:GetFOV() - iScroll ), 70, 100 ) )
end

function PANEL:PaintOver( iW, iH )
    if self:IsDown() then
        self.fLerpIconH = Lerp( RealFrameTime() * 6, self.fLerpIconH, ( iH * .1 ) )
    else
        self.fLerpIconH = Lerp( RealFrameTime() * 6, self.fLerpIconH, 0 )
    end

    if ( self.fLerpIconH <= 0 ) then
        return
    end

    surface.SetDrawColor( TLib:C( 2 ) )

    if ( self.iYaw < 0 ) then
        if not self.bLeft then
            self.fLerpIconH = 0
            self.bLeft = true
        end

        surface.SetMaterial( matRotLeft )
        surface.DrawTexturedRectRotated( ( iW * .8 ), ( iH * .9 ), self.fLerpIconH, self.fLerpIconH, 0 )
    else
        if self.bLeft then
            self.fLerpIconH = 0
            self.bLeft = nil
        end

        surface.SetMaterial( matRotRight )
        surface.DrawTexturedRectRotated( ( iW * .2 ), ( iH * .9 ), self.fLerpIconH, self.fLerpIconH, 0 )
    end
end

function PANEL:LayoutEntity( eEntity )
    if self:IsDown() then
        self.iYaw = ( ( self:CursorPos() * 360 ) / ( ScrW() * .5 ) )
    else
        self.iYaw = 0
    end

    if not self.fLerpYaw then
        self.fLerpYaw = self.iYaw
    end

    self.fLerpYaw = Lerp( RealFrameTime() * 6, self.fLerpYaw, self.iYaw )
    eEntity:SetAngles( Angle( 0, self.fLerpYaw, 0 ) )
end

vgui.Register( "WMSModelPanel", PANEL, "DModelPanel" )

