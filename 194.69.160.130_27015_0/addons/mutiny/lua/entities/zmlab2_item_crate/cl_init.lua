-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_item_crate/cl_init.lua
include("shared.lua")

function ENT:Initialize()
	if (not zmlab2.Crate) then return end
	zmlab2.Crate.Initialize(self)
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if (not zmlab2.Crate) then return end
	zmlab2.Crate.Draw(self)
end

