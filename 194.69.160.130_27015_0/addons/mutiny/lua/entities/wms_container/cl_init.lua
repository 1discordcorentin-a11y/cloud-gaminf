-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_container/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Container"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local LocalPlayer = LocalPlayer

local eInspectedBottle = false
local eInspectedContainer = false

local function clearBottleByID( self, iSlot )
    if not IsValid( self ) or not self.tBottles then
        return
    end

    if not iSlot or not self.tBottles[ iSlot ] then
        return
    end

    if IsValid( self.tBottles[ iSlot ] ) then
        self.tBottles[ iSlot ]:Remove()
    end

    self.tBottles[ iSlot ] = nil
    if table.IsEmpty( self.tBottles ) then
        self.tBottles = nil
    end
end

local function clearBottles( self )
    if not IsValid( self ) or not self.tBottles or self.bMarkedForDeletion then
        return
    end

    self.bMarkedForDeletion = true

    for _, eCSBottle in pairs( self.tBottles ) do
        if IsValid( eCSBottle ) then
            SafeRemoveEntity( eCSBottle )
        end
    end

    self.tBottles = nil
    self.bMarkedForDeletion = nil
end

local function getClosestBottle( self, tHitPos )
    if not IsValid( self ) or not self.tBottles then
        return
    end

    if not tHitPos or not isvector( tHitPos ) then
        return
    end

    local eClosestEnt, iDistance = false, false

    for _, eCSBottle in pairs( self.tBottles ) do
        if not IsValid( eCSBottle ) then
            continue
        end

        local iBottleDist = tHitPos:DistToSqr( eCSBottle:GetPos() )
        if not iDistance or ( iBottleDist < iDistance ) then
            iDistance = iBottleDist
            eClosestEnt = eCSBottle
        end
    end

    if ( iDistance and ( iDistance > 10000 ) ) or not IsValid( eClosestEnt ) then
        return
    end

    return eClosestEnt
end

local function createBottle( self, iSlot, iVariety )
    if not IsValid( self ) then
        return
    end

    local iSlot = math.Clamp( ( iSlot or 0 ), 1, 6 )
    local eCSBottle = false
    local bInvalid = false

    if not self.tBottles[ iSlot ] or not IsValid( self.tBottles[ iSlot ] ) then
        self.tBottles[ iSlot ] = ents.CreateClientProp()
        self.tBottles[ iSlot ]:SetModel( "models/sterling/wms_winebottle_01.mdl" )
        self.tBottles[ iSlot ].iSlot = iSlot
        self.tBottles[ iSlot ].iVariety = iVariety

        if Winemaking.WineVariety[ iVariety ] then
            self.tBottles[ iSlot ].sName = Winemaking.WineVariety[ iVariety ].name or ""
            self.tBottles[ iSlot ].sPrice = Winemaking:L( "Value" ) .. ": " .. TLib:FormatMoney( Winemaking.WineVariety[ iVariety ].sellPrice or 0 )
        else
            self.tBottles[ iSlot ].sName = ""
            self.tBottles[ iSlot ].sPrice = Winemaking:L( "Value" ) .. ": " .. TLib:FormatMoney( 0 )
        end

        bInvalid = true
    end

    local eCSBottle = self.tBottles[ iSlot ]
    local eParent = eCSBottle:GetParent()
    if not IsValid( eParent ) or ( eParent ~= self ) then
        eCSBottle:SetParent( self )
    end

    local tSlotPos = self:GetSlotPos( iSlot )

    eCSBottle:SetPos( self:GetPos() + ( self:GetRight() * tSlotPos.x ) + ( self:GetForward() * tSlotPos.y ) + ( self:GetUp() * 2.5 ) )
    eCSBottle:SetAngles( self:GetAngles() )

    if bInvalid then
        eCSBottle:Spawn()
    end
end

local function clearInspector()
    hook.Remove( "Think", "Winemaking_Think_ContainerInspector" )
    hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_BottleHalo" )
    hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_BottleInspector" )

    if IsValid( eInspectedContainer ) and eInspectedContainer.BuildCSBottles then
        eInspectedContainer:BuildCSBottles()
    end

    eInspectedContainer = false
    eInspectedBottle = false
end

local function inspectBottle( eCSProp )
    if not IsValid( eCSProp ) then
        return
    end

    eInspectedBottle = eCSProp

    local tBottle = { eCSProp }
    local tHaloCol = Color( 225, 245, 255 )

    hook.Remove( "PreDrawHalos", "Winemaking_PreDrawHalos_BottleHalo" )

    hook.Add( "PreDrawHalos", "Winemaking_PreDrawHalos_BottleHalo", function()
	    halo.Add( tBottle, tHaloCol, 2, 2, 2, true )
    end )

    local iPickupKey = Winemaking.Cfg.Keys[ "Pickup" ]
    local fNextKeyPress = 0

    hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_BottleInspector" )

    hook.Add( "PlayerButtonDown", "Winemaking_PlayerButtonDown_BottleInspector", function( pPlayer, iKey )
        if ( CurTime() > fNextKeyPress ) and ( iKey == iPickupKey ) then
            fNextKeyPress = ( CurTime() + .5 )

            if not IsValid( eInspectedBottle ) or not eInspectedBottle.iSlot then
                return
            end

            local eContainer = eInspectedBottle:GetParent()
            if not IsValid( eContainer ) then
                return
            end

            net.Start( "WinemakingSystemNW" )
                net.WriteUInt( 13, 4 )
                net.WriteUInt( eInspectedBottle.iSlot, 3 )
                net.WriteEntity( eContainer )
            net.SendToServer()
        end
    end )
