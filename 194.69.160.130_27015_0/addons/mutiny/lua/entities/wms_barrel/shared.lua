-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_barrel/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

ENT.Spawnable = true
ENT.AdminSpawnable = true

function ENT:SetupDataTables()
    self:NetworkVar( "Int", 0, "Variety" )
    self:NetworkVar( "Int", 1, "Weight" )
    self:NetworkVar( "Int", 2, "Fermentation" )

    if CLIENT then
        self:NetworkVarNotify( "Variety", self.OnVarChanged )
        self:NetworkVarNotify( "Weight", self.OnVarChanged )
        self:NetworkVarNotify( "Fermentation", self.OnVarChanged )
    end
end

