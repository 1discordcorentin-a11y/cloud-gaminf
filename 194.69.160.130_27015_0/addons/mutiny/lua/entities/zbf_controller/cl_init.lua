-- oink.industries
-- lua source: addons/mutiny/lua/entities/zbf_controller/cl_init.lua
include("shared.lua")

function ENT:Draw()
    zbf.Controller.OnDraw(self)
end

function ENT:Think()
    self:SetNextClientThink(CurTime() + 10)
    return true
end

