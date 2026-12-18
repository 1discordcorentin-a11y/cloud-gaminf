-- oink.industries
-- lua source: addons/mutiny/lua/entities/lean_barrel/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Lean Barrel"
ENT.Category = "Lean-Production"
ENT.Author = "CL34R.site"
ENT.Spawnable = true

function ENT:SetupDataTables()

	self:NetworkVar("Entity",0,"owning_ent")

	self:NetworkVar("Int",0,"sprite_num")
	self:NetworkVar("Int",1,"codeine_num")
	self:NetworkVar("Int",2,"ranchers_num")
	self:NetworkVar("Int",3,"ice_num")
	self:NetworkVar("Int",4,"holding")
	self:NetworkVar("Int",5,"shook")

	self:NetworkVar("Bool",0,"full")
	self:NetworkVar("Bool",1,"extract")
	self:NetworkVar("Bool",2,"mixing")
end
