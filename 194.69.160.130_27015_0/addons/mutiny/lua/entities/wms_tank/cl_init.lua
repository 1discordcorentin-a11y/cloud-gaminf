-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_tank/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Tank"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local color_green = Color( 0, 255, 0 )
local color_bg = ColorAlpha( color_green, 8 )

local matReload = Material( "winemaking_system/reload.png", "smooth" )
local matParticle = Material( "winemaking_system/particle_wine.png", "smooth" )

local iMaxTankWeight = false
local iMaxBottleWeight = false

local function emitParticle( eEntity )
    local sTimer = "WMS_TankParticles_" .. eEntity:EntIndex()

    if not eEntity:GetOpenValve() then
        if timer.Exists( sTimer ) then
            timer.Remove( sTimer )
        end

        return
    end

    if timer.Exists( sTimer ) then
        return
    end

    local tColor = Winemaking:GetGrapeColor( eEntity:GetVariety() )

    timer.Create( sTimer, .16, 0, function()
        if not IsValid( eEntity ) then
            timer.Remove( sTimer )
            return
        end

        if not TLib:IsEntityInRange( eEntity, 9200 ) then
            return
        end

        local tPos = eEntity:GetPos() + ( eEntity:GetForward() * 21 ) + ( eEntity:GetUp() * -28.5 )
        local oEmitter = ParticleEmitter( tPos )
        if not oEmitter then
            return
        end

        local oParticle = oEmitter:Add( matParticle, tPos )
        if not oParticle then
            oEmitter:Finish()
            return
        end

        oParticle:SetDieTime( 5 )
        oParticle:SetStartAlpha( 230 )
        oParticle:SetEndAlpha( 0 )
        oParticle:SetStartSize( .5 )
        oParticle:SetEndSize( .5 )
        oParticle:SetColor( tColor.r, tColor.g, tColor.b )
        oParticle:SetGravity( Vector( 0, 0, -3 ) )

        oEmitter:Finish()
    end )
end

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 64000 ) then
        if self.bInitialized then
            self.sVariety = nil
            self.iWeight = nil
            self.sWeight = nil
            self.sBottles = nil
            self.sLost = nil

            emitParticle( self )

            self.bInitialized = nil
        end

        return
    end

    if not iMaxTankWeight then
        iMaxTankWeight = Winemaking.Cfg.MaxTankWeight
    end

    if not iMaxBottleWeight then
        iMaxBottleWeight = Winemaking.Cfg.BottleWeight
    end

    if not self.bInitialized then
        self.iVariety = self:GetVariety()
        self.sVariety = Winemaking:IsValidGrape( self.iVariety ) and Winemaking:GetGrapeName( self.iVariety ) or ""
        if ( string.len( self.sVariety ) > 10 ) then
            self.sVariety = string.sub( self.sVariety, 0, 10 ) .. "..."
        end

        self.iWeight = self:GetWeight()
        self.sWeight = ( TLib:FormatWeight( self.iWeight ) .. "/" .. TLib:FormatWeight( iMaxTankWeight ) )

        local iMaxBottles = math.floor( self.iWeight / iMaxBottleWeight )

        self.sBottles = ( Winemaking:L( "Bottles" ) .. ": " .. iMaxBottles )
        self.sLost = (  Winemaking:L( "Lost" ) .. ": " .. TLib:FormatWeight( ( self.iWeight - ( iMaxBottles * iMaxBottleWeight ) ) ) )

        self.bInitialized = true
        return
    end

    local tPos = self:GetPos()
    local tAng = self:GetAngles()

    if ( self.iWeight > 0 ) and TLib:IsEntityInRange( self, 9200 ) then
        local tToScreen = ( tPos + ( self:GetForward() * 20 ) - Vector( 0, 0, 20 ) ):ToScreen()
        cam.Start2D()
            TLib:KeyTooltip( "E", Winemaking:L( "PurgeTank" ), tToScreen.x, tToScreen.y )
        cam.End2D()
    end

    tAng:RotateAroundAxis( tAng:Up(), 90 )
    tAng:RotateAroundAxis( tAng:Forward(), 90 )

    if ( self.iVariety == 0 ) then
        cam.Start3D2D( tPos + ( self:GetForward() * 21.6 ) + ( self:GetUp() * -9 ), tAng, .036 )
            surface.SetDrawColor( color_bg )
            surface.SetMaterial( matReload )
            surface.DrawTexturedRectRotated( 0, 0, 100, 100, - ( CurTime() * 128 ) )

            draw.SimpleText( Winemaking:L( "Empty" ) .. "...", "TLib.B.32", 0, 0, color_green, 1, 1 )
        cam.End3D2D()
        return
    end

    cam.Start3D2D( tPos + ( self:GetForward() * 21.6 ) + ( self:GetUp() * -9 ), tAng, .036 )
        draw.SimpleText( self.sVariety, "TLib.B.32", 0, -40, color_green, 1, 4 )
        draw.SimpleText( self.sWeight, "TLib.R.24", 0, -40, color_green, 1, 3 )

        surface.SetDrawColor( color_bg )
        surface.DrawRect( -64, -1, 128, 2 )

        surface.SetDrawColor( color_green )
        surface.DrawRect( -64, -1, ( ( 128 * self.iWeight ) / iMaxTankWeight ), 2 )

        draw.SimpleText( self.sBottles, "TLib.B.32", 0, 40, color_green, 1, 4 )
        draw.SimpleText( self.sLost, "TLib.R.24", 0, 40, color_green, 1, 3 )
    cam.End3D2D()
end

function ENT:OnVarChanged( sName, xOld, xNew )
    if not TLib:IsEntityInRange( self, 64000 ) then
        return
    end

    if ( sName == "OpenValve" ) then
        return
    end

    timer.Simple( 0, function()
        if not IsValid( self ) then
            return
        end

        local iVariety = self:GetVariety()
        if not self.iVariety or ( self.iVariety ~= iVariety ) then
            self.iVariety = iVariety
            self.sVariety = Winemaking:IsValidGrape( iVariety ) and Winemaking:GetGrapeName( iVariety ) or ""
            if ( string.len( self.sVariety ) > 10 ) then
                self.sVariety = string.sub( self.sVariety, 0, 10 ) .. "..."
            end
        end

        self.iWeight = self:GetWeight()
        self.sWeight = ( TLib:FormatWeight( self.iWeight ) .. "/" .. TLib:FormatWeight( iMaxTankWeight ) )

        local iMaxBottles = math.floor( self.iWeight / iMaxBottleWeight )

        self.sBottles = ( Winemaking:L( "Bottles" ) .. ": " .. iMaxBottles )
        self.sLost = ( Winemaking:L( "Lost" ) .. ": " .. TLib:FormatWeight( ( self.iWeight - ( iMaxBottles * iMaxBottleWeight ) ) ) )
    end )
end

function ENT:OnValveStateChanged( sName, xOld, xNew )
    if not TLib:IsEntityInRange( self, 64000 ) then
        return
    end

    timer.Simple( 0, function()
        emitParticle( self )
    end )
end

function ENT:OnRemove()
    local iEntIndex = self:EntIndex()
    if timer.Exists( "WMS_TankParticles_" .. iEntIndex ) then
        timer.Remove( "WMS_TankParticles_" .. iEntIndex )
    end
end

