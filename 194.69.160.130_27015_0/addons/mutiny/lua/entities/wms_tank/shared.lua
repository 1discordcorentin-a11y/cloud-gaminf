-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_tank/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

ENT.Spawnable = true
ENT.AdminSpawnable = true

function ENT:SetupDataTables()
    self:NetworkVar( "Bool", 0, "OpenValve" )

    self:NetworkVar( "Int", 0, "Variety" )
    self:NetworkVar( "Int", 1, "Weight" )

    if CLIENT then
        self:NetworkVarNotify( "Weight", self.OnVarChanged )
        self:NetworkVarNotify( "OpenValve", self.OnValveStateChanged )
    end
end

