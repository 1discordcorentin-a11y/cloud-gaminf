-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_crate/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Crate"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local sInfo = false

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 14000 ) then
        return
    end

    if not sInfo then
        sInfo = Winemaking:L( "Open" )
        return
    end

    local tToScreen = ( self:GetPos() + ( self:GetUp() * 25 ) ):ToScreen()

    cam.Start2D()
        TLib:KeyTooltip( "E", sInfo, tToScreen.x, tToScreen.y )
    cam.End2D()
end

function ENT:OnRemove()
    Winemaking:SimulateGibs( self:GetPos(), 12 )
end

