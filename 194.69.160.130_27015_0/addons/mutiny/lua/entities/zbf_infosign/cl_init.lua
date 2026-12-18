-- oink.industries
-- lua source: addons/mutiny/lua/entities/zbf_infosign/cl_init.lua
include("shared.lua")

function ENT:Initialize()
    zbf.Sign.Initialize(self)
end

function ENT:Draw()
	self:DrawModel()
	zbf.Sign.OnDraw(self)
end

