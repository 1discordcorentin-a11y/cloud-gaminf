-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_bottle/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

ENT.Spawnable = true
ENT.AdminSpawnable = true

function ENT:SetupDataTables()
    self:NetworkVar( "Int", 0, "Variety" )
    self:NetworkVar( "Int", 1, "DrinkSteps" )
    self:NetworkVar( "Bool", 0, "Filled" )

    if CLIENT then
        self:NetworkVarNotify( "Variety", self.OnVarChanged )
        self:NetworkVarNotify( "DrinkSteps", self.OnVarChanged )
        self:NetworkVarNotify( "Filled", self.OnVarChanged )
    end
end

