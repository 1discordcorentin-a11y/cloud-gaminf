-- oink.industries
-- lua source: addons/mutiny/lua/entities/gmod_contr_spawner/cl_init.lua
include( "shared.lua" )

function ENT:Draw()
	self.BaseClass.Draw(self)
	self.Entity:DrawModel()
end

