-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_press/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

ENT.Spawnable = true
ENT.AdminSpawnable = true

function ENT:SetupDataTables()
    self:NetworkVar( "Int", 0, "Variety" )
    self:NetworkVar( "Int", 1, "Weight" )
    self:NetworkVar( "Int", 2, "Raw" )
    self:NetworkVar( "Int", 3, "Processed" )

	if CLIENT then
		self:NetworkVarNotify( "Variety", self.OnVarChanged )
        self:NetworkVarNotify( "Weight", self.OnVarChanged )
        self:NetworkVarNotify( "Raw", self.OnVarChanged )
        self:NetworkVarNotify( "Processed", self.OnVarChanged )
	end
end

