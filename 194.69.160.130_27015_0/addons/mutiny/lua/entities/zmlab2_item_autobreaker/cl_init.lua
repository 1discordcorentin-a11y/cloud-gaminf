-- oink.industries
-- lua source: addons/mutiny/lua/entities/zmlab2_item_autobreaker/cl_init.lua
include("shared.lua")

function ENT:Initialize()

end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
end

