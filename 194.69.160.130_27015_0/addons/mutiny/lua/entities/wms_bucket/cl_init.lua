-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_bucket/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Bucket"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local LocalPlayer = LocalPlayer

local sEquipped = false
local sEquip = false
local sInspect = false
local sInvKey = false

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 9200, 1 ) then
        return
    end

    if not self.bSubMatReady then
        Winemaking:SetupGrapeSubMaterial( self )
        return
    end

    if not sInvKey then
        sEquipped = Winemaking:L( "BucketAlreadyEquipped" )
        sEquip = Winemaking:L( "Equip" )
        sInspect = Winemaking:L( "Inspect" )
        sInvKey = string.upper( input.GetKeyName( Winemaking.Cfg.Keys[ "Inventory" ] ) )

        return
    end

    local tToScreen = ( self:GetPos() + ( self:GetUp() * 10 ) ):ToScreen()

    cam.Start2D()
        if LocalPlayer().bHasGrapeBucket then
            TLib:TextShadow( sEquipped, "TLib.Standard", tToScreen.x, tToScreen.y, TLib:C( 5 ), 1, 1 )
        else
            TLib:KeyTooltip( "E", sEquip, tToScreen.x, tToScreen.y )

            if ( LocalPlayer():GetEyeTrace().Entity == self ) then
                TLib:KeyTooltip( sInvKey, sInspect, tToScreen.x, tToScreen.y + ( ScrH() * .025 ) )
            end
        end
    cam.End2D()
end

