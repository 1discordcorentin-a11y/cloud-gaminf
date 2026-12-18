-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_item_meth/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	zmlab2.Meth.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	zmlab2.Meth.Draw(self)
end

