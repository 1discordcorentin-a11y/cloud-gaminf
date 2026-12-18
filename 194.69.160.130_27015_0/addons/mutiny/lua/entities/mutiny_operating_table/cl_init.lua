-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_operating_table/cl_init.lua
include("shared.lua")

function ENT:Draw()
    self:DrawModel()
    if MUTINY_ORGANS and MUTINY_ORGANS.DrawTable then MUTINY_ORGANS.DrawTable(self) end
end

function ENT:OnRemove()
    if IsValid(self.MOPlate) then self.MOPlate:Remove() end
    self.MOPlate = nil
end

