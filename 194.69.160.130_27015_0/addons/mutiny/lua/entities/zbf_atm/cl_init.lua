-- oink.industries
-- lua source: addons/mutiny/lua/entities/zbf_atm/cl_init.lua
include("shared.lua")

function ENT:Draw()
	self:DrawModel()
	if(zbf == nil) then return end
	zbf.ATM.OnDraw(self)
end

