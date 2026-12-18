-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_tree/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.AutomaticFrameAdvance = true
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

ENT.Spawnable = false
ENT.AdminSpawnable = false

ENT.FruitSlots = {
    { Vector( 30.4, -1.7, 28.2 ), Angle( 0, 0, 0 ) },
    { Vector( 11.5, 2, 29.5 ), Angle( 0, 0, 0 ) },
    { Vector( -5.8, .8, 31.5 ), Angle( 0, 0, 0 ) },
    { Vector( -26, 1.5, 29.6 ), Angle( 0, 0, 0 ) },
    { Vector( -33, -1, 29.8 ), Angle( 0, 0, 0 ) },
    { Vector( -18.7, -1, 30.5 ), Angle( 0, 0, 0 ) },
    { Vector( 4, -1.1, 27.8 ), Angle( 0, 0, 0 ) },
    { Vector( 18, -1.3, 28 ), Angle( 0, 0, 0 ) }
}

function ENT:SetupDataTables()
    self:NetworkVar( "Int", 0, "Variety" )
    self:NetworkVar( "Int", 1, "Phase" )
    self:NetworkVar( "Int", 2, "PhaseStart" )
    self:NetworkVar( "Int", 3, "PhaseEnd" )
    self:NetworkVar( "Int", 4, "Growth" )

	if CLIENT then
        self:NetworkVarNotify( "Phase", self.OnVarChanged )
		self:NetworkVarNotify( "Variety", self.OnVarChanged )
        self:NetworkVarNotify( "Growth", self.OnVarChanged )
	end
end

function ENT:GetFruitsRelativePos()
    local tWorldPos = {}
    for k, v in ipairs( self.FruitSlots ) do
        local tPos = self:GetPos() + ( self:GetRight() * v[ 1 ].x ) + ( self:GetForward() * v[ 1 ].y ) + ( self:GetUp() * v[ 1 ].z )
        tWorldPos[ k ] = { tPos, self:GetAngles() }
    end

    return tWorldPos
end

