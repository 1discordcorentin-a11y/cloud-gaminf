-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_press/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Press"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local iBoxH = 256
local iMaxWeight = -1
local sMaxWeight = ""

local matGrape = Material( "winemaking_system/press_grapes.png", "smooth" )
local matGrape2 = Material( "winemaking_system/press_grapes_processed.png", "smooth" )

local matGrapeIcon = Material( "winemaking_system/grapes.png", "smooth" )
local matGrapeParticle = Material( "winemaking_system/particle_grape.png", "smooth" )

local sProcess = false

local function emitParticle( eEntity, iVariety )
    local tPartPos = eEntity:GetPos()
    if eEntity.iGrapesZ then
        tPartPos.z = ( tPartPos.z + eEntity.iGrapesZ ) - 12
    end

    local oEmitter = ParticleEmitter( tPartPos )
    local tColor = Winemaking:GetGrapeColor( iVariety )

    local oParticle = oEmitter:Add( matGrapeParticle, tPartPos )
	if oParticle then
        oParticle:SetDieTime( 1.5 )
        oParticle:SetStartAlpha( 200 )
        oParticle:SetEndAlpha( 0 )
        oParticle:SetStartSize( 2 )
        oParticle:SetEndSize( 8 )
        oParticle:SetAngles( Angle( math.Rand( 0, 90 ), 0, 0 ) )
        oParticle:SetColor( tColor.r, tColor.g, tColor.b )
        oParticle:SetGravity( Vector( 0, 0, 4 ) )
        oParticle:SetVelocity( VectorRand() * 2 )
	end

    oEmitter:Finish()
end

function clearCachedVars( eEntity )
    if not IsValid( eEntity ) then
        return
    end

    eEntity.iVariety = nil
    eEntity.sVariety = nil
    eEntity.tGrapeColor = nil
    eEntity.sWeight = nil
    eEntity.fLerpGrapeZ = nil
    eEntity.iGrapesZ = nil
    eEntity.iRaw = nil
    eEntity.sRaw = nil
    eEntity.iProcessed = nil
    eEntity.sProcessed = nil
    eEntity.iLayerAlpha = nil

    eEntity.bInitialized = nil
end

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 9200 ) then
        if self.bInitialized then
            if IsValid( self.dReceiver )then
                self.dReceiver:Remove()
            end

            clearCachedVars( self )
        end

        return
    end

    if not self.bInitialized then
        self:InitEntCache()
        return
    end

    if not IsValid( self.dReceiver ) then
        return
    end

    local tPos = ( self:GetPos() + ( self:GetUp() * 28 ) ):ToScreen()

    cam.Start2D()
        self.dReceiver:SetPos( tPos.x - ( self.iReceiverH * .5 ), tPos.y - self.iReceiverH )
        self.dReceiver:PaintManual()
    cam.End2D()

    if ( self.iVariety == 0 ) then
        return
    end

    local iStartRight = ( tPos.x + ( self.iReceiverH * .5 ) + 5 )
    local iRawProg = ( self.iRaw * 100 / iMaxWeight )
    local iProcessProg = ( self.iProcessed * 100 / iMaxWeight )

    local iOffset = ( self.iReceiverH * .16 )
    local iTextX = ( iStartRight + self.iReceiverH + 2 )
    local iBarOriginY = tPos.y - ( self.iReceiverH * .5 )

    cam.Start2D()
        TLib:TextShadow( self.sVariety, "TLib.Big", tPos.x, ( tPos.y - self.iReceiverH ) - 2, TLib:C( 5 ), 1, 4 )
        TLib:TextShadow( self.sWeight, "TLib.Small", tPos.x, ( tPos.y + 2 ), TLib:C( 5 ), 1, 3 )
        TLib:TextShadow( self.sRaw, "TLib.Small", iTextX, ( iBarOriginY - iOffset ), TLib:C( 5 ), 0, 1 )
        TLib:DrawProgressBar( iStartRight, ( iBarOriginY - iOffset ), self.iReceiverH, 2, ( 100 - iRawProg ) )
        TLib:TextShadow( self.sProcessed, "TLib.Small", iTextX, ( iBarOriginY + iOffset ), TLib:C( 5 ), 0, 1 )
        TLib:DrawProgressBar( iStartRight, ( iBarOriginY + iOffset ), self.iReceiverH, 2, ( 100 - iProcessProg ) )

        if self.iRaw > 0 then
            TLib:KeyTooltip( "E", sProcess, tPos.x, ( tPos.y + ( self.iReceiverH * .8 ) ) )
        end
    cam.End2D()

    self.fLerpGrapeZ = Lerp( RealFrameTime() * 8, self.fLerpGrapeZ, self.iGrapesZ )
    self.fLerpGrapeRot = LerpAngle( RealFrameTime() * 2, self.fLerpGrapeRot, Angle( 0, 0, self.iRotTo ) )

    if ( self.fLerpGrapeRot.z ~= self.iRotTo ) then
        self:ManipulateBoneAngles( 1, self.fLerpGrapeRot )
    end

    cam.Start3D2D( ( self:GetPos() + ( self:GetUp() * ( self.fLerpGrapeZ - 12 ) ) ), self:GetAngles(), .074 )
        if ( self.iLayerAlpha ~= 255 ) then
            surface.SetDrawColor( self.tGrapeColor )
            surface.SetMaterial( matGrape )
            surface.DrawTexturedRectRotated( 0, 0, iBoxH, iBoxH, self.fLerpGrapeRot.z )
        end

        if ( self.iLayerAlpha > 0 ) then
            surface.SetDrawColor( ColorAlpha( self.tGrapeColor, self.iLayerAlpha ) )
            surface.SetMaterial( matGrape2 )
            surface.DrawTexturedRectRotated( 0, 0, iBoxH, iBoxH, self.fLerpGrapeRot.z )
        end
    cam.End3D2D()
