-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_tree/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Tutor"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "https://www.gmodstore.com/users/76561198144995316"

local LocalPlayer = LocalPlayer

local iFruitDrawRange = 2000000

local matGrape = Material( "winemaking_system/particle_grape.png", "smooth" )
local matLeaf = Material( "winemaking_system/particle_leaf.png", "smooth" )

local iMaxParticles = 12
local iVarietyCount = false

local iBarW = 0
local iBarH = 0
local iMargin, iRoundness = 16, 8

local tFPSLimitedParticles = {
    { threshold = 120, amount = 12 },
    { threshold = 60, amount = 8 },
    { threshold = 30, amount = 6 },
    { threshold = 15, amount = 4 }
}

local tSetupParticle = {

    [ 0 ] = function( oParticle )
        oParticle:SetDieTime( 2 )
        oParticle:SetStartAlpha( 100 )
        oParticle:SetStartSize( 4 )
        oParticle:SetGravity( Vector( 0, 0, -3 ) )
        oParticle:SetVelocity( VectorRand() * 4 )
    end,

    [ 1 ] = function( oParticle )
        oParticle:SetDieTime( 3 )
        oParticle:SetStartAlpha( 255 )
        oParticle:SetStartSize( 2 )
        oParticle:SetGravity( Vector( 0, 0, -8 ) )
        oParticle:SetVelocity( VectorRand() * 4 )
    end
}

function clearAttachedFruits( eEntity, bParticles )
    if not IsValid( eEntity ) or not eEntity.tCSFruits then
        return
    end

    for _, eCSFruit in pairs( eEntity.tCSFruits ) do
        if IsValid( eCSFruit ) then
            if bParticles then
                eEntity:EmitHarvestParticle( eCSFruit, true )
            end

            eCSFruit:Remove()
        end
    end

    eEntity.tCSFruits = nil
end

local function updateFruits( self )
    local tFruitMeta = Winemaking:GetInventory( self )
    if not tFruitMeta then
        return
    end

    local tFruitSlots = self:GetFruitsRelativePos()
    if not tFruitSlots or not tFruitSlots[ 1 ] then
        return
    end

    if not iVarietyCount then
        iVarietyCount = table.Count( Winemaking.GrapeVariety )
    end

    local tFruits = ( self.tCSFruits or {} )

    local iVariety = math.Clamp( self:GetVariety(), 1, iVarietyCount )
    local iFruitScale = math.Round( self:GetGrowth() * .01, 2 )
    local tColor = ( Winemaking:GetGrapeColor( iVariety ) or TLib:C( 5 ) )

    for k, v in ipairs( tFruitSlots ) do
        if not tFruitMeta[ k ] or ( tFruitMeta[ k ] == 0 ) then
            if IsValid( tFruits[ k ] ) then
                tFruits[ k ]:Remove()
                tFruits[ k ] = nil
            end
            continue
        end

        if IsValid( tFruits[ k ] ) then
            local eCModel = tFruits[ k ]
            local tOldPos = eCModel:GetPos()

            eCModel:SetPos( Vector( tOldPos.x, tOldPos.y, eCModel.iPosZ - ( eCModel.iMaxZ - ( eCModel.iMaxZ * iFruitScale ) ) ) )
        else
            tFruits[ k ] = ents.CreateClientProp()
            local eCModel = tFruits[ k ]

            eCModel:SetModel( "models/sterling/wms_vineyard_grapes.mdl" )
            eCModel.iMaxZ = eCModel:GetModelBounds().z
            eCModel.iPosZ = v[ 1 ].z
            eCModel.iID = k
            eCModel:SetParent( self )
            eCModel:SetPos( v[ 1 ] + Vector( 0, 0, eCModel.iPosZ ) )
            eCModel:SetAngles( v[ 2 ] )
            eCModel:Spawn()
        end

        tFruits[ k ]:SetColor( tColor )
        tFruits[ k ]:SetModelScale( iFruitScale )
    end

    self.tCSFruits = tFruits
end

function ENT:Initialize()
    updateFruits( self )
end

local iBoxH = 8
local tBoxCol = false

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 9200 ) or not self.bInitialized then
        return
    end

    if not LocalPlayer().bHasGrapeBucket or ( LocalPlayer():GetEyeTrace().Entity ~= self ) then
        return
    end

    local iRBoxH = ( iMargin * iBoxH )
    local iX, iY = ( ScrW() * .5 ), ( ScrH() * .85 )

    local iPercent = ( ( CurTime() - self.iStart ) * 100 / ( self.iEnd - self.iStart ) )

    if not tBoxCol then
        tBoxCol = ColorAlpha( TLib:C( 0 ), 150 )
    end

    cam.Start2D()
        draw.RoundedBox( iRoundness, iX - ( iBarW * .5 ) - iMargin, iY, iBarW + ( iMargin * 2 ), iRBoxH, tBoxCol )

        TLib:TextShadow( self.sPhase, "TLib.Standard", iX, iY + iMargin - 1, TLib:C( 5 ), 1, 3 )
        TLib:TextShadow( self.sTimeLeft, "TLib.Big", iX, ( iY + iRBoxH ) - iMargin - iBarH, TLib:C( 5 ), 1, 4 )
        TLib:DrawProgressBar( iX - ( iBarW * .5 ), ( iY + iRBoxH ) - iMargin, iBarW, iBarH, iPercent, TLib:C( ( self.iPhase == 2 ) and 4 or 3 ) )
    cam.End2D()