end

local function inspectContainer( eEntity )
    if not IsValid( eEntity ) or not eEntity.tBottles then
        return
    end

    eInspectedContainer = eEntity

    local fNextInspectorThink = 0
    local eClosestBottle = false
    local ePreviousBottle = false

    local tEntPos = eEntity:GetPos()
    local tRight = eEntity:GetRight()
    local tFwd = eEntity:GetForward()
    local tUp = eEntity:GetUp()

    for iSlot, eCSBottle in pairs( eEntity.tBottles ) do
        eCSBottle.iLerpZ = 0
    end

    hook.Add( "Think", "Winemaking_Think_ContainerInspector", function()
        if not IsValid( eEntity ) or not eEntity.tBottles then
            clearInspector()
            return
        end

        tEntPos = eEntity:GetPos()
        tRight = eEntity:GetRight()
        tFwd = eEntity:GetForward()
        tUp = eEntity:GetUp()

        for iSlot, eCSBottle in pairs( eEntity.tBottles ) do
            if not IsValid( eCSBottle ) then
                continue
            end

            local tSlotPos = eEntity:GetSlotPos( iSlot )

            if eClosestBottle and ( eCSBottle == eClosestBottle ) then
                eCSBottle.iLerpZ = Lerp( RealFrameTime() * 8, ( eCSBottle.iLerpZ or 0 ), 4 )
            else
                eCSBottle.iLerpZ = Lerp( RealFrameTime() * 8, ( eCSBottle.iLerpZ or 0 ), 0 )
            end

            eCSBottle:SetPos( tEntPos + ( tRight * tSlotPos.x ) + ( tFwd * tSlotPos.y ) + ( tUp * ( 2.5 + eCSBottle.iLerpZ ) ) )
        end

        if ( CurTime() > fNextInspectorThink ) then
            if ( eEntity:GetPos():DistToSqr( LocalPlayer():GetPos() ) > 10000 ) then
                clearInspector()
                return
            end

            local tTrace = LocalPlayer():GetEyeTrace()
            local eTraceEnt = tTrace.Entity

            if IsValid( eTraceEnt ) and ( eTraceEnt:GetClass() == "wms_container" ) then
                eClosestBottle = getClosestBottle( eEntity, tTrace.HitPos )
            else
                clearInspector()
                return
            end

            if IsValid( eClosestBottle ) then
                if not eInspectedBottle or ( eClosestBottle ~= eInspectedBottle ) then
                    inspectBottle( eClosestBottle )
                end
            end

            fNextInspectorThink = ( CurTime() + .25 )
        end
    end )
end

function ENT:DrawTranslucent()
    self:DrawModel()

    if IsValid( eInspectedBottle ) and ( eInspectedBottle:GetParent() == self ) then
        TLib:DrawEntOverhead( eInspectedBottle, eInspectedBottle.sName, eInspectedBottle.sPrice )
    end
end

function ENT:BuildCSBottles()
    if self.bBuildingBottles then
        return
    end

    self.bBuildingBottles = true

    if not self.tBottles then
        self.tBottles = {}
    end

    for iSlot = 1, 6 do
        local iVariety = Winemaking:GetInventoryItem( self, iSlot )
        if not iVariety or ( iVariety == 0 ) then
            clearBottleByID( self, iSlot )
            continue
        end

        createBottle( self, iSlot, iVariety )
    end

    self.bBuildingBottles = nil
end

function ENT:Think()
    if not TLib:IsEntityInRange( self, 920000 ) then
        if self.bInitialized then
            clearBottles( self )
            clearInspector()
            self.bInitialized = nil
        end

        self:SetNextClientThink( CurTime() + .5 )
        return true
    end

    if not self.bInitialized then
        self:BuildCSBottles()
        self.bInitialized = true
    end

    local tTrace = LocalPlayer():GetEyeTrace()
    if IsValid( tTrace.Entity ) and ( tTrace.Entity == self ) then
        if not IsValid( eInspectedContainer ) then
            inspectContainer( self )
        end
    end

    self:SetNextClientThink( CurTime() + .5 )
    return true
end

function ENT:OnRemove()
    clearBottles( self )

	local tPos = self:GetPos()
    Winemaking:SimulateGibs( tPos, 3 )
end