end

function ENT:InitEntCache()
    if self.bInitializing then
        return
    end

    self.bInitializing = true

    if ( iMaxWeight == -1 ) then
        iMaxWeight = Winemaking.Cfg.MaxPressWeight
        sMaxWeight = TLib:FormatWeight( iMaxWeight )
    end

    self.iVariety = self:GetVariety()
    if Winemaking:IsValidGrape( self.iVariety ) then
        self.sVariety = string.upper( Winemaking:GetGrapeName( self.iVariety ) )
        self.tGrapeColor = Winemaking:GetGrapeColor( self.iVariety )
    else
        self.sVariety = nil
        self.tGrapeColor = nil
    end

    local iWeight = self:GetWeight()
    self.sWeight = ( TLib:FormatWeight( iWeight ) .. "/" .. sMaxWeight )
    self.fLerpGrapeZ = ( self.fLerpGrapeZ or 0 )
    self.iGrapesZ = math.Round( ( ( iWeight * 24 ) / iMaxWeight ), 2 )

    self.iRaw = self:GetRaw()
    self.sRaw = Winemaking:L( "Raw" ) .. ": " .. ( TLib:FormatWeight( self.iRaw ) .. "/" .. sMaxWeight )

    if not sProcess then
        sProcess = Winemaking:L( "Process" )
    end

    self.iProcessed = self:GetProcessed()
    self.sProcessed = Winemaking:L( "Processed" ) .. ": " .. ( TLib:FormatWeight( self.iProcessed ) .. "/" .. sMaxWeight )

    self.iRotTo = ( self.iRotTo or 0 )
    self.fLerpGrapeRot = Angle( 0, 0, self.iRotTo )

    self.iLayerAlpha = ( self.iProcessed == 0 ) and 0 or ( self.iProcessed * 255 / iWeight )

    if not IsValid( self.dReceiver ) then
        self.dReceiver = Winemaking:AddEntReceiver( self, matGrapeIcon, .5 )
        self.iReceiverH = self.dReceiver:GetTall()
    end

    self.bInitialized = true
    self.bInitializing = nil
end

local tVars = {
    [ "Variety" ] = function( self, xOld, xNew )
        self.iVariety = xNew

        if Winemaking:IsValidGrape( xNew ) then
            self.sVariety = string.upper( Winemaking:GetGrapeName( xNew ) )
            self.tGrapeColor = Winemaking:GetGrapeColor( xNew )
        else
            self.sVariety = nil
            self.tGrapeColor = nil
        end
    end,
    [ "Weight" ] = function( self, xOld, xNew )
        if ( iMaxWeight == -1 ) then
            iMaxWeight = Winemaking.Cfg.MaxPressWeight
            sMaxWeight = TLib:FormatWeight( iMaxWeight )
        end

        self.sWeight = ( TLib:FormatWeight( xNew ) .. "/" .. sMaxWeight )

        if not self.fLerpGrapeZ or ( xNew == 0 ) then
            self.fLerpGrapeZ = 0
        end

        self.iGrapesZ = math.Round( ( ( xNew * 24 ) / iMaxWeight ), 2 )
    end,
    [ "Raw" ] = function( self, xOld, xNew )
        self.iRaw = xNew
        self.sRaw = Winemaking:L( "Raw" ) .. ": " .. ( TLib:FormatWeight( xNew ) .. "/" .. sMaxWeight )
    end,
    [ "Processed" ] = function( self, xOld, xNew )
        self.iProcessed = xNew
        self.sProcessed = Winemaking:L( "Processed" ) .. ": " .. ( TLib:FormatWeight( xNew ) .. "/" .. sMaxWeight )

        self.iRotTo = ( ( self.iRotTo or 0 ) + 24 )
        if ( self.iRotTo == 360 ) then
            self.iRotTo = 0
        end

        self.iLayerAlpha = ( xNew == 0 ) and 0 or ( xNew * 255 / self:GetWeight() )

        local iVariety = self:GetVariety()
        if ( iVariety ~= 0 ) then
            emitParticle( self, iVariety )

            if self.fNextPressSoundEmit and ( CurTime() < self.fNextPressSoundEmit ) then
                return
            end

            self:EmitSound( "physics/flesh/flesh_squishy_impact_hard" .. math.random( 1, 4 ) .. ".wav", 75 )
            self.fNextPressSoundEmit = ( CurTime() + math.random( .3, .6 ) )
        end
    end
}

function ENT:OnVarChanged( sName, xOld, xNew )
    if not tVars[ sName ] then
        return
    end

    if not TLib:IsEntityInRange( self, 9200 ) then
        return
    end

    timer.Simple( 0, function()
        if not IsValid( self ) then
            return
        end

        tVars[ sName ]( self, xOld, xNew )
    end )
end

function ENT:OnRemove()
    if IsValid( self.dReceiver ) then
        self.dReceiver:Remove()
    end

	local tPos = self:GetPos()
    Winemaking:SimulateGibs( tPos )
end

