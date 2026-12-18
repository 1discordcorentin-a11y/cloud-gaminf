-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_mining_rock/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"

ENT.PrintName = "Rock"
ENT.Author = "Mutiny"
ENT.Category = "Mutiny Mining"

ENT.Spawnable = true
ENT.AdminSpawnable = true

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT
ENT.AutomaticFrameAdvance = true

function ENT:SetupDataTables()
	self:NetworkVar( "String", 0, "MineralType" )

	self:NetworkVar( "Int", 0, "StartMinerals" )
	self:NetworkVar( "Int", 1, "MineralsLeft" )

	self:NetworkVar( "Float", 0, "StartDurability" )
	self:NetworkVar( "Float", 1, "DurabilityLeft" )

	self:NetworkVar( "Bool", 0, "IsDead" )

	self:NetworkVar( "Entity", 0, "owning_ent" )
end
