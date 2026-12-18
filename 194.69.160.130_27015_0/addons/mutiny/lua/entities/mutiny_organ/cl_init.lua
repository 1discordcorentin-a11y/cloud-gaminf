-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_organ/cl_init.lua
include("shared.lua")

function ENT:Draw()
    if MUTINY_ORGANS and MUTINY_ORGANS.DrawOrgan then MUTINY_ORGANS.DrawOrgan(self) end
end

function ENT:DrawTranslucent()
    self:DrawModel()
    if MUTINY_ORGANS and MUTINY_ORGANS.DrawOrganLabel then MUTINY_ORGANS.DrawOrganLabel(self) end
end

function ENT:OnRemove()
    if IsValid(self.MOBlob) then self.MOBlob:Remove() end
    self.MOBlob = nil
end

