-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_fish_cooker/cl_init.lua
include("shared.lua")

function ENT:Draw(flags)
    local mfc = MUTINY_FISH_COOKING
    if mfc and mfc.UpdateSmokerVisual then mfc.UpdateSmokerVisual(self) end
    self:DrawModel(flags)
    if mfc and mfc.DrawSmokerContents then mfc.DrawSmokerContents(self, nil, {effects = false}) end
end

function ENT:DrawTranslucent(flags)
    local mfc = MUTINY_FISH_COOKING
    if mfc and mfc.UpdateSmokerVisual then mfc.UpdateSmokerVisual(self) end
    if mfc and mfc.DrawSmokerEffects then mfc.DrawSmokerEffects(self) end
    self:DrawModel(flags)
end

function ENT:OnRemove()
    if MUTINY_FISH_COOKING and MUTINY_FISH_COOKING.ReleaseSmokerVisual then MUTINY_FISH_COOKING.ReleaseSmokerVisual(self) end
end

