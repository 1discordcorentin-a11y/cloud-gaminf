-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_cabinet/cl_init.lua
include("shared.lua")

function ENT:Draw()
    self:DrawModel()
    MutinyCabinets.DrawCabinet(self)
end

