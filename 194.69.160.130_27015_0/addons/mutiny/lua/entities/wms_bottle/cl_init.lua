-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_bottle/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Bottle"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local iMargin = 4

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 12000 ) then
        if self.bInitialized then
            self.sWineName = nil
            self.sWorth = nil

            self.bInitialized = nil
        end

        return
    end

    if not self:GetFilled() then
        return
    end

    if not self.bInitialized then
        self.iVariety = self:GetVariety()

        if Winemaking.WineVariety[ self.iVariety ] then
            self.sWineName = ( Winemaking.WineVariety[ self.iVariety ].name or "Unknown wine" )
            self.sWorth = Winemaking:L( "Value" ) .. ": " .. TLib:FormatMoney( Winemaking.WineVariety[ self.iVariety ].sellPrice or 0 )
        else
            self.sWineName = nil
            self.sWorth = nil
        end

        iMargin = math.ceil( ScrH() * .02 )

        if self.iPercentLeft then
            self.sWorth = nil
        end

        self.bInitialized = true
    end

    if ( self.iVariety == 0 ) then
        return
    end

    local tToScreen = TLib:DrawEntOverhead( self, self.sWineName, self.sWorth )

    cam.Start2D()
        if self.iPercentLeft and ( self.iPercentLeft ~= 100 ) then
            TLib:DrawProgressBar( tToScreen.x - 50, tToScreen.y - iMargin, 100, 2, self.iPercentLeft )
        end
        TLib:KeyTooltip( "E", "Drink", tToScreen.x, tToScreen.y + iMargin )
    cam.End2D()
end

function ENT:OnVarChanged( sName, xOld, xNew )
    timer.Simple( 0, function()
        self.iVariety = self:GetVariety()

        if ( sName == "DrinkSteps" ) then
            self.iPercentLeft = ( xNew * 100 / Winemaking.Cfg.WineDrinkSteps )
            self.sWorth = nil

            return
        end

        if Winemaking.WineVariety[ self.iVariety ] then
            self.sWineName = ( Winemaking.WineVariety[ self.iVariety ].name or "Unknown wine" )
            self.sWorth = Winemaking:L( "Value" ) .. ": " .. TLib:FormatMoney( Winemaking.WineVariety[ self.iVariety ].sellPrice or 0 )
        else
            self.sWineName = nil
            self.sWorth = nil
        end
    end )
end