end

function ENT:EmitHarvestParticle( eFruit, bDisablePickupAnim )
    if not IsValid( eFruit ) then
        return
    end

	local oEmitter = ParticleEmitter( eFruit:GetPos() )

    local tColor = eFruit:GetColor()
    local matParticle = false
    local iParticleType = false

    local iFPS, iMax = ( 1 / FrameTime() ), iMaxParticles

    for k, v in ipairs( tFPSLimitedParticles ) do
        if ( iFPS < v.threshold ) then
            iMax = v.amount
        end
    end

	for i = 1, iMax do
        if ( i % 2 == 1 ) then
            iParticleType, matParticle = 1, matLeaf
        else
            iParticleType, matParticle = 0, matGrape
        end

        local oParticle = oEmitter:Add( matParticle, eFruit:GetPos() )
	    if oParticle then
            tSetupParticle[ iParticleType ]( oParticle )

            oParticle:SetEndSize( 1 )
            oParticle:SetEndAlpha( 1 )
            oParticle:SetAngles( Angle( math.Rand( 0, 90 ), 0, 0 ) )
            if ( iParticleType == 0 ) then
                oParticle:SetColor( tColor.r, tColor.g, tColor.b )
            end
        end
	end

	oEmitter:Finish()

    if not bDisablePickupAnim then
        Winemaking:MoveToEntity( eFruit, LocalPlayer(), 6, true, true, function( eEntity, eTarget )
            if IsValid( eEntity ) then
                eEntity:Remove()
            end
        end )
    end
end

function ENT:GetClosestFruit( tHitPos )
    if not self.tCSFruits then
        return
    end

    if not tHitPos or not isvector( tHitPos ) then
        return
    end

    local tFruits = Winemaking:GetInventory( self )
    if not tFruits or table.IsEmpty( tFruits ) then
        return
    end

    local iMaxDist, iFruit = false, false

    for k, v in ipairs( self:GetFruitsRelativePos() ) do
        if ( tFruits[ k ] == 0 ) then
            continue
        end

        local iDist = tHitPos:DistToSqr( v[ 1 ] )
        iMaxDist = ( iMaxDist or ( iDist + 1 ) )

        if ( iDist < iMaxDist ) then
            iFruit = k
            iMaxDist = iDist
        end
    end

    if not iFruit or not self.tCSFruits[ iFruit ] then
        return
    end

    return self.tCSFruits[ iFruit ], iFruit
end

function ENT:OnVarChanged( sName, xOld, xNew )
    if not TLib:IsEntityInRange( self, iFruitDrawRange ) then
        return
    end

    timer.Simple( 0, function()
        if ( sName == "Phase" ) and ( xNew == 2 ) then
            clearAttachedFruits( self, true )
            return
        end

        updateFruits( self )
    end )
end

function ENT:Think()
    local iTime = CurTime()
    local bInDrawRange = ( self:GetPos():DistToSqr( LocalPlayer():GetPos() ) < iFruitDrawRange )

    if not bInDrawRange then
        if self.tCSFruits then
            clearAttachedFruits( self )
        end

        if self.bInitialized then
            self.iPhase = nil
            self.iStart = nil
            self.iEnd = nil
            self.sPhase = nil
            self.sTimeLeft = nil
            self.bInitialized = nil
        end

        self:SetNextClientThink( iTime + 1 )
        return true
    end

    iMargin, iRoundness = TLib:ScaleVGUI()

    local iPhase = self:GetPhase()
    if not self.iPhase or not self.sPhase or ( self.iPhase ~= iPhase ) then
        self.iPhase = iPhase
        self.iStart = self:GetPhaseStart()
        self.iEnd = self:GetPhaseEnd()

        local tPhases = {
            [ 0 ] = Winemaking:L( "PhaseGrowth" ),
            [ 1 ] = Winemaking:L( "PhaseHarvest" ),
            [ 2 ] = Winemaking:L( "PhaseRest" )
        }

        self.sPhase = tPhases[ iPhase ]
    end

    local iScrH = ScrH()
    if not iBarW or ( iBarW ~= math.ceil( iScrH * .18 ) ) then
        iBarW = math.ceil( iScrH * .18 )
        iBarH = math.ceil( iScrH * .002 )
    end

    if ( iPhase == 1 ) then
        if self.bUpdateQueued then
            updateFruits( self )
            self.bUpdateQueued = nil
        end

        if not self.tCSFruits then
            if not self.bUpdateQueued then
                self.bUpdateQueued = true
            end
            updateFruits( self )
        end
    end

    self.sTimeLeft = string.format( Winemaking:L( "TimeLeft" ), TLib:FormatTime( ( self.iEnd or 0 ) - iTime ) )
    self.bInitialized = true

    self:SetNextClientThink( iTime + 1 )
    return true
end

function ENT:OnRemove()
    clearAttachedFruits( self )
end

