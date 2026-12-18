-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_barrel/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Barrel"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local sFermentation = false
local sReady = false

local iMargin = 4

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 9200 ) then
        if self.bInitialized then
            self.sVariety = nil
            self.sWeight = nil

            self.bInitialized = nil
        end

        return
    end

    if not self.bInitialized then
        if not sFermentation then
            sFermentation = Winemaking:L( "Fermentation" )
        end
        if not sReady then
            sReady = Winemaking:L( "BarrelReady" )
        end

        local iVariety = self:GetVariety()
        if ( iVariety ~= 0 ) then
            self.sVariety = Winemaking:IsValidGrape( iVariety ) and Winemaking:GetGrapeName( iVariety ) or ""
            self.sWeight = TLib:FormatWeight( self:GetWeight() ) .. "/" .. TLib:FormatWeight( Winemaking.Cfg.MaxBarrelWeight or 0 )
            self.iFermentation = self:GetFermentation()
            self.fLerpFermentation = self.iFermentation
        else
            return
        end

        iMargin = math.ceil( ScrH() * .02 )

        self.bInitialized = true
        return
    end

    if not self.iFermentation then
        return
    end

    local tToScreen = TLib:DrawEntOverhead( self, self.sVariety, self.sWeight )

    cam.Start2D()
        if ( self.iFermentation <= 0 ) then
            TLib:KeyTooltip( "E", sFermentation, tToScreen.x, tToScreen.y + iMargin )
        else
            if IsValid( self:GetParent() ) then
                cam.End2D()
                return
            end

            self.fLerpFermentation = Lerp( RealFrameTime() * 6, self.fLerpFermentation, self.iFermentation )

            TLib:DrawProgressBar( tToScreen.x - ( iMargin * 2.5 ), tToScreen.y, ( iMargin * 5 ), 2, ( 100 - self.fLerpFermentation ) )

            if ( self.iFermentation == 100 ) then
                TLib:TextShadow( sReady, "TLib.Small", tToScreen.x, tToScreen.y + ( iMargin * 1 ), color_white, 1, 1 )
            else
                TLib:TextShadow( sFermentation .. ": " .. ( math.ceil( self.fLerpFermentation ) .. "%" ), "TLib.Small", tToScreen.x, tToScreen.y + ( iMargin * 1 ), color_white, 1, 1 )
            end
        end
    cam.End2D()
end

function ENT:OnVarChanged( sName, xOld, xNew )
    timer.Simple( 0, function()
        if not IsValid( self ) or not TLib:IsEntityInRange( self, 9200 ) then
            return
        end

        local iVariety = self:GetVariety()
        if ( iVariety ~= 0 ) then
            if not sFermentation then
                sFermentation = Winemaking:L( "Fermentation" )
            end
            if not sReady then
                sReady = Winemaking:L( "BarrelReady" )
            end

            self.sVariety = Winemaking:IsValidGrape( iVariety ) and Winemaking:GetGrapeName( iVariety ) or ""
            self.sWeight = TLib:FormatWeight( self:GetWeight() ) .. "/" .. TLib:FormatWeight( Winemaking.Cfg.MaxBarrelWeight or 0 )
            self.iFermentation = self:GetFermentation()

            if not self.fLerpFermentation then
                self.fLerpFermentation = self.iFermentation
            end

            return
        end

        self.iFermentation = nil
        self.fLerpFermentation = nil
        self.sWeight = nil
        self.sVariety = nil
    end )
end

function ENT:OnRemove()
	local tPos = self:GetPos()
    Winemaking:SimulateGibs( tPos, 10 )
end

