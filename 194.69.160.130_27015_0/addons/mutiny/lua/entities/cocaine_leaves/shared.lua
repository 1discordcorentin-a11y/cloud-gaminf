-- oink.industries
-- lua source: addons/mutiny/lua/entities/cocaine_leaves/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Leaf Pack"
ENT.Author = "Crap-Head"
ENT.Category = "The Cocaine Factory"
ENT.Spawnable = true
ENT.AdminSpawnable = true

function ENT:SetupDataTables()	
	self:NetworkVar( "Entity", 0, "owning_ent" )
end
