-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_candy_trader/cl_init.lua
include("shared.lua")

local fallbackIcon = Material("icon16/cake.png", "smooth")

function ENT:Draw(flags)
    self:DrawModel(flags)

    if not UnifiedNPCOverhead or not UnifiedNPCOverhead.DrawOverhead then return end

    local cfg = zpn and zpn.config and zpn.config.Trader
    local icon = zpn and zpn.default_materials and zpn.default_materials["zpn_candy_medium"] or fallbackIcon

    local _, maxs = self:GetModelBounds()

    UnifiedNPCOverhead.DrawOverhead(self, cfg and cfg.Name or "Candy Trader", icon, maxs.z + 10)
end

